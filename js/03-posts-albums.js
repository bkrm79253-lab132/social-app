/* ============================================================
   js/03-posts-albums.js - المنشورات والألبومات
   Posts and albums
   Feed, post card, comments, photo albums.
   
   ملاحظة: ملفات js/ بتتحمّل بالترتيب (01 ثم 02 ...) من app.html وكلها في نفس النطاق العام.
   Note: the files in js/ load in numeric order from app.html and share one global scope.
   ============================================================ */
// ---------- posts ----------
let feedMode = "all";
$("feed-all").addEventListener("click", () => { homeTab("feed"); feedMode = "all"; $("feed-all").setAttribute("aria-selected", "true"); $("feed-following").setAttribute("aria-selected", "false"); renderPosts(); });
$("feed-following").addEventListener("click", () => { homeTab("feed"); feedMode = "following"; $("feed-following").setAttribute("aria-selected", "true"); $("feed-all").setAttribute("aria-selected", "false"); renderPosts(); });

$("feed-online").addEventListener("click", () => { showHomeOnline(); }); $("post-image").addEventListener("change", () => {
  const f = $("post-image").files[0];
  $("post-image-name").textContent = f ? f.name : "";
});
$("post-send").addEventListener("click", async () => {
  const txt = ($("post-text").value || "").trim();
  const file = $("post-image").files[0];
  if (!txt && !file) { say("post-status", "نص أو صورة"); return; }
  $("post-send").disabled = true; say("post-status", "بننشر...");
  try {
    let imagePath = null;
    if (file) {
      if (file.size > 5 * 1024 * 1024) { say("post-status", "الصورة أكبر من 5 ميجا"); return; }
      const ext = (file.name.split(".").pop() || "jpg").toLowerCase();
      imagePath = me.id + "/" + Date.now() + "." + ext;
      const { error: upErr } = await sb.storage.from("post-images").upload(imagePath, file, { contentType: file.type });
      if (upErr) { say("post-status", "مشكلة في رفع الصورة: " + upErr.message); return; }
    }
    const { error } = await sb.from("posts").insert({ author: me.id, body: txt, image_path: imagePath });
    if (error) { say("post-status", "مشكلة: " + error.message); return; }
    $("post-text").value = ""; $("post-image").value = ""; $("post-image-name").textContent = ""; say("post-status", "تم النشر");
    renderPosts();
  } finally { $("post-send").disabled = false; }
});

async function renderPosts() {
  const box = $("posts-list"); box.innerHTML = '<p class="sub">نحمّل المنشورات...</p>';
  const { data: posts, error } = await sb.from("posts").select("id, author, body, image_path, created_at").order("created_at", { ascending: false }).limit(100);
  box.innerHTML = "";
  if (error) { box.innerHTML = '<p class="sub">حدثت مشكلة في تحميل المنشورات.</p>'; return; }
  let list = posts || [];
  if (feedMode === "following") list = list.filter((p) => p.author === me.id || myFollowing.has(p.author));
  if (!list.length) { box.innerHTML = '<p class="sub">' + (feedMode === "following" ? "لا توجد منشورات ممن تتابعهم حتى الآن." : "لا توجد منشورات حتى الآن. كن أول من ينشر!") + "</p>"; return; }
  const ids = [...new Set(list.map((p) => p.author))];
  const { data: profs } = await sb.from("profiles").select("id, display_name, avatar, avatar_url").in("id", ids);
  const pmap = new Map((profs || []).map((p) => [p.id, p]));
  for (const post of list) box.appendChild(postCard(post, pmap.get(post.author) || {}));
}

function timeAgo(v) {
  const t = new Date(v).getTime(); if (!t) return "";
  const d = Math.round((Date.now() - t) / 1000);
  const lang = (document.documentElement.lang || "ar").slice(0, 2);
  try {
    const rtf = new Intl.RelativeTimeFormat(lang === "ar" ? "ar-EG-u-nu-latn" : lang, { numeric: "auto" });
    if (d < 60) return rtf.format(-d, "second");
    if (d < 3600) return rtf.format(-Math.round(d / 60), "minute");
    if (d < 86400) return rtf.format(-Math.round(d / 3600), "hour");
    if (d < 604800) return rtf.format(-Math.round(d / 86400), "day");
  } catch (e) {}
  return new Date(v).toLocaleDateString("ar-EG");
}

function postCard(post, pr) {
  const card = document.createElement("div"); card.className = "post-card";
  const head = document.createElement("div"); head.className = "person";
  const av = document.createElement("div"); av.className = "avatar"; setAvatar(av, pr.avatar_url, pr.avatar || (pr.display_name || "؟").slice(0, 1));
  const nm = document.createElement("b"); nm.className = "nm"; nm.style.flex = "1";
  nm.textContent = (pr.display_name || "مستخدم") + " — " + timeAgo(post.created_at);
  head.setAttribute("role", "button");
  head.setAttribute("aria-label", "الملف الشخصي لـ " + (pr.display_name || "مستخدم"));
  head.style.cursor = "pointer";
  head.addEventListener("click", () => { profileBack = "home"; openProfile(post.author, { name: pr.display_name, avatar: pr.avatar }); });
  head.append(av, nm);
  card.appendChild(head);
  if (post.body) { const bd = document.createElement("p"); bd.textContent = post.body; card.appendChild(bd); }
  if (post.image_path) {
    const img = document.createElement("img");
    img.src = sb.storage.from("post-images").getPublicUrl(post.image_path).data.publicUrl;
    img.alt = post.body ? post.body.slice(0, 80) : "صورة في منشور " + (pr.display_name || "مستخدم");
    img.loading = "lazy";
    card.appendChild(img);
  }
  const actions = document.createElement("div"); actions.className = "person";
  const bl = document.createElement("button"); bl.className = "secondary"; bl.innerHTML = svgIc("heart") + " إعجاب";
  bl.setAttribute("aria-label", "إعجاب بالمنشور");
  bl.addEventListener("click", async () => {
    const { data, error } = await sb.rpc("toggle_like", { p_post: post.id });
    if (error) { alert(error.message); return; }
    await refreshLike(bl, post.id);
  });
  actions.appendChild(bl);
  refreshLike(bl, post.id);
  const bc = document.createElement("button"); bc.className = "secondary"; bc.innerHTML = svgIc("chat") + " تعليقات";
  bc.setAttribute("aria-label", "عرض التعليقات على المنشور");
  bc.addEventListener("click", () => toggleComments(card, post));
  actions.appendChild(bc);
  if (post.author !== me.id) {
    const br = document.createElement("button"); br.className = "secondary danger-soft"; br.innerHTML = svgIc("flag") + " إبلاغ";
    br.setAttribute("aria-label", "الإبلاغ عن المنشور");
    br.addEventListener("click", async () => {
      const reason = await uiAsk("سبب البلاغ (اختياري):", { title: "إبلاغ", ok: "إرسال البلاغ" });
      if (reason === null) return;
      await sb.rpc("report_content", { p_target: post.author, p_type: "post", p_content_id: post.id, p_reason: reason });
      uiSay("وصل البلاغ إلى الإدارة. شكرًا.");
    });
    actions.appendChild(br);
  } else {
    const bd = document.createElement("button"); bd.className = "secondary danger-soft"; bd.innerHTML = svgIc("trash") + " حذف";
    bd.setAttribute("aria-label", "حذف المنشور");
    bd.addEventListener("click", async () => {
      if (!(await uiConfirm("هل تحذف هذا المنشور؟", { ok: "حذف", danger: true }))) return;
      await sb.from("posts").delete().eq("id", post.id);
      renderPosts();
    });
    actions.appendChild(bd);
  }
  card.appendChild(actions);
  return card;
}

async function toggleComments(card, post) {
  let box = card.querySelector(".comments-box");
  if (box) { box.hidden = !box.hidden; return; }
  box = document.createElement("div"); box.className = "comments-box";
  const list = document.createElement("div"); list.setAttribute("aria-live", "polite");
  const comp = document.createElement("div"); comp.className = "composer";
  const inp = document.createElement("input"); inp.placeholder = "تعليق جديد..."; inp.setAttribute("aria-label", "تعليق جديد");
  const bs = document.createElement("button"); bs.textContent = "إرسال";
  async function load() {
    list.innerHTML = '<p class="sub">جارٍ تحميل التعليقات...</p>';
    const { data: cs } = await sb.from("comments").select("id, author, body, created_at").eq("post_id", post.id).order("created_at", { ascending: true }).limit(100);
    list.innerHTML = "";
    if (!cs || !cs.length) { list.innerHTML = '<p class="sub">لا توجد تعليقات حتى الآن.</p>'; return; }
    const cids = [...new Set(cs.map((c) => c.author))];
    const { data: cps } = await sb.from("profiles").select("id, display_name").in("id", cids);
    const cmap = new Map((cps || []).map((p) => [p.id, p.display_name]));
    for (const c of cs) {
      const row = document.createElement("div"); row.className = "person";
      const nm = document.createElement("span"); nm.className = "nm"; nm.style.flex = "1";
      const b = document.createElement("b"); b.textContent = (cmap.get(c.author) || "مستخدم") + ": ";
      nm.append(b, document.createTextNode(c.body));
      row.appendChild(nm);
      if (c.author !== me.id) {
        const br = document.createElement("button"); br.className = "secondary"; br.innerHTML = svgIc("flag");
        br.setAttribute("aria-label", "إبلاغ عن التعليق");
        br.addEventListener("click", async () => {
          const reason = await uiAsk("سبب البلاغ (اختياري):", { title: "إبلاغ", ok: "إرسال البلاغ" });
          if (reason === null) return;
          await sb.rpc("report_content", { p_target: c.author, p_type: "comment", p_content_id: c.id, p_reason: reason });
          uiSay("وصل البلاغ إلى الإدارة. شكرًا.");
        });
        row.appendChild(br);
      }
      if (c.author === me.id || post.author === me.id) {
        const bd = document.createElement("button"); bd.className = "secondary"; bd.innerHTML = '<span class="ic" aria-hidden="true"><svg viewBox="0 0 24 24"><path d="M4 7h16"/><path d="M9 7V4h6v3"/><path d="M6 7l1 13h10l1-13"/></svg></span> حذف'; bd.setAttribute("aria-label", "حذف");
        bd.setAttribute("aria-label", "حذف التعليق");
        bd.addEventListener("click", async () => { await sb.from("comments").delete().eq("id", c.id); load(); });
        row.appendChild(bd);
      }
      list.appendChild(row);
    }
  }
  bs.addEventListener("click", async () => {
    const t = (inp.value || "").trim();
    if (!t) return;
    if (t.length > 500) { alert("التعليق طويل جدًا (500 حرف كحد أقصى)"); return; }
    const { error } = await sb.from("comments").insert({ post_id: post.id, author: me.id, body: t });
    if (error) { alert("مشكلة: " + error.message); return; }
    inp.value = ""; load();
  });
  inp.addEventListener("keydown", (e) => { if (e.key === "Enter") bs.click(); });
  comp.append(inp, bs);
  box.append(list, comp);
  card.appendChild(box);
  load();
}

// ---------- albums ----------
$("album-image").addEventListener("change", async () => {
  const file = $("album-image").files[0];
  if (!file) return;
  if (file.size > 5 * 1024 * 1024) { say("album-msg", "الصورة أكبر من 5 ميجا"); return; }
  say("album-msg", "جارٍ رفع الصورة...");
  const ext = (file.name.split(".").pop() || "jpg").toLowerCase();
  const path = me.id + "/" + Date.now() + "." + ext;
  const { error: upErr } = await sb.storage.from("album-photos").upload(path, file, { contentType: file.type });
  if (upErr) { say("album-msg", "مشكلة في رفع الصورة: " + upErr.message); return; }
  const { error } = await sb.from("album_photos").insert({ owner: me.id, path });
  if (error) { say("album-msg", "مشكلة: " + error.message); return; }
  $("album-image").value = ""; say("album-msg", "اتضافت");
  renderMyAlbum();
});
async function renderMyAlbum() {
  const box = $("my-album"); if (!box) return;
  const { data: photos } = await sb.from("album_photos").select("id, path").eq("owner", me.id).order("created_at", { ascending: false }).limit(60);
  box.innerHTML = "";
  if (!photos || !photos.length) { box.innerHTML = '<p class="sub">ألبومك فارغ حتى الآن. المتابعون فقط من يرونه.</p>'; return; }
  for (const ph of photos) {
    const wrap = document.createElement("div"); wrap.className = "cell";
    const img = document.createElement("img");
    img.src = sb.storage.from("album-photos").getPublicUrl(ph.path).data.publicUrl;
    img.alt = "صورة من ألبومك"; img.loading = "lazy";
    const bd = document.createElement("button"); bd.innerHTML = '<span class="ic" aria-hidden="true"><svg viewBox="0 0 24 24"><path d="M4 7h16"/><path d="M9 7V4h6v3"/><path d="M6 7l1 13h10l1-13"/></svg></span> حذف'; bd.className = "secondary"; bd.setAttribute("aria-label", "حذف");
    bd.style.cssText = "position:absolute;top:.2rem;inset-inline-end:.2rem;padding:.2rem .4rem !important";
    bd.setAttribute("aria-label", "حذف الصورة من الألبوم");
    bd.addEventListener("click", async () => {
      if (!(await uiConfirm("هل تريد حذف هذه الصورة؟", { ok: "حذف", danger: true }))) return;
      await sb.from("album_photos").delete().eq("id", ph.id);
      try { await sb.storage.from("album-photos").remove([ph.path]); } catch (e) {}
      renderMyAlbum();
    });
    wrap.append(img, bd);
    box.appendChild(wrap);
  }
}
let albumOwnerId = null;
async function openAlbum(pid, pname) {
  albumOwnerId = pid;
  $("album-title").textContent = "ألبوم " + (pname || "المستخدم");
  showView("album");
  const box = $("album-list"); box.innerHTML = '<p class="sub" style="grid-column:1/-1">جارٍ تحميل الألبوم...</p>';
  const { data: photos } = await sb.from("album_photos").select("id, path, owner").eq("owner", pid).order("created_at", { ascending: false }).limit(60);
  box.innerHTML = "";
  if (!photos || !photos.length) { box.innerHTML = '<p class="sub" style="grid-column:1/-1">لا توجد صور هنا — يظهر الألبوم للمتابعين فقط.</p>'; return; }
  for (const ph of photos) {
    const wrap = document.createElement("div"); wrap.className = "cell";
    const img = document.createElement("img");
    img.src = sb.storage.from("album-photos").getPublicUrl(ph.path).data.publicUrl;
    img.alt = "صورة من ألبوم " + (pname || "المستخدم"); img.loading = "lazy";
    const br = document.createElement("button"); br.className = "secondary"; br.innerHTML = svgIc("flag");
    br.style.cssText = "position:absolute;top:.2rem;inset-inline-end:.2rem;padding:.2rem .4rem !important";
    br.setAttribute("aria-label", "إبلاغ عن الصورة");
    br.addEventListener("click", async () => {
      const reason = await uiAsk("سبب البلاغ (اختياري):", { title: "إبلاغ", ok: "إرسال البلاغ" });
      if (reason === null) return;
      await sb.rpc("report_content", { p_target: ph.owner, p_type: "photo", p_content_id: ph.id, p_reason: reason });
      uiSay("وصل البلاغ إلى الإدارة. شكرًا.");
    });
    wrap.append(img, br);
    box.appendChild(wrap);
  }
}
$("album-back").addEventListener("click", () => showView("people"));

// ---------- offline ----------
window.addEventListener("offline", () => { $("offline-banner").hidden = false; });
window.addEventListener("online", () => { $("offline-banner").hidden = true; });
