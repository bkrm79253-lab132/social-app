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
    box.innerHTML = '<h3 class="set-h">ادعو أصحابك</h3>' +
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
    document.getElementById("inv-code").textContent = "كودك: " + info.code + " — دعوت " + info.count + (info.count==1?" شخص":" أشخاص");
    document.getElementById("inv-note").textContent = "كل واحد فيكم بياخد " + info.reward + " كوينز لما صاحبك يدخل بكودك في أول 7 أيام من حسابه.";
    document.getElementById("inv-redeem").hidden = !info.can_redeem;
  }
  async function load() {
    if (!me || !build()) return;
    var r = await sb.rpc("my_invite"); if (r.error || !r.data) return; info = r.data; paint();
  }
  async function share() {
    if (!info) await load(); if (!info) return;
    var url = "https://bkrm79253-lab132.github.io/social-app/";
    var text = "جرّب تطبيق تواصل، واستخدم كود دعوتي " + info.code + " وناخد " + info.reward + " كوينز كل واحد فينا: " + url;
    if (navigator.share) { try { await navigator.share({ text: text }); return; } catch (e) { if (e && e.name === "AbortError") return; } }
    window.open("https://wa.me/?text=" + encodeURIComponent(text), "_blank", "noopener");
  }
  async function redeem() {
    var msg = document.getElementById("inv-msg"), v = document.getElementById("inv-input").value.trim();
    if (!v) { msg.textContent = "اكتب الكود الأول."; return; }
    var r = await sb.rpc("redeem_invite", { p_code: v });
    if (r.error) { msg.textContent = r.error.message || "حصلت مشكلة، جرّب تاني."; return; }
    msg.textContent = "تم، خدت " + r.data.reward + " كوينز";
    try { await refreshBalance(); } catch (e) {}
    load();
  }
  var prev = window.showView;
  window.showView = function (n) { var r = prev.apply(this, arguments); if (n === "account") load(); return r; };
  var t = setInterval(function () { if (me) { clearInterval(t); build(); } }, 800);
})();
