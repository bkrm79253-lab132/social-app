/* ============================================================
   js/09-messages-presence.js - الرسايل والحضور وكروت التحية والرد بالاقتباس
   Messages, presence, greeting cards, quoted reply
   DM list and chat, last seen, home online tab, greeting cards, reply quote, addMessage, joinRoom.
   
   ملاحظة: ملفات js/ بتتحمّل بالترتيب (01 ثم 02 ...) من app.html وكلها في نفس النطاق العام.
   Note: the files in js/ load in numeric order from app.html and share one global scope.
   ============================================================ */
// ---------- messages ----------
// ---------- presence, home online tab, starter cards ----------
let homeOnlineTimer = null, dmPresenceTimer = null, greetCardsCache = null, dmPartnerGender = null;
function fmtSeen(iso) {
  if (!iso) return "";
  const d = new Date(iso), now = new Date();
  let t = "";
  try { t = d.toLocaleTimeString("ar-EG", { hour: "numeric", minute: "2-digit" }); } catch (e) { t = d.getHours() + ":" + String(d.getMinutes()).padStart(2, "0"); }
  if (d.toDateString() === now.toDateString()) return "آخر ظهور الساعة " + t;
  if (new Date(now.getTime() - 86400000).toDateString() === d.toDateString()) return "آخر ظهور أمس الساعة " + t;
  let ds = "";
  try { ds = d.toLocaleDateString("ar-EG", { day: "numeric", month: "long" }); } catch (e) { ds = d.toLocaleDateString(); }
  return "آخر ظهور " + ds + " الساعة " + t;
}
function presenceText(iso) { if (!iso) return ""; return Date.now() - new Date(iso).getTime() < 120000 ? "متصل الآن" : fmtSeen(iso); }
async function touchPresence() { if (!me) return; try { await sb.from("user_presence").upsert({ user_id: me.id, last_seen: new Date().toISOString() }); } catch (e) {} }
setTimeout(function () { touchPresence(); }, 1500);
setInterval(() => { if (me) touchPresence(); }, 60000);
document.addEventListener("visibilitychange", () => { if (!document.hidden) touchPresence(); });
async function renderDmPresence(otherId) {
  if (dmPresenceTimer) { clearInterval(dmPresenceTimer); dmPresenceTimer = null; }
  if (!otherId || !$("chat-sub")) return;
  const tick = async () => {
    if (!room.startsWith("dm_")) return;
    try { const { data } = await sb.from("user_presence").select("last_seen").eq("user_id", otherId).maybeSingle(); $("chat-sub").textContent = data && data.last_seen ? presenceText(data.last_seen) : "آخر ظهور غير متاح"; } catch (e) {}
  };
  await tick();
  dmPresenceTimer = setInterval(tick, 45000);
}
async function loadGreetCards() {
  if (!greetCardsCache) { const { data } = await sb.from("greetings").select("text_ar,gender").eq("active", true).order("sort"); greetCardsCache = data || []; }
  return greetCardsCache;
}
function applyLite(on) { document.body.classList.toggle("lite", !!on); const b = $("tg-lite"); if (b) b.setAttribute("aria-checked", on ? "true" : "false"); }
function liteInit() {
  const saved = localStorage.getItem("lite_mode");
  const conn = navigator.connection || {};
  const weak = !!(conn.saveData || /(^|-)2g$/.test(conn.effectiveType || ""));
  const lowEnd = !!(navigator.deviceMemory && navigator.deviceMemory <= 2) || !!(navigator.hardwareConcurrency && navigator.hardwareConcurrency <= 2);
  const on = saved === "on" ? true : saved === "off" ? false : (weak || lowEnd);
  applyLite(on);
  const b = $("tg-lite");
  if (b) b.addEventListener("click", () => { const now = !document.body.classList.contains("lite"); try { localStorage.setItem("lite_mode", now ? "on" : "off"); } catch (e) {} applyLite(now); });
}
liteInit();
function homeTab(which) {
  const on = which === "online";
  if ($("home-online")) $("home-online").hidden = !on;
  if ($("home-feed")) $("home-feed").hidden = on;
  if ($("feed-online")) $("feed-online").setAttribute("aria-selected", on ? "true" : "false");
  if (on) { $("feed-all").setAttribute("aria-selected", "false"); $("feed-following").setAttribute("aria-selected", "false"); }
}
async function showHomeOnline() {
  homeTab("online");
  await renderHomeOnline();
  if (homeOnlineTimer) clearInterval(homeOnlineTimer);
  homeOnlineTimer = setInterval(() => { if ($("home-online") && !$("home-online").hidden) renderHomeOnline(); }, 30000);
}
async function renderHomeOnline() {
  const list = $("home-online-list"), st = $("home-online-status");
  if (!list || !me) return;
  list.innerHTML = "";
  st.textContent = "نبحث عن المتصلين...";
  const since = new Date(Date.now() - 120000).toISOString();
  const { data: rows } = await sb.from("user_presence").select("user_id,last_seen").gte("last_seen", since).order("last_seen", { ascending: false }).limit(60);
  const seen = {}; (rows || []).forEach((r) => { seen[r.user_id] = r.last_seen; });
  const ids = (rows || []).map((r) => r.user_id).filter((x) => x !== me.id && !myBlocks.has(x));
  if (!ids.length) { st.textContent = "لا يوجد أحد متصل الآن. يمكن إعادة المحاولة بعد قليل."; return; }
  const { data: profs } = await sb.from("profiles").select("id,display_name,gender,avatar,avatar_url").in("id", ids);
  const want = myGender === "male" ? "female" : myGender === "female" ? "male" : null;
  const people = (profs || []).filter((p) => !want || p.gender === want);
  if (!people.length) { st.textContent = "لا يوجد أحد متصل من الجنس الآخر الآن."; return; }
  st.textContent = arCount(people.length, { one: "شخص واحد متصل الآن", two: "شخصان متصلان الآن", few: "أشخاص متصلون الآن", manyAcc: "شخصًا متصلًا الآن", zero: "أحد غير متصل الآن" });
  await loadGreetCards();
  people.forEach((p) => {
    const row = document.createElement("div"); row.className = "online-row";
    const av = document.createElement("span"); av.className = "chat-avatar"; av.setAttribute("aria-hidden", "true"); setAvatar(av, p.avatar_url, (p.display_name || "م").charAt(0));
    const box = document.createElement("div"); box.style.flex = "1"; box.style.minWidth = "0";
    const nm = document.createElement("b"); nm.textContent = p.display_name || "مستخدم";
    const sub = document.createElement("small"); sub.className = "sub"; sub.textContent = presenceText(seen[p.id]);
    box.append(nm, sub);
    const btn = document.createElement("button"); btn.className = "secondary"; btn.textContent = "تحية";
    btn.setAttribute("aria-label", "بطاقات تحية إلى " + (p.display_name || "مستخدم") + "، " + presenceText(seen[p.id]));
    btn.addEventListener("click", () => { const old = row.querySelector(".greet-cards"); if (old) { old.remove(); return; } openGreetCards(row, p); });
    row.append(av, box, btn); list.appendChild(row);
  });
}
function openGreetCards(row, p) {
  const wrap = document.createElement("div"); wrap.className = "greet-cards";
  wrap.setAttribute("role", "group");
  wrap.setAttribute("aria-label", "بطاقات تحية إلى " + (p.display_name || "مستخدم"));
  const g = p.gender === "female" ? "f" : "m";
  const cards = (greetCardsCache || []).filter((x) => (x.gender || "m") === g);
  if (!cards.length) { const sm = document.createElement("small"); sm.className = "sub"; sm.textContent = "لا توجد بطاقات متاحة الآن."; wrap.appendChild(sm); }
  cards.forEach((c) => {
    const b = document.createElement("button"); b.type = "button"; b.textContent = c.text_ar;
    b.setAttribute("aria-label", "إرسال: " + c.text_ar);
    b.addEventListener("click", () => sendGreeting(p, c.text_ar));
    wrap.appendChild(b);
  });
  row.appendChild(wrap);
}
async function sendGreeting(p, text) {
  const st = $("home-online-status");
  if (!me || !p || !text) return;
  if (myGender === "male" && myCredits < dmCostNow()) { st.textContent = "رصيدك غير كافٍ لإرسال رسالة."; return; }
  const { error } = await sb.from("messages").insert({ room: dmRoom(me.id, p.id), body: text.slice(0, 300), sender: me.id, sender_name: myName });
  if (error) { st.textContent = "تعذّر إرسال التحية. يمكن إعادة المحاولة."; return; }
  st.textContent = "تم إرسال التحية إلى " + (p.display_name || "مستخدم") + ".";
  refreshBalance();
}
(function initLastSeen() {
  const btn = $("tg-lastseen");
  if (!btn) return;
  btn.addEventListener("click", async () => {
    const on = btn.getAttribute("aria-checked") !== "true";
    btn.setAttribute("aria-checked", on ? "true" : "false");
    if (!me) return;
    const { error } = await sb.from("profiles").update({ hide_last_seen: !on }).eq("id", me.id);
    if (error) btn.setAttribute("aria-checked", on ? "false" : "true");
  });
  const w = setInterval(async () => {
    if (!me) return;
    clearInterval(w);
    try { const { data } = await sb.from("profiles").select("hide_last_seen").eq("id", me.id).maybeSingle(); if (data) btn.setAttribute("aria-checked", data.hide_last_seen ? "false" : "true"); } catch (e) {}
  }, 700);
})();
(function initHideVisits() {
  const btn = $("tg-hidevisits");
  if (!btn) return;
  btn.addEventListener("click", async () => {
    const on = btn.getAttribute("aria-checked") !== "true";
    btn.setAttribute("aria-checked", on ? "true" : "false");
    if (!me) return;
    const { error } = await sb.from("profiles").update({ hide_visits: !on }).eq("id", me.id);
    if (error) btn.setAttribute("aria-checked", on ? "false" : "true");
  });
  const w = setInterval(async () => {
    if (!me) return;
    clearInterval(w);
    try { const { data } = await sb.from("profiles").select("hide_visits").eq("id", me.id).maybeSingle(); if (data) btn.setAttribute("aria-checked", data.hide_visits ? "false" : "true"); } catch (e) {}
  }, 700);
})();
function dmRoom(a, b) { return "dm_" + [a, b].sort().join("_"); }

async function openDm(otherId, otherName) {
  showView("messages");
  await joinRoom(dmRoom(me.id, otherId), "محادثة مع " + (otherName || "مستخدم"));
  try { await renderConvos(); } catch (e) {}
}

let replyCtx = null;
function chipEls(scope) { return scope === "room" ? { chip: $("reply-room-chip"), txt: $("reply-room-text") } : { chip: $("reply-chip"), txt: $("reply-chip-text") }; }
function setReply(m, scope) {
  replyCtx = { id: m.id, name: m.sender_name || "مستخدم", body: String(m.body || "").slice(0, 80), scope: scope || "dm" };
  const c = chipEls(replyCtx.scope);
  if (c.chip && c.txt) { c.txt.textContent = "ردًا على " + replyCtx.name + ": " + replyCtx.body; c.chip.hidden = false; }
  const box = (scope === "room") ? $("room-chat-list") : $("list");
  const el = box ? box.querySelector('[data-mid="' + m.id + '"]') : null;
  if (el) el.scrollIntoView({ block: "nearest" });
}
function clearReply(scope) {
  if (!replyCtx || replyCtx.scope === scope) replyCtx = null;
  const c = chipEls(scope); if (c.chip) c.chip.hidden = true;
}
function jumpToMsg(id, scope) {
  if (!id) return;
  const box = scope === "room" ? $("room-chat-list") : $("list");
  const el = box ? box.querySelector('[data-mid="' + id + '"]') : null;
  if (!el) return;
  el.scrollIntoView({ block: "center" });
  el.classList.add("flash");
  setTimeout(() => el.classList.remove("flash"), 1600);
}
function msgQuoteEl(m, scope) {
  if (!m.reply_body) return null;
  const q = document.createElement("button");
  q.type = "button"; q.className = "quote";
  q.textContent = (m.reply_name || "رسالة") + ": " + String(m.reply_body).slice(0, 70);
  q.setAttribute("aria-label", "ردًا على " + (m.reply_name || "رسالة") + ": " + String(m.reply_body).slice(0, 70) + "، للانتقال إلى الرسالة الأصلية");
  q.addEventListener("click", (e) => { e.stopPropagation(); jumpToMsg(m.reply_to, scope); });
  return q;
}
function replyMini(m, scope) {
  const b = document.createElement("button");
  b.type = "button"; b.className = "reply-mini"; b.textContent = "رد";
  b.setAttribute("aria-label", "رد على " + (m.sender_name || "رسالة"));
  b.addEventListener("click", (e) => { e.stopPropagation(); setReply(m, scope); const inp = scope === "room" ? $("room-chat-input") : $("body"); if (inp) inp.focus(); });
  return b;
}
(function initReplyChips(){ const c1 = $("reply-chip-cancel"); if (c1) c1.addEventListener("click", () => clearReply("dm")); const c2 = $("reply-room-cancel"); if (c2) c2.addEventListener("click", () => clearReply("room")); })();
function addMessage(m) {
  const mine = m.sender === me.id;
  const row = document.createElement("div");
  row.className = "msg-row" + (mine ? " mine" : "");
  if (m.id) row.setAttribute("data-mid", m.id);
  if (!mine) {
    const av = document.createElement("span");
    av.className = "msg-av"; av.setAttribute("aria-hidden", "true");
    av.textContent = String(m.sender_name || "م").trim().charAt(0);
    row.appendChild(av);
  }
  const div = document.createElement("div");
  div.className = "m" + (mine ? " mine" : "");
  const who = document.createElement("small"); who.textContent = m.sender_name || "مستخدم"; decorateName(who, m.sender, m.sender_name || "مستخدم");
  const text = document.createElement("span"); renderBody(text, m);
  const qq = msgQuoteEl(m, "dm");
  if (qq) div.appendChild(qq);
  div.append(who, text, replyMini(m, "dm"));
  row.appendChild(div);
  $("list").appendChild(row);
  $("list").scrollTop = $("list").scrollHeight;
  if (mine && String(room || "").startsWith("dm_")) { try { renderConvos(); } catch (e) {} }
}


async function joinRoom(name, label) {
  room = name; roomLabel = label || name;
  if ($("convo-list")) { $("convo-list").hidden = true; $("chat-box").hidden = false; }
  $("room-label").textContent = roomLabel;
  if ($("dm-actions")) $("dm-actions").hidden = !name.startsWith("dm_");
  refreshChatExtras(name);
  if (roomChan) await sb.removeChannel(roomChan);
  $("list").innerHTML = "";
  if (name.startsWith("dm_")) {
    sb.from("dm_reads").upsert({ user_id: me.id, room: name, last_read_at: new Date().toISOString() }).then(() => {});
    const sep = document.createElement("div");
    sep.className = "time-sep";
    try { sep.textContent = new Date().toLocaleDateString("ar-EG", { day: "numeric", month: "long" }); } catch (e) {}
    $("list").appendChild(sep);
    const otherId = name.replace("dm_", "").split("_").find((x) => x !== me.id);
    const shortName = (roomLabel || "").replace("محادثة مع ", "").trim();
    if ($("chat-name")) $("chat-name").textContent = shortName || "محادثة";
    if ($("chat-avatar")) $("chat-avatar").textContent = (shortName || "م").charAt(0);
    if ($("chat-sub")) $("chat-sub").textContent = "رسائل خاصة"; renderDmPresence(otherId);
    if (otherId) {
      const { data: op } = await sb.from("profiles").select("display_name, avatar, avatar_url").eq("id", otherId).maybeSingle();
      if (op) {
        if ($("chat-avatar")) setAvatar($("chat-avatar"), op.avatar_url, (op.display_name || shortName || "م").charAt(0));
        if ($("chat-name")) $("chat-name").textContent = op.display_name || shortName || "محادثة";
      }
      const who = $("chat-who");
      if (who && !who.dataset.bound) {
        who.dataset.bound = "1";
        const open = () => { if (typeof openProfile === "function") openProfile(otherId); };
        who.addEventListener("click", open);
        who.addEventListener("keydown", (e) => { if (e.key === "Enter" || e.key === " ") { e.preventDefault(); open(); } });
      }
    }
  } else {
    if ($("chat-name")) $("chat-name").textContent = roomLabel;
    if ($("chat-avatar")) $("chat-avatar").textContent = "ت";
    if ($("chat-sub")) $("chat-sub").textContent = "غرفة عامة";
  }
  const { data: history } = await sb.from("messages").select("*").eq("room", room).order("created_at", { ascending: true }).limit(100);
  (history || []).forEach(addMessage);
  roomChan = sb.channel("room-" + room)
    .on("postgres_changes", { event: "INSERT", schema: "public", table: "messages", filter: "room=eq." + room }, (p) => addMessage(p.new))
    .subscribe();
}

/* ---------- شاشة المحادثة الكاملة: نخفي التبويبات وناخد الشاشة ---------- */
(function () {
  var box = document.getElementById("chat-box");
  if (!box) return;
  var host = box.closest("section");
  function isOpen() {
    if (box.hidden) return false;
    if (host && host.hidden) return false;
    return box.offsetParent !== null;
  }
  function sync() {
    var open = isOpen();
    document.body.classList.toggle("chat-full", open);
    if (open) { try { box.scrollTop = 0; } catch (e) {} }
  }
  try {
    var mo = new MutationObserver(sync);
    mo.observe(box, { attributes: true, attributeFilter: ["hidden"] });
    if (host) mo.observe(host, { attributes: true, attributeFilter: ["hidden"] });
  } catch (e) {}
  sync();
})();
