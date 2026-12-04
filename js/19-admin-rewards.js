/* ============================================================
   js/19-admin-rewards.js - تعديل المكافآت والمهام اليومية من لوحة الإدارة (موديول مستقل، للأدمن بس)
   يقرأ ويكتب في: reward_settings (admin_set_reward_setting) و task_defs (admin_task_save / admin_task_delete).
   الصلاحية والحدود بتتأكد في قاعدة البيانات، مش في الواجهة بس.
   ============================================================ */
(function () {
  var KINDS = [["room_minutes", "دقائق في الغرف"], ["follow_girls", "متابعة فتيات"], ["message_girls", "رسائل لفتيات"], ["call_girls", "مكالمات مع فتيات"], ["gift_girls", "هدايا لفتيات"], ["recv_gift_value", "هدايا مستلمة بقيمة"]];
  var AUD = [["all", "الكل"], ["male", "للأولاد"], ["female", "للفتيات"]];
  var SET = [["checkin_reward_type", "نوع مكافأة الحضور (cards بطاقات دردشة أو coins كوينز)"], ["checkin_cards", "بطاقات الدردشة لكل يوم في السلسلة، مفصولة بفاصلة (الرقم الأخير يتكرر)"], ["checkin_coins", "كوينز الحضور لكل يوم، مفصولة بفاصلة"], ["cards_daily_cap", "أقصى بطاقات دردشة في اليوم من كل المصادر"], ["cards_max_balance", "أقصى رصيد بطاقات دردشة للشخص"], ["invite_reward", "مكافأة الدعوة بالكوينز لكل طرف"], ["invite_max", "أقصى عدد دعوات للرمز"], ["call_rate_voice", "سعر الدقيقة في المكالمة الصوتية (كوينز)"], ["call_rate_video", "سعر الدقيقة في مكالمة الفيديو (كوينز)"], ["starting_balance", "الرصيد الابتدائي للحسابات الجديدة (كوينز)"], ["dm_cost", "تكلفة الرسالة الخاصة المدفوعة بين غير المتابِعين (كوينز)"], ["support_max", "الحد الأقصى للدعم في المرة الواحدة (كوينز)"]];
  var built = false, body = null;
  function el(tag, attrs, text) { var e = document.createElement(tag); if (attrs) Object.keys(attrs).forEach(function (k) { e.setAttribute(k, attrs[k]); }); if (text) e.textContent = text; return e; }
  function field(label, input) { var w = el("label", { style: "display:block;margin:.3rem 0" }); w.appendChild(el("span", { class: "sub" }, label)); w.appendChild(input); return w; }
  function num(v, min, max) { var i = el("input", { type: "number", inputmode: "numeric", min: min, max: max }); i.value = v; return i; }
  function build() {
    if (built) return; var card = document.querySelector("#view-admin .card"); if (!card) return; built = true;
    card.appendChild(el("h3", { class: "set-h" }, "المكافآت والمهام اليومية"));
    body = el("div", { id: "ar-body" }); card.appendChild(body); load();
  }
  async function load() {
    body.textContent = "";
    var rs = await sb.from("reward_settings").select("key,value");
    var vals = {}; (rs.data || []).forEach(function (x) { vals[x.key] = x.value; });
    body.appendChild(el("h4", null, "الأرقام العامة"));
    SET.forEach(function (s) {
      var i = el("input", { type: "text", "aria-label": s[1] }); i.value = vals[s[0]] || "";
      var b = el("button", { type: "button" }, "حفظ"); b.setAttribute("aria-label", "حفظ: " + s[1]);
      var m = el("div", { class: "status", role: "status" });
      b.addEventListener("click", async function () { var r = await sb.rpc("admin_set_reward_setting", { p_key: s[0], p_value: i.value }); m.textContent = r.error ? r.error.message : "تم الحفظ"; });
      var row = field(s[1], i); row.appendChild(b); row.appendChild(m); body.appendChild(row);
    });
    body.appendChild(el("h4", null, "المهام"));
    var t = await sb.from("task_defs").select("*").order("sort");
    (t.data || []).forEach(function (d) { body.appendChild(taskForm(d)); });
    var add = el("button", { type: "button", class: "full secondary" }, "إضافة مهمة جديدة");
    add.addEventListener("click", function () { var f = taskForm({ id: null, title: "", kind: "follow_girls", target: 1, min_seconds: 0, reward_type: "cards", reward_amount: 1, enabled: true, sort: 99, audience: "all" }); body.insertBefore(f, add); var i = f.querySelector("input"); if (i) i.focus(); });
    body.appendChild(add);
  }
  function taskForm(d) {
    var f = el("div", { class: "card", style: "margin:.5rem 0" });
    var title = el("input", { type: "text", maxlength: "80" }); title.value = d.title;
    var kind = el("select"); KINDS.forEach(function (k) { var o = el("option", { value: k[0] }, k[1]); if (k[0] === d.kind) o.selected = true; kind.appendChild(o); });
    var target = num(d.target, 1, 1000), mins = num(d.min_seconds, 0, 3600), rtype = el("select");
    [["cards", "بطاقات الدردشة"], ["coins", "كوينز (فاصوليا للفتيات)"]].forEach(function (k) { var o = el("option", { value: k[0] }, k[1]); if (k[0] === d.reward_type) o.selected = true; rtype.appendChild(o); });
    var amt = num(d.reward_amount, 1, 1000), sort = num(d.sort, 0, 999);
    var aud = el("select"); AUD.forEach(function (k) { var o = el("option", { value: k[0] }, k[1]); if (k[0] === (d.audience || "all")) o.selected = true; aud.appendChild(o); });
    var en = el("input", { type: "checkbox" }); en.checked = !!d.enabled;
    var enl = el("label", { style: "display:flex;gap:.5rem;align-items:center;margin:.3rem 0" }); enl.appendChild(en); enl.appendChild(el("span", null, "المهمة مفعّلة"));
    var save = el("button", { type: "button" }, "حفظ المهمة"), del = el("button", { type: "button", class: "danger" }, "حذف المهمة"), msg = el("div", { class: "status", role: "status" });
    f.appendChild(field("اسم المهمة", title)); f.appendChild(field("نوع المهمة", kind)); f.appendChild(field("العدد المطلوب (دقائق أو عدد أشخاص مختلفين)", target));
    f.appendChild(field("أقل مدة للمكالمة بالثواني (للمكالمات فقط)", mins)); f.appendChild(field("من يرى المهمة", aud)); f.appendChild(field("نوع المكافأة", rtype)); f.appendChild(field("قيمة المكافأة", amt)); f.appendChild(field("الترتيب", sort));
    f.appendChild(enl); f.appendChild(save); f.appendChild(del); f.appendChild(msg);
    save.addEventListener("click", async function () {
      var r = await sb.rpc("admin_task_save", { p_id: d.id, p_title: title.value, p_kind: kind.value, p_target: parseInt(target.value, 10), p_min_seconds: parseInt(mins.value, 10) || 0, p_reward_type: rtype.value, p_reward_amount: parseInt(amt.value, 10), p_enabled: en.checked, p_sort: parseInt(sort.value, 10) || 0, p_audience: aud.value });
      if (r.error) { msg.textContent = "متم الحفظش: " + (r.error.message || ""); return; } d.id = r.data; msg.textContent = "تم الحفظ";
    });
    var armed = false;
    del.addEventListener("click", async function () {
      if (!d.id) { f.remove(); return; }
      if (!armed) { armed = true; del.textContent = "اضغط مرة أخرى لتأكيد الحذف"; return; }
      var r = await sb.rpc("admin_task_delete", { p_id: d.id }); if (r.error) { msg.textContent = r.error.message; return; } f.remove();
    });
    return f;
  }
  var t = setInterval(function () { if (me && typeof myRole !== "undefined" && myRole === "admin") { clearInterval(t); build(); } }, 1000);
})();
