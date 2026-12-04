/* ============================================================
   js/17-a11y-nav.js - تنقل مريح للـ TalkBack (موديول مستقل، إضافة بس)
   1) عند تغيير الشاشة: التركيز ينتقل لعنوان الشاشة الجديدة (أو لزر اللي فتحها عند الرجوع) + إعلان اسم الشاشة.
   2) زر الرجوع في التطبيق وزر الرجوع في أندرويد (history/popstate) بيشتغلوا بنفس الطريقة.
      الغرفة والمطابقة والمكالمة الجارية: الرجوع بيتمنع وبيتقال اطلع بالزرار الأول عشان ماتخرجش بالغلط.
   3) النوافذ (modal): التركيز يدخل جواها، الخلفية inert، Tab ما بيخرجش، ولما تتقفل التركيز يرجع للزر اللي فتحها.
   الشاشة القديمة مخفية أصلًا بخاصية hidden فمش بتظهر لقارئ الشاشة.
   ============================================================ */
(function () {
  var ROOTS = { home: 1, messages: 1, calls: 1, rooms: 1, account: 1 };
  var stack = [], cur = null, depth = 0, ignore = 0, pending = null, fromPop = false, booted = false;

  var live = document.createElement("div");
  live.id = "nav-live"; live.setAttribute("role", "status"); live.setAttribute("aria-live", "polite");
  live.style.cssText = "position:absolute;width:1px;height:1px;overflow:hidden;clip:rect(0 0 0 0);white-space:nowrap";
  document.body.appendChild(live);
  function say(t) { if (!t) return; live.textContent = ""; setTimeout(function () { live.textContent = t; }, 80); }

  function visible(el) { return !!(el && el.isConnected && el.offsetParent !== null); }
  function activeSection() {
    var s = document.querySelectorAll("section[id^=view-]");
    for (var i = 0; i < s.length; i++) if (!s[i].hidden) return s[i];
    return null;
  }
  function headingOf(sec) {
    var hs = sec.querySelectorAll("h1,h2");
    for (var i = 0; i < hs.length; i++) if (visible(hs[i]) && hs[i].textContent.trim()) return hs[i];
    return null;
  }
  function blocked() { return cur === "room" || cur === "match" || (typeof callId !== "undefined" && !!callId); }

  function focusScreen(sec, opener) {
    var h = headingOf(sec), title = h ? h.textContent.trim() : (sec.getAttribute("aria-label") || "");
    var target = null;
    if (opener && sec.contains(opener) && visible(opener)) target = opener;
    else if (h) { h.setAttribute("tabindex", "-1"); target = h; }
    else { sec.setAttribute("tabindex", "-1"); target = sec; }
    try { target.focus({ preventScroll: target === opener }); } catch (e) { try { target.focus(); } catch (e2) {} }
    if (target !== opener) window.scrollTo(0, 0);
    say(title);
  }
  function markNav() {
    document.querySelectorAll("nav.tabs button").forEach(function (b) {
      if (b.classList.contains("active")) b.setAttribute("aria-current", "page"); else b.removeAttribute("aria-current");
    });
  }

  (function () { var s0 = activeSection(); if (s0) { cur = s0.id.replace(/^view-/, ""); stack = [{ v: cur }]; } })();
  var prev = window.showView;
  window.showView = function (name) {
    if (depth > 0) return prev.apply(this, arguments);
    var opener = document.activeElement, restore = null, kind = "forward";
    var s1 = activeSection(); if (s1) { var c1 = s1.id.replace(/^view-/, ""); if (c1 !== cur) { cur = c1; if (!stack.length || stack[stack.length - 1].v !== c1) stack = [{ v: c1 }]; } }
    if (cur === null) { kind = "boot"; stack = [{ v: name }]; }
    else if (name === cur) kind = "same";
    else if (stack.length > 1 && stack[stack.length - 2].v === name) {
      kind = "back"; stack.pop(); restore = stack[stack.length - 1].opener || null; stack[stack.length - 1].opener = null;
      if (!fromPop) { ignore++; history.back(); }
    } else if (ROOTS[name]) {
      kind = "root";
      var d = name === "home" ? 1 : 2, k = stack.length - d;
      stack = name === "home" ? [{ v: "home" }] : [{ v: "home" }, { v: name }];
      if (k > 0) { ignore++; pending = function () { if (d === 2) history.pushState({ v: name }, ""); else history.replaceState({ v: "home" }, ""); }; history.go(-k); }
      else if (k === 0) history.replaceState({ v: name }, "");
      else history.pushState({ v: name }, "");
    } else {
      stack[stack.length - 1].opener = opener; stack.push({ v: name }); history.pushState({ v: name }, "");
    }
    cur = name;
    depth++;
    var r;
    try { r = prev.apply(this, arguments); } finally { depth--; }
    markNav();
    if (kind !== "same" && kind !== "boot") {
      var sec = activeSection();
      if (sec) setTimeout(function () { focusScreen(sec, restore); }, 60);
    }
    booted = true;
    return r;
  };

  try { history.replaceState({ v: "home" }, ""); } catch (e) {}
  window.addEventListener("popstate", function () {
    if (ignore > 0) { ignore--; if (pending) { var p = pending; pending = null; p(); } return; }
    if (blocked()) { history.pushState({ v: cur }, ""); say("اطلع من الشاشة دي بالزرار الأول: خروج أو إنهاء."); return; }
    if (stack.length > 1) { fromPop = true; try { window.showView(stack[stack.length - 2].v); } finally { fromPop = false; } }
  });

  /* ---------- النوافذ ---------- */
  var mstack = [];
  var FOC = 'button,[href],input,select,textarea,[tabindex]:not([tabindex="-1"])';
  function setBg(on) {
    Array.prototype.forEach.call(document.body.children, function (el) {
      if (el.classList.contains("modal") || el.id === "nav-live" || /^(SCRIPT|STYLE|LINK)$/.test(el.tagName)) return;
      if (on) el.setAttribute("inert", ""); else el.removeAttribute("inert");
    });
  }
  function opened(el) {
    if (mstack.some(function (m) { return m.el === el; })) return;
    if (mstack.length) mstack[mstack.length - 1].el.setAttribute("inert", "");
    mstack.push({ el: el, opener: document.activeElement });
    setBg(true);
    setTimeout(function () {
      var h = el.querySelector("h1,h2,h3"), t = null;
      if (h && h.textContent.trim()) { h.setAttribute("tabindex", "-1"); t = h; }
      else { var f = el.querySelectorAll(FOC); t = f[0] || null; }
      if (t) { try { t.focus(); } catch (e) {} }
    }, 60);
  }
  function closed(el) {
    var i = -1; mstack.forEach(function (m, j) { if (m.el === el) i = j; });
    if (i < 0) return;
    var m = mstack.splice(i, 1)[0];
    if (!mstack.length) setBg(false); else mstack[mstack.length - 1].el.removeAttribute("inert");
    el.removeAttribute("inert");
    setTimeout(function () { if (visible(m.opener)) { try { m.opener.focus({ preventScroll: true }); } catch (e) {} } }, 60);
  }
  var watched = new WeakSet();
  function watch(el) {
    if (watched.has(el)) return; watched.add(el);
    new MutationObserver(function () { if (el.hidden) closed(el); else opened(el); }).observe(el, { attributes: true, attributeFilter: ["hidden"] });
    if (!el.hidden) opened(el);
  }
  document.querySelectorAll(".modal").forEach(watch);
  new MutationObserver(function (ms) {
    ms.forEach(function (m) { m.addedNodes.forEach(function (n) { if (n.nodeType === 1 && n.classList && n.classList.contains("modal")) watch(n); }); });
  }).observe(document.body, { childList: true });
  document.addEventListener("keydown", function (e) {
    if (e.key !== "Tab" || !mstack.length) return;
    var top = mstack[mstack.length - 1].el;
    var f = Array.prototype.filter.call(top.querySelectorAll(FOC), function (x) { return !x.disabled && visible(x); });
    if (!f.length) { e.preventDefault(); return; }
    var a = document.activeElement, first = f[0], last = f[f.length - 1];
    if (!top.contains(a)) { e.preventDefault(); first.focus(); }
    else if (e.shiftKey && (a === first || a.getAttribute("tabindex") === "-1")) { e.preventDefault(); last.focus(); }
    else if (!e.shiftKey && a === last) { e.preventDefault(); first.focus(); }
  });
})();
