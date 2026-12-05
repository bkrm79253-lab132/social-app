/* ============================================================
   js/24-identity.js - هوية الحساب: صورة الملف، النوع، اسم العملة
   Account identity: photo avatar, gender lock, credit unit labels.
   Loaded last; only adds behaviour, never rewrites existing renders.
   ============================================================ */
(function () {
  "use strict";
  const MAX_BYTES = 2 * 1024 * 1024;
  const OK_TYPES = ["image/jpeg", "image/png", "image/webp"];
  const AV_SIZE = 512;

  /* ---------- 1. avatar rendering ---------- */
  window.setAvatar = function (el, url, fallback) {
    if (!el) return;
    const cur = el.querySelector("img.av-img");
    if (url) { if (cur && cur.getAttribute("src") === url) return; }
    else if (!cur && el.textContent === (fallback || "")) return;
    el.textContent = "";
    el.classList.toggle("has-photo", !!url);
    if (url) {
      const img = document.createElement("img");
      img.src = url;
      img.alt = "";
      img.loading = "lazy";
      img.decoding = "async";
      img.className = "av-img";
      el.appendChild(img);
    } else {
      el.textContent = fallback || "";
    }
  };

  /* ---------- 2. credit unit: كوينز للذكر، ماسات للأنثى ---------- */
  const UNITS = {
    male: { label: "كوينز", icon: '<svg viewBox="0 0 24 24" aria-hidden="true" focusable="false"><circle cx="12" cy="12" r="8.2"></circle><path d="M9.4 9.6h5.2M9.4 14.4h5.2M12 7.6v8.8"></path></svg>' },
    female: { label: "ماسات", icon: '<svg viewBox="0 0 24 24" aria-hidden="true" focusable="false"><path d="M7 4h10l4 5-9 11L3 9z"></path><path d="M3 9h18M9.5 4 7 9l5 11 5-11-2.5-5"></path></svg>' }
  };
  function unitFor(gender) { return gender === "female" ? UNITS.female : UNITS.male; }
  window.creditUnit = function () { return unitFor(typeof myGender === "undefined" ? "" : myGender); };

  const CREDIT_RE = /^(\s*)([0-9٠-٩][0-9٠-٩,.\u066B\u066C]*)(\s*)(كوينز|ماسات|ماسات)(\s*)$/;
  function relabelCredits(root) {
    const u = unitFor(typeof myGender === "undefined" ? "" : myGender);
    const walk = document.createTreeWalker(root || document.body, NodeFilter.SHOW_TEXT, null);
    const hits = [];
    while (walk.nextNode()) {
      const n = walk.currentNode;
      if (!n.nodeValue || n.nodeValue.length > 40) continue;
      if (CREDIT_RE.test(n.nodeValue)) hits.push(n);
    }
    for (const n of hits) {
      const m = n.nodeValue.match(CREDIT_RE);
      const wrap = document.createElement("span");
      wrap.className = "credit-unit";
      wrap.setAttribute("data-credit", u.label);
      const num = document.createElement("span");
      num.className = "credit-num";
      num.textContent = m[2];
      const ic = document.createElement("span");
      ic.className = "credit-ic";
      ic.setAttribute("aria-hidden", "true");
      ic.innerHTML = u.icon;
      const lb = document.createElement("span");
      lb.className = "credit-lb";
      lb.textContent = u.label;
      wrap.append(num, ic, lb);
      n.parentNode.replaceChild(wrap, n);
    }
  }
  window.relabelCredits = relabelCredits;

  /* ---------- 3. gender prompt for accounts without one ---------- */
  async function askGenderIfMissing() {
    if (typeof me === "undefined" || !me || !me.id) return;
    if (myGender === "male" || myGender === "female") { var stale = document.getElementById("gender-gate"); if (stale) stale.remove(); return; }
    if (document.getElementById("gender-gate")) return;
    const d = document.createElement("div");
    d.id = "gender-gate";
    d.className = "gender-gate";
    d.setAttribute("role", "dialog");
    d.setAttribute("aria-modal", "true");
    d.innerHTML =
      '<div class="gg-box">' +
      '<h2>تحديد النوع</h2>' +
      '<p class="sub">النوع يحدد اسم العملة في حسابك. لا يمكن تغييره بعد الاختيار، والتغيير الوحيد عن طريق الإدارة.</p>' +
      '<button type="button" class="gg-male">ذكر</button>' +
      '<button type="button" class="gg-female">أنثى</button>' +
      '<p class="gg-msg sub" role="status"></p>' +
      "</div>";
    document.body.appendChild(d);
    const msg = d.querySelector(".gg-msg");
    const save = async (g) => {
      msg.textContent = "جارٍ الحفظ...";
      try {
        const { error } = await sb.from("profiles").update({ gender: g }).eq("id", me.id);
        if (error) throw error;
        try { myGender = g; } catch (e) { window.myGender = g; }
        d.remove();
        relabelCredits(document.body);
        if (typeof window.loadMe === "function") { try { await window.loadMe(); } catch (e) {} }
      } catch (e) {
        msg.textContent = "تعذّر الحفظ. جرّب مرة أخرى.";
      }
    };
    d.querySelector(".gg-male").addEventListener("click", () => save("male"));
    d.querySelector(".gg-female").addEventListener("click", () => save("female"));
  }

  /* ---------- 4. avatar upload ---------- */
  function pickFile() {
    return new Promise((resolve) => {
      const inp = document.createElement("input");
      inp.type = "file";
      inp.accept = "image/jpeg,image/png,image/webp";
      inp.style.display = "none";
      inp.addEventListener("change", () => resolve(inp.files && inp.files[0] ? inp.files[0] : null), { once: true });
      document.body.appendChild(inp);
      inp.click();
    });
  }

  function squareJpeg(file) {
    return new Promise((resolve, reject) => {
      const url = URL.createObjectURL(file);
      const img = new Image();
      img.onload = () => {
        try {
          const side = Math.min(img.naturalWidth, img.naturalHeight);
          const sx = (img.naturalWidth - side) / 2;
          const sy = (img.naturalHeight - side) / 2;
          const c = document.createElement("canvas");
          c.width = AV_SIZE; c.height = AV_SIZE;
          const ctx = c.getContext("2d");
          ctx.imageSmoothingQuality = "high";
          ctx.drawImage(img, sx, sy, side, side, 0, 0, AV_SIZE, AV_SIZE);
          URL.revokeObjectURL(url);
          c.toBlob((b) => (b ? resolve(b) : reject(new Error("blob"))), "image/jpeg", 0.86);
        } catch (e) { URL.revokeObjectURL(url); reject(e); }
      };
      img.onerror = () => { URL.revokeObjectURL(url); reject(new Error("decode")); };
      img.src = url;
    });
  }

  async function changeAvatar(statusEl) {
    const say = (t) => { if (statusEl) statusEl.textContent = t; };
    const file = await pickFile();
    if (!file) return;
    if (OK_TYPES.indexOf(file.type) < 0) { say("الصورة لازم تكون JPG أو PNG أو WEBP."); return; }
    if (file.size > MAX_BYTES) { say("أقصى حجم للصورة 2 ميجا."); return; }
    say("جارٍ تجهيز الصورة...");
    let blob;
    try { blob = await squareJpeg(file); } catch (e) { say("تعذّر قراءة الصورة. جرّب صورة أخرى."); return; }
    const path = me.id + "/avatar-" + Date.now() + ".jpg";
    say("جارٍ الرفع...");
    const up = await sb.storage.from("avatars").upload(path, blob, { contentType: "image/jpeg", upsert: true, cacheControl: "3600" });
    if (up.error) { say("تعذّر رفع الصورة. يمكن إعادة المحاولة."); return; }
    const { data: pub } = sb.storage.from("avatars").getPublicUrl(path);
    const url = pub && pub.publicUrl;
    if (!url) { say("تعذّر الحصول على رابط الصورة."); return; }
    const upd = await sb.from("profiles").update({ avatar_url: url }).eq("id", me.id);
    if (upd.error) { say("تعذّر حفظ التغييرات. يمكن إعادة المحاولة."); return; }
    try { myAvatarUrl = url; } catch (e) { window.myAvatarUrl = url; }
    document.querySelectorAll("#acc-avatar, #profile-box > .person:first-of-type .avatar").forEach((el) => setAvatar(el, url, ""));
    say("تم تحديث صورتك.");
  }

  function mountAvatarTools() {
    const box = document.getElementById("profile-box");
    if (!box) return;
    if (box.dataset.mine === "1" && !box.querySelector(".av-edit")) {
      const rows = box.querySelectorAll(".person");
      const host = rows.length > 1 ? rows[rows.length - 1] : box;
      const b = document.createElement("button");
      b.type = "button";
      b.className = "secondary av-edit";
      b.textContent = "تغيير الصورة";
      const msg = document.createElement("p");
      msg.className = "sub av-msg";
      msg.setAttribute("role", "status");
      b.addEventListener("click", () => changeAvatar(msg));
      const editBtn = [].slice.call(box.querySelectorAll("button")).filter(function (x) { return /تعديل الملف/.test(x.textContent || ""); })[0];
      if (editBtn) {
        const row = document.createElement("div");
        row.className = "av-actions";
        editBtn.parentNode.insertBefore(row, editBtn);
        row.appendChild(editBtn);
        row.appendChild(b);
      } else {
        host.appendChild(b);
      }
      if (host !== box) host.parentNode.insertBefore(msg, host.nextSibling);
      else box.appendChild(msg);
    }
    if (box.dataset.mine === "0" && !box.querySelector(".av-report")) {
      const actions = box.querySelectorAll(".person");
      const host = actions[actions.length - 1] || box;
      const r = document.createElement("button");
      r.type = "button";
      r.className = "secondary av-report";
      r.textContent = "بلاغ عن الصورة";
      r.addEventListener("click", async () => {
        r.disabled = true;
        const { error } = await sb.from("reports").insert({ reporter: me.id, reported: box.dataset.uid, reason: "بلاغ عن صورة الملف" });
        r.textContent = error ? "تعذّر إرسال البلاغ. يمكن إعادة المحاولة." : "تم إرسال البلاغ.";
        if (error) r.disabled = false;
      });
      host.appendChild(r);
    }
  }

  function paintAvatars() {
    const url = (typeof myAvatarUrl !== "undefined" && myAvatarUrl) || "";
    const letter = (typeof myName !== "undefined" && myName ? String(myName).slice(0, 1) : "؟");
    const acc = document.getElementById("acc-avatar");
    if (acc) setAvatar(acc, url, letter);
  }
  window.paintAvatars = paintAvatars;

  function mountAccountAvatar() {
    const acc = document.getElementById("acc-avatar");
    if (!acc || acc.dataset.avBound) return;
    acc.dataset.avBound = "1";
    acc.style.cursor = "pointer";
    acc.setAttribute("role", "button");
    acc.setAttribute("aria-label", "تغيير صورة الملف");
    acc.addEventListener("click", () => changeAvatar(null));
  }

  /* ---------- 5. boot ---------- */
  function boot() {
    relabelCredits(document.body);
    let pending = false;
    const mo = new MutationObserver(() => {
      if (pending) return;
      pending = true;
      setTimeout(() => {
        pending = false;
        relabelCredits(document.body);
        paintAvatars();
        mountAvatarTools();
        mountAccountAvatar();
      }, 350);
    });
    mo.observe(document.body, { childList: true, subtree: true });
    var gateTries = 0;
    (function waitForProfile() {
      if (typeof me !== "undefined" && me && (myGender === "male" || myGender === "female")) { askGenderIfMissing(); return; }
      if (gateTries++ < 12) { setTimeout(waitForProfile, 700); return; }
      askGenderIfMissing();
    })();
    setTimeout(() => { paintAvatars(); mountAvatarTools(); mountAccountAvatar(); }, 4000);
    setInterval(paintAvatars, 2500);
  }
  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", boot);
  else boot();
})();
