/* ============================================================
   js/05-voice-rooms.js - الغرف الصوتية
   Voice rooms
   Room list, seats, mute, moderators, room chat, speaking indicator, joining with the Agora token.
   
   ملاحظة: ملفات js/ بتتحمّل بالترتيب (01 ثم 02 ...) من app.html وكلها في نفس النطاق العام.
   Note: the files in js/ load in numeric order from app.html and share one global scope.
   ============================================================ */
// ---------- voice rooms ----------
let roomChan2 = null, currentRoom = null, mySeat = null, seatMuted = false, roomClient = null, roomMic = null;
let roomSeats = new Map(), roomMods = new Set(), roomProfiles = new Map(), roomBans = new Set();
let speakingUsers = new Set(), speakingTick = null;

async function loadRooms() {
  const box = $("rooms-list");
  box.innerHTML = '<p class="sub">جارٍ تحميل الغرف...</p>';
  const { data: rooms, error } = await sb.rpc("rooms_list");
  box.innerHTML = "";
  if (error) { box.innerHTML = '<p class="sub">تعذر تحميل الغرف الآن.</p>'; return; }
  const list = rooms || [];
  if (!list.length) { box.innerHTML = '<p class="sub">لا توجد غرف حتى الآن. أنشئ أول غرفة!</p>'; return; }
  const unit = myGender === "male" ? "كوينز" : "ماسات";
  list.forEach((r, i) => {
    const card = document.createElement("div"); card.className = "post-card";
    const nm = document.createElement("b");
    nm.appendChild(iconEl("mic"));
    nm.appendChild(document.createTextNode(" " + r.name));
    if (r.has_password) nm.appendChild(iconEl("lock"));
    const meta = document.createElement("p"); meta.className = "sub"; meta.style.margin = "0 .2rem";
    meta.textContent = seatWord(r.seats) + " — " + memberWord(r.members || 0) + (r.entry_price > 0 ? " — دخول: " + r.entry_price + " " + unit : "");
    const head = document.createElement("div");
    head.style.cssText = "display:flex; align-items:center; gap:.6rem; margin-bottom:.35rem";
    /* صورة الغرفة أيقونة صغيرة جنب الاسم بدل بانر كبير يغطي الكارت */
    if (r.image) { const im = document.createElement("img"); im.src = r.image; im.alt = ""; im.setAttribute("aria-hidden", "true"); im.style.cssText = "width:44px; height:44px; object-fit:cover; border-radius:50%; flex:0 0 44px"; head.appendChild(im); }
    else { const ph = document.createElement("span"); ph.className = "room-ph"; ph.setAttribute("aria-hidden", "true"); ph.appendChild(iconEl("mic")); head.appendChild(ph); }
    head.appendChild(nm);
    card.append(head, meta);
    const sup = document.createElement("p"); sup.className = "sub"; sup.style.margin = "0 .2rem";
    sup.textContent = "دعم الغرفة: " + (r.support || 0) + " " + (myGender === "male" ? "كوينز" : "ماسات");
    if (i === 0 && r.support > 0) {
      const topTag = document.createElement("span");
      topTag.textContent = "الأكثر دعمًا";
      topTag.style.cssText = "margin-inline-start:auto; font-size:.7rem; font-weight:700; color:var(--accent-soft); background:var(--surface-3); border:1px solid var(--line); border-radius:999px; padding:2px 8px; white-space:nowrap; flex:0 0 auto";
      head.appendChild(topTag);
    }
    card.appendChild(sup);
    if (r.info) { const inf = document.createElement("p"); inf.className = "room-info"; inf.textContent = r.info; card.appendChild(inf); }
    const bj = document.createElement("button");
    bj.className = r.is_member ? "secondary" : "";
    bj.style.width = "100%";
    bj.textContent = r.is_member ? "العودة إلى الغرفة" : "دخول الغرفة";
    bj.setAttribute("aria-label", (r.is_member ? "الرجوع إلى غرفة: " : "دخول الغرفة: ") + r.name);
    bj.addEventListener("click", () => joinRoomGate(r));
    card.appendChild(bj);
    box.appendChild(card);
  });
}

function arPlural(n, one, two, few, many) { n = Math.abs(Number(n) || 0); if (n === 1) return one; if (n === 2) return two; if (n >= 3 && n <= 10) return few; return many; }
function arCount(n, f) { n = Math.abs(Number(n) || 0); if (n === 0) return "لا يوجد " + (f.zero || f.few); if (n === 1) return f.one; if (n === 2) return f.two; if (n <= 10) return n + " " + f.few; return n + " " + (f.manyAcc || f.many); }
function memberWord(n) { return arCount(n, { one: "عضو واحد", two: "عضوان", few: "أعضاء", manyAcc: "عضوًا", zero: "أعضاء" }); }
function followerWord(n) { return arCount(n, { one: "متابع واحد", two: "متابعان", few: "متابعين", manyAcc: "متابعًا", zero: "متابعين" }); }
function followingWord(n) { return arCount(n, { one: "متابعة واحدة", two: "متابعتان", few: "متابعات", manyAcc: "متابعةً", zero: "متابعات" }); }
function postWord(n) { return arCount(n, { one: "منشور واحد", two: "منشوران", few: "منشورات", manyAcc: "منشورًا", zero: "منشورات" }); }
function commentWord(n) { return arCount(n, { one: "تعليق واحد", two: "تعليقان", few: "تعليقات", manyAcc: "تعليقًا", zero: "تعليقات" }); }
function likeWord(n) { return arCount(n, { one: "إعجاب واحد", two: "إعجابان", few: "إعجابات", manyAcc: "إعجابًا", zero: "إعجابات" }); }
function seatWord(n) { return arCount(n, { one: "مقعد واحد", two: "مقعدان", few: "مقاعد", manyAcc: "مقعدًا", zero: "مقاعد" }); }
function iconEl(n) {
  const s = document.createElement("span");
  s.className = "ic";
  s.setAttribute("aria-hidden", "true");
  s.innerHTML = ICONS[n] || "";
  return s;
}

async function loadRoomMembers(roomId) {
  const box = $("room-members");
  if (!box) return;
  box.innerHTML = '<p class="sub">جارٍ تحميل الأعضاء...</p>';
  const { data, error } = await sb.rpc("room_members_list", { p_room: roomId });
  if (error) { box.innerHTML = '<p class="sub">تعذر تحميل الأعضاء الآن.</p>'; return; }
  const list = data || [];
  const missAv = list.map((m) => m.user_id).filter((id) => id && !roomProfiles.has(id));
  if (missAv.length) {
    const { data: profsAv } = await sb.from("profiles").select("id, display_name, avatar, avatar_url").in("id", missAv);
    for (const p of (profsAv || [])) roomProfiles.set(p.id, p);
  }
  box.innerHTML = "";
  if (!list.length) { box.innerHTML = '<p class="sub">لا يوجد أعضاء حتى الآن.</p>'; return; }
  const head = document.createElement("p"); head.className = "sub";
  head.textContent = memberWord(list.length) + " في الغرفة";
  box.appendChild(head);
  for (const m of list) {
    const row = document.createElement("div"); row.className = "person";
    const profM = roomProfiles.get(m.user_id) || {};
    const av = document.createElement("div"); av.className = "avatar"; setAvatar(av, profM.avatar_url || m.avatar_url || "", m.avatar || (m.name || "؟").slice(0, 1));
    const nm = document.createElement("span"); nm.className = "nm";
    nm.textContent = (m.name || "مستخدم") + (m.is_owner ? " — صاحب الغرفة" : m.is_mod ? " — مشرف" : "") + (m.seat !== null && m.seat !== undefined ? " — على المقعد " + (m.seat + 1) : "");
    row.append(av, nm);
    if (m.user_id !== me.id) {
      const bp = document.createElement("button"); bp.className = "secondary"; bp.textContent = "ملفه";
      bp.setAttribute("aria-label", "فتح ملف " + (m.name || "مستخدم"));
      bp.addEventListener("click", () => { profileBack = "room"; openProfile(m.user_id, { name: m.name, avatar: m.avatar }); });
      row.appendChild(bp);
    }
    box.appendChild(row);
  }
}

document.querySelectorAll("[data-support]").forEach((b) => b.addEventListener("click", async () => {
  if (!currentRoom) return;
  const amt = parseInt(b.dataset.support, 10) || 0;
  if (amt <= 0) return;
  b.disabled = true;
  const { data, error } = await sb.rpc("support_room", { p_room: currentRoom.id, p_amount: amt });
  b.disabled = false;
  if (error) { say("room-support-msg", error.message); return; }
  const unit = myGender === "male" ? "كوينز" : "ماسات";
  say("room-support-msg", "شكراً! دعمت الغرفة بـ " + amt + " " + unit + ". إجمالي الدعم: " + data);
  $("room-support").textContent = "دعم الغرفة: " + data + " " + (myGender === "male" ? "كوينز" : "ماسات");
  refreshBalance();
  try {
    await sb.from("messages").insert({ room: "rm_" + currentRoom.id, sender: me.id, sender_name: myName, body: "دعم الغرفة بـ " + amt + " " + unit });
  } catch (e) {}
}));

$("room-create-open").addEventListener("click", () => {
  $("room-create-box").hidden = !$("room-create-box").hidden;
  if (!$("room-create-box").hidden) $("room-new-name").focus();
});
function readImageSmall(file, maxW) {
  return new Promise((resolve, reject) => {
    const fr = new FileReader();
    fr.onload = () => {
      const img = new Image();
      img.onload = () => {
        const scale = Math.min(1, maxW / img.width);
        const c = document.createElement("canvas");
        c.width = Math.round(img.width * scale); c.height = Math.round(img.height * scale);
        c.getContext("2d").drawImage(img, 0, 0, c.width, c.height);
        resolve(c.toDataURL("image/jpeg", 0.72));
      };
      img.onerror = () => reject(new Error("bad image"));
      img.src = fr.result;
    };
    fr.onerror = () => reject(new Error("read fail"));
    fr.readAsDataURL(file);
  });
}
$("room-new-access").addEventListener("change", () => {
  const v = $("room-new-access").value;
  $("room-new-pw-row").hidden = v !== "password";
  $("room-new-lvl-row").hidden = v !== "level";
  if (v === "password") $("room-new-pw").focus(); else if (v === "level") $("room-new-lvl").focus();
});
$("room-new-image").addEventListener("change", () => {
  const f = $("room-new-image").files[0];
  $("room-new-file").textContent = f ? "تم اختيار الصورة: " + f.name : "اختيار صورة (اختياري)";
});
function resetRoomCreateForm() {
  $("room-new-name").value = ""; $("room-new-image").value = "";
  $("room-new-pw").value = ""; $("room-new-seats").value = "8";
  $("room-new-lvl").value = "1"; $("room-new-access").value = "open";
  $("room-new-pw-row").hidden = true; $("room-new-lvl-row").hidden = true;
  $("room-new-file").textContent = "اختيار صورة (اختياري)";
}
$("room-new-create").addEventListener("click", async () => {
  const nm = ($("room-new-name").value || "").trim();
  if (nm.length < 2) return say("room-new-msg", "يجب كتابة اسم الغرفة (حرفان على الأقل)");
  const seats = Math.min(20, Math.max(2, parseInt($("room-new-seats").value, 10) || 8));
  const access = $("room-new-access").value;
  const pw = access === "password" ? ($("room-new-pw").value || "") : "";
  if (access === "password" && pw.length < 4) return say("room-new-msg", "كلمة السر يجب أن تكون 4 أحرف على الأقل");
  const lvl = access === "level" ? Math.max(1, parseInt($("room-new-lvl").value, 10) || 1) : null;
  let img = null;
  const f = $("room-new-image").files[0];
  if (f) {
    try { img = await readImageSmall(f, 640); } catch (e) { return say("room-new-msg", "تعذّرت قراءة الصورة. يجب اختيار صورة أخرى."); }
    if (img.length > 200000) return say("room-new-msg", "الصورة كبيرة، يجب اختيار صورة أصغر");
  }
  $("room-new-msg").textContent = "جارٍ إنشاء الغرفة...";
  const { data: newId, error } = await sb.rpc("create_my_room", { p_name: nm, p_image: img, p_seats: seats, p_password: pw || null, p_min_level: lvl });
  if (error) return say("room-new-msg", error.message);
  resetRoomCreateForm();
  $("room-create-box").hidden = true;
  await loadRooms();
  const { data: list } = await sb.rpc("rooms_list");
  const rm = (list || []).find((x) => x.id === newId);
  if (!rm) return say("room-new-msg", "تم إنشاء الغرفة");
  if (client || partner) return say("room-new-msg", "تم إنشاء الغرفة. يجب إنهاء المكالمة أولًا ثم الدخول من القائمة.");
  say("room-new-msg", "");
  enterRoom(rm);
});

async function joinRoomGate(r) {  if (client || partner) { alert("إنهاء المكالمة أولًا ثم دخول الغرفة"); return; }
  let pw = null;
  if (r.has_password) {
    pw = await uiAsk("هذه الغرفة محمية بكلمة سر. يجب إدخال كلمة السر:", { title: "كلمة سر الغرفة", ok: "دخول" });
    if (pw === null) return;
  }
  const { error } = await sb.rpc("join_room", { p_room: r.id, p_password: pw });
  if (error) { alert(error.message); return; }
  if (r.entry_price > 0) refreshBalance();
  enterRoom(r);
}

async function getRoomToken(roomId) {
  const r = await fetch(SUPABASE_URL + "/functions/v1/agora-token", {
    method: "POST",
    headers: { "apikey": SUPABASE_ANON_KEY, "Authorization": "Bearer " + accessToken, "Content-Type": "application/json" },
    body: JSON.stringify({ call_id: "room-" + roomId }),
  });
  if (!r.ok) throw new Error("token-" + r.status);
  const j = await r.json();
  return { appId: AGORA_APP_ID, channel: j.channel, token: j.token, uid: j.uid };
}

function amRoomMod() {
  if (!currentRoom) return false;
  return myRole === "admin" || currentRoom.owner === me.id || roomMods.has(me.id);
}

async function enterRoom(r) {
  currentRoom = r; mySeat = null; seatMuted = false;
  roomSeats = new Map(); roomMods = new Set(); roomBans = new Set(); roomProfiles = new Map();
  $("room-title").innerHTML = svgIc("mic") + " " + r.name;
  $("room-info").textContent = r.info || "";
  $("room-support").textContent = "دعم الغرفة: " + (r.support || 0) + " " + (myGender === "male" ? "كوينز" : "ماسات");
  say("room-support-msg", "");
  loadRoomMembers(r.id);
  $("seat-leave").hidden = true;
  showView("room");
  roomChan2 = sb.channel("voice-room-" + r.id, { config: { presence: { key: me.id } } });
  roomChan2
    .on("presence", { event: "sync" }, renderSeats)
    .on("postgres_changes", { event: "*", schema: "public", table: "room_seats", filter: "room_id=eq." + r.id }, refreshRoomSeats)
    .on("postgres_changes", { event: "*", schema: "public", table: "room_mods", filter: "room_id=eq." + r.id }, refreshRoomMods)
    .on("postgres_changes", { event: "*", schema: "public", table: "room_bans", filter: "room_id=eq." + r.id }, async ({ eventType, new: row }) => {
      if (row && row.user_id === me.id && eventType === "INSERT") { alert("تم حظرك من هذه الغرفة"); await forceLeaveRoom(); }
      else refreshRoomBans();
    })
    .on("postgres_changes", { event: "INSERT", schema: "public", table: "messages", filter: "room=eq.rm_" + r.id }, ({ new: m }) => {
      appendRoomChat(m);
    })
    .on("broadcast", { event: "speaking" }, ({ payload }) => {
      if (!payload || !payload.user_id) return;
      if (payload.on) speakingUsers.add(payload.user_id); else speakingUsers.delete(payload.user_id);
      renderSeats();
    })
    .on("broadcast", { event: "seat-invite" }, async ({ payload }) => {
      if (!currentRoom || payload.to !== me.id) return;
      if (!(await uiConfirm((payload.name || "المشرف") + " بيدعوك تقعد على مقعد، توافق؟", { ok: "موافق" }))) return;
      for (let i = 0; i < currentRoom.seats; i++) if (!roomSeats.has(i)) { takeSeat(i); return; }
      alert("لا توجد مقاعد فارغة الآن");
    })
    .subscribe(async (st) => {
      if (st === "SUBSCRIBED") await roomChan2.track({ id: me.id, name: myName, avatar: myAvatar, avatar_url: myAvatarUrl });
    });
  await refreshRoomMods(); await refreshRoomBans(); await refreshRoomSeats();
  loadRoomChat(r.id);
  try {
    const t = await getRoomToken(r.id);
    roomClient = AgoraRTC.createClient({ mode: "rtc", codec: "vp8" });
    roomClient.on("user-published", async (u, mt) => {
      if (mt !== "audio") return;
      try { await roomClient.subscribe(u, mt); u.audioTrack.play(); } catch (e) {}
    });
    roomClient.on("token-privilege-will-expire", async () => {
      try { const t2 = await getRoomToken(r.id); await roomClient.renewToken(t2.token); } catch (e) {}
    });
    await roomClient.join(t.appId, t.channel, t.token, t.uid);
  } catch (e) { roomClient = null; }
  if (!speakingTick) speakingTick = setInterval(roomSpeakingTick, 600);
}

async function refreshRoomMods() {
  if (!currentRoom) return;
  const { data } = await sb.from("room_mods").select("user_id").eq("room_id", currentRoom.id);
  roomMods = new Set((data || []).map((m) => m.user_id));
  renderSeats();
}
async function refreshRoomBans() {
  if (!currentRoom) return;
  const { data } = await sb.from("room_bans").select("user_id").eq("room_id", currentRoom.id);
  roomBans = new Set((data || []).map((b) => b.user_id));
  renderSeats();
}
async function refreshRoomSeats() {
  if (!currentRoom) return;
  const { data } = await sb.from("room_seats").select("seat, user_id, muted, mute_until").eq("room_id", currentRoom.id);
  try { const { data: lk } = await sb.from("seat_locks").select("seat, kind, level").eq("room_id", currentRoom.id); seatLocks = new Map((lk || []).map((x) => [x.seat, x])); } catch (e) {}
  try { const { data: stt } = await sb.from("room_state").select("chat_locked_until, mic_locked_until").eq("room_id", currentRoom.id).maybeSingle(); roomState = stt || null; } catch (e) {}
  renderRoomState();
  const prevSeat = mySeat;
  roomSeats = new Map();
  const ids = [];
  for (const row of (data || [])) { roomSeats.set(row.seat, row); ids.push(row.user_id); }
  const missing = ids.filter((id) => !roomProfiles.has(id));
  if (missing.length) {
    const { data: profs } = await sb.from("profiles").select("id, display_name, avatar, avatar_url").in("id", missing);
    for (const p of (profs || [])) roomProfiles.set(p.id, p);
  }
  await loadLevels(ids);
  let mine = null;
  for (const [seat, row] of roomSeats) if (row.user_id === me.id) mine = row;
  if (mine) {
    mySeat = mine.seat;
    if (mine.muted !== seatMuted) {
      seatMuted = mine.muted;
      if (roomMic) { try { await roomMic.setMuted(seatMuted); } catch (e) {} }
    }
    $("seat-leave").hidden = false;
  } else {
    if (prevSeat != null) { await leaveSeatAudio(); seatMuted = false; }
    mySeat = null;
    $("seat-leave").hidden = true;
  }
  renderSeats();
}

function fmtLeft(iso) { const ms = new Date(iso).getTime() - Date.now(); const m = Math.max(0, Math.floor(ms / 60000)); const sec = Math.max(0, Math.floor((ms % 60000) / 1000)); return m + ":" + String(sec).padStart(2, "0"); }
function renderRoomState() {
  const el = $("room-state"); if (!el) return;
  const now = Date.now(); const parts = [];
  if (roomState && roomState.mic_locked_until && new Date(roomState.mic_locked_until).getTime() > now) parts.push("استماع فقط — باقي " + fmtLeft(roomState.mic_locked_until));
  if (roomState && roomState.chat_locked_until && new Date(roomState.chat_locked_until).getTime() > now) parts.push("الدردشة مكتومة — المتبقي " + fmtLeft(roomState.chat_locked_until));
  el.textContent = parts.join(" • ");
  el.hidden = !parts.length;
}
setInterval(function () { renderRoomState(); }, 1000);
setInterval(async function () {
  if (!currentRoom) return;
  try { const { data } = await sb.from("room_state").select("chat_locked_until, mic_locked_until").eq("room_id", currentRoom.id).maybeSingle(); roomState = data || null; renderRoomState(); } catch (e) {}
}, 10000);
(function initRoomAdmin() {
  const seatIdx = function () { const v = parseInt(($("mod-seat-no") || {}).value, 10) || 1; return Math.max(0, Math.min((currentRoom ? currentRoom.seats : 10) - 1, v - 1)); };
  const msg = function (t) { const m = $("mod-msg"); if (m) m.textContent = t; };
  const occupant = function () { const row = roomSeats.get(seatIdx()); return row ? row.user_id : null; };
  if ($("mod-lock-pw")) $("mod-lock-pw").addEventListener("click", async function () {
    if (!currentRoom) return;
    const pw = await uiAsk("كلمة سر مقعد رقم " + (seatIdx() + 1), { title: "قفل المقعد بكلمة سر", ok: "حفظ" });
    if (!pw) return;
    const { error } = await sb.rpc("seat_lock_set", { p_room: currentRoom.id, p_seat: seatIdx(), p_kind: "password", p_password: pw });
    msg(error ? error.message : "المقعد اتقفل بكلمة سر"); refreshRoomSeats();
  });
  if ($("mod-lock-lvl")) $("mod-lock-lvl").addEventListener("click", async function () {
    if (!currentRoom) return;
    const lv = await uiAsk("أقل مستوى يمكنه الجلوس في المقعد رقم " + (seatIdx() + 1), { title: "قفل المقعد بمستوى", ok: "حفظ", value: "1" });
    if (lv == null) return;
    const n = Math.max(0, parseInt(lv, 10) || 0);
    const { error } = await sb.rpc("seat_lock_set", { p_room: currentRoom.id, p_seat: seatIdx(), p_kind: "level", p_level: n });
    msg(error ? error.message : "المقعد اتقفل لمستوى " + n + " أو أعلى"); refreshRoomSeats();
  });
  if ($("mod-unlock")) $("mod-unlock").addEventListener("click", async function () {
    if (!currentRoom) return;
    const { error } = await sb.rpc("seat_lock_set", { p_room: currentRoom.id, p_seat: seatIdx(), p_kind: "" });
    msg(error ? error.message : "اتفتح قفل المقعد"); refreshRoomSeats();
  });
  if ($("mod-mute10")) $("mod-mute10").addEventListener("click", async function () {
    const uid = occupant(); if (!currentRoom) return;
    if (!uid) { msg("المقعد فارغ"); return; }
    const { error } = await sb.rpc("mod_mute_temp", { p_room: currentRoom.id, p_user: uid, p_minutes: 10 });
    msg(error ? error.message : "كُتم 10 دقائق"); refreshRoomSeats();
  });
  if ($("mod-kick10")) $("mod-kick10").addEventListener("click", async function () {
    const uid = occupant(); if (!currentRoom) return;
    if (!uid) { msg("المقعد فارغ"); return; }
    const ok = await uiConfirm("أطرد الموجود في هذا المقعد من الغرفة 10 دقائق؟", { title: "طرد مؤقت", danger: true, ok: "طرد" });
    if (!ok) return;
    const { error } = await sb.rpc("mod_kick_temp", { p_room: currentRoom.id, p_user: uid, p_minutes: 10 });
    msg(error ? error.message : "طُرد 10 دقائق"); refreshRoomSeats();
  });
  if ($("room-chatlock-5")) $("room-chatlock-5").addEventListener("click", async function () {
    if (!currentRoom) return;
    const keepOther = (roomState && roomState.mic_locked_until && new Date(roomState.mic_locked_until).getTime() > Date.now()) ? Math.max(1, Math.ceil((new Date(roomState.mic_locked_until).getTime() - Date.now()) / 60000)) : 0;
    const { error } = await sb.rpc("room_state_set", { p_room: currentRoom.id, p_chat_min: 5, p_mic_min: keepOther });
    msg(error ? error.message : "الدردشة مكتومة 5 دقائق"); const { data } = await sb.from("room_state").select("chat_locked_until, mic_locked_until").eq("room_id", currentRoom.id).maybeSingle(); roomState = data || null; renderRoomState();
  });
  if ($("room-miclock-5")) $("room-miclock-5").addEventListener("click", async function () {
    if (!currentRoom) return;
    const keepOther = (roomState && roomState.chat_locked_until && new Date(roomState.chat_locked_until).getTime() > Date.now()) ? Math.max(1, Math.ceil((new Date(roomState.chat_locked_until).getTime() - Date.now()) / 60000)) : 0;
    const { error } = await sb.rpc("room_state_set", { p_room: currentRoom.id, p_chat_min: keepOther, p_mic_min: 5 });
    msg(error ? error.message : "الغرفة استماع فقط 5 دقائق"); const { data } = await sb.from("room_state").select("chat_locked_until, mic_locked_until").eq("room_id", currentRoom.id).maybeSingle(); roomState = data || null; renderRoomState();
  });
  if ($("room-unlock-all")) $("room-unlock-all").addEventListener("click", async function () {
    if (!currentRoom) return;
    const { error } = await sb.rpc("room_state_set", { p_room: currentRoom.id, p_chat_min: 0, p_mic_min: 0 });
    msg(error ? error.message : "اتفك القفلين"); roomState = null; renderRoomState();
  });
})();
function roomSpeakingTick() {
  if (!currentRoom || !roomMic) return;
  let lvl = 0;
  try { lvl = roomMic.getVolumeLevel(); } catch (e) { lvl = 0; }
  const on = lvl > 0.06 && !seatMuted;
  if (on !== speakingUsers.has(me.id)) {
    if (on) speakingUsers.add(me.id); else speakingUsers.delete(me.id);
    if (roomChan2) roomChan2.send({ type: "broadcast", event: "speaking", payload: { user_id: me.id, on: on } });
    renderSeats();
  }
}
function renderSeats() {
  const box = $("seats-grid"); if (!box || !currentRoom) return;
  const state = roomChan2 ? roomChan2.presenceState() : {};
  const occupants = [];
  for (const k of Object.keys(state)) for (const p of state[k]) occupants.push(p);
  box.innerHTML = "";
  for (let i = 0; i < currentRoom.seats; i++) {
    const row = roomSeats.get(i);
    const seat = document.createElement("div"); seat.className = "seat" + (row ? " taken" : "");
    if (row) {
      const prof = roomProfiles.get(row.user_id) || {};
      const nm0 = prof.display_name || "مستخدم";
      const av = document.createElement("div"); av.className = "avatar"; setAvatar(av, prof.avatar_url, prof.avatar || nm0.slice(0, 1));
      const perks = lvlPerks(row.user_id);
      if (perks.hl) seat.classList.add("hl");
      if (perks.frame) { av.classList.add("frame"); av.style.setProperty("--lvlc", perks.frame.color); }
      const nm = document.createElement("b"); nm.textContent = nm0 + (row.user_id === currentRoom.owner ? " (صاحب الغرفة)" : roomMods.has(row.user_id) ? " (مشرف)" : "") + lvlBadges(row.user_id); nm.style.fontSize = ".8rem";
      const mic = document.createElement("span"); mic.className = "ic"; mic.setAttribute("aria-hidden", "true"); mic.innerHTML = ICONS[row.muted ? "mute" : "mic"];
      seat.append(av, nm, mic);
      if (row.mute_until && new Date(row.mute_until).getTime() > Date.now()) { const mu = document.createElement("small"); mu.className = "sub"; mu.textContent = "مكتوم " + Math.ceil((new Date(row.mute_until).getTime() - Date.now()) / 60000) + " د"; seat.appendChild(mu); }
      seat.setAttribute("role", "button");
      if (speakingUsers.has(row.user_id)) { seat.classList.add("speaking"); const spk = document.createElement("small"); spk.className = "sub speaking-lbl"; spk.textContent = "يتحدث"; seat.appendChild(spk); }
      if (row.user_id === me.id) {
        seat.setAttribute("aria-label", "مقعدك — زر " + (seatMuted ? "فتح" : "كتم") + " المايك" + (speakingUsers.has(row.user_id) ? " — يتحدث" : ""));
        seat.addEventListener("click", toggleMuteSeat);
      } else {
        seat.setAttribute("aria-label", "مقعد " + (i + 1) + ": " + nm0 + (lvlNames(row.user_id) ? " — " + lvlNames(row.user_id) : "") + (row.muted ? " صامت" : "") + (speakingUsers.has(row.user_id) ? " — يتحدث" : "") + " — خيارات العضو");
        seat.addEventListener("click", () => openSeatMenu(row, prof));
      }
    } else {
      const lkk = seatLocks.get(i);
      const t = document.createElement("span"); t.className = "sub";
      t.textContent = lkk ? (lkk.kind === "password" ? "مقفول بكلمة سر" : "مقفول لمستوى " + (lkk.level || 0)) : "فارغ";
      const b = document.createElement("button"); b.className = "secondary"; b.textContent = "الجلوس"; b.style.padding = ".35rem .7rem";
      b.setAttribute("aria-label", (lkk ? "المقعد " + (i + 1) + " مغلق، محاولة الجلوس" : "الجلوس في المقعد " + (i + 1)));
      b.addEventListener("click", (e) => { e.stopPropagation(); takeSeat(i); });
      seat.append(t, b);
    }
    box.appendChild(seat);
  }
  const seatedIds = new Set([...roomSeats.values()].map((r) => r.user_id));
  const listeners = occupants.filter((o) => !seatedIds.has(o.id) && !myBlocks.has(o.id) && !roomBans.has(o.id));
  const lb = $("room-listeners");
  lb.textContent = listeners.length ? "يستمعون الآن: " + listeners.map((o) => o.name || "مستخدم").join("، ") : "لا يوجد أحد يستمع الآن";
  if ($("room-mod-box")) $("room-mod-box").hidden = !amRoomMod();
  if (amRoomMod()) {
    for (const o of listeners) {
      if (o.id === me.id) continue;
      const bi = document.createElement("button"); bi.className = "secondary"; bi.style.padding = ".2rem .6rem"; bi.style.fontSize = ".8rem";
      bi.textContent = "عيّن " + (o.name || "مستخدم");
      bi.setAttribute("aria-label", "إرسال دعوة مقعد إلى " + (o.name || "مستخدم"));
      bi.addEventListener("click", async () => {
        await roomChan2.send({ type: "broadcast", event: "seat-invite", payload: { to: o.id, name: myName } });
        alert("اتبعتت الدعوة لـ " + (o.name || "المستخدم"));
      });
      lb.appendChild(bi);
    }
  }
}

let seatLocks = new Map(), roomState = null;
async function takeSeat(i) {
  if (roomSeats.has(i) && roomSeats.get(i).user_id !== me.id) { alert("هذا المقعد محجوز"); return; }
  const lk = seatLocks.get(i);
  let pw = null;
  if (lk && lk.kind === "level" && (typeof myRank === "number" ? myRank : 0) < (lk.level || 0)) { alert("هذا المقعد مخصص للمستوى " + (lk.level || 0) + " أو أعلى. مستواك " + (typeof myRank === "number" ? myRank : 0) + "."); return; }
  if (lk && lk.kind === "password") {
    pw = await uiAsk("كتابة كلمة سر المقعد رقم " + (i + 1), { title: "المقعد مقفول", ok: "الجلوس" });
    if (pw == null) return;
  }
  const { error } = await sb.rpc("take_seat", { p_room: currentRoom.id, p_seat: i, p_password: pw });
  if (error) { alert(error.message); return; }
  const micOk = await ensureMedia(["mic"]);
  if (!micOk) { await sb.rpc("set_seat_muted", { p_room: currentRoom.id, p_muted: true }); }
  if (roomClient && !roomMic && micOk) {
    try {
      roomMic = await Promise.race([
        AgoraRTC.createMicrophoneAudioTrack(),
        new Promise((_, rej) => setTimeout(() => rej(new Error("mic-timeout")), 6000)),
      ]);
      if (seatMuted) await roomMic.setMuted(true);
      await roomClient.publish([roomMic]);
    } catch (e) {
      roomMic = null;
      await sb.rpc("set_seat_muted", { p_room: currentRoom.id, p_muted: true });
      alert("المتصفح غير قادر على الوصول إلى الميكروفون، ستبقى بدون صوت");
    }
  }
  await refreshRoomSeats();
}
async function toggleMuteSeat() {
  if (mySeat == null) return;
  const nm = !seatMuted;
  await sb.rpc("set_seat_muted", { p_room: currentRoom.id, p_muted: nm });
  seatMuted = nm;
  if (roomMic) { try { await roomMic.setMuted(seatMuted); } catch (e) {} }
  await refreshRoomSeats();
}
async function openSeatMenu(row, prof) {
  const nm0 = prof.display_name || "هذا المستخدم";
  if (!amRoomMod()) {
    if (await uiConfirm(nm0 + " — تبلغ عنه؟", { ok: "إبلاغ" })) {
      const reason = (await uiAsk("سبب البلاغ (اختياري):", { title: "إبلاغ عن " + nm0, ok: "إرسال" })) || "";
      sb.rpc("report_user", { p_target: row.user_id, p_reason: reason }).then(() => uiSay("وصل البلاغ إلى الإدارة. شكرًا."));
    } else if (await uiConfirm("تحظر " + nm0 + "؟ لن يستطيع محادثتك أو رؤيتك.", { ok: "حظر", danger: true })) {
      sb.rpc("block_user", { p_target: row.user_id }).then(async () => { await refreshBlocks(); renderSeats(); });
    }
    return;
  }
  const menu = $("seat-menu"); const ttl = $("seat-menu-title");
  ttl.textContent = nm0 + (row.user_id === currentRoom.owner ? " — صاحب الغرفة" : roomMods.has(row.user_id) ? " — مشرف" : "");
  $("seat-menu-mute").innerHTML = svgIc(row.muted ? "mic" : "mute") + (row.muted ? " فك الكتم" : " كتم");
  $("seat-menu-mod").textContent = roomMods.has(row.user_id) ? "إزالة الإشراف" : "تعيين مشرف";
  const isOwner = row.user_id === currentRoom.owner;
  $("seat-menu-kick").hidden = isOwner && myRole !== "admin";
  $("seat-menu-ban").hidden = isOwner && myRole !== "admin";
  $("seat-menu-mod").hidden = !(myRole === "admin" || currentRoom.owner === me.id) || isOwner;
  menu.dataset.target = row.user_id; menu.dataset.muted = row.muted ? "1" : "";
  menu.dataset.name = nm0;
  menu.hidden = false;
}
$("seat-menu-close").addEventListener("click", () => { $("seat-menu").hidden = true; });
$("seat-menu-mute").addEventListener("click", async () => {
  const menu = $("seat-menu");
  await sb.rpc("mod_set_muted", { p_room: currentRoom.id, p_user: menu.dataset.target, p_muted: !menu.dataset.muted });
  menu.hidden = true;
});
$("seat-menu-kick").addEventListener("click", async () => {
  const menu = $("seat-menu");
  const { error } = await sb.rpc("mod_kick_seat", { p_room: currentRoom.id, p_user: menu.dataset.target });
  if (error) alert(error.message);
  menu.hidden = true;
});
$("seat-menu-ban").addEventListener("click", async () => {
  const menu = $("seat-menu");
  if (!(await uiConfirm("تطرد " + menu.dataset.name + " من الغرفة؟ لن يستطيع دخولها مرة أخرى إلا إذا ألغيت الحظر.", { ok: "طرد", danger: true }))) return;
  const { error } = await sb.rpc("mod_kick_room", { p_room: currentRoom.id, p_user: menu.dataset.target });
  if (error) alert(error.message);
  menu.hidden = true;
});
$("seat-menu-mod").addEventListener("click", async () => {
  const menu = $("seat-menu");
  const isMod = roomMods.has(menu.dataset.target);
  const { error } = await sb.rpc(isMod ? "room_mod_remove" : "room_mod_add", { p_room: currentRoom.id, p_user: menu.dataset.target });
  if (error) alert(error.message);
  await refreshRoomMods();
  menu.hidden = true;
});
$("seat-menu-report").addEventListener("click", async () => {
  const menu = $("seat-menu");
  const reason = (await uiAsk("سبب البلاغ (اختياري):", { title: "إبلاغ", ok: "إرسال" })) || "";
  await sb.rpc("report_user", { p_target: menu.dataset.target, p_reason: reason });
  uiSay("وصل البلاغ إلى الإدارة. شكرًا.");
  menu.hidden = true;
});
function appendRoomChat(m) {
  const box = $("room-chat-list"); if (!box || !currentRoom) return;
  if (box.dataset.loaded !== "1") return;
  const d = document.createElement("div"); d.className = "m" + (m.sender === me.id ? " mine" : "");
  if (m.id) d.setAttribute("data-mid", m.id);
  const sm = document.createElement("small"); sm.textContent = m.sender_name || "مستخدم";
  if (!(m.reply_body && m.reply_name && m.reply_name === sm.textContent)) d.appendChild(sm);
  decorateName(sm, m.sender, m.sender_name || "مستخدم");
  const rq = msgQuoteEl(m, "room");
  if (rq) d.appendChild(rq);
  d.appendChild(document.createTextNode(m.body || ""));
  d.appendChild(replyMini(m, "room"));
  box.appendChild(d);
  box.scrollTop = box.scrollHeight;
}
async function loadRoomChat(roomId) {
  const box = $("room-chat-list"); box.innerHTML = ""; box.dataset.loaded = "";
  const { data } = await sb.from("messages").select("id, sender, sender_name, body, created_at, reply_to, reply_body, reply_name").eq("room", "rm_" + roomId).order("created_at", { ascending: false }).limit(50);
  box.dataset.loaded = "1";
  for (const m of (data || []).reverse()) appendRoomChat(m);
}
$("room-chat-send").addEventListener("click", async () => {
  const inp = $("room-chat-input");
  const body = inp.value.trim();
  if (!body || !currentRoom) return;
  const fr = msgFilterReason(body);
  if (fr) { say("room-chat-msg", msgFilterText(fr)); return; }
  inp.value = "";
  const isReply = replyCtx && replyCtx.scope === "room" ? replyCtx : null; clearReply("room"); const { error } = await sb.from("messages").insert({ room: "rm_" + currentRoom.id, sender: me.id, sender_name: myName, body: body.slice(0, 300), reply_to: isReply ? isReply.id : null, reply_body: isReply ? isReply.body : null, reply_name: isReply ? isReply.name : null });
  if (error) alert(error.message);
});
$("room-chat-input").addEventListener("keydown", (e) => { if (e.key === "Enter") $("room-chat-send").click(); });

async function leaveSeatAudio() {
  if (roomMic && roomClient) { try { await roomClient.unpublish([roomMic]); roomMic.close(); } catch (e) {} roomMic = null; }
}
$("seat-leave").addEventListener("click", async () => {
  await leaveSeatAudio();
  if (currentRoom) await sb.rpc("leave_seat", { p_room: currentRoom.id });
  mySeat = null; seatMuted = false;
  $("seat-leave").hidden = true;
  await refreshRoomSeats();
});
async function forceLeaveRoom() {
  if (currentRoom) { try { await sb.rpc("leave_room", { p_room: currentRoom.id }); } catch (e) {} }
  await leaveSeatAudio();
  if (roomClient) { try { await roomClient.leave(); } catch (e) {} roomClient = null; }
  if (roomChan2) { sb.removeChannel(roomChan2); roomChan2 = null; }
  speakingUsers.clear(); if (speakingTick) { clearInterval(speakingTick); speakingTick = null; }
  currentRoom = null; mySeat = null; seatMuted = false;
  $("seat-leave").hidden = true;
  showView("rooms");
}
$("room-leave").addEventListener("click", async () => {
  if (currentRoom) await sb.rpc("leave_seat", { p_room: currentRoom.id });
  await forceLeaveRoom();
});


/* ============================================================
   قائمة الخروج من الغرفة: إبلاغ / تصغير / خروج
   زر «رجوع» داخل الغرفة يفتح القائمة بدل الخروج المباشر.
   «تصغير» يخفي شاشة الغرفة ويُبقي الصوت شغالًا مع شريط أسفل الشاشة،
   والضغط على الشريط يعيد الغرفة.
   ============================================================ */
(function () {
  var sheet = null, mini = null;

  function buildSheet() {
    if (sheet) return sheet;
    sheet = document.createElement("div");
    sheet.id = "room-exit-sheet";
    sheet.className = "modal";
    sheet.style.cssText = "position:fixed; inset:0; z-index:80; align-items:center; justify-content:center; padding:1rem; display:none";
    sheet.style.display = "none";
    sheet.innerHTML =
      '<div class="card" role="dialog" aria-modal="true" aria-labelledby="rx-title">' +
        '<h2 id="rx-title">الغرفة</h2>' +
        '<p class="sub">التصغير يُبقي الصوت شغالًا مع شريط أسفل الشاشة.</p>' +
        '<button id="rx-min" class="full" type="button">' + svgIc("down") + ' تصغير</button>' +
        '<button id="rx-leave" class="full secondary danger-soft" type="button"><span class="ic" aria-hidden="true"><svg viewBox="0 0 24 24"><path d="M15 4h4v16h-4"/><path d="M10 8l-4 4 4 4"/><path d="M6 12h9"/></svg></span> خروج</button>' +
        '<button id="rx-report" class="full secondary danger-soft" type="button">' + svgIc("flag") + ' إبلاغ</button>' +
        '<button id="rx-cancel" class="full quiet" type="button">' + svgIc("x") + ' إلغاء</button>' +
      '</div>';
    document.body.appendChild(sheet);
    sheet.addEventListener("click", function (e) { if (e.target === sheet) sheet.style.display = "none"; });
    sheet.querySelector("#rx-cancel").addEventListener("click", function () { sheet.style.display = "none"; });
    sheet.querySelector("#rx-min").addEventListener("click", function () { sheet.style.display = "none"; minimizeRoom(); });
    sheet.querySelector("#rx-leave").addEventListener("click", function () {
      sheet.style.display = "none";
      doLeave();
    });
    sheet.querySelector("#rx-report").addEventListener("click", async function () {
      sheet.style.display = "none";
      if (!currentRoom) return;
      var reason = (await uiAsk("سبب البلاغ (اختياري):", { title: "إبلاغ عن غرفة", ok: "إرسال" })) || "";
      var full = "بلاغ عن غرفة: " + (currentRoom.name || "") + (reason ? " — " + reason : "");
      await sb.rpc("report_user", { p_target: currentRoom.owner, p_reason: full.slice(0, 300) });
      uiSay("وصل البلاغ إلى الإدارة. شكرًا.");
    });
    return sheet;
  }

  function buildMini() {
    if (mini) return mini;
    mini = document.createElement("div");
    mini.id = "room-mini";
    mini.style.cssText = "position:fixed; inset-inline:10px; bottom:94px; z-index:60; display:none; gap:.4rem; align-items:center; background:linear-gradient(180deg,#CE6037,#A8431F); color:#FFF7F1; border-radius:16px; padding:.45rem .5rem; box-shadow:0 10px 24px rgba(0,0,0,.28)";
    mini.innerHTML =
      '<button id="room-mini-open" type="button" style="all:unset; flex:1; display:flex; align-items:center; gap:.5rem; cursor:pointer; padding:.35rem .4rem; font-weight:700">' +
        '<span id="room-mini-name">الغرفة</span>' +
      '</button>' +
      '<button id="room-mini-leave" type="button" style="all:unset; cursor:pointer; padding:.4rem .7rem; border-radius:12px; background:rgba(0,0,0,.18); font-size:.8rem; font-weight:700">خروج</button>';
    document.body.appendChild(mini);
    mini.querySelector("#room-mini-open").addEventListener("click", restoreRoom);
    mini.querySelector("#room-mini-leave").addEventListener("click", function () { doLeave(); });
    return mini;
  }

  function minimizeRoom() {
    var v = document.getElementById("view-room");
    if (!v || v.hidden) return;
    buildMini();
    document.getElementById("room-mini-name").textContent = (currentRoom && currentRoom.name) || "الغرفة";
    v.hidden = true;
    mini.style.display = "flex";
    try { if (typeof showView === "function") showView("rooms"); } catch (e) {}
  }

  function restoreRoom() {
    var v = document.getElementById("view-room");
    if (!v) return;
    buildMini();
    mini.style.display = "none";
    v.hidden = false;
    try { if (typeof applyViewTheme === "function") applyViewTheme("room"); } catch (e) {}
    window.scrollTo(0, 0);
  }

  window.openRoomExitSheet = function () { var s2 = buildSheet(); s2.style.display = "flex"; };

  /* زر «رجوع» داخل الغرفة يفتح القائمة، ويُمنع الخروج المباشر */
  document.addEventListener("click", function (e) {
    var t = e.target;
    var btn = t && t.closest ? t.closest("#side-back") : null;
    if (!btn) return;
    var v = document.getElementById("view-room");
    if (!v || v.hidden) return;
    e.preventDefault();
    e.stopImmediatePropagation();
    window.openRoomExitSheet();
  }, true);

  /* الخروج الحقيقي: نسمح بضغطة واحدة مقصودة، وأي ضغطة تانية (زي زر رجوع الجهاز)
     بتفتح القائمة بدل ما تخرج على طول */
  var allowLeave = false;
  function doLeave() {
    allowLeave = true;
    var b = document.getElementById("room-leave");
    if (b) b.click();
    setTimeout(function () { allowLeave = false; }, 400);
    if (mini) mini.style.display = "none";
  }
  /* زر رجوع الجهاز: لو إحنا جوه غرفة، نرجّع شاشتها ونفتح القائمة بدل الخروج */
  window.addEventListener("popstate", function () {
    setTimeout(function () {
      try {
        if (!currentRoom) return;
        var m = document.getElementById("room-mini");
        if (m && m.style.display === "flex") return;
        var v = document.getElementById("view-room");
        if (!v) return;
        v.hidden = false;
        try { if (typeof applyViewTheme === "function") applyViewTheme("room"); } catch (e) {}
        window.openRoomExitSheet();
      } catch (e) {}
    }, 90);
  });

  var leaveBtn = document.getElementById("room-leave");
  if (leaveBtn) {
    leaveBtn.addEventListener("click", function (e) {
      if (allowLeave) return;
      e.preventDefault();
      e.stopImmediatePropagation();
      window.openRoomExitSheet();
    }, true);
  }
})();
