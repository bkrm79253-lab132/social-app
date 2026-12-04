-- =====================================================================
-- تواصل (Tawasol) - الهيكل الكامل لقاعدة البيانات
-- Complete database structure export (no data, no users, no keys).
--
-- كيفية التشغيل: في مشروع Supabase جديد وفاضي، افتح SQL Editor والصق الملف
-- كله مرة واحدة واضغط Run. شغّله مرة واحدة بس على مشروع فاضي.
-- بعده شغّل seed-config.sql (إعدادات البداية)، وبعدين demo-data.sql لو عايز بيانات تجريبية.
--
-- Generated from the live catalog on 2026-12-04. Objects: 32 tables, 102 functions,
-- 44 public policies, 5 storage policies, 3 storage buckets, 12 triggers.
-- =====================================================================
set check_function_bodies = off;
create extension if not exists "uuid-ossp";
create extension if not exists pgcrypto;

-- 1. sequences
create sequence if not exists public.greetings_id_seq;
create sequence if not exists public.profiles_user_code_seq start with 100001;

-- 2. tables
create table if not exists public.agencies (id uuid not null default gen_random_uuid(),
  name text not null,
  created_at timestamp with time zone not null default now(),
  suspended boolean not null default false,
  kind text not null default 'hosting'::text,
  agent_id uuid,
  details text not null default ''::text,
  code text);
create table if not exists public.album_photos (id uuid not null default gen_random_uuid(),
  owner uuid not null,
  path text not null,
  caption text not null default ''::text,
  hidden boolean not null default false,
  created_at timestamp with time zone not null default now());
create table if not exists public.app_settings (key text not null,
  value text not null default ''::text);
create table if not exists public.balances (user_id uuid not null,
  credits integer not null default 10000,
  updated_at timestamp with time zone not null default now());
create table if not exists public.blocks (blocker uuid not null,
  blocked uuid not null,
  created_at timestamp with time zone not null default now());
create table if not exists public.calls (id uuid not null default gen_random_uuid(),
  caller uuid not null,
  callee uuid not null,
  channel text not null default 'test-room'::text,
  started_at timestamp with time zone not null default now(),
  ended_at timestamp with time zone,
  seconds integer,
  charged integer not null default 0,
  mode text not null default 'voice'::text,
  last_beat timestamp with time zone not null default now());
create table if not exists public.comments (id uuid not null default gen_random_uuid(),
  post_id uuid not null,
  author uuid not null,
  body text not null,
  hidden boolean not null default false,
  created_at timestamp with time zone not null default now());
create table if not exists public.conversation_hides (user_id uuid not null,
  room text not null,
  hidden_at timestamp with time zone not null default now());
create table if not exists public.dm_reads (user_id uuid not null,
  room text not null,
  last_read_at timestamp with time zone not null default now());
create table if not exists public.follows (follower uuid not null,
  followed uuid not null,
  created_at timestamp with time zone not null default now());
create table if not exists public.gift_catalog (id text not null,
  name_ar text not null,
  icon text not null,
  price integer not null,
  sort integer not null default 100,
  active boolean not null default true);
create table if not exists public.gifts (id bigint generated always as identity not null,
  sender uuid not null,
  receiver uuid not null,
  gift_name text not null,
  cost integer not null,
  room_id uuid,
  created_at timestamp with time zone default now());
create table if not exists public.greetings (id bigint not null default nextval('greetings_id_seq'::regclass),
  text_ar text not null,
  sort integer not null default 100,
  active boolean not null default true,
  gender text not null default 'm'::text);
create table if not exists public.levels (id uuid not null default gen_random_uuid(),
  kind text not null,
  name text not null,
  badge text not null default '⭐'::text,
  color text not null default '#c9a227'::text,
  rank integer not null default 1,
  metric text,
  threshold integer not null default 0,
  perk_frame boolean not null default false,
  perk_highlight boolean not null default false,
  created_at timestamp with time zone not null default now());
create table if not exists public.match_queue (user_id uuid not null,
  mode text not null,
  state text not null default 'waiting'::text,
  matched_call uuid,
  matched_partner uuid,
  updated_at timestamp with time zone not null default now());
create table if not exists public.messages (id bigint generated always as identity not null,
  room text not null default 'lobby'::text,
  sender uuid not null default auth.uid(),
  sender_name text,
  body text not null,
  created_at timestamp with time zone not null default now(),
  reply_to bigint,
  reply_body text,
  reply_name text);
create table if not exists public.notifications (id bigint generated always as identity not null,
  user_id uuid not null,
  kind text not null,
  body text not null,
  read boolean not null default false,
  created_at timestamp with time zone not null default now(),
  room uuid,
  from_id uuid);
create table if not exists public.post_likes (post_id uuid not null,
  user_id uuid not null,
  created_at timestamp with time zone not null default now());
create table if not exists public.posts (id uuid not null default gen_random_uuid(),
  author uuid not null,
  body text not null default ''::text,
  image_path text,
  hidden boolean not null default false,
  created_at timestamp with time zone not null default now());
create table if not exists public.profiles (id uuid not null,
  display_name text,
  created_at timestamp with time zone not null default now(),
  gender text,
  height integer,
  weight integer,
  region text,
  avatar text default '🙂'::text,
  dnd boolean not null default false,
  role text not null default 'user'::text,
  is_adult_confirmed boolean not null default false,
  suspended boolean not null default false,
  agency_id uuid,
  user_code bigint not null default nextval('profiles_user_code_seq'::regclass),
  supporter_points integer not null default 0,
  bio text,
  age integer,
  app_themes jsonb,
  hide_last_seen boolean not null default false);
create table if not exists public.reports (id bigint generated always as identity not null,
  reporter uuid not null,
  reported uuid not null,
  reason text,
  created_at timestamp with time zone not null default now(),
  status text not null default 'pending'::text,
  content_type text,
  content_id text);
create table if not exists public.room_bans (room_id uuid not null,
  user_id uuid not null,
  banned_by uuid,
  created_at timestamp with time zone not null default now(),
  until timestamp with time zone,
  kind text not null default 'kick'::text);
create table if not exists public.room_members (room_id uuid not null,
  user_id uuid not null,
  joined_at timestamp with time zone not null default now());
create table if not exists public.room_mods (room_id uuid not null,
  user_id uuid not null,
  granted_by uuid,
  created_at timestamp with time zone not null default now());
create table if not exists public.room_seats (room_id uuid not null,
  seat integer not null,
  user_id uuid not null,
  muted boolean not null default false,
  created_at timestamp with time zone not null default now(),
  mute_until timestamp with time zone);
create table if not exists public.room_state (room_id uuid not null,
  chat_locked_until timestamp with time zone,
  mic_locked_until timestamp with time zone,
  set_by uuid,
  updated_at timestamp with time zone not null default now());
create table if not exists public.room_time (user_id uuid not null,
  minutes integer not null default 0);
create table if not exists public.rooms (id uuid not null default gen_random_uuid(),
  name text not null,
  seats integer not null default 8,
  enabled boolean not null default true,
  created_at timestamp with time zone not null default now(),
  info text not null default ''::text,
  entry_price integer not null default 0,
  password_hash text,
  owner uuid,
  has_password boolean generated always as ((password_hash IS NOT NULL)) stored,
  image text,
  support bigint not null default 0);
create table if not exists public.seat_locks (room_id uuid not null,
  seat integer not null,
  kind text not null,
  password text,
  level integer);
create table if not exists public.themes (id text not null,
  name_ar text not null,
  vars jsonb not null,
  sort integer not null default 100,
  active boolean not null default true);
create table if not exists public.user_level_overrides (user_id uuid not null,
  kind text not null,
  level_id uuid,
  blocked boolean not null default false);
create table if not exists public.user_presence (user_id uuid not null,
  last_seen timestamp with time zone not null default now());
alter sequence public.greetings_id_seq owned by public.greetings.id;
alter sequence public.profiles_user_code_seq owned by public.profiles.user_code;

-- 3. constraints (keys, checks, then foreign keys)
alter table public.agencies add constraint agencies_pkey PRIMARY KEY (id);
alter table public.album_photos add constraint album_photos_pkey PRIMARY KEY (id);
alter table public.app_settings add constraint app_settings_pkey PRIMARY KEY (key);
alter table public.balances add constraint balances_pkey PRIMARY KEY (user_id);
alter table public.blocks add constraint blocks_pkey PRIMARY KEY (blocker, blocked);
alter table public.calls add constraint calls_pkey PRIMARY KEY (id);
alter table public.comments add constraint comments_pkey PRIMARY KEY (id);
alter table public.conversation_hides add constraint conversation_hides_pkey PRIMARY KEY (user_id, room);
alter table public.dm_reads add constraint dm_reads_pkey PRIMARY KEY (user_id, room);
alter table public.follows add constraint follows_pkey PRIMARY KEY (follower, followed);
alter table public.gift_catalog add constraint gift_catalog_pkey PRIMARY KEY (id);
alter table public.gifts add constraint gifts_pkey PRIMARY KEY (id);
alter table public.greetings add constraint greetings_pkey PRIMARY KEY (id);
alter table public.levels add constraint levels_pkey PRIMARY KEY (id);
alter table public.match_queue add constraint match_queue_pkey PRIMARY KEY (user_id);
alter table public.messages add constraint messages_pkey PRIMARY KEY (id);
alter table public.notifications add constraint notifications_pkey PRIMARY KEY (id);
alter table public.post_likes add constraint post_likes_pkey PRIMARY KEY (post_id, user_id);
alter table public.posts add constraint posts_pkey PRIMARY KEY (id);
alter table public.profiles add constraint profiles_pkey PRIMARY KEY (id);
alter table public.reports add constraint reports_pkey PRIMARY KEY (id);
alter table public.room_bans add constraint room_bans_pkey PRIMARY KEY (room_id, user_id);
alter table public.room_members add constraint room_members_pkey PRIMARY KEY (room_id, user_id);
alter table public.room_mods add constraint room_mods_pkey PRIMARY KEY (room_id, user_id);
alter table public.room_seats add constraint room_seats_pkey PRIMARY KEY (room_id, seat);
alter table public.room_state add constraint room_state_pkey PRIMARY KEY (room_id);
alter table public.room_time add constraint room_time_pkey PRIMARY KEY (user_id);
alter table public.rooms add constraint rooms_pkey PRIMARY KEY (id);
alter table public.seat_locks add constraint seat_locks_pkey PRIMARY KEY (room_id, seat);
alter table public.themes add constraint themes_pkey PRIMARY KEY (id);
alter table public.user_level_overrides add constraint user_level_overrides_pkey PRIMARY KEY (user_id, kind);
alter table public.user_presence add constraint user_presence_pkey PRIMARY KEY (user_id);
alter table public.agencies add constraint agencies_name_key UNIQUE (name);
alter table public.agencies add constraint agencies_kind_check CHECK ((kind = ANY (-- =====================================================================
-- تواصل (Tawasol) - الهيكل الكامل لقاعدة البيانات
-- Complete database structure export (no data, no users, no keys).
--
-- كيفية التشغيل: في مشروع Supabase جديد وفاضي، افتح SQL Editor والصق الملف
-- كله مرة واحدة واضغط Run. شغّله مرة واحدة بس على مشروع فاضي.
-- بعده شغّل seed-config.sql (إعدادات البداية)، وبعدين demo-data.sql لو عايز بيانات تجريبية.
--
-- Generated from the live catalog on 2026-12-04. Objects: 32 tables, 102 functions,
-- 44 public policies, 5 storage policies, 3 storage buckets, 12 triggers.
-- =====================================================================
set check_function_bodies = off;
create extension if not exists "uuid-ossp";
create extension if not exists pgcrypto;

-- 1. sequences
create sequence if not exists public.greetings_id_seq;
create sequence if not exists public.profiles_user_code_seq start with 100001;

-- 2. tables
create table if not exists public.agencies (id uuid not null default gen_random_uuid(),
  name text not null,
  created_at timestamp with time zone not null default now(),
  suspended boolean not null default false,
  kind text not null default 'hosting'::text,
  agent_id uuid,
  details text not null default ''::text,
  code text);
create table if not exists public.album_photos (id uuid not null default gen_random_uuid(),
  owner uuid not null,
  path text not null,
  caption text not null default ''::text,
  hidden boolean not null default false,
  created_at timestamp with time zone not null default now());
create table if not exists public.app_settings (key text not null,
  value text not null default ''::text);
create table if not exists public.balances (user_id uuid not null,
  credits integer not null default 10000,
  updated_at timestamp with time zone not null default now());
create table if not exists public.blocks (blocker uuid not null,
  blocked uuid not null,
  created_at timestamp with time zone not null default now());
create table if not exists public.calls (id uuid not null default gen_random_uuid(),
  caller uuid not null,
  callee uuid not null,
  channel text not null default 'test-room'::text,
  started_at timestamp with time zone not null default now(),
  ended_at timestamp with time zone,
  seconds integer,
  charged integer not null default 0,
  mode text not null default 'voice'::text,
  last_beat timestamp with time zone not null default now());
create table if not exists public.comments (id uuid not null default gen_random_uuid(),
  post_id uuid not null,
  author uuid not null,
  body text not null,
  hidden boolean not null default false,
  created_at timestamp with time zone not null default now());
create table if not exists public.conversation_hides (user_id uuid not null,
  room text not null,
  hidden_at timestamp with time zone not null default now());
create table if not exists public.dm_reads (user_id uuid not null,
  room text not null,
  last_read_at timestamp with time zone not null default now());
create table if not exists public.follows (follower uuid not null,
  followed uuid not null,
  created_at timestamp with time zone not null default now());
create table if not exists public.gift_catalog (id text not null,
  name_ar text not null,
  icon text not null,
  price integer not null,
  sort integer not null default 100,
  active boolean not null default true);
create table if not exists public.gifts (id bigint generated always as identity not null,
  sender uuid not null,
  receiver uuid not null,
  gift_name text not null,
  cost integer not null,
  room_id uuid,
  created_at timestamp with time zone default now());
create table if not exists public.greetings (id bigint not null default nextval('greetings_id_seq'::regclass),
  text_ar text not null,
  sort integer not null default 100,
  active boolean not null default true,
  gender text not null default 'm'::text);
create table if not exists public.levels (id uuid not null default gen_random_uuid(),
  kind text not null,
  name text not null,
  badge text not null default '⭐'::text,
  color text not null default '#c9a227'::text,
  rank integer not null default 1,
  metric text,
  threshold integer not null default 0,
  perk_frame boolean not null default false,
  perk_highlight boolean not null default false,
  created_at timestamp with time zone not null default now());
create table if not exists public.match_queue (user_id uuid not null,
  mode text not null,
  state text not null default 'waiting'::text,
  matched_call uuid,
  matched_partner uuid,
  updated_at timestamp with time zone not null default now());
create table if not exists public.messages (id bigint generated always as identity not null,
  room text not null default 'lobby'::text,
  sender uuid not null default auth.uid(),
  sender_name text,
  body text not null,
  created_at timestamp with time zone not null default now(),
  reply_to bigint,
  reply_body text,
  reply_name text);
create table if not exists public.notifications (id bigint generated always as identity not null,
  user_id uuid not null,
  kind text not null,
  body text not null,
  read boolean not null default false,
  created_at timestamp with time zone not null default now(),
  room uuid,
  from_id uuid);
create table if not exists public.post_likes (post_id uuid not null,
  user_id uuid not null,
  created_at timestamp with time zone not null default now());
create table if not exists public.posts (id uuid not null default gen_random_uuid(),
  author uuid not null,
  body text not null default ''::text,
  image_path text,
  hidden boolean not null default false,
  created_at timestamp with time zone not null default now());
create table if not exists public.profiles (id uuid not null,
  display_name text,
  created_at timestamp with time zone not null default now(),
  gender text,
  height integer,
  weight integer,
  region text,
  avatar text default '🙂'::text,
  dnd boolean not null default false,
  role text not null default 'user'::text,
  is_adult_confirmed boolean not null default false,
  suspended boolean not null default false,
  agency_id uuid,
  user_code bigint not null default nextval('profiles_user_code_seq'::regclass),
  supporter_points integer not null default 0,
  bio text,
  age integer,
  app_themes jsonb,
  hide_last_seen boolean not null default false);
create table if not exists public.reports (id bigint generated always as identity not null,
  reporter uuid not null,
  reported uuid not null,
  reason text,
  created_at timestamp with time zone not null default now(),
  status text not null default 'pending'::text,
  content_type text,
  content_id text);
create table if not exists public.room_bans (room_id uuid not null,
  user_id uuid not null,
  banned_by uuid,
  created_at timestamp with time zone not null default now(),
  until timestamp with time zone,
  kind text not null default 'kick'::text);
create table if not exists public.room_members (room_id uuid not null,
  user_id uuid not null,
  joined_at timestamp with time zone not null default now());
create table if not exists public.room_mods (room_id uuid not null,
  user_id uuid not null,
  granted_by uuid,
  created_at timestamp with time zone not null default now());
create table if not exists public.room_seats (room_id uuid not null,
  seat integer not null,
  user_id uuid not null,
  muted boolean not null default false,
  created_at timestamp with time zone not null default now(),
  mute_until timestamp with time zone);
create table if not exists public.room_state (room_id uuid not null,
  chat_locked_until timestamp with time zone,
  mic_locked_until timestamp with time zone,
  set_by uuid,
  updated_at timestamp with time zone not null default now());
create table if not exists public.room_time (user_id uuid not null,
  minutes integer not null default 0);
create table if not exists public.rooms (id uuid not null default gen_random_uuid(),
  name text not null,
  seats integer not null default 8,
  enabled boolean not null default true,
  created_at timestamp with time zone not null default now(),
  info text not null default ''::text,
  entry_price integer not null default 0,
  password_hash text,
  owner uuid,
  has_password boolean generated always as ((password_hash IS NOT NULL)) stored,
  image text,
  support bigint not null default 0);
create table if not exists public.seat_locks (room_id uuid not null,
  seat integer not null,
  kind text not null,
  password text,
  level integer);
create table if not exists public.themes (id text not null,
  name_ar text not null,
  vars jsonb not null,
  sort integer not null default 100,
  active boolean not null default true);
create table if not exists public.user_level_overrides (user_id uuid not null,
  kind text not null,
  level_id uuid,
  blocked boolean not null default false);
create table if not exists public.user_presence (user_id uuid not null,
  last_seen timestamp with time zone not null default now());
alter sequence public.greetings_id_seq owned by public.greetings.id;
alter sequence public.profiles_user_code_seq owned by public.profiles.user_code;

-- 3. constraints (keys, checks, then foreign keys)
alter table public.agencies add constraint agencies_pkey PRIMARY KEY (id);
alter table public.album_photos add constraint album_photos_pkey PRIMARY KEY (id);
alter table public.app_settings add constraint app_settings_pkey PRIMARY KEY (key);
alter table public.balances add constraint balances_pkey PRIMARY KEY (user_id);
alter table public.blocks add constraint blocks_pkey PRIMARY KEY (blocker, blocked);
alter table public.calls add constraint calls_pkey PRIMARY KEY (id);
alter table public.comments add constraint comments_pkey PRIMARY KEY (id);
alter table public.conversation_hides add constraint conversation_hides_pkey PRIMARY KEY (user_id, room);
alter table public.dm_reads add constraint dm_reads_pkey PRIMARY KEY (user_id, room);
alter table public.follows add constraint follows_pkey PRIMARY KEY (follower, followed);
alter table public.gift_catalog add constraint gift_catalog_pkey PRIMARY KEY (id);
alter table public.gifts add constraint gifts_pkey PRIMARY KEY (id);
alter table public.greetings add constraint greetings_pkey PRIMARY KEY (id);
alter table public.levels add constraint levels_pkey PRIMARY KEY (id);
alter table public.match_queue add constraint match_queue_pkey PRIMARY KEY (user_id);
alter table public.messages add constraint messages_pkey PRIMARY KEY (id);
alter table public.notifications add constraint notifications_pkey PRIMARY KEY (id);
alter table public.post_likes add constraint post_likes_pkey PRIMARY KEY (post_id, user_id);
alter table public.posts add constraint posts_pkey PRIMARY KEY (id);
alter table public.profiles add constraint profiles_pkey PRIMARY KEY (id);
alter table public.reports add constraint reports_pkey PRIMARY KEY (id);
alter table public.room_bans add constraint room_bans_pkey PRIMARY KEY (room_id, user_id);
alter table public.room_members add constraint room_members_pkey PRIMARY KEY (room_id, user_id);
alter table public.room_mods add constraint room_mods_pkey PRIMARY KEY (room_id, user_id);
alter table public.room_seats add constraint room_seats_pkey PRIMARY KEY (room_id, seat);
alter table public.room_state add constraint room_state_pkey PRIMARY KEY (room_id);
alter table public.room_time add constraint room_time_pkey PRIMARY KEY (user_id);
alter table public.rooms add constraint rooms_pkey PRIMARY KEY (id);
alter table public.seat_locks add constraint seat_locks_pkey PRIMARY KEY (room_id, seat);
alter table public.themes add constraint themes_pkey PRIMARY KEY (id);
alter table public.user_level_overrides add constraint user_level_overrides_pkey PRIMARY KEY (user_id, kind);
alter table public.user_presence add constraint user_presence_pkey PRIMARY KEY (user_id);
alter table public.agencies add constraint agencies_name_key UNIQUE (name);
alter table public.agencies add constraint agencies_kind_check CHECK ((kind = ANY (-- =====================================================================
-- تواصل (Tawasol) - الهيكل الكامل لقاعدة البيانات
-- Complete database structure export (no data, no users, no keys).
--
-- كيفية التشغيل: في مشروع Supabase جديد وفاضي، افتح SQL Editor والصق الملف
-- كله مرة واحدة واضغط Run. شغّله مرة واحدة بس على مشروع فاضي.
-- بعده شغّل seed-config.sql (إعدادات البداية)، وبعدين demo-data.sql لو عايز بيانات تجريبية.
--
-- Generated from the live catalog on 2026-12-04. Objects: 32 tables, 102 functions,
-- 44 public policies, 5 storage policies, 3 storage buckets, 12 triggers.
-- =====================================================================
set check_function_bodies = off;
create extension if not exists "uuid-ossp";
create extension if not exists pgcrypto;

-- 1. sequences
create sequence if not exists public.greetings_id_seq;
create sequence if not exists public.profiles_user_code_seq start with 100001;

-- 2. tables
create table if not exists public.agencies (id uuid not null default gen_random_uuid(),
  name text not null,
  created_at timestamp with time zone not null default now(),
  suspended boolean not null default false,
  kind text not null default 'hosting'::text,
  agent_id uuid,
  details text not null default ''::text,
  code text);
create table if not exists public.album_photos (id uuid not null default gen_random_uuid(),
  owner uuid not null,
  path text not null,
  caption text not null default ''::text,
  hidden boolean not null default false,
  created_at timestamp with time zone not null default now());
create table if not exists public.app_settings (key text not null,
  value text not null default ''::text);
create table if not exists public.balances (user_id uuid not null,
  credits integer not null default 10000,
  updated_at timestamp with time zone not null default now());
create table if not exists public.blocks (blocker uuid not null,
  blocked uuid not null,
  created_at timestamp with time zone not null default now());
create table if not exists public.calls (id uuid not null default gen_random_uuid(),
  caller uuid not null,
  callee uuid not null,
  channel text not null default 'test-room'::text,
  started_at timestamp with time zone not null default now(),
  ended_at timestamp with time zone,
  seconds integer,
  charged integer not null default 0,
  mode text not null default 'voice'::text,
  last_beat timestamp with time zone not null default now());
create table if not exists public.comments (id uuid not null default gen_random_uuid(),
  post_id uuid not null,
  author uuid not null,
  body text not null,
  hidden boolean not null default false,
  created_at timestamp with time zone not null default now());
create table if not exists public.conversation_hides (user_id uuid not null,
  room text not null,
  hidden_at timestamp with time zone not null default now());
create table if not exists public.dm_reads (user_id uuid not null,
  room text not null,
  last_read_at timestamp with time zone not null default now());
create table if not exists public.follows (follower uuid not null,
  followed uuid not null,
  created_at timestamp with time zone not null default now());
create table if not exists public.gift_catalog (id text not null,
  name_ar text not null,
  icon text not null,
  price integer not null,
  sort integer not null default 100,
  active boolean not null default true);
create table if not exists public.gifts (id bigint generated always as identity not null,
  sender uuid not null,
  receiver uuid not null,
  gift_name text not null,
  cost integer not null,
  room_id uuid,
  created_at timestamp with time zone default now());
create table if not exists public.greetings (id bigint not null default nextval('greetings_id_seq'::regclass),
  text_ar text not null,
  sort integer not null default 100,
  active boolean not null default true,
  gender text not null default 'm'::text);
create table if not exists public.levels (id uuid not null default gen_random_uuid(),
  kind text not null,
  name text not null,
  badge text not null default '⭐'::text,
  color text not null default '#c9a227'::text,
  rank integer not null default 1,
  metric text,
  threshold integer not null default 0,
  perk_frame boolean not null default false,
  perk_highlight boolean not null default false,
  created_at timestamp with time zone not null default now());
create table if not exists public.match_queue (user_id uuid not null,
  mode text not null,
  state text not null default 'waiting'::text,
  matched_call uuid,
  matched_partner uuid,
  updated_at timestamp with time zone not null default now());
create table if not exists public.messages (id bigint generated always as identity not null,
  room text not null default 'lobby'::text,
  sender uuid not null default auth.uid(),
  sender_name text,
  body text not null,
  created_at timestamp with time zone not null default now(),
  reply_to bigint,
  reply_body text,
  reply_name text);
create table if not exists public.notifications (id bigint generated always as identity not null,
  user_id uuid not null,
  kind text not null,
  body text not null,
  read boolean not null default false,
  created_at timestamp with time zone not null default now(),
  room uuid,
  from_id uuid);
create table if not exists public.post_likes (post_id uuid not null,
  user_id uuid not null,
  created_at timestamp with time zone not null default now());
create table if not exists public.posts (id uuid not null default gen_random_uuid(),
  author uuid not null,
  body text not null default ''::text,
  image_path text,
  hidden boolean not null default false,
  created_at timestamp with time zone not null default now());
create table if not exists public.profiles (id uuid not null,
  display_name text,
  created_at timestamp with time zone not null default now(),
  gender text,
  height integer,
  weight integer,
  region text,
  avatar text default '🙂'::text,
  dnd boolean not null default false,
  role text not null default 'user'::text,
  is_adult_confirmed boolean not null default false,
  suspended boolean not null default false,
  agency_id uuid,
  user_code bigint not null default nextval('profiles_user_code_seq'::regclass),
  supporter_points integer not null default 0,
  bio text,
  age integer,
  app_themes jsonb,
  hide_last_seen boolean not null default false);
create table if not exists public.reports (id bigint generated always as identity not null,
  reporter uuid not null,
  reported uuid not null,
  reason text,
  created_at timestamp with time zone not null default now(),
  status text not null default 'pending'::text,
  content_type text,
  content_id text);
create table if not exists public.room_bans (room_id uuid not null,
  user_id uuid not null,
  banned_by uuid,
  created_at timestamp with time zone not null default now(),
  until timestamp with time zone,
  kind text not null default 'kick'::text);
create table if not exists public.room_members (room_id uuid not null,
  user_id uuid not null,
  joined_at timestamp with time zone not null default now());
create table if not exists public.room_mods (room_id uuid not null,
  user_id uuid not null,
  granted_by uuid,
  created_at timestamp with time zone not null default now());
create table if not exists public.room_seats (room_id uuid not null,
  seat integer not null,
  user_id uuid not null,
  muted boolean not null default false,
  created_at timestamp with time zone not null default now(),
  mute_until timestamp with time zone);
create table if not exists public.room_state (room_id uuid not null,
  chat_locked_until timestamp with time zone,
  mic_locked_until timestamp with time zone,
  set_by uuid,
  updated_at timestamp with time zone not null default now());
create table if not exists public.room_time (user_id uuid not null,
  minutes integer not null default 0);
create table if not exists public.rooms (id uuid not null default gen_random_uuid(),
  name text not null,
  seats integer not null default 8,
  enabled boolean not null default true,
  created_at timestamp with time zone not null default now(),
  info text not null default ''::text,
  entry_price integer not null default 0,
  password_hash text,
  owner uuid,
  has_password boolean generated always as ((password_hash IS NOT NULL)) stored,
  image text,
  support bigint not null default 0);
create table if not exists public.seat_locks (room_id uuid not null,
  seat integer not null,
  kind text not null,
  password text,
  level integer);
create table if not exists public.themes (id text not null,
  name_ar text not null,
  vars jsonb not null,
  sort integer not null default 100,
  active boolean not null default true);
create table if not exists public.user_level_overrides (user_id uuid not null,
  kind text not null,
  level_id uuid,
  blocked boolean not null default false);
create table if not exists public.user_presence (user_id uuid not null,
  last_seen timestamp with time zone not null default now());
alter sequence public.greetings_id_seq owned by public.greetings.id;
alter sequence public.profiles_user_code_seq owned by public.profiles.user_code;

-- 3. constraints (keys, checks, then foreign keys)
alter table public.agencies add constraint agencies_pkey PRIMARY KEY (id);
alter table public.album_photos add constraint album_photos_pkey PRIMARY KEY (id);
alter table public.app_settings add constraint app_settings_pkey PRIMARY KEY (key);
alter table public.balances add constraint balances_pkey PRIMARY KEY (user_id);
alter table public.blocks add constraint blocks_pkey PRIMARY KEY (blocker, blocked);
alter table public.calls add constraint calls_pkey PRIMARY KEY (id);
alter table public.comments add constraint comments_pkey PRIMARY KEY (id);
alter table public.conversation_hides add constraint conversation_hides_pkey PRIMARY KEY (user_id, room);
alter table public.dm_reads add constraint dm_reads_pkey PRIMARY KEY (user_id, room);
alter table public.follows add constraint follows_pkey PRIMARY KEY (follower, followed);
alter table public.gift_catalog add constraint gift_catalog_pkey PRIMARY KEY (id);
alter table public.gifts add constraint gifts_pkey PRIMARY KEY (id);
alter table public.greetings add constraint greetings_pkey PRIMARY KEY (id);
alter table public.levels add constraint levels_pkey PRIMARY KEY (id);
alter table public.match_queue add constraint match_queue_pkey PRIMARY KEY (user_id);
alter table public.messages add constraint messages_pkey PRIMARY KEY (id);
alter table public.notifications add constraint notifications_pkey PRIMARY KEY (id);
alter table public.post_likes add constraint post_likes_pkey PRIMARY KEY (post_id, user_id);
alter table public.posts add constraint posts_pkey PRIMARY KEY (id);
alter table public.profiles add constraint profiles_pkey PRIMARY KEY (id);
alter table public.reports add constraint reports_pkey PRIMARY KEY (id);
alter table public.room_bans add constraint room_bans_pkey PRIMARY KEY (room_id, user_id);
alter table public.room_members add constraint room_members_pkey PRIMARY KEY (room_id, user_id);
alter table public.room_mods add constraint room_mods_pkey PRIMARY KEY (room_id, user_id);
alter table public.room_seats add constraint room_seats_pkey PRIMARY KEY (room_id, seat);
alter table public.room_state add constraint room_state_pkey PRIMARY KEY (room_id);
alter table public.room_time add constraint room_time_pkey PRIMARY KEY (user_id);
alter table public.rooms add constraint rooms_pkey PRIMARY KEY (id);
alter table public.seat_locks add constraint seat_locks_pkey PRIMARY KEY (room_id, seat);
alter table public.themes add constraint themes_pkey PRIMARY KEY (id);
alter table public.user_level_overrides add constraint user_level_overrides_pkey PRIMARY KEY (user_id, kind);
alter table public.user_presence add constraint user_presence_pkey PRIMARY KEY (user_id);
alter table public.agencies add constraint agencies_name_key UNIQUE (name);
alter table public.agencies add constraint agencies_kind_check CHECK ((kind = ANY (-- =====================================================================
-- تواصل (Tawasol) - الهيكل الكامل لقاعدة البيانات
-- Complete database structure export (no data, no users, no keys).
--
-- كيفية التشغيل: في مشروع Supabase جديد وفاضي، افتح SQL Editor والصق الملف
-- كله مرة واحدة واضغط Run. شغّله مرة واحدة بس على مشروع فاضي.
-- بعده شغّل seed-config.sql (إعدادات البداية)، وبعدين demo-data.sql لو عايز بيانات تجريبية.
--
-- Generated from the live catalog on 2026-12-04. Objects: 32 tables, 102 functions,
-- 44 public policies, 5 storage policies, 3 storage buckets, 12 triggers.
-- =====================================================================
set check_function_bodies = off;
create extension if not exists "uuid-ossp";
create extension if not exists pgcrypto;

-- 1. sequences
create sequence if not exists public.greetings_id_seq;
create sequence if not exists public.profiles_user_code_seq start with 100001;

-- 2. tables
create table if not exists public.agencies (id uuid not null default gen_random_uuid(),
  name text not null,
  created_at timestamp with time zone not null default now(),
  suspended boolean not null default false,
  kind text not null default 'hosting'::text,
  agent_id uuid,
  details text not null default ''::text,
  code text);
create table if not exists public.album_photos (id uuid not null default gen_random_uuid(),
  owner uuid not null,
  path text not null,
  caption text not null default ''::text,
  hidden boolean not null default false,
  created_at timestamp with time zone not null default now());
create table if not exists public.app_settings (key text not null,
  value text not null default ''::text);
create table if not exists public.balances (user_id uuid not null,
  credits integer not null default 10000,
  updated_at timestamp with time zone not null default now());
create table if not exists public.blocks (blocker uuid not null,
  blocked uuid not null,
  created_at timestamp with time zone not null default now());
create table if not exists public.calls (id uuid not null default gen_random_uuid(),
  caller uuid not null,
  callee uuid not null,
  channel text not null default 'test-room'::text,
  started_at timestamp with time zone not null default now(),
  ended_at timestamp with time zone,
  seconds integer,
  charged integer not null default 0,
  mode text not null default 'voice'::text,
  last_beat timestamp with time zone not null default now());
create table if not exists public.comments (id uuid not null default gen_random_uuid(),
  post_id uuid not null,
  author uuid not null,
  body text not null,
  hidden boolean not null default false,
  created_at timestamp with time zone not null default now());
create table if not exists public.conversation_hides (user_id uuid not null,
  room text not null,
  hidden_at timestamp with time zone not null default now());
create table if not exists public.dm_reads (user_id uuid not null,
  room text not null,
  last_read_at timestamp with time zone not null default now());
create table if not exists public.follows (follower uuid not null,
  followed uuid not null,
  created_at timestamp with time zone not null default now());
create table if not exists public.gift_catalog (id text not null,
  name_ar text not null,
  icon text not null,
  price integer not null,
  sort integer not null default 100,
  active boolean not null default true);
create table if not exists public.gifts (id bigint generated always as identity not null,
  sender uuid not null,
  receiver uuid not null,
  gift_name text not null,
  cost integer not null,
  room_id uuid,
  created_at timestamp with time zone default now());
create table if not exists public.greetings (id bigint not null default nextval('greetings_id_seq'::regclass),
  text_ar text not null,
  sort integer not null default 100,
  active boolean not null default true,
  gender text not null default 'm'::text);
create table if not exists public.levels (id uuid not null default gen_random_uuid(),
  kind text not null,
  name text not null,
  badge text not null default '⭐'::text,
  color text not null default '#c9a227'::text,
  rank integer not null default 1,
  metric text,
  threshold integer not null default 0,
  perk_frame boolean not null default false,
  perk_highlight boolean not null default false,
  created_at timestamp with time zone not null default now());
create table if not exists public.match_queue (user_id uuid not null,
  mode text not null,
  state text not null default 'waiting'::text,
  matched_call uuid,
  matched_partner uuid,
  updated_at timestamp with time zone not null default now());
create table if not exists public.messages (id bigint generated always as identity not null,
  room text not null default 'lobby'::text,
  sender uuid not null default auth.uid(),
  sender_name text,
  body text not null,
  created_at timestamp with time zone not null default now(),
  reply_to bigint,
  reply_body text,
  reply_name text);
create table if not exists public.notifications (id bigint generated always as identity not null,
  user_id uuid not null,
  kind text not null,
  body text not null,
  read boolean not null default false,
  created_at timestamp with time zone not null default now(),
  room uuid,
  from_id uuid);
create table if not exists public.post_likes (post_id uuid not null,
  user_id uuid not null,
  created_at timestamp with time zone not null default now());
create table if not exists public.posts (id uuid not null default gen_random_uuid(),
  author uuid not null,
  body text not null default ''::text,
  image_path text,
  hidden boolean not null default false,
  created_at timestamp with time zone not null default now());
create table if not exists public.profiles (id uuid not null,
  display_name text,
  created_at timestamp with time zone not null default now(),
  gender text,
  height integer,
  weight integer,
  region text,
  avatar text default '🙂'::text,
  dnd boolean not null default false,
  role text not null default 'user'::text,
  is_adult_confirmed boolean not null default false,
  suspended boolean not null default false,
  agency_id uuid,
  user_code bigint not null default nextval('profiles_user_code_seq'::regclass),
  supporter_points integer not null default 0,
  bio text,
  age integer,
  app_themes jsonb,
  hide_last_seen boolean not null default false);
create table if not exists public.reports (id bigint generated always as identity not null,
  reporter uuid not null,
  reported uuid not null,
  reason text,
  created_at timestamp with time zone not null default now(),
  status text not null default 'pending'::text,
  content_type text,
  content_id text);
create table if not exists public.room_bans (room_id uuid not null,
  user_id uuid not null,
  banned_by uuid,
  created_at timestamp with time zone not null default now(),
  until timestamp with time zone,
  kind text not null default 'kick'::text);
create table if not exists public.room_members (room_id uuid not null,
  user_id uuid not null,
  joined_at timestamp with time zone not null default now());
create table if not exists public.room_mods (room_id uuid not null,
  user_id uuid not null,
  granted_by uuid,
  created_at timestamp with time zone not null default now());
create table if not exists public.room_seats (room_id uuid not null,
  seat integer not null,
  user_id uuid not null,
  muted boolean not null default false,
  created_at timestamp with time zone not null default now(),
  mute_until timestamp with time zone);
create table if not exists public.room_state (room_id uuid not null,
  chat_locked_until timestamp with time zone,
  mic_locked_until timestamp with time zone,
  set_by uuid,
  updated_at timestamp with time zone not null default now());
create table if not exists public.room_time (user_id uuid not null,
  minutes integer not null default 0);
create table if not exists public.rooms (id uuid not null default gen_random_uuid(),
  name text not null,
  seats integer not null default 8,
  enabled boolean not null default true,
  created_at timestamp with time zone not null default now(),
  info text not null default ''::text,
  entry_price integer not null default 0,
  password_hash text,
  owner uuid,
  has_password boolean generated always as ((password_hash IS NOT NULL)) stored,
  image text,
  support bigint not null default 0);
create table if not exists public.seat_locks (room_id uuid not null,
  seat integer not null,
  kind text not null,
  password text,
  level integer);
create table if not exists public.themes (id text not null,
  name_ar text not null,
  vars jsonb not null,
  sort integer not null default 100,
  active boolean not null default true);
create table if not exists public.user_level_overrides (user_id uuid not null,
  kind text not null,
  level_id uuid,
  blocked boolean not null default false);
create table if not exists public.user_presence (user_id uuid not null,
  last_seen timestamp with time zone not null default now());
alter sequence public.greetings_id_seq owned by public.greetings.id;
alter sequence public.profiles_user_code_seq owned by public.profiles.user_code;

-- 3. constraints (keys, checks, then foreign keys)
alter table public.agencies add constraint agencies_pkey PRIMARY KEY (id);
alter table public.album_photos add constraint album_photos_pkey PRIMARY KEY (id);
alter table public.app_settings add constraint app_settings_pkey PRIMARY KEY (key);
alter table public.balances add constraint balances_pkey PRIMARY KEY (user_id);
alter table public.blocks add constraint blocks_pkey PRIMARY KEY (blocker, blocked);
alter table public.calls add constraint calls_pkey PRIMARY KEY (id);
alter table public.comments add constraint comments_pkey PRIMARY KEY (id);
alter table public.conversation_hides add constraint conversation_hides_pkey PRIMARY KEY (user_id, room);
alter table public.dm_reads add constraint dm_reads_pkey PRIMARY KEY (user_id, room);
alter table public.follows add constraint follows_pkey PRIMARY KEY (follower, followed);
alter table public.gift_catalog add constraint gift_catalog_pkey PRIMARY KEY (id);
alter table public.gifts add constraint gifts_pkey PRIMARY KEY (id);
alter table public.greetings add constraint greetings_pkey PRIMARY KEY (id);
alter table public.levels add constraint levels_pkey PRIMARY KEY (id);
alter table public.match_queue add constraint match_queue_pkey PRIMARY KEY (user_id);
alter table public.messages add constraint messages_pkey PRIMARY KEY (id);
alter table public.notifications add constraint notifications_pkey PRIMARY KEY (id);
alter table public.post_likes add constraint post_likes_pkey PRIMARY KEY (post_id, user_id);
alter table public.posts add constraint posts_pkey PRIMARY KEY (id);
alter table public.profiles add constraint profiles_pkey PRIMARY KEY (id);
alter table public.reports add constraint reports_pkey PRIMARY KEY (id);
alter table public.room_bans add constraint room_bans_pkey PRIMARY KEY (room_id, user_id);
alter table public.room_members add constraint room_members_pkey PRIMARY KEY (room_id, user_id);
alter table public.room_mods add constraint room_mods_pkey PRIMARY KEY (room_id, user_id);
alter table public.room_seats add constraint room_seats_pkey PRIMARY KEY (room_id, seat);
alter table public.room_state add constraint room_state_pkey PRIMARY KEY (room_id);
alter table public.room_time add constraint room_time_pkey PRIMARY KEY (user_id);
alter table public.rooms add constraint rooms_pkey PRIMARY KEY (id);
alter table public.seat_locks add constraint seat_locks_pkey PRIMARY KEY (room_id, seat);
alter table public.themes add constraint themes_pkey PRIMARY KEY (id);
alter table public.user_level_overrides add constraint user_level_overrides_pkey PRIMARY KEY (user_id, kind);
alter table public.user_presence add constraint user_presence_pkey PRIMARY KEY (user_id);
alter table public.agencies add constraint agencies_name_key UNIQUE (name);
alter table public.agencies add constraint agencies_kind_check CHECK ((kind = ANY (
