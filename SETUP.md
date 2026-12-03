# تواصل (Tawasol) - Setup guide

## What this is
Arabic RTL social app (PWA): voice/video calls, DMs, posts, albums, follows, voice rooms with seats and moderators, notifications, admin dashboard, moderation (block/report/suspend). Frontend is static HTML/JS; backend is Supabase (Postgres + Auth + Realtime + Storage + one Edge Function); calls/rooms use Agora RTC.
Test credits are virtual only. There is NO payment, recharge or withdrawal code.

## 1. Supabase
1. Create a project. Put its URL and anon key in `config.js`.
2. SQL Editor: run `schema.sql` top to bottom.
3. Auth: enable email/password. Google sign-in stays hidden until configured.
4. Storage buckets `post-images` and `album-photos` are created by the schema (public, 5MB, per-user folder policies).
5. Make yourself admin: `update profiles set role='admin' where id='<your user id>';`

## 2. Agora (voice/video)
1. Create an Agora project with an App Certificate.
2. Edge Function `agora-token` (verify_jwt off; it checks the user's session itself). Secrets: `AGORA_APP_ID`, `AGORA_APP_CERTIFICATE`.
3. It issues tokens for 1:1 calls (caller/callee only) and for `room-<roomId>` channels (existing, enabled rooms).
4. Put the Agora App ID in `config.js`.

## 3. Hosting
Any static host (GitHub Pages works). Files: `index.html`, `login.html`, `app.html`, `config.js`, `manifest.json`, `sw.js`, icons. The service worker caches pages: bump the version query when you update.

## 4. Feature switches (app_settings, admin dashboard)
`calls_enabled`, `dm_enabled`, `follows_enabled`, `posts_enabled`, `rooms_enabled`, `rooms_paid_enabled` (off by default; room entry price in virtual test coins only).

## 5. Security notes
- Block, suspension, rate limits, content filter, room passwords (bcrypt, checked server-side), room bans and moderator actions are enforced in the database, not the client.
- Room chat is readable only by joined members; `rooms.password_hash` is not readable by clients (use `has_password`).
- Public buckets: image URLs are guessable only by path, but anyone with a URL can view the image.

## 6. Before store release
Add privacy policy and terms, account deletion (exists in the app), age confirmation (exists), and keep the report/block flows visible. Payments are intentionally not included.
