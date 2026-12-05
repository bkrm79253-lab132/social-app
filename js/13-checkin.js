/* ============================================================
   js/13-checkin.js - الحضور اليومي ومكافأة السلسلة (موديول مستقل)
   Daily check-in with streak reward. Server side: daily_checkin() / checkin_status().
   المكافأة (بطاقات الدردشة أو كوينز) والأرقام بتتغير من لوحة الإدارة (جدول reward_settings).
   ============================================================ */
/* cardsText: العدّ اللفظي لبطاقات الدردشة (1 / 2 / 3-10 / 11+) */
function cardsText(n) { n = Math.abs(Number(n) || 0); if (n === 1) return "بطاقة دردشة واحدة"; if (n === 2) return "بطاقتا دردشة"; if (n >= 3 && n <= 10) return n + " بطاقات دردشة"; return n + " بطاقة دردشة"; }
function rewardText(n, type) { return type === "coins" ? n + " كوينز" : cardsText(n); }
(function () {
  var box = null;
  function build() {
    if (box) return true;
    var tc = document.getElementById("tk-cards"); if (!tc) return false;
    box = document.createElement("div"); box.id = "ci-box";
    box.innerHTML = '<p id="ci-status" class="sub" role="status" aria-live="polite"></p><button id="ci-btn" class="full">تسجيل الحضور اليومي</button>';
    tc.after(box);
    box.querySelector("#ci-btn").addEventListener("click", go);
    return true;
  }
  function show(s) {
    var el = document.getElementById("ci-status"); if (!el) return;
    el.textContent = s.done ? "تم تسجيل حضورك اليوم. سلسلة الحضور: " + arCount(s.streak, { one: "يوم واحد", two: "يومان", few: "أيام", manyAcc: "يومًا", zero: "أيام" })
      : "سلسلة الحضور: " + arCount(s.streak, { one: "يوم واحد", two: "يومان", few: "أيام", manyAcc: "يومًا", zero: "أيام" }) + ". مكافأة اليوم: " + rewardText(s.next_reward, s.type);
  }
  async function load() {
    if (!me || !build()) return;
    var r = await sb.rpc("checkin_status"); if (r.error || !r.data) return; show(r.data);
  }
  async function go() {
    var btn = document.getElementById("ci-btn"), el = document.getElementById("ci-status");
    btn.disabled = true;
    try {
      var r = await sb.rpc("daily_checkin");
      if (r.error) { el.textContent = r.error.message || "حدثت مشكلة. يُرجى إعادة المحاولة."; return; }
      var d = r.data;
      if (d.already) el.textContent = "تم تسجيل حضورك اليوم. سلسلة الحضور: " + arCount(d.streak, { one: "يوم واحد", two: "يومان", few: "أيام", manyAcc: "يومًا", zero: "أيام" });
      else el.textContent = "تم تسجيل الحضور: " + rewardText(d.reward, d.type) + " — سلسلة " + arCount(d.streak, { one: "يوم واحد", two: "يومان", few: "أيام", manyAcc: "يومًا", zero: "أيام" });
      if (d.type === "coins") { try { await refreshBalance(); } catch (e) {} }
    } catch (e) { el.textContent = "حدثت مشكلة. يُرجى إعادة المحاولة."; }
    finally { btn.disabled = false; }
  }
  var prev = window.showView;
  window.showView = function (n) { var r = prev.apply(this, arguments); if (n === "home") load(); return r; };
  var t = setInterval(function () { if (me && document.getElementById("tk-cards")) { clearInterval(t); load(); } }, 800);
})();
