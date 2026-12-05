/* ============================================================
   js/06-profile-levels.js - الملف الشخصي والمستويات
   Profile page and levels
   Open profile, supporter/host levels (loadLevels, decorateName badges), admin levels editor. Metric names: LVL_METRIC_AR.
   
   ملاحظة: ملفات js/ بتتحمّل بالترتيب (01 ثم 02 ...) من app.html وكلها في نفس النطاق العام.
   Note: the files in js/ load in numeric order from app.html and share one global scope.
   ============================================================ */
// ---------- profile page ----------
let profileBack = "people";
async function openProfile(uid, hint) {
  showView("profile");
  const box = $("profile-box");
  box.innerHTML = '<p class="sub">جارٍ تحميل الملف...</p>';
  const { data: pr } = await sb.from("profiles").select("id, display_name, gender, avatar, avatar_url, region, created_at, user_code, age, bio").eq("id", uid).maybeSingle();
  let online = null;
  if (presence) {
    const st = presence.presenceState();
    for (const k of Object.keys(st)) for (const p of st[k]) if (p.id === uid) online = p;
  }
  const name = (pr && pr.display_name) || (online && online.name) || (hint && hint.name) || "مستخدم";
  const avatar = (pr && pr.avatar) || (online && online.avatar) || "";
  const gender = (pr && pr.gender) || (online && online.gender) || "";
  const region = (pr && pr.region) || (online && online.region) || "";
  await loadLevels([uid]);
  box.innerHTML = "";
  const head = document.createElement("div"); head.className = "person";
  const av = document.createElement("div"); av.className = "avatar"; av.style.fontSize = "1.6rem";
  setAvatar(av, pr && pr.avatar_url, avatar || name.slice(0, 1));
  box.dataset.uid = uid; box.dataset.mine = (uid === me.id) ? "1" : "0";
  const nm = document.createElement("b"); nm.className = "nm"; nm.style.flex = "1";
  nm.textContent = name + (online ? " — متصل" : "");
  if (gender === "male" || gender === "female") { const gi = document.createElement("span"); gi.className = "gender-wrap"; gi.innerHTML = genderIcon(gender); nm.appendChild(gi); }
  const bi = document.createElement("span"); bi.className = "lvl-badges"; bi.innerHTML = lvlBadgeIcons(uid); nm.appendChild(bi);
  head.append(av, nm); box.appendChild(head);
  const meta = document.createElement("p"); meta.className = "sub";
  meta.textContent = (region ? "المنطقة: " + region + " — " : "") + (pr && pr.created_at ? "عضو من " + new Date(pr.created_at).toLocaleDateString("ar-EG") : "") + (pr && pr.user_code ? " — ID: " + pr.user_code : "");
  box.appendChild(meta);
  if (pr && pr.age) { const ag = document.createElement("p"); ag.className = "sub"; ag.textContent = "العمر: " + pr.age; box.appendChild(ag); }
  if (pr && pr.bio) { const bi = document.createElement("p"); bi.className = "sub"; bi.textContent = pr.bio; box.appendChild(bi); }
  await loadLevels([uid]);
  if (lvlNames(uid)) {
    const lv = document.createElement("p"); lv.className = "lvl-line"; lv.setAttribute("role", "status");
    lv.textContent = "المستوى: " + [lvlOf(uid).supporter, lvlOf(uid).host].filter(Boolean).map((x) => x.badge + " " + x.name).join(" • ");
    box.appendChild(lv);
    const pf = lvlPerks(uid); if (pf.frame) { av.classList.add("frame"); av.style.setProperty("--lvlc", pf.frame.color); }
  }
  // counts
  const cnt = document.createElement("p"); cnt.className = "sub";
  let followers = "—", following = "—";
  try {
    const { data: fc } = await sb.rpc("follow_counts", { p_user: uid });
    if (fc && fc.length) { followers = fc[0].followers; following = fc[0].following; }
  } catch (e) {}
  cnt.textContent = "المتابعون: " + followers + " — المتابعات: " + following;
  box.appendChild(cnt);
  // actions
  const actions = document.createElement("div"); actions.className = "person";
  if (uid === me.id) {
    const be = document.createElement("button"); be.className = "secondary"; be.innerHTML = svgIc("edit") + " تعديل الملف";
    be.addEventListener("click", () => { $("edit-profile-open").click(); });
    actions.appendChild(be);
  } else {
    const bfol = document.createElement("button"); bfol.className = "secondary";
    const isF = myFollowing.has(uid);
    bfol.innerHTML = svgIc(isF ? "check" : "plus") + (isF ? " متابع" : " تابع");
    bfol.setAttribute("aria-label", (isF ? "إلغاء متابعة " : "تابع ") + name);
    bfol.addEventListener("click", async () => {
      if (myFollowing.has(uid)) { await sb.rpc("unfollow_user", { p_target: uid }); }
      else { await sb.rpc("follow_user", { p_target: uid }); }
      await refreshFollowing(); openProfile(uid, hint);
    });
    const bm = document.createElement("button"); bm.textContent = "مراسلة"; bm.className = "secondary";
    bm.addEventListener("click", () => openDm(uid, name));
    const bv = document.createElement("button"); bv.textContent = "صوت"; bv.className = "secondary";
    bv.addEventListener("click", () => invite(online || { id: uid, name, gender, dnd: false }, "voice"));
    const bvd = document.createElement("button"); bvd.textContent = "فيديو"; bvd.className = "secondary";
    bvd.addEventListener("click", () => invite(online || { id: uid, name, gender, dnd: false }, "video"));
    const balb = document.createElement("button"); balb.className = "secondary"; balb.innerHTML = svgIc("image");
    balb.setAttribute("aria-label", "ألبوم صور " + name);
    balb.addEventListener("click", () => openAlbum(uid, name));
    const bblk = document.createElement("button"); bblk.className = "secondary"; bblk.innerHTML = svgIc("ban");
    bblk.setAttribute("aria-label", "حظر " + name);
    bblk.addEventListener("click", async () => {
      if (!(await uiConfirm("تحظر " + name + "؟ لن يستطيع محادثتك أو رؤيتك.", { ok: "حظر", danger: true }))) return;
      await sb.rpc("block_user", { p_target: uid });
      await refreshBlocks(); showView(profileBack);
    });
    const brp = document.createElement("button"); brp.className = "secondary"; brp.innerHTML = svgIc("flag");
    brp.setAttribute("aria-label", "إبلاغ عن " + name);
    brp.addEventListener("click", async () => {
      const reason = await uiAsk("اكتب سبب البلاغ (اختياري):", { title: "إبلاغ", ok: "إرسال البلاغ" });
      if (reason === null) return;
      await sb.rpc("report_user", { p_target: uid, p_reason: reason });
      uiSay("وصل البلاغ إلى الإدارة. شكرًا.");
    });
    actions.append(bfol, bm, bv, bvd, balb, bblk, brp);
  }
  box.appendChild(actions);
  // their posts
  const ph = document.createElement("h2"); ph.textContent = "المنشورات"; box.appendChild(ph);
  if (uid !== me.id && !myFollowing.has(uid)) {
    const pn = document.createElement("p"); pn.className = "sub";
    pn.textContent = "منشورات " + name + " متاحة للمتابعين فقط. تابعه لتراها.";
    box.appendChild(pn); return;
  }
  const { data: posts } = await sb.from("posts").select("id, author, body, image_path, created_at").eq("author", uid).order("created_at", { ascending: false }).limit(50);
  if (!posts || !posts.length) { const pn = document.createElement("p"); pn.className = "sub"; pn.textContent = "مفيش منشورات لسه."; box.appendChild(pn); return; }
  const prLite = { display_name: name, avatar, avatar_url: (pr && pr.avatar_url) || "" };
  for (const post of posts) box.appendChild(postCard(post, prLite));
}
$("profile-back").addEventListener("click", () => showView(profileBack));

// ---------- levels ----------
const levelCache = new Map();
const levelTs = new Map();
const LVL_METRIC_AR = { call_minutes: "دقائق المكالمات", room_minutes: "دقائق الغرف", followers: "متابعين", support_given: "نقطة دعم وهدايا", support_received: "نقطة دعم مستلم", activity: "نقطة نشاط", host_score: "نقطة استضافة" };
async function loadLevels(ids) {
  const need = [...new Set(ids)].filter((id) => id && (!levelCache.has(id) || Date.now() - (levelTs.get(id) || 0) > 60000));
  if (!need.length) return;
  const { data } = await sb.rpc("get_user_levels", { p_users: need.slice(0, 100) });
  const fresh = new Map(need.map((id) => [id, {}]));
  for (const r of (data || [])) fresh.get(r.user_id)[r.kind] = r;
  for (const [id, v] of fresh) { levelCache.set(id, v); levelTs.set(id, Date.now()); }
}

const BADGE_ICONS = {
  supporter: '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M12 3l2.7 5.6 6.1.8-4.5 4.2 1.1 6-5.4-2.9-5.4 2.9 1.1-6L3 9.4l6.1-.8z"/></svg>',
  host: '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M3 8l4 3 5-6 5 6 4-3-2 10H5z"/></svg>'
};
function lvlBadgeIcons(uid) {
  const l = lvlOf(uid); const out = [];
  if (l.supporter) out.push('<span class="lvl-badge" title="' + (l.supporter.name || "داعم") + '">' + BADGE_ICONS.supporter + '</span>');
  if (l.host) out.push('<span class="lvl-badge" title="' + (l.host.name || "مضيف") + '">' + BADGE_ICONS.host + '</span>');
  return out.join("");
}
window.GENDER_ICONS = {
  male: '<svg viewBox="0 0 24 24" aria-hidden="true"><circle cx="10" cy="14" r="5"/><path d="M14.5 9.5L21 3M21 3h-5M21 3v5"/></svg>',
  female: '<svg viewBox="0 0 24 24" aria-hidden="true"><circle cx="12" cy="9" r="5"/><path d="M12 14v7M9 18h6"/></svg>'
};
window.genderIcon = function (g) {
  if (g !== "male" && g !== "female") return "";
  return '<span class="gender-ic" title="' + (g === "male" ? "ذكر" : "أنثى") + '">' + window.GENDER_ICONS[g] + '</span>';
};
function decorateName(el, uid, plain) {
  if (!uid) return;
  const apply = () => { el.textContent = plain; const n = lvlNames(uid); if (n) { const b = document.createElement("span"); b.className = "lvl-badges"; b.setAttribute("aria-hidden", "true"); b.innerHTML = lvlBadgeIcons(uid); const h = document.createElement("span"); h.style.cssText = "position:absolute;width:1px;height:1px;overflow:hidden;clip:rect(0 0 0 0)"; h.textContent = " — " + n; el.append(b, h); } };
  if (levelCache.has(uid)) apply();
  loadLevels([uid]).then(apply).catch(() => {});
}
function lvlOf(uid) { return levelCache.get(uid) || {}; }
function lvlBadges(uid) { const l = lvlOf(uid); return (l.supporter ? " " + l.supporter.badge : "") + (l.host ? " " + l.host.badge : ""); }
function lvlNames(uid) { const l = lvlOf(uid); const a = []; if (l.supporter) a.push(l.supporter.name + " (داعم)"); if (l.host) a.push(l.host.name + " (مضيف)"); return a.join("، "); }
function lvlPerks(uid) { const l = lvlOf(uid); const all = [l.supporter, l.host].filter(Boolean); return { frame: all.find((x) => x.perk_frame), hl: all.some((x) => x.perk_highlight) }; }

let adminLevels = [], editingLevel = null, assignUser = null;
function resetLevelForm() {
  editingLevel = null;
  $("lvl-form-title").textContent = "مستوى جديد";
  $("lvl-name").value = ""; $("lvl-badge").value = ""; $("lvl-color").value = ""; $("lvl-rank").value = ""; $("lvl-threshold").value = "";
  $("lvl-metric").value = ""; $("lvl-kind").value = "supporter"; $("lvl-frame").checked = false; $("lvl-hl").checked = false;
  $("lvl-cancel").hidden = true;
}
async function renderAdminLevels() {
  if (myRole !== "admin") return;
  const { data } = await sb.from("levels").select("*").order("kind").order("rank");
  adminLevels = data || [];
  const box = $("levels-list"); box.innerHTML = "";
  const mname = LVL_METRIC_AR; let lastKind = null;
  for (const l of adminLevels) {
    if (l.kind !== lastKind) { lastKind = l.kind; const hh = document.createElement("h4"); hh.className = "set-h"; hh.textContent = l.kind === "host" ? "مستويات المضيفين (حسب الدعم المستلم والنشاط)" : "مستويات الداعمين (حسب الدعم والهدايا المُعطاة)"; box.appendChild(hh); }
    const row = document.createElement("div"); row.className = "person";
    const nm = document.createElement("span"); nm.className = "nm"; nm.style.flex = "1";
    nm.textContent = l.badge + " " + l.name + " — " + (l.kind === "host" ? "مضيف" : "داعم") + " — مستوى رقم " + l.rank + " — " + (l.metric ? mname[l.metric] + " — من " + l.threshold : "بالإدارة بس") + (l.perk_frame ? " — إطار" : "") + (l.perk_highlight ? " — تمييز" : "");
    const be = document.createElement("button"); be.className = "secondary"; be.textContent = "تعديل";
    be.setAttribute("aria-label", "تعديل مستوى " + l.name);
    be.addEventListener("click", () => {
      editingLevel = l.id; $("lvl-form-title").textContent = "تعديل: " + l.name;
      $("lvl-kind").value = l.kind; $("lvl-name").value = l.name; $("lvl-badge").value = l.badge; $("lvl-color").value = l.color;
      $("lvl-rank").value = l.rank; $("lvl-metric").value = l.metric || ""; $("lvl-threshold").value = l.threshold;
      $("lvl-frame").checked = l.perk_frame; $("lvl-hl").checked = l.perk_highlight; $("lvl-cancel").hidden = false;
      $("lvl-name").focus();
    });
    const bd = document.createElement("button"); bd.className = "secondary"; bd.innerHTML = '<span class="ic" aria-hidden="true"><svg viewBox="0 0 24 24"><path d="M4 7h16"/><path d="M9 7V4h6v3"/><path d="M6 7l1 13h10l1-13"/></svg></span> حذف'; bd.setAttribute("aria-label", "حذف");
    bd.setAttribute("aria-label", "حذف مستوى " + l.name);
    bd.addEventListener("click", async () => {
      if (!(await uiConfirm("تمسح مستوى " + l.name + "؟", { ok: "حذف", danger: true }))) return;
      const { error } = await sb.rpc("admin_delete_level", { p_id: l.id });
      if (error) alert(error.message);
      levelCache.clear(); renderAdminLevels();
    });
    row.append(nm, be, bd); box.appendChild(row);
  }
  if (!adminLevels.length) box.innerHTML = '<p class="sub">لا توجد مستويات حتى الآن.</p>';
}
$("lvl-cancel").addEventListener("click", resetLevelForm);
$("lvl-save").addEventListener("click", async () => {
  const { error } = await sb.rpc("admin_upsert_level", {
    p_id: editingLevel, p_kind: $("lvl-kind").value, p_name: $("lvl-name").value, p_badge: $("lvl-badge").value.trim(),
    p_color: $("lvl-color").value.trim(), p_rank: parseInt($("lvl-rank").value, 10) || 1,
    p_metric: $("lvl-metric").value || null, p_threshold: parseInt($("lvl-threshold").value, 10) || 0,
    p_frame: $("lvl-frame").checked, p_highlight: $("lvl-hl").checked,
  });
  if (error) { alert(error.message); return; }
  levelCache.clear(); resetLevelForm(); renderAdminLevels();
});
function fillLevelSelect(sel, kind, current, blocked) {
  sel.innerHTML = "";
  const o0 = document.createElement("option"); o0.value = ""; o0.textContent = "تلقائي (حسب النشاط)"; sel.appendChild(o0);
  const o1 = document.createElement("option"); o1.value = "none"; o1.textContent = "بدون مستوى (إلغاء)"; sel.appendChild(o1);
  for (const l of adminLevels.filter((x) => x.kind === kind)) {
    const o = document.createElement("option"); o.value = l.id; o.textContent = l.badge + " " + l.name; sel.appendChild(o);
  }
  sel.value = blocked ? "none" : (current || "");
}
$("lvl-user-go").addEventListener("click", async () => {
  const q = $("lvl-user-q").value.trim(); const box = $("lvl-user-results"); box.innerHTML = "";
  if (!q) return;
  const { data } = await sb.rpc("search_users", { p_q: q });
  if (!data || !data.length) { box.innerHTML = '<p class="sub">لا يوجد أحد بهذا الاسم.</p>'; return; }
  for (const p of data) {
    const b = document.createElement("button"); b.className = "secondary full"; b.textContent = (p.display_name || "مستخدم") + (p.region ? " - " + p.region : "");
    b.addEventListener("click", async () => {
      assignUser = p;
      const { data: info } = await sb.rpc("admin_user_level_info", { p_user: p.id });
      const i = (info && info[0]) || {};
      $("lvl-assign-info").textContent = (p.display_name || "مستخدم") + " — دقائق المكالمات: " + (i.call_minutes ?? 0) + " — دقائق الغرف: " + (i.room_minutes ?? 0) + " — متابعين: " + (i.followers ?? 0);
      fillLevelSelect($("lvl-sup-sel"), "supporter", i.sup_level, i.sup_blocked);
      fillLevelSelect($("lvl-host-sel"), "host", i.host_level, i.host_blocked);
      $("lvl-assign").hidden = false; box.innerHTML = "";
    });
    box.appendChild(b);
  }
});
$("lvl-assign-save").addEventListener("click", async () => {
  if (!assignUser) return;
  for (const [kind, sel] of [["supporter", $("lvl-sup-sel")], ["host", $("lvl-host-sel")]]) {
    const v = sel.value;
    const { error } = await sb.rpc("admin_set_user_level", { p_user: assignUser.id, p_kind: kind, p_level: (v && v !== "none") ? v : null, p_blocked: v === "none" });
    if (error) { alert(error.message); return; }
  }
  levelCache.delete(assignUser.id);
  alert("اتحفظ التعيين");
});
