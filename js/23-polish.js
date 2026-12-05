/* ============================================================
   js/23-polish.js — تحسينات الشكل الداخلي (حالات فاضية + تفاصيل)
   Adds nothing to the data layer: it only decorates containers that
   render an empty state, keeps TalkBack labels intact, and adds
   small accessibility touches (aria-current on the tab bar).
   Safe by design: it never rewrites content a screen already shows.
   ============================================================ */
(function () {
  "use strict";

  /* ---------- icons (stroke, 24x24) ---------- */
  var ICONS = {
    post: '<path d="M4 5h16v11H8l-4 4z"/><path d="M8 9h8M8 12.5h5"/>',
    users: '<circle cx="9" cy="8" r="3.2"/><path d="M3 20a6 6 0 0 1 12 0"/><path d="M16.5 5.6a3.2 3.2 0 0 1 0 5.8"/><path d="M18 20a5.6 5.6 0 0 0-2-4.3"/>',
    chat: '<path d="M21 11.5a8 8 0 0 1-8 8H4l2-3a8 8 0 1 1 15-5z"/><path d="M8.5 11.5h.01M12 11.5h.01M15.5 11.5h.01"/>',
    phone: '<path d="M5 4h4l2 5-2.5 1.5a11 11 0 0 0 5 5L15 13l5 2v4a2 2 0 0 1-2 2A16 16 0 0 1 3 6a2 2 0 0 1 2-2z"/>',
    bell: '<path d="M18 9a6 6 0 1 0-12 0c0 6-2.5 7-2.5 7h17S18 15 18 9z"/><path d="M10 20a2.2 2.2 0 0 0 4 0"/>',
    mic: '<rect x="9" y="3" width="6" height="11" rx="3"/><path d="M5 11a7 7 0 0 0 14 0"/><path d="M12 18v3"/>',
    camera: '<rect x="3" y="6" width="18" height="13" rx="3"/><circle cx="12" cy="12.5" r="3.4"/><path d="M8.5 6l1.2-2h4.6l1.2 2"/>',
    shield: '<path d="M12 3l7 3v5c0 5-3.5 8.5-7 10-3.5-1.5-7-5-7-10V6z"/><path d="M9.5 12l2 2 3.5-4"/>',
    star: '<path d="M12 3l2.7 5.6 6.1.8-4.5 4.2 1.1 6-5.4-2.9-5.4 2.9 1.1-6L3 9.4l6.1-.8z"/>',
    gift: '<path d="M4 10h16v10H4z"/><path d="M3 7h18v3H3z"/><path d="M12 7v13"/><path d="M12 7c-2.5 0-4-1-4-2.5S9.5 2 12 7c2.5-5 4-4.5 4-2.5S14.5 7 12 7z"/>',
    search: '<circle cx="11" cy="11" r="6.5"/><path d="M20 20l-4.2-4.2"/>'
  };

  /* ---------- registry: container -> empty-state shape ---------- */
  var REG = [
    { sel: "#posts-list", icon: "post", title: "لا منشورات حتى الآن",
      hint: "لا توجد منشورات حتى الآن. يكفي نص بسيط ليتفاعل الأعضاء.",
      act: { label: "أول منشور", target: "#composer-open" } },
    { sel: "#home-online-list", icon: "users", title: "لا أحد متصل الآن",
      hint: "أول ما حد يفتح التطبيق هتلاقيه هنا." },
    { sel: "#people-mini", icon: "users", title: "لا يوجد أعضاء حتى الآن",
      hint: "يمكن استخدام المطابقة أو البحث بالاسم من صفحة الأعضاء.",
      act: { label: "المطابقة", target: "#rnd-open" } },
    { sel: "#convo-list", icon: "chat", title: "لا توجد محادثات خاصة حتى الآن",
      hint: "يمكن بدء محادثة من صفحة الأعضاء أو التحدث في الغرفة العامة.",
      act: { label: "تصفّح الأعضاء", target: '[data-go="people"]' } },
    { sel: "#list", icon: "chat", title: "لا رسائل حتى الآن",
      hint: "يمكن إرسال أول رسالة من الخانة أدناه.", compact: true },
    { sel: "#room-chat-list", icon: "chat", title: "لا رسائل في الغرفة حتى الآن",
      hint: "ستظهر هنا أول رسالة للجميع.", compact: true },
    { sel: "#call-history-list", icon: "phone", title: "لا مكالمات حتى الآن",
      hint: "ستظهر هنا أول مكالمة صوت أو فيديو.",
      act: { label: "بدء مكالمة", target: '[data-go="calls"]' } },
    { sel: "#follows-list", icon: "users", title: "لا متابعات حتى الآن",
      hint: "سيظهر المتابعون والزوار هنا عند أول تفاعل." },
    { sel: "#notif-list", icon: "bell", title: "لا توجد إشعارات",
      hint: "سنبلغك هنا بأي رد أو متابعة أو هدية." },
    { sel: "#rooms-list", icon: "mic", title: "لا توجد غرف صوتية الآن",
      hint: "يمكن إنشاء غرفة وجمع الأصدقاء على الميكروفون.",
      act: { label: "إنشاء غرفة", target: "#room-create-open" } },
    { sel: "#album-list", icon: "camera", title: "الألبوم فارغ",
      hint: "لم يضف صاحب الحساب صورًا بعد." },
    { sel: "#my-album", icon: "camera", title: "لا توجد صور في ألبومك",
      hint: "يمكن إضافة صورة من المعرض ليتعرف الأعضاء أسرع." },
    { sel: "#active-calls-list", icon: "phone", title: "لا توجد مكالمات جارية",
      hint: "ستظهر هنا المكالمات الجارية.", compact: true },
    { sel: "#blocked-list", icon: "shield", title: "لا يوجد أحد محظور",
      hint: "سيظهر هنا كل من تحظره، ويمكنك التراجع عن الحظر." },
    { sel: "#room-invite-list", icon: "users", title: "لا يوجد من يمكن دعوته",
      hint: "يمكن المحاولة مرة أخرى بعد قليل.", compact: true },
    { sel: "#room-members", icon: "mic", title: "لا يوجد أعضاء غيرك",
      hint: "يمكن دعوة صديق للانضمام إلى الغرفة.", compact: true },
    { sel: "#agencies-list", icon: "shield", title: "لا وكالات حتى الآن",
      hint: "ستظهر هنا الوكالات التي تُنشأ.", compact: true },
    { sel: "#reports-list", icon: "shield", title: "لا بلاغات",
      hint: "ستظهر هنا جميع البلاغات الواردة.", compact: true },
    { sel: "#admin-users-list", icon: "users", title: "لا نتائج",
      hint: "يمكن إعادة البحث بكلمة أخرى.", compact: true },
    { sel: "#admin-gifts-list", icon: "gift", title: "لا هدايا",
      hint: "سيظهر هنا سجل الهدايا.", compact: true },
    { sel: "#admin-rooms-list", icon: "mic", title: "لا غرف",
      hint: "ستظهر هنا الغرف المفتوحة.", compact: true },
    { sel: "#levels-list", icon: "star", title: "لا مستويات",
      hint: "ستظهر هنا المستويات.", compact: true },
  ];

  var LOADING = /(بنحمّل|نحمّل|جارٍ|جاري|تحميل)/;

  function svg(name) {
    return '<svg viewBox="0 0 24 24" aria-hidden="true" focusable="false">' + (ICONS[name] || ICONS.chat) + "</svg>";
  }

  function loneEmptyP(el) {
    var ps = [];
    for (var i = 0; i < el.children.length; i++) {
      var c = el.children[i];
      if (c.tagName !== "P" || c.children.length) continue;
      var cls = " " + (c.className || "") + " ";
      if (cls.indexOf(" sub ") === -1 && cls.indexOf(" themes-hint ") === -1) continue;
      if (!c.textContent.trim() || LOADING.test(c.textContent)) continue;
      ps.push(c);
    }
    if (ps.length !== 1) return null;
    if (el.children.length > 3) return null;
    return ps[0];
  }

  function makeEmpty(spec, standalone) {
    var wrap = document.createElement("div");
    wrap.className = "empty" + (spec.compact ? " compact" : "");
    wrap.setAttribute("role", "note");
    if (standalone) wrap.setAttribute("data-pl", "1");

    var ico = document.createElement("span");
    ico.className = "empty-ico";
    ico.setAttribute("aria-hidden", "true");
    ico.innerHTML = svg(spec.icon);
    wrap.appendChild(ico);

    if (spec.title) {
      var t = document.createElement("p");
      t.className = "empty-title";
      t.textContent = spec.title;
      wrap.appendChild(t);
    }

    if (spec.hint) {
      var hint = document.createElement("p");
      hint.className = "empty-hint";
      hint.textContent = spec.hint;
      wrap.appendChild(hint);
    }

    if (spec.act && spec.act.label) {
      var btn = document.createElement("button");
      btn.type = "button";
      btn.className = "empty-act";
      btn.textContent = spec.act.label;
      var target = spec.act.target;
      btn.addEventListener("click", function () {
        var t2 = target ? document.querySelector(target) : null;
        if (t2 && typeof t2.click === "function") t2.click();
      });
      wrap.appendChild(btn);
    }
    return wrap;
  }

  function upgrade(el, spec) {
    if (spec.skip) return;
    var existing = el.querySelector(":scope > .empty");
    var p = loneEmptyP(el);

    if (p && p.parentElement === el) {          /* the app's own empty sentence */
      if (existing) existing.remove();
      var wrap = makeEmpty(spec, false);
      var gen = wrap.querySelector(".empty-title");
      if (gen) gen.remove();                   /* the app's sentence wins */
      el.insertBefore(wrap, p);                 /* wrap goes in first, then p moves inside */
      p.className = "empty-title";
      wrap.insertBefore(p, wrap.children[1] || null);
      return;
    }

    var others = 0;
    for (var i = 0; i < el.children.length; i++) {
      if (!el.children[i].classList.contains("empty")) others++;
    }
    if (existing) {
      if (existing.getAttribute("data-pl") === "1" && others > 0) existing.remove();
      return;
    }
    if (others === 0 && !el.textContent.trim()) el.appendChild(makeEmpty(spec, true));
  }

  function scan() {
    for (var i = 0; i < REG.length; i++) {
      var spec = REG[i];
      if (spec.skip) continue;
      var nodes = document.querySelectorAll(spec.sel);
      for (var j = 0; j < nodes.length; j++) {
        try { upgrade(nodes[j], spec); } catch (e) { /* keep the pass alive */ }
      }
    }
  }

  /* debounce bursts of renders into one pass */
  var t = null;
  function schedule() {
    if (t) clearTimeout(t);
    t = setTimeout(function () { t = null; scan(); }, 450);
  }

  function watch() {
    if (!window.MutationObserver) return;
    var mo = new MutationObserver(schedule);
    REG.forEach(function (spec) {
      if (spec.skip) return;
      document.querySelectorAll(spec.sel).forEach(function (el) {
        mo.observe(el, { childList: true });
      });
    });
    /* containers that appear later (dynamic panels) */
    var body = new MutationObserver(function () { schedule(); });
    body.observe(document.body, { childList: true, subtree: false });
  }

  /* ---------- tab bar: aria-current for screen readers ---------- */
  function syncTabs() {
    var nav = document.querySelector("nav.tabs");
    if (!nav) return;
    var btns = nav.querySelectorAll("button");
    for (var i = 0; i < btns.length; i++) {
      if (btns[i].classList.contains("active")) btns[i].setAttribute("aria-current", "page");
      else btns[i].removeAttribute("aria-current");
    }
  }

  /* ---------- lazy images ---------- */
  function lazyImages() {
    var imgs = document.querySelectorAll("img:not([loading])");
    for (var i = 0; i < imgs.length; i++) imgs[i].setAttribute("loading", "lazy");
  }

  function boot() {
    scan();
    watch();
    syncTabs();
    lazyImages();
    var nav = document.querySelector("nav.tabs");
    if (nav) nav.addEventListener("click", function () { setTimeout(syncTabs, 30); });
    if (window.MutationObserver) {
      var lt = null;
      new MutationObserver(function () {
        if (lt) clearTimeout(lt);
        lt = setTimeout(lazyImages, 700);
      }).observe(document.body, { childList: true, subtree: true });
    }
  }

  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", boot);
  else boot();
  window.addEventListener("load", schedule);
})();

/* قاعدة الشاشات الجانبية: سهم رجوع في الهيدر + إخفاء شريحة تواصل */
(function () {
  var ROOT = { home: 1, messages: 1, calls: 1, rooms: 1, account: 1 };
  var btn = document.getElementById("hdr-back");
  if (!btn) {
    btn = document.createElement("button");
    btn.id = "hdr-back";
    btn.type = "button";
    btn.className = "hdr-back";
    btn.hidden = true;
    btn.setAttribute("aria-label", "رجوع");
    btn.innerHTML = '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M9 5l7 7-7 7"/></svg><span>رجوع</span>';
    document.body.appendChild(btn);
  }
  var prevRoot = "account", last = null, mem = {};
  function currentView() {
    var s = [].slice.call(document.querySelectorAll("section[id^='view-']")).filter(function (x) { return !x.hidden; });
    return s.length ? s[s.length - 1].id.replace("view-", "") : "home";
  }
  function goRoot(name) {
    var t = ROOT[name] ? name : "account";
    if (typeof showView === "function") showView(t);
    var y = mem[t] || 0;
    requestAnimationFrame(function () { try { window.scrollTo(0, y); } catch (e) {} });
  }
  btn.addEventListener("click", function () {
    var sbk = document.getElementById("set-back");
    if (sbk && !sbk.hidden && sbk.offsetParent !== null) { sbk.click(); return; }
    if (history.state && history.state.instinctSide) { try { history.back(); return; } catch (e) {} }
    goRoot(prevRoot);
  });
  window.addEventListener("popstate", function () {
    if (currentView() === "settings") { try { history.pushState({ instinctSide: "settings" }, ""); } catch (e) {} return; }
    if (!ROOT[currentView()]) goRoot(prevRoot);
  });
  function tick() {
    var n = currentView();
    if (n === last) return;
    if (last && ROOT[last]) mem[last] = window.scrollY || 0;
    last = n;
    var side = !ROOT[n];
    document.body.classList.toggle("sub-full", side);
    btn.hidden = !side;
    if (side) { try { if (!history.state || !history.state.instinctSide) history.pushState({ instinctSide: n }, ""); } catch (e) {} }
    else { prevRoot = n; }
  }
  setInterval(tick, 200);
  tick();
})();


/* NUMLATN: توحيد الأرقام لاتينية في التواريخ والأوقات */
(function(){["toLocaleDateString","toLocaleTimeString","toLocaleString"].forEach(function(k){var o=Date.prototype[k];Date.prototype[k]=function(l,p){if(l==="ar-EG")l="ar-EG-u-nu-latn";return o.call(this,l,p);};});})();
