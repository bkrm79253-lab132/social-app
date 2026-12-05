/* ============================================================
   js/15-invite.js - كود الدعوة (موديول مستقل)
   Invite codes: each user has a code; a NEW account (first 7 days) can enter a friend's code once;
   both get 100 virtual coins. Max 20 invites per code. Server side: my_invite() / redeem_invite(code).
   ============================================================ */
(function () {
  var box = null, info = null;
  function build() {
    if (box) return true;
    var lo = document.getElementById("logout"); if (!lo) return false;
    box = document.createElement("div"); box.id = "inv-box";
    box.innerHTML = '<h3 class="set-h">ادعُ أصدقاءك</h3>' +
      '<p class="sub" id="inv-note">كل واحد فيكم بياخد 100 كوينز لما صاحبك يدخل بكودك في أول 7 أيام من حسابه.</p>' +
      '<p class="sub" id="inv-code" role="status" aria-live="polite"></p>' +
      '<button id="inv-share" class="full secondary" style="margin:.4rem 0">شارك كود الدعوة</button>' +
      '<div id="inv-redeem" hidden><div class="composer"><input id="inv-input" maxlength="12" autocapitalize="characters" placeholder="كود دعوة صاحبك" aria-label="كود دعوة صاحبك" />' +
      '<button id="inv-go">استخدم الكود</button></div></div>' +
      '<div id="inv-msg" class="status" role="status"></div>';
    lo.before(box);
    box.querySelector("#inv-share").addEventListener("click", share);
    box.querySelector("#inv-go").addEventListener("click", redeem);
    return true;
  }
  function paint() {
    if (!info) return;
    document.getElementById("inv-code").innerHTML = "";
    document.getElementById("inv-code").textContent = "كودك: " + info.code + " — عدد المدعوين: " + info.count;
    document.getElementById("inv-note").textContent = "يحصل كل منكما على " + info.reward + " كوينز عندما يدخل صديقك بكودك خلال أول 7 أيام من إنشاء حسابه.";
    document.getElementById("inv-redeem").hidden = !info.can_redeem;
  }
  async function load() {
    if (!me || !build()) return;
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

  var APP_URL = "https://bkrm79253-lab132.github.io/social-app/";
  function shareText(){ return "جرّب تطبيق تواصل — مكالمات ورسائل مع أشخاص جدد. رابط التطبيق: " + APP_URL + (info && info.code ? " — كود الدعوة: " + info.code : ""); }
  async function doShare(){
    if (!info) await load();
    var msg = document.getElementById("share-msg");
    var fb = document.getElementById("share-fallback");
    var txt = shareText();
    if (msg) msg.textContent = "";
    if (navigator.share) {
      try { await navigator.share({ title: "تواصل", text: txt, url: APP_URL }); if (msg) msg.textContent = "تم فتح نافذة المشاركة."; return; }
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
    if (b && !b.dataset.bound) { b.dataset.bound = "1"; b.addEventListener("click", doShare); }
    if (c && !c.dataset.bound) { c.dataset.bound = "1"; c.addEventListener("click", copyShare); }
  }
  var t2 = setInterval(function(){ bindShare(); if (document.getElementById("acc-share")) clearInterval(t2); }, 800);

  var prev = window.showView;
  window.showView = function (n) { var r = prev.apply(this, arguments); if (n === "account") load(); return r; };
  var t = setInterval(function () { if (me) { clearInterval(t); build(); } }, 800);
})();
