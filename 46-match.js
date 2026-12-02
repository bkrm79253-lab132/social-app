const sb = window.supabase.createClient(SUPABASE_URL, SUPABASE_ANON_KEY);

const statusEl = document.getElementById("status");
const balanceEl = document.getElementById("balance");
const idleBox = document.getElementById("idle-box");
const inviteBox = document.getElementById("invite-box");
const callBox = document.getElementById("call-box");

const say = (t) => (statusEl.textContent = t);

let me = null;
let myProfile = { display_name: "", gender: null };
let lobby = null;
let partner = null; // {id, name, gender}
let callId = null;
let amCaller = false;
let client = null;
let localTracks = [];
let muted = false;
const CHANNEL = "test-room";

async function init() {
  const { data } = await sb.auth.getSession();
  if (!data.session) {
    window.location.href = "index.html";
    return;
  }
  me = data.session.user;
  const { data: p } = await sb.from("profiles").select("display_name, gender").eq("id", me.id).maybeSingle();
  if (p) myProfile = p;
  await refreshBalance();
  joinLobby();
}

async function refreshBalance() {
  const { data } = await sb.from("balances").select("credits").eq("user_id", me.id).maybeSingle();
  balanceEl.textContent = data ? data.credits : 100;
}

function joinLobby() {
  lobby = sb.channel("match-lobby", { config: { presence: { key: me.id } } });
  lobby
    .on("broadcast", { event: "invite" }, ({ payload }) => {
      if (payload.to === me.id && !inCall()) {
        partner = payload.from;
        say(payload.from.name + " عايز يكلمك فيديو");
        idleBox.hidden = true;
        inviteBox.hidden = false;
      }
    })
    .on("broadcast", { event: "accept" }, async ({ payload }) => {
      if (payload.to !== me.id || !amCaller || inCall()) return;
      const { data: cid, error } = await sb.rpc("start_call", { p_callee: partner.id });
      if (error) {
        say("معذرة: " + error.message);
        resetUi();
        return;
      }
      callId = cid;
      lobby.send({ type: "broadcast", event: "start", payload: { to: partner.id, call_id: cid } });
      startVideo();
    })
    .on("broadcast", { event: "decline" }, ({ payload }) => {
      if (payload.to === me.id) {
        say("الطرف التاني رفض. جرب تاني.");
        resetUi();
      }
    })
    .on("broadcast", { event: "start" }, async ({ payload }) => {
      if (payload.to === me.id && !inCall()) {
        callId = payload.call_id;
        startVideo();
      }
    })
    .on("broadcast", { event: "hangup" }, async ({ payload }) => {
      if (payload.to === me.id && inCall()) {
        await endVideo(false);
        say("الطرف التاني قفل المكالمة");
        resetUi();
      }
    })
    .subscribe(async (status) => {
      if (status === "SUBSCRIBED") {
        await lobby.track({ id: me.id, name: myProfile.display_name || "مستخدم", gender: myProfile.gender, busy: false });
      }
    });
}

function inCall() {
  return !!client;
}

function onlineUsers() {
  const state = lobby.presenceState();
  const users = [];
  for (const key of Object.keys(state)) {
    for (const p of state[key]) {
      if (p.id !== me.id && !p.busy) users.push(p);
    }
  }
  return users;
}

document.getElementById("find").addEventListener("click", async () => {
  const users = onlineUsers();
  if (!users.length) return say("مفيش حد متاح دلوقتي. استنى شوية وجرب تاني.");
  partner = users[Math.floor(Math.random() * users.length)];
  amCaller = true;
  say("بنكلم " + partner.name + "...");
  lobby.send({ type: "broadcast", event: "invite", payload: { to: partner.id, from: { id: me.id, name: myProfile.display_name || "مستخدم", gender: myProfile.gender } } });
});

document.getElementById("accept").addEventListener("click", async () => {
  amCaller = false;
  lobby.send({ type: "broadcast", event: "accept", payload: { to: partner.id } });
  say("المكالمة بتبدأ...");
});

document.getElementById("decline").addEventListener("click", () => {
  lobby.send({ type: "broadcast", event: "decline", payload: { to: partner.id } });
  partner = null;
  resetUi();
  say("جاهز");
});

async function startVideo() {
  idleBox.hidden = true;
  inviteBox.hidden = true;
  callBox.hidden = false;
  if (myProfile.gender === "male" && partner.gender === "female") {
    say("متصل. بيتم خصم رصيد تجريبي كل دقيقة.");
  } else {
    say("متصل");
  }
  await lobby.track({ id: me.id, name: myProfile.display_name, gender: myProfile.gender, busy: true });

  client = AgoraRTC.createClient({ mode: "rtc", codec: "vp8" });
  client.on("user-published", async (user, mediaType) => {
    await client.subscribe(user, mediaType);
    if (mediaType === "video") user.videoTrack.play(document.getElementById("remote"));
    if (mediaType === "audio") user.audioTrack.play();
  });
  client.on("user-left", async () => {
    await endVideo(true);
    say("الطرف التاني قفل المكالمة");
    resetUi();
  });

  const token = typeof AGORA_TOKEN !== "undefined" && AGORA_TOKEN ? AGORA_TOKEN : null;
  await client.join(AGORA_APP_ID, CHANNEL, token, null);
  localTracks = await AgoraRTC.createMicrophoneAndCameraTracks();
  localTracks[1].play(document.getElementById("local"));
  await client.publish(localTracks);
}

async function endVideo(notify) {
  if (callId) {
    await sb.rpc("end_call", { p_call: callId });
    await refreshBalance();
  }
  if (notify && partner) {
    lobby.send({ type: "broadcast", event: "hangup", payload: { to: partner.id } });
  }
  if (client) {
    localTracks.forEach((t) => t.close());
    localTracks = [];
    await client.leave();
    client = null;
  }
  await lobby.track({ id: me.id, name: myProfile.display_name, gender: myProfile.gender, busy: false });
}

function resetUi() {
  callBox.hidden = true;
  inviteBox.hidden = true;
  idleBox.hidden = false;
  callId = null;
  amCaller = false;
}

document.getElementById("end").addEventListener("click", async () => {
  await endVideo(true);
  say("انتهت المكالمة");
  resetUi();
});

document.getElementById("mute").addEventListener("click", async () => {
  if (!localTracks[0]) return;
  muted = !muted;
  await localTracks[0].setMuted(muted);
  document.getElementById("mute").textContent = muted ? "إلغاء الكتم" : "كتم";
});

document.getElementById("report").addEventListener("click", async () => {
  if (!partner) return;
  await sb.from("reports").insert({ reporter: me.id, reported: partner.id, reason: "بلاغ من مكالمة فيديو" });
  await sb.from("blocks").insert({ blocker: me.id, blocked: partner.id });
  await endVideo(true);
  say("تم الإبلاغ والحظر. مش هيتمشي معاك تاني.");
  resetUi();
});

init();
