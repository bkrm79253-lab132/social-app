# تواصل (Tawasol) - Setup guide

## What this is
Arabic RTL social app (PWA): voice/video calls, DMs with quoted replies, posts, albums, follows, voice rooms with seats and moderators, gifts and room support, supporter/host levels, agencies, online tab and greeting cards, notifications, admin dashboard, moderation (block/report/suspend). Frontend is static HTML/JS; backend is Supabase (Postgres + Auth + Realtime + Storage + one Edge Function); calls/rooms use Agora RTC.
Test credits are virtual only. There is NO payment, recharge or withdrawal code.

This package contains no live keys, no real users and no real data. You create your own accounts and keys.

## Files
- `database/schema-complete.sql`: the full database structure (tables, keys, indexes, functions, triggers, row level security, permissions, realtime, storage buckets). No data.
- `database/seed-config.sql`: starting settings (feature switches, gifts, greeting cards, level names and thresholds, themes).
- `database/demo-data.sql`: optional fictional demo accounts, rooms, messages, posts. You must set a demo password inside the file before running it.
- `supabase/functions/agora-token/index.ts`: the Edge Function that issues call tokens. It reads your secrets from environment variables; none are in the file.

## 1. Supabase
1. Create a new, empty Supabase project. Put its URL and anon key in `config.js`. Never put the service role key in any file.
2. SQL Editor: paste `database/schema-complete.sql` and run it once, on the empty project.
3. Run `database/seed-config.sql`.
4. Optional demo data: open `database/demo-data.sql`, change the demo password in the `v_pw` line, then run it. It creates six fictional accounts (demo.*@example.com).
5. Auth: enable email/password. Google sign-in stays hidden until configured.
6. Storage buckets `post-images`, `album-photos` and `dm-media` are created by the schema.
7. Create your admin account: sign up in the app, then run `update profiles set role='admin' where id='<your user id>';`

## 2. Agora (voice/video)
1. Create an Agora project with an App Certificate.
2. Deploy `supabase/functions/agora-token/index.ts` as an Edge Function named `agora-token` with verify_jwt off (it checks the user's session itself). Set the secrets `AGORA_APP_ID` and `AGORA_APP_CERTIFICATE` in Supabase.
3. It issues tokens for 1:1 calls (caller/callee only) and for `room-<roomId>` channels (existing, enabled rooms).
4. Put the Agora App ID in `config.js`.

## 3. Hosting
Any static host (GitHub Pages works). Upload the whole project: `index.html`, `login.html`, `app.html`, `config.js`, `manifest.json`, `sw.js`, `privacy.html`, `terms.html`, and the folders `css/` and `js/` (the app code). `config.example.js` is a template for `config.js`. See `README.md` for the code map and where to change colors, texts, gifts and levels. App icons (`icon-192.png`, `icon-512.png`) are not in the package yet: add your own to the root before publishing to a store. The service worker caches pages: bump the version query when you update.

## 4. Feature switches (app_settings, admin dashboard)
`calls_enabled`, `dm_enabled`, `follows_enabled`, `posts_enabled`, `rooms_enabled`, `rooms_paid_enabled` (off by default; room entry price in virtual test coins only). Level gates: `gate_voice_call`, `gate_video_call`, `gate_voice_msg`, `gate_photo` (0 = open to everyone).

## 5. Security notes
- Block, suspension, rate limits, content filter, room passwords (bcrypt, checked server-side), room bans and moderator actions are enforced in the database, not the client.
- Room chat is readable only by joined members; `rooms.password_hash` is not readable by clients (use `has_password`).
- Public buckets: image URLs are guessable only by path, but anyone with a URL can view the image.

## 6. Before store release
Add privacy policy and terms, account deletion (exists in the app), age confirmation (exists), and keep the report/block flows visible. Payments are intentionally not included.

## 7. Not tested in the build environment
Real two-device calls, live voice in rooms, per-minute call charging with real audio, and push notifications were not tested. Test them after setup.
