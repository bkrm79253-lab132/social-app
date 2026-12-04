/* ============================================================
   js/13-checkin.js - الحضور اليومي ومكافأة السلسلة (موديول مستقل)
   Daily check-in with streak reward. Server side: daily_checkin() / checkin_status().
   المكافأة (كروت رسايل أو كوينز) والأرقام بتتغير من لوحة الإدارة (جدول reward_settings).
   ============================================================ */
(function () {
  function quick() {
    var c = document.getElementById("home-quick"); if (c) return c;
    var home = document.getElementById("view-home"), first = home && home.querySelector(".card");
    if (!first) return null;
    c = document.createElement("div"); c.className = "card"; c.id = "home-quick";
    c.innerHTML = '<h2>نشاطك</h2>'; first.after(c); return c;
  }
  var box = null;
  function build() {
    if (box) return true;
    var q = quick(); if (!q) return false;
    box = document.createElement("div"); box.id = "ci-box";
    box.innerHTML = '<p id="ci-status" class="sub" role="status" aria-live="polite"></p><button id="ci-btn" class="full">تسجيل الحضور اليومي</button>';
    q.insertBefore(box, q.children[1] || null);
    box.querySelector("#ci-btn").addEventListener("click", go);
    return true;
  }
  function show(s) {
    var el = document.getElementById("ci-status"); if (!el) return;
    var u = s.type === "coins" ? "كوينز" : "كروت رسايل";
    el.textContent = s.done ? "تم تسجيل حضورك النهاردة. سلسلة الحضور: " + s.streak + " يوم"
      : "سلسلة الحضور: " + s.streak + " يوم. مكافأة النهاردة: " + s.next_reward + " " + u;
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
      if (r.error) { el.textContent = r.error.message || "حصلت مشكلة، جرّب تاني."; return; }
      var d = r.data;
      if (d.already) el.textContent = "تم تسجيل حضورك النهاردة. سلسلة الحضور: " + d.streak + " يوم";
      else el.textContent = "تم تسجيل الحضور: +" + d.reward + " " + (d.type === "coins" ? "كوينز" : "كروت رسايل") + " — سلسلة " + d.streak + " يوم";
      if (d.type === "coins") { try { await refreshBalance(); } catch (e) {} }
    } catch (e) { el.textContent = "حصلت مشكلة، جرّب تاني."; }
    finally { btn.disabled = false; }
  }
  var prev = window.showView;
  window.showView = function (n) { var r = prev.apply(this, arguments); if (n === "home") load(); return r; };
  var t = setInterval(function () { if (me) { clearInterval(t); load(); } }, 800);
})();
