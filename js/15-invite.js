/* ============================================================
   js/15-invite.js - كود الدعوة (موديول مستقل)
   Invite codes: each user has a code; a NEW account (first 7 days) can enter a friend's code once;
   both get 100 virtual coins. Max 20 invites per code. Server side: my_invite() / redeem_invite(code).
   ============================================================ */
(function () {
  var info = null;
  async function load() {
    if (!me) return;
    var r = await sb.rpc("my_invite"); if (r.error || !r.data) return; info = r.data; paint();
  }
  var APP_URL = (typeof APP_LINK_BASE !== "undefined" && APP_LINK_BASE) ? APP_LINK_BASE : "https://bkrm79253-lab132.github.io/social-app/";
  /* الكود هو الأصل: اللينك بيتبني منه على الـ base URL الحالي */
  function inviteLink(){ return APP_URL + (info && info.code ? "?ref=" + encodeURIComponent(info.code) : ""); }
  function shareText(){ return "جرّب تطبيق تواصل — مكالمات ورسائل مع أشخاص جدد. رابط التطبيق: " + inviteLink() + (info && info.code ? " — كود الدعوة: " + info.code : ""); }
  async function doShare(){
    if (!info) await load();
    var msg = document.getElementById("share-msg");
    var fb = document.getElementById("share-fallback");
    var txt = shareText();
    if (msg) msg.textContent = "";
    var box0 = document.getElementById("share-text");
    if (box0) box0.value = txt;
    if (fb) fb.hidden = false;   /* اللينك والكود والنسخ يظهروا مع بعض دايمًا */
    if (navigator.share) {
      try { await navigator.share({ title: "تواصل", text: txt, url: inviteLink() }); if (msg) msg.textContent = "تم فتح نافذة المشاركة."; return; }
      catch (e) { if (e && e.name === "AbortError") return; }
    }
    var box = document.getElementById("share-text");
    if (box) box.value = txt;
    if (fb) fb.hidden = false;
    if (msg) msg.textContent = "المشاركة غير مدعومة على هذا المتصفح. يمكنك نسخ النص.";
  }
  function copyShare(){
    var box = document.getElementById("share-text"), msg = document.getElementById("share-msg");
    if (!box) return;
    box.focus(); box.select(); box.setSelectionRange(0, box.value.length);
    var done = false;
    try { done = document.execCommand("copy"); } catch (e) {}
    if (!done && navigator.clipboard) { navigator.clipboard.writeText(box.value).then(function(){ if (msg) msg.textContent = "تم النسخ."; }); return; }
    if (msg) msg.textContent = done ? "تم النسخ." : "تعذّر النسخ. حدّد النص وانسخه يدويًا.";
  }
  function bindShare(){
    var b = document.getElementById("acc-share"), c = document.getElementById("share-copy");
    var tb = document.getElementById("share-text");
    if (tb && !tb.value) { if (!info) { load(); } tb.value = shareText(); }
    if (b && !b.dataset.bound) { b.dataset.bound = "1"; b.addEventListener("click", doShare); }
    if (c && !c.dataset.bound) { c.dataset.bound = "1"; c.addEventListener("click", copyShare); }
  }
  var t2 = setInterval(function(){ bindShare(); if (document.getElementById("acc-share")) clearInterval(t2); }, 800);

  var prev = window.showView;
  window.showView = function (n) { var r = prev.apply(this, arguments); if (n === "account") load(); return r; };
})();
