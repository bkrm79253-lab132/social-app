/* ============================================================
   js/14-leaderboard.js - ترتيب الأسبوع (موديول مستقل)
   Weekly leaderboards (last 7 days): top supporters, top hosts, top rooms. Server side: weekly_board(kind).
   ============================================================ */
(function () {
  var KINDS = [["senders", "الداعمون"], ["hosts", "المضيفون"], ["rooms", "الغرف"]];
  var cur = "senders", view = null;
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
    var b = document.createElement("button"); b.id = "lb-open"; b.className = "full secondary"; b.style.marginTop = ".5rem"; b.textContent = "ترتيب الأسبوع";
    q.appendChild(b);
    view = document.createElement("section"); view.id = "view-board"; view.hidden = true;
    view.innerHTML = '<div class="card"><h2 id="lb-title" tabindex="-1">ترتيب الأسبوع</h2><p class="sub">آخر 7 أيام، حسب قيمة الهدايا.</p>' +
      '<div class="subtabs" role="group" aria-label="نوع الترتيب" id="lb-tabs"></div>' +
      '<div id="lb-list" role="status" aria-live="polite"></div>' +
      '<button id="lb-back" class="full secondary" style="margin-top:.8rem">رجوع</button></div>';
    main.appendChild(view);
    var tabs = view.querySelector("#lb-tabs");
    KINDS.forEach(function (k) {
      var t = document.createElement("button"); t.type = "button"; t.dataset.k = k[0]; t.textContent = k[1];
      t.setAttribute("aria-pressed", k[0] === cur ? "true" : "false");
      t.addEventListener("click", function () { cur = k[0]; sync(); load(); });
      tabs.appendChild(t);
    });
    b.addEventListener("click", open);
    view.querySelector("#lb-back").addEventListener("click", function () { showView("home"); });
  }
  function sync() { view.querySelectorAll("#lb-tabs button").forEach(function (t) { var on = t.dataset.k === cur; t.setAttribute("aria-pressed", on ? "true" : "false"); t.classList.toggle("active", on); t.classList.toggle("secondary", !on); }); }
  function open() {
    document.querySelectorAll("main > section").forEach(function (s) { s.hidden = true; });
    view.hidden = false; sync(); load(); window.scrollTo(0, 0);
    var h = document.getElementById("lb-title"); if (h) h.focus();
  }
  async function load() {
    var box = document.getElementById("lb-list"); box.textContent = "ثواني...";
    var r = await sb.rpc("weekly_board", { p_kind: cur });
    box.textContent = "";
    if (r.error) { box.textContent = "تعذر تحميل الترتيب. يُرجى إعادة المحاولة."; return; }
    if (!r.data || !r.data.length) { box.textContent = "لا يوجد نشاط هذا الأسبوع."; return; }
    var ol = document.createElement("ol"); ol.style.cssText = "list-style:none;padding:0;margin:.4rem 0";
    r.data.forEach(function (x) {
      var li = document.createElement("li"); li.className = "online-row";
      li.textContent = x.rank + ". " + x.name + " — " + x.value + " كوينز";
      ol.appendChild(li);
    });
    box.appendChild(ol);
  }
  var prev = window.showView;
  window.showView = function (n) { if (view) view.hidden = true; return prev.apply(this, arguments); };
  var t = setInterval(function () { if (me) { clearInterval(t); build(); } }, 800);
})();
