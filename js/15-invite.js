/* ============================================================
   js/15-invite.js - كود الدعوة (موديول مستقل)
   Invite codes: each user has a code; a NEW account (first 7 days) can enter a friend's code once;
   both get 100 virtual coins. Max 20 invites per code. Server side: my_invite() / redeem_invite(code).
   ============================================================ */
(function () {
  var box = null, info = null;
  function build() {
    if (box) return true;
    var g = document.getElementById("setg-share"); if (!g) return false;
    box = document.createElement("div"); box.id = "inv-box";
    box.innerHTML = '<h3 class="set-h">ادعو أصحابك</h3>' +
      '<p class="sub" id="inv-note">يحصل كل منكما على 100 كوينز عند دخول صديقك برمزك عند إنشاء حسابه.</p>' +
      '<p class="sub" id="inv-code" role="status" aria-live="polite"></p>' +
      '<button id="inv-share" class="full secondary" style="margin:.4rem 0">شارك كود الدعوة</button>';
    g.appendChild(box);
    box.querySelector("#inv-share").addEventListener("click", share);
    return true;
  }
  function paint() {
    if (!info) return;
    document.getElementById("inv-code").innerHTML = "";
    document.getElementById("inv-code").textContent = "رمزك: " + info.code + " — دعوت " + info.count + " من " + info.max;
    document.getElementById("inv-note").textContent = "يحصل كل منكما على " + info.reward + " كوينز عند دخول صديقك برمزك عند إنشاء حسابه.";
  }
  async function load() {
    if (!me || !build()) return;
    var r = await sb.rpc("my_invite"); if (r.error || !r.data) return; info = r.data; paint();
  }
  async function share() {
    if (!info) await load(); if (!info) return;
    var url = "https://bkrm79253-lab132.github.io/social-app/";
    var text = "جرّب تطبيق تواصل، واستخدم رمز دعوتي " + info.code + " وناخد " + info.reward + " كوينز لكل منا: " + url;
    if (navigator.share) { try { await navigator.share({ text: text }); return; } catch (e) { if (e && e.name === "AbortError") return; } }
    window.open("https://wa.me/?text=" + encodeURIComponent(text), "_blank", "noopener");
  }

  var prev = window.showView;
  window.showView = function (n) { var r = prev.apply(this, arguments); if (n === "account") load(); return r; };
  var t = setInterval(function () { if (me) { clearInterval(t); build(); } }, 800);
})();
