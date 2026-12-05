/* ============================================================
   js/04-likes-search-notifications.js - الإعجابات والبحث والإشعارات
   Likes, user search and notifications
   Like button, user search, notification list and badge.
   
   ملاحظة: ملفات js/ بتتحمّل بالترتيب (01 ثم 02 ...) من app.html وكلها في نفس النطاق العام.
   Note: the files in js/ load in numeric order from app.html and share one global scope.
   ============================================================ */
// ---------- likes + search ----------
async function refreshLike(btn, postId) {
  try {
    const { data } = await sb.rpc("like_counts", { p_posts: [postId] });
    const row = data && data[0];
    if (!row) return;
    btn.innerHTML = svgIc("heart") + " إعجاب" + (row.likes > 0 ? " " + row.likes : "");
    btn.style.color = row.mine ? "var(--danger)" : "";
    btn.setAttribute("aria-label", (row.mine ? "إزالة الإعجاب" : "إعجاب") + " بالمنشور — " + row.likes + " إعجاب");
  } catch (e) {}
}
async function runUserSearch() {
  const q = $("user-search").value.trim();
  const box = $("search-results");
  if (!q) { box.innerHTML = ""; return; }
  box.innerHTML = '<p class="sub">جارٍ البحث...</p>';
  const { data, error } = await sb.rpc("search_users", { p_q: q });
  box.innerHTML = "";
  if (error) { box.innerHTML = '<p class="sub">تعذّر إتمام البحث.</p>'; return; }
  if (!data || !data.length) { box.innerHTML = '<p class="sub">لا يوجد أحد بهذا الاسم.</p>'; return; }
  const h = document.createElement("h2"); h.className = "set-h"; h.textContent = "نتائج البحث"; box.appendChild(h);
  for (const p of data) {
    const row = document.createElement("div"); row.className = "person";
    const av = document.createElement("div"); av.className = "avatar"; av.textContent = p.avatar || (p.display_name || "؟").slice(0, 1);
    const nm = document.createElement("span"); nm.className = "nm";
    nm.textContent = (p.display_name || "مستخدم") + (p.region ? " - " + p.region : "");
  if (p.gender && window.genderIcon) { const gi = document.createElement("span"); gi.className = "gender-wrap"; gi.innerHTML = window.genderIcon(p.gender); nm.appendChild(gi); }
    const bp = document.createElement("button"); bp.className = "secondary"; bp.textContent = "الملف";
    bp.setAttribute("aria-label", "الملف الشخصي لـ " + (p.display_name || "مستخدم"));
    bp.addEventListener("click", () => { profileBack = "people"; openProfile(p.id, p); });
    row.append(av, nm, bp);
    box.appendChild(row);
  }
}
$("user-search-btn").addEventListener("click", runUserSearch);
$("user-search").addEventListener("keydown", (e) => { if (e.key === "Enter") runUserSearch(); });

// ---------- notifications ----------
async function refreshNotifBadge() {
  try {
    const { count } = await sb.from("notifications").select("*", { count: "exact", head: true }).eq("user_id", me.id).eq("read", false);
    const b = $("notif-badge");
    if (count && count > 0) {
      b.textContent = count > 99 ? "99+" : String(count); b.hidden = false;
      $("notif-bell").setAttribute("aria-label", "الإشعارات — لديك " + count + " إشعار جديد");
    } else {
      b.hidden = true;
      $("notif-bell").setAttribute("aria-label", "الإشعارات");
    }
  } catch (e) {}
}
async function renderNotifications() {
  const box = $("notif-list"); box.innerHTML = '<p class="sub">جارٍ تحميل الإشعارات...</p>';
  const { data } = await sb.from("notifications").select("id, kind, body, read, created_at, room").eq("user_id", me.id).order("created_at", { ascending: false }).limit(50);
  box.innerHTML = "";
  if (!data || !data.length) { box.innerHTML = '<p class="sub">لا توجد إشعارات حتى الآن.</p>'; return; }
  for (const n of data) {
    const row = document.createElement("div"); row.className = "person";
    if (!n.read) row.style.fontWeight = "700";
    const icn = document.createElement("span"); icn.className = "ic"; icn.setAttribute("aria-hidden", "true");
    icn.innerHTML = ICONS[n.kind === "follow" ? "plus" : n.kind === "dm" ? "chat" : "bell"];
    const tx = document.createElement("span"); tx.className = "nm"; tx.style.flex = "1";
    tx.textContent = n.body + " — " + new Date(n.created_at).toLocaleString("ar-EG");
    row.append(icn, tx);
    if (n.kind === "room_invite" && n.room) {
      const go = document.createElement("button"); go.className = "secondary";
      go.textContent = "دخول الغرفة";
      go.setAttribute("aria-label", "دخول الغرفة التي دُعيت إليها");
      go.addEventListener("click", async () => {
        const { data: rlist2 } = await sb.rpc("rooms_list"); const rm = (rlist2 || []).find((x) => x.id === n.room);
        if (!rm) { alert("هذه الغرفة غير موجودة"); return; }
        await joinRoomGate(rm);
      });
      row.append(go);
    }
    box.appendChild(row);
  }
}
$("notif-bell").addEventListener("click", () => showView("notifications"));
$("notif-read-all").addEventListener("click", async () => {
  await sb.from("notifications").update({ read: true }).eq("user_id", me.id).eq("read", false);
  await refreshNotifBadge(); renderNotifications();
});
function watchNotifications() {
  sb.channel("notif-" + me.id)
    .on("postgres_changes", { event: "INSERT", schema: "public", table: "notifications", filter: "user_id=eq." + me.id }, () => {
      refreshNotifBadge();
      if (!$("view-notifications").hidden) renderNotifications();
    })
    .subscribe();
  refreshNotifBadge();
}
