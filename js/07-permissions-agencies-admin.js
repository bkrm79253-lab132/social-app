/* ============================================================
   js/07-permissions-agencies-admin.js - الصلاحيات والوكالات ولوحة الإدارة
   Permissions, agencies and admin panels
   Mic/camera permission dialogs, agency and host centers, admin agency panels, admin rooms.
   
   ملاحظة: ملفات js/ بتتحمّل بالترتيب (01 ثم 02 ...) من app.html وكلها في نفس النطاق العام.
   Note: the files in js/ load in numeric order from app.html and share one global scope.
   ============================================================ */
// ---------- permissions (asked when needed, with a short explanation) ----------
const PERM_INFO = {
  mic: { name: "microphone", label: "المايك", why: "لكي يصل صوتك إلى الطرف الآخر. لا نسجل صوتك." },
  cam: { name: "camera", label: "الكاميرا", why: "لكي يراك الطرف الآخر في مكالمة الفيديو. لا نسجل الفيديو." },
};
async function permState(kind) {
  try { if (navigator.permissions && navigator.permissions.query) return (await navigator.permissions.query({ name: PERM_INFO[kind].name })).state; } catch (e) {}
  return "prompt";
}
function permDialog(title, why, okText, noText) {
  return new Promise((resolve) => {
    const m = $("perm-modal"); const prev = document.activeElement;
    $("perm-title").textContent = title; $("perm-why").textContent = why;
    $("perm-ok").textContent = okText; $("perm-no").textContent = noText || ""; $("perm-no").hidden = !noText;
    m.hidden = false; $("perm-ok").focus();
    const done = (v) => { m.hidden = true; $("perm-ok").onclick = $("perm-no").onclick = null; m.onkeydown = null; if (prev && prev.focus) prev.focus(); resolve(v); };
    $("perm-ok").onclick = () => done(true); $("perm-no").onclick = () => done(false);
    m.onkeydown = (e) => { if (e.key === "Escape") done(false); };
  });
}
async function ensureMedia(kinds) {
  const states = await Promise.all(kinds.map(permState));
  if (states.every((x) => x === "granted")) return true;
  const labels = kinds.map((k) => PERM_INFO[k].label).join(" و");
  if (states.some((x) => x === "denied")) {
    await permDialog("صلاحية " + labels + " مقفولة", "يلزم تفعيل " + labels + " من إعدادات المتصفح ثم إعادة المحاولة.", "حسنًا", "");
    return false;
  }
  const why = kinds.map((k) => PERM_INFO[k].why).join(" ");
  const go = await permDialog("نحتاج " + labels, why + " ستظهر رسالة من النظام ويلزم اختيار «سماح».", "متابعة", "ليس الآن");
  if (!go) return false;
  try {
    const st = await navigator.mediaDevices.getUserMedia({ audio: kinds.includes("mic"), video: kinds.includes("cam") });
    st.getTracks().forEach((t) => t.stop());
    return true;
  } catch (e) {
    await permDialog("لم تُمنح الصلاحية", "بدون " + labels + " لن نتمكن من المتابعة. يمكنك تفعيلها من إعدادات المتصفح.", "حسنًا", "");
    return false;
  }
}
async function refreshPermStatus() {
  const el = $("perm-status"); if (!el) return;
  const t = { granted: "مسموح", denied: "مرفوض", prompt: "لم يتم الطلب بعد" };
  el.textContent = "المايك: " + t[await permState("mic")] + " — الكاميرا: " + t[await permState("cam")];
}
$("perm-check").addEventListener("click", async () => { await ensureMedia(["mic", "cam"]); refreshPermStatus(); });

// ---------- agency & host centers ----------
let centerBack = "account";
async function openAgencyCenter(agId) {
  const { data, error } = await sb.rpc("agency_center", agId ? { p_agency: agId } : {});
  if (error) { hostNotice("تعذر التنفيذ: " + error.message); return; }
  if (!data) { alert("لا توجد وكالة مرتبطة بهذا الحساب بعد."); return; }
  await renderAgencyCenter(data);
  showView("agency");
}
async function renderAgencyCenter(c) {
  const box = $("agency-center-body"); box.innerHTML = "";
  $("agency-title").textContent = "مركز الوكالة";
  const h = document.createElement("p"); h.className = "sub";
  h.textContent = c.name + " — " + (c.kind === "charging" ? "وكالة شحن" : "وكالة استضافة") + (c.suspended ? " — موقوفة" : "") + " — تاريخ الإنشاء: " + new Date(c.created_at).toLocaleDateString("ar-EG");
  box.appendChild(h);
  if (c.details) { const d = document.createElement("p"); d.textContent = c.details; box.appendChild(d); }
  if (c.agent_name) { const g = document.createElement("p"); g.className = "sub"; g.textContent = "الوكيل: " + c.agent_name; box.appendChild(g); }
  if (c.kind === "charging") {
    const n = document.createElement("p"); n.className = "sub";
    n.textContent = "الخدمات المالية غير متاحة في التطبيق حاليًا.";
    box.appendChild(n); return;
  }
  if (c.code) { const k = document.createElement("p"); k.setAttribute("role", "status"); k.textContent = "رمز الوكالة للانضمام: " + c.code; box.appendChild(k); }
  [["الترتيب", (c.rank ?? "-") + " من " + (c.agencies_total ?? "-")], ["المضيفون", c.host_count ?? 0], ["دقائق المكالمات", c.total_call_minutes ?? 0], ["دقائق الغرف", c.total_room_minutes ?? 0], ["الرسائل", c.total_messages ?? 0], ["المتابعون", c.total_followers ?? 0]].forEach((kv) => {
    const r = document.createElement("div"); r.className = "person";
    const l = document.createElement("span"); l.className = "nm"; l.style.flex = "1"; l.textContent = kv[0];
    const v = document.createElement("strong"); v.textContent = String(kv[1]);
    r.appendChild(l); r.appendChild(v); box.appendChild(r);
  });
  const hosts = c.hosts || [];
  const allT = hosts.flatMap((x) => x.tasks || []);
  if (allT.length) { const tp = document.createElement("p"); tp.className = "sub"; tp.textContent = "هدف اليوم الإجمالي: " + allT.reduce((a, x) => a + (x.progress || 0), 0) + " من " + allT.reduce((a, x) => a + (x.target || 0), 0) + " — مهام مكتملة: " + allT.filter((x) => x.done).length + "/" + allT.length; box.appendChild(tp); }
  if (!hosts.length) { const p0 = document.createElement("p"); p0.className = "sub"; p0.textContent = "لا يوجد مضيفون في الوكالة بعد."; box.appendChild(p0); return; }
  const t = document.createElement("h3"); t.className = "set-h"; t.textContent = "المضيفين"; box.appendChild(t);
  await loadLevels(hosts.map((x) => x.id));
  for (const hh of hosts) {
    const row = document.createElement("div"); row.className = "person";
    const av = document.createElement("span"); av.className = "avatar"; av.textContent = hh.avatar || (hh.display_name || "؟").slice(0, 1);
    row.appendChild(av);
    const nm = document.createElement("span"); nm.className = "nm"; nm.style.flex = "1";
    const tks = hh.tasks || []; const tdn = tks.filter((x) => x.done).length;
    nm.textContent = (hh.display_name || "مستخدم") + lvlBadges(hh.id) + " (ID: " + (hh.user_code || "-") + ") — مكالمات: " + (hh.call_minutes ?? 0) + " د — غرف: " + (hh.room_minutes ?? 0) + " د — رسائل: " + (hh.messages ?? 0) + " — متابعين: " + (hh.followers ?? 0) + (tks.length ? " — مهام اليوم: " + tdn + "/" + tks.length : "");
    row.appendChild(nm);
    const bp = document.createElement("button"); bp.className = "secondary"; bp.textContent = "الملف";
    bp.setAttribute("aria-label", "فتح ملف " + (hh.display_name || "المستخدم"));
    bp.addEventListener("click", () => { profileBack = "agency"; openProfile(hh.id, { name: hh.display_name, avatar: hh.avatar }); });
    row.appendChild(bp);
    box.appendChild(row);
  }
}
function hostNotice(text) {
  const body = $("host-center-body");
  if (body) { body.innerHTML = ""; const p = document.createElement("p"); p.className = "sub"; p.textContent = text; body.appendChild(p); }
  showView("host");
}
async function openHostCenter() {
  const { data, error } = await sb.rpc("host_center");
  if (error) { hostNotice("تعذر التنفيذ: " + error.message); return; }
  if (!data) { hostNotice("مركز المضيف متاح للمضيفين المنضمين إلى وكالة استضافة."); return; }
  await renderHostCenter(data);
  showView("host");
}
async function renderHostCenter(c) {
  const box = $("host-center-body"); box.innerHTML = "";
  const head = document.createElement("p"); head.className = "sub";
  head.textContent = (c.display_name || "") + " — الوكالة: " + (c.agency_name || "-") + (c.agency_suspended ? " — الوكالة موقوفة" : "") + " — تاريخ الانضمام: " + new Date(c.joined).toLocaleDateString("ar-EG");
  box.appendChild(head);
  const s = document.createElement("p"); s.className = "sub";
  s.textContent = "دقائق المكالمات: " + (c.call_minutes ?? 0) + " — عدد المكالمات: " + (c.calls_count ?? 0) + " — دقائق الغرف: " + (c.room_minutes ?? 0) + " — المتابعين: " + (c.followers ?? 0);
  box.appendChild(s);
  await loadLevels([me.id]);
  const ln = lvlNames(me.id);
  const lp = document.createElement("p"); lp.className = "sub";
  lp.textContent = ln ? "مستوياتك: " + ln : "لا يوجد مستوى بعد. يُفتح أول مستوى بنشاط إضافي.";
  box.appendChild(lp);
  const { data: mt } = await sb.rpc("my_level_metrics");
  const mv = {}; for (const r of (mt || [])) mv[r.metric] = r.value;
  const { data: lvls } = await sb.from("levels").select("kind, name, badge, rank, metric, threshold").order("rank");
  for (const kind of ["supporter", "host"]) {
    const mine = lvlOf(me.id)[kind];
    const nxt = (lvls || []).filter((l) => l.kind === kind && l.metric && (mv[l.metric] ?? 0) < l.threshold).sort((a, b) => a.rank - b.rank)[0];
    const p = document.createElement("p"); p.className = "sub"; p.setAttribute("data-lvl-kind", kind);
    p.textContent = (kind === "host" ? "مستوى المضيف: " : "مستوى الداعم: ") + (mine ? mine.badge + " " + mine.name + " (مستوى " + mine.rank + ")" : "لا يوجد بعد") + (nxt ? " — التالي: " + nxt.badge + " " + nxt.name + " (باقي " + Math.max(nxt.threshold - (mv[nxt.metric] ?? 0), 0) + " " + (LVL_METRIC_AR[nxt.metric] || "") + ")" : (mine ? " — تم بلوغ أعلى مستوى" : ""));
    box.appendChild(p);
  }
  const cp = document.createElement("p"); cp.className = "sub";
  cp.textContent = "دعم وهدايا أعطيتها: " + (mv.support_given ?? 0) + " — دعم وهدايا استلمتها: " + (mv.support_received ?? 0);
  box.appendChild(cp);
}
$("join-agency-go").addEventListener("click", async () => {
  const code = $("join-agency-code").value.trim();
  if (!code) { say("join-agency-msg", "رمز الوكالة مطلوب."); return; }
  const { data, error } = await sb.rpc("join_agency_by_code", { p_code: code });
  if (error) { say("join-agency-msg", error.message); return; }
  say("join-agency-msg", "اتضمّيتي لوكالة " + data);
  $("join-agency-box").hidden = true; $("host-open").hidden = false;
});
$("agency-back").addEventListener("click", () => showView(centerBack));
$("host-back").addEventListener("click", () => showView(centerBack));
$("agency-open").addEventListener("click", async () => { centerBack = "account"; await openAgencyCenter(); });
$("host-open").addEventListener("click", async () => { centerBack = "account"; await openHostCenter(); });

// ---------- admin agency panels ----------
$("assign-go").addEventListener("click", async () => {
  const n = parseInt($("assign-uid").value.trim(), 10);
  if (!n) { say("assign-msg", "يلزم إدخال معرّف رقمي"); return; }
  const { error } = await sb.rpc("admin_assign_agency_by_code", { p_user_code: n, p_agency: $("assign-agency-sel").value });
  say("assign-msg", error ? error.message : "اتضم للوكالة");
  if (!error) { $("assign-uid").value = ""; renderAgencies(); renderAdminUsers(); }
});
let agencyAgentTarget = null;
function openAgencyAgentPanel(a) {
  agencyAgentTarget = a;
  $("agency-agent-title").textContent = "تعيين وكيل: " + a.name;
  $("agency-agent-current").textContent = a.agent_name ? "الوكيل الحالي: " + a.agent_name : "لا يوجد وكيل معيّن.";
  $("agency-agent-remove").hidden = !a.agent_id;
  $("agency-agent-results").innerHTML = ""; $("agency-agent-q").value = "";
  $("agency-agent-panel").hidden = false;
  $("agency-agent-q").focus();
}
$("agency-agent-close").addEventListener("click", () => { $("agency-agent-panel").hidden = true; agencyAgentTarget = null; });
$("agency-agent-go").addEventListener("click", async () => {
  const q = $("agency-agent-q").value.trim(); const box = $("agency-agent-results"); box.innerHTML = "";
  if (!q || !agencyAgentTarget) return;
  const { data } = await sb.rpc("search_users", { p_q: q });
  if (!data || !data.length) { box.innerHTML = '<p class="sub">لا يوجد أحد بهذا الاسم.</p>'; return; }
  for (const p of data) {
    const b = document.createElement("button"); b.className = "secondary full";
    b.textContent = (p.display_name || "مستخدم") + (p.region ? " - " + p.region : "");
    b.setAttribute("aria-label", "عيّن " + (p.display_name || "المستخدم") + " وكيل لوكالة " + agencyAgentTarget.name);
    b.addEventListener("click", async () => {
      const { error } = await sb.rpc("admin_set_agency_agent", { p_agency: agencyAgentTarget.id, p_user: p.id });
      if (error) { alert(error.message); return; }
      $("agency-agent-panel").hidden = true; agencyAgentTarget = null;
      renderAgencies();
    });
    box.appendChild(b);
  }
});
$("agency-agent-remove").addEventListener("click", async () => {
  if (!agencyAgentTarget) return;
  const { error } = await sb.rpc("admin_set_agency_agent", { p_agency: agencyAgentTarget.id, p_user: null });
  if (error) { alert(error.message); return; }
  $("agency-agent-panel").hidden = true; agencyAgentTarget = null;
  renderAgencies();
});
let agencyEditTarget = null;
function openAgencyEditPanel(a) {
  agencyEditTarget = a;
  $("agency-edit-title").textContent = "تعديل: " + a.name;
  $("agency-edit-name").value = a.name || "";
  $("agency-edit-details").value = a.details || "";
  $("agency-edit-panel").hidden = false;
  $("agency-edit-name").focus();
}
$("agency-edit-close").addEventListener("click", () => { $("agency-edit-panel").hidden = true; agencyEditTarget = null; });
$("agency-edit-save").addEventListener("click", async () => {
  if (!agencyEditTarget) return;
  const nm = $("agency-edit-name").value.trim();
  if (nm.length < 2) { alert("يلزم إدخال اسم الوكالة"); return; }
  const { error } = await sb.rpc("admin_update_agency", { p_agency: agencyEditTarget.id, p_name: nm, p_details: $("agency-edit-details").value.trim() });
  if (error) { alert(error.message); return; }
  $("agency-edit-panel").hidden = true; agencyEditTarget = null;
  renderAgencies();
});

// ---------- admin rooms ----------
async function renderAdminRooms() {
  if (myRole !== "admin") return;
  const box = $("admin-rooms-list");
  const { data: rooms } = await sb.from("rooms").select("id, name, seats, info, entry_price, enabled, has_password").order("created_at");
  if (!rooms || !rooms.length) { box.innerHTML = '<p class="sub">لا توجد غرف بعد.</p>'; return; }
  box.innerHTML = "";
  for (const r of rooms) {
    const row = document.createElement("div"); row.className = "person";
    const nm = document.createElement("span"); nm.className = "nm"; nm.style.flex = "1";
    nm.textContent = r.name + (r.has_password ? " (بكلمة سر)" : "") + (r.entry_price > 0 ? " (" + r.entry_price + ")" : "") + " — " + r.seats + " " + seatWord(r.seats) + (r.enabled ? "" : " — متوقفة");
    row.appendChild(nm);
    const bt = document.createElement("button"); bt.className = "secondary";
    bt.textContent = r.enabled ? "إيقاف" : "تفعيل";
    bt.setAttribute("aria-label", (r.enabled ? "إيقاف " : "تفعيل ") + r.name);
    bt.addEventListener("click", async () => { await sb.rpc("admin_toggle_room", { p_id: r.id, p_enabled: !r.enabled }); renderAdminRooms(); });
    row.appendChild(bt);
    const bd = document.createElement("button"); bd.innerHTML = '<span class="ic" aria-hidden="true"><svg viewBox="0 0 24 24"><path d="M4 7h16"/><path d="M9 7V4h6v3"/><path d="M6 7l1 13h10l1-13"/></svg></span> حذف'; bd.className = "secondary"; bd.setAttribute("aria-label", "حذف");
    bd.setAttribute("aria-label", "حذف غرفة " + r.name);
    bd.addEventListener("click", async () => {
      if (!(await uiConfirm("تمسح غرفة " + r.name + "؟", { ok: "حذف", danger: true }))) return;
      await sb.rpc("admin_delete_room", { p_id: r.id });
      renderAdminRooms();
    });
    row.appendChild(bd);
    box.appendChild(row);
  }
}
$("room-create").addEventListener("click", async () => {
  const nm = ($("room-name").value || "").trim();
  if (nm.length < 2) { alert("يلزم إدخال اسم الغرفة"); return; }
  const seats = parseInt($("room-seats").value, 10) || 8;
  const price = parseInt($("room-price").value, 10) || 0;
  const { error } = await sb.rpc("admin_create_room", { p_name: nm, p_seats: seats, p_info: ($("room-info").value || "").trim(), p_password: $("room-password").value || "", p_price: price });
  if (error) { hostNotice("تعذر التنفيذ: " + error.message); return; }
  $("room-name").value = ""; $("room-seats").value = ""; $("room-info").value = ""; $("room-password").value = ""; $("room-price").value = "";
  renderAdminRooms();
});
