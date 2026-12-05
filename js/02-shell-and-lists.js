/* ============================================================
   js/02-shell-and-lists.js - الثيمات والتنقل بين الشاشات وبدء التشغيل وقوائم الإدارة
   Themes, navigation, init() and list renderers
   Theme variables, showView(), init(), chat list, follows, blocked list, reports, admin users/agencies/feature flags, balance and level box in Account.
   
   ملاحظة: ملفات js/ بتتحمّل بالترتيب (01 ثم 02 ...) من app.html وكلها في نفس النطاق العام.
   Note: the files in js/ load in numeric order from app.html and share one global scope.
   ============================================================ */
// ===== الثيمات: مصدر واحد أونلاين (جدول themes)، قيم ألوان بس =====
let THEMES = [];
let myThemes = {};
let currentView = "home";
const THEME_SECTIONS = [["home","الرئيسية"],["rooms","الغرف"],["messages","الرسائل"],["calls","المكالمات"],["account","حسابي"]];
const THEME_VAR_MAP = { bg:["--bg"], bg2:["--bg2"], card:["--card","--surface","--surface2"], line:["--card-border"], accent:["--accent"], "accent-ink":["--accent-ink"], gold:["--gold","--accent2"], text:["--text"], muted:["--muted"] };
function themeVarsFor(id) {
  const t = THEMES.find((x) => x.id === id);
  if (!t || !t.vars) return null;
  const mode = document.documentElement.classList.contains("light") ? "light" : "dark";
  return t.vars[mode] || t.vars.dark || null;
}
function clearViewTheme() {
  const root = document.documentElement;
  Object.values(THEME_VAR_MAP).forEach((list) => list.forEach((v) => root.style.removeProperty(v)));
  root.style.removeProperty("--ring");
}
function applyViewTheme(view) {
  clearViewTheme();
  const vars = myThemes[view] ? themeVarsFor(myThemes[view]) : null;
  if (!vars) return;
  Object.entries(THEME_VAR_MAP).forEach(([k, list]) => { if (vars[k]) list.forEach((v) => document.documentElement.style.setProperty(v, vars[k])); });
  if (vars.accent) document.documentElement.style.setProperty("--ring", vars.accent + "3D");
}
function renderThemeSettings() {
  const box = $("themes-box");
  if (!box) return;
  if (!THEMES.length) { box.innerHTML = '<p class="themes-hint">لا توجد سمات متاحة حاليًا.</p>'; return; }
  box.innerHTML = THEME_SECTIONS.map(([k, label]) => {
    const cur = myThemes[k] || "";
    const opts = ['<option value="">الافتراضي (حبر ورمل)</option>'].concat(THEMES.map((t) => '<option value="' + t.id + '"' + (t.id === cur ? " selected" : "") + ">" + t.name_ar + "</option>")).join("");
    return '<label class="theme-row"><span>' + label + '</span><select data-theme-section="' + k + '" aria-label="سمة قسم ' + label + '">' + opts + "</select></label>";
  }).join("");
  box.querySelectorAll("select[data-theme-section]").forEach((sel) => sel.addEventListener("change", async () => {
    const k = sel.dataset.themeSection, v = sel.value;
    if (v) myThemes[k] = v; else delete myThemes[k];
    applyViewTheme(currentView);
    const { error } = await sb.from("profiles").update({ app_themes: myThemes }).eq("id", me.id);
    if (error) uiSay("تعذر حفظ السمة. يُرجى إعادة المحاولة.");
  }));
}

function showView(name) {
  for (const v of ["home","messages","calls","people","account","settings","edit-profile","setup","admin","album","rooms","room","profile","notifications","agency","host","match"]) {
    $("view-" + v).hidden = v !== name;
  }
  document.querySelectorAll("nav.tabs button").forEach((b) => b.classList.toggle("active", b.dataset.go === (name === "people" ? "home" : name === "room" ? "rooms" : name)));
  if (name === "messages") { showSubTab("msgs"); }
  if (name === "home") { homeTab("feed"); renderPosts(); renderPeople(); }
  if (name === "rooms") loadRooms();
  if (name === "account") renderMyAlbum();
  if (name === "notifications") renderNotifications();
  currentView = name;
  try { applyViewTheme(name); } catch (e) {}
  if (name === "settings") { refreshPermStatus(); renderThemeSettings(); }
  if (name === "admin") { if (myRole !== "admin") { showView("account"); return; } renderReports(); renderFilteredMessages(); renderAdminUsers(); renderAdminStats(); renderAdminAlerts(); renderAgencies(); renderFeatureFlags(); renderActiveCalls(); loadAnnouncement(); renderAdminRooms(); renderAdminLevels(); renderAdminExtras(); }
}
function showSubTab(name) {
  for (const t of ["msgs","calls","follows"]) {
    $("stab-" + t).setAttribute("aria-selected", t === name ? "true" : "false");
    $("panel-" + t).hidden = t !== name;
  }
  if (name === "msgs") { $("convo-list").hidden = false; $("chat-box").hidden = true; renderConvos(); }
  if (name === "calls") renderCallHistory();
  if (name === "follows") renderFollows();
}
["msgs","calls","follows"].forEach((t) => $("stab-" + t).addEventListener("click", () => showSubTab(t)));
function syncSubTabStrip() {
  try {
    var bar = document.querySelector("#view-messages .subtabs");
    if (!bar) return;
    var visible = bar.querySelectorAll('button[role="tab"]:not([hidden])').length;
    bar.style.display = visible > 1 ? "" : "none";
  } catch (e) {}
}
syncSubTabStrip();
$("chat-back").addEventListener("click", () => { $("chat-box").hidden = true; $("convo-list").hidden = false; renderConvos(); });
document.querySelectorAll("[data-go]").forEach((b) => b.addEventListener("click", () => showView(b.dataset.go)));

async function init() {
  const { data } = await sb.auth.getSession();
  if (!data.session) { window.location.href = "index.html"; return; }
  me = data.session.user;
  accessToken = data.session.access_token;
  const { data: p } = await sb.from("profiles").select("display_name, gender, avatar, avatar_url, region, height, weight, interests, dnd, suspended, user_code, app_themes").eq("id", me.id).maybeSingle();
  myThemes = (p && p.app_themes) || {};
  try { const { data: th } = await sb.from("themes").select("id,name_ar,sort,vars").eq("active", true).order("sort"); THEMES = th || []; } catch (e) { THEMES = []; }
  try { applyViewTheme(currentView); } catch (e) {}
  if (p && p.suspended) { alert("حسابك موقوف مؤقتًا. تواصل مع إدارة التطبيق."); await sb.auth.signOut(); window.location.href = "index.html"; return; }
  if (!p || !p.gender) { showSetup(); return; }
  myName = p.display_name || "مستخدم"; myGender = p.gender || ""; myAvatar = p.avatar || ""; myAvatarUrl = p.avatar_url || ""; myRegion = p.region || ""; myHeight = p.height; myWeight = p.weight; myInterests = p.interests || ""; myDnd = !!p.dnd;
  $("home-name").textContent = myName; var _ya=document.getElementById("home-ya"); if(_ya) _ya.hidden = !myName;; $("home-bik").textContent = myGender === "female" ? "بك" : "بك";
  $("acc-name").textContent = myName;
  $("acc-id").textContent = (p.user_code || "-");
  setAvatar($("acc-avatar"), myAvatarUrl, myAvatar || (myName || "؟").slice(0, 1));
  var _gEl = $("acc-gender");
if (_gEl) {
  var _gWord = myGender === "male" ? "ذكر" : myGender === "female" ? "أنثى" : "";
  /* النوع يظهر أيقونة، والكلمة للحاسبات الصوتية بس */
  if (_gWord && typeof window.genderIcon === "function") { _gEl.innerHTML = window.genderIcon(myGender); _gEl.setAttribute("aria-label", _gWord); _gEl.title = _gWord; }
  else { _gEl.textContent = _gWord || "-"; }
}
  await refreshBalance();
  try {
    const { data: roleData } = await sb.rpc("get_my_role");
    myRole = roleData || "user";
    if (myRole === "admin") { $("admin-reports-card").hidden = false; refreshAdminBadge(); }
    await refreshBlocks();
    await refreshFollowing();
    try {
      const { data: ann } = await sb.from("app_settings").select("value").eq("key", "announcement").maybeSingle();
      if (ann && ann.value) { const el = $("home-announce"); el.innerHTML = svgIc("bell") + " "; el.appendChild(document.createTextNode(ann.value)); el.hidden = false; }
    } catch (e) {}
    renderReports();
    try {
      const [{ data: ac }, { data: hc }] = await Promise.all([sb.rpc("agency_center"), sb.rpc("host_center")]);
      if (ac) $("agency-open").hidden = false;
      if (hc) $("host-open").hidden = false;
      if (!hc && !ac && myGender === "female") $("join-agency-box").hidden = false;
    } catch (e) {}
  } catch (e) {}
  if (!navigator.onLine) $("offline-banner").hidden = false;
  joinRoom("lobby", "الغرفة العامة");
  joinPresence();
  renderPosts();
  watchIncomingMessages();
  watchNotifications();
}

async function refreshBlocks() {
  const { data } = await sb.rpc("get_my_blocks");
  myBlocks = new Set(data || []);
  renderBlockedList();
}

async function refreshFollowing() {
  const { data } = await sb.from("follows").select("followed").eq("follower", me.id);
  myFollowing = new Set((data || []).map((f) => f.followed));
}
let renderConvosSeq = 0;
async function renderConvos() {
  const mySeq = ++renderConvosSeq;
  const box = $("convo-list"); box.innerHTML = "";
  const lobbyBtn = document.createElement("button");
  lobbyBtn.className = "person"; lobbyBtn.style.width = "100%";
  lobbyBtn.setAttribute("aria-label", "فتح الغرفة العامة");
  lobbyBtn.textContent = "الغرفة العامة";
  lobbyBtn.addEventListener("click", async () => { $("convo-list").hidden = true; $("chat-box").hidden = false; await joinRoom("lobby", "الغرفة العامة"); });
  box.appendChild(lobbyBtn);
  const { data: msgs } = await sb.from("messages").select("room, sender, sender_name, body, created_at").like("room", "dm\\_%").order("created_at", { ascending: false }).limit(300);
  const { data: hides } = await sb.from("conversation_hides").select("room");
  const hidden = new Set((hides || []).map((h) => h.room));
  const { data: reads } = await sb.from("dm_reads").select("room, last_read_at");
  const readAt = new Map((reads || []).map((r) => [r.room, new Date(r.last_read_at)]));
  const unread = new Map();
  const seen = new Map();
  for (const m of (msgs || [])) {
    if (!m.room.includes(me.id) || hidden.has(m.room)) continue;
    if (!seen.has(m.room)) seen.set(m.room, m);
    if (m.sender !== me.id) {
      const lr = readAt.get(m.room);
      if (!lr || new Date(m.created_at) > lr) unread.set(m.room, (unread.get(m.room) || 0) + 1);
    }
  }
  let totalUnread = 0;
  for (const v of unread.values()) totalUnread += v;
  const mb = $("msgs-badge");
  if (mb) { if (totalUnread > 0) { mb.hidden = false; mb.textContent = totalUnread; mb.setAttribute("aria-label", totalUnread + " رسالة جديدة"); } else { mb.hidden = true; mb.removeAttribute("aria-label"); } }
  if (seen.size === 0) {
    const p = document.createElement("p"); p.className = "sub"; p.textContent = "لا توجد محادثات خاصة حتى الآن.";
    box.appendChild(p); return;
  }
  const otherIds = [...seen.keys()].map((r) => r.slice(3).split("_").find((x) => x !== me.id)).filter(Boolean);
  if (mySeq !== renderConvosSeq) return;
  const { data: profs } = await sb.from("profiles").select("id, display_name, gender").in("id", otherIds);
  if (mySeq !== renderConvosSeq) return;
  const pmap = new Map((profs || []).map((p) => [p.id, p]));
  for (const [rm, m] of seen) {
    const otherId = rm.slice(3).split("_").find((x) => x !== me.id);
    if (otherId && myBlocks.has(otherId)) continue;
    const pr = pmap.get(otherId) || {};
    const otherName = m.sender === me.id ? (pr.display_name || "مستخدم") : (m.sender_name || pr.display_name || "مستخدم");
    const row = document.createElement("div"); row.className = "person";
    const nm = document.createElement("b"); nm.textContent = otherName;
    if (unread.get(rm)) { const ub = document.createElement("span"); ub.className = "badge"; ub.textContent = unread.get(rm); nm.appendChild(document.createTextNode(" ")); nm.appendChild(ub); }
    const pv = document.createElement("span"); pv.className = "sub"; pv.style.flex = "1";
    pv.textContent = (m.sender === me.id ? "أنت: " : "") + (m.body || "").slice(0, 40);
    const bopen = document.createElement("button"); bopen.textContent = "فتح"; bopen.className = "secondary";
    bopen.setAttribute("aria-label", "فتح المحادثة مع " + otherName);
    bopen.addEventListener("click", async () => { $("convo-list").hidden = true; $("chat-box").hidden = false; await joinRoom(rm, "محادثة مع " + otherName); });
    const bdel = document.createElement("button"); bdel.innerHTML = '<span class="ic" aria-hidden="true"><svg viewBox="0 0 24 24"><path d="M4 7h16"/><path d="M9 7V4h6v3"/><path d="M6 7l1 13h10l1-13"/></svg></span> حذف'; bdel.className = "secondary"; bdel.setAttribute("aria-label", "حذف");
    bdel.setAttribute("aria-label", "حذف المحادثة مع " + otherName);
    bdel.addEventListener("click", async () => {
      if (!(await uiConfirm("هل تحذف هذه المحادثة من جهتك؟", { ok: "حذف" }))) return;
      await sb.rpc("hide_conversation", { p_room: rm });
      renderConvos();
    });
    row.append(nm, pv, bopen, bdel);
    box.appendChild(row);
  }
}
async function renderCallHistory() {
  const box = $("call-history-list"); box.innerHTML = "";
  const { data: calls } = await sb.from("calls").select("caller, callee, mode, started_at, seconds, charged").order("started_at", { ascending: false }).limit(50);
  if (!calls || calls.length === 0) {
    const p = document.createElement("p"); p.className = "sub"; p.textContent = "لا توجد مكالمات حتى الآن.";
    box.appendChild(p); return;
  }
  const ids = [...new Set(calls.flatMap((c) => [c.caller, c.callee]).filter((x) => x && x !== me.id))];
  const { data: profs } = await sb.from("profiles").select("id, display_name").in("id", ids.length ? ids : [me.id]);
  const pmap = new Map((profs || []).map((p) => [p.id, p.display_name]));
  for (const c of calls) {
    const otherId = c.caller === me.id ? c.callee : c.caller;
    const row = document.createElement("div"); row.className = "person";
    const icn = document.createElement("span"); icn.className = "ic"; icn.setAttribute("aria-hidden", "true"); icn.innerHTML = ICONS[c.mode === "video" ? "video" : "phone"];
    const nm = document.createElement("b"); nm.textContent = pmap.get(otherId) || "مستخدم";
    const dt = document.createElement("span"); dt.className = "sub"; dt.style.flex = "1";
    const d = new Date(c.started_at);
    const mins = Math.ceil((c.seconds || 0) / 60);
    dt.textContent = d.toLocaleDateString("ar-EG") + " " + d.toLocaleTimeString("ar-EG", { hour: "2-digit", minute: "2-digit" }) + " — " + mins + " د";
    row.append(icn, nm, dt);
    box.appendChild(row);
  }
}
async function renderFollows() {
  const box = $("follows-list"); box.innerHTML = "";
  const { data: frows } = await sb.from("follows").select("follower").eq("followed", me.id);
  const ids = (frows || []).map((f) => f.follower);
  if (ids.length === 0) {
    const p = document.createElement("p"); p.className = "sub"; p.textContent = "لا يتابعك أحد حتى الآن. يمكن مشاركة التطبيق مع الأصدقاء.";
    box.appendChild(p); return;
  }
  const { data: profs } = await sb.from("profiles").select("id, display_name, gender").in("id", ids);
  for (const pr of (profs || [])) {
    const bfol = document.createElement("button"); bfol.className = "secondary";
    const isF = myFollowing.has(pr.id);
    bfol.textContent = isF ? "إلغاء المتابعة" : "تابع";
    bfol.setAttribute("aria-label", (isF ? "إلغاء متابعة " : "تابع ") + (pr.display_name || "مستخدم"));
    bfol.addEventListener("click", async () => {
      if (myFollowing.has(pr.id)) { await sb.rpc("unfollow_user", { p_target: pr.id }); }
      else { await sb.rpc("follow_user", { p_target: pr.id }); }
      await refreshFollowing(); renderFollows();
    });
    const row = document.createElement("div"); row.className = "person";
    const nm = document.createElement("b"); nm.textContent = pr.display_name || "مستخدم"; nm.style.flex = "1";
    nm.setAttribute("role", "button"); nm.style.cursor = "pointer";
    nm.setAttribute("aria-label", "الملف الشخصي لـ " + (pr.display_name || "مستخدم"));
    nm.addEventListener("click", () => { profileBack = "messages"; openProfile(pr.id, { name: pr.display_name }); });
    const balb = document.createElement("button"); balb.className = "secondary"; balb.innerHTML = svgIc("image");
    balb.setAttribute("aria-label", "ألبوم صور " + (pr.display_name || "مستخدم"));
    balb.addEventListener("click", () => openAlbum(pr.id, pr.display_name));
    row.append(nm, bfol, balb);
    box.appendChild(row);
  }
}
async function renderBlockedList() {
  const box = $("blocked-list");
  if (!box) return;
  if (!myBlocks.size) { box.innerHTML = '<p class="sub">لا يوجد مستخدمون محظورون.</p>'; return; }
  const { data: profs } = await sb.from("profiles").select("id, display_name").in("id", [...myBlocks]);
  box.innerHTML = "";
  for (const pr of (profs || [])) {
    const row = document.createElement("div");
    row.className = "person";
    const nm = document.createElement("span"); nm.className = "nm"; nm.textContent = pr.display_name || "مستخدم";
    const bu = document.createElement("button"); bu.textContent = "إلغاء الحظر"; bu.className = "secondary";
    bu.setAttribute("aria-label", "إلغاء حظر " + (pr.display_name || "مستخدم"));
    bu.addEventListener("click", async () => { await sb.rpc("unblock_user", { p_target: pr.id }); await refreshBlocks(); });
    row.append(nm, bu);
    box.appendChild(row);
  }
}

async function renderFilteredMessages() {
  if (myRole !== "admin") return;
  const box = $("filtered-list");
  if (!box) return;
  const { data: rows, error } = await sb.rpc("admin_get_filtered", { p_limit: 50 });
  if (error || !rows || !rows.length) { box.innerHTML = '<p class="sub">لا توجد رسائل مرفوضة.</p>'; return; }
  box.innerHTML = "";
  for (const r of rows) {
    const row = document.createElement("div");
    row.className = "person";
    const nm = document.createElement("span"); nm.className = "nm"; nm.style.flex = "1";
    nm.textContent = (r.reason === "phone" ? "رقم هاتف" : "لفظ ممنوع") + " — " + new Date(r.created_at).toLocaleString("ar-EG") + " — " + (r.room || "") + ": " + (r.body || "");
    row.appendChild(nm);
    box.appendChild(row);
  }
}

async function renderReports() {
  if (myRole !== "admin") return;
  const box = $("reports-list");
  if (!box) return;
  const { data: reps, error } = await sb.rpc("admin_get_reports2", { p_limit: 50 });
  if (error || !reps || !reps.length) { box.innerHTML = '<p class="sub">لا توجد بلاغات.</p>'; refreshAdminBadge(); return; }
  box.innerHTML = "";
  for (const r of reps) {
    const row = document.createElement("div");
    row.className = "person";
    const nm = document.createElement("span"); nm.className = "nm"; nm.style.flex = "1";
    nm.textContent = (r.reporter_name || "مستخدم") + " بلّغ عن " + (r.reported_name || "مستخدم") + (r.content_type ? " (" + ({post:"منشور", comment:"تعليق", photo:"صورة", user:"مستخدم"})[r.content_type] + ")" : "") + (r.reason ? ": " + r.reason : "") + " — " + new Date(r.created_at).toLocaleString("ar-EG") + (r.status === "reviewed" ? " (تمت المراجعة)" : r.status === "dismissed" ? " (مرفوض)" : "") + (r.reported_suspended ? " (موقوف)" : "");
    if (r.content_type && r.content_id) {
      const bh = document.createElement("button"); bh.textContent = "إخفاء المحتوى"; bh.className = "secondary";
      bh.setAttribute("aria-label", "إخفاء المحتوى المبلّغ عنه");
      bh.addEventListener("click", async () => { await sb.rpc("admin_hide_content", { p_type: r.content_type, p_id: r.content_id }); alert("تم إخفاء المحتوى"); });
      row.appendChild(bh);
    }
    row.appendChild(nm);
    const bs = document.createElement("button"); bs.className = "secondary";
    bs.textContent = r.reported_suspended ? "إلغاء الإيقاف" : "إيقاف";
    bs.setAttribute("aria-label", (r.reported_suspended ? "إلغاء إيقاف " : "إيقاف ") + (r.reported_name || "المستخدم"));
    bs.addEventListener("click", async () => { await sb.rpc("admin_suspend_user", { p_target: r.reported, p_suspend: !r.reported_suspended }); renderReports(); renderAdminUsers(); refreshAdminBadge(); });
    row.appendChild(bs);
    if (r.status === "pending") {
      const bd = document.createElement("button"); bd.textContent = "تمت المراجعة"; bd.className = "secondary";
      bd.addEventListener("click", async () => { await sb.rpc("admin_mark_report", { p_id: r.id, p_status: "reviewed" }); renderReports(); refreshAdminBadge(); });
      row.appendChild(bd);
      const bx = document.createElement("button"); bx.textContent = "رفض"; bx.className = "secondary";
      bx.setAttribute("aria-label", "رفض البلاغ");
      bx.addEventListener("click", async () => { await sb.rpc("admin_mark_report", { p_id: r.id, p_status: "dismissed" }); renderReports(); refreshAdminBadge(); });
      row.appendChild(bx);
    }
    box.appendChild(row);
  }
}
async function renderAdminAlerts() {
  if (myRole !== "admin") return;
  const box = $("admin-alerts");
  if (!box) return;
  const { data: alerts } = await sb.rpc("admin_get_alerts", { p_limit: 50 });
  if (!alerts || !alerts.length) { box.innerHTML = '<p class="sub">لا توجد تنبيهات.</p>'; return; }
  box.innerHTML = "";
  for (const a of alerts) {
    const row = document.createElement("div"); row.className = "row";
    const nm = document.createElement("span");
    const d = a.detail || {};
        const kinds = { invite_fast: "دعوات سريعة", device_shared: "نفس الجهاز لأكثر من حساب", multi_device: "أجهزة كتير لنفس الحساب" };
    nm.textContent = "⚠️ " + (kinds[a.kind] || a.kind) + ": " + (a.display_name || "مستخدم") + " #" + (a.user_code || "") + (d.count ? " — " + d.count + " مكافأة في 24 ساعة (الحد " + (d.cap ?? 0) + ")" : "") + (d.other_accounts ? " — " + d.other_accounts + " حساب آخر على نفس الجهاز" : "") + (d.devices_24h ? " — " + d.devices_24h + " أجهزة في 24 ساعة" : "");
    nm.style.display = "block";
    row.appendChild(nm);
    const acts = document.createElement("div"); acts.className = "row-actions";
    const bf = document.createElement("button"); bf.textContent = "فك التجميد"; bf.className = "secondary";
    bf.setAttribute("aria-label", "فك تجميد مكافآت " + (a.display_name || "المستخدم"));
    bf.addEventListener("click", async () => { await sb.rpc("admin_set_frozen", { p_user: a.user_id, p_frozen: false }); await sb.rpc("admin_suspend_user", { p_target: a.user_id, p_suspend: false }); renderAdminAlerts(); });
    acts.appendChild(bf);
    const bx = document.createElement("button"); bx.textContent = "تمت المراجعة"; bx.className = "secondary";
    bx.addEventListener("click", async () => { await sb.rpc("admin_clear_alert", { p_id: a.id }); renderAdminAlerts(); });
    acts.appendChild(bx);
    row.appendChild(acts);
    box.appendChild(row);
  }
}
async function renderAdminStats() {
  if (myRole !== "admin") return;
  const { data: st } = await sb.rpc("admin_stats");
  const s = (st && st[0]) || {};
  $("admin-stats").textContent = "المستخدمين: " + (s.users_count ?? 0) + " — مكالمات اليوم: " + (s.calls_today ?? 0) + " — دقائق اليوم: " + (s.minutes_today ?? 0) + " — بلاغات مستنية: " + (s.pending_reports ?? 0);
}
async function renderAdminUsers() {
  if (myRole !== "admin") return;
  const box = $("admin-users-list");
  const q = ($("admin-user-search").value || "").trim();
  const { data: users } = await sb.rpc("admin_list_users", { p_search: q, p_limit: 50 });
  if (!users || !users.length) { box.innerHTML = '<p class="sub">لا يوجد مستخدمون.</p>'; return; }
  box.innerHTML = "";
  const { data: ags } = await sb.rpc("admin_list_agencies2");
  const agencies = (ags || []).filter((a) => a.kind !== "charging");
  for (const u of users) {
    const row = document.createElement("div"); row.className = "person";
    const nm = document.createElement("span"); nm.className = "nm"; nm.style.flex = "1";
    nm.textContent = (u.display_name || "مستخدم") + " #" + (u.user_code || "") + (u.gender === "female" ? " (أنثى)" : u.gender === "male" ? " (ذكر)" : "") + (u.role === "admin" ? " (مدير)" : "") + (u.suspended ? " — موقوف" : "");
    row.appendChild(nm);
    const bdet = document.createElement("button"); bdet.textContent = "تفاصيل"; bdet.className = "secondary";
    bdet.setAttribute("aria-label", "تفاصيل " + (u.display_name || "المستخدم"));
    bdet.addEventListener("click", async () => {
      const { data: d } = await sb.rpc("admin_user_detail", { p_user: u.id });
      const x = (d && d[0]) || {};
      $("admin-user-detail").textContent = (x.display_name || "") + " — " + (x.gender === "female" ? "أنثى" : x.gender === "male" ? "ذكر" : "-") + " — المنطقة: " + (x.region || "-") + " — الوكالة: " + (x.agency_name || "بدون") + " — المكالمات: " + (x.calls_count ?? 0) + " (" + (x.minutes_total ?? 0) + " د) — بلاغات ضده: " + (x.reports_against ?? 0) + " — انضم: " + new Date(x.created_at).toLocaleDateString("ar-EG") + (x.suspended ? " — موقوف" : "");
      try {
        const { data: dup } = await sb.rpc("admin_user_duplicates", { p_user: u.id });
        if (dup) {
          const parts = [];
          (dup.same_device || []).forEach((r) => parts.push("نسخة محتملة (نفس الجهاز): " + (r.display_name || "مستخدم") + " #" + (r.user_code || "")));
          (dup.invited || []).forEach((r) => parts.push("دعاه هذا الحساب: " + (r.display_name || "مستخدم")));
          if (dup.invited_by) parts.push("هذا الحساب انضم بكود دعوة");
          if (parts.length) {
            const dp = document.createElement("p"); dp.className = "sub";
            dp.textContent = "حسابات محتملة مرتبطة — " + parts.join(" | ");
            $("admin-user-detail").appendChild(dp);
          }
        }
      } catch (e) {}
    });
    row.appendChild(bdet);
    if (u.id !== me.id && u.role !== "admin") {
      const sel = document.createElement("select");
      sel.setAttribute("aria-label", "وكالة " + (u.display_name || "المستخدم"));
      const o0 = document.createElement("option"); o0.value = ""; o0.textContent = "بدون وكالة"; sel.appendChild(o0);
      for (const a of agencies) {
        const o = document.createElement("option"); o.value = a.id; o.textContent = a.name;
        if (u.agency_id === a.id) o.selected = true;
        sel.appendChild(o);
      }
      sel.addEventListener("change", async () => { await sb.rpc("admin_assign_agency", { p_user: u.id, p_agency: sel.value || null }); renderAgencies(); });
      row.appendChild(sel);
      const bs = document.createElement("button"); bs.className = "secondary";
      bs.textContent = u.suspended ? "إلغاء الإيقاف" : "إيقاف";
      bs.setAttribute("aria-label", (u.suspended ? "إلغاء إيقاف " : "إيقاف ") + (u.display_name || "المستخدم"));
      bs.addEventListener("click", async () => { await sb.rpc("admin_suspend_user", { p_target: u.id, p_suspend: !u.suspended }); renderAdminUsers(); renderReports(); refreshAdminBadge(); });
      row.appendChild(bs);
    }
    box.appendChild(row);
  }
}
async function renderAgencies() {
  if (myRole !== "admin") return;
  const box = $("agencies-list");
  const { data: ags } = await sb.rpc("admin_list_agencies2");
  if (!ags || !ags.length) { box.innerHTML = '<p class="sub">لا توجد وكالات حتى الآن.</p>'; return; }
  const asel = $("assign-agency-sel"); asel.innerHTML = "";
  for (const a of ags.filter((x) => x.kind === "hosting")) { const o = document.createElement("option"); o.value = a.id; o.textContent = a.name; asel.appendChild(o); }
  box.innerHTML = "";
  for (const a of ags) {
    const row = document.createElement("div"); row.className = "person"; row.style.display = "block";
    const nm = document.createElement("span"); nm.className = "nm"; nm.style.flex = "1 1 100%"; nm.style.minWidth = "100%"; nm.style.whiteSpace = "normal"; nm.style.overflow = "visible";
    const members = (a.members || []).map((m) => (m.display_name || "مستخدم") + " (" + (m.user_code || "-") + ")").join("، ");
    nm.textContent = a.name + (a.kind === "charging" ? " (شحن)" : " (استضافة)") + (a.suspended ? " — موقوفة" : "") + (a.code ? " — رمز الانضمام: " + a.code : "") + (a.agent_name ? " — الوكيل: " + a.agent_name : " — لا يوجد وكيل") + (a.kind === "charging" ? "" : (members ? " — المضيفون: " + members : " — لا يوجد مضيفون"));
    row.appendChild(nm);
    const acts = document.createElement("div"); acts.style.cssText = "display:flex;gap:.4rem;flex-wrap:wrap;margin-top:.4rem"; row.appendChild(acts);
    const bc = document.createElement("button"); bc.className = "secondary"; bc.textContent = "المركز";
    bc.setAttribute("aria-label", "عرض مركز وكالة " + a.name);
    bc.addEventListener("click", async () => { centerBack = "admin"; await openAgencyCenter(a.id); });
    acts.appendChild(bc);
    const ba = document.createElement("button"); ba.className = "secondary"; ba.textContent = "الوكيل";
    ba.setAttribute("aria-label", "تعيين وكيل لوكالة " + a.name);
    ba.addEventListener("click", () => openAgencyAgentPanel(a));
    acts.appendChild(ba);
    const be = document.createElement("button"); be.className = "secondary"; be.textContent = "تعديل";
    be.setAttribute("aria-label", "تعديل اسم وتفاصيل وكالة " + a.name);
    be.addEventListener("click", () => openAgencyEditPanel(a));
    acts.appendChild(be);
    const bs = document.createElement("button"); bs.className = "secondary";
    bs.textContent = a.suspended ? "تفعيل" : "إيقاف";
    bs.setAttribute("aria-label", (a.suspended ? "تفعيل وكالة " : "إيقاف وكالة ") + a.name);
    bs.addEventListener("click", async () => { await sb.rpc("admin_suspend_agency", { p_agency: a.id, p_suspend: !a.suspended }); renderAgencies(); renderAdminUsers(); });
    acts.appendChild(bs);
    const bd = document.createElement("button"); bd.innerHTML = '<span class="ic" aria-hidden="true"><svg viewBox="0 0 24 24"><path d="M4 7h16"/><path d="M9 7V4h6v3"/><path d="M6 7l1 13h10l1-13"/></svg></span> حذف'; bd.className = "secondary"; bd.setAttribute("aria-label", "حذف");
    bd.setAttribute("aria-label", "حذف وكالة " + a.name);
    bd.addEventListener("click", async () => {
      if (!(await uiConfirm("هل تحذف وكالة " + a.name + "؟ سيُزال المضيفون منها لكن حساباتهم ستبقى.", { ok: "حذف", danger: true }))) return;
      await sb.rpc("admin_delete_agency", { p_agency: a.id });
      renderAgencies(); renderAdminUsers();
    });
    acts.appendChild(bd);
    box.appendChild(row);
  }
}
async function renderFeatureFlags() {
  if (myRole !== "admin") return;
  const box = $("feature-flags");
  const { data: rows } = await sb.from("app_settings").select("key, value").in("key", ["calls_enabled", "dm_enabled", "follows_enabled", "posts_enabled", "rooms_enabled", "rooms_paid_enabled", "rooms_user_create"]);
  const get = (k) => { const r = (rows || []).find((x) => x.key === k); return !r || r.value === "true"; };
  const flags = [["calls_enabled", "المكالمات"], ["dm_enabled", "الرسائل الخاصة"], ["follows_enabled", "المتابعة"], ["posts_enabled", "المنشورات"], ["rooms_enabled", "الغرف الصوتية"], ["rooms_paid_enabled", "أسعار دخول الغرف"], ["rooms_user_create", "إنشاء غرف لكل المستخدمين"]];
  box.innerHTML = "";
  for (const [k, label] of flags) {
    const on = get(k);
    const b = document.createElement("button"); b.className = "secondary"; b.style.marginInlineEnd = ".4rem";
    b.textContent = label + ": " + (on ? "مفعّلة" : "متوقفة");
    b.setAttribute("aria-label", "بدّل ميزة " + label);
    b.addEventListener("click", async () => { await sb.rpc("admin_set_setting", { p_key: k, p_value: on ? "false" : "true" }); renderFeatureFlags(); });
    box.appendChild(b);
  }
}
async function renderActiveCalls() {
  if (myRole !== "admin") return;
  const box = $("active-calls-list");
  const { data: calls } = await sb.rpc("admin_active_calls");
  if (!calls || !calls.length) { box.innerHTML = '<p class="sub">لا توجد مكالمات جارية حاليًا.</p>'; return; }
  box.innerHTML = "";
  for (const c of calls) {
    const row = document.createElement("div"); row.className = "person";
    const nm = document.createElement("span"); nm.className = "nm"; nm.style.flex = "1";
    nm.textContent = (c.mode === "video" ? "فيديو: " : "صوت: ") + (c.caller_name || "") + " ↔ " + (c.callee_name || "") + " — بدأت " + new Date(c.started_at).toLocaleTimeString("ar-EG");
    row.appendChild(nm);
    const be = document.createElement("button"); be.textContent = "إنهاء"; be.className = "secondary";
    be.setAttribute("aria-label", "إنهاء المكالمة");
    be.addEventListener("click", async () => { await sb.rpc("admin_end_call", { p_call: c.id }); renderActiveCalls(); });
    row.appendChild(be);
    box.appendChild(row);
  }
}
async function loadAnnouncement() {
  const { data } = await sb.from("app_settings").select("value").eq("key", "announcement").maybeSingle();
  $("announce-text").value = (data && data.value) || "";
}
$("agency-create").addEventListener("click", async () => {
  const nm = ($("agency-name").value || "").trim();
  if (nm.length < 2) { alert("اسم الوكالة"); return; }
  const { error } = await sb.rpc("admin_create_agency_kind", { p_name: nm, p_kind: $("agency-kind").value, p_details: ($("agency-details").value || "").trim() });
  if (error) { alert("مشكلة: " + error.message); return; }
  $("agency-name").value = ""; $("agency-details").value = "";
  renderAgencies(); renderAdminUsers();
});
$("announce-save").addEventListener("click", async () => {
  await sb.rpc("admin_set_setting", { p_key: "announcement", p_value: ($("announce-text").value || "").trim() });
  alert("تم حفظ الإعلان");
});

async function refreshAdminBadge() {
  if (myRole !== "admin") return;
  const { data: n } = await sb.rpc("admin_pending_reports_count");
  const b = $("admin-badge");
  if (!b) return;
  if (n && n > 0) { b.hidden = false; b.textContent = n; } else { b.hidden = true; }
}
$("admin-user-search").addEventListener("input", () => renderAdminUsers());

document.querySelector('[data-go="account"]').addEventListener("click", () => { renderReports(); renderFilteredMessages(); });

async function refreshBalance() {
  let data = null;
  for (let i = 0; i < 3 && !data; i++) {
    try {
      const r = await sb.from("balances").select("credits").eq("user_id", me.id).maybeSingle();
      if (r && r.data) data = r.data;
    } catch (e) {}
    if (!data) await new Promise((res) => setTimeout(res, 350));
  }
  if (!data || data.credits === null || data.credits === undefined) return;
  const c = data.credits;
  myCredits = c;
  const unit = myGender === "male" ? "كوينز" : "ماسات";
  $("balance").textContent = c + " " + unit;
  $("acc-balance").textContent = c + " " + unit;
  loadPrices();
  renderAccLevels();
}
var __pricesAt = 0;
function dmCostNow() { return (window.__prices && window.__prices.dm_cost != null) ? window.__prices.dm_cost : 1; }
async function loadPrices() {
  if (Date.now() - __pricesAt < 60000) return;
  __pricesAt = Date.now();
  try { const r = await sb.rpc("get_prices"); if (r && r.data) window.__prices = r.data; } catch (e) {}
}
async function renderAccLevels() {
  try {
    const box = $("acc-levels"); if (!box || !me) return;
    levelTs.set(me.id, 0); await loadLevels([me.id]);
    const { data: mt } = await sb.rpc("my_level_metrics");
    const mv = {}; for (const r of (mt || [])) mv[r.metric] = r.value;
    const { data: lvls } = await sb.from("levels").select("kind, name, badge, rank, metric, threshold").order("rank");
    box.innerHTML = "";
    for (const kind of ["supporter", "host"]) {
      const mine = lvlOf(me.id)[kind];
      const nxt = (lvls || []).filter((l) => l.kind === kind && l.metric && (mv[l.metric] ?? 0) < l.threshold).sort((a, b) => a.rank - b.rank)[0];
      const p = document.createElement("p"); p.className = "sub";
      {
        const add = (x) => p.appendChild(document.createTextNode(x));
        const ic = () => { const sp = document.createElement("span"); sp.className = "lvl-badge lvl-badge-inline"; sp.setAttribute("aria-hidden", "true"); try { sp.innerHTML = BADGE_ICONS[kind] || ""; } catch (e) {} p.appendChild(sp); };
        add(kind === "host" ? "مستوى المضيف: " : "مستوى الداعم: ");
        if (mine) { ic(); add(" " + mine.name + " (مستوى " + mine.rank + ")"); } else { add("لم تصل إلى مستوى حتى الآن"); }
        if (nxt) { add(" — التالي: "); ic(); add(" " + nxt.name + " (باقي " + Math.max(nxt.threshold - (mv[nxt.metric] ?? 0), 0) + " " + (LVL_METRIC_AR[nxt.metric] || "") + ")"); } else if (mine) { add(" — وصل إلى أعلى مستوى"); }
      }
      box.appendChild(p);
    }
  } catch (e) {}
}

/* ============================================================
   قاعدة الشاشات الجانبية (INSTINCT_SIDE_VIEWS)
   الشاشات الخمس الرئيسية بس فيها شريط تبويبات. أي شاشة جانبية
   تاخد الشاشة كلها، والتبويبات تختفي، والرجوع مضمون (سهم + رجوع الأندرويد)
   والرجوع لشاشة سابقة يفتكر موضع السكرول.
   ============================================================ */
(function () {
  var ROOT = { "view-home": 1, "view-messages": 1, "view-calls": 1, "view-rooms": 1, "view-account": 1 };
  var secs = [].slice.call(document.querySelectorAll("main > section[id^='view-']"));
  if (!secs.length) return;
  var mem = {}, prev = {}, lastRoot = "view-account";

  secs.forEach(function (s) { s.classList.toggle("root-view", !!ROOT[s.id]); prev[s.id] = !s.hidden; });

  function sideVisible() {
    for (var i = secs.length - 1; i >= 0; i--) if (!secs[i].hidden && !ROOT[secs[i].id]) return secs[i];
    return null;
  }
  function rootVisible() {
    for (var i = secs.length - 1; i >= 0; i--) if (!secs[i].hidden && ROOT[secs[i].id]) return secs[i];
    return null;
  }
  function snapshot() { var o = {}; secs.forEach(function (s) { o[s.id] = !s.hidden; }); return o; }

  function remember() {
    var cur = snapshot();
    secs.forEach(function (s) {
      if (prev[s.id] && !cur[s.id]) mem[s.id] = { y: window.scrollY || 0, t: s.scrollTop || 0 };
      if (!prev[s.id] && cur[s.id]) {
        var m = mem[s.id] || { y: 0, t: 0 };
        requestAnimationFrame(function () { try { window.scrollTo(0, m.y); s.scrollTop = m.t; } catch (e) {} });
      }
    });
    prev = cur;
  }

  var backBtn = null;
  function ensureBackBtn() {
    if (backBtn) return backBtn;
    backBtn = document.createElement("button");
    backBtn.id = "side-back";
    backBtn.type = "button";
    backBtn.className = "side-back";
    backBtn.setAttribute("aria-label", "رجوع");
    backBtn.innerHTML = '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M15 5l-7 7 7 7"/></svg><span>رجوع</span>';
    backBtn.addEventListener("click", closeSide);
    document.body.appendChild(backBtn);
    return backBtn;
  }

  function backControl(sec) {
    var cands = [].slice.call(sec.querySelectorAll("#room-leave, [id$='-back']"));
    for (var i = 0; i < cands.length; i++) {
      var c = cands[i];
      if (c.offsetParent !== null && !c.hidden) return c;
    }
    return null;
  }

  function showRoot(id) {
    var name = String(id || "view-home").replace("view-", "");
    if (name === "home" || name === "messages" || name === "calls" || name === "rooms" || name === "account") {
      try { if (typeof showView === "function") { showView(name); return; } } catch (e) {}
    }
    secs.forEach(function (s) { if (ROOT[s.id]) s.hidden = s.id !== (id || "view-home"); });
  }

  function closeSide() {
    var sec = sideVisible();
    if (!sec) return;
    var c = backControl(sec);
    if (c) { c.click(); }
    else {
      sec.hidden = true;
      showRoot(lastRoot);
      var m = mem[lastRoot] || { y: 0, t: 0 };
      requestAnimationFrame(function () { try { window.scrollTo(0, m.y); } catch (e) {} });
    }
    setTimeout(sync, 30);
  }

  function sync() {
    remember();
    var sec = sideVisible();
    var rt = rootVisible();
    if (rt) lastRoot = rt.id;
    document.body.classList.toggle("sub-full", !!sec);
    var b = ensureBackBtn();
    if (sec) {
      b.hidden = false;
      b.classList.toggle("solo", !backControl(sec));
      if (!sec._hist) { sec._hist = true;  try { history.pushState({ instinctSide: sec.id }, ""); } catch (e) {} }
    } else {
      b.hidden = true;
      secs.forEach(function (s) { s._hist = false; });
    }
  }

  var mo = new MutationObserver(sync);
  secs.forEach(function (s) { mo.observe(s, { attributes: true, attributeFilter: ["hidden"] }); });

  window.addEventListener("popstate", function () {
    if (sideVisible()) { closeSide(); return; }
  });

  sync();
})();
