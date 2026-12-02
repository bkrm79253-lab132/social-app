const sb = window.supabase.createClient(SUPABASE_URL, SUPABASE_ANON_KEY);

const listEl = document.getElementById("list");
const roomEl = document.getElementById("room");
const bodyEl = document.getElementById("body");

let user = null;
let myName = "";
let channel = null;
let presence = null;
let room = "lobby";

async function init() {
  const { data } = await sb.auth.getSession();
  if (!data.session) {
    window.location.href = "index.html";
    return;
  }
  user = data.session.user;
  const { data: profile } = await sb.from("profiles").select("display_name").eq("id", user.id).maybeSingle();
  myName = (profile && profile.display_name) || user.email;
  await joinRoom("lobby");
  joinPresence();
}

// online users for DMs
function joinPresence() {
  presence = sb.channel("match-lobby", { config: { presence: { key: user.id } } });
  presence
    .on("presence", { event: "sync" }, renderOnline)
    .subscribe(async (status) => {
      if (status === "SUBSCRIBED") await presence.track({ id: user.id, name: myName });
    });
}

function renderOnline() {
  const state = presence.presenceState();
  const box = document.getElementById("online");
  if (!box) return;
  box.innerHTML = "";
  for (const key of Object.keys(state)) {
    for (const p of state[key]) {
      if (p.id === user.id) continue;
      const b = document.createElement("button");
      b.className = "secondary";
      b.textContent = "مراسلة " + (p.name || "مستخدم");
      b.addEventListener("click", () => openDm(p.id));
      box.appendChild(b);
    }
  }
}

function dmRoom(a, b) {
  return "dm_" + [a, b].sort().join("_");
}

async function openDm(otherId) {
  roomEl.value = dmRoom(user.id, otherId);
  await joinRoom(roomEl.value);
}

function addMessage(m) {
  const div = document.createElement("div");
  div.className = "m" + (m.sender === user.id ? " mine" : "");
  const who = document.createElement("small");
  who.textContent = m.sender_name || "مستخدم";
  const text = document.createElement("span");
  text.textContent = m.body;
  div.append(who, text);
  listEl.appendChild(div);
  listEl.scrollTop = listEl.scrollHeight;
}

async function joinRoom(name) {
  room = name.trim() || "lobby";
  if (channel) await sb.removeChannel(channel);
  listEl.innerHTML = "";

  const { data: history } = await sb
    .from("messages")
    .select("*")
    .eq("room", room)
    .order("created_at", { ascending: true })
    .limit(100);
  (history || []).forEach(addMessage);

  channel = sb
    .channel("room-" + room)
    .on(
      "postgres_changes",
      { event: "INSERT", schema: "public", table: "messages", filter: "room=eq." + room },
      (payload) => addMessage(payload.new)
    )
    .subscribe();
}

async function send() {
  const body = bodyEl.value.trim();
  if (!body) return;
  bodyEl.value = "";
  const { error } = await sb.from("messages").insert({ room, body, sender: user.id, sender_name: myName });
  if (error) {
    alert("الرسالة ماتبعتتش: " + error.message);
  }
}

document.getElementById("send").addEventListener("click", send);
bodyEl.addEventListener("keydown", (e) => {
  if (e.key === "Enter") send();
});
document.getElementById("join").addEventListener("click", () => joinRoom(roomEl.value));
document.getElementById("logout").addEventListener("click", async () => {
  await sb.auth.signOut();
  window.location.href = "index.html";
});

init();
