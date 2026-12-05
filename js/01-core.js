/* ============================================================
   js/01-core.js - الحالة الأساسية والأيقونات والدوال المساعدة
   Core state, icons and tiny helpers
   Global variables (me, room, credits...), the ICONS object, $() and say().
   
   ملاحظة: ملفات js/ بتتحمّل بالترتيب (01 ثم 02 ...) من app.html وكلها في نفس النطاق العام.
   Note: the files in js/ load in numeric order from app.html and share one global scope.
   ============================================================ */

const sb = window.supabase.createClient(SUPABASE_URL, SUPABASE_ANON_KEY);
const CHANNEL = "test-room";
let me = null, myName = "", myGender = "", myAvatar = "", myRegion = "", myHeight = null, myWeight = null, myInterests = "", myDnd = false;
let room = "lobby", roomLabel = "الغرفة العامة", roomChan = null, presence = null, dmChan = null;
let client = null, localTracks = [], muted = false, callId = null, partner = null, callMode = null, iAmCaller = false, callTimer = null;
let rndMode = null, rndSearching = false, rndTimer = null, rndElapsed = 0, inRandomCall = false;
let myRole = "user", myBlocks = new Set(), myFollowing = new Set();
let myCredits = 0;
let hbTimer = null, dropTimer = null, startingCall = false, accessToken = null;
let toastRoom = null;

const $ = (id) => document.getElementById(id);
const ICONS = {
  home: '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M3 10.5 12 3l9 7.5"/><path d="M5 9.5V21h14V9.5"/><path d="M9 21v-6h6v6"/></svg>',
  posts: '<svg viewBox="0 0 24 24" aria-hidden="true"><rect x="3" y="4" width="18" height="16" rx="2"/><path d="M7 8h10M7 12h10M7 16h6"/></svg>',
  mic: '<svg viewBox="0 0 24 24" aria-hidden="true"><rect x="9" y="3" width="6" height="11" rx="3"/><path d="M5 11a7 7 0 0 0 14 0"/><path d="M12 18v3"/></svg>',
  chat: '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M21 12a8 8 0 0 1-8 8H4l2-3a8 8 0 1 1 15-5z"/></svg>',
  phone: '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M5 4h4l2 5-2.5 1.5a11 11 0 0 0 5 5L15 13l5 2v4a2 2 0 0 1-2 2A16 16 0 0 1 3 6a2 2 0 0 1 2-2z"/></svg>',
  users: '<svg viewBox="0 0 24 24" aria-hidden="true"><circle cx="9" cy="8" r="3.5"/><path d="M3 20a6 6 0 0 1 12 0"/><path d="M16 5a3.5 3.5 0 0 1 0 7"/><path d="M17.5 14.5a6 6 0 0 1 3.5 5.5"/></svg>',
  user: '<svg viewBox="0 0 24 24" aria-hidden="true"><circle cx="12" cy="8" r="3.5"/><path d="M5 20a7 7 0 0 1 14 0"/></svg>',
  bell: '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M18 9a6 6 0 1 0-12 0c0 6-2.5 7-2.5 7h17S18 15 18 9z"/><path d="M10 20a2.2 2.2 0 0 0 4 0"/></svg>',
  sun: '<svg viewBox="0 0 24 24" aria-hidden="true"><circle cx="12" cy="12" r="4"/><path d="M12 2v2.5M12 19.5V22M2 12h2.5M19.5 12H22M4.9 4.9l1.8 1.8M17.3 17.3l1.8 1.8M4.9 19.1l1.8-1.8M17.3 6.7l1.8-1.8"/></svg>',
  moon: '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M20 13A8 8 0 1 1 11 4a7 7 0 0 0 9 9z"/></svg>',
  settings: '<svg viewBox="0 0 24 24" aria-hidden="true"><circle cx="12" cy="12" r="3.2"/><path d="M19 12a7 7 0 0 0-.15-1.4l2-1.5-2-3.4-2.3 1a7 7 0 0 0-2.4-1.4L13.7 2h-3.4l-.45 2.6a7 7 0 0 0-2.4 1.4l-2.3-1-2 3.4 2 1.5A7 7 0 0 0 5 12c0 .5.05 1 .15 1.4l-2 1.5 2 3.4 2.3-1a7 7 0 0 0 2.4 1.4l.45 2.6h3.4l.45-2.6a7 7 0 0 0 2.4-1.4l2.3 1 2-3.4-2-1.5c.1-.45.15-.9.15-1.4z"/></svg>',
  shield: '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M12 3l7 3v5c0 5-3.5 8.5-7 10-3.5-1.5-7-5-7-10V6z"/><path d="M9.5 12l2 2 3.5-4"/></svg>',
  share: '<svg viewBox="0 0 24 24" aria-hidden="true"><circle cx="6" cy="12" r="2.5"/><circle cx="18" cy="6" r="2.5"/><circle cx="18" cy="18" r="2.5"/><path d="M8.2 10.8 15.7 7.2M8.2 13.2l7.5 3.6"/></svg>',
  shuffle: '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M3 6h4l10 12h4"/><path d="M17 6l4 4-4 4"/><path d="M3 18h4l2.5-3"/><path d="M13.5 9 17 6"/></svg>',
  headphones: '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M4 14v-2a8 8 0 0 1 16 0v2"/><rect x="3" y="13" width="4" height="7" rx="2"/><rect x="17" y="13" width="4" height="7" rx="2"/></svg>',
  video: '<svg viewBox="0 0 24 24" aria-hidden="true"><rect x="2" y="6" width="13" height="12" rx="2"/><path d="M15 10.5 22 7v10l-7-3.5"/></svg>',
  image: '<svg viewBox="0 0 24 24" aria-hidden="true"><rect x="3" y="4" width="18" height="16" rx="2"/><circle cx="9" cy="10" r="2"/><path d="M4 18l5-5 4 4 3-3 4 4"/></svg>',
  ban: '<svg viewBox="0 0 24 24" aria-hidden="true"><circle cx="12" cy="12" r="9"/><path d="M6 6l12 12"/></svg>',
  flag: '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M5 21V4"/><path d="M5 4h12l-2.5 4L17 12H5"/></svg>',
  plus: '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M12 5v14M5 12h14"/></svg>',
  check: '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M4 12.5 9.5 18 20 6"/></svg>',
  mute: '<svg viewBox="0 0 24 24" aria-hidden="true"><rect x="9" y="3" width="6" height="11" rx="3"/><path d="M5 11a7 7 0 0 0 14 0"/><path d="M12 18v3"/><path d="M3 3l18 18"/></svg>',
  lock: '<svg viewBox="0 0 24 24" aria-hidden="true"><rect x="5" y="11" width="14" height="9" rx="2"/><path d="M8 11V7a4 4 0 0 1 8 0v4"/></svg>',
  edit: '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M4 20h4L19.5 8.5a2.1 2.1 0 0 0-3-3L5 17z"/><path d="M13.5 6.5l3 3"/></svg>',
  sound: '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M4 9v6h4l5 4V5L8 9z"/><path d="M16 9a4.5 4.5 0 0 1 0 6"/></svg>',
  heart: '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M12 20s-7-4.5-9-9a5 5 0 0 1 9-3 5 5 0 0 1 9 3c-2 4.5-9 9-9 9z"/></svg>',
  building: '<svg viewBox="0 0 24 24" aria-hidden="true"><rect x="4" y="3" width="16" height="18" rx="1"/><path d="M9 21v-4h6v4"/><path d="M8 7h2M14 7h2M8 11h2M14 11h2"/></svg>',
  star: '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M12 3l2.7 5.6 6.1.8-4.5 4.2 1.1 6-5.4-2.9-5.4 2.9 1.1-6L3 9.4l6.1-.8z"/></svg>',
  x: '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M6 6l12 12M18 6 6 18"/></svg>',
  back: '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M15 5l-7 7 7 7"/></svg>',
  trash: '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M4 7h16"/><path d="M9 7V4h6v3"/><path d="M6 7l1 13h10l1-13"/></svg>',
  down: '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M12 5v14"/><path d="M6 13l6 6 6-6"/></svg>',
  vibrate: '<svg viewBox="0 0 24 24" aria-hidden="true"><rect x="8" y="3" width="8" height="18" rx="2"/><path d="M4 9v6M20 9v6"/></svg>'
};
const svgIc = (n) => '<span class="ic" aria-hidden="true">' + ICONS[n] + '</span>';
const say = (id, t) => ($(id).textContent = t);

/* تسجيل بصمة الجهاز لكشف الحسابات المتعددة (مرة يوميًا) */
(function(){
  function devId(){
    try{
      var k="devid_v1", v=localStorage.getItem(k);
      if(!v){ v=(window.crypto&&crypto.randomUUID)?crypto.randomUUID():(String(Date.now())+"-"+Math.random().toString(36).slice(2)); localStorage.setItem(k,v); }
      return v;
    }catch(e){ return null; }
  }
  function mark(){
    try{
      var d=devId(); if(!d||typeof me==="undefined"||!me) return;
      var day=new Date().toISOString().slice(0,10), k="devid_sent_"+day;
      if(localStorage.getItem(k)) return;
      sb.rpc("record_device",{p_device:d}).then(function(r){ if(!r.error){ try{localStorage.setItem(k,"1");}catch(e){} } });
    }catch(e){}
  }
  var iv=setInterval(function(){ try{ if(typeof me!=="undefined"&&me){ clearInterval(iv); mark(); } }catch(e){} },1000);
})();

// ---------- فلترة الكلام وأرقام الهاتف ----------
function msgFilterReason(t) {
  if (!t) return null;
  var b = String(t).replace(/[\u0660-\u0669\u06F0-\u06F9]/g, function (c) { return String("\u0660\u0661\u0662\u0663\u0664\u0665\u0666\u0667\u0668\u0669\u06F0\u06F1\u06F2\u06F3\u06F4\u06F5\u06F6\u06F7\u06F8\u06F9".indexOf(c) % 10); });
  b = b.replace(/[0-9]{4}[-/.][0-9]{1,2}[-/.][0-9]{1,2}/g, " ");
  if (/(^|[^0-9])\+?[0-9][0-9 .\-]{6,15}[0-9]([^0-9]|$)/.test(b)) return "phone";
  if (/[0-9]{9,}/.test(b.replace(/[^0-9]/g, ""))) return "phone";
  if (/(^|[^\u0621-\u064Aa-z])(\u0643+\u0633+|\u0637+\u064A+\u0632+|\u0632+\u0628+|\u0646+\u064A+\u0643+|\u0646\u064A\u0627\u0643|\u0634\u0631\u0645\u0648\u0637|\u0634\u0631\u0645\u0648\u0637\u0629|\u0639\u0631\u0635|\u0639+\u0631+\u0635+|\u062E\u0648\u0644|\u0642\u062D\u0628\u0629|\u0639\u0627\u0647\u0631|\u0645\u062A\u0646\u0627\u0643|\u0633\u0643\u0633|\u062E\u0631\u0627)([^\u0621-\u064Aa-z]|$)/i.test(b)) return "word";
  return null;
}
function msgFilterText(r) {
  return r === "phone" ? "لا يُسمح بمشاركة أرقام الهاتف في المحادثات." : "لا يُسمح باستخدام هذا اللفظ في المحادثات.";
}
