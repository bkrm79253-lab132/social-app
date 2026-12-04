/* ============================================================
   js/18-daily-tasks.js - صفحة المهام اليومية (موديول مستقل)
   Daily tasks page. Server side: tasks_status() / claim_task(id). المهام والمكافآت بتتعدل من لوحة الإدارة (task_defs).
   كروت الرسايل: كل كارت بيلغي خصم كوين على رسالة خاصة (الولد للبنت).
   ============================================================ */
(function () {
  var view = null, gSex = "male";
  function quick() {
    var c = document.getElementById("home-quick"); if (c) return c;
    var home = document.getElementById("view-home"), first = home && home.querySelector(".card");
    if (!first) return null;
    c = document.createElement("div"); c.className = "card"; c.id = "home-quick";
    c.innerHTML = '<h2>نشاطك</h2>'; first.after(c); return c;
  }
  function build() {
    if (view) return;
    var main = document.querySelector("main"), q = quick(); if (!main || !q) return;
    var b = document.createElement("button"); b.id = "tk-open"; b.className = "full secondary"; b.style.marginTop = ".5rem"; b.textContent = "المهام اليومية";
    q.appendChild(b);
    view = document.createElement("section"); view.id = "view-tasks"; view.hidden = true;
    view.innerHTML = '<div class="card"><h2 id="tk-title" tabindex="-1">المهام اليومية</h2>' +
      '<p class="sub" id="tk-cards" role="status" aria-live="polite"></p><div id="tk-list"></div><div id="tk-msg" class="status" role="status" aria-live="polite"></div>' +
      '<button id="tk-back" class="full secondary" style="margin-top:.8rem">رجوع</button></div>';
    main.appendChild(view);
    b.addEventListener("click", open);
    view.querySelector("#tk-back").addEventListener("click", function () { showView("home"); });
  }
  function open() {
    document.querySelectorAll("main > section").forEach(function (s) { s.hidden = true; });
    view.hidden = false; load(); window.scrollTo(0, 0);
    var h = document.getElementById("tk-title"); if (h) h.focus();
  }
  async function load() {
    var list = document.getElementById("tk-list"), cards = document.getElementById("tk-cards");
    var r = await sb.rpc("tasks_status");
    if (r.error || !r.data) { list.textContent = "مقدرناش نحمّل المهام، جرّب تاني."; return; }
    var d = r.data; var g = d.my_gender || "male"; gSex = g;
    if (g === "male") { cards.textContent = "كروت رسايلك: " + d.cards + " — الحد اليومي: " + d.today_cards + "/" + d.daily_cap; }
    else { cards.textContent = "مكافآتك فاصوليا بتنزل على رصيدك مباشرة"; }
    list.textContent = "";
    if (!d.tasks.length) { list.textContent = "مفيش مهام النهاردة."; return; }
    d.tasks.forEach(function (t) {
      var row = document.createElement("div"); row.className = "online-row";
      var txt = document.createElement("span"); txt.style.flex = "1";
      var unit = t.reward_type === "coins" ? (g === "male" ? "كوينز" : "فاصوليا") : "كروت رسايل";
      txt.textContent = t.title + " — " + t.progress + "/" + t.target;
      var sm = document.createElement("small"); sm.textContent = "المكافأة: " + t.reward_amount + " " + unit;
      txt.appendChild(sm); row.appendChild(txt);
      if (t.claimed) { var ok = document.createElement("b"); ok.textContent = "اتسلمت"; row.appendChild(ok); }
      else if (t.claimable) {
        var b = document.createElement("button"); var cl = g === "male" ? "استلم المكافأة" : "استلمي المكافأة"; b.textContent = cl; b.setAttribute("aria-label", cl + ": " + t.title);
        b.addEventListener("click", function () { claim(t.id, b); }); row.appendChild(b);
      }
      list.appendChild(row);
    });
  }
  async function claim(id, btn) {
    var msg = document.getElementById("tk-msg"); btn.disabled = true;
    var r = await sb.rpc("claim_task", { p_id: id });
    if (r.error) msg.textContent = r.error.message || "حصلت مشكلة، جرّب تاني.";
    else { var ug = r.data.reward_type === "coins" ? (gSex === "male" ? "كوينز" : "فاصوليا") : "كروت رسايل"; msg.textContent = (gSex === "male" ? "تم، خدت " : "تم، خدتي ") + r.data.reward + " " + ug; if (r.data.reward_type === "coins") { try { await refreshBalance(); } catch (e) {} } }
    load();
  }
  var prev = window.showView;
  window.showView = function (n) { if (view) view.hidden = true; return prev.apply(this, arguments); };
  var t = setInterval(function () { if (me) { clearInterval(t); build(); } }, 800);
})();
