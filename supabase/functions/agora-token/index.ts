// agora-token Edge Function (Supabase). Secrets are NOT in this file.
// Set these in Supabase: Project Settings > Edge Functions > Secrets:
//   AGORA_APP_ID, AGORA_APP_CERTIFICATE   (from your own Agora project)
// SUPABASE_URL and SUPABASE_ANON_KEY are provided by Supabase automatically.
// Deploy with verify_jwt = false (the function checks the user's session itself).
// Self-contained Agora AccessToken2 (007) builder + Supabase auth/participation gate.
// No external imports: WebCrypto HMAC-SHA256 + CompressionStream('deflate').

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

function concatBytes(...parts: Uint8Array[]): Uint8Array {
  const len = parts.reduce((n, p) => n + p.length, 0);
  const out = new Uint8Array(len);
  let off = 0;
  for (const p of parts) { out.set(p, off); off += p.length; }
  return out;
}
function u16(v: number): Uint8Array {
  const b = new Uint8Array(2); new DataView(b.buffer).setUint16(0, v, true); return b;
}
function u32(v: number): Uint8Array {
  const b = new Uint8Array(4); new DataView(b.buffer).setUint32(0, v >>> 0, true); return b;
}
function packBytes(b: Uint8Array): Uint8Array { return concatBytes(u16(b.length), b); }
function packString(s: string): Uint8Array { return packBytes(new TextEncoder().encode(s)); }

async function hmac(key: Uint8Array | string, msg: Uint8Array | string): Promise<Uint8Array> {
  const enc = new TextEncoder();
  const k = typeof key === "string" ? enc.encode(key) : key;
  const m = typeof msg === "string" ? enc.encode(msg) : msg;
  const ck = await crypto.subtle.importKey("raw", k as BufferSource, { name: "HMAC", hash: "SHA-256" }, false, ["sign"]);
  return new Uint8Array(await crypto.subtle.sign("HMAC", ck, m as BufferSource));
}

async function deflate(data: Uint8Array): Promise<Uint8Array> {
  const cs = new CompressionStream("deflate");
  const stream = new Blob([data as BlobPart]).stream().pipeThrough(cs);
  return new Uint8Array(await new Response(stream).arrayBuffer());
}
function b64encode(bytes: Uint8Array): string {
  let bin = "";
  for (let i = 0; i < bytes.length; i++) bin += String.fromCharCode(bytes[i]);
  return btoa(bin);
}

async function buildRtcToken(appId: string, cert: string, channel: string, uidAccount: string, expire: number): Promise<string> {
  const issueTs = Math.floor(Date.now() / 1000);
  const salt = Math.floor(Math.random() * 99999999) + 1;
  // RTC service: type 1, privileges 1-4, channel, uid account
  const privs = concatBytes(
    u16(4),
    u16(1), u32(expire),
    u16(2), u32(expire),
    u16(3), u32(expire),
    u16(4), u32(expire),
  );
  const service = concatBytes(u16(1), privs, packString(channel), packString(uidAccount));
  const signingInfo = concatBytes(
    packString(appId), u32(issueTs), u32(expire), u32(salt), u16(1), service,
  );
  const sign1 = await hmac(u32(issueTs), cert);
  const signing = await hmac(u32(salt), sign1);
  const signature = await hmac(signing, signingInfo);
  const content = concatBytes(packBytes(signature), signingInfo);
  return "007" + b64encode(await deflate(content));
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  try {
    const auth = req.headers.get("Authorization") ?? "";
    const { call_id } = await req.json();
    if (!call_id) return new Response(JSON.stringify({ error: "call_id required" }), { status: 400, headers: cors });

    const supaUrl = Deno.env.get("SUPABASE_URL")!;
    const anonKey = Deno.env.get("SUPABASE_ANON_KEY")!;
    const appId = Deno.env.get("AGORA_APP_ID")!;
    const appCert = Deno.env.get("AGORA_APP_CERTIFICATE")!;
    if (!appCert) return new Response(JSON.stringify({ error: "server not configured" }), { status: 500, headers: cors });

    const u = await fetch(`${supaUrl}/auth/v1/user`, { headers: { Authorization: auth, apikey: anonKey } });
    if (!u.ok) return new Response(JSON.stringify({ error: "unauthorized" }), { status: 401, headers: cors });
    const user = await u.json();

    let channel: string;
    if (call_id === "lobby-voice") {
      channel = `lobby-${user.id}`;
    } else if (String(call_id).startsWith("room-")) {
      const roomId = String(call_id).slice(5);
      const r = await fetch(`${supaUrl}/rest/v1/rooms?id=eq.${roomId}&select=enabled`, {
        headers: { Authorization: auth, apikey: anonKey },
      });
      const rows = await r.json();
      const room = Array.isArray(rows) ? rows[0] : null;
      if (!room || room.enabled !== true)
        return new Response(JSON.stringify({ error: "room not available" }), { status: 403, headers: cors });
      channel = `room-${roomId}`;
    } else {
      const r = await fetch(`${supaUrl}/rest/v1/calls?id=eq.${call_id}&select=caller,callee,ended_at`, {
        headers: { Authorization: auth, apikey: anonKey },
      });
      const rows = await r.json();
      const call = Array.isArray(rows) ? rows[0] : null;
      if (!call || call.ended_at !== null || (call.caller !== user.id && call.callee !== user.id))
        return new Response(JSON.stringify({ error: "not your call" }), { status: 403, headers: cors });
      channel = `call-${call_id}`;
    }

    const hex = String(user.id).replaceAll("-", "").slice(0, 8);
    const uid = parseInt(hex, 16) >>> 0;
    const expire = 3600;
    const token = await buildRtcToken(appId, appCert, channel, String(uid), expire);
    return new Response(JSON.stringify({ token, channel, uid, expires_in: expire }), {
      headers: { ...cors, "Content-Type": "application/json" },
    });
  } catch (e) {
    return new Response(JSON.stringify({ error: String(e) }), { status: 500, headers: cors });
  }
});
