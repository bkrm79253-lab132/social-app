/* ============================================================
   js/16-followers-visitors.js - المتابعين وزوار البروفايل في صفحة حسابي (موديول مستقل)
   Followers (count + list) and profile visitors (count + list) on the Account page.
   Server side: follows table (existing), record_profile_visit(target), my_visitors().
   الزيارة بتتسجل لما حد يفتح بروفايلك، وصاحب البروفايل بس هو اللي بيشوف القايمة.
   ============================================================ */
(function () {
  var box = null, open = { fol: false, vis: false };
  function build() {
    if (box) return true;
    var lv = document.getElementById("fv-slot") || document.getElementById("acc-levels"); if (!lv) return false;
    box = document.createElement("div"); box.id = "fv-box";
    box.innerHTML = '<h3 class="set-h">المتابعين والزوار</h3>' +
      '<button id="fv-fol" class="full secondary" aria-expanded="false" aria-controls="fv-fol-list" style="margin:.3rem 0">المتابعون (0)</button><div id="fv-fol-list" hidden></div>' +
      '<button id="fv-vis" class="full secondary" aria-expanded="false" aria-controls="fv-vis-list" style="margin:.3rem 0">زوار الملف الشخصي (0)</button><div id="fv-vis-list" hidden></div>';
    lv.appendChild(box);
    box.querySelector("#fv-fol").addEventListener("click", function () { toggle("fol"); });
    box.querySelector("#fv-vis").addEventListener("click", function () { toggle("vis"); });
    return true;
  }
  function toggle(k) {
    open[k] = !open[k];
    document.getElementById("fv-" + k).setAttribute("aria-expanded", open[k] ? "true" : "false");
    document.getElementById("fv-" + k + "-list").hidden = !open[k];
    if (open[k]) (k === "fol" ? listFol : listVis)();
  }
  function row(id, text) {
    var b = document.createElement("button"); b.type = "button"; b.className = "secondary full"; b.style.margin = ".2rem 0";
    b.textContent = text; b.addEventListener("click", function () { openProfile(id); }); return b;
  }
  function empty(el, t) { el.textContent = ""; var p = document.createElement("p"); p.className = "sub"; p.textContent = t; el.appendChild(p); }
  async function counts() {
    if (!me || !build()) return;
    var a = await sb.from("follows").select("follower", { count: "exact", head: true }).eq("followed", me.id);
    document.getElementById("fv-fol").textContent = "المتابعون (" + (a.count || 0) + ")";
    var v = await sb.rpc("my_visitors");
    var n = (v.data && v.data.length) ? Number(v.data[0].total) : 0;
    document.getElementById("fv-vis").textContent = "زوار الملف الشخصي (" + n + ")";
    if (open.fol) listFol(); if (open.vis) listVis();
  }
  async function listFol() {
    var el = document.getElementById("fv-fol-list");
    var f = await sb.from("follows").select("follower").eq("followed", me.id);
    var ids = (f.data || []).map(function (x) { return x.follower; });
    if (!ids.length) { empty(el, "لا يتابعك أحد حتى الآن."); return; }
    var p = await sb.from("profiles").select("id, display_name").in("id", ids);
    el.textContent = "";
    (p.data || []).forEach(function (x) { el.appendChild(row(x.id, x.display_name || "مستخدم")); });
  }
  async function listVis() {
    var el = document.getElementById("fv-vis-list");
    var v = await sb.rpc("my_visitors");
    if (!v.data || !v.data.length) { empty(el, "لا يوجد زوار حتى الآن."); return; }
    el.textContent = "";
    v.data.forEach(function (x) { el.appendChild(row(x.id, (x.name || "مستخدم") + " — " + x.visits + " زيارة")); });
  }
  var po = window.openProfile;
  window.openProfile = function (uid) {
    try { if (uid) sb.rpc("record_profile_visit", { p_target: uid }).then(function () {}, function () {}); } catch (e) {}
    return po.apply(this, arguments);
  };
  var prev = window.showView;
  window.showView = function (n) { var r = prev.apply(this, arguments); if (n === "account") counts(); return r; };
  var t = setInterval(function () { if (me) { clearInterval(t); build(); } }, 800);
})();
