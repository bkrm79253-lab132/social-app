/* ============================================================
   js/12-i18n-and-extras.js - اللغات (عربي/إنجليزي/فرنسي/تركي/إسباني) وإضافات صغيرة
   Interface languages and small extras
   Dictionary D: Arabic text -> en/fr/tr/es. When you change a text in app.html, change it here too. Also: DM block/report buttons and profile age/bio prefill.
   
   ملاحظة: ملفات js/ بتتحمّل بالترتيب (01 ثم 02 ...) من app.html وكلها في نفس النطاق العام.
   Note: the files in js/ load in numeric order from app.html and share one global scope.
   ============================================================ */
(function(){
  var LANGS = {ar:{dir:"rtl"},en:{dir:"ltr"},fr:{dir:"ltr"},tr:{dir:"ltr"},es:{dir:"ltr"}};
  var ORDER = ["en","fr","tr","es"];
  var D = {"الرئيسية": ["Home", "Accueil", "Ana sayfa", "Inicio"], "الرسايل": ["Messages", "Messages", "Mesajlar", "Mensajes"], "الغرف": ["Rooms", "Salons", "Odalar", "Salas"], "المكالمات": ["Calls", "Appels", "Aramalar", "Llamadas"], "حسابي": ["Account", "Compte", "Hesabım", "Cuenta"], "منشورات": ["Posts", "Publications", "Gönderiler", "Publicaciones"], "المتابعات": ["Following", "Abonnements", "Takip", "Siguiendo"], "النشطين دلوقتي": ["Online now", "En ligne", "Şu an çevrimiçi", "En línea ahora"], "شوف الكل وابحث عن حد": ["See all and search", "Voir tout et rechercher", "Tümünü gör ve ara", "Ver todo y buscar"], "انشر": ["Post", "Publier", "Paylaş", "Publicar"], "مطابقة عشوائية فيديو": ["Random video match", "Appel vidéo aléatoire", "Rastgele görüntülü eşleşme", "Emparejamiento de video aleatorio"], "مطابقة عشوائية صوت": ["Random voice match", "Appel audio aléatoire", "Rastgele sesli eşleşme", "Emparejamiento de voz aleatorio"], "شارك التطبيق على واتساب": ["Share the app on WhatsApp", "Partager l'app sur WhatsApp", "Uygulamayı WhatsApp'ta paylaş", "Compartir la app en WhatsApp"], "الإعدادات": ["Settings", "Réglages", "Ayarlar", "Ajustes"], "المظهر": ["Appearance", "Apparence", "Görünüm", "Apariencia"], "الوضع الفاتح / الداكن": ["Light / dark mode", "Mode clair / sombre", "Açık / koyu mod", "Modo claro / oscuro"], "اللغة": ["Language", "Langue", "Dil", "Idioma"], "فلاتر الفيديو": ["Video filters", "Filtres vidéo", "Görüntü filtreleri", "Filtros de video"], "بدون": ["None", "Aucun", "Yok", "Ninguno"], "ناعم": ["Soft", "Doux", "Yumuşak", "Suave"], "مشرق": ["Bright", "Clair", "Parlak", "Brillante"], "دافئ": ["Warm", "Chaud", "Sıcak", "Cálido"], "إعدادات المكالمات": ["Call settings", "Réglages des appels", "Arama ayarları", "Ajustes de llamadas"], "الصوت": ["Sound", "Son", "Ses", "Sonido"], "الاهتزاز": ["Vibration", "Vibration", "Titreşim", "Vibración"], "عدم الإزعاج": ["Do not disturb", "Ne pas déranger", "Rahatsız etme", "No molestar"], "الصلاحيات": ["Permissions", "Autorisations", "İzinler", "Permisos"], "المايك والكاميرا": ["Mic and camera", "Micro et caméra", "Mikrofon ve kamera", "Micrófono y cámara"], "الحساب": ["Account", "Compte", "Hesap", "Cuenta"], "تسجيل خروج": ["Log out", "Se déconnecter", "Çıkış yap", "Cerrar sesión"], "حذف حسابي نهائيًا": ["Delete my account", "Supprimer mon compte", "Hesabımı sil", "Eliminar mi cuenta"], "المشاركة": ["Share", "Partager", "Paylaş", "Compartir"], "قانوني": ["Legal", "Mentions légales", "Yasal", "Legal"], "سياسة الخصوصية": ["Privacy policy", "Politique de confidentialité", "Gizlilik politikası", "Política de privacidad"], "شروط الخدمة": ["Terms of service", "Conditions d'utilisation", "Hizmet şartları", "Términos del servicio"], "الغرف الصوتية": ["Voice rooms", "Salons vocaux", "Sesli odalar", "Salas de voz"], "إنشاء غرفة": ["Create a room", "Créer un salon", "Oda oluştur", "Crear una sala"], "ادخل الغرفة": ["Enter room", "Entrer", "Odaya gir", "Entrar a la sala"], "ارجع للغرفة": ["Back to room", "Retour au salon", "Odaya dön", "Volver a la sala"], "الأعضاء": ["Members", "Membres", "Üyeler", "Miembros"], "دعم الغرفة": ["Support the room", "Soutenir le salon", "Odayı destekle", "Apoyar la sala"], "اخرج من الغرفة": ["Leave room", "Quitter le salon", "Odadan çık", "Salir de la sala"], "انزل من المقعد": ["Leave seat", "Quitter le siège", "Koltuktan in", "Dejar el asiento"], "شات الغرفة": ["Room chat", "Chat du salon", "Oda sohbeti", "Chat de la sala"], "ابعت": ["Send", "Envoyer", "Gönder", "Enviar"], "إرسال": ["Send", "Envoyer", "Gönder", "Enviar"], "رجوع للرسايل": ["Back to messages", "Retour aux messages", "Mesajlara dön", "Volver a mensajes"], "المتابعين": ["Followers", "Abonnés", "Takipçiler", "Seguidores"], "رجوع": ["Back", "Retour", "Geri", "Volver"], "حفظ": ["Save", "Enregistrer", "Kaydet", "Guardar"], "إبلاغ": ["Report", "Signaler", "Bildir", "Reportar"], "حظر": ["Block", "Bloquer", "Engelle", "Bloquear"], "تعديل الملف": ["Edit profile", "Modifier le profil", "Profili düzenle", "Editar perfil"], "تعديل الملف الشخصي": ["Edit profile", "Modifier le profil", "Profili düzenle", "Editar perfil"], "الاسم المعروض": ["Display name", "Nom affiché", "Görünen ad", "Nombre visible"], "الصورة الرمزية": ["Avatar", "Photo de profil", "Profil resmi", "Foto de perfil"], "العمر (اختياري)": ["Age (optional)", "Âge (facultatif)", "Yaş (isteğe bağlı)", "Edad (opcional)"], "نبذة عنك (اختياري، 160 حرف)": ["About you (optional, 160 chars)", "À propos (facultatif, 160 car.)", "Hakkında (isteğe bağlı, 160)", "Sobre ti (opcional, 160)"], "الطول بالسنتيمتر (اختياري)": ["Height in cm (optional)", "Taille en cm (facultatif)", "Boy cm (isteğe bağlı)", "Altura en cm (opcional)"], "الوزن بالكيلو (اختياري)": ["Weight in kg (optional)", "Poids en kg (facultatif)", "Kilo kg (isteğe bağlı)", "Peso en kg (opcional)"], "المنطقة (اختياري)": ["Region (optional)", "Région (facultatif)", "Bölge (isteğe bağlı)", "Región (opcional)"], "البوستات": ["Posts", "Publications", "Gönderiler", "Publicaciones"], "امسح": ["Delete", "Supprimer", "Sil", "Eliminar"], "تعليقات": ["Comments", "Commentaires", "Yorumlar", "Comentarios"], "مراسلة": ["Message", "Message", "Mesaj", "Mensaje"], "تابع": ["Follow", "Suivre", "Takip et", "Seguir"], "متابع": ["Following", "Abonné", "Takipte", "Siguiendo"], "الأشخاص النشطين": ["Active people", "Personnes actives", "Aktif kişiler", "Personas activas"], "الملف الشخصي": ["Profile", "Profil", "Profil", "Perfil"], "ملفه": ["Profile", "Profil", "Profil", "Perfil"], "ابحث عن مستخدم بالاسم": ["Search by name", "Rechercher par nom", "İsimle ara", "Buscar por nombre"], "اكتب رسالة...": ["Type a message...", "Écrire un message...", "Mesaj yaz...", "Escribe un mensaje..."]};
  var lang = "ar";
  try { var v = localStorage.getItem("lang"); if (v && LANGS[v]) lang = v; } catch(e){}
  function tr(k){ var i = ORDER.indexOf(lang); if (i < 0) return k; var e = D[k]; return (e && e[i]) ? e[i] : k; }
  var orig = new WeakMap(), busy = false;
  function walk(root){
    var w = document.createTreeWalker(root, NodeFilter.SHOW_TEXT, null), n;
    while ((n = w.nextNode())) {
      var cur = n.nodeValue;
      if (!cur || !cur.trim()) continue;
      if (!orig.has(n)) orig.set(n, cur);
      var src = orig.get(n), key = src.trim();
      var out = (lang === "ar") ? src : (D[key] ? src.replace(key, tr(key)) : src);
      if (cur !== out) n.nodeValue = out;
    }
    root.querySelectorAll("[aria-label],[placeholder],[title]").forEach(function(el){
      ["aria-label","placeholder","title"].forEach(function(a){
        var val = el.getAttribute(a);
        if (!val) return;
        var dk = "i18n" + a.replace("-","");
        if (!el.dataset[dk]) el.dataset[dk] = val;
        var src = el.dataset[dk], key = src.trim();
        var out = (lang === "ar") ? src : (D[key] ? src.replace(key, tr(key)) : src);
        if (el.getAttribute(a) !== out) el.setAttribute(a, out);
      });
    });
  }
  function apply(){
    var L = LANGS[lang] || LANGS.ar;
    document.documentElement.lang = lang;
    document.documentElement.dir = L.dir;
    document.body.dir = L.dir;
    busy = true; walk(document.body); busy = false;
    var lsel = document.getElementById("lang-select"); if (lsel) lsel.value = lang;
    try { localStorage.setItem("lang", lang); } catch(e){}
  }
  var lsel2 = document.getElementById("lang-select");
  if (lsel2) lsel2.addEventListener("change", function(){ lang = lsel2.value; apply(); });
  new MutationObserver(function(){ if (busy) return; busy = true; walk(document.body); busy = false; }).observe(document.body, {childList:true, subtree:true, characterData:true});
  apply();

  // DM: report + block
  function dmPartner(){ try { if (typeof room !== "string" || room.indexOf("dm_") !== 0) return null; var parts = room.slice(3).split("_"); return parts.filter(function(x){ return x && x !== me.id; })[0] || null; } catch(e){ return null; } }
  var dreport = document.getElementById("dm-report"), dblock = document.getElementById("dm-block");
  if (dreport) dreport.addEventListener("click", async function(){
    var p = dmPartner(); if (!p) return;
    var reason = await window.uiAsk("اكتب سبب البلاغ (اختياري):", { title: "إبلاغ", ok: "ابعت البلاغ" });
    if (reason === null) return;
    await sb.rpc("report_user", { p_target: p, p_reason: reason });
    uiSay("وصل البلاغ للإدارة. شكرًا.");
  });
  if (dblock) dblock.addEventListener("click", async function(){
    var p = dmPartner(); if (!p) return;
    if (!(await window.uiConfirm("تحظر الشخص ده؟ مش هيقدر يبعتلك.", { ok: "حظر", danger: true }))) return;
    await sb.rpc("block_user", { p_target: p });
    await refreshBlocks();
    window.uiSay("اتحظر.");
    showView("messages");
  });

  // profile: age + bio prefill
  var epo = document.getElementById("edit-profile-open");
  if (epo) epo.addEventListener("click", async function(){
    try {
      var r = await sb.from("profiles").select("age,bio").eq("id", me.id).maybeSingle();
      var a = document.getElementById("ep-age"), b = document.getElementById("ep-bio");
      if (a) a.value = (r.data && r.data.age) ? r.data.age : "";
      if (b) b.value = (r.data && r.data.bio) || "";
    } catch(e){}
  });
})();
