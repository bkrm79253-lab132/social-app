/* ============================================================
   js/15-invite.js - كود الدعوة (موديول مستقل)
   Invite codes: each user has a code; a NEW account (first 7 days) can enter a friend's code once;
   both get 100 virtual coins. Max 20 invites per code. Server side: my_invite() / redeem_invite(code).
   ============================================================ */
(function () {
  var box = null, info = null;
  function build() {
    /* حازم: الواجهة الداخلية لا تعرض استخدام كود الدعوة إطلاقًا. الكود يُدخل عند التسجيل فقط. */
    return false;
    if (box) return true;
    var anchor = document.getElementById("share-fallback") || document.getElementById("acc-share");
    if (!anchor || !anchor.parentNode) return false;
    box = document.createElement("div"); box.id = "inv-box";
    box.innerHTML = '<h3 class="set-h">استخدام كود دعوة</h3>' +
      '<p class="sub">إذا وصلك كود من صديق، أدخله هنا خلال أول 7 أيام من إنشاء حسابك.</p>' +
      '<div id="inv-redeem"><div class="composer"><input id="inv-input" maxlength="12" autocapitalize="characters" placeholder="كود دعوة الصديق" aria-label="كود دعوة الصديق" />' +
      '<button id="inv-go">استخدام الكود</button></div></div>' +
      '<div id="inv-msg" class="status" role="status"></div>';
    anchor.parentNode.insertBefore(box, anchor.nextSibling);
    var go = box.querySelector("#inv-go");
    if (go) go.addEventListener("click", redeem);
    return true;
  }
  function paint() {
    if (!info) return;
    var msg = document.getElementById("inv-msg");
    if (msg && !msg.textContent) msg.textContent = "";
  }
  async function load() {
    if (!me) return;
    build();
    var r = await sb.rpc("my_invite"); if (r.error || !r.data) return; info = r.data; paint();
  }
  async function share() {
    if (!info) await load(); if (!info) return;
    var url = "https://bkrm79253-lab132.github.io/social-app/";
    var text = "جرّب تطبيق تواصل، واستخدم كود دعوتي " + info.code + " ليحصل كل منا على " + info.reward + " كوينز: " + url;
    if (navigator.share) { try { await navigator.share({ text: text }); return; } catch (e) { if (e && e.name === "AbortError") return; } }
    window.open("https://wa.me/?text=" + encodeURIComponent(text), "_blank", "noopener");
  }
  async function redeem() {
    var msg = document.getElementById("inv-msg"), v = document.getElementById("inv-input").value.trim();
    if (!v) { msg.textContent = "اكتب الكود أولًا."; return; }
    var r = await sb.rpc("redeem_invite", { p_code: v });
    if (r.error) { msg.textContent = r.error.message || "تعذّر تنفيذ الطلب. جرّب مرة أخرى."; return; }
    msg.textContent = "تم بنجاح، حصلت على " + r.data.reward + " كوينز";
    try { await refreshBalance(); } catch (e) {}
    load();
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
  var t = setInterval(function () { if (me) { clearInterval(t); build(); } }, 800);
})();
