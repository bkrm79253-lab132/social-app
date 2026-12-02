const statusEl = document.getElementById("status");
const joinBtn = document.getElementById("join");
const muteBtn = document.getElementById("mute");
const leaveBtn = document.getElementById("leave");

const client = AgoraRTC.createClient({ mode: "rtc", codec: "vp8" });
let localTrack = null;
let muted = false;

const say = (t) => (statusEl.textContent = t);

client.on("user-published", async (remoteUser, mediaType) => {
  await client.subscribe(remoteUser, mediaType);
  if (mediaType === "audio") {
    remoteUser.audioTrack.play();
    say("الطرف التاني متصل");
  }
});

client.on("user-left", () => say("الطرف التاني قفل"));

joinBtn.addEventListener("click", async () => {
  const channelName = document.getElementById("channel").value.trim();
  if (!channelName) return say("اكتب اسم القناة الأول");
  try {
    say("بيتصل...");
    // لو فيه توكن في config بنستخدمه، غير كده null (وضع الاختبار بدون شهادة)
    const token = typeof AGORA_TOKEN !== "undefined" && AGORA_TOKEN ? AGORA_TOKEN : null;
    await client.join(AGORA_APP_ID, channelName, token, null);
    localTrack = await AgoraRTC.createMicrophoneAudioTrack();
    await client.publish([localTrack]);
    say("متصل. مستني الطرف التاني...");
    joinBtn.disabled = true;
    muteBtn.disabled = false;
    leaveBtn.disabled = false;
  } catch (e) {
    say("فشل الاتصال: " + e.message);
  }
});

muteBtn.addEventListener("click", async () => {
  if (!localTrack) return;
  muted = !muted;
  await localTrack.setMuted(muted);
  muteBtn.textContent = muted ? "إلغاء الكتم" : "كتم";
});

leaveBtn.addEventListener("click", async () => {
  if (localTrack) {
    localTrack.close();
    localTrack = null;
  }
  await client.leave();
  say("مش متصل");
  joinBtn.disabled = false;
  muteBtn.disabled = true;
  leaveBtn.disabled = true;
  muteBtn.textContent = "كتم";
  muted = false;
});
