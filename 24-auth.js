const sb = window.supabase.createClient(SUPABASE_URL, SUPABASE_ANON_KEY);

const msgEl = document.getElementById("msg");
const say = (t) => (msgEl.textContent = t);

sb.auth.getSession().then(({ data }) => {
  if (data.session) window.location.href = "chat.html";
});

document.getElementById("login").addEventListener("click", async () => {
  say("...");
  const email = document.getElementById("email").value.trim();
  const password = document.getElementById("password").value;
  const { error } = await sb.auth.signInWithPassword({ email, password });
  if (error) return say(error.message);
  window.location.href = "chat.html";
});

document.getElementById("signup").addEventListener("click", async () => {
  const email = document.getElementById("email").value.trim();
  const password = document.getElementById("password").value;
  const displayName = document.getElementById("name").value.trim();
  const gender = document.getElementById("gender").value;
  const adult = document.getElementById("adult").checked;

  if (!displayName) return say("اكتب اسمك");
  if (!gender) return say("اختار النوع");
  if (!adult) return say("لازم تؤكد إن عمرك 18 سنة أو أكتر");

  say("...");
  const { data, error } = await sb.auth.signUp({ email, password });
  if (error) return say(error.message);
  if (data.user) {
    const { error: pErr } = await sb
      .from("profiles")
      .insert({ id: data.user.id, display_name: displayName, gender });
    if (pErr) return say("مشكلة في حفظ الملف: " + pErr.message);
  }
  const { error: loginError } = await sb.auth.signInWithPassword({ email, password });
  if (loginError) return say(loginError.message);
  window.location.href = "chat.html";
});
