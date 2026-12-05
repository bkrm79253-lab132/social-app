/* ============================================================
   js/11-dialogs-settings-boot.js - نوافذ الحوار والإعدادات وبدء التطبيق
   Dialogs, settings and app start
   uiDialog (replaces prompt/confirm/alert), edit profile, ring and sound, notification toggles, theme and video filters, and the final init() call.
   
   ملاحظة: ملفات js/ بتتحمّل بالترتيب (01 ثم 02 ...) من app.html وكلها في نفس النطاق العام.
   Note: the files in js/ load in numeric order from app.html and share one global scope.
   ============================================================ */
// ---------- in-app dialogs (بديل prompt/confirm/alert) ----------
let dlgResolve = null;
let dlgReturn = null;
function uiDialog(o) {
  return new Promise((resolve) => {
    dlgResolve = resolve;
    dlgReturn = document.activeElement;
    $("dlg-title").textContent = o.title || "تأكيد";
    $("dlg-text").textContent = o.text || "";
    const inp = $("dlg-input");
    inp.hidden = !o.input;
    inp.value = o.value || "";
    inp.setAttribute("aria-label", o.title || "الإدخال هنا");
    $("dlg-ok").textContent = o.ok || "موافق";
    $("dlg-ok").className = o.danger ? "full danger" : "full";
    $("dlg-cancel").textContent = o.cancel || "إلغاء";
    $("dlg-cancel").hidden = !!o.notice;
    $("dlg-modal").hidden = false;
    setTimeout(() => { (o.input ? inp : $("dlg-ok")).focus(); }, 60);
  });
}
function dlgFinish(ok) {
  const v = $("dlg-input").value;
  $("dlg-modal").hidden = true;
  const r = dlgResolve; dlgResolve = null;
  const back = dlgReturn; dlgReturn = null;
  if (back && back.focus && back !== document.body) { try { back.focus(); } catch (e) {} }
  if (r) r(ok ? { ok: true, value: v } : null);
}
window.uiConfirm = (text, o) => uiDialog(Object.assign({ text }, o || {})).then((r) => !!(r && r.ok));
window.uiAsk = (text, o) => uiDialog(Object.assign({ text, input: true }, o || {})).then((r) => (r ? r.value : null));
window.uiSay = (text, o) => uiDialog(Object.assign({ title: "تنبيه", text, ok: "حسنًا", notice: true }, o || {})).then(() => {});
$("dlg-ok").addEventListener("click", () => dlgFinish(true));
$("dlg-cancel").addEventListener("click", () => dlgFinish(false));
$("dlg-input").addEventListener("keydown", (e) => { if (e.key === "Enter") { e.preventDefault(); dlgFinish(true); } });
document.addEventListener("keydown", (e) => { if (e.key === "Escape" && !$("dlg-modal").hidden) dlgFinish(false); });
$("toast-open").addEventListener("click", async () => {
  $("toast-modal").hidden = true;
  showView("messages");
  await joinRoom(toastRoom, "محادثة خاصة");
});
$("toast-close").addEventListener("click", () => ($("toast-modal").hidden = true));

var _l1 = $("logout"); if (_l1) _l1.addEventListener("click", async () => { await sb.auth.signOut(); window.location.href = "index.html"; });
var _l2 = $("logout2"); if (_l2) _l2.addEventListener("click", async () => { await sb.auth.signOut(); window.location.href = "index.html"; });
$("delete-account").addEventListener("click", async () => {
  if (!(await uiConfirm("هل أنت متأكد أنك تريد حذف حسابك نهائيًا؟ لا رجوع.", { ok: "حذف حسابي", danger: true }))) return;
  if (!(await uiConfirm("تأكيد أخير: سيُحذف حسابك وبياناتك ورصيدك بالكامل.", { ok: "نعم، احذف", danger: true }))) return;
  const { error } = await sb.rpc("delete_my_account");
  if (error) { alert("تعذّرت العملية: " + error.message); return; }
  await sb.auth.signOut();
  window.location.href = "index.html";
});

// edit profile page
const AVATAR_CHOICES = ["🙂","😎","🧔","👩","🧕","👱‍♀️","🧑‍🦱","🌙","⭐","🌸","🎩","🐎"];
let epAvatar = "";
function renderAvatarChoices() {
  const box = $("ep-avatars"); box.innerHTML = "";
  for (const a of AVATAR_CHOICES) {
    const b = document.createElement("button");
    b.className = "filter-btn"; b.textContent = a; b.setAttribute("role", "radio");
    b.setAttribute("aria-checked", epAvatar === a ? "true" : "false");
    b.setAttribute("aria-label", "صورة رمزية " + a);
    b.addEventListener("click", () => { epAvatar = a; renderAvatarChoices(); });
    box.appendChild(b);
  }
}
$("edit-profile-open").addEventListener("click", () => {
  $("ep-name").value = myName; epAvatar = myAvatar; renderAvatarChoices();
  $("ep-height").value = myHeight || ""; $("ep-weight").value = myWeight || ""; $("ep-region").value = myRegion || "";
  if ($("ep-interests")) $("ep-interests").value = myInterests || "";
  $("ep-msg").textContent = "";
  showView("edit-profile");
});
$("ep-save").addEventListener("click", async () => {
  const nm = $("ep-name").value.trim();
  if (!nm) { $("ep-msg").textContent = "يلزم إدخال الاسم أولًا"; return; }
  const h = parseInt($("ep-height").value, 10), w = parseInt($("ep-weight").value, 10), rg = $("ep-region").value.trim();
  const ag = parseInt($("ep-age") ? $("ep-age").value : "", 10);
  const bio = ($("ep-bio") ? $("ep-bio").value : "").trim().slice(0, 160);
  const itr = ($("ep-interests") ? $("ep-interests").value : "").trim().slice(0, 120);
  if ($("ep-age") && $("ep-age").value.trim() && (!Number.isFinite(ag) || ag < 13 || ag > 99)) { $("ep-msg").textContent = "يجب أن يكون العمر بين 13 و 99"; return; }
  const { error } = await sb.from("profiles").update({
    display_name: nm, avatar: epAvatar || null,
    height: Number.isFinite(h) && h > 0 ? h : null,
    weight: Number.isFinite(w) && w > 0 ? w : null,
    region: rg || null,
    age: Number.isFinite(ag) && ag >= 13 && ag <= 99 ? ag : null,
    bio: bio || null,
    interests: itr || null,
  }).eq("id", me.id);
  if (error) { $("ep-msg").textContent = "تعذّر الحفظ: " + error.message; return; }
  myName = nm; myAvatar = epAvatar || ""; myRegion = rg; myInterests = itr;
  $("home-name").textContent = myName; var _ya=document.getElementById("home-ya"); if(_ya) _ya.hidden = !myName;; $("home-bik").textContent = myGender === "female" ? "بك" : "بك"; $("acc-name").textContent = myName;
  if (window.setAvatar) setAvatar($("acc-avatar"), myAvatarUrl || "", (myName || "؟").slice(0, 1));
  $("ep-msg").textContent = "تم الحفظ";
  if (presence) { try { await presence.track({ id: me.id, name: myName, gender: myGender, avatar: myAvatar, region: myRegion, dnd: myDnd, busy: !!client }); } catch (e) {} }
  showView("account");
});

// ring + message sound/vibration
let ringTimer = null, audioCtx = null;
function prefs(k, d) { try { const v = localStorage.getItem(k); return v === null ? d : v === "1"; } catch (e) { return d; } }
function beep(dur, freq) {
  if (prefs("muteSound", false)) return;
  try {
    audioCtx = audioCtx || new (window.AudioContext || window.webkitAudioContext)();
    const o = audioCtx.createOscillator(), g = audioCtx.createGain();
    o.type = "sine"; o.frequency.value = freq || 880;
    g.gain.setValueAtTime(0.15, audioCtx.currentTime);
    g.gain.exponentialRampToValueAtTime(0.001, audioCtx.currentTime + dur);
    o.connect(g); g.connect(audioCtx.destination);
    o.start(); o.stop(audioCtx.currentTime + dur);
  } catch (e) {}
}
function startRing() {
  stopRing();
  const tick = () => { beep(0.6, 880); if (!prefs("muteVibrate", false) && navigator.vibrate) navigator.vibrate([500, 300, 500]); };
  tick(); ringTimer = setInterval(tick, 2500);
}
function stopRing() { if (ringTimer) { clearInterval(ringTimer); ringTimer = null; } if (navigator.vibrate) navigator.vibrate(0); }
function messagePing() { beep(0.25, 660); if (!prefs("muteVibrate", false) && navigator.vibrate) navigator.vibrate(200); }

// notification toggles
function syncToggle(id, on, labelOn, labelOff) { const b = $(id); if (!b) return; b.setAttribute("aria-checked", on ? "true" : "false"); }
function initNotifToggles() {
  syncToggle("tg-sound", !prefs("muteSound", false), svgIc("sound") + " الصوت: مفعّل", svgIc("mute") + " الصوت: مكتوم");
  syncToggle("tg-vibrate", !prefs("muteVibrate", false), svgIc("vibrate") + " الاهتزاز: مفعّل", svgIc("vibrate") + " الاهتزاز: مكتوم");
  syncToggle("tg-dnd", myDnd, svgIc("moon") + " عدم الإزعاج: مفعّل", svgIc("moon") + " عدم الإزعاج: غير مفعّل");
}
initNotifToggles();
$("tg-sound").addEventListener("click", () => { try { localStorage.setItem("muteSound", prefs("muteSound", false) ? "0" : "1"); } catch (e) {} initNotifToggles(); });
$("tg-vibrate").addEventListener("click", () => { try { localStorage.setItem("muteVibrate", prefs("muteVibrate", false) ? "0" : "1"); } catch (e) {} initNotifToggles(); });
$("tg-dnd").addEventListener("click", async () => {
  myDnd = !myDnd; initNotifToggles();
  await sb.from("profiles").update({ dnd: myDnd }).eq("id", me.id);
  if (presence) { try { await presence.track({ id: me.id, name: myName, gender: myGender, avatar: myAvatar, region: myRegion, dnd: myDnd, busy: !!client }); } catch (e) {} }
});

// settings: theme + beauty filters
$("settings-theme").addEventListener("click", () => {
  const d = document.documentElement;
  d.classList.toggle("light");
  try { localStorage.setItem("theme", d.classList.contains("light") ? "light" : "dark"); } catch (e) {}
  const tt = document.getElementById("theme-toggle");
  if (tt) tt.innerHTML = svgIc(d.classList.contains("light") ? "moon" : "sun");
  try { applyViewTheme(currentView); } catch (e) {}
});
const filterClasses = ["f-soft","f-bright","f-warm"];
function applyBeautyFilter(name) {
  const local = $("local") && $("local").closest(".video-box");
  if (local) { filterClasses.forEach(c => local.classList.remove(c)); if (name && name !== "none") local.classList.add("f-" + name); }
  document.querySelectorAll(".filter-btn").forEach(b => b.setAttribute("aria-checked", b.dataset.filter === name ? "true" : "false"));
  try { localStorage.setItem("beautyFilter", name || "none"); } catch (e) {}
}
document.querySelectorAll(".filter-btn").forEach(b => b.addEventListener("click", () => applyBeautyFilter(b.dataset.filter)));
try { applyBeautyFilter(localStorage.getItem("beautyFilter") || "none"); } catch (e) {}

function showSetup() {
  showView("setup");
  document.querySelector("nav.tabs").style.display = "none";
}
$("s-save").addEventListener("click", async () => {
  const nm = $("s-name").value.trim();
  const g = $("s-gender").value;
  if (!nm) return say("s-msg", "يلزم إدخال الاسم");
  if (!g) return say("s-msg", "اختار النوع");
  if (!$("s-adult").checked) return say("s-msg", "يجب تأكيد أن عمرك 18 سنة أو أكثر");
  say("s-msg", "...");
  const { error } = await sb.from("profiles").insert({ id: me.id, display_name: nm, gender: g, is_adult_confirmed: true });
  if (error) return say("s-msg", "مشكلة في الحفظ: " + error.message);
  window.location.reload();
});

init();
  
