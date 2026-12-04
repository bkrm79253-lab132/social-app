# تواصل (Tawasol)

تطبيق تواصل اجتماعي بالعربي (من اليمين للشمال): مكالمات صوت وفيديو، رسايل، منشورات، غرف صوتية، هدايا، مستويات، وكالات، ولوحة إدارة.
Arabic RTL social app (PWA). Static HTML/CSS/JS front end + Supabase (database, auth, realtime, storage) + Agora (calls).

To install it on your own accounts, read **SETUP.md** first. This file is the code map.

## Folder map

```
index.html            Login / sign-up page (first page users see)
login.html            Sign-in landing page (magic links / auth redirects)
app.html              The app itself: all screens (HTML only, no code inside)
config.js             YOUR keys: Supabase URL, anon key, Agora App ID (see config.example.js)
config.example.js     Same file with placeholders
sw.js, manifest.json  PWA files (install on phone)
privacy.html, terms.html   Legal pages
showcase.html         Sales page for the buyer (not part of the app)
css/app.css           All styles. Colors = variables at the top (:root)
js/01 ... js/12       All app code, split by feature. Loaded in number order from app.html
database/             schema-complete.sql, seed-config.sql, demo-data.sql
supabase/functions/agora-token/index.ts   Edge Function that issues call tokens
```

## The JavaScript files (js/)

| File | What is inside |
| --- | --- |
| 01-core.js | Global state, icons, `$()` and `say()` helpers |
| 02-shell-and-lists.js | Themes, `showView()`, `init()`, chat list, follows, reports, admin lists, balance |
| 03-posts-albums.js | Posts feed, comments, photo albums |
| 04-likes-search-notifications.js | Likes, user search, notifications |
| 05-voice-rooms.js | Voice rooms: seats, moderators, room chat, speaking indicator |
| 06-profile-levels.js | Profile page, supporter/host levels and name badges, admin levels editor |
| 07-permissions-agencies-admin.js | Mic/camera permission dialogs, agency and host centers, admin agency and rooms panels |
| 08-people-match-calls.js | Online people, random match, 1:1 calls |
| 09-messages-presence.js | Messages, last seen, online tab, greeting cards, quoted reply |
| 10-gifts-media-chat.js | Gifts, level gates, photos and voice messages, sending messages |
| 11-dialogs-settings-boot.js | In-app dialogs, edit profile, sounds, notification and theme settings, app start |
| 12-i18n-and-extras.js | Interface languages (ar/en/fr/tr/es) and small extras |

All files share one global scope, so keep the load order in `app.html`.

## Where do I change...

| I want to change | Where |
| --- | --- |
| Colors and fonts | `css/app.css`, the `:root` block at the top. Extra color themes: Admin panel, section «الثيمات» (table `themes`) |
| A text on screen | `app.html` (the Arabic text), then the same text in the dictionary in `js/12-i18n-and-extras.js` so the other languages match |
| Gift names, icons and prices | Admin panel, section «الهدايا» (table `gift_catalog`). Starting list: `database/seed-config.sql` |
| Greeting cards | Admin panel, section «تحيات جاهزة» (one list for boys, one for girls) |
| Levels (names, thresholds, badges) | Admin panel, section «المستويات (الداعمين والمضيفين)» (table `levels`). Code: `js/06-profile-levels.js` |
| Which level unlocks voice call, video call, voice message, photo | Admin panel, section «قفل الميزات بالمستوى» (`app_settings` keys `gate_*`). 0 = open to everyone |
| Feature switches (calls, DMs, posts, rooms) | Admin panel, section «الميزات» (`app_settings`) |
| Call prices per minute (voice 50, video 100, virtual coins) | In the database functions in `database/schema-complete.sql` (search `v_rate`). Edit and re-run that function |
| Welcome announcement | Admin panel, section «إعلان عام» |
| Your Supabase and Agora keys | `config.js` and the Edge Function secrets (never put the Agora certificate in a file) |

## Rules to keep when you edit

- Credits are virtual test credits only. There is no payment, recharge or withdrawal code.
- Wording is gendered: feminine for a girl, masculine for a boy.
- Every button needs a real `<button>` and an Arabic `aria-label` (the app is used with TalkBack).
- Text changes need both the markup and the dictionary in `js/12-i18n-and-extras.js`.
