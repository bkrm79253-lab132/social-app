/* ============================================================
   js/18-daily-tasks.js - صفحة المهام اليومية (موديول مستقل)
   Daily tasks page. Server side: tasks_status() / claim_task(id). المهام والمكافآت بتتعدل من لوحة الإدارة (task_defs).
   بطاقات الدردشة: كل بطاقة تلغي خصم كوين واحد على رسالة خاصة (من الولد إلى البنت).
   ============================================================ */
(function () {
  var view = null, gSex = "male";
  function build() {
    if (view) return;
    var main = document.querySelector("main"); if (!main) return;
    var anchor = document.getElementById("tk-slot"); if (!anchor) return;
    var b = document.createElement("button"); b.id = "tk-open"; b.className = "full secondary"; b.style.marginTop = ".5rem"; b.textContent = "المهام";
    anchor.appendChild(b);
    view = document.createElement("section"); view.id = "view-tasks"; view.hidden = true;
    view.innerHTML = '<div class="card"><h2 id="tk-title" tabindex="-1">المهام اليومية</h2>' +
      '<p class="sub" id="tk-cards" role="status" aria-live="polite"></p><div id="tk-list"></div><div id="tk-msg" class="status" role="status" aria-live="polite"></div>' +
      '<button id="tk-back" class="full secondary" style="margin-top:.8rem">رجوع</button></div>';
    main.appendChild(view);
    b.addEventListener("click", open);
    view.querySelector("#tk-back").addEventListener("click", function () { showView("account"); var o = document.getElementById("tk-open"); if (o) o.focus(); });
  }
  function open() {
    document.querySelectorAll("main > section").forEach(function (s) { s.hidden = true; });
    view.hidden = false; load(); window.scrollTo(0, 0);
    var h = document.getElementById("tk-title"); if (h) h.focus();
  }
  async function load() {
    var list = document.getElementById("tk-list"), cards = document.getElementById("tk-cards");
    var r = await sb.rpc("tasks_status");
    if (r.error || !r.data) { list.textContent = "تعذر تحميل المهام. يُرجى إعادة المحاولة."; return; }
    var d = r.data; var g = d.my_gender || "male"; gSex = g;
    if (g === "male") { cards.textContent = "بطاقات الدردشة: " + d.cards + " — الحد اليومي: " + d.today_cards + "/" + d.daily_cap; }
    else { cards.textContent = "تُضاف مكافآتك بالماسات إلى رصيدك مباشرة"; }
    list.textContent = "";
    if (!d.tasks.length) { list.textContent = "لا توجد مهام اليوم."; return; }
    d.tasks.forEach(function (t) {
      var row = document.createElement("div"); row.className = "online-row";
      var txt = document.createElement("span"); txt.style.flex = "1";
      var unit = t.reward_type === "coins" ? (g === "male" ? "كوينز" : "ماسات") : "بطاقات الدردشة";
      txt.textContent = t.title + " — " + t.progress + "/" + t.target;
      var sm = document.createElement("small"); sm.textContent = "المكافأة: " + (t.reward_type === "coins" ? t.reward_amount + " " + unit : cardsText(t.reward_amount));
      txt.appendChild(sm); row.appendChild(txt);
      if (t.claimed) { var ok = document.createElement("b"); ok.textContent = "تم الاستلام"; row.appendChild(ok); }
      else if (t.claimable) {
        var b = document.createElement("button"); var cl = g === "male" ? "استلام المكافأة" : "استلام المكافأة"; b.textContent = cl; b.setAttribute("aria-label", cl + ": " + t.title);
        b.addEventListener("click", function () { claim(t.id, b); }); row.appendChild(b);
      }
      list.appendChild(row);
    });
  }
  async function claim(id, btn) {
    var msg = document.getElementById("tk-msg"); btn.disabled = true;
    var r = await sb.rpc("claim_task", { p_id: id });
    if (r.error) msg.textContent = r.error.message || "حدثت مشكلة. يُرجى إعادة المحاولة.";
    else { var ug = r.data.reward_type === "coins" ? (gSex === "male" ? "كوينز" : "ماسات") : "بطاقات الدردشة"; msg.textContent = (gSex === "male" ? "تم، حصلت على " : "تم، حصلت على ") + (r.data.reward_type === "coins" ? r.data.reward + " " + ug : cardsText(r.data.reward)); if (r.data.reward_type === "coins") { try { await refreshBalance(); } catch (e) {} } }
    load();
  }
  var prev = window.showView;
  window.showView = function (n) { if (view) view.hidden = true; return prev.apply(this, arguments); };
  var t = setInterval(function () { if (me) { clearInterval(t); build(); } }, 800);
})();
