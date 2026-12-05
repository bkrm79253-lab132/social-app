/* ============================================================
   js/08-people-match-calls.js - متصل الآن والمطابقة العشوائية والمكالمات
   People online, random match and calls
   Presence join, people list and invite, random match, 1:1 calls (startCall, endCall).
   
   ملاحظة: ملفات js/ بتتحمّل بالترتيب (01 ثم 02 ...) من app.html وكلها في نفس النطاق العام.
   Note: the files in js/ load in numeric order from app.html and share one global scope.
   ============================================================ */
// ---------- presence + people ----------
function joinPresence() {
  presence = sb.channel("match-lobby", { config: { presence: { key: me.id } } });
  presence
    .on("presence", { event: "sync" }, renderPeople)
    .on("broadcast", { event: "invite" }, ({ payload }) => {
      if (payload.to === me.id && currentRoom) { presence.send({ type: "broadcast", event: "decline", payload: { to: payload.from.id } }); return; }
      if (payload.to === me.id && !client) {
        if (myDnd) return;
        if (rndSearching || inRandomCall) { presence.send({ type: "broadcast", event: "decline", payload: { to: payload.from.id } }); return; }
        if (payload.from && myBlocks.has(payload.from.id)) return;
        partner = payload.from; callMode = payload.mode; callId = payload.call_id || null; iAmCaller = false;
        say("invite-text", payload.from.name + (payload.mode === "video" ? " يريد مكالمة فيديو" : " يريد مكالمة صوت"));
        $("invite-modal").hidden = false;
        startRing();
      }
    })
    .on("broadcast", { event: "accept" }, async ({ payload }) => {
      if (payload.to !== me.id || !iAmCaller || client || startingCall) return;
      startingCall = true;
      const { data: cid, error } = await sb.rpc("start_call", { p_callee: partner.id, p_mode: callMode });
      startingCall = false;
      if (error) { say("call-status", "معذرة: " + error.message); partner = null; resetCallUi(); return; }
      callId = cid;
      presence.send({ type: "broadcast", event: "start", payload: { to: partner.id, call_id: cid, mode: callMode } });
      startCall();
    })
    .on("broadcast", { event: "decline" }, ({ payload }) => {
      if (payload.to === me.id) { say("call-status", "الطرف التاني رفض"); partner = null; resetCallUi(); }
    })
    .on("broadcast", { event: "start" }, async ({ payload }) => {
      if (payload.to === me.id && !client) { callId = payload.call_id; callMode = payload.mode; startCall(); }
    })
    .on("broadcast", { event: "hangup" }, async ({ payload }) => {
      if (payload.to === me.id && client) { const wasRnd = inRandomCall; await endCall(false); if (wasRnd) say("rnd-status", "الطرف التاني قفل المكالمة"); else say("call-status", "الطرف التاني قفل"); }
    })
    .subscribe(async (s) => {
      if (s === "SUBSCRIBED") await presence.track({ id: me.id, name: myName, gender: myGender, avatar: myAvatar, region: myRegion, dnd: myDnd, busy: false });
    });
}

function renderPeople() {
  const box = $("people");
  const mini = $("people-mini");
  if (mini) mini.innerHTML = "";
  if (!presence) { if (box) box.innerHTML = ""; return; }
  const state = presence.presenceState();
  box.innerHTML = "";
  let count = 0;
  const online = [];
  const seenIds = new Set();
  for (const key of Object.keys(state)) {
    for (const p of state[key]) {
      if (p.id === me.id || p.busy || myBlocks.has(p.id) || seenIds.has(p.id)) continue;
      seenIds.add(p.id);
      count++;
      online.push(p);
      const row = document.createElement("div");
      row.className = "person";
      const av = document.createElement("div"); av.className = "avatar"; av.textContent = p.avatar || (p.name || "؟").slice(0, 1);
      const nm = document.createElement("span");
      nm.className = "nm";
      nm.textContent = (p.name || "مستخدم") + (p.region ? " - " + p.region : "");
  if (p.gender && window.genderIcon) { const gi = document.createElement("span"); gi.className = "gender-wrap"; gi.innerHTML = window.genderIcon(p.gender); nm.appendChild(gi); }
      const bm = document.createElement("button"); bm.textContent = "مراسلة";
      bm.addEventListener("click", () => openDm(p.id, p.name));
      const bv = document.createElement("button"); bv.textContent = "صوت"; bv.className = "secondary";
      bv.addEventListener("click", () => invite(p, "voice"));
      const bvd = document.createElement("button"); bvd.textContent = "فيديو"; bvd.className = "secondary";
      bvd.addEventListener("click", () => invite(p, "video"));
      const bblk = document.createElement("button"); bblk.className = "secondary"; bblk.innerHTML = svgIc("ban");
      bblk.setAttribute("aria-label", "حظر " + (p.name || "مستخدم"));
      bblk.addEventListener("click", async () => {
        if (!(await uiConfirm("تحظر " + (p.name || "هذا المستخدم") + "؟ لن يستطيع محادثتك أو رؤيتك.", { ok: "حظر", danger: true }))) return;
        await sb.rpc("block_user", { p_target: p.id });
        await refreshBlocks(); renderPeople();
      });
      const brp = document.createElement("button"); brp.className = "secondary"; brp.innerHTML = svgIc("flag");
      brp.setAttribute("aria-label", "إبلاغ عن " + (p.name || "مستخدم"));
      brp.addEventListener("click", async () => {
        const reason = await uiAsk("سبب البلاغ (اختياري):", { title: "إبلاغ", ok: "إرسال البلاغ" });
        if (reason === null) return;
        await sb.rpc("report_user", { p_target: p.id, p_reason: reason });
        uiSay("وصل البلاغ إلى الإدارة. شكرًا.");
      });
      const bfol2 = document.createElement("button"); bfol2.className = "secondary";
      const isF2 = myFollowing.has(p.id);
      bfol2.innerHTML = svgIc(isF2 ? "check" : "plus") + (isF2 ? " متابع" : " تابع");
      bfol2.setAttribute("aria-label", (isF2 ? "إلغاء متابعة " : "تابع ") + (p.name || "مستخدم"));
      bfol2.addEventListener("click", async () => {
        if (myFollowing.has(p.id)) { await sb.rpc("unfollow_user", { p_target: p.id }); }
        else { await sb.rpc("follow_user", { p_target: p.id }); }
        await refreshFollowing(); renderPeople();
      });
      const balb = document.createElement("button"); balb.className = "secondary"; balb.innerHTML = svgIc("image");
      balb.setAttribute("aria-label", "ألبوم صور " + (p.name || "مستخدم"));
      balb.addEventListener("click", () => openAlbum(p.id, p.name));
      const bpr = document.createElement("button"); bpr.className = "secondary"; bpr.innerHTML = svgIc("user");
      bpr.setAttribute("aria-label", "الملف الشخصي لـ " + (p.name || "مستخدم"));
      bpr.addEventListener("click", () => { profileBack = "people"; openProfile(p.id, p); });
      row.append(av, nm, bm, bv, bvd, bfol2, balb, bpr, bblk, brp);
      box.appendChild(row);
    }
  }
  if (!count) {
    box.innerHTML = '<p class="sub">لا يوجد أحد متاح الآن.</p>';
    if (mini) mini.innerHTML = '<p class="sub">لا يوجد أحد متصل غيرك الآن.</p>';
    return;
  }
  if (mini) {
    const head = document.createElement("p");
    head.className = "sub";
    head.textContent = count + " متصل الآن";
    mini.appendChild(head);
    for (const p of online.slice(0, 5)) {
      const b = document.createElement("button");
      b.className = "full secondary";
      b.style.textAlign = "start";
      b.textContent = (p.name || "مستخدم") + (p.region ? " — " + p.region : "");
  if (p.gender && window.genderIcon) { const gi = document.createElement("span"); gi.className = "gender-wrap"; gi.innerHTML = window.genderIcon(p.gender); b.appendChild(gi); }
      b.setAttribute("aria-label", "فتح ملف " + (p.name || "مستخدم"));
      b.addEventListener("click", () => { profileBack = "home"; openProfile(p.id, p); });
      mini.appendChild(b);
    }
  }
}

async function invite(p, mode) {
  if (currentRoom) { alert("الخروج من الغرفة أولًا ثم إجراء المكالمة"); return; }
  if (client) { say("call-status", "هناك مكالمة جارية بالفعل"); return; }
  if (partner && !callId) { partner = null; } /* مكالمة معلّقة لم تبدأ بعد */
  if (partner) { say("call-status", "هناك مكالمة جارية بالفعل"); return; }
  if (p.dnd) { showView("calls"); say("call-status", p.name + " غير متاح الآن (وضع عدم الإزعاج)"); return; }
  partner = p; callMode = mode; iAmCaller = true;
  showView("calls");
  /* تأكيد داخل الشاشة: المكالمة لا تبدأ إلا بضغط «بدء المكالمة» */
  say("call-status", "جاهز لمكالمة " + (p.name || "الطرف الآخر") + " — يمكن البدء بزر «بدء المكالمة»");
  $("call-idle").hidden = true; $("call-active").hidden = false;
  $("call-start-now").hidden = false;
}

$("call-start-now").addEventListener("click", () => {
  if (!partner || client) return;
  $("call-start-now").hidden = true;
  say("call-status", "نكلّم " + (partner.name || "الطرف الآخر") + "...");
  presence.send({ type: "broadcast", event: "invite", payload: { to: partner.id, from: { id: me.id, name: myName, gender: myGender }, mode: callMode } });
});

$("accept").addEventListener("click", () => {
  stopRing();
  $("invite-modal").hidden = true;
  presence.send({ type: "broadcast", event: "accept", payload: { to: partner.id } });
  showView("calls");
  $("call-idle").hidden = true; $("call-active").hidden = false;
  say("call-status", "المكالمة بتبدأ...");
});
$("decline").addEventListener("click", () => {
  stopRing();
  $("invite-modal").hidden = true;
  presence.send({ type: "broadcast", event: "decline", payload: { to: partner.id } });
  partner = null;
});

// ---------- random match ----------
function openMatch(mode) {
  rndMode = mode;
  showView("match");
  $("match-setup").hidden = false; $("match-searching").hidden = true;
  say("rnd-status", "");
  $("match-title").textContent = mode === "video" ? "مطابقة عشوائية فيديو" : "مطابقة عشوائية صوت";
  $("rnd-adult").checked = localStorage.getItem("rnd-adult-ok") === "1";
}
$("rnd-video").addEventListener("click", () => openMatch("video"));
$("rnd-voice").addEventListener("click", () => openMatch("voice"));

function rndBackToSetup(msg) {
  inRandomCall = false; rndSearching = false;
  if (rndTimer) { clearInterval(rndTimer); rndTimer = null; }
  sb.rpc("match_leave").then(() => {}).catch(() => {});
  $("rnd-next").hidden = true;
  showView("match");
  $("match-setup").hidden = false; $("match-searching").hidden = true;
  if (msg) say("rnd-status", msg);
}

async function rndPoll() {
  if (!rndSearching) return;
  const { data, error } = await sb.rpc("match_find", { p_mode: rndMode });
  if (error) {
    clearInterval(rndTimer); rndTimer = null; rndSearching = false;
    $("match-setup").hidden = false; $("match-searching").hidden = true;
    say("rnd-status", "معذرة: " + error.message);
    return;
  }
  if (data && data.status === "matched") {
    clearInterval(rndTimer); rndTimer = null; rndSearching = false;
    partner = data.partner; callMode = rndMode; callId = data.call_id; iAmCaller = !!data.i_am_caller; inRandomCall = true;
    showView("calls");
    $("call-idle").hidden = true; $("call-active").hidden = false;
    say("call-status", "لقينا " + (partner.name || "حد") + "! المكالمة بتبدأ...");
    await startCall();
  }
}

async function rndTick() {
  rndElapsed += 3;
  if (rndElapsed >= 60) {
    clearInterval(rndTimer); rndTimer = null; rndSearching = false;
    try { await sb.rpc("match_leave"); } catch (e) {}
    $("match-setup").hidden = false; $("match-searching").hidden = true;
    say("rnd-status", "لا يوجد أحد متاح الآن. يمكن إعادة المحاولة بعد قليل.");
    return;
  }
  if (rndElapsed % 15 === 0) say("rnd-wait", "ما زلنا نبحث عن شخص متاح... " + rndElapsed + " ثانية");
  await rndPoll();
}

async function rndStart() {
  if (!rndMode) { say("rnd-status", "اختار نوع المطابقة الأول"); return; }
  if (!$("rnd-adult").checked) { say("rnd-status", "يجب أن تؤكد أن عمرك 18 سنة أو أكثر أولًا"); return; }
  localStorage.setItem("rnd-adult-ok", "1");
  sb.from("profiles").update({ is_adult_confirmed: true }).eq("id", me.id).then(() => {}).catch(() => {});
  const rndNeed = rndMode === "video" ? 100 : 50;
  if (myGender === "male" && myCredits < rndNeed) {
    say("rnd-status", "رصيدك غير كافٍ للمطابقة. تحتاج " + rndNeed + " كوينز.");
    return;
  }
  if (currentRoom) { say("rnd-status", "الخروج من الغرفة أولًا ثم البحث"); return; }
  if (client || partner) { say("rnd-status", "هناك مكالمة جارية بالفعل"); return; }
  rndSearching = true; rndElapsed = 0;
  $("match-setup").hidden = true; $("match-searching").hidden = false;
  $("rnd-mode-title").textContent = rndMode === "video" ? "مطابقة فيديو عشوائية" : "مطابقة صوت عشوائية";
  say("rnd-wait", "بندور على حد متاح...");
  await rndPoll();
  if (rndSearching) rndTimer = setInterval(rndTick, 3000);
}
$("rnd-start").addEventListener("click", rndStart);
$("rnd-cancel").addEventListener("click", async () => {
  rndSearching = false;
  if (rndTimer) { clearInterval(rndTimer); rndTimer = null; }
  try { await sb.rpc("match_leave"); } catch (e) {}
  $("match-setup").hidden = false; $("match-searching").hidden = true;
  say("rnd-status", "البحث اتلغى.");
});
$("rnd-next").addEventListener("click", async () => {
  if (!inRandomCall) return;
  await endCall(true);
  say("rnd-status", "نبحث عن شخص آخر...");
  await rndStart();
});

// ---------- calls ----------
$("join-voice").addEventListener("click", async () => {
  if (currentRoom) { alert("الخروج من الغرفة أولًا ثم إجراء المكالمة"); return; }
  callMode = "voice"; partner = null; callId = null; iAmCaller = false;
  $("call-idle").hidden = true; $("call-active").hidden = false;
  await startCall($("channel").value.trim() || CHANNEL);
});

async function getJoinArgs(chan) {
  const id = callId || "lobby-voice";
  const r = await fetch(SUPABASE_URL + "/functions/v1/agora-token", {
    method: "POST",
    headers: { "apikey": SUPABASE_ANON_KEY, "Authorization": "Bearer " + accessToken, "Content-Type": "application/json" },
    body: JSON.stringify({ call_id: id }),
  });
  if (!r.ok) throw new Error("token-server-" + r.status);
  const j = await r.json();
  return { appId: AGORA_APP_ID, channel: j.channel, token: j.token, uid: j.uid };
}

async function startCall(chan) {
  showView("calls");
  if (!(await ensureMedia(callMode === "video" ? ["mic", "cam"] : ["mic"]))) { say("call-status", "أُغلقت المكالمة لأن الصلاحية غير متاحة"); if (inRandomCall) say("rnd-status", "المكالمة تحتاج إذن الميكروفون" + (callMode === "video" ? " والكاميرا" : "") + ". يجب السماح بالصلاحية ثم إعادة المحاولة."); await endCall(true); return; }
  $("call-idle").hidden = true; $("call-active").hidden = false;
  $("rnd-next").hidden = !inRandomCall;
  $("videos").hidden = callMode !== "video";
  say("call-title", callMode === "video" ? "مكالمة فيديو" : "مكالمة صوت");
  say("call-status", "بيتصل...");
  await presence.track({ id: me.id, name: myName, gender: myGender, avatar: myAvatar, region: myRegion, dnd: myDnd, busy: true });
  client = AgoraRTC.createClient({ mode: "rtc", codec: "vp8" });
  client.on("user-published", async (u, mt) => {
    if (dropTimer) { clearTimeout(dropTimer); dropTimer = null; }
    await client.subscribe(u, mt);
    if (mt === "video") u.videoTrack.play($("remote"));
    if (mt === "audio") u.audioTrack.play();
    say("call-status", "الطرف التاني متصل");
  });
  client.on("user-left", async () => {
    say("call-status", "الطرف التاني انقطع، بنستناه يرجع...");
    if (dropTimer) clearTimeout(dropTimer);
    dropTimer = setTimeout(async () => { dropTimer = null; await endCall(false); say("call-status", "الطرف التاني قفل"); }, 20000);
  });
  let joinArgs;
  try {
    joinArgs = await getJoinArgs(chan);
    await client.join(joinArgs.appId, joinArgs.channel, joinArgs.token, joinArgs.uid);
  } catch (e) {
    say("call-status", "تعذّر الاتصال. يمكن إعادة المحاولة.");
    return;
  }
  if (callTimer) clearInterval(callTimer);
  const t0 = Date.now();
  let nextBalCheck = 30;
  callTimer = setInterval(async () => {
    const s = Math.floor((Date.now() - t0) / 1000);
    const el = $("call-timer");
    if (el) el.textContent = "مدة المكالمة: " + Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0");
    if (s >= nextBalCheck) {
      nextBalCheck = s + 30;
      const { data: b } = await sb.from("balances").select("credits").eq("user_id", me.id).maybeSingle();
      const el2 = $("call-balance-warn");
      if (el2) {
        if (b && b.credits !== null && b.credits < 60 && myGender === "male") { el2.textContent = "رصيدك قرب يخلص"; el2.hidden = false; }
        else { el2.hidden = true; }
      }
    }
  }, 1000);
  client.on("token-privilege-will-expire", async () => {
    try { const t = await getJoinArgs(chan); await client.renewToken(t.token); } catch (e) {}
  });
  localTracks = callMode === "video" ? await AgoraRTC.createMicrophoneAndCameraTracks() : [await AgoraRTC.createMicrophoneAudioTrack()];
  if (callMode === "video") localTracks[1].play($("local"));
  await client.publish(localTracks);
  say("call-status", callMode === "video" && myGender === "male" && partner && partner.gender === "female" ? "متصل. يتم خصم كوينز كل دقيقة (صوت 50 / فيديو 100)." : "متصل. مستني الطرف التاني...");
  if (callId) {
    if (hbTimer) clearInterval(hbTimer);
    hbTimer = setInterval(async () => {
      if (!callId) return;
      try {
        const { data: ok } = await sb.rpc("heartbeat_call", { p_call: callId });
        await refreshBalance();
        if (ok === false) { await endCall(false); say("call-status", "المكالمة اتقفلت (الرصيد خلص)"); }
      } catch (e) {}
    }, 15000);
  }
}

window.addEventListener("pagehide", () => {
  if (!callId || !accessToken) return;
  try {
    fetch(SUPABASE_URL + "/rest/v1/rpc/end_call", {
      method: "POST", keepalive: true,
      headers: { "apikey": SUPABASE_ANON_KEY, "Authorization": "Bearer " + accessToken, "Content-Type": "application/json" },
      body: JSON.stringify({ p_call: callId }),
    });
  } catch (e) {}
});

async function endCall(notify) {
  if (hbTimer) { clearInterval(hbTimer); hbTimer = null; }
  if (callTimer) { clearInterval(callTimer); callTimer = null; }
  const elw = $("call-balance-warn"); if (elw) elw.hidden = true;
  const elt = $("call-timer"); if (elt) elt.textContent = "";
  if (dropTimer) { clearTimeout(dropTimer); dropTimer = null; }
  if (callId) { await sb.rpc("end_call", { p_call: callId }); await refreshBalance(); }
  if (notify && partner) presence.send({ type: "broadcast", event: "hangup", payload: { to: partner.id } });
  if (client) {
    localTracks.forEach((t) => t.close()); localTracks = [];
    await client.leave(); client = null;
  }
  await presence.track({ id: me.id, name: myName, gender: myGender, avatar: myAvatar, region: myRegion, dnd: myDnd, busy: false });
  resetCallUi();
  if (inRandomCall) rndBackToSetup();
}

function resetCallUi() {
  $("call-active").hidden = true; $("call-idle").hidden = false;
  var _sb = $("call-start-now"); if (_sb) _sb.hidden = true;
  callId = null; iAmCaller = false; muted = false;
  $("mute").textContent = "كتم";
}

$("end").addEventListener("click", async () => {
  const wasRnd = inRandomCall;
  await endCall(true);
  if (wasRnd) say("rnd-status", "انتهت المكالمة. يمكنك بدء بحث جديد.");
});
$("block-btn").addEventListener("click", async () => {
  if (!partner) return say("call-status", "لا يوجد طرف للحظر");
  const wasRnd = inRandomCall;
  await sb.from("blocks").insert({ blocker: me.id, blocked: partner.id });
  myBlocks.add(partner.id);
  await endCall(true);
  if (wasRnd) say("rnd-status", "تم الحظر. لن يتواصل معك مرة أخرى.");
  else say("call-status", "تم الحظر");
});
$("mute").addEventListener("click", async () => {
  if (!localTracks[0]) return;
  muted = !muted;
  await localTracks[0].setMuted(muted);
  $("mute").textContent = muted ? "إلغاء الكتم" : "كتم";
});
$("report").addEventListener("click", async () => {
  if (!partner) return say("call-status", "لا يوجد طرف للإبلاغ عنه");
  const wasRnd = inRandomCall;
  await sb.from("reports").insert({ reporter: me.id, reported: partner.id, reason: "بلاغ من مكالمة" });
  await sb.from("blocks").insert({ blocker: me.id, blocked: partner.id });
  myBlocks.add(partner.id);
  await endCall(true);
  if (wasRnd) say("rnd-status", "تم الإبلاغ والحظر. لن يتواصل معك مرة أخرى.");
  else say("call-status", "تم الإبلاغ والحظر");
});
