/* ============================================================
   js/22-checkin-dialog.js — جدول مكافآت الحضور اليومي + حوار تلقائي مرة في اليوم
   Daily check-in rewards table (from admin-editable settings via checkin_status)
   + once-per-day auto dialog with claim/close, focus managed, screen-reader friendly.
   ============================================================ */
(function () {
  var dlg = null, lastFocus = null;
  function unit(t) { return t === "coins" ? "كوينز" : "بطاقات الدردشة"; }
  function injectCss() {
    if (document.getElementById("ci-css")) return;
    var st = document.createElement("style");
    st.id = "ci-css";
    st.textContent =
      ".ci-overlay{position:fixed;inset:0;background:rgba(0,0,0,.55);display:flex;align-items:center;justify-content:center;z-index:999;padding:1rem}" +
      ".ci-overlay[hidden]{display:none}" +
      ".ci-card{max-width:26rem;width:100%}" +
      ".ci-table table{width:100%;border-collapse:collapse;text-align:center;margin:.5rem 0}" +
      ".ci-table th,.ci-table td{padding:.35rem;border:1px solid var(--line,#444)}" +
      ".ci-table .ci-claimed{opacity:.65}" +
      ".ci-table .ci-current{outline:2px solid var(--accent,#7c5cff);font-weight:700}" +
      ".ci-table .ci-next{opacity:.45}";
    document.head.appendChild(st);
  }
  function buildTable(s) {
    var wrap = document.createElement("div");
    wrap.className = "ci-table";
    var cur = s.done ? s.streak : s.streak + 1;
    var html = '<table role="table" aria-label="مكافآت الحضور"><thead><tr><th scope="col">اليوم</th>';
    for (var d = 1; d <= 7; d++) html += "<th scope=\"col\">" + d + "</th>";
    html += "</tr></thead><tbody><tr><th scope=\"row\">المكافأة</th>";
    for (var d = 1; d <= 7; d++) {
      var v = (s.rewards && s.rewards[d - 1]) || s.next_reward;
      var cls = d < cur ? "ci-claimed" : (d === cur ? "ci-current" : "ci-next");
      var mark = d < cur ? "✓ " : "";
      var lbl = d < cur ? "تم الاستلام" : (d === cur ? "اليوم الحالي" : "قادم");
      html += '<td class="' + cls + '" aria-label="اليوم ' + d + ": " + (s.type === "coins" ? v + " " + unit(s.type) : cardsText(v)) + " — " + lbl + '">' + mark + v + "</td>";
    }
    html += "</tr></tbody></table>";
    wrap.innerHTML = html;
    return wrap;
  }
  function ensureDialog() {
    if (dlg) return dlg;
    injectCss();
    dlg = document.createElement("div");
    dlg.id = "ci-dialog";
    dlg.className = "ci-overlay";
    dlg.setAttribute("role", "dialog");
    dlg.setAttribute("aria-modal", "true");
    dlg.setAttribute("aria-labelledby", "ci-dlg-title");
    dlg.hidden = true;
    dlg.innerHTML =
      '<div class="ci-card card">' +
      '<h2 id="ci-dlg-title" tabindex="-1">الحضور اليومي</h2>' +
      '<p id="ci-dlg-sub" class="sub" role="status" aria-live="polite"></p>' +
      '<div id="ci-dlg-table"></div>' +
      '<button id="ci-dlg-claim" class="full">تسجيل الحضور اليومي</button>' +
      '<button id="ci-dlg-close" class="full secondary">إغلاق</button>' +
      "</div>";
    document.body.appendChild(dlg);
    dlg.querySelector("#ci-dlg-close").addEventListener("click", closeDialog);
    dlg.querySelector("#ci-dlg-claim").addEventListener("click", claim);
    dlg.addEventListener("keydown", function (e) { if (e.key === "Escape") closeDialog(); });
    return dlg;
  }
  function fillTable(s) {
    var t = dlg.querySelector("#ci-dlg-table");
    t.innerHTML = ""; t.appendChild(buildTable(s));
  }
  function openDialog(s) {
    ensureDialog();
    fillTable(s);
    dlg.querySelector("#ci-dlg-claim").hidden = !!s.done;
    dlg.querySelector("#ci-dlg-sub").textContent = s.done ? "" : ("مكافأة اليوم: " + (s.type === "coins" ? s.next_reward + " " + unit(s.type) : cardsText(s.next_reward)));
    lastFocus = document.activeElement;
    dlg.hidden = false;
    dlg.querySelector("#ci-dlg-title").focus();
  }
  function closeDialog() {
    if (!dlg) return;
    dlg.hidden = true;
    if (lastFocus && lastFocus.focus) lastFocus.focus();
  }
  async function claim() {
    var btn = dlg.querySelector("#ci-dlg-claim"), sub = dlg.querySelector("#ci-dlg-sub");
    btn.disabled = true;
    try {
      var r = await sb.rpc("daily_checkin");
      if (r.error) { sub.textContent = r.error.message || "حدثت مشكلة. يُرجى إعادة المحاولة."; return; }
      var d = r.data;
      sub.textContent = d.already ? ("تم تسجيل حضورك اليوم. سلسلة الحضور: " + d.streak + " يوم")
        : ("تم تسجيل الحضور: " + (d.type === "coins" ? d.reward + " " + unit(d.type) : cardsText(d.reward)) + " — سلسلة " + arCount(d.streak, { one: "يوم واحد", two: "يومان", few: "أيام", manyAcc: "يومًا", zero: "أيام" }));
      btn.hidden = true;
      var cs = await sb.rpc("checkin_status");
      if (cs.data) fillTable(cs.data);
      if (d.type === "coins") { try { await refreshBalance(); } catch (e) {} }
      dlg.querySelector("#ci-dlg-close").focus();
    } catch (e) { sub.textContent = "حدثت مشكلة. يُرجى إعادة المحاولة."; }
    finally { btn.disabled = false; }
  }
  async function maybeAuto() {
    try { if (typeof me === "undefined" || !me) return; } catch (e) { return; }
    var t = new Date();
    var key = "ci_dlg_" + t.getFullYear() + "-" + (t.getMonth() + 1) + "-" + t.getDate();
    try { if (localStorage.getItem(key)) return; } catch (e) {}
    var r = await sb.rpc("checkin_status");
    if (r.error || !r.data || r.data.done) return;
    try { localStorage.setItem(key, "1"); } catch (e) {}
    openDialog(r.data);
  }
  async function fillInline() {
    var boxEl = document.getElementById("ci-box"); if (!boxEl) return;
    var r = await sb.rpc("checkin_status"); if (r.error || !r.data) return;
    injectCss();
    var t = document.getElementById("ci-inline-table");
    if (!t) { t = document.createElement("div"); t.id = "ci-inline-table"; boxEl.appendChild(t); }
    t.innerHTML = ""; t.appendChild(buildTable(r.data));
  }
  var prev = window.showView;
  window.showView = function (n) {
    var r = prev.apply(this, arguments);
    if (n === "home") maybeAuto();
    return r;
  };
  document.addEventListener("click", function (e) {
    if (e.target && e.target.id === "tk-open") setTimeout(fillInline, 900);
  });
  var iv = setInterval(function () { try { if (typeof me !== "undefined" && me) { clearInterval(iv); maybeAuto(); } } catch (e) {} }, 800);
})();
