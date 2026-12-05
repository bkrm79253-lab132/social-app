/* ============================================================
   js/10-gifts-media-chat.js - الهدايا وأقفال المستويات والوسائط وإرسال الرسايل
   Gifts, level gates, media and sending messages
   Gift catalog and gift window, gates (loadGates), photo and voice messages, admin extras, sendMsg, incoming message notice.
   
   ملاحظة: ملفات js/ بتتحمّل بالترتيب (01 ثم 02 ...) من app.html وكلها في نفس النطاق العام.
   Note: the files in js/ load in numeric order from app.html and share one global scope.
   ============================================================ */
// ---------- gifts, greetings, level gates, media ----------
const GIFT_ICONS = {
  heart:'<path d="M12 21s-8-5-8-11a4.500 4.500 0 0 1 8-2.600A4.500 4.500 0 0 1 20 10c0 6-8 11-8 11z"/>',
  kiss:'<path d="M3 12c3-4 6-4 9-2 3-2 6-2 9 2-3 5-6 6-9 6s-6-1-9-6z"/><path d="M3 12h18"/>',
  rose:'<circle cx="12" cy="8" r="4"/><path d="M12 12v9"/><path d="M12 17c2-3 4-3 5-3"/>',
  coffee:'<path d="M5 9h11v5a5 5 0 0 1-5 5H10a5 5 0 0 1-5-5z"/><path d="M16 11h2a2 2 0 0 1 0 4h-2"/><path d="M8 4v2M12 4v2"/>',
  cake:'<path d="M4 20h16v-6H4z"/><path d="M6 14v-3h12v3"/><path d="M12 11V7"/><path d="M12 5v.5"/>',
  teddy:'<circle cx="12" cy="13" r="6"/><circle cx="7" cy="7" r="2.500"/><circle cx="17" cy="7" r="2.500"/><path d="M10 12v.5M14 12v.5"/>',
  ring:'<circle cx="12" cy="15" r="5"/><path d="M9 6l3-3 3 3-3 3z"/>',
  crown:'<path d="M3 18l2-10 5 5 2-7 2 7 5-5 2 10z"/>',
  car:'<path d="M3 15l2-5h14l2 5v3H3z"/><path d="M7 18v2M17 18v2"/>',
  diamond:'<path d="M6 4h12l4 6-10 11L2 10z"/><path d="M2 10h20"/>',
  rocket:'<path d="M12 2c4 3 5 8 3 14H9C7 10 8 5 12 2z"/><path d="M9 16l-3 4M15 16l3 4"/><path d="M12 8v.5"/>',
  castle:'<path d="M3 21V9h3V6h3v3h6V6h3v3h3v12z"/><path d="M10 21v-5h4v5"/>'
};
function giftSvg(icon) { return '<svg viewBox="0 0 24 24" aria-hidden="true">' + (GIFT_ICONS[icon] || GIFT_ICONS.heart) + '</svg>'; }
let giftCat = [], myRank = 0, gates = {};
async function loadGiftCat() {
  if (giftCat.length) return giftCat;
  const { data } = await sb.from("gift_catalog").select("id,name_ar,icon,price,sort").eq("active", true).order("sort");
  giftCat = data || []; return giftCat;
}
const MEDIA_RE = /^\[?\[?(img|voice):([A-Za-z0-9_\-]+\/[0-9a-fA-F-]{36}\.(?:jpg|png|webp|webm|m4a|ogg|mp4))\]?\]?$/;
function renderBody(el, m) {
  const body = m.body || "";
  const mm = MEDIA_RE.exec(body);
  if (mm) {
    el.className = "msg-media"; el.textContent = mm[1] === "img" ? "جارٍ تحميل الصورة..." : "جارٍ تحميل الرسالة الصوتية...";
    sb.storage.from("dm-media").createSignedUrl(mm[2], 3600).then(({ data }) => {
      if (!data || !data.signedUrl) { el.textContent = "الملف غير متاح."; return; }
      el.textContent = "";
      if (mm[1] === "img") { const i = document.createElement("img"); i.className = "media-img"; i.src = data.signedUrl; i.alt = "صورة مُرسَلة في الدردشة"; el.appendChild(i); }
      else { el.appendChild(voicePlayer(data.signedUrl)); }
    });
    return;
  }
  if (body.startsWith("هدية: ")) {
    const rest = body.slice(6);
    const g = giftCat.find((x) => rest.startsWith(x.name_ar));
    el.className = "msg-gift";
    const t = document.createElement("span"); t.textContent = body;
    if (g) el.innerHTML = giftSvg(g.icon);
    else loadGiftCat().then((c) => { const g2 = c.find((x) => rest.startsWith(x.name_ar)); if (g2 && !el.querySelector("svg")) el.insertAdjacentHTML("afterbegin", giftSvg(g2.icon)); });
    el.appendChild(t);
    return;
  }
  el.textContent = body;
}

let currentVoice = null;
function fmtTime(sec) {
  if (!Number.isFinite(sec) || sec < 0) sec = 0;
  const m = Math.floor(sec / 60), r = Math.floor(sec % 60);
  return m + ":" + (r < 10 ? "0" + r : r);
}
window.voicePlayer = function voicePlayer(url) {
  const wrap = document.createElement("div");
  wrap.className = "voice-msg";
  const btn = document.createElement("button");
  btn.type = "button"; btn.className = "voice-btn";
  btn.setAttribute("aria-label", "تشغيل الرسالة الصوتية");
  btn.innerHTML = '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M8 5l11 7-11 7z"/></svg>';
  const bar = document.createElement("div"); bar.className = "voice-bar";
  const fill = document.createElement("i"); fill.className = "voice-fill"; bar.appendChild(fill);
  const tm = document.createElement("small"); tm.className = "voice-time"; tm.textContent = "0:00";
  const a = new Audio();
  a.preload = "metadata";
  a.src = url;
  const setIcon = (playing) => {
    btn.classList.toggle("playing", playing);
    btn.innerHTML = playing
      ? '<svg viewBox="0 0 24 24" aria-hidden="true"><rect x="7" y="5" width="4" height="14"/><rect x="14" y="5" width="4" height="14"/></svg>'
      : '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M8 5l11 7-11 7z"/></svg>';
    btn.setAttribute("aria-label", playing ? "إيقاف الرسالة الصوتية مؤقتًا" : "تشغيل الرسالة الصوتية");
  };
  btn.addEventListener("click", () => {
    if (currentVoice && currentVoice !== a) { try { currentVoice.pause(); } catch (e) {} }
    currentVoice = a;
    if (a.paused) {
      const pr = a.play();
      if (pr && pr.catch) pr.catch(() => { setIcon(false); });
    } else { a.pause(); }
  });
  a.addEventListener("play", () => setIcon(true));
  a.addEventListener("pause", () => setIcon(false));
  a.addEventListener("ended", () => { setIcon(false); a.currentTime = 0; fill.style.width = "0%"; tm.textContent = fmtTime(a.duration); });
  a.addEventListener("loadedmetadata", () => { tm.textContent = fmtTime(a.duration); });
  a.addEventListener("timeupdate", () => {
    const d = a.duration || 0;
    fill.style.width = d ? Math.min(100, (a.currentTime / d) * 100) + "%" : "0%";
    tm.textContent = fmtTime(a.currentTime);
  });
  wrap.append(btn, bar, tm);
  return wrap;
};

function setLbl(b, t) { b.setAttribute("aria-label", t); b.dataset.i18narialabel = t; }
function levelMsg(feature) { const need = gates[feature] || 0; return "تُفتح هذه الميزة من المستوى " + need + ". مستواك الآن " + myRank + "."; }
async function loadGates() {
  const [{ data: st }, { data: rk }] = await Promise.all([sb.from("app_settings").select("key,value").like("key", "gate_%"), sb.rpc("my_level_rank")]);
  gates = {}; (st || []).forEach((r) => { gates[r.key.replace("gate_", "")] = parseInt(r.value, 10) || 0; });
  myRank = typeof rk === "number" ? rk : 0;
}
let greetCache = null;
async function refreshChatExtras(name) {
  const isDm = name.startsWith("dm_");
  const row = $("greet-row"); if (row) row.hidden = !isDm;
  if (!isDm) return;
  loadGiftCat();
  await loadGates();
  const map = { "dm-vcall": ["voice_call", "مكالمة صوت"], "dm-xcall": ["video_call", "مكالمة فيديو"], "dm-photo": ["photo", "إرسال صورة"], "dm-rec": ["voice_msg", "تسجيل رسالة صوتية"] };
  Object.keys(map).forEach((id) => {
    const b = $(id); if (!b) return;
    const [f, label] = map[id];
    const locked = myRank < (gates[f] || 0);
    b.classList.toggle("locked", locked);
    setLbl(b, locked ? label + "، مقفولة. تتفتح من مستوى " + (gates[f] || 0) : label);
    const old = b.querySelector(".lock"); if (old) old.remove();
    if (locked) b.insertAdjacentHTML("beforeend", '<span class="lock" aria-hidden="true"><svg viewBox="0 0 24 24"><rect x="5" y="11" width="14" height="9" rx="2"/><path d="M8 11V8a4 4 0 0 1 8 0v3"/></svg></span>');
  });
  { const oid = otherOfDm(); dmPartnerGender = null; if (oid) { const { data: opg } = await sb.from("profiles").select("gender").eq("id", oid).maybeSingle(); dmPartnerGender = (opg && opg.gender) || null; } } if (!greetCache) { const { data } = await sb.from("greetings").select("text_ar,gender").eq("active", true).order("sort"); greetCache = data || []; }
  row.innerHTML = "";
  greetCache.filter((x) => (x.gender || "m") === (dmPartnerGender === "female" ? "f" : "m")).forEach((g) => { const b = document.createElement("button"); b.type = "button"; b.textContent = g.text_ar; b.setAttribute("aria-label", "تحية جاهزة: " + g.text_ar); b.addEventListener("click", () => { $("body").value = g.text_ar; $("body").focus(); }); row.appendChild(b); });
}
function otherOfDm() { return (room || "").replace("dm_", "").split("_").find((x) => x !== me.id); }
function gated(feature) { if (myRank < (gates[feature] || 0)) { say("chat-status", levelMsg(feature)); return true; } return false; }

// gift modal
let giftCtx = null, giftSel = null;
async function openGift(ctx) {
  giftCtx = ctx; giftSel = null; say("gift-status", "");
  const cat = await loadGiftCat();
  const grid = $("gift-grid"); grid.innerHTML = "";
  cat.forEach((g) => {
    const b = document.createElement("button"); b.type = "button"; b.setAttribute("aria-pressed", "false");
    b.setAttribute("aria-label", g.name_ar + "، " + g.price);
    b.innerHTML = giftSvg(g.icon) + "<span></span><small></small>";
    b.querySelector("span").textContent = g.name_ar; b.querySelector("small").textContent = g.price;
    b.addEventListener("click", () => { giftSel = g.id; grid.querySelectorAll("button").forEach((x) => x.setAttribute("aria-pressed", x === b ? "true" : "false")); });
    grid.appendChild(b);
  });
  const tb = $("gift-target-box"), sel = $("gift-target");
  if (ctx.scope === "dm") { tb.hidden = true; say("gift-title", "هدية لـ " + (ctx.name || "الشخص")); }
  else {
    tb.hidden = false; say("gift-title", "هدية في الغرفة");
    sel.innerHTML = ""; const o = document.createElement("option"); o.value = "room"; o.textContent = "الغرفة كلها"; sel.appendChild(o);
    const { data: seats } = await sb.from("room_seats").select("user_id").eq("room_id", ctx.room);
    const ids = (seats || []).map((x) => x.user_id).filter((x) => x && x !== me.id);
    if (ids.length) {
      const { data: ps } = await sb.from("profiles").select("id,display_name").in("id", ids);
      (ps || []).forEach((p) => { const op = document.createElement("option"); op.value = p.id; op.textContent = "على المايك: " + (p.display_name || "مستخدم"); sel.appendChild(op); });
    }
  }
  $("gift-modal").hidden = false; $("gift-grid").querySelector("button") && $("gift-grid").querySelector("button").focus();
}
$("gift-close").addEventListener("click", () => { $("gift-modal").hidden = true; });
$("gift-send").addEventListener("click", async () => {
  if (!giftSel) { say("gift-status", "يجب اختيار هدية أولًا"); return; }
  if (!giftCtx) return;
  let scope = giftCtx.scope, recv = giftCtx.receiver || null;
  if (scope === "room") { const v = $("gift-target").value; if (v !== "room") { scope = "seat"; recv = v; } }
  $("gift-send").disabled = true; say("gift-status", "بنبعت...");
  const { error } = await sb.rpc("send_gift", { p_gift: giftSel, p_scope: scope, p_room: giftCtx.room || null, p_receiver: recv });
  $("gift-send").disabled = false;
  if (error) { say("gift-status", "لم تُرسل الهدية: " + error.message); return; }
  say("gift-status", "تم إرسال الهدية"); refreshBalance();
});
$("dm-gift").addEventListener("click", () => { const o = otherOfDm(); if (o) openGift({ scope: "dm", receiver: o, name: $("chat-name").textContent }); });
$("room-gift-open").addEventListener("click", () => { if (currentRoom) openGift({ scope: "room", room: currentRoom.id }); });
(function initRoomInvite() {
  const box = $("room-invite-box"), list = $("room-invite-list");
  $("room-invite-open").addEventListener("click", async () => {
    if (!currentRoom) return;
    box.hidden = !box.hidden;
    if (box.hidden) return;
    say("room-invite-msg", "");
    list.innerHTML = '<p class="sub">بنحمّل...</p>';
    const { data, error } = await sb.rpc("room_invite_candidates", { p_room: currentRoom.id });
    list.innerHTML = "";
    if (error) { say("room-invite-msg", "تعذر جلب القائمة"); return; }
    if (!data || !data.length) { list.innerHTML = '<p class="sub">لا يوجد أحد يتابعك أو تتابعه حتى الآن.</p>'; return; }
    for (const p of data) {
      const b = document.createElement("button"); b.className = "full secondary";
      b.textContent = "ادعُ " + (p.display_name || "مستخدم");
      b.setAttribute("aria-label", "ادعُ " + (p.display_name || "مستخدم") + " للغرفة");
      b.addEventListener("click", async () => {
        b.disabled = true;
        const { data: res, error: e2 } = await sb.rpc("room_invite", { p_room: currentRoom.id, p_target: p.id });
        if (e2) { say("room-invite-msg", "تعذّر إرسال الدعوة"); b.disabled = false; return; }
        say("room-invite-msg", res === "ok" ? "تم إرسال الدعوة إلى " + (p.display_name || "المستخدم") : (res || "تعذّر إرسال الدعوة"));
        if (res === "ok") b.textContent = "تم الإرسال ✓";
      });
      list.appendChild(b);
    }
  });
})();


// calls from chat
function dmCall(mode, feature) {
  if (gated(feature)) return;
  const o = otherOfDm(); if (!o) return;
  let meta = null;
  try { Object.values(presence.presenceState()).forEach((arr) => arr.forEach((x) => { if (x.id === o) meta = x; })); } catch (e) {}
  if (!meta) { say("chat-status", "هذا الشخص ليس متصلًا الآن"); return; }
  invite(meta, mode);
}
$("dm-vcall").addEventListener("click", () => dmCall("voice", "voice_call"));
$("dm-xcall").addEventListener("click", () => dmCall("video", "video_call"));

// media upload
async function sendMedia(kind, blob, ext, mime) {
  const path = room + "/" + crypto.randomUUID() + "." + ext;
  const up = await sb.storage.from("dm-media").upload(path, blob, { contentType: mime });
  if (up.error) { say("chat-status", "الملف ماترفعش: " + up.error.message); return false; }
  const { error } = await sb.from("messages").insert({ room, body: "[[" + kind + ":" + path + "]]", sender: me.id, sender_name: myName });
  if (error) { say("chat-status", "تعذّر إرسال الرسالة. يمكن إعادة المحاولة."); return false; }
  say("chat-status", ""); refreshBalance(); return true;
}
$("dm-photo").addEventListener("click", () => { if (gated("photo")) return; $("dm-photo-file").click(); });
$("dm-photo-file").addEventListener("change", async () => {
  const f = $("dm-photo-file").files[0]; $("dm-photo-file").value = "";
  if (!f) return;
  const ext = { "image/jpeg": "jpg", "image/png": "png", "image/webp": "webp" }[f.type];
  if (!ext) { say("chat-status", "الصورة لازم تكون JPG أو PNG أو WebP"); return; }
  if (f.size > 5 * 1024 * 1024) { say("chat-status", "الصورة أكبر من 5 ميجا"); return; }
  say("chat-status", "بنبعت الصورة..."); await sendMedia("img", f, ext, f.type);
});
let recorder = null, recChunks = [], recTimer = null;
$("dm-rec").addEventListener("click", async () => {
  const b = $("dm-rec");
  if (recorder) { clearTimeout(recTimer); recorder.stop(); return; }
  if (gated("voice_msg")) return;
  if (!window.MediaRecorder || !navigator.mediaDevices) { say("chat-status", "هذا المتصفح لا يدعم التسجيل"); return; }
  if (!(await ensureMedia(["mic"]))) return;
  let st; try { st = await navigator.mediaDevices.getUserMedia({ audio: true }); } catch (e) { say("chat-status", "الميكروفون غير متاح"); return; }
  recChunks = []; recorder = new MediaRecorder(st);
  const mt = (recorder.mimeType || "audio/webm").split(";")[0];
  recorder.ondataavailable = (e) => { if (e.data && e.data.size) recChunks.push(e.data); };
  recorder.onstop = async () => {
    st.getTracks().forEach((t) => t.stop()); recorder = null;
    b.classList.remove("rec"); setLbl(b, "تسجيل رسالة صوتية");
    const type = mt.includes("mp4") ? "audio/mp4" : mt.includes("ogg") ? "audio/ogg" : "audio/webm";
    const ext = type === "audio/mp4" ? "m4a" : type === "audio/ogg" ? "ogg" : "webm";
    const blob = new Blob(recChunks, { type });
    if (blob.size < 1500) { say("chat-status", "التسجيل قصير جدًا"); return; }
    say("chat-status", "بنبعت الرسالة الصوتية..."); await sendMedia("voice", blob, ext, type);
  };
  recorder.start(); b.classList.add("rec"); setLbl(b, "إيقاف التسجيل وإرسال"); say("chat-status", "جارٍ التسجيل. النقر على الزر مرة أخرى يرسل التسجيل.");
  recTimer = setTimeout(() => { if (recorder) recorder.stop(); }, 60000);
});

// admin extras
async function renderAdminExtras() {
  const box = $("admin-gifts-list"); box.innerHTML = "";
  const { data } = await sb.from("gift_catalog").select("*").order("sort");
  (data || []).forEach((g) => {
    const r = document.createElement("div"); r.className = "gift-adm";
    r.innerHTML = giftSvg(g.icon) + '<input type="text" maxlength="30" aria-label="اسم الهدية" /><input type="number" min="1" max="10000" aria-label="سعر الهدية بالكوينز" style="max-width:6rem" /><label class="check-row"><input type="checkbox" aria-label="الهدية مفعّلة" /> مفعّلة</label><button class="secondary" aria-label="حفظ الهدية">حفظ</button>';
    const [nm, pr] = r.querySelectorAll("input[type=text],input[type=number]"); const ck = r.querySelector("input[type=checkbox]");
    nm.value = g.name_ar; pr.value = g.price; ck.checked = g.active;
    r.querySelector("button").addEventListener("click", async () => {
      const { error } = await sb.rpc("admin_upsert_gift", { p_id: g.id, p_name: nm.value.trim() || g.name_ar, p_icon: g.icon, p_price: parseInt(pr.value, 10), p_sort: g.sort, p_active: ck.checked });
      if (error) { uiSay("ماتحفظش: " + error.message); return; }
      giftCat = []; uiSay("اتحفظت");
    });
    box.appendChild(r);
  });
  const { data: gr } = await sb.from("greetings").select("text_ar,gender").order("sort");
  $("admin-greetings-m").value = (gr || []).filter((x) => (x.gender || "m") === "m").map((x) => x.text_ar).join("\n"); $("admin-greetings-f").value = (gr || []).filter((x) => x.gender === "f").map((x) => x.text_ar).join("\n");
  const { data: st } = await sb.from("app_settings").select("key,value").like("key", "gate_%");
  const gv = {}; (st || []).forEach((r) => { gv[r.key] = r.value; });
  const names = { gate_voice_call: "مكالمة صوت", gate_video_call: "مكالمة فيديو", gate_voice_msg: "رسالة صوتية", gate_photo: "إرسال صور" };
  const gb = $("admin-gates"); gb.innerHTML = "";
  Object.keys(names).forEach((k) => {
    const d = document.createElement("div"); d.className = "gift-adm";
    d.innerHTML = '<label style="flex:1"></label><input type="number" min="0" max="50" style="max-width:6rem" />';
    d.querySelector("label").textContent = names[k]; const inp = d.querySelector("input"); inp.id = "gate-" + k; inp.value = gv[k] || "0"; inp.setAttribute("aria-label", "أقل مستوى مطلوب لـ " + names[k]);
    gb.appendChild(d);
  });
}
$("admin-greetings-save").addEventListener("click", async () => {
  const linesM = $("admin-greetings-m").value.split("\n").map((x) => x.trim()).filter(Boolean).slice(0, 30); const linesF = $("admin-greetings-f").value.split("\n").map((x) => x.trim()).filter(Boolean).slice(0, 30);
  const r1 = await sb.rpc("admin_set_greetings", { p_lines: linesM, p_gender: "m" }); const r2 = await sb.rpc("admin_set_greetings", { p_lines: linesF, p_gender: "f" }); const error = r1.error || r2.error;
  say("admin-greetings-msg", error ? "ماتحفظش: " + error.message : "اتحفظت"); greetCache = null;
});
$("admin-gates-save").addEventListener("click", async () => {
  for (const k of ["gate_voice_call", "gate_video_call", "gate_voice_msg", "gate_photo"]) {
    const v = Math.max(0, Math.min(50, parseInt($("gate-" + k).value, 10) || 0));
    const { error } = await sb.rpc("admin_set_setting", { p_key: k, p_value: String(v) });
    if (error) { say("admin-gates-msg", "ماتحفظش: " + error.message); return; }
  }
  say("admin-gates-msg", "اتحفظت");
});

$("rnd-open").addEventListener("click", () => { const c = $("rnd-choice"); c.hidden = !c.hidden; $("rnd-open").setAttribute("aria-expanded", c.hidden ? "false" : "true"); if (!c.hidden) $("rnd-voice").focus(); });
$("send").addEventListener("click", sendMsg);
$("body").addEventListener("keydown", (e) => { if (e.key === "Enter") sendMsg(); });
async function sendMsg() {
  const body = $("body").value.trim();
  if (!body) return;
  if (room.startsWith("dm_") && myGender === "male" && myCredits < dmCostNow()) {
    say("chat-status", "رصيدك غير كافٍ لإرسال رسالة.");
    return;
  }
  const fr = msgFilterReason(body);
  if (fr) { say("chat-status", msgFilterText(fr)); return; }
  $("body").value = "";
  const { error } = await sb.from("messages").insert({ room, body, sender: me.id, sender_name: myName, reply_to: (replyCtx && replyCtx.scope === "dm") ? replyCtx.id : null, reply_body: (replyCtx && replyCtx.scope === "dm") ? replyCtx.body : null, reply_name: (replyCtx && replyCtx.scope === "dm") ? replyCtx.name : null }); clearReply("dm");;
  if (error) say("chat-status", "تعذّر إرسال الرسالة. يمكن إعادة المحاولة.");
  else { say("chat-status", ""); if (room.startsWith("dm_")) refreshBalance(); }
}

// incoming DM notice
function watchIncomingMessages() {
  dmChan = sb.channel("dm-watch")
    .on("postgres_changes", { event: "INSERT", schema: "public", table: "messages" }, (p) => {
      const m = p.new;
      if (m.room !== room && m.room.startsWith("dm_") && m.room.includes(me.id) && m.sender !== me.id && !myBlocks.has(m.sender)) {
        toastRoom = m.room;
        if (!$("view-messages").hidden && $("chat-box").hidden) { renderConvos(); }
        $("toast-text").textContent = "رسالة جديدة من " + (m.sender_name || "مستخدم");
        $("toast-modal").hidden = false;
        clearTimeout(toastTimer);
        toastTimer = setTimeout(() => { $("toast-modal").hidden = true; }, 7000);
        messagePing();
      }
    })
    .subscribe();
}
let toastTimer = null;
