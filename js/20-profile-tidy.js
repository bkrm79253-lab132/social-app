/* ============================================================
   js/20-profile-tidy.js - تجميع صفحة حسابي: شاشة «المستوى» وزر «+ منشور جديد»
   ============================================================ */
(function () {
  function wire() {
    var open = document.getElementById("lv-open"), view = document.getElementById("view-levels"), back = document.getElementById("lv-back");
    if (!open || !view || !back) return false;
    open.addEventListener("click", function () {
      document.querySelectorAll("main > section").forEach(function (s) { s.hidden = true; });
      view.hidden = false; window.scrollTo(0, 0);
      var h = document.getElementById("lv-title"); if (h) h.focus();
    });
    back.addEventListener("click", function () { showView("account"); open.focus(); });
    /* LVHIDE: إخفاء شاشة المستوى عند أي تنقل (مثل 18/14) */
    var prevSV = window.showView;
    window.showView = function (n) { view.hidden = true; return prevSV.apply(this, arguments); };
    var cOpen = document.getElementById("composer-open"), comp = document.getElementById("post-composer");
    if (cOpen && comp) {
      cOpen.addEventListener("click", function () {
        var show = comp.hidden; comp.hidden = !show;
        cOpen.setAttribute("aria-expanded", show ? "true" : "false");
        if (show) { var t = document.getElementById("post-text"); if (t) t.focus(); }
      });
    }
    return true;
  }
  var t = setInterval(function () { if (wire()) clearInterval(t); }, 500);
})();
