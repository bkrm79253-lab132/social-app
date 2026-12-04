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
alter table public.agencies add constraint agencies_kind_check CHECK ((kind = ANY (ARRAY['hosting'::text, 'charging'::text])));
alter table public.gift_catalog add constraint gift_catalog_price_check CHECK (((price >= 1) AND (price <= 10000)));
alter table public.greetings add constraint greetings_text_ar_check CHECK (((char_length(text_ar) >= 1) AND (char_length(text_ar) <= 80)));
alter table public.levels add constraint levels_kind_check CHECK ((kind = ANY (ARRAY['supporter'::text, 'host'::text])));
alter table public.levels add constraint levels_metric_check CHECK (((metric IS NULL) OR (metric = ANY (ARRAY['call_minutes'::text, 'room_minutes'::text, 'followers'::text, 'support_given'::text, 'support_received'::text, 'activity'::text, 'host_score'::text]))));
alter table public.levels add constraint levels_threshold_check CHECK ((threshold >= 0));
alter table public.match_queue add constraint match_queue_mode_check CHECK ((mode = ANY (ARRAY['voice'::text, 'video'::text])));
alter table public.match_queue add constraint match_queue_state_check CHECK ((state = ANY (ARRAY['waiting'::text, 'matched'::text])));
alter table public.messages add constraint messages_body_check CHECK ((char_length(body) <= 2000));
alter table public.profiles add constraint profiles_age_chk CHECK (((age IS NULL) OR ((age >= 13) AND (age <= 99))));
alter table public.profiles add constraint profiles_bio_chk CHECK (((bio IS NULL) OR (char_length(bio) <= 160)));
alter table public.profiles add constraint profiles_gender_check CHECK ((gender = ANY (ARRAY['male'::text, 'female'::text])));
alter table public.user_level_overrides add constraint user_level_overrides_kind_check CHECK ((kind = ANY (ARRAY['supporter'::text, 'host'::text])));
alter table public.agencies add constraint agencies_agent_id_fkey FOREIGN KEY (agent_id) REFERENCES auth.users(id) ON DELETE SET NULL;
alter table public.album_photos add constraint album_photos_owner_fkey FOREIGN KEY (owner) REFERENCES profiles(id) ON DELETE CASCADE;
alter table public.balances add constraint balances_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
alter table public.blocks add constraint blocks_blocked_fkey FOREIGN KEY (blocked) REFERENCES auth.users(id);
alter table public.blocks add constraint blocks_blocker_fkey FOREIGN KEY (blocker) REFERENCES auth.users(id);
alter table public.calls add constraint calls_callee_fkey FOREIGN KEY (callee) REFERENCES auth.users(id);
alter table public.calls add constraint calls_caller_fkey FOREIGN KEY (caller) REFERENCES auth.users(id);
alter table public.comments add constraint comments_author_fkey FOREIGN KEY (author) REFERENCES profiles(id) ON DELETE CASCADE;
alter table public.comments add constraint comments_post_id_fkey FOREIGN KEY (post_id) REFERENCES posts(id) ON DELETE CASCADE;
alter table public.conversation_hides add constraint conversation_hides_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
alter table public.follows add constraint follows_followed_fkey FOREIGN KEY (followed) REFERENCES profiles(id) ON DELETE CASCADE;
alter table public.follows add constraint follows_follower_fkey FOREIGN KEY (follower) REFERENCES profiles(id) ON DELETE CASCADE;
alter table public.gifts add constraint gifts_receiver_fkey FOREIGN KEY (receiver) REFERENCES auth.users(id);
alter table public.gifts add constraint gifts_room_id_fkey FOREIGN KEY (room_id) REFERENCES rooms(id) ON DELETE SET NULL;
alter table public.gifts add constraint gifts_sender_fkey FOREIGN KEY (sender) REFERENCES auth.users(id);
alter table public.match_queue add constraint match_queue_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
alter table public.messages add constraint messages_sender_fkey FOREIGN KEY (sender) REFERENCES auth.users(id) ON DELETE CASCADE;
alter table public.notifications add constraint notifications_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
alter table public.post_likes add constraint post_likes_post_id_fkey FOREIGN KEY (post_id) REFERENCES posts(id) ON DELETE CASCADE;
alter table public.post_likes add constraint post_likes_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
alter table public.posts add constraint posts_author_fkey FOREIGN KEY (author) REFERENCES profiles(id) ON DELETE CASCADE;
alter table public.profiles add constraint profiles_agency_id_fkey FOREIGN KEY (agency_id) REFERENCES agencies(id) ON DELETE SET NULL;
alter table public.profiles add constraint profiles_id_fkey FOREIGN KEY (id) REFERENCES auth.users(id) ON DELETE CASCADE;
alter table public.reports add constraint reports_reported_fkey FOREIGN KEY (reported) REFERENCES auth.users(id);
alter table public.reports add constraint reports_reporter_fkey FOREIGN KEY (reporter) REFERENCES auth.users(id);
alter table public.room_bans add constraint room_bans_banned_by_fkey FOREIGN KEY (banned_by) REFERENCES auth.users(id);
alter table public.room_bans add constraint room_bans_room_id_fkey FOREIGN KEY (room_id) REFERENCES rooms(id) ON DELETE CASCADE;
alter table public.room_bans add constraint room_bans_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
alter table public.room_members add constraint room_members_room_id_fkey FOREIGN KEY (room_id) REFERENCES rooms(id) ON DELETE CASCADE;
alter table public.room_members add constraint room_members_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
alter table public.room_mods add constraint room_mods_granted_by_fkey FOREIGN KEY (granted_by) REFERENCES auth.users(id);
alter table public.room_mods add constraint room_mods_room_id_fkey FOREIGN KEY (room_id) REFERENCES rooms(id) ON DELETE CASCADE;
alter table public.room_mods add constraint room_mods_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
alter table public.room_seats add constraint room_seats_room_id_fkey FOREIGN KEY (room_id) REFERENCES rooms(id) ON DELETE CASCADE;
alter table public.room_seats add constraint room_seats_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
alter table public.room_state add constraint room_state_room_id_fkey FOREIGN KEY (room_id) REFERENCES rooms(id) ON DELETE CASCADE;
alter table public.room_time add constraint room_time_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
alter table public.rooms add constraint rooms_owner_fkey FOREIGN KEY (owner) REFERENCES auth.users(id);
alter table public.seat_locks add constraint seat_locks_room_id_fkey FOREIGN KEY (room_id) REFERENCES rooms(id) ON DELETE CASCADE;
alter table public.user_level_overrides add constraint user_level_overrides_level_id_fkey FOREIGN KEY (level_id) REFERENCES levels(id) ON DELETE SET NULL;
alter table public.user_level_overrides add constraint user_level_overrides_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
alter table public.user_presence add constraint user_presence_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;

-- 4. indexes
CREATE UNIQUE INDEX agencies_code_uq ON public.agencies USING btree (code) WHERE (code IS NOT NULL);
CREATE UNIQUE INDEX agencies_one_per_agent ON public.agencies USING btree (agent_id) WHERE (agent_id IS NOT NULL);
CREATE UNIQUE INDEX profiles_user_code_uq ON public.profiles USING btree (user_code);
CREATE UNIQUE INDEX room_seats_user ON public.room_seats USING btree (room_id, user_id);
CREATE INDEX rooms_support_idx ON public.rooms USING btree (support DESC, created_at DESC);

-- 5. functions (rpc and triggers)
CREATE OR REPLACE FUNCTION public.admin_active_calls()
 RETURNS TABLE(id uuid, caller_name text, callee_name text, mode text, started_at timestamp with time zone)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  return query select c.id, coalesce(p1.display_name,'مستخدم'), coalesce(p2.display_name,'مستخدم'), c.mode, c.started_at
    from calls c left join profiles p1 on p1.id = c.caller left join profiles p2 on p2.id = c.callee
    where c.ended_at is null order by c.started_at desc limit 50;
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_assign_agency(p_user uuid, p_agency uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  if p_agency is not null and not exists (select 1 from agencies where id = p_agency) then raise exception 'bad agency'; end if;
  if p_agency is not null and exists (select 1 from agencies where id = p_agency and kind = 'charging') then raise exception 'وكالات الشحن مفيهاش مضيفين'; end if;
  update profiles set agency_id = p_agency where id = p_user;
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_assign_agency_by_code(p_user_code bigint, p_agency uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_user uuid;
begin
  if not is_admin() then raise exception 'not admin'; end if;
  select id into v_user from profiles where user_code = p_user_code;
  if not found then raise exception 'مفيش مستخدم بالرقم ده'; end if;
  if p_agency is not null and not exists (select 1 from agencies where id = p_agency) then raise exception 'bad agency'; end if;
  if p_agency is not null and exists (select 1 from agencies where id = p_agency and kind = 'charging') then raise exception 'وكالات الشحن مفيهاش مضيفين'; end if;
  update profiles set agency_id = p_agency where id = v_user;
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_create_agency(p_name text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_id uuid;
begin
  if not is_admin() then raise exception 'not admin'; end if;
  if p_name is null or length(trim(p_name)) < 2 then raise exception 'bad name'; end if;
  insert into agencies (name) values (trim(p_name)) returning id into v_id;
  return v_id;
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_create_agency_kind(p_name text, p_kind text, p_details text DEFAULT ''::text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_id uuid;
begin
  if not is_admin() then raise exception 'not admin'; end if;
  if p_kind not in ('hosting','charging') then raise exception 'نوع الوكالة غلط'; end if;
  if p_name is null or length(trim(p_name)) < 2 then raise exception 'bad name'; end if;
  insert into agencies (name, kind, details, code) values (trim(p_name), p_kind, left(coalesce(p_details,''), 500), case when p_kind = 'hosting' then gen_agency_code() else null end) returning id into v_id;
  return v_id;
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_create_room(p_name text, p_seats integer DEFAULT 8, p_info text DEFAULT ''::text, p_password text DEFAULT ''::text, p_price integer DEFAULT 0)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  insert into rooms (name, seats, info, entry_price, password_hash)
  values (left(p_name, 60), least(greatest(p_seats, 2), 20), left(p_info, 300), greatest(p_price, 0),
          case when p_password is null or p_password = '' then null else extensions.crypt(p_password, extensions.gen_salt('bf')) end);
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_delete_agency(p_agency uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  delete from agencies where id = p_agency;
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_delete_level(p_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  delete from levels where id = p_id;
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_delete_room(p_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  delete from rooms where id = p_id;
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_end_call(p_call uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  update calls set ended_at = now(), seconds = coalesce(seconds, extract(epoch from now() - started_at)::int) where id = p_call and ended_at is null;
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_get_reports(p_limit integer DEFAULT 100)
 RETURNS SETOF reports
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  return query select * from reports order by created_at desc limit least(p_limit, 500);
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_get_reports2(p_limit integer DEFAULT 100)
 RETURNS TABLE(id bigint, reporter uuid, reported uuid, reporter_name text, reported_name text, reason text, status text, reported_suspended boolean, content_type text, content_id text, created_at timestamp with time zone)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  return query select r.id::bigint, r.reporter, r.reported, coalesce(pr.display_name,'مستخدم'), coalesce(pd.display_name,'مستخدم'), r.reason, r.status, coalesce(pd.suspended,false), r.content_type, r.content_id, r.created_at
    from reports r
    left join profiles pr on pr.id = r.reporter
    left join profiles pd on pd.id = r.reported
    order by r.created_at desc limit least(p_limit, 500);
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_hide_content(p_type text, p_id text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  if p_type = 'post' then update posts set hidden = true where id::text = p_id;
  elsif p_type = 'comment' then update comments set hidden = true where id::text = p_id;
  elsif p_type = 'photo' then update album_photos set hidden = true where id::text = p_id;
  else raise exception 'bad type'; end if;
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_list_agencies()
 RETURNS TABLE(id uuid, name text, members json)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  return query select a.id, a.name,
    coalesce((select json_agg(json_build_object('id', p.id, 'display_name', p.display_name)) from profiles p where p.agency_id = a.id), '[]'::json)
    from agencies a order by a.created_at desc;
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_list_agencies2()
 RETURNS TABLE(id uuid, name text, kind text, details text, suspended boolean, agent_id uuid, agent_name text, code text, created_at timestamp with time zone, members json)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  return query select a.id, a.name, a.kind, a.details, coalesce(a.suspended,false), a.agent_id,
    (select p.display_name from profiles p where p.id = a.agent_id), a.code, a.created_at,
    coalesce((select json_agg(json_build_object('id', p.id, 'display_name', p.display_name, 'user_code', p.user_code)) from profiles p where p.agency_id = a.id), '[]'::json)
    from agencies a order by a.created_at desc;
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_list_users(p_search text DEFAULT ''::text, p_limit integer DEFAULT 50)
 RETURNS TABLE(id uuid, display_name text, gender text, suspended boolean, role text, agency_id uuid, created_at timestamp with time zone, user_code bigint)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  return query select p.id, p.display_name, p.gender, coalesce(p.suspended,false), coalesce(p.role,'user'), p.agency_id, p.created_at, p.user_code
    from profiles p
    where p_search = '' or p.display_name ilike '%' || p_search || '%' or p.user_code::text = trim(p_search)
    order by p.created_at desc limit least(p_limit, 200);
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_mark_report(p_id text, p_status text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  if p_status not in ('pending','reviewed','dismissed') then raise exception 'bad status'; end if;
  update reports set status = p_status where id::text = p_id;
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_pending_reports_count()
 RETURNS integer
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then return 0; end if;
  return (select count(*)::int from reports where status = 'pending');
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_set_agency_agent(p_agency uuid, p_user uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  if p_user is not null and exists (select 1 from agencies where agent_id = p_user and id <> p_agency) then raise exception 'المستخدم ده وكيل في وكالة تانية'; end if;
  update agencies set agent_id = p_user where id = p_agency;
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_set_greetings(p_lines text[], p_gender text DEFAULT 'm'::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare i int := 0; l text; g text;
begin
  if not is_admin() then raise exception 'not admin'; end if;
  g := case when lower(coalesce(p_gender,'m')) in ('f','female') then 'f' else 'm' end;
  delete from greetings where gender = g;
  foreach l in array coalesce(p_lines, '{}') loop
    l := btrim(l);
    if l <> '' then i := i + 10; insert into greetings (text_ar, sort, gender, active) values (left(l, 120), i, g, true); end if;
  end loop;
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_set_setting(p_key text, p_value text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  insert into app_settings (key, value) values (p_key, p_value)
  on conflict (key) do update set value = excluded.value;
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_set_user_level(p_user uuid, p_kind text, p_level uuid, p_blocked boolean)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  if p_kind not in ('supporter','host') then raise exception 'نوع غلط'; end if;
  if p_level is null and not coalesce(p_blocked,false) then
    delete from user_level_overrides where user_id = p_user and kind = p_kind;
  else
    insert into user_level_overrides (user_id, kind, level_id, blocked) values (p_user, p_kind, p_level, coalesce(p_blocked,false))
    on conflict (user_id, kind) do update set level_id = excluded.level_id, blocked = excluded.blocked;
  end if;
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_stats()
 RETURNS TABLE(users_count integer, calls_today integer, minutes_today integer, pending_reports integer)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  return query select
    (select count(*)::int from profiles),
    (select count(*)::int from calls where started_at >= date_trunc('day', now())),
    (select coalesce(sum(seconds),0)::int / 60 from calls where started_at >= date_trunc('day', now())),
    (select count(*)::int from reports where status = 'pending');
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_suspend_agency(p_agency uuid, p_suspend boolean)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  update agencies set suspended = p_suspend where id = p_agency;
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_suspend_user(p_target uuid, p_suspend boolean)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  if p_target is null or p_target = auth.uid() then raise exception 'cannot suspend yourself'; end if;
  if exists (select 1 from profiles where id = p_target and role = 'admin') then raise exception 'cannot suspend admin'; end if;
  update profiles set suspended = p_suspend where id = p_target;
  update auth.users set banned_until = case when p_suspend then '2999-01-01'::timestamptz else null end where id = p_target;
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_toggle_room(p_id uuid, p_enabled boolean)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  update rooms set enabled = p_enabled where id = p_id;
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_update_agency(p_agency uuid, p_name text, p_details text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  if p_name is null or length(trim(p_name)) < 2 then raise exception 'bad name'; end if;
  update agencies set name = trim(p_name), details = left(coalesce(p_details,''), 500) where id = p_agency;
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_update_room(p_id uuid, p_name text, p_info text, p_seats integer, p_price integer, p_password text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  update rooms set name = left(p_name, 60), info = left(p_info, 300), seats = least(greatest(p_seats, 2), 20), entry_price = greatest(p_price, 0),
    password_hash = case when p_password is null or p_password = '' then null else crypt(p_password, gen_salt('bf')) end
  where id = p_id;
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_upsert_gift(p_id text, p_name text, p_icon text, p_price integer, p_sort integer, p_active boolean)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  if p_price is null or p_price < 1 or p_price > 10000 then raise exception 'السعر لازم يكون بين 1 و 10000'; end if;
  insert into gift_catalog (id,name_ar,icon,price,sort,active) values (p_id,p_name,p_icon,p_price,coalesce(p_sort,100),coalesce(p_active,true))
  on conflict (id) do update set name_ar=excluded.name_ar, icon=excluded.icon, price=excluded.price, sort=excluded.sort, active=excluded.active;
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_upsert_level(p_id uuid, p_kind text, p_name text, p_badge text, p_color text, p_rank integer, p_metric text, p_threshold integer, p_frame boolean, p_highlight boolean)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare nid uuid;
begin
  if not is_admin() then raise exception 'not admin'; end if;
  if p_kind not in ('supporter','host') then raise exception 'نوع غلط'; end if;
  if p_metric is not null and p_metric not in ('call_minutes','room_minutes','followers','support_given','support_received','activity','host_score') then raise exception 'مقياس غلط'; end if;
  if coalesce(trim(p_name),'') = '' then raise exception 'اكتب اسم المستوى'; end if;
  if p_id is null then
    insert into levels (kind, name, badge, color, rank, metric, threshold, perk_frame, perk_highlight)
    values (p_kind, left(trim(p_name),40), left(coalesce(nullif(p_badge,''),'⭐'),8), left(coalesce(nullif(p_color,''),'#c9a227'),9), greatest(coalesce(p_rank,1),1), p_metric, greatest(coalesce(p_threshold,0),0), coalesce(p_frame,false), coalesce(p_highlight,false))
    returning id into nid;
  else
    update levels set kind = p_kind, name = left(trim(p_name),40), badge = left(coalesce(nullif(p_badge,''),'⭐'),8), color = left(coalesce(nullif(p_color,''),'#c9a227'),9), rank = greatest(coalesce(p_rank,1),1), metric = p_metric, threshold = greatest(coalesce(p_threshold,0),0), perk_frame = coalesce(p_frame,false), perk_highlight = coalesce(p_highlight,false)
    where id = p_id returning id into nid;
  end if;
  return nid;
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_user_detail(p_user uuid)
 RETURNS TABLE(id uuid, display_name text, gender text, region text, suspended boolean, role text, agency_name text, calls_count integer, minutes_total integer, reports_against integer, created_at timestamp with time zone)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  return query select p.id, p.display_name, p.gender, p.region, coalesce(p.suspended,false), coalesce(p.role,'user'),
    a.name,
    (select count(*)::int from calls c where c.caller = p.id or c.callee = p.id),
    (select coalesce(sum(c2.seconds),0)::int/60 from calls c2 where c2.caller = p.id or c2.callee = p.id),
    (select count(*)::int from reports r where r.reported = p.id),
    p.created_at
  from profiles p left join agencies a on a.id = p.agency_id
  where p.id = p_user;
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_user_level_info(p_user uuid)
 RETURNS TABLE(call_minutes integer, room_minutes integer, followers integer, sup_level uuid, sup_blocked boolean, host_level uuid, host_blocked boolean)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  return query select user_metric(p_user,'call_minutes'), user_metric(p_user,'room_minutes'), user_metric(p_user,'followers'),
    (select o.level_id from user_level_overrides o where o.user_id = p_user and o.kind = 'supporter'),
    coalesce((select o.blocked from user_level_overrides o where o.user_id = p_user and o.kind = 'supporter'), false),
    (select o.level_id from user_level_overrides o where o.user_id = p_user and o.kind = 'host'),
    coalesce((select o.blocked from user_level_overrides o where o.user_id = p_user and o.kind = 'host'), false);
end $function$
;
CREATE OR REPLACE FUNCTION public.agency_center(p_agency uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare a agencies%rowtype; res jsonb; rk int; tot int; hosts jsonb; hc int; tm int; tf int; tmsg int; trm int;
begin
  if p_agency is null then
    select * into a from agencies where agent_id = auth.uid();
  else
    if not is_admin() then raise exception 'هذه العملية للمشرفين فقط'; end if;
    select * into a from agencies where id = p_agency;
  end if;
  if not found then return null; end if;
  res := jsonb_build_object('id', a.id, 'name', a.name, 'kind', a.kind, 'details', a.details,
    'suspended', coalesce(a.suspended,false), 'created_at', a.created_at,
    'agent_name', (select p.display_name from profiles p where p.id = a.agent_id));
  if a.kind = 'hosting' then
    select count(*)::int into tot from agencies where kind = 'hosting';
    select r into rk from (
      select ag.id, row_number() over (order by
        (select count(*) from profiles p where p.agency_id = ag.id) desc,
        (select coalesce(sum(c.seconds),0) from calls c join profiles p on p.id in (c.caller, c.callee) where p.agency_id = ag.id) desc,
        ag.created_at) as r
      from agencies ag where ag.kind = 'hosting') x where x.id = a.id;
    select coalesce(jsonb_agg(jsonb_build_object('id', p.id, 'display_name', p.display_name, 'avatar', p.avatar, 'gender', p.gender, 'user_code', p.user_code,
        'call_minutes', user_metric(p.id,'call_minutes'), 'room_minutes', user_metric(p.id,'room_minutes'), 'followers', user_metric(p.id,'followers'),
        'messages', (select count(*)::int from messages m where m.sender = p.id),
        'tasks', coalesce((select jsonb_agg(jsonb_build_object('title', d.title, 'target', d.target, 'progress', least(task_progress(p.id, d), d.target), 'done', (task_progress(p.id, d) >= d.target)) order by d.sort, d.id)
                           from task_defs d where d.enabled and (d.audience = 'all' or d.audience = 'female')), '[]'::jsonb))
        order by p.display_name), '[]'::jsonb) into hosts from profiles p where p.agency_id = a.id;
    select count(*)::int, coalesce(sum(user_metric(p.id,'call_minutes')),0)::int, coalesce(sum(user_metric(p.id,'followers')),0)::int,
           coalesce(sum(user_metric(p.id,'room_minutes')),0)::int
      into hc, tm, tf, trm from profiles p where p.agency_id = a.id;
    select coalesce(count(*),0)::int into tmsg from messages m join profiles p on p.id = m.sender where p.agency_id = a.id;
    res := res || jsonb_build_object('code', a.code, 'rank', rk, 'agencies_total', tot, 'host_count', hc, 'total_call_minutes', tm, 'total_followers', tf, 'total_room_minutes', trm, 'total_messages', tmsg, 'hosts', hosts);
  end if;
  return res;
end $function$;
CREATE OR REPLACE FUNCTION public.block_locked_room_chat()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare rid uuid; until_ts timestamptz;
begin
  if new.room like 'rm_%' then
    begin rid := substring(new.room from 4)::uuid; exception when others then return new; end;
    select chat_locked_until into until_ts from room_state where room_id = rid;
    if until_ts is not null and until_ts > now() then
      if not is_room_mod(rid) then raise exception 'الشات مقفول مؤقتًا في الغرفة دي'; end if;
    end if;
  end if;
  return new;
end $function$
;
CREATE OR REPLACE FUNCTION public.block_mic_when_locked()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare until_ts timestamptz;
begin
  select mic_locked_until into until_ts from room_state where room_id = new.room_id;
  if until_ts is not null and until_ts > now() and not is_room_mod(new.room_id) then
    raise exception 'الغرفة في وضع الاستماع فقط دلوقتي';
  end if;
  return new;
end $function$
;
CREATE OR REPLACE FUNCTION public.block_user(p_target uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if p_target is null or p_target = auth.uid() then raise exception 'bad target'; end if;
  insert into blocks (blocker, blocked) values (auth.uid(), p_target) on conflict do nothing;
end $function$
;
CREATE OR REPLACE FUNCTION public.call_parties(p_call uuid, OUT payer uuid, OUT payee uuid, OUT rate integer)
 RETURNS record
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_call calls%rowtype; v_g_caller text; v_g_callee text;
begin
  select * into v_call from calls where id = p_call;
  if v_call.id is null then raise exception 'call not found'; end if;
  select gender into v_g_caller from profiles where id = v_call.caller;
  select gender into v_g_callee from profiles where id = v_call.callee;
  rate := case when v_call.mode = 'video' then rs('call_rate_video')::int else rs('call_rate_voice')::int end;
  if v_g_caller = 'male' and v_g_callee = 'female' then payer := v_call.caller; payee := v_call.callee;
  elsif v_g_callee = 'male' and v_g_caller = 'female' then payer := v_call.callee; payee := v_call.caller;
  else payer := null; payee := null; end if;
end $function$
;
;
CREATE OR REPLACE FUNCTION public.check_caller_not_suspended()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if is_effectively_suspended(NEW.caller) then raise exception 'account suspended'; end if;
  if not feature_enabled('calls_enabled') then raise exception 'الميزة متوقفة مؤقتًا'; end if;
  return NEW;
end $function$
;
CREATE OR REPLACE FUNCTION public.check_sender_not_suspended()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if is_effectively_suspended(NEW.sender) then raise exception 'account suspended'; end if;
  if NEW.room like 'dm_%' and not feature_enabled('dm_enabled') then raise exception 'الميزة متوقفة مؤقتًا'; end if;
  return NEW;
end $function$
;
CREATE OR REPLACE FUNCTION public.create_my_room(p_name text, p_image text DEFAULT NULL::text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_me uuid := auth.uid(); v_id uuid; v_count int; v_name text;
begin
  if v_me is null then raise exception 'not authenticated'; end if;
  if is_effectively_suspended(v_me) then raise exception 'حسابك موقوف'; end if;
  v_name := trim(coalesce(p_name, ''));
  if length(v_name) < 2 then raise exception 'اكتب اسم للغرفة (حرفين على الأقل)'; end if;
  if length(v_name) > 40 then raise exception 'اسم الغرفة طويل، خليه 40 حرف كحد أقصى'; end if;
  if p_image is not null and p_image <> '' and length(p_image) > 200000 then raise exception 'الصورة كبيرة، اختار صورة أصغر'; end if;
  if not feature_enabled('rooms_user_create') then
    if not (is_admin() or exists (select 1 from agencies a where a.agent_id = v_me)) then
      raise exception 'إنشاء الغرف متاح للوكلاء والمديرين بس دلوقتي';
    end if;
  end if;
  select count(*) into v_count from rooms where owner = v_me;
  if v_count >= 3 then raise exception 'عندك 3 غرف بالفعل، امسح واحدة الأول'; end if;
  insert into rooms (name, seats, owner, image) values (v_name, 8, v_me, nullif(p_image, '')) returning id into v_id;
  return v_id;
end $function$
;
CREATE OR REPLACE FUNCTION public.delete_my_account()
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_me uuid := auth.uid();
begin
  if v_me is null then raise exception 'not authenticated'; end if;
  delete from balances where user_id = v_me;
  delete from blocks where blocker = v_me or blocked = v_me;
  delete from profiles where id = v_me;
  delete from auth.users where id = v_me;
end $function$
;
CREATE OR REPLACE FUNCTION public.end_call(p_call uuid)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_call calls%rowtype; v_secs int; v_cost int := 0; v_payer uuid; v_payee uuid; v_rate int; v_end timestamptz;
begin
  select * into v_call from calls where id = p_call for update;
  if v_call.id is null then raise exception 'call not found'; end if;
  if auth.uid() not in (v_call.caller, v_call.callee) then raise exception 'not your call'; end if;
  if v_call.ended_at is not null then return v_call.charged; end if;
  v_end := least(now(), v_call.last_beat + interval '45 seconds');
  if v_end < v_call.started_at then v_end := now(); end if;
  v_secs := greatest(1, extract(epoch from (v_end - v_call.started_at))::int);
  select payer, payee, rate into v_payer, v_payee, v_rate from call_parties(p_call);
  if v_payer is not null then
    v_cost := ceil(v_secs / 60.0) * v_rate;
    insert into balances (user_id) values (v_payer), (v_payee) on conflict (user_id) do nothing;
    v_cost := least(v_cost, (select credits from balances where user_id = v_payer for update));
    update balances set credits = credits - v_cost, updated_at = now() where user_id = v_payer;
    update balances set credits = credits + v_cost, updated_at = now() where user_id = v_payee;
  end if;
  update calls set ended_at = v_end, seconds = v_secs, charged = v_cost where id = p_call;
  return v_cost;
end $function$
;
CREATE OR REPLACE FUNCTION public.ensure_balance()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  insert into public.balances (user_id, credits) values (new.id, rs('starting_balance')::int) on conflict (user_id) do nothing;
  return new;
end $function$
;
;
CREATE OR REPLACE FUNCTION public.feature_enabled(p_key text)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  select coalesce((select value from app_settings where key = p_key), 'true') = 'true'
$function$
;
CREATE OR REPLACE FUNCTION public.follow_counts(p_user uuid)
 RETURNS TABLE(followers bigint, following bigint)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  select (select count(*) from follows where followed = p_user),
         (select count(*) from follows where follower = p_user);
$function$
;
CREATE OR REPLACE FUNCTION public.follow_user(p_target uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if p_target is null or p_target = auth.uid() then raise exception 'bad target'; end if;
  if exists (select 1 from blocks where (blocker = auth.uid() and blocked = p_target) or (blocker = p_target and blocked = auth.uid())) then raise exception 'user blocked'; end if;
  insert into follows (follower, followed) values (auth.uid(), p_target) on conflict do nothing;
end $function$
;
CREATE OR REPLACE FUNCTION public.gate_required(p_key text)
 RETURNS integer
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  select coalesce((select nullif(value,'')::int from app_settings where key = p_key), 0);
$function$
;
CREATE OR REPLACE FUNCTION public.gen_agency_code()
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare c text; i int := 0;
begin
  loop
    c := lpad(floor(random()*1000000)::bigint::text, 6, '0');
    exit when not exists (select 1 from agencies where code = c);
    i := i + 1; if i > 50 then raise exception 'code gen failed'; end if;
  end loop;
  return c;
end $function$
;
CREATE OR REPLACE FUNCTION public.get_my_blocks()
 RETURNS SETOF uuid
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  select blocked from blocks where blocker = auth.uid()
$function$
;
CREATE OR REPLACE FUNCTION public.get_my_role()
 RETURNS text
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  select coalesce((select role from profiles where id = auth.uid()), 'user')
$function$
;
CREATE OR REPLACE FUNCTION public.get_user_levels(p_users uuid[])
 RETURNS TABLE(user_id uuid, kind text, level_id uuid, name text, badge text, color text, rank integer, perk_frame boolean, perk_highlight boolean)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  select u.uid, k.kind, l.id, l.name, l.badge, l.color, l.rank, l.perk_frame, l.perk_highlight
  from unnest(p_users[1:100]) as u(uid)
  cross join (values ('supporter'),('host')) as k(kind)
  cross join lateral (
    select lv.* from levels lv
    where lv.kind = k.kind
      and not coalesce((select o.blocked from user_level_overrides o where o.user_id = u.uid and o.kind = k.kind), false)
      and (
        lv.id = (select o.level_id from user_level_overrides o where o.user_id = u.uid and o.kind = k.kind)
        or (lv.metric is not null and user_metric(u.uid, lv.metric) >= lv.threshold)
      )
    order by lv.rank desc limit 1
  ) l;
$function$
;
CREATE OR REPLACE FUNCTION public.heartbeat_call(p_call uuid)
 RETURNS boolean
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_call calls%rowtype; v_payer uuid; v_payee uuid; v_rate int; v_bal int;
begin
  select * into v_call from calls where id = p_call for update;
  if v_call.id is null then raise exception 'call not found'; end if;
  if auth.uid() not in (v_call.caller, v_call.callee) then raise exception 'not your call'; end if;
  if v_call.ended_at is not null then return false; end if;
  update calls set last_beat = now() where id = p_call;
  select payer, payee, rate into v_payer, v_payee, v_rate from call_parties(p_call);
  if v_payer is not null then
    select credits into v_bal from balances where user_id = v_payer;
    if coalesce(v_bal, 0) < v_rate then
      perform end_call(p_call);
      return false;
    end if;
  end if;
  return true;
end $function$
;
CREATE OR REPLACE FUNCTION public.hide_conversation(p_room text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if p_room is null or p_room not like 'dm_%' then raise exception 'bad room'; end if;
  if not (auth.uid()::text = any (string_to_array(substring(p_room from 4), '_'))) then raise exception 'not a participant'; end if;
  insert into conversation_hides (user_id, room) values (auth.uid(), p_room) on conflict do nothing;
end $function$
;
CREATE OR REPLACE FUNCTION public.host_center()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare p profiles%rowtype; a agencies%rowtype;
begin
  select * into p from profiles where id = auth.uid();
  if not found or p.gender is distinct from 'female' or p.agency_id is null then return null; end if;
  select * into a from agencies where id = p.agency_id and kind = 'hosting';
  if not found then return null; end if;
  return jsonb_build_object('display_name', p.display_name, 'avatar', p.avatar, 'joined', p.created_at,
    'agency_name', a.name, 'agency_suspended', coalesce(a.suspended,false),
    'call_minutes', user_metric(p.id,'call_minutes'),
    'calls_count', (select count(*)::int from calls c where c.caller = p.id or c.callee = p.id),
    'room_minutes', user_metric(p.id,'room_minutes'),
    'followers', user_metric(p.id,'followers'));
end $function$
;
CREATE OR REPLACE FUNCTION public.is_admin()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  select exists(select 1 from profiles where id = auth.uid() and role = 'admin')
$function$
;
CREATE OR REPLACE FUNCTION public.is_effectively_suspended(p_user uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  select exists (
    select 1 from profiles p
    left join agencies a on a.id = p.agency_id
    where p.id = p_user and (coalesce(p.suspended,false) or coalesce(a.suspended,false))
  )
$function$
;
CREATE OR REPLACE FUNCTION public.is_room_mod(p_room uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  select public.is_admin()
     or exists(select 1 from public.rooms r where r.id = p_room and r.owner = auth.uid())
     or exists(select 1 from public.room_mods m where m.room_id = p_room and m.user_id = auth.uid());
$function$
;
CREATE OR REPLACE FUNCTION public.join_agency_by_code(p_code text)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare p profiles%rowtype; a agencies%rowtype;
begin
  select * into p from profiles where id = auth.uid();
  if not found then raise exception 'no profile'; end if;
  if p.gender is distinct from 'female' then raise exception 'الميزة دي للمضيفات بس'; end if;
  if p.agency_id is not null then raise exception 'إنتي بالفعل في وكالة. الإدارة هي اللي تنقلك'; end if;
  select * into a from agencies where code = trim(coalesce(p_code,'')) and kind = 'hosting';
  if not found then raise exception 'الكود ده مش صحيح'; end if;
  if coalesce(a.suspended,false) then raise exception 'الوكالة دي موقوفة دلوقتي'; end if;
  update profiles set agency_id = a.id where id = auth.uid();
  return a.name;
end $function$
;
CREATE OR REPLACE FUNCTION public.join_room(p_room uuid, p_password text DEFAULT NULL::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare r rooms%rowtype; price int;
begin
  if is_effectively_suspended(auth.uid()) then raise exception 'حسابك موقوف'; end if;
  select * into r from rooms where id = p_room and enabled;
  if not found then raise exception 'الغرفة مش موجودة'; end if;
  if exists(select 1 from room_bans where room_id = p_room and user_id = auth.uid()) then
    raise exception 'اتحظرت من الغرفة دي';
  end if;
  if r.password_hash is not null and (p_password is null or extensions.crypt(p_password, r.password_hash) <> r.password_hash) then
    raise exception 'كلمة السر غلط';
  end if;
  price := case when feature_enabled('rooms_paid_enabled') then r.entry_price else 0 end;
  if price > 0 then
    insert into balances (user_id, credits) values (auth.uid(), 10000) on conflict (user_id) do nothing;
    update balances set credits = credits - price where user_id = auth.uid() and credits >= price;
    if not found then raise exception 'رصيدك مش كفاية لدخول الغرفة دي'; end if;
  end if;
  insert into room_members (room_id, user_id) values (p_room, auth.uid()) on conflict do nothing;
end $function$
;
CREATE OR REPLACE FUNCTION public.leave_room(p_room uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare j timestamptz; mins int;
begin
  select joined_at into j from room_members where room_id = p_room and user_id = auth.uid();
  delete from room_seats where room_id = p_room and user_id = auth.uid();
  delete from room_members where room_id = p_room and user_id = auth.uid();
  if j is not null then
    mins := least(greatest(floor(extract(epoch from (now() - j)) / 60)::int, 0), 720);
    if mins > 0 then
      insert into room_time (user_id, minutes) values (auth.uid(), mins)
      on conflict (user_id) do update set minutes = room_time.minutes + excluded.minutes;
    end if;
  end if;
end $function$
;
CREATE OR REPLACE FUNCTION public.leave_seat(p_room uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  delete from room_seats where room_id = p_room and user_id = auth.uid();
end $function$
;
CREATE OR REPLACE FUNCTION public.like_counts(p_posts uuid[])
 RETURNS TABLE(post_id uuid, likes bigint, mine boolean)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  select p.id,
         (select count(*) from post_likes l where l.post_id = p.id),
         exists(select 1 from post_likes l where l.post_id = p.id and l.user_id = auth.uid())
  from posts p where p.id = any(p_posts);
$function$
;
CREATE OR REPLACE FUNCTION public.match_find(p_mode text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_me uuid := auth.uid();
declare v_my record; v_cand record; v_call uuid; v_rate int;
declare v_mg text; v_name text; v_avatar text; v_gender text;
begin
  if v_me is null then raise exception 'not authenticated'; end if;
  if p_mode not in ('voice','video') then raise exception 'bad mode'; end if;
  select gender into v_mg from profiles where id = v_me;
  if coalesce(v_mg,'') not in ('male','female') then raise exception 'حدد النوع في ملفك الأول'; end if;
  if exists (select 1 from profiles where id = v_me and suspended) then raise exception 'account suspended'; end if;
  if exists (select 1 from profiles where id = v_me and not coalesce(is_adult_confirmed,false)) then raise exception 'لازم تؤكد إن عمرك ١٨ سنة أو أكتر'; end if;
  v_rate := case when p_mode = 'video' then 100 else 50 end;

  -- تنظيف الطابور: المنتظرين المهملين + المطابقات اللي مكالمتها خلصت أو قديمة
  delete from match_queue where state = 'waiting' and updated_at < now() - interval '60 seconds';
  delete from match_queue q where q.state = 'matched'
    and (q.updated_at < now() - interval '10 minutes'
      or not exists (select 1 from calls c where c.id = q.matched_call and c.ended_at is null));

  -- لو أنا متطابق بمكالمة لسه شغالة، رجّعها (الطرف اللي لسه داخل المكالمة)
  select * into v_my from match_queue where user_id = v_me for update;
  if v_my.user_id is not null and v_my.state = 'matched' and v_my.matched_call is not null
     and exists (select 1 from calls c where c.id = v_my.matched_call and c.ended_at is null) then
    select display_name, avatar, gender into v_name, v_avatar, v_gender from profiles where id = v_my.matched_partner;
    return jsonb_build_object('status','matched','call_id', v_my.matched_call,
      'i_am_caller', exists(select 1 from calls c where c.id = v_my.matched_call and c.caller = v_me),
      'partner', jsonb_build_object('id', v_my.matched_partner, 'name', v_name, 'avatar', v_avatar, 'gender', v_gender));
  end if;

  -- إنهاء مكالماتي المعلقة القديمة ومنع التزامن
  update calls set ended_at = last_beat + interval '45 seconds',
    seconds = greatest(1, extract(epoch from (last_beat + interval '45 seconds' - started_at))::int)
    where ended_at is null and last_beat < now() - interval '90 seconds' and (caller = v_me or callee = v_me);
  if exists (select 1 from calls where ended_at is null and (caller = v_me or callee = v_me)) then
    raise exception 'فيه مكالمة شغالة بالفعل';
  end if;

  -- سجّلني في الطابور كمنتظر
  insert into match_queue (user_id, mode, state, updated_at)
    values (v_me, p_mode, 'waiting', now())
    on conflict (user_id) do update set mode = excluded.mode, state = 'waiting', matched_call = null, matched_partner = null, updated_at = now();

  -- دوّر على أقدم منتظر مناسب (نفس النوع، مش محظور، مش موقوف، مش في مكالمة، مش نفس الطرف من دقيقتين، ورصيد الدافع يكفي)
  select q.user_id, p.display_name, p.gender, p.avatar into v_cand
  from match_queue q join profiles p on p.id = q.user_id
  where q.state = 'waiting' and q.mode = p_mode and q.user_id <> v_me
    and p.gender in ('male','female') and p.gender <> v_mg
    and coalesce(p.suspended, false) = false
    and not exists (select 1 from blocks b where (b.blocker = v_me and b.blocked = q.user_id) or (b.blocker = q.user_id and b.blocked = v_me))
    and not exists (select 1 from calls c where c.ended_at is null and (c.caller = q.user_id or c.callee = q.user_id))
    and not exists (select 1 from calls c where c.started_at > now() - interval '2 minutes'
        and ((c.caller = v_me and c.callee = q.user_id) or (c.caller = q.user_id and c.callee = v_me)))
    and (not (v_mg = 'male' and p.gender = 'female')
         or coalesce((select credits from balances where user_id = v_me), 0) >= v_rate)
    and (not (p.gender = 'male' and v_mg = 'female')
         or coalesce((select credits from balances where user_id = q.user_id), 0) >= v_rate)
  order by q.updated_at asc
  limit 1
  for update of q skip locked;

  if v_cand.user_id is null then
    return jsonb_build_object('status','waiting');
  end if;

  insert into calls (caller, callee, mode) values (v_me, v_cand.user_id, p_mode) returning id into v_call;
  update match_queue set state = 'matched', matched_call = v_call, matched_partner = v_me, updated_at = now() where user_id = v_cand.user_id;
  update match_queue set state = 'matched', matched_call = v_call, matched_partner = v_cand.user_id, updated_at = now() where user_id = v_me;
  return jsonb_build_object('status','matched','call_id', v_call, 'i_am_caller', true,
    'partner', jsonb_build_object('id', v_cand.user_id, 'name', v_cand.display_name, 'avatar', v_cand.avatar, 'gender', v_cand.gender));
end $function$
;
CREATE OR REPLACE FUNCTION public.match_leave()
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  delete from match_queue where user_id = auth.uid();
end $function$
;
CREATE OR REPLACE FUNCTION public.mod_kick_room(p_room uuid, p_user uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_room_mod(p_room) then raise exception 'مش مشرف'; end if;
  if exists(select 1 from rooms where id = p_room and owner = p_user) and not is_admin() then raise exception 'مينفعش تطرد صاحب الغرفة'; end if;
  delete from room_seats where room_id = p_room and user_id = p_user;
  delete from room_members where room_id = p_room and user_id = p_user;
  insert into room_bans (room_id, user_id, banned_by) values (p_room, p_user, auth.uid()) on conflict do nothing;
end $function$
;
CREATE OR REPLACE FUNCTION public.mod_kick_seat(p_room uuid, p_user uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_room_mod(p_room) then raise exception 'مش مشرف'; end if;
  if exists(select 1 from rooms where id = p_room and owner = p_user) and not is_admin() then raise exception 'مينفعش تنزل صاحب الغرفة'; end if;
  delete from room_seats where room_id = p_room and user_id = p_user;
end $function$
;
CREATE OR REPLACE FUNCTION public.mod_kick_temp(p_room uuid, p_user uuid, p_minutes integer DEFAULT 10)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_room_mod(p_room) then raise exception 'مش مشرف'; end if;
  if exists(select 1 from rooms where id = p_room and owner = p_user) and not is_admin() then raise exception 'مينفعش تنزل صاحب الغرفة'; end if;
  delete from room_bans where room_id = p_room and user_id = p_user;
  insert into room_bans(room_id, user_id, banned_by, until, kind)
  values (p_room, p_user, auth.uid(), now() + make_interval(mins => greatest(1, least(120, coalesce(p_minutes,10)))), 'kick');
  delete from room_seats where room_id = p_room and user_id = p_user;
end $function$
;
CREATE OR REPLACE FUNCTION public.mod_mute_temp(p_room uuid, p_user uuid, p_minutes integer DEFAULT 10)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_room_mod(p_room) then raise exception 'مش مشرف'; end if;
  update room_seats set muted = true, mute_until = now() + make_interval(mins => greatest(1, least(120, coalesce(p_minutes,10))))
   where room_id = p_room and user_id = p_user;
end $function$
;
CREATE OR REPLACE FUNCTION public.mod_set_muted(p_room uuid, p_user uuid, p_muted boolean)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_room_mod(p_room) then raise exception 'مش مشرف'; end if;
  update room_seats set muted = p_muted where room_id = p_room and user_id = p_user;
end $function$
;
CREATE OR REPLACE FUNCTION public.mod_unban(p_room uuid, p_user uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_room_mod(p_room) then raise exception 'مش مشرف'; end if;
  delete from room_bans where room_id = p_room and user_id = p_user;
end $function$
;
CREATE OR REPLACE FUNCTION public.moderate_and_charge_message()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_media boolean; v_g_sender text; v_other uuid; v_g_other text; v_bal int;
declare v_clean text;
begin
  if current_setting('app.gift_msg', true) = '1' then return NEW; end if;
  v_media := coalesce(NEW.body,'') ~ '^\[\[(img|voice):([0-9a-f-]{36}|dm_[0-9a-f-]{36}_[0-9a-f-]{36})/[0-9a-f-]{36}\.(jpg|jpeg|png|webp|webm|m4a|ogg|mp4)\]\]$';
  if v_media then
    if NEW.room not like 'dm\_%' then raise exception 'الوسائط في المحادثات الخاصة فقط'; end if;
    if user_level_rank(NEW.sender) < gate_required(case when NEW.body like '[[img:%' then 'gate_photo' else 'gate_voice_msg' end) and not exists (select 1 from profiles where id = NEW.sender and role = 'admin') then
      raise exception 'هذه الميزة مقفولة حتى يصل مستواك إلى المطلوب';
    end if;
  end if;
  v_clean := case when v_media then '' else lower(coalesce(NEW.body, '')) end;
  if regexp_replace(v_clean, '[^0-9٠-٩۰-۹]', '', 'g') ~ '[0-9٠-٩۰-۹]{8,}' then raise exception 'يُمنع إرسال أرقام الهواتف في المحادثات'; end if;
  if v_clean ~* 'w[\s.\-_]*h[\s.\-_]*a[\s.\-_]*t[\s.\-_]*s[\s.\-_]*a[\s.\-_]*p' or v_clean ~* 't[\s.\-_]*e[\s.\-_]*l[\s.\-_]*e[\s.\-_]*g[\s.\-_]*r[\s.\-_]*a[\s.\-_]*m' or v_clean ~* 'i[\s.\-_]*n[\s.\-_]*s[\s.\-_]*t[\s.\-_]*a[\s.\-_]*g[\s.\-_]*r[\s.\-_]*a[\s.\-_]*m' or v_clean ~* 's[\s.\-_]*n[\s.\-_]*a[\s.\-_]*p[\s.\-_]*c[\s.\-_]*h[\s.\-_]*a[\s.\-_]*t' then raise exception 'يُمنع ذكر أسماء تطبيقات أخرى في المحادثات'; end if;
  if v_clean ~ '(و[\s.\-_]*ا[\s.\-_]*ت[\s.\-_]*س|ت[\s.\-_]*ل[\s.\-_]*ي[\s.\-_]*ج[\s.\-_]*ر[\s.\-_]*ا[\s.\-_]*م|ت[\s.\-_]*ي[\s.\-_]*ل[\s.\-_]*ي[\s.\-_]*ج[\s.\-_]*ر[\s.\-_]*ا[\s.\-_]*م|ا[\s.\-_]*ن[\s.\-_]*س[\s.\-_]*ت[\s.\-_]*(ا|ج)[\s.\-_]*ر[\s.\-_]*ا[\s.\-_]*م|س[\s.\-_]*ن[\s.\-_]*ا[\s.\-_]*ب)' then raise exception 'يُمنع ذكر أسماء تطبيقات أخرى في المحادثات'; end if;
  if v_clean ~ '(خ[\s.\-_]*ر[\s.\-_]*ا|ك[\s.\-_]*س|ز[\s.\-_]*ب|ش[\s.\-_]*ر[\s.\-_]*م[\s.\-_]*و[\s.\-_]*ط|ع[\s.\-_]*ا[\s.\-_]*ر|ق[\s.\-_]*ح[\s.\-_]*ب|f[\s.\-_]*u[\s.\-_]*c[\s.\-_]*k|s[\s.\-_]*h[\s.\-_]*i[\s.\-_]*t|b[\s.\-_]*i[\s.\-_]*t[\s.\-_]*c[\s.\-_]*h)' then raise exception 'يُمنع الكلام الخارج أو الإهانات في المحادثات'; end if;
  if NEW.room like 'dm_%' then
    select gender into v_g_sender from profiles where id = NEW.sender;
    select id into v_other from profiles where id::text = any (string_to_array(substring(NEW.room from 4), '_')) and id <> NEW.sender limit 1;
    if v_other is not null then
      if exists (select 1 from blocks where (blocker = NEW.sender and blocked = v_other) or (blocker = v_other and blocked = NEW.sender)) then
        raise exception 'user blocked';
      end if;
      delete from conversation_hides where room = NEW.room and user_id <> NEW.sender;
      select gender into v_g_other from profiles where id = v_other;
      insert into balances (user_id) values (NEW.sender), (v_other) on conflict (user_id) do nothing;
      if v_g_sender = 'male' and v_g_other = 'female'
         and not (exists (select 1 from follows f1 where f1.follower = NEW.sender and f1.followed = v_other)
                  and exists (select 1 from follows f2 where f2.follower = v_other and f2.followed = NEW.sender)) then
        if use_message_card(NEW.sender) then return NEW; end if; select credits into v_bal from balances where user_id = NEW.sender;
        if v_bal is null or v_bal < rs('dm_cost')::int then raise exception 'لا يوجد رصيد كافٍ للرسائل المدفوعة'; end if;
        update balances set credits = credits - rs('dm_cost')::int, updated_at = now() where user_id = NEW.sender;
        update balances set credits = credits + rs('dm_cost')::int, updated_at = now() where user_id = v_other;
      end if;
    end if;
  end if;
  return NEW;
end $function$
;
;
CREATE OR REPLACE FUNCTION public.my_level_metrics()
 RETURNS TABLE(metric text, value integer)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  select m.metric, public.user_metric(auth.uid(), m.metric) from (values ('call_minutes'),('room_minutes'),('followers'),('support_given'),('support_received'),('activity'),('host_score')) as m(metric);
$function$
;
CREATE OR REPLACE FUNCTION public.my_level_rank()
 RETURNS integer
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  select case when public.is_admin() then 99 else public.user_level_rank(auth.uid()) end;
$function$
;
CREATE OR REPLACE FUNCTION public.notify_dm()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare a uuid; b uuid; recip uuid;
begin
  if NEW.room not like 'dm\_%' escape '\' then return NEW; end if;
  a := nullif(split_part(NEW.room, '_', 2), '')::uuid;
  b := nullif(split_part(NEW.room, '_', 3), '')::uuid;
  if a is null or b is null then return NEW; end if;
  recip := case when NEW.sender = a then b else a end;
  insert into notifications (user_id, kind, body)
  values (recip, 'dm', coalesce(NEW.sender_name, 'حد') || ' بعت لك رسالة');
  return NEW;
end $function$
;
CREATE OR REPLACE FUNCTION public.notify_follow()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare nm text;
begin
  select display_name into nm from profiles where id = NEW.follower;
  insert into notifications (user_id, kind, body)
  values (NEW.followed, 'follow', coalesce(nm, 'حد') || ' بدأ يتابعك');
  return NEW;
end $function$
;
CREATE OR REPLACE FUNCTION public.report_content(p_target uuid, p_type text, p_content_id text, p_reason text DEFAULT ''::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if p_target is null or p_target = auth.uid() then raise exception 'bad target'; end if;
  if p_type not in ('post','comment','photo','user') then raise exception 'bad type'; end if;
  insert into reports (reporter, reported, reason, content_type, content_id) values (auth.uid(), p_target, left(coalesce(p_reason,''), 500), p_type, p_content_id);
end $function$
;
CREATE OR REPLACE FUNCTION public.report_user(p_target uuid, p_reason text DEFAULT ''::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if p_target is null or p_target = auth.uid() then raise exception 'bad target'; end if;
  insert into reports (reporter, reported, reason) values (auth.uid(), p_target, left(coalesce(p_reason,''), 500));
end $function$
;
CREATE OR REPLACE FUNCTION public.rl_calls()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if (select count(*) from calls where caller = NEW.caller and started_at > now() - interval '1 hour') >= 30 then raise exception 'عملت مكالمات كتير في وقت قصير'; end if;
  return NEW;
end $function$
;
CREATE OR REPLACE FUNCTION public.rl_comments()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if (select count(*) from comments where author = NEW.author and created_at > now() - interval '1 hour') >= 40 then raise exception 'علّقت كتير في وقت قصير، استنى شوية'; end if;
  return NEW;
end $function$
;
CREATE OR REPLACE FUNCTION public.rl_messages()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if NEW.room like 'dm_%' and (select count(*) from messages where sender = NEW.sender and created_at > now() - interval '1 minute') >= 30 then raise exception 'بعت رسايل كتير بسرعة، استنى دقيقة'; end if;
  return NEW;
end $function$
;
CREATE OR REPLACE FUNCTION public.rl_posts()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not feature_enabled('posts_enabled') then raise exception 'الميزة متوقفة مؤقتًا'; end if;
  if (select count(*) from posts where author = NEW.author and created_at > now() - interval '1 hour') >= 20 then raise exception 'نشرت بوستات كتير في وقت قصير، استنى شوية'; end if;
  return NEW;
end $function$
;
CREATE OR REPLACE FUNCTION public.room_invite(p_room uuid, p_target uuid)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare r rooms; t profiles; myname text;
begin
  if auth.uid() is null then return 'لازم تسجل دخول'; end if;
  if p_target = auth.uid() then return 'مش ينفع تدعي نفسك'; end if;
  select * into r from rooms where id=p_room;
  if r.id is null then return 'الغرفة مش موجودة'; end if;
  select * into t from profiles where id=p_target;
  if t.id is null then return 'المستخدم مش موجود'; end if;
  if exists (select 1 from blocks b where (b.blocker=auth.uid() and b.blocked=p_target) or (b.blocker=p_target and b.blocked=auth.uid())) then return 'مش متاح'; end if;
  if exists (select 1 from room_bans b where b.room_id=p_room and b.user_id=p_target and (b.until is null or b.until > now())) then return 'مش متاح'; end if;
  if exists (select 1 from notifications n where n.user_id=p_target and n.kind='room_invite' and n.room=p_room and n.from_id=auth.uid() and n.created_at > now() - interval '5 minutes') then return 'بعتهاله بالفعل'; end if;
  select display_name into myname from profiles where id=auth.uid();
  insert into notifications(user_id, kind, body, room, from_id) values (p_target, 'room_invite', coalesce(myname,'حد') || ' بيدعوك لغرفة «' || r.name || '»', p_room, auth.uid());
  return 'ok';
end $function$
;
CREATE OR REPLACE FUNCTION public.room_invite_candidates(p_room uuid)
 RETURNS TABLE(id uuid, display_name text, gender text)
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  select p.id, p.display_name, p.gender
  from profiles p
  where p.id <> auth.uid()
    and not exists (select 1 from blocks b where (b.blocker=auth.uid() and b.blocked=p.id) or (b.blocker=p.id and b.blocked=auth.uid()))
    and (exists (select 1 from follows f where f.follower=auth.uid() and f.followed=p.id)
      or exists (select 1 from follows f where f.follower=p.id and f.followed=auth.uid()))
  order by p.display_name limit 100;
$function$
;
CREATE OR REPLACE FUNCTION public.room_members_list(p_room uuid)
 RETURNS TABLE(user_id uuid, name text, avatar text, seat integer, is_owner boolean, is_mod boolean, joined_at timestamp with time zone)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  select m.user_id, coalesce(p.display_name, 'مستخدم')::text, coalesce(p.avatar, '')::text,
         (select s.seat from public.room_seats s where s.room_id = m.room_id and s.user_id = m.user_id),
         (r.owner = m.user_id),
         exists (select 1 from public.room_mods mo where mo.room_id = m.room_id and mo.user_id = m.user_id),
         m.joined_at
  from public.room_members m
  join public.rooms r on r.id = m.room_id
  left join public.profiles p on p.id = m.user_id
  where m.room_id = p_room
    and (exists (select 1 from public.room_members mm where mm.room_id = p_room and mm.user_id = auth.uid())
         or public.is_room_mod(p_room))
  order by (r.owner = m.user_id) desc, m.joined_at asc
  limit 200;
$function$
;
CREATE OR REPLACE FUNCTION public.room_mod_add(p_room uuid, p_user uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not (is_admin() or exists(select 1 from rooms where id = p_room and owner = auth.uid())) then raise exception 'مش صاحب الغرفة'; end if;
  insert into room_mods (room_id, user_id, granted_by) values (p_room, p_user, auth.uid()) on conflict do nothing;
end $function$
;
CREATE OR REPLACE FUNCTION public.room_mod_remove(p_room uuid, p_user uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not (is_admin() or exists(select 1 from rooms where id = p_room and owner = auth.uid())) then raise exception 'مش صاحب الغرفة'; end if;
  delete from room_mods where room_id = p_room and user_id = p_user;
end $function$
;
CREATE OR REPLACE FUNCTION public.room_state_set(p_room uuid, p_chat_min integer DEFAULT 0, p_mic_min integer DEFAULT 0)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_room_mod(p_room) then raise exception 'مش مشرف'; end if;
  insert into room_state(room_id, chat_locked_until, mic_locked_until, set_by, updated_at)
  values (p_room,
          case when coalesce(p_chat_min,0) > 0 then now() + make_interval(mins => least(240, p_chat_min)) else null end,
          case when coalesce(p_mic_min,0) > 0 then now() + make_interval(mins => least(240, p_mic_min)) else null end,
          auth.uid(), now())
  on conflict (room_id) do update set
    chat_locked_until = case when coalesce(p_chat_min,0) > 0 then now() + make_interval(mins => least(240, p_chat_min)) else null end,
    mic_locked_until = case when coalesce(p_mic_min,0) > 0 then now() + make_interval(mins => least(240, p_mic_min)) else null end,
    set_by = auth.uid(), updated_at = now();
end $function$
;
CREATE OR REPLACE FUNCTION public.rooms_list()
 RETURNS TABLE(id uuid, name text, seats integer, info text, entry_price integer, has_password boolean, owner uuid, image text, support bigint, members integer, is_member boolean, created_at timestamp with time zone)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  select r.id, r.name, r.seats, coalesce(r.info, '')::text, r.entry_price, r.has_password,
         r.owner, r.image, r.support,
         (select count(*)::int from public.room_members m where m.room_id = r.id),
         exists (select 1 from public.room_members m2 where m2.room_id = r.id and m2.user_id = auth.uid()),
         r.created_at
  from public.rooms r
  where r.enabled and public.feature_enabled('rooms_enabled')
  order by r.support desc, r.created_at desc;
$function$
;
CREATE OR REPLACE FUNCTION public.search_users(p_q text)
 RETURNS TABLE(id uuid, display_name text, gender text, region text, avatar text, user_code bigint)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  select p.id, p.display_name, p.gender, p.region, p.avatar, p.user_code
  from profiles p
  where coalesce(p.suspended, false) = false
    and p.id <> auth.uid()
    and length(coalesce(p_q, '')) >= 1
    and (p.display_name ilike '%' || p_q || '%' or p.user_code::text = trim(p_q))
  order by p.display_name
  limit 30;
$function$
;
CREATE OR REPLACE FUNCTION public.seat_lock_set(p_room uuid, p_seat integer, p_kind text, p_password text DEFAULT NULL::text, p_level integer DEFAULT 0)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare r rooms%rowtype;
begin
  if not is_room_mod(p_room) then raise exception 'مش مشرف'; end if;
  select * into r from rooms where id = p_room;
  if not found then raise exception 'الغرفة مش موجودة'; end if;
  if p_seat < 0 or p_seat >= r.seats then raise exception 'مقعد غلط'; end if;
  if p_kind is null or p_kind = '' then
    delete from seat_locks where room_id = p_room and seat = p_seat;
    return;
  end if;
  insert into seat_locks(room_id, seat, kind, password, level)
  values (p_room, p_seat, p_kind,
          case when p_kind = 'password' then left(coalesce(p_password,''),60) else null end,
          case when p_kind = 'level' then greatest(0, coalesce(p_level,0)) else null end)
  on conflict (room_id, seat) do update set kind=excluded.kind, password=excluded.password, level=excluded.level;
end $function$
;
CREATE OR REPLACE FUNCTION public.send_gift(p_gift text, p_scope text, p_room uuid, p_receiver uuid)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_me uuid := auth.uid(); v_g gift_catalog%rowtype; v_bal int; v_to uuid; v_name text; v_msg_room text; v_label text;
begin
  if v_me is null then raise exception 'not authenticated'; end if;
  if is_effectively_suspended(v_me) then raise exception 'حسابك موقوف'; end if;
  select * into v_g from gift_catalog where id = p_gift and active;
  if not found then raise exception 'الهدية غير متاحة'; end if;
  if p_scope not in ('dm','room','seat') then raise exception 'نوع الإرسال غير صحيح'; end if;
  if p_scope = 'room' then
    if not exists (select 1 from room_members m where m.room_id = p_room and m.user_id = v_me) then raise exception 'ادخل الغرفة أولًا'; end if;
    select owner into v_to from rooms where id = p_room and enabled;
    if not found then raise exception 'الغرفة غير موجودة'; end if;
    v_msg_room := 'rm_' || p_room::text; v_label := 'للغرفة كلها';
  elsif p_scope = 'seat' then
    if not exists (select 1 from room_members m where m.room_id = p_room and m.user_id = v_me) then raise exception 'ادخل الغرفة أولًا'; end if;
    if not exists (select 1 from room_seats s where s.room_id = p_room and s.user_id = p_receiver) then raise exception 'هذا الشخص ليس على المايك'; end if;
    v_to := p_receiver; v_msg_room := 'rm_' || p_room::text;
    select display_name into v_label from profiles where id = p_receiver; v_label := 'لـ ' || coalesce(v_label,'مستخدم');
  else
    v_to := p_receiver; p_room := null;
    v_msg_room := 'dm_' || (select string_agg(x::text, '_' order by x::text collate "C") from unnest(array[v_me, p_receiver]) x);
    select display_name into v_label from profiles where id = p_receiver; v_label := 'لـ ' || coalesce(v_label,'مستخدم');
  end if;
  if v_to is null then raise exception 'لا يوجد مستلم للهدية'; end if;
  if v_to = v_me then raise exception 'لا يمكنك إرسال هدية لنفسك'; end if;
  if exists (select 1 from blocks where (blocker = v_me and blocked = v_to) or (blocker = v_to and blocked = v_me)) then raise exception 'user blocked'; end if;
  insert into balances (user_id, credits) values (v_me, rs('starting_balance')::int), (v_to, rs('starting_balance')::int) on conflict (user_id) do nothing;
  select credits into v_bal from balances where user_id = v_me for update;
  if v_bal < v_g.price then raise exception 'رصيدك التجريبي غير كافٍ'; end if;
  update balances set credits = credits - v_g.price, updated_at = now() where user_id = v_me;
  update balances set credits = credits + v_g.price, updated_at = now() where user_id = v_to;
  insert into gifts (sender, receiver, gift_name, cost, room_id) values (v_me, v_to, v_g.name_ar, v_g.price, p_room);
  select display_name into v_name from profiles where id = v_me;
  perform set_config('app.gift_msg', '1', true);
  insert into messages (room, sender, sender_name, body) values (v_msg_room, v_me, coalesce(v_name,'مستخدم'), 'هدية: ' || v_g.name_ar || ' ' || v_label);
  if p_scope in ('room','seat') then
    insert into notifications (user_id, kind, body, room) values (v_to, 'gift', coalesce(v_name,'مستخدم') || ' بعت هدية: ' || v_g.name_ar || ' ' || v_label, p_room);
  end if;
  return v_bal - v_g.price;
end $function$
;
;
CREATE OR REPLACE FUNCTION public.set_seat_muted(p_room uuid, p_muted boolean)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  update room_seats set muted = p_muted where room_id = p_room and user_id = auth.uid();
end $function$
;
CREATE OR REPLACE FUNCTION public.start_call(p_callee uuid)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_caller uuid := auth.uid();
declare v_g_caller text; v_g_callee text; v_call uuid; v_bal int;
begin
  if v_caller is null then raise exception 'not authenticated'; end if;
  if v_caller = p_callee then raise exception 'cannot call yourself'; end if;
  select gender into v_g_caller from profiles where id = v_caller;
  select gender into v_g_callee from profiles where id = p_callee;
  if exists (select 1 from blocks where (blocker = v_caller and blocked = p_callee) or (blocker = p_callee and blocked = v_caller)) then
    raise exception 'user blocked';
  end if;
  insert into balances (user_id) values (v_caller) on conflict (user_id) do nothing;
  if v_g_caller = 'male' and v_g_callee = 'female' then
    select credits into v_bal from balances where user_id = v_caller;
    if v_bal < 1 then raise exception 'insufficient test credits'; end if;
  end if;
  insert into calls (caller, callee) values (v_caller, p_callee) returning id into v_call;
  return v_call;
end $function$
;
CREATE OR REPLACE FUNCTION public.start_call(p_callee uuid, p_mode text DEFAULT 'voice'::text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_caller uuid := auth.uid();
declare v_g_caller text; v_g_callee text; v_call uuid; v_bal int; v_rate int; v_dnd boolean; v_payer uuid;
begin
  if v_caller is null then raise exception 'not authenticated'; end if;
  if v_caller = p_callee then raise exception 'cannot call yourself'; end if;
  if p_mode not in ('voice','video') then raise exception 'bad mode'; end if;
  if user_level_rank(v_caller) < gate_required(case when p_mode = 'video' then 'gate_video_call' else 'gate_voice_call' end) and not exists (select 1 from profiles where id = v_caller and role = 'admin') then raise exception 'الميزة دي مقفولة لحد ما مستواك يوصل للمطلوب'; end if;
  select gender into v_g_caller from profiles where id = v_caller;
  select gender, dnd into v_g_callee, v_dnd from profiles where id = p_callee;
  if exists (select 1 from blocks where (blocker = v_caller and blocked = p_callee) or (blocker = p_callee and blocked = v_caller)) then
    raise exception 'user blocked';
  end if;
  if v_dnd then raise exception 'المستخدم غير متاح دلوقتي (وضع عدم الإزعاج)'; end if;
  -- إنهاء أي مكالمات معلقة (أطرافها اختفت) للطرفين قبل بدء مكالمة جديدة
  update calls set ended_at = last_beat + interval '45 seconds',
    seconds = greatest(1, extract(epoch from (last_beat + interval '45 seconds' - started_at))::int)
    where ended_at is null and last_beat < now() - interval '90 seconds'
      and (caller = v_caller or callee = v_caller or caller = p_callee or callee = p_callee);
  if exists (select 1 from calls where ended_at is null and (caller = v_caller or callee = v_caller or caller = p_callee or callee = p_callee)) then
    raise exception 'فيه مكالمة شغالة بالفعل';
  end if;
  insert into balances (user_id) values (v_caller), (p_callee) on conflict (user_id) do nothing;
  v_rate := case when p_mode = 'video' then 100 else 50 end;
  -- الدافع هو الطرف الذكر لو الطرف التاني أنثى
  if v_g_caller = 'male' and v_g_callee = 'female' then v_payer := v_caller;
  elsif v_g_callee = 'male' and v_g_caller = 'female' then v_payer := p_callee;
  else v_payer := null; end if;
  if v_payer is not null then
    select credits into v_bal from balances where user_id = v_payer;
    if coalesce(v_bal, 0) < v_rate then raise exception 'الرصيد التجريبي مش كفاية'; end if;
  end if;
  insert into calls (caller, callee, mode) values (v_caller, p_callee, p_mode) returning id into v_call;
  return v_call;
end $function$
;
CREATE OR REPLACE FUNCTION public.support_room(p_room uuid, p_amount integer)
 RETURNS bigint
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_me uuid := auth.uid(); v_bal int; v_owner uuid; v_total bigint;
begin
  if v_me is null then raise exception 'not authenticated'; end if;
  if public.is_effectively_suspended(v_me) then raise exception 'حسابك موقوف'; end if;
  if p_amount is null or p_amount <= 0 then raise exception 'مبلغ الدعم غير صحيح'; end if;
  if p_amount > rs('support_max')::int then raise exception 'الحد الأقصى للدعم في المرة الواحدة'; end if;
  select r.owner, r.support into v_owner, v_total from public.rooms r where r.id = p_room and r.enabled;
  if not found then raise exception 'الغرفة غير موجودة'; end if;
  if not exists (select 1 from public.room_members m where m.room_id = p_room and m.user_id = v_me) then
    raise exception 'ادخل الغرفة أولًا ثم ادعمها';
  end if;
  insert into public.balances (user_id, credits) values (v_me, 10000) on conflict (user_id) do nothing;
  select b.credits into v_bal from public.balances b where b.user_id = v_me for update;
  if v_bal < p_amount then raise exception 'رصيدك التجريبي مش كفاية'; end if;
  update public.balances set credits = credits - p_amount where user_id = v_me;
  if v_owner is not null and v_owner <> v_me then
    insert into public.balances (user_id, credits) values (v_owner, 10000) on conflict (user_id) do nothing;
    update public.balances set credits = credits + p_amount where user_id = v_owner;
  end if;
  update public.profiles set supporter_points = supporter_points + p_amount where id = v_me;
  insert into public.gifts (sender, receiver, gift_name, cost, room_id)
    values (v_me, coalesce(v_owner, v_me), 'دعم الغرفة', p_amount, p_room);
  update public.rooms set support = support + p_amount where id = p_room returning support into v_total;
  return v_total;
end $function$
;
;
CREATE OR REPLACE FUNCTION public.take_seat(p_room uuid, p_seat integer, p_password text DEFAULT NULL::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare r rooms%rowtype; l seat_locks%rowtype; myrank int;
begin
  if is_effectively_suspended(auth.uid()) then raise exception 'حسابك موقوف'; end if;
  select * into r from rooms where id = p_room and enabled;
  if not found then raise exception 'الغرفة مش موجودة'; end if;
  if exists(select 1 from room_bans where room_id = p_room and user_id = auth.uid() and (until is null or until > now())) then
    raise exception 'ممنوع تقعد في الغرفة دي لحد ما المدة تخلص';
  end if;
  if p_seat < 0 or p_seat >= r.seats then raise exception 'مقعد غلط'; end if;
  select * into l from seat_locks where room_id = p_room and seat = p_seat;
  if found then
    if l.kind = 'password' and coalesce(p_password,'') <> coalesce(l.password,'') then
      raise exception 'المقعد ده مقفول بكلمة سر';
    end if;
    if l.kind = 'level' then
      select coalesce(my_level_rank(),0) into myrank;
      if myrank < coalesce(l.level,0) then
        raise exception 'المقعد ده لمستوى % أو أعلى', coalesce(l.level,0);
      end if;
    end if;
  end if;
  delete from room_seats where room_id = p_room and user_id = auth.uid();
  insert into room_seats (room_id, seat, user_id) values (p_room, p_seat, auth.uid());
exception when unique_violation then
  raise exception 'المقعد ده اتاخد';
end $function$
;
CREATE OR REPLACE FUNCTION public.toggle_like(p_post uuid)
 RETURNS boolean
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare liked boolean;
begin
  if is_effectively_suspended(auth.uid()) then raise exception 'حسابك موقوف'; end if;
  delete from post_likes where post_id = p_post and user_id = auth.uid();
  if not found then
    insert into post_likes (post_id, user_id) values (p_post, auth.uid()) on conflict do nothing;
    liked := true;
  else
    liked := false;
  end if;
  return liked;
end $function$
;
CREATE OR REPLACE FUNCTION public.unblock_user(p_target uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  delete from blocks where blocker = auth.uid() and blocked = p_target;
end $function$
;
CREATE OR REPLACE FUNCTION public.unfollow_user(p_target uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  delete from follows where follower = auth.uid() and followed = p_target;
end $function$
;
CREATE OR REPLACE FUNCTION public.update_my_room(p_room uuid, p_name text DEFAULT NULL::text, p_image text DEFAULT NULL::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare r rooms%rowtype; v_name text;
begin
  select * into r from rooms where id = p_room;
  if not found then raise exception 'الغرفة مش موجودة'; end if;
  if r.owner is distinct from auth.uid() and not is_admin() then raise exception 'not your room'; end if;
  v_name := trim(coalesce(p_name, r.name));
  if length(v_name) < 2 or length(v_name) > 40 then raise exception 'اسم الغرفة لازم يكون من 2 لـ 40 حرف'; end if;
  if p_image is not null and p_image <> '' and length(p_image) > 200000 then raise exception 'الصورة كبيرة، اختار صورة أصغر'; end if;
  update rooms set name = v_name, image = coalesce(nullif(p_image, ''), image) where id = p_room;
end $function$
;
CREATE OR REPLACE FUNCTION public.user_level_rank(p_user uuid)
 RETURNS integer
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  select coalesce(max(rank), 0) from public.get_user_levels(array[p_user]);
$function$
;
CREATE OR REPLACE FUNCTION public.user_metric(p_user uuid, p_metric text)
 RETURNS integer
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  select case p_metric
    when 'call_minutes' then (select coalesce(sum(c.seconds),0)::int / 60 from calls c where c.caller = p_user or c.callee = p_user)
    when 'room_minutes' then (select coalesce(sum(t.minutes),0)::int from room_time t where t.user_id = p_user)
    when 'followers' then (select count(*)::int from follows f where f.followed = p_user)
    when 'support_given' then (select coalesce(sum(g.cost),0)::int from gifts g where g.sender = p_user)
    when 'support_received' then (select coalesce(sum(g.cost),0)::int from gifts g where g.receiver = p_user and g.sender <> p_user)
    when 'activity' then (select coalesce(sum(t.minutes),0)::int from room_time t where t.user_id = p_user) + (select count(*)::int from follows f where f.followed = p_user)
    when 'host_score' then (select coalesce(sum(g.cost),0)::int from gifts g where g.receiver = p_user and g.sender <> p_user) + (select coalesce(sum(t.minutes),0)::int from room_time t where t.user_id = p_user) + (select count(*)::int from follows f where f.followed = p_user)
    else 0 end;
$function$
;

-- 6. triggers
CREATE TRIGGER calls_check_suspended BEFORE INSERT ON public.calls FOR EACH ROW EXECUTE FUNCTION check_caller_not_suspended();
CREATE TRIGGER calls_rl BEFORE INSERT ON public.calls FOR EACH ROW EXECUTE FUNCTION rl_calls();
CREATE TRIGGER comments_rl BEFORE INSERT ON public.comments FOR EACH ROW EXECUTE FUNCTION rl_comments();
CREATE TRIGGER follows_notify AFTER INSERT ON public.follows FOR EACH ROW EXECUTE FUNCTION notify_follow();
CREATE TRIGGER messages_check_suspended BEFORE INSERT ON public.messages FOR EACH ROW EXECUTE FUNCTION check_sender_not_suspended();
CREATE TRIGGER messages_notify AFTER INSERT ON public.messages FOR EACH ROW EXECUTE FUNCTION notify_dm();
CREATE TRIGGER messages_rl BEFORE INSERT ON public.messages FOR EACH ROW EXECUTE FUNCTION rl_messages();
CREATE TRIGGER trg_block_locked_room_chat BEFORE INSERT ON public.messages FOR EACH ROW EXECUTE FUNCTION block_locked_room_chat();
CREATE TRIGGER trg_moderate_message BEFORE INSERT ON public.messages FOR EACH ROW EXECUTE FUNCTION moderate_and_charge_message();
CREATE TRIGGER posts_rl BEFORE INSERT ON public.posts FOR EACH ROW EXECUTE FUNCTION rl_posts();
CREATE TRIGGER trg_block_mic_locked BEFORE INSERT ON public.room_seats FOR EACH ROW EXECUTE FUNCTION block_mic_when_locked();
CREATE TRIGGER trg_ensure_balance AFTER INSERT ON auth.users FOR EACH ROW EXECUTE FUNCTION ensure_balance();

-- 7. row level security and policies
alter table dm_reads enable row level security;
alter table room_mods enable row level security;
alter table profiles enable row level security;
alter table messages enable row level security;
alter table balances enable row level security;
alter table blocks enable row level security;
alter table calls enable row level security;
alter table follows enable row level security;
alter table conversation_hides enable row level security;
alter table app_settings enable row level security;
alter table reports enable row level security;
alter table posts enable row level security;
alter table comments enable row level security;
alter table album_photos enable row level security;
alter table rooms enable row level security;
alter table room_seats enable row level security;
alter table notifications enable row level security;
alter table room_bans enable row level security;
alter table room_members enable row level security;
alter table post_likes enable row level security;
alter table user_level_overrides enable row level security;
alter table gifts enable row level security;
alter table room_time enable row level security;
alter table agencies enable row level security;
alter table match_queue enable row level security;
alter table levels enable row level security;
alter table themes enable row level security;
alter table user_presence enable row level security;
alter table gift_catalog enable row level security;
alter table greetings enable row level security;
alter table room_state enable row level security;
alter table seat_locks enable row level security;
create policy "album delete own" on public.album_photos as permissive for delete to public using ((owner = auth.uid()));
create policy "album insert own" on public.album_photos as permissive for insert to public with check (((owner = auth.uid()) AND (NOT is_effectively_suspended(auth.uid()))));
create policy "album read followers" on public.album_photos as permissive for select to public using (((NOT hidden) AND ((owner = auth.uid()) OR is_admin() OR (EXISTS ( SELECT 1
   FROM follows f
  WHERE ((f.follower = auth.uid()) AND (f.followed = album_photos.owner)))))));
create policy "settings read" on public.app_settings as permissive for select to public using (true);
create policy "read own balance" on public.balances as permissive for select to authenticated using ((auth.uid() = user_id));
create policy "own blocks" on public.blocks as permissive for all to authenticated using ((auth.uid() = blocker)) with check ((auth.uid() = blocker));
create policy "calls read own" on public.calls as permissive for select to public using (((caller = auth.uid()) OR (callee = auth.uid())));
create policy "read own calls" on public.calls as permissive for select to authenticated using (((auth.uid() = caller) OR (auth.uid() = callee)));
create policy "comments delete" on public.comments as permissive for delete to public using (((author = auth.uid()) OR (EXISTS ( SELECT 1
   FROM posts p
  WHERE ((p.id = comments.post_id) AND (p.author = auth.uid()))))));
create policy "comments insert own" on public.comments as permissive for insert to public with check (((author = auth.uid()) AND (NOT is_effectively_suspended(auth.uid()))));
create policy "comments read" on public.comments as permissive for select to public using ((NOT hidden));
create policy "hides own" on public.conversation_hides as permissive for all to public using ((user_id = auth.uid())) with check ((user_id = auth.uid()));
create policy "reads own" on public.dm_reads as permissive for all to public using ((user_id = auth.uid())) with check ((user_id = auth.uid()));
create policy "follows delete own" on public.follows as permissive for delete to public using ((follower = auth.uid()));
create policy "follows insert own" on public.follows as permissive for insert to public with check (((follower = auth.uid()) AND (followed <> auth.uid())));
create policy "follows read own" on public.follows as permissive for select to public using (((follower = auth.uid()) OR (followed = auth.uid())));
create policy "gift_catalog read" on public.gift_catalog as permissive for select to public using ((active OR is_admin()));
create policy "users see own gifts" on public.gifts as permissive for select to authenticated using (((auth.uid() = sender) OR (auth.uid() = receiver)));
create policy "greetings read" on public.greetings as permissive for select to public using ((active OR is_admin()));
create policy "levels read" on public.levels as permissive for select to authenticated using (true);
create policy "insert own messages" on public.messages as permissive for insert to authenticated with check ((auth.uid() = sender));
create policy "messages readable by members" on public.messages as permissive for select to authenticated using ((((room ~~ like_escape('dm\_%'::text, '\'::text)) AND (room ~~ (('%'::text || (auth.uid())::text) || '%'::text))) OR ((room !~~ like_escape('dm\_%'::text, '\'::text)) AND (room !~~ like_escape('rm\_%'::text, '\'::text))) OR ((room ~~ like_escape('rm\_%'::text, '\'::text)) AND (EXISTS ( SELECT 1
   FROM room_members m
  WHERE ((m.room_id = (NULLIF(SUBSTRING(messages.room FROM 4), ''::text))::uuid) AND (m.user_id = auth.uid())))))));
create policy "notif read own" on public.notifications as permissive for select to authenticated using ((user_id = auth.uid()));
create policy "notif update own" on public.notifications as permissive for update to authenticated using ((user_id = auth.uid())) with check ((user_id = auth.uid()));
create policy "likes read own" on public.post_likes as permissive for select to authenticated using ((user_id = auth.uid()));
create policy "posts delete own" on public.posts as permissive for delete to public using ((author = auth.uid()));
create policy "posts insert own" on public.posts as permissive for insert to public with check (((author = auth.uid()) AND (NOT is_effectively_suspended(auth.uid()))));
create policy "posts read" on public.posts as permissive for select to public using ((NOT hidden));
create policy "insert own profile" on public.profiles as permissive for insert to authenticated with check ((auth.uid() = id));
create policy "profiles readable by members" on public.profiles as permissive for select to authenticated using (true);
create policy "update own profile" on public.profiles as permissive for update to authenticated using ((auth.uid() = id));
create policy "insert own reports" on public.reports as permissive for insert to authenticated with check ((auth.uid() = reporter));
create policy "room_bans read" on public.room_bans as permissive for select to authenticated using (true);
create policy "room_members read own" on public.room_members as permissive for select to authenticated using (((user_id = auth.uid()) OR is_room_mod(room_id)));
create policy "room_mods read" on public.room_mods as permissive for select to authenticated using (true);
create policy "room_seats read" on public.room_seats as permissive for select to authenticated using (true);
create policy room_state_read on public.room_state as permissive for select to authenticated using (true);
create policy "rooms read" on public.rooms as permissive for select to public using (((enabled AND feature_enabled('rooms_enabled'::text)) OR is_admin()));
create policy seat_locks_read on public.seat_locks as permissive for select to authenticated using (true);
create policy "themes read" on public.themes as permissive for select to public using (active);
create policy "ulo admin read" on public.user_level_overrides as permissive for select to authenticated using (is_admin());
create policy up_self_insert on public.user_presence as permissive for insert to authenticated with check ((auth.uid() = user_id));
create policy up_self_update on public.user_presence as permissive for update to authenticated using ((auth.uid() = user_id)) with check ((auth.uid() = user_id));
create policy up_visible on public.user_presence as permissive for select to authenticated using (((auth.uid() = user_id) OR (NOT (EXISTS ( SELECT 1
   FROM profiles p
  WHERE ((p.id = user_presence.user_id) AND COALESCE(p.hide_last_seen, false)))))));
create policy "dm-media delete own" on storage.objects as permissive for delete to authenticated using (((bucket_id = 'dm-media'::text) AND ((storage.foldername(name))[1] = (auth.uid())::text)));
create policy "dm-media insert own" on storage.objects as permissive for insert to authenticated with check (((bucket_id = 'dm-media'::text) AND ((storage.foldername(name))[1] = (auth.uid())::text)));
create policy "dm-media read authed" on storage.objects as permissive for select to authenticated using ((bucket_id = 'dm-media'::text));
create policy "img delete own folder" on storage.objects as permissive for delete to public using (((bucket_id = ANY (ARRAY['post-images'::text, 'album-photos'::text])) AND ((storage.foldername(name))[1] = (auth.uid())::text)));
create policy "img insert own folder" on storage.objects as permissive for insert to public with check (((bucket_id = ANY (ARRAY['post-images'::text, 'album-photos'::text])) AND ((storage.foldername(name))[1] = (auth.uid())::text)));

-- 8. table and function permissions
grant REFERENCES, TRIGGER, TRUNCATE on table public.agencies to anon;
grant REFERENCES, TRIGGER, TRUNCATE on table public.agencies to authenticated;
grant REFERENCES, TRIGGER, TRUNCATE on table public.agencies to service_role;
grant REFERENCES, TRIGGER, TRUNCATE on table public.album_photos to anon;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE on table public.album_photos to authenticated;
grant REFERENCES, TRIGGER, TRUNCATE on table public.album_photos to service_role;
grant REFERENCES, TRIGGER, TRUNCATE on table public.app_settings to anon;
grant REFERENCES, SELECT, TRIGGER, TRUNCATE on table public.app_settings to authenticated;
grant REFERENCES, TRIGGER, TRUNCATE on table public.app_settings to service_role;
grant REFERENCES, TRIGGER, TRUNCATE on table public.balances to anon;
grant REFERENCES, SELECT, TRIGGER, TRUNCATE on table public.balances to authenticated;
grant REFERENCES, TRIGGER, TRUNCATE on table public.balances to service_role;
grant REFERENCES, TRIGGER, TRUNCATE on table public.blocks to anon;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE on table public.blocks to authenticated;
grant REFERENCES, TRIGGER, TRUNCATE on table public.blocks to service_role;
grant REFERENCES, TRIGGER, TRUNCATE on table public.calls to anon;
grant REFERENCES, SELECT, TRIGGER, TRUNCATE on table public.calls to authenticated;
grant REFERENCES, TRIGGER, TRUNCATE on table public.calls to service_role;
grant REFERENCES, TRIGGER, TRUNCATE on table public.comments to anon;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE on table public.comments to authenticated;
grant REFERENCES, TRIGGER, TRUNCATE on table public.comments to service_role;
grant REFERENCES, TRIGGER, TRUNCATE on table public.conversation_hides to anon;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE on table public.conversation_hides to authenticated;
grant REFERENCES, TRIGGER, TRUNCATE on table public.conversation_hides to service_role;
grant REFERENCES, TRIGGER, TRUNCATE on table public.dm_reads to anon;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.dm_reads to authenticated;
grant REFERENCES, TRIGGER, TRUNCATE on table public.dm_reads to service_role;
grant REFERENCES, TRIGGER, TRUNCATE on table public.follows to anon;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE on table public.follows to authenticated;
grant REFERENCES, TRIGGER, TRUNCATE on table public.follows to service_role;
grant REFERENCES, SELECT, TRIGGER, TRUNCATE on table public.gift_catalog to anon;
grant REFERENCES, SELECT, TRIGGER, TRUNCATE on table public.gift_catalog to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.gift_catalog to service_role;
grant REFERENCES, TRIGGER, TRUNCATE on table public.gifts to anon;
grant INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE on table public.gifts to authenticated;
grant REFERENCES, TRIGGER, TRUNCATE on table public.gifts to service_role;
grant REFERENCES, SELECT, TRIGGER, TRUNCATE on table public.greetings to anon;
grant REFERENCES, SELECT, TRIGGER, TRUNCATE on table public.greetings to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.greetings to service_role;
grant REFERENCES, TRIGGER, TRUNCATE on table public.levels to anon;
grant REFERENCES, SELECT, TRIGGER, TRUNCATE on table public.levels to authenticated;
grant REFERENCES, TRIGGER, TRUNCATE on table public.levels to service_role;
grant REFERENCES, TRIGGER, TRUNCATE on table public.match_queue to service_role;
grant REFERENCES, TRIGGER, TRUNCATE on table public.messages to anon;
grant INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE on table public.messages to authenticated;
grant REFERENCES, TRIGGER, TRUNCATE on table public.messages to service_role;
grant REFERENCES, TRIGGER, TRUNCATE on table public.notifications to anon;
grant REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.notifications to authenticated;
grant REFERENCES, TRIGGER, TRUNCATE on table public.notifications to service_role;
grant REFERENCES, TRIGGER, TRUNCATE on table public.post_likes to anon;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE on table public.post_likes to authenticated;
grant REFERENCES, TRIGGER, TRUNCATE on table public.post_likes to service_role;
grant REFERENCES, TRIGGER, TRUNCATE on table public.posts to anon;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE on table public.posts to authenticated;
grant REFERENCES, TRIGGER, TRUNCATE on table public.posts to service_role;
grant REFERENCES, TRIGGER, TRUNCATE on table public.profiles to anon;
grant INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.profiles to authenticated;
grant REFERENCES, TRIGGER, TRUNCATE on table public.profiles to service_role;
grant REFERENCES, TRIGGER, TRUNCATE on table public.reports to anon;
grant INSERT, REFERENCES, TRIGGER, TRUNCATE on table public.reports to authenticated;
grant REFERENCES, TRIGGER, TRUNCATE on table public.reports to service_role;
grant REFERENCES, TRIGGER, TRUNCATE on table public.room_bans to anon;
grant REFERENCES, SELECT, TRIGGER, TRUNCATE on table public.room_bans to authenticated;
grant REFERENCES, TRIGGER, TRUNCATE on table public.room_bans to service_role;
grant REFERENCES, TRIGGER, TRUNCATE on table public.room_members to anon;
grant REFERENCES, SELECT, TRIGGER, TRUNCATE on table public.room_members to authenticated;
grant REFERENCES, TRIGGER, TRUNCATE on table public.room_members to service_role;
grant REFERENCES, TRIGGER, TRUNCATE on table public.room_mods to anon;
grant REFERENCES, SELECT, TRIGGER, TRUNCATE on table public.room_mods to authenticated;
grant REFERENCES, TRIGGER, TRUNCATE on table public.room_mods to service_role;
grant REFERENCES, TRIGGER, TRUNCATE on table public.room_seats to anon;
grant REFERENCES, SELECT, TRIGGER, TRUNCATE on table public.room_seats to authenticated;
grant REFERENCES, TRIGGER, TRUNCATE on table public.room_seats to service_role;
grant REFERENCES, TRIGGER, TRUNCATE on table public.room_state to anon;
grant REFERENCES, SELECT, TRIGGER, TRUNCATE on table public.room_state to authenticated;
grant REFERENCES, TRIGGER, TRUNCATE on table public.room_state to service_role;
grant REFERENCES, TRIGGER, TRUNCATE on table public.room_time to service_role;
grant REFERENCES, TRIGGER, TRUNCATE on table public.rooms to anon;
grant REFERENCES, TRIGGER, TRUNCATE on table public.rooms to authenticated;
grant REFERENCES, TRIGGER, TRUNCATE on table public.rooms to service_role;
grant REFERENCES, TRIGGER, TRUNCATE on table public.seat_locks to anon;
grant REFERENCES, SELECT, TRIGGER, TRUNCATE on table public.seat_locks to authenticated;
grant REFERENCES, TRIGGER, TRUNCATE on table public.seat_locks to service_role;
grant REFERENCES, SELECT, TRIGGER, TRUNCATE on table public.themes to anon;
grant REFERENCES, SELECT, TRIGGER, TRUNCATE on table public.themes to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.themes to service_role;
grant REFERENCES, TRIGGER, TRUNCATE on table public.user_level_overrides to anon;
grant REFERENCES, SELECT, TRIGGER, TRUNCATE on table public.user_level_overrides to authenticated;
grant REFERENCES, TRIGGER, TRUNCATE on table public.user_level_overrides to service_role;
grant REFERENCES, TRIGGER, TRUNCATE on table public.user_presence to anon;
grant INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.user_presence to authenticated;
grant REFERENCES, TRIGGER, TRUNCATE on table public.user_presence to service_role;
revoke all on function end_call(uuid) from public, anon, authenticated;
revoke all on function mod_kick_temp(uuid,uuid,integer) from public, anon, authenticated;
revoke all on function mod_mute_temp(uuid,uuid,integer) from public, anon, authenticated;
revoke all on function room_members_list(uuid) from public, anon, authenticated;
revoke all on function match_leave() from public, anon, authenticated;
revoke all on function update_my_room(uuid,text,text) from public, anon, authenticated;
revoke all on function seat_lock_set(uuid,integer,text,text,integer) from public, anon, authenticated;
revoke all on function create_my_room(text,text) from public, anon, authenticated;
revoke all on function send_gift(text,text,uuid,uuid) from public, anon, authenticated;
revoke all on function rooms_list() from public, anon, authenticated;
revoke all on function user_level_rank(uuid) from public, anon, authenticated;
revoke all on function gate_required(text) from public, anon, authenticated;
revoke all on function match_find(text) from public, anon, authenticated;
revoke all on function heartbeat_call(uuid) from public, anon, authenticated;
revoke all on function my_level_rank() from public, anon, authenticated;
revoke all on function take_seat(uuid,integer,text) from public, anon, authenticated;
revoke all on function start_call(uuid) from public, anon, authenticated;
revoke all on function room_state_set(uuid,integer,integer) from public, anon, authenticated;
revoke all on function my_level_metrics() from public, anon, authenticated;
revoke all on function admin_upsert_gift(text,text,text,integer,integer,boolean) from public, anon, authenticated;
revoke all on function room_invite_candidates(uuid) from public, anon, authenticated;
revoke all on function support_room(uuid,integer) from public, anon, authenticated;
revoke all on function call_parties(uuid) from public, anon, authenticated;
revoke all on function room_invite(uuid,uuid) from public, anon, authenticated;
revoke all on function start_call(uuid,text) from public, anon, authenticated;
grant execute on function end_call(uuid) to postgres;
grant execute on function end_call(uuid) to authenticated;
grant execute on function mod_kick_temp(uuid,uuid,integer) to public;
grant execute on function mod_kick_temp(uuid,uuid,integer) to postgres;
grant execute on function mod_kick_temp(uuid,uuid,integer) to authenticated;
grant execute on function mod_mute_temp(uuid,uuid,integer) to public;
grant execute on function mod_mute_temp(uuid,uuid,integer) to postgres;
grant execute on function mod_mute_temp(uuid,uuid,integer) to authenticated;
grant execute on function room_members_list(uuid) to postgres;
grant execute on function room_members_list(uuid) to authenticated;
grant execute on function match_leave() to postgres;
grant execute on function match_leave() to authenticated;
grant execute on function update_my_room(uuid,text,text) to postgres;
grant execute on function update_my_room(uuid,text,text) to authenticated;
grant execute on function seat_lock_set(uuid,integer,text,text,integer) to public;
grant execute on function seat_lock_set(uuid,integer,text,text,integer) to postgres;
grant execute on function seat_lock_set(uuid,integer,text,text,integer) to authenticated;
grant execute on function create_my_room(text,text) to postgres;
grant execute on function create_my_room(text,text) to authenticated;
grant execute on function send_gift(text,text,uuid,uuid) to postgres;
grant execute on function send_gift(text,text,uuid,uuid) to authenticated;
grant execute on function rooms_list() to postgres;
grant execute on function rooms_list() to authenticated;
grant execute on function user_level_rank(uuid) to postgres;
grant execute on function gate_required(text) to postgres;
grant execute on function match_find(text) to postgres;
grant execute on function match_find(text) to authenticated;
grant execute on function heartbeat_call(uuid) to postgres;
grant execute on function heartbeat_call(uuid) to authenticated;
grant execute on function my_level_rank() to postgres;
grant execute on function my_level_rank() to authenticated;
grant execute on function take_seat(uuid,integer,text) to public;
grant execute on function take_seat(uuid,integer,text) to postgres;
grant execute on function take_seat(uuid,integer,text) to authenticated;
grant execute on function start_call(uuid) to postgres;
grant execute on function start_call(uuid) to authenticated;
grant execute on function room_state_set(uuid,integer,integer) to public;
grant execute on function room_state_set(uuid,integer,integer) to postgres;
grant execute on function room_state_set(uuid,integer,integer) to authenticated;
grant execute on function my_level_metrics() to public;
grant execute on function my_level_metrics() to postgres;
grant execute on function my_level_metrics() to authenticated;
grant execute on function admin_upsert_gift(text,text,text,integer,integer,boolean) to postgres;
grant execute on function admin_upsert_gift(text,text,text,integer,integer,boolean) to authenticated;
grant execute on function room_invite_candidates(uuid) to public;
grant execute on function room_invite_candidates(uuid) to postgres;
grant execute on function room_invite_candidates(uuid) to authenticated;
grant execute on function support_room(uuid,integer) to postgres;
grant execute on function support_room(uuid,integer) to authenticated;
grant execute on function call_parties(uuid) to postgres;
grant execute on function room_invite(uuid,uuid) to public;
grant execute on function room_invite(uuid,uuid) to postgres;
grant execute on function room_invite(uuid,uuid) to authenticated;
grant execute on function start_call(uuid,text) to postgres;
grant execute on function start_call(uuid,text) to authenticated;

-- 9. realtime
alter publication supabase_realtime add table public.messages;
alter publication supabase_realtime add table public.notifications;
alter publication supabase_realtime add table public.room_bans;
alter publication supabase_realtime add table public.room_mods;
alter publication supabase_realtime add table public.room_seats;

-- 10. storage buckets
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types) values ('album-photos', 'album-photos', true, 5242880, '{image/jpeg,image/png,image/webp}') on conflict (id) do update set public = excluded.public, file_size_limit = excluded.file_size_limit, allowed_mime_types = excluded.allowed_mime_types;
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types) values ('dm-media', 'dm-media', false, 5242880, '{image/jpeg,image/png,image/webp,audio/webm,audio/mp4,audio/ogg}') on conflict (id) do update set public = excluded.public, file_size_limit = excluded.file_size_limit, allowed_mime_types = excluded.allowed_mime_types;
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types) values ('post-images', 'post-images', true, 5242880, '{image/jpeg,image/png,image/webp}') on conflict (id) do update set public = excluded.public, file_size_limit = excluded.file_size_limit, allowed_mime_types = excluded.allowed_mime_types;

-- إعدادات الاقتصاد التجريبي (قيم قابلة للتعديل من لوحة الإدارة)
CREATE OR REPLACE FUNCTION public.admin_set_reward_setting(p_key text, p_value text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v text := trim(coalesce(p_value,'')); x int; lim int;
begin
  if not is_admin() then raise exception 'للأدمن بس'; end if;
  if p_key='checkin_reward_type' then
    if v not in ('cards','coins') then raise exception 'نوع المكافأة: cards أو coins'; end if;
  elsif p_key in ('checkin_cards','checkin_coins') then
    if v !~ '^[0-9]+(,[0-9]+){0,29}$' then raise exception 'اكتب أرقام مفصولة بفاصلة، زي 1,1,2,2,3'; end if;
    for x in select unnest(string_to_array(v,','))::int loop
      lim := (case when p_key='checkin_cards' then 50 else 1000 end);
      if x > lim then raise exception 'رقم كبير أوي'; end if;
    end loop;
  elsif p_key in ('cards_daily_cap','cards_max_balance','invite_reward','invite_max','call_rate_voice','call_rate_video','starting_balance','dm_cost','support_max') then
    if v !~ '^[0-9]{1,6}$' then raise exception 'اكتب رقم صحيح'; end if;
    x := v::int;
    if (p_key='cards_daily_cap' and x>100) or (p_key='cards_max_balance' and x>1000) or (p_key='invite_reward' and x>10000) or (p_key='invite_max' and x>1000) then raise exception 'الرقم خارج الحد المسموح'; end if;
    if (p_key in ('call_rate_voice','call_rate_video') and x>10000) or (p_key='starting_balance' and x>100000) or (p_key='dm_cost' and x>100) or (p_key='support_max' and x<1) then raise exception 'الرقم خارج الحد المسموح'; end if;
  else raise exception 'إعداد غير معروف'; end if;
  insert into reward_settings(key,value) values (p_key,v) on conflict (key) do update set value=excluded.value;
end $function$
;

-- سياسات التخزين: مجلدات المحادثات وفحص النوع والحجم
v_g_sender text; v_other uuid; v_g_other text; v_bal int;
declare v_clean text;
begin
  if current_setting('app.gift_msg', true) = '1' then return NEW; end if;
  v_media := coalesce(NEW.body,'') ~ '^\[\[(img|voice):([0-9a-f-]{36}|dm_[0-9a-f-]{36}_[0-9a-f-]{36})/[0-9a-f-]{36}\.(jpg|jpeg|png|webp|webm|m4a|ogg|mp4)\]\]$';
  if v_media then
    if NEW.room not like 'dm\_%' then raise exception 'الوسائط في المحادثات الخاصة فقط'; end if;
    if user_level_rank(NEW.sender) < gate_required(case when NEW.body like '[[img:%' then 'gate_photo' else 'gate_voice_msg' end) and not exists (select 1 from profiles where id = NEW.sender and role = 'admin') then
      raise exception 'هذه الميزة مقفولة حتى يصل مستواك إلى المطلوب';
    end if;
  end if;
  v_clean := case when v_media then '' else lower(coalesce(NEW.body, '')) end;
  if regexp_replace(v_clean, '[^0-9٠-٩۰-۹]', '', 'g') ~ '[0-9٠-٩۰-۹]{8,}' then raise exception 'يُمنع إرسال أرقام الهواتف في المحادثات'; end if;
  if v_clean ~* 'w[\s.\-_]*h[\s.\-_]*a[\s.\-_]*t[\s.\-_]*s[\s.\-_]*a[\s.\-_]*p' or v_clean ~* 't[\s.\-_]*e[\s.\-_]*l[\s.\-_]*e[\s.\-_]*g[\s.\-_]*r[\s.\-_]*a[\s.\-_]*m' or v_clean ~* 'i[\s.\-_]*n[\s.\-_]*s[\s.\-_]*t[\s.\-_]*a[\s.\-_]*g[\s.\-_]*r[\s.\-_]*a[\s.\-_]*m' or v_clean ~* 's[\s.\-_]*n[\s.\-_]*a[\s.\-_]*p[\s.\-_]*c[\s.\-_]*h[\s.\-_]*a[\s.\-_]*t' then raise exception 'يُمنع ذكر أسماء تطبيقات أخرى في المحادثات'; end if;
  if v_clean ~ '(و[\s.\-_]*ا[\s.\-_]*ت[\s.\-_]*س|ت[\s.\-_]*ل[\s.\-_]*ي[\s.\-_]*ج[\s.\-_]*ر[\s.\-_]*ا[\s.\-_]*م|ت[\s.\-_]*ي[\s.\-_]*ل[\s.\-_]*ي[\s.\-_]*ج[\s.\-_]*ر[\s.\-_]*ا[\s.\-_]*م|ا[\s.\-_]*ن[\s.\-_]*س[\s.\-_]*ت[\s.\-_]*(ا|ج)[\s.\-_]*ر[\s.\-_]*ا[\s.\-_]*م|س[\s.\-_]*ن[\s.\-_]*ا[\s.\-_]*ب)' then raise exception 'يُمنع ذكر أسماء تطبيقات أخرى في المحادثات'; end if;
  if v_clean ~ '(خ[\s.\-_]*ر[\s.\-_]*ا|ك[\s.\-_]*س|ز[\s.\-_]*ب|ش[\s.\-_]*ر[\s.\-_]*م[\s.\-_]*و[\s.\-_]*ط|ع[\s.\-_]*ا[\s.\-_]*ر|ق[\s.\-_]*ح[\s.\-_]*ب|f[\s.\-_]*u[\s.\-_]*c[\s.\-_]*k|s[\s.\-_]*h[\s.\-_]*i[\s.\-_]*t|b[\s.\-_]*i[\s.\-_]*t[\s.\-_]*c[\s.\-_]*h)' then raise exception 'يُمنع الكلام الخارج أو الإهانات في المحادثات'; end if;
  if NEW.room like 'dm_%' then
    select gender into v_g_sender from profiles where id = NEW.sender;
    select id into v_other from profiles where id::text = any (string_to_array(substring(NEW.room from 4), '_')) and id <> NEW.sender limit 1;
    if v_other is not null then
      if exists (select 1 from blocks where (blocker = NEW.sender and blocked = v_other) or (blocker = v_other and blocked = NEW.sender)) then
        raise exception 'user blocked';
      end if;
      delete from conversation_hides where room = NEW.room and user_id <> NEW.sender;
      select gender into v_g_other from profiles where id = v_other;
      insert into balances (user_id) values (NEW.sender), (v_other) on conflict (user_id) do nothing;
      if v_g_sender = 'male' and v_g_other = 'female'
         and not (exists (select 1 from follows f1 where f1.follower = NEW.sender and f1.followed = v_other)
                  and exists (select 1 from follows f2 where f2.follower = v_other and f2.followed = NEW.sender)) then
        if use_message_card(NEW.sender) then return NEW; end if; select credits into v_bal from balances where user_id = NEW.sender;
        if v_bal is null or v_bal < rs('dm_cost')::int then raise exception 'لا يوجد رصيد كافٍ للرسائل المدفوعة'; end if;
        update balances set credits = credits - rs('dm_cost')::int, updated_at = now() where user_id = NEW.sender;
        update balances set credits = credits + rs('dm_cost')::int, updated_at = now() where user_id = v_other;
      end if;
    end if;
  end if;
  return NEW;
end $function$
;

-- dm-media: قراءة وكتابة داخل مجلدات المحادثات فقط (dm_<uid>_<uid>)، مع فحص النوع والحجم
drop policy if exists "dm-media read authed" on storage.objects;
create policy "dm-media read authed" on storage.objects for select using (
  bucket_id = 'dm-media' and (
    (storage.foldername(name))[1] = auth.uid()::text
    or ((storage.foldername(name))[1] like 'dm\_%' escape '\' and (storage.foldername(name))[1] like '%' || auth.uid()::text || '%')
  )
);
drop policy if exists "dm-media insert own" on storage.objects;
create policy "dm-media insert own" on storage.objects for insert with check (
  bucket_id = 'dm-media'
  and (storage.foldername(name))[1] like 'dm\_%' escape '\'
  and (storage.foldername(name))[1] like '%' || auth.uid()::text || '%'
  and lower(storage.extension(name)) in ('jpg','jpeg','png','webp','webm','m4a','ogg','mp4')
  and coalesce((metadata->>'size')::bigint, 0) <= 20971520
);
drop policy if exists "dm-media delete own" on storage.objects;
create policy "dm-media delete own" on storage.objects for delete using (
  bucket_id = 'dm-media' and (
    (storage.foldername(name))[1] = auth.uid()::text
    or ((storage.foldername(name))[1] like 'dm\_%' escape '\' and (storage.foldername(name))[1] like '%' || auth.uid()::text || '%')
  )
);

-- post-images/album-photos: فحص النوع والحجم عند الرفع
drop policy if exists "img insert own folder" on storage.objects;
create policy "img insert own folder" on storage.objects for insert with check (
  bucket_id in ('post-images','album-photos')
  and (storage.foldername(name))[1] = auth.uid()::text
  and lower(storage.extension(name)) in ('jpg','jpeg','png','webp')
  and coalesce((metadata->>'size')::bigint, 0) <= 10485760
);

-- d12: إخفاء الزيارة من قائمة الزوار + إصلاح منح التسلسل بعد قفل الصلاحيات
grant usage, select on sequence public.profiles_user_code_seq to authenticated;
alter table public.profiles add column if not exists hide_visits boolean not null default false;
grant update (hide_visits) on public.profiles to authenticated;

CREATE OR REPLACE FUNCTION public.record_profile_visit(p_target uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_me uuid := auth.uid();
begin
  if v_me is null or p_target is null or p_target=v_me then return; end if;
  if exists(select 1 from profiles where id=v_me and hide_visits) then return; end if;
  if not exists(select 1 from profiles where id=p_target) then return; end if;
  if exists(select 1 from blocks where (blocker=v_me and blocked=p_target) or (blocker=p_target and blocked=v_me)) then return; end if;
  insert into profile_visits(visited,visitor) values (p_target,v_me)
  on conflict (visited,visitor) do update
    set visits = profile_visits.visits + case when profile_visits.last_visit < now()-interval '10 minutes' then 1 else 0 end,
        last_visit = case when profile_visits.last_visit < now()-interval '10 minutes' then now() else profile_visits.last_visit end;
end $function$;

-- d13: تعريب رسائل الأخطاء المتبقية في الدوال (MSA)
CREATE OR REPLACE FUNCTION public.admin_active_calls()
 RETURNS TABLE(id uuid, caller_name text, callee_name text, mode text, started_at timestamp with time zone)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'هذه العملية للمشرفين فقط'; end if;
  return query select c.id, coalesce(p1.display_name,'مستخدم'), coalesce(p2.display_name,'مستخدم'), c.mode, c.started_at
    from calls c left join profiles p1 on p1.id = c.caller left join profiles p2 on p2.id = c.callee
    where c.ended_at is null order by c.started_at desc limit 50;
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_assign_agency(p_user uuid, p_agency uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'هذه العملية للمشرفين فقط'; end if;
  if p_agency is not null and not exists (select 1 from agencies where id = p_agency) then raise exception 'الوكالة غير موجودة'; end if;
  if p_agency is not null and exists (select 1 from agencies where id = p_agency and kind = 'charging') then raise exception 'وكالات الشحن مفيهاش مضيفين'; end if;
  update profiles set agency_id = p_agency where id = p_user;
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_assign_agency_by_code(p_user_code bigint, p_agency uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_user uuid;
begin
  if not is_admin() then raise exception 'هذه العملية للمشرفين فقط'; end if;
  select id into v_user from profiles where user_code = p_user_code;
  if not found then raise exception 'مفيش مستخدم بالرقم ده'; end if;
  if p_agency is not null and not exists (select 1 from agencies where id = p_agency) then raise exception 'الوكالة غير موجودة'; end if;
  if p_agency is not null and exists (select 1 from agencies where id = p_agency and kind = 'charging') then raise exception 'وكالات الشحن مفيهاش مضيفين'; end if;
  update profiles set agency_id = p_agency where id = v_user;
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_create_agency(p_name text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_id uuid;
begin
  if not is_admin() then raise exception 'هذه العملية للمشرفين فقط'; end if;
  if p_name is null or length(trim(p_name)) < 2 then raise exception 'الاسم غير صالح'; end if;
  insert into agencies (name) values (trim(p_name)) returning id into v_id;
  return v_id;
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_create_agency_kind(p_name text, p_kind text, p_details text DEFAULT ''::text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_id uuid;
begin
  if not is_admin() then raise exception 'هذه العملية للمشرفين فقط'; end if;
  if p_kind not in ('hosting','charging') then raise exception 'نوع الوكالة غلط'; end if;
  if p_name is null or length(trim(p_name)) < 2 then raise exception 'الاسم غير صالح'; end if;
  insert into agencies (name, kind, details, code) values (trim(p_name), p_kind, left(coalesce(p_details,''), 500), case when p_kind = 'hosting' then gen_agency_code() else null end) returning id into v_id;
  return v_id;
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_create_room(p_name text, p_seats integer DEFAULT 8, p_info text DEFAULT ''::text, p_password text DEFAULT ''::text, p_price integer DEFAULT 0)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'هذه العملية للمشرفين فقط'; end if;
  insert into rooms (name, seats, info, entry_price, password_hash)
  values (left(p_name, 60), least(greatest(p_seats, 2), 20), left(p_info, 300), greatest(p_price, 0),
          case when p_password is null or p_password = '' then null else extensions.crypt(p_password, extensions.gen_salt('bf')) end);
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_delete_agency(p_agency uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'هذه العملية للمشرفين فقط'; end if;
  delete from agencies where id = p_agency;
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_delete_level(p_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'هذه العملية للمشرفين فقط'; end if;
  delete from levels where id = p_id;
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_delete_room(p_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'هذه العملية للمشرفين فقط'; end if;
  delete from rooms where id = p_id;
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_end_call(p_call uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'هذه العملية للمشرفين فقط'; end if;
  update calls set ended_at = now(), seconds = coalesce(seconds, extract(epoch from now() - started_at)::int) where id = p_call and ended_at is null;
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_get_reports(p_limit integer DEFAULT 100)
 RETURNS SETOF reports
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'هذه العملية للمشرفين فقط'; end if;
  return query select * from reports order by created_at desc limit least(p_limit, 500);
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_get_reports2(p_limit integer DEFAULT 100)
 RETURNS TABLE(id bigint, reporter uuid, reported uuid, reporter_name text, reported_name text, reason text, status text, reported_suspended boolean, content_type text, content_id text, created_at timestamp with time zone)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'هذه العملية للمشرفين فقط'; end if;
  return query select r.id::bigint, r.reporter, r.reported, coalesce(pr.display_name,'مستخدم'), coalesce(pd.display_name,'مستخدم'), r.reason, r.status, coalesce(pd.suspended,false), r.content_type, r.content_id, r.created_at
    from reports r
    left join profiles pr on pr.id = r.reporter
    left join profiles pd on pd.id = r.reported
    order by r.created_at desc limit least(p_limit, 500);
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_hide_content(p_type text, p_id text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'هذه العملية للمشرفين فقط'; end if;
  if p_type = 'post' then update posts set hidden = true where id::text = p_id;
  elsif p_type = 'comment' then update comments set hidden = true where id::text = p_id;
  elsif p_type = 'photo' then update album_photos set hidden = true where id::text = p_id;
  else raise exception 'النوع غير صالح'; end if;
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_list_agencies()
 RETURNS TABLE(id uuid, name text, members json)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'هذه العملية للمشرفين فقط'; end if;
  return query select a.id, a.name,
    coalesce((select json_agg(json_build_object('id', p.id, 'display_name', p.display_name)) from profiles p where p.agency_id = a.id), '[]'::json)
    from agencies a order by a.created_at desc;
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_list_agencies2()
 RETURNS TABLE(id uuid, name text, kind text, details text, suspended boolean, agent_id uuid, agent_name text, code text, created_at timestamp with time zone, members json)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'هذه العملية للمشرفين فقط'; end if;
  return query select a.id, a.name, a.kind, a.details, coalesce(a.suspended,false), a.agent_id,
    (select p.display_name from profiles p where p.id = a.agent_id), a.code, a.created_at,
    coalesce((select json_agg(json_build_object('id', p.id, 'display_name', p.display_name, 'user_code', p.user_code)) from profiles p where p.agency_id = a.id), '[]'::json)
    from agencies a order by a.created_at desc;
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_list_users(p_search text DEFAULT ''::text, p_limit integer DEFAULT 50)
 RETURNS TABLE(id uuid, display_name text, gender text, suspended boolean, role text, agency_id uuid, created_at timestamp with time zone, user_code bigint)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'هذه العملية للمشرفين فقط'; end if;
  return query select p.id, p.display_name, p.gender, coalesce(p.suspended,false), coalesce(p.role,'user'), p.agency_id, p.created_at, p.user_code
    from profiles p
    where p_search = '' or p.display_name ilike '%' || p_search || '%' or p.user_code::text = trim(p_search)
    order by p.created_at desc limit least(p_limit, 200);
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_mark_report(p_id text, p_status text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'هذه العملية للمشرفين فقط'; end if;
  if p_status not in ('pending','reviewed','dismissed') then raise exception 'الحالة غير صالحة'; end if;
  update reports set status = p_status where id::text = p_id;
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_set_agency_agent(p_agency uuid, p_user uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'هذه العملية للمشرفين فقط'; end if;
  if p_user is not null and exists (select 1 from agencies where agent_id = p_user and id <> p_agency) then raise exception 'المستخدم ده وكيل في وكالة تانية'; end if;
  update agencies set agent_id = p_user where id = p_agency;
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_set_greetings(p_lines text[], p_gender text DEFAULT 'm'::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare i int := 0; l text; g text;
begin
  if not is_admin() then raise exception 'هذه العملية للمشرفين فقط'; end if;
  g := case when lower(coalesce(p_gender,'m')) in ('f','female') then 'f' else 'm' end;
  delete from greetings where gender = g;
  foreach l in array coalesce(p_lines, '{}') loop
    l := btrim(l);
    if l <> '' then i := i + 10; insert into greetings (text_ar, sort, gender, active) values (left(l, 120), i, g, true); end if;
  end loop;
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_set_reward_setting(p_key text, p_value text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v text := trim(coalesce(p_value,'')); x int; lim int;
begin
  if not is_admin() then raise exception 'للأدمن بس'; end if;
  if p_key='checkin_reward_type' then
    if v not in ('cards','coins') then raise exception 'نوع المكافأة غير صالح'; end if;
  elsif p_key in ('checkin_cards','checkin_coins') then
    if v !~ '^[0-9]+(,[0-9]+){0,29}$' then raise exception 'اكتب أرقام مفصولة بفاصلة، زي 1,1,2,2,3'; end if;
    for x in select unnest(string_to_array(v,','))::int loop
      lim := (case when p_key='checkin_cards' then 50 else 1000 end);
      if x > lim then raise exception 'رقم كبير أوي'; end if;
    end loop;
  elsif p_key in ('cards_daily_cap','cards_max_balance','invite_reward','invite_max','call_rate_voice','call_rate_video','starting_balance','dm_cost','support_max') then
    if v !~ '^[0-9]{1,6}$' then raise exception 'اكتب رقم صحيح'; end if;
    x := v::int;
    if (p_key='cards_daily_cap' and x>100) or (p_key='cards_max_balance' and x>1000) or (p_key='invite_reward' and x>10000) or (p_key='invite_max' and x>1000) then raise exception 'الرقم خارج الحد المسموح'; end if;
    if (p_key in ('call_rate_voice','call_rate_video') and x>10000) or (p_key='starting_balance' and x>100000) or (p_key='dm_cost' and x>100) or (p_key='support_max' and x<1) then raise exception 'الرقم خارج الحد المسموح'; end if;
  else raise exception 'إعداد غير معروف'; end if;
  insert into reward_settings(key,value) values (p_key,v) on conflict (key) do update set value=excluded.value;
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_set_setting(p_key text, p_value text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'هذه العملية للمشرفين فقط'; end if;
  insert into app_settings (key, value) values (p_key, p_value)
  on conflict (key) do update set value = excluded.value;
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_set_user_level(p_user uuid, p_kind text, p_level uuid, p_blocked boolean)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'هذه العملية للمشرفين فقط'; end if;
  if p_kind not in ('supporter','host') then raise exception 'نوع غلط'; end if;
  if p_level is null and not coalesce(p_blocked,false) then
    delete from user_level_overrides where user_id = p_user and kind = p_kind;
  else
    insert into user_level_overrides (user_id, kind, level_id, blocked) values (p_user, p_kind, p_level, coalesce(p_blocked,false))
    on conflict (user_id, kind) do update set level_id = excluded.level_id, blocked = excluded.blocked;
  end if;
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_stats()
 RETURNS TABLE(users_count integer, calls_today integer, minutes_today integer, pending_reports integer)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'هذه العملية للمشرفين فقط'; end if;
  return query select
    (select count(*)::int from profiles),
    (select count(*)::int from calls where started_at >= date_trunc('day', now())),
    (select coalesce(sum(seconds),0)::int / 60 from calls where started_at >= date_trunc('day', now())),
    (select count(*)::int from reports where status = 'pending');
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_suspend_agency(p_agency uuid, p_suspend boolean)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'هذه العملية للمشرفين فقط'; end if;
  update agencies set suspended = p_suspend where id = p_agency;
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_suspend_user(p_target uuid, p_suspend boolean)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'هذه العملية للمشرفين فقط'; end if;
  if p_target is null or p_target = auth.uid() then raise exception 'لا يمكنك إيقاف حسابك'; end if;
  if exists (select 1 from profiles where id = p_target and role = 'admin') then raise exception 'لا يمكن إيقاف مشرف'; end if;
  update profiles set suspended = p_suspend where id = p_target;
  update auth.users set banned_until = case when p_suspend then '2999-01-01'::timestamptz else null end where id = p_target;
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_task_save(p_id text, p_title text, p_kind text, p_target integer, p_min_seconds integer, p_reward_type text, p_reward_amount integer, p_enabled boolean, p_sort integer, p_audience text DEFAULT 'all'::text)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_id text := nullif(trim(coalesce(p_id,'')),'');
begin
  if not is_admin() then raise exception 'للأدمن بس'; end if;
  if p_audience not in ('all','male','female') then raise exception 'قيمة الجمهور غير صالحة'; end if;
  if v_id is null then v_id := 't'||substr(md5(random()::text||clock_timestamp()::text),1,10); end if;
  insert into task_defs(id,title,kind,target,min_seconds,reward_type,reward_amount,enabled,sort,audience)
   values (v_id,trim(p_title),p_kind,greatest(p_target,1),greatest(coalesce(p_min_seconds,0),0),p_reward_type,greatest(p_reward_amount,1),coalesce(p_enabled,true),coalesce(p_sort,0),p_audience)
  on conflict (id) do update set title=excluded.title, kind=excluded.kind, target=excluded.target, min_seconds=excluded.min_seconds,
    reward_type=excluded.reward_type, reward_amount=excluded.reward_amount, enabled=excluded.enabled, sort=excluded.sort, audience=excluded.audience;
  return v_id;
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_toggle_room(p_id uuid, p_enabled boolean)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'هذه العملية للمشرفين فقط'; end if;
  update rooms set enabled = p_enabled where id = p_id;
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_update_agency(p_agency uuid, p_name text, p_details text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'هذه العملية للمشرفين فقط'; end if;
  if p_name is null or length(trim(p_name)) < 2 then raise exception 'الاسم غير صالح'; end if;
  update agencies set name = trim(p_name), details = left(coalesce(p_details,''), 500) where id = p_agency;
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_update_room(p_id uuid, p_name text, p_info text, p_seats integer, p_price integer, p_password text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'هذه العملية للمشرفين فقط'; end if;
  update rooms set name = left(p_name, 60), info = left(p_info, 300), seats = least(greatest(p_seats, 2), 20), entry_price = greatest(p_price, 0),
    password_hash = case when p_password is null or p_password = '' then null else crypt(p_password, gen_salt('bf')) end
  where id = p_id;
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_upsert_gift(p_id text, p_name text, p_icon text, p_price integer, p_sort integer, p_active boolean)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'هذه العملية للمشرفين فقط'; end if;
  if p_price is null or p_price < 1 or p_price > 10000 then raise exception 'السعر لازم يكون بين 1 و 10000'; end if;
  insert into gift_catalog (id,name_ar,icon,price,sort,active) values (p_id,p_name,p_icon,p_price,coalesce(p_sort,100),coalesce(p_active,true))
  on conflict (id) do update set name_ar=excluded.name_ar, icon=excluded.icon, price=excluded.price, sort=excluded.sort, active=excluded.active;
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_upsert_level(p_id uuid, p_kind text, p_name text, p_badge text, p_color text, p_rank integer, p_metric text, p_threshold integer, p_frame boolean, p_highlight boolean)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare nid uuid;
begin
  if not is_admin() then raise exception 'هذه العملية للمشرفين فقط'; end if;
  if p_kind not in ('supporter','host') then raise exception 'نوع غلط'; end if;
  if p_metric is not null and p_metric not in ('call_minutes','room_minutes','followers','support_given','support_received','activity','host_score') then raise exception 'مقياس غلط'; end if;
  if coalesce(trim(p_name),'') = '' then raise exception 'اكتب اسم المستوى'; end if;
  if p_id is null then
    insert into levels (kind, name, badge, color, rank, metric, threshold, perk_frame, perk_highlight)
    values (p_kind, left(trim(p_name),40), left(coalesce(nullif(p_badge,''),'⭐'),8), left(coalesce(nullif(p_color,''),'#c9a227'),9), greatest(coalesce(p_rank,1),1), p_metric, greatest(coalesce(p_threshold,0),0), coalesce(p_frame,false), coalesce(p_highlight,false))
    returning id into nid;
  else
    update levels set kind = p_kind, name = left(trim(p_name),40), badge = left(coalesce(nullif(p_badge,''),'⭐'),8), color = left(coalesce(nullif(p_color,''),'#c9a227'),9), rank = greatest(coalesce(p_rank,1),1), metric = p_metric, threshold = greatest(coalesce(p_threshold,0),0), perk_frame = coalesce(p_frame,false), perk_highlight = coalesce(p_highlight,false)
    where id = p_id returning id into nid;
  end if;
  return nid;
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_user_detail(p_user uuid)
 RETURNS TABLE(id uuid, display_name text, gender text, region text, suspended boolean, role text, agency_name text, calls_count integer, minutes_total integer, reports_against integer, created_at timestamp with time zone)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'هذه العملية للمشرفين فقط'; end if;
  return query select p.id, p.display_name, p.gender, p.region, coalesce(p.suspended,false), coalesce(p.role,'user'),
    a.name,
    (select count(*)::int from calls c where c.caller = p.id or c.callee = p.id),
    (select coalesce(sum(c2.seconds),0)::int/60 from calls c2 where c2.caller = p.id or c2.callee = p.id),
    (select count(*)::int from reports r where r.reported = p.id),
    p.created_at
  from profiles p left join agencies a on a.id = p.agency_id
  where p.id = p_user;
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_user_duplicates(p_user uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_devices text[]; v_same jsonb; v_inv_by uuid; v_invited jsonb;
begin
  if not is_admin() then raise exception 'هذه العملية للمشرفين فقط'; end if;
  select array_agg(device_id) into v_devices from user_devices where user_id = p_user;
  select coalesce(jsonb_agg(jsonb_build_object('user_id', d.user_id, 'user_code', pr.user_code, 'display_name', pr.display_name, 'device_id', d.device_id, 'reason', 'نفس الجهاز')), '[]'::jsonb)
    into v_same
    from user_devices d join profiles pr on pr.id = d.user_id
    where d.user_id <> p_user and d.device_id = any(coalesce(v_devices, '{}'));
  select inviter into v_inv_by from invite_redemptions where invitee = p_user;
  select coalesce(jsonb_agg(jsonb_build_object('user_id', r.invitee, 'user_code', pr.display_name, 'reason', 'دعاه هو')), '[]'::jsonb)
    into v_invited
    from invite_redemptions r join profiles pr on pr.id = r.invitee
    where r.inviter = p_user;
  return jsonb_build_object(
    'same_device', v_same,
    'invited_by', v_inv_by,
    'invited', v_invited
  );
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_user_level_info(p_user uuid)
 RETURNS TABLE(call_minutes integer, room_minutes integer, followers integer, sup_level uuid, sup_blocked boolean, host_level uuid, host_blocked boolean)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'هذه العملية للمشرفين فقط'; end if;
  return query select user_metric(p_user,'call_minutes'), user_metric(p_user,'room_minutes'), user_metric(p_user,'followers'),
    (select o.level_id from user_level_overrides o where o.user_id = p_user and o.kind = 'supporter'),
    coalesce((select o.blocked from user_level_overrides o where o.user_id = p_user and o.kind = 'supporter'), false),
    (select o.level_id from user_level_overrides o where o.user_id = p_user and o.kind = 'host'),
    coalesce((select o.blocked from user_level_overrides o where o.user_id = p_user and o.kind = 'host'), false);
end $function$
;
CREATE OR REPLACE FUNCTION public.agency_center(p_agency uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare a agencies%rowtype; res jsonb; rk int; tot int; hosts jsonb; hc int; tm int; tf int; tmsg int; trm int;
begin
  if p_agency is null then
    select * into a from agencies where agent_id = auth.uid();
  else
    if not is_admin() then raise exception 'هذه العملية للمشرفين فقط'; end if;
    select * into a from agencies where id = p_agency;
  end if;
  if not found then return null; end if;
  res := jsonb_build_object('id', a.id, 'name', a.name, 'kind', a.kind, 'details', a.details,
    'suspended', coalesce(a.suspended,false), 'created_at', a.created_at,
    'agent_name', (select p.display_name from profiles p where p.id = a.agent_id));
  if a.kind = 'hosting' then
    select count(*)::int into tot from agencies where kind = 'hosting';
    select r into rk from (
      select ag.id, row_number() over (order by
        (select count(*) from profiles p where p.agency_id = ag.id) desc,
        (select coalesce(sum(c.seconds),0) from calls c join profiles p on p.id in (c.caller, c.callee) where p.agency_id = ag.id) desc,
        ag.created_at) as r
      from agencies ag where ag.kind = 'hosting') x where x.id = a.id;
    select coalesce(jsonb_agg(jsonb_build_object('id', p.id, 'display_name', p.display_name, 'avatar', p.avatar, 'gender', p.gender, 'user_code', p.user_code,
        'call_minutes', user_metric(p.id,'call_minutes'), 'room_minutes', user_metric(p.id,'room_minutes'), 'followers', user_metric(p.id,'followers'),
        'messages', (select count(*)::int from messages m where m.sender = p.id),
        'tasks', coalesce((select jsonb_agg(jsonb_build_object('title', d.title, 'target', d.target, 'progress', least(task_progress(p.id, d), d.target), 'done', (task_progress(p.id, d) >= d.target)) order by d.sort, d.id)
                           from task_defs d where d.enabled and (d.audience = 'all' or d.audience = 'female')), '[]'::jsonb))
        order by p.display_name), '[]'::jsonb) into hosts from profiles p where p.agency_id = a.id;
    select count(*)::int, coalesce(sum(user_metric(p.id,'call_minutes')),0)::int, coalesce(sum(user_metric(p.id,'followers')),0)::int,
           coalesce(sum(user_metric(p.id,'room_minutes')),0)::int
      into hc, tm, tf, trm from profiles p where p.agency_id = a.id;
    select coalesce(count(*),0)::int into tmsg from messages m join profiles p on p.id = m.sender where p.agency_id = a.id;
    res := res || jsonb_build_object('code', a.code, 'rank', rk, 'agencies_total', tot, 'host_count', hc, 'total_call_minutes', tm, 'total_followers', tf, 'total_room_minutes', trm, 'total_messages', tmsg, 'hosts', hosts);
  end if;
  return res;
end $function$;
CREATE OR REPLACE FUNCTION public.block_user(p_target uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if p_target is null or p_target = auth.uid() then raise exception 'المستخدم غير موجود'; end if;
  insert into blocks (blocker, blocked) values (auth.uid(), p_target) on conflict do nothing;
end $function$
;
CREATE OR REPLACE FUNCTION public.call_parties(p_call uuid, OUT payer uuid, OUT payee uuid, OUT rate integer)
 RETURNS record
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_call calls%rowtype; v_g_caller text; v_g_callee text;
begin
  select * into v_call from calls where id = p_call;
  if v_call.id is null then raise exception 'المكالمة غير موجودة'; end if;
  select gender into v_g_caller from profiles where id = v_call.caller;
  select gender into v_g_callee from profiles where id = v_call.callee;
  rate := case when v_call.mode = 'video' then rs('call_rate_video')::int else rs('call_rate_voice')::int end;
  if v_g_caller = 'male' and v_g_callee = 'female' then payer := v_call.caller; payee := v_call.callee;
  elsif v_g_callee = 'male' and v_g_caller = 'female' then payer := v_call.callee; payee := v_call.caller;
  else payer := null; payee := null; end if;
end $function$
;
CREATE OR REPLACE FUNCTION public.check_caller_not_suspended()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if is_effectively_suspended(NEW.caller) then raise exception 'الحساب موقوف'; end if;
  if not feature_enabled('calls_enabled') then raise exception 'الميزة متوقفة مؤقتًا'; end if;
  return NEW;
end $function$
;
CREATE OR REPLACE FUNCTION public.check_sender_not_suspended()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if is_effectively_suspended(NEW.sender) then raise exception 'الحساب موقوف'; end if;
  if NEW.room like 'dm_%' and not feature_enabled('dm_enabled') then raise exception 'الميزة متوقفة مؤقتًا'; end if;
  return NEW;
end $function$
;
CREATE OR REPLACE FUNCTION public.checkin_status()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_me uuid := auth.uid(); v_today date := cairo_day(); v_s int; v_done boolean;
begin
  if v_me is null then raise exception 'يجب تسجيل الدخول أولًا'; end if;
  select streak into v_s from daily_checkins where user_id=v_me and day=v_today;
  v_done := found;
  if not v_done then select streak into v_s from daily_checkins where user_id=v_me and day=v_today-1; end if;
  v_s := coalesce(v_s,0);
  return jsonb_build_object('done',v_done,'streak',v_s,'type',rs('checkin_reward_type'),'next_reward',checkin_reward_for(v_s+1),'rewards',(select jsonb_agg(checkin_reward_for(g) order by g) from generate_series(1,7) g));
end $function$
;
CREATE OR REPLACE FUNCTION public.claim_task(p_id text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_me uuid := auth.uid(); d task_defs; p int; g int; v_bal int;
begin
  if v_me is null then raise exception 'يجب تسجيل الدخول أولًا'; end if;
  if is_effectively_suspended(v_me) then raise exception 'حسابك موقوف'; end if;
  select * into d from task_defs where id=p_id and enabled;
  if not found then raise exception 'المهمة غير موجودة'; end if;
  if d.audience <> 'all' and (select gender from profiles where id=v_me) is distinct from d.audience then raise exception 'هذه المهمة ليست لك'; end if;
  if exists(select 1 from task_claims where user_id=v_me and def_id=d.id and day=cairo_day()) then raise exception 'استلمت مكافأة هذه المهمة اليوم'; end if;
  if device_has_other_claim(v_me, cairo_day()) then raise exception 'تم استلام مكافآت اليوم من حساب آخر على نفس الجهاز'; end if;
  p := task_progress(v_me,d);
  if p < d.target then raise exception 'المهمة لم تكتمل بعد'; end if;
  if d.reward_type='cards' then
    g := grant_cards(v_me, d.reward_amount, 'task:'||d.id);
    if g=0 then raise exception 'وصلت إلى الحد اليومي لبطاقات الدردشة'; end if;
  else
    update balances set credits=credits+d.reward_amount, updated_at=now() where user_id=v_me; g := d.reward_amount;
  end if;
  insert into task_claims(user_id,def_id,day,reward) values (v_me,d.id,cairo_day(),g);
  select credits into v_bal from balances where user_id=v_me;
  return jsonb_build_object('reward',g,'reward_type',d.reward_type,'balance',v_bal,'cards',(select coalesce(cards,0) from user_cards where user_id=v_me));
end $function$
;
CREATE OR REPLACE FUNCTION public.create_my_room(p_name text, p_image text DEFAULT NULL::text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_me uuid := auth.uid(); v_id uuid; v_count int; v_name text;
begin
  if v_me is null then raise exception 'يجب تسجيل الدخول أولًا'; end if;
  if is_effectively_suspended(v_me) then raise exception 'حسابك موقوف'; end if;
  v_name := trim(coalesce(p_name, ''));
  if length(v_name) < 2 then raise exception 'اكتب اسم للغرفة (حرفين على الأقل)'; end if;
  if length(v_name) > 40 then raise exception 'اسم الغرفة طويل، خليه 40 حرف كحد أقصى'; end if;
  if p_image is not null and p_image <> '' and length(p_image) > 200000 then raise exception 'الصورة كبيرة، اختار صورة أصغر'; end if;
  if not feature_enabled('rooms_user_create') then
    if not (is_admin() or exists (select 1 from agencies a where a.agent_id = v_me)) then
      raise exception 'إنشاء الغرف متاح للوكلاء والمديرين بس دلوقتي';
    end if;
  end if;
  select count(*) into v_count from rooms where owner = v_me;
  if v_count >= 3 then raise exception 'عندك 3 غرف بالفعل، امسح واحدة الأول'; end if;
  insert into rooms (name, seats, owner, image) values (v_name, 8, v_me, nullif(p_image, '')) returning id into v_id;
  return v_id;
end $function$
;
CREATE OR REPLACE FUNCTION public.daily_checkin()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_me uuid := auth.uid(); v_today date := cairo_day(); v_prev int; v_s int; v_r int; v_g int; v_ins int; v_t text := rs('checkin_reward_type');
begin
  if v_me is null then raise exception 'يجب تسجيل الدخول أولًا'; end if;
  if is_effectively_suspended(v_me) then raise exception 'حسابك موقوف'; end if;
  select streak into v_s from daily_checkins where user_id=v_me and day=v_today;
  if found then return jsonb_build_object('already',true,'streak',v_s,'reward',0,'type',v_t); end if;
  if device_has_other_claim(v_me, v_today) then raise exception 'تم تسجيل الحضور اليوم من حساب آخر على نفس الجهاز'; end if;
  select streak into v_prev from daily_checkins where user_id=v_me and day=v_today-1;
  v_s := coalesce(v_prev,0)+1; v_r := checkin_reward_for(v_s);
  insert into daily_checkins(user_id,day,streak,reward) values (v_me,v_today,v_s,v_r) on conflict do nothing;
  get diagnostics v_ins = row_count;
  if v_ins=0 then return jsonb_build_object('already',true,'streak',v_s,'reward',0,'type',v_t); end if;
  if v_t='cards' then v_g := grant_cards(v_me, v_r, 'checkin');
  else update balances set credits=credits+v_r, updated_at=now() where user_id=v_me; v_g := v_r; end if;
  return jsonb_build_object('already',false,'streak',v_s,'reward',v_g,'type',v_t);
end $function$
;
CREATE OR REPLACE FUNCTION public.delete_my_account()
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_me uuid := auth.uid();
begin
  if v_me is null then raise exception 'يجب تسجيل الدخول أولًا'; end if;
  delete from balances where user_id = v_me;
  delete from blocks where blocker = v_me or blocked = v_me;
  delete from profiles where id = v_me;
  delete from auth.users where id = v_me;
end $function$
;
CREATE OR REPLACE FUNCTION public.end_call(p_call uuid)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_call calls%rowtype; v_secs int; v_cost int := 0; v_payer uuid; v_payee uuid; v_rate int; v_end timestamptz;
begin
  select * into v_call from calls where id = p_call for update;
  if v_call.id is null then raise exception 'المكالمة غير موجودة'; end if;
  if auth.uid() not in (v_call.caller, v_call.callee) then raise exception 'هذه المكالمة ليست لك'; end if;
  if v_call.ended_at is not null then return v_call.charged; end if;
  v_end := least(now(), v_call.last_beat + interval '45 seconds');
  if v_end < v_call.started_at then v_end := now(); end if;
  v_secs := greatest(1, extract(epoch from (v_end - v_call.started_at))::int);
  select payer, payee, rate into v_payer, v_payee, v_rate from call_parties(p_call);
  if v_payer is not null then
    v_cost := ceil(v_secs / 60.0) * v_rate;
    insert into balances (user_id) values (v_payer), (v_payee) on conflict (user_id) do nothing;
    v_cost := least(v_cost, (select credits from balances where user_id = v_payer for update));
    update balances set credits = credits - v_cost, updated_at = now() where user_id = v_payer;
    update balances set credits = credits + v_cost, updated_at = now() where user_id = v_payee;
  end if;
  update calls set ended_at = v_end, seconds = v_secs, charged = v_cost where id = p_call;
  return v_cost;
end $function$
;
CREATE OR REPLACE FUNCTION public.follow_user(p_target uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if p_target is null or p_target = auth.uid() then raise exception 'المستخدم غير موجود'; end if;
  if exists (select 1 from blocks where (blocker = auth.uid() and blocked = p_target) or (blocker = p_target and blocked = auth.uid())) then raise exception 'لا يمكن التواصل مع هذا المستخدم'; end if;
  insert into follows (follower, followed) values (auth.uid(), p_target) on conflict do nothing;
end $function$
;
CREATE OR REPLACE FUNCTION public.gen_agency_code()
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare c text; i int := 0;
begin
  loop
    c := lpad(floor(random()*1000000)::bigint::text, 6, '0');
    exit when not exists (select 1 from agencies where code = c);
    i := i + 1; if i > 50 then raise exception 'تعذر إنشاء الرمز'; end if;
  end loop;
  return c;
end $function$
;
CREATE OR REPLACE FUNCTION public.heartbeat_call(p_call uuid)
 RETURNS boolean
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_call calls%rowtype; v_payer uuid; v_payee uuid; v_rate int; v_bal int;
begin
  select * into v_call from calls where id = p_call for update;
  if v_call.id is null then raise exception 'المكالمة غير موجودة'; end if;
  if auth.uid() not in (v_call.caller, v_call.callee) then raise exception 'هذه المكالمة ليست لك'; end if;
  if v_call.ended_at is not null then return false; end if;
  update calls set last_beat = now() where id = p_call;
  select payer, payee, rate into v_payer, v_payee, v_rate from call_parties(p_call);
  if v_payer is not null then
    select credits into v_bal from balances where user_id = v_payer;
    if coalesce(v_bal, 0) < v_rate then
      perform end_call(p_call);
      return false;
    end if;
  end if;
  return true;
end $function$
;
CREATE OR REPLACE FUNCTION public.hide_conversation(p_room text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if p_room is null or p_room not like 'dm_%' then raise exception 'المحادثة غير موجودة'; end if;
  if not (auth.uid()::text = any (string_to_array(substring(p_room from 4), '_'))) then raise exception 'لست طرفًا في هذه المحادثة'; end if;
  insert into conversation_hides (user_id, room) values (auth.uid(), p_room) on conflict do nothing;
end $function$
;
CREATE OR REPLACE FUNCTION public.join_agency_by_code(p_code text)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare p profiles%rowtype; a agencies%rowtype;
begin
  select * into p from profiles where id = auth.uid();
  if not found then raise exception 'الملف الشخصي غير موجود'; end if;
  if p.gender is distinct from 'female' then raise exception 'الميزة دي للمضيفات بس'; end if;
  if p.agency_id is not null then raise exception 'إنتي بالفعل في وكالة. الإدارة هي اللي تنقلك'; end if;
  select * into a from agencies where code = trim(coalesce(p_code,'')) and kind = 'hosting';
  if not found then raise exception 'الكود ده مش صحيح'; end if;
  if coalesce(a.suspended,false) then raise exception 'الوكالة دي موقوفة دلوقتي'; end if;
  update profiles set agency_id = a.id where id = auth.uid();
  return a.name;
end $function$
;
CREATE OR REPLACE FUNCTION public.match_find(p_mode text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_me uuid := auth.uid();
declare v_my record; v_cand record; v_call uuid; v_rate int;
declare v_mg text; v_name text; v_avatar text; v_gender text;
begin
  if v_me is null then raise exception 'يجب تسجيل الدخول أولًا'; end if;
  if p_mode not in ('voice','video') then raise exception 'نوع المكالمة غير صالح'; end if;
  select gender into v_mg from profiles where id = v_me;
  if coalesce(v_mg,'') not in ('male','female') then raise exception 'حدد النوع في ملفك الأول'; end if;
  if exists (select 1 from profiles where id = v_me and suspended) then raise exception 'الحساب موقوف'; end if;
  if exists (select 1 from profiles where id = v_me and not coalesce(is_adult_confirmed,false)) then raise exception 'لازم تؤكد إن عمرك ١٨ سنة أو أكتر'; end if;
  v_rate := case when p_mode = 'video' then 100 else 50 end;

  -- تنظيف الطابور: المنتظرين المهملين + المطابقات اللي مكالمتها خلصت أو قديمة
  delete from match_queue where state = 'waiting' and updated_at < now() - interval '60 seconds';
  delete from match_queue q where q.state = 'matched'
    and (q.updated_at < now() - interval '10 minutes'
      or not exists (select 1 from calls c where c.id = q.matched_call and c.ended_at is null));

  -- لو أنا متطابق بمكالمة لسه شغالة، رجّعها (الطرف اللي لسه داخل المكالمة)
  select * into v_my from match_queue where user_id = v_me for update;
  if v_my.user_id is not null and v_my.state = 'matched' and v_my.matched_call is not null
     and exists (select 1 from calls c where c.id = v_my.matched_call and c.ended_at is null) then
    select display_name, avatar, gender into v_name, v_avatar, v_gender from profiles where id = v_my.matched_partner;
    return jsonb_build_object('status','matched','call_id', v_my.matched_call,
      'i_am_caller', exists(select 1 from calls c where c.id = v_my.matched_call and c.caller = v_me),
      'partner', jsonb_build_object('id', v_my.matched_partner, 'name', v_name, 'avatar', v_avatar, 'gender', v_gender));
  end if;

  -- إنهاء مكالماتي المعلقة القديمة ومنع التزامن
  update calls set ended_at = last_beat + interval '45 seconds',
    seconds = greatest(1, extract(epoch from (last_beat + interval '45 seconds' - started_at))::int)
    where ended_at is null and last_beat < now() - interval '90 seconds' and (caller = v_me or callee = v_me);
  if exists (select 1 from calls where ended_at is null and (caller = v_me or callee = v_me)) then
    raise exception 'فيه مكالمة شغالة بالفعل';
  end if;

  -- سجّلني في الطابور كمنتظر
  insert into match_queue (user_id, mode, state, updated_at)
    values (v_me, p_mode, 'waiting', now())
    on conflict (user_id) do update set mode = excluded.mode, state = 'waiting', matched_call = null, matched_partner = null, updated_at = now();

  -- دوّر على أقدم منتظر مناسب (نفس النوع، مش محظور، مش موقوف، مش في مكالمة، مش نفس الطرف من دقيقتين، ورصيد الدافع يكفي)
  select q.user_id, p.display_name, p.gender, p.avatar into v_cand
  from match_queue q join profiles p on p.id = q.user_id
  where q.state = 'waiting' and q.mode = p_mode and q.user_id <> v_me
    and p.gender in ('male','female') and p.gender <> v_mg
    and coalesce(p.suspended, false) = false
    and not exists (select 1 from blocks b where (b.blocker = v_me and b.blocked = q.user_id) or (b.blocker = q.user_id and b.blocked = v_me))
    and not exists (select 1 from calls c where c.ended_at is null and (c.caller = q.user_id or c.callee = q.user_id))
    and not exists (select 1 from calls c where c.started_at > now() - interval '2 minutes'
        and ((c.caller = v_me and c.callee = q.user_id) or (c.caller = q.user_id and c.callee = v_me)))
    and (not (v_mg = 'male' and p.gender = 'female')
         or coalesce((select credits from balances where user_id = v_me), 0) >= v_rate)
    and (not (p.gender = 'male' and v_mg = 'female')
         or coalesce((select credits from balances where user_id = q.user_id), 0) >= v_rate)
  order by q.updated_at asc
  limit 1
  for update of q skip locked;

  if v_cand.user_id is null then
    return jsonb_build_object('status','waiting');
  end if;

  insert into calls (caller, callee, mode) values (v_me, v_cand.user_id, p_mode) returning id into v_call;
  update match_queue set state = 'matched', matched_call = v_call, matched_partner = v_me, updated_at = now() where user_id = v_cand.user_id;
  update match_queue set state = 'matched', matched_call = v_call, matched_partner = v_cand.user_id, updated_at = now() where user_id = v_me;
  return jsonb_build_object('status','matched','call_id', v_call, 'i_am_caller', true,
    'partner', jsonb_build_object('id', v_cand.user_id, 'name', v_cand.display_name, 'avatar', v_cand.avatar, 'gender', v_cand.gender));
end $function$
;
CREATE OR REPLACE FUNCTION public.moderate_and_charge_message()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_media boolean; v_g_sender text; v_other uuid; v_g_other text; v_bal int;
declare v_clean text;
begin
  if current_setting('app.gift_msg', true) = '1' then return NEW; end if;
  v_media := coalesce(NEW.body,'') ~ '^\[\[(img|voice):([0-9a-f-]{36}|dm_[0-9a-f-]{36}_[0-9a-f-]{36})/[0-9a-f-]{36}\.(jpg|jpeg|png|webp|webm|m4a|ogg|mp4)\]\]$';
  if v_media then
    if NEW.room not like 'dm\_%' then raise exception 'الوسائط في المحادثات الخاصة فقط'; end if;
    if user_level_rank(NEW.sender) < gate_required(case when NEW.body like '[[img:%' then 'gate_photo' else 'gate_voice_msg' end) and not exists (select 1 from profiles where id = NEW.sender and role = 'admin') then
      raise exception 'هذه الميزة مقفولة حتى يصل مستواك إلى المطلوب';
    end if;
  end if;
  v_clean := case when v_media then '' else lower(coalesce(NEW.body, '')) end;
  if regexp_replace(v_clean, '[^0-9٠-٩۰-۹]', '', 'g') ~ '[0-9٠-٩۰-۹]{8,}' then raise exception 'يُمنع إرسال أرقام الهواتف في المحادثات'; end if;
  if v_clean ~* 'w[\s.\-_]*h[\s.\-_]*a[\s.\-_]*t[\s.\-_]*s[\s.\-_]*a[\s.\-_]*p' or v_clean ~* 't[\s.\-_]*e[\s.\-_]*l[\s.\-_]*e[\s.\-_]*g[\s.\-_]*r[\s.\-_]*a[\s.\-_]*m' or v_clean ~* 'i[\s.\-_]*n[\s.\-_]*s[\s.\-_]*t[\s.\-_]*a[\s.\-_]*g[\s.\-_]*r[\s.\-_]*a[\s.\-_]*m' or v_clean ~* 's[\s.\-_]*n[\s.\-_]*a[\s.\-_]*p[\s.\-_]*c[\s.\-_]*h[\s.\-_]*a[\s.\-_]*t' then raise exception 'يُمنع ذكر أسماء تطبيقات أخرى في المحادثات'; end if;
  if v_clean ~ '(و[\s.\-_]*ا[\s.\-_]*ت[\s.\-_]*س|ت[\s.\-_]*ل[\s.\-_]*ي[\s.\-_]*ج[\s.\-_]*ر[\s.\-_]*ا[\s.\-_]*م|ت[\s.\-_]*ي[\s.\-_]*ل[\s.\-_]*ي[\s.\-_]*ج[\s.\-_]*ر[\s.\-_]*ا[\s.\-_]*م|ا[\s.\-_]*ن[\s.\-_]*س[\s.\-_]*ت[\s.\-_]*(ا|ج)[\s.\-_]*ر[\s.\-_]*ا[\s.\-_]*م|س[\s.\-_]*ن[\s.\-_]*ا[\s.\-_]*ب)' then raise exception 'يُمنع ذكر أسماء تطبيقات أخرى في المحادثات'; end if;
  if v_clean ~ '(خ[\s.\-_]*ر[\s.\-_]*ا|ك[\s.\-_]*س|ز[\s.\-_]*ب|ش[\s.\-_]*ر[\s.\-_]*م[\s.\-_]*و[\s.\-_]*ط|ع[\s.\-_]*ا[\s.\-_]*ر|ق[\s.\-_]*ح[\s.\-_]*ب|f[\s.\-_]*u[\s.\-_]*c[\s.\-_]*k|s[\s.\-_]*h[\s.\-_]*i[\s.\-_]*t|b[\s.\-_]*i[\s.\-_]*t[\s.\-_]*c[\s.\-_]*h)' then raise exception 'يُمنع الكلام الخارج أو الإهانات في المحادثات'; end if;
  if NEW.room like 'dm_%' then
    select gender into v_g_sender from profiles where id = NEW.sender;
    select id into v_other from profiles where id::text = any (string_to_array(substring(NEW.room from 4), '_')) and id <> NEW.sender limit 1;
    if v_other is not null then
      if exists (select 1 from blocks where (blocker = NEW.sender and blocked = v_other) or (blocker = v_other and blocked = NEW.sender)) then
        raise exception 'لا يمكن التواصل مع هذا المستخدم';
      end if;
      delete from conversation_hides where room = NEW.room and user_id <> NEW.sender;
      select gender into v_g_other from profiles where id = v_other;
      insert into balances (user_id) values (NEW.sender), (v_other) on conflict (user_id) do nothing;
      if v_g_sender = 'male' and v_g_other = 'female'
         and not (exists (select 1 from follows f1 where f1.follower = NEW.sender and f1.followed = v_other)
                  and exists (select 1 from follows f2 where f2.follower = v_other and f2.followed = NEW.sender)) then
        if use_message_card(NEW.sender) then return NEW; end if; select credits into v_bal from balances where user_id = NEW.sender;
        if v_bal is null or v_bal < rs('dm_cost')::int then raise exception 'لا يوجد رصيد كافٍ للرسائل المدفوعة'; end if;
        update balances set credits = credits - rs('dm_cost')::int, updated_at = now() where user_id = NEW.sender;
        update balances set credits = credits + rs('dm_cost')::int, updated_at = now() where user_id = v_other;
      end if;
    end if;
  end if;
  return NEW;
end $function$
;
CREATE OR REPLACE FUNCTION public.my_invite()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_me uuid := auth.uid(); v_code text; v_n int; i int := 0;
begin
  if v_me is null then raise exception 'يجب تسجيل الدخول أولًا'; end if;
  select code into v_code from invite_codes where user_id=v_me;
  while v_code is null and i<8 loop
    i := i+1;
    begin
      insert into invite_codes(user_id,code) values (v_me, upper(substr(md5(random()::text||clock_timestamp()::text||v_me::text),1,6))) returning code into v_code;
    exception when unique_violation then
      select code into v_code from invite_codes where user_id=v_me;
    end;
  end loop;
  select count(*) into v_n from invite_redemptions where inviter=v_me;
  return jsonb_build_object('code',v_code,'count',v_n,'reward',rs('invite_reward')::int,'max',rs('invite_max')::int,
    'redeemed', exists(select 1 from invite_redemptions where invitee=v_me),
    'can_redeem', (select created_at > now()-interval '7 days' from profiles where id=v_me) and not exists(select 1 from invite_redemptions where invitee=v_me));
end $function$
;
CREATE OR REPLACE FUNCTION public.my_visitors()
 RETURNS TABLE(id uuid, name text, visits integer, last_visit timestamp with time zone, total bigint)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if auth.uid() is null then raise exception 'يجب تسجيل الدخول أولًا'; end if;
  return query select p.id, p.display_name, v.visits, v.last_visit, count(*) over ()
    from profile_visits v join profiles p on p.id=v.visitor
    where v.visited=auth.uid() and not coalesce(p.suspended,false)
      and not exists(select 1 from blocks b where (b.blocker=auth.uid() and b.blocked=v.visitor) or (b.blocker=v.visitor and b.blocked=auth.uid()))
    order by v.last_visit desc limit 50;
end $function$
;
CREATE OR REPLACE FUNCTION public.redeem_invite(p_code text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_me uuid := auth.uid(); v_inv uuid; v_code text := upper(trim(coalesce(p_code,''))); v_created timestamptz; v_n int; v_bal int; v_rw int := rs('invite_reward')::int;
begin
  if v_me is null then raise exception 'يجب تسجيل الدخول أولًا'; end if;
  if is_effectively_suspended(v_me) then raise exception 'حسابك موقوف'; end if;
  if exists(select 1 from invite_redemptions where invitee=v_me) then raise exception 'لقد استخدمت كود دعوة من قبل'; end if;
  if exists(select 1 from user_devices d join user_devices d2 on d2.device_id=d.device_id and d2.user_id<>d.user_id where d.user_id=v_me) then
    raise exception 'كود الدعوة غير متاح من هذا الجهاز';
  end if;
  select created_at into v_created from profiles where id=v_me;
  if v_created is null or v_created < now()-interval '7 days' then raise exception 'كود الدعوة للحسابات الجديدة فقط، في أول 7 أيام'; end if;
  select user_id into v_inv from invite_codes where code=v_code;
  if v_inv is null or v_inv=v_me or is_effectively_suspended(v_inv) then raise exception 'الكود غير صحيح'; end if;
  select count(*) into v_n from invite_redemptions where inviter=v_inv;
  if v_n>=rs('invite_max')::int then raise exception 'هذا الكود وصل إلى الحد الأقصى'; end if;
  insert into invite_redemptions(invitee,inviter,code,reward) values (v_me,v_inv,v_code,v_rw);
  update balances set credits=credits+v_rw, updated_at=now() where user_id in (v_me,v_inv);
  select credits into v_bal from balances where user_id=v_me;
  return jsonb_build_object('reward',v_rw,'balance',v_bal);
end $function$
;
CREATE OR REPLACE FUNCTION public.report_content(p_target uuid, p_type text, p_content_id text, p_reason text DEFAULT ''::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if p_target is null or p_target = auth.uid() then raise exception 'المستخدم غير موجود'; end if;
  if p_type not in ('post','comment','photo','user') then raise exception 'النوع غير صالح'; end if;
  insert into reports (reporter, reported, reason, content_type, content_id) values (auth.uid(), p_target, left(coalesce(p_reason,''), 500), p_type, p_content_id);
end $function$
;
CREATE OR REPLACE FUNCTION public.report_user(p_target uuid, p_reason text DEFAULT ''::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if p_target is null or p_target = auth.uid() then raise exception 'المستخدم غير موجود'; end if;
  insert into reports (reporter, reported, reason) values (auth.uid(), p_target, left(coalesce(p_reason,''), 500));
end $function$
;
CREATE OR REPLACE FUNCTION public.send_gift(p_gift text, p_scope text, p_room uuid, p_receiver uuid)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_me uuid := auth.uid(); v_g gift_catalog%rowtype; v_bal int; v_to uuid; v_name text; v_msg_room text; v_label text;
begin
  if v_me is null then raise exception 'يجب تسجيل الدخول أولًا'; end if;
  if is_effectively_suspended(v_me) then raise exception 'حسابك موقوف'; end if;
  select * into v_g from gift_catalog where id = p_gift and active;
  if not found then raise exception 'الهدية غير متاحة'; end if;
  if p_scope not in ('dm','room','seat') then raise exception 'نوع الإرسال غير صحيح'; end if;
  if p_scope = 'room' then
    if not exists (select 1 from room_members m where m.room_id = p_room and m.user_id = v_me) then raise exception 'ادخل الغرفة أولًا'; end if;
    select owner into v_to from rooms where id = p_room and enabled;
    if not found then raise exception 'الغرفة غير موجودة'; end if;
    v_msg_room := 'rm_' || p_room::text; v_label := 'للغرفة كلها';
  elsif p_scope = 'seat' then
    if not exists (select 1 from room_members m where m.room_id = p_room and m.user_id = v_me) then raise exception 'ادخل الغرفة أولًا'; end if;
    if not exists (select 1 from room_seats s where s.room_id = p_room and s.user_id = p_receiver) then raise exception 'هذا الشخص ليس على المايك'; end if;
    v_to := p_receiver; v_msg_room := 'rm_' || p_room::text;
    select display_name into v_label from profiles where id = p_receiver; v_label := 'لـ ' || coalesce(v_label,'مستخدم');
  else
    v_to := p_receiver; p_room := null;
    v_msg_room := 'dm_' || (select string_agg(x::text, '_' order by x::text collate "C") from unnest(array[v_me, p_receiver]) x);
    select display_name into v_label from profiles where id = p_receiver; v_label := 'لـ ' || coalesce(v_label,'مستخدم');
  end if;
  if v_to is null then raise exception 'لا يوجد مستلم للهدية'; end if;
  if v_to = v_me then raise exception 'لا يمكنك إرسال هدية لنفسك'; end if;
  if exists (select 1 from blocks where (blocker = v_me and blocked = v_to) or (blocker = v_to and blocked = v_me)) then raise exception 'لا يمكن التواصل مع هذا المستخدم'; end if;
  insert into balances (user_id, credits) values (v_me, rs('starting_balance')::int), (v_to, rs('starting_balance')::int) on conflict (user_id) do nothing;
  select credits into v_bal from balances where user_id = v_me for update;
  if v_bal < v_g.price then raise exception 'رصيدك التجريبي غير كافٍ'; end if;
  update balances set credits = credits - v_g.price, updated_at = now() where user_id = v_me;
  update balances set credits = credits + v_g.price, updated_at = now() where user_id = v_to;
  insert into gifts (sender, receiver, gift_name, cost, room_id) values (v_me, v_to, v_g.name_ar, v_g.price, p_room);
  select display_name into v_name from profiles where id = v_me;
  perform set_config('app.gift_msg', '1', true);
  insert into messages (room, sender, sender_name, body) values (v_msg_room, v_me, coalesce(v_name,'مستخدم'), 'هدية: ' || v_g.name_ar || ' ' || v_label);
  if p_scope in ('room','seat') then
    insert into notifications (user_id, kind, body, room) values (v_to, 'gift', coalesce(v_name,'مستخدم') || ' بعت هدية: ' || v_g.name_ar || ' ' || v_label, p_room);
  end if;
  return v_bal - v_g.price;
end $function$
;
CREATE OR REPLACE FUNCTION public.start_call(p_callee uuid)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_caller uuid := auth.uid();
declare v_g_caller text; v_g_callee text; v_call uuid; v_bal int;
begin
  if v_caller is null then raise exception 'يجب تسجيل الدخول أولًا'; end if;
  if v_caller = p_callee then raise exception 'لا يمكنك الاتصال بنفسك'; end if;
  select gender into v_g_caller from profiles where id = v_caller;
  select gender into v_g_callee from profiles where id = p_callee;
  if exists (select 1 from blocks where (blocker = v_caller and blocked = p_callee) or (blocker = p_callee and blocked = v_caller)) then
    raise exception 'لا يمكن التواصل مع هذا المستخدم';
  end if;
  insert into balances (user_id) values (v_caller) on conflict (user_id) do nothing;
  if v_g_caller = 'male' and v_g_callee = 'female' then
    select credits into v_bal from balances where user_id = v_caller;
    if v_bal < 1 then raise exception 'الرصيد التجريبي غير كافٍ'; end if;
  end if;
  insert into calls (caller, callee) values (v_caller, p_callee) returning id into v_call;
  return v_call;
end $function$
;
CREATE OR REPLACE FUNCTION public.start_call(p_callee uuid, p_mode text DEFAULT 'voice'::text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_caller uuid := auth.uid();
declare v_g_caller text; v_g_callee text; v_call uuid; v_bal int; v_rate int; v_dnd boolean; v_payer uuid;
begin
  if v_caller is null then raise exception 'يجب تسجيل الدخول أولًا'; end if;
  if v_caller = p_callee then raise exception 'لا يمكنك الاتصال بنفسك'; end if;
  if p_mode not in ('voice','video') then raise exception 'نوع المكالمة غير صالح'; end if;
  if user_level_rank(v_caller) < gate_required(case when p_mode = 'video' then 'gate_video_call' else 'gate_voice_call' end) and not exists (select 1 from profiles where id = v_caller and role = 'admin') then raise exception 'الميزة دي مقفولة لحد ما مستواك يوصل للمطلوب'; end if;
  select gender into v_g_caller from profiles where id = v_caller;
  select gender, dnd into v_g_callee, v_dnd from profiles where id = p_callee;
  if exists (select 1 from blocks where (blocker = v_caller and blocked = p_callee) or (blocker = p_callee and blocked = v_caller)) then
    raise exception 'لا يمكن التواصل مع هذا المستخدم';
  end if;
  if v_dnd then raise exception 'المستخدم غير متاح دلوقتي (وضع عدم الإزعاج)'; end if;
  -- إنهاء أي مكالمات معلقة (أطرافها اختفت) للطرفين قبل بدء مكالمة جديدة
  update calls set ended_at = last_beat + interval '45 seconds',
    seconds = greatest(1, extract(epoch from (last_beat + interval '45 seconds' - started_at))::int)
    where ended_at is null and last_beat < now() - interval '90 seconds'
      and (caller = v_caller or callee = v_caller or caller = p_callee or callee = p_callee);
  if exists (select 1 from calls where ended_at is null and (caller = v_caller or callee = v_caller or caller = p_callee or callee = p_callee)) then
    raise exception 'فيه مكالمة شغالة بالفعل';
  end if;
  insert into balances (user_id) values (v_caller), (p_callee) on conflict (user_id) do nothing;
  v_rate := case when p_mode = 'video' then 100 else 50 end;
  -- الدافع هو الطرف الذكر لو الطرف التاني أنثى
  if v_g_caller = 'male' and v_g_callee = 'female' then v_payer := v_caller;
  elsif v_g_callee = 'male' and v_g_caller = 'female' then v_payer := p_callee;
  else v_payer := null; end if;
  if v_payer is not null then
    select credits into v_bal from balances where user_id = v_payer;
    if coalesce(v_bal, 0) < v_rate then raise exception 'الرصيد التجريبي مش كفاية'; end if;
  end if;
  insert into calls (caller, callee, mode) values (v_caller, p_callee, p_mode) returning id into v_call;
  return v_call;
end $function$
;
CREATE OR REPLACE FUNCTION public.support_room(p_room uuid, p_amount integer)
 RETURNS bigint
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_me uuid := auth.uid(); v_bal int; v_owner uuid; v_total bigint;
begin
  if v_me is null then raise exception 'يجب تسجيل الدخول أولًا'; end if;
  if public.is_effectively_suspended(v_me) then raise exception 'حسابك موقوف'; end if;
  if p_amount is null or p_amount <= 0 then raise exception 'مبلغ الدعم غير صحيح'; end if;
  if p_amount > rs('support_max')::int then raise exception 'الحد الأقصى للدعم في المرة الواحدة'; end if;
  select r.owner, r.support into v_owner, v_total from public.rooms r where r.id = p_room and r.enabled;
  if not found then raise exception 'الغرفة غير موجودة'; end if;
  if not exists (select 1 from public.room_members m where m.room_id = p_room and m.user_id = v_me) then
    raise exception 'ادخل الغرفة أولًا ثم ادعمها';
  end if;
  insert into public.balances (user_id, credits) values (v_me, 10000) on conflict (user_id) do nothing;
  select b.credits into v_bal from public.balances b where b.user_id = v_me for update;
  if v_bal < p_amount then raise exception 'رصيدك التجريبي مش كفاية'; end if;
  update public.balances set credits = credits - p_amount where user_id = v_me;
  if v_owner is not null and v_owner <> v_me then
    insert into public.balances (user_id, credits) values (v_owner, 10000) on conflict (user_id) do nothing;
    update public.balances set credits = credits + p_amount where user_id = v_owner;
  end if;
  update public.profiles set supporter_points = supporter_points + p_amount where id = v_me;
  insert into public.gifts (sender, receiver, gift_name, cost, room_id)
    values (v_me, coalesce(v_owner, v_me), 'دعم الغرفة', p_amount, p_room);
  update public.rooms set support = support + p_amount where id = p_room returning support into v_total;
  return v_total;
end $function$
;
CREATE OR REPLACE FUNCTION public.tasks_status()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_me uuid := auth.uid(); v_g text; v_tasks jsonb; v_cards int; v_today int; d task_defs; arr jsonb := '[]'::jsonb; p int; cl boolean;
begin
  if v_me is null then raise exception 'يجب تسجيل الدخول أولًا'; end if;
  select gender into v_g from profiles where id=v_me;
  insert into room_day_base(user_id,day,base) values (v_me,cairo_day(),coalesce((select minutes from room_time where user_id=v_me),0)) on conflict do nothing;
  for d in select * from task_defs where enabled and (audience='all' or audience=v_g) order by sort, id loop
    p := task_progress(v_me,d);
    cl := exists(select 1 from task_claims where user_id=v_me and def_id=d.id and day=cairo_day());
    arr := arr || jsonb_build_array(jsonb_build_object('id',d.id,'title',d.title,'kind',d.kind,'target',d.target,'progress',least(p,d.target),'reward_type',d.reward_type,'reward_amount',d.reward_amount,'claimed',cl,'claimable',(not cl and p>=d.target)));
  end loop;
  select coalesce(cards,0) into v_cards from user_cards where user_id=v_me;
  select coalesce(sum(amount),0) into v_today from card_log where user_id=v_me and day=cairo_day();
  return jsonb_build_object('cards',coalesce(v_cards,0),'today_cards',v_today,'daily_cap',rs('cards_daily_cap')::int,'max_cards',rs('cards_max_balance')::int,'my_gender',v_g,'tasks',arr);
end $function$
;
CREATE OR REPLACE FUNCTION public.update_my_room(p_room uuid, p_name text DEFAULT NULL::text, p_image text DEFAULT NULL::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare r rooms%rowtype; v_name text;
begin
  select * into r from rooms where id = p_room;
  if not found then raise exception 'الغرفة مش موجودة'; end if;
  if r.owner is distinct from auth.uid() and not is_admin() then raise exception 'هذه الغرفة ليست لك'; end if;
  v_name := trim(coalesce(p_name, r.name));
  if length(v_name) < 2 or length(v_name) > 40 then raise exception 'اسم الغرفة لازم يكون من 2 لـ 40 حرف'; end if;
  if p_image is not null and p_image <> '' and length(p_image) > 200000 then raise exception 'الصورة كبيرة، اختار صورة أصغر'; end if;
  update rooms set name = v_name, image = coalesce(nullif(p_image, ''), image) where id = p_room;
end $function$
;
CREATE OR REPLACE FUNCTION public.weekly_board(p_kind text)
 RETURNS TABLE(rank integer, id uuid, name text, value bigint)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if auth.uid() is null then raise exception 'يجب تسجيل الدخول أولًا'; end if;
  if p_kind not in ('senders','hosts','rooms') then raise exception 'نوع الترتيب غلط'; end if;
  if p_kind='rooms' then
    return query select (row_number() over (order by s.v desc, r.name))::int, r.id, r.name, s.v
      from (select g.room_id rid, sum(g.cost)::bigint v from gifts g where g.room_id is not null and g.created_at > now()-interval '7 days' group by g.room_id) s
      join rooms r on r.id=s.rid where r.enabled order by s.v desc, r.name limit 10;
  else
    return query select (row_number() over (order by s.v desc, p.display_name))::int, p.id, p.display_name, s.v
      from (select case when p_kind='senders' then g.sender else g.receiver end uid, sum(g.cost)::bigint v from gifts g
            where g.created_at > now()-interval '7 days' and g.sender<>g.receiver group by 1) s
      join profiles p on p.id=s.uid where not coalesce(p.suspended,false) order by s.v desc, p.display_name limit 10;
  end if;
end $function$
;

-- d14: إزالة حد الـ20 استخدام لكود الدعوة مع إبقاء حمايات الإساءة

CREATE OR REPLACE FUNCTION public.my_invite()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_me uuid := auth.uid(); v_code text; v_n int;
begin
  if v_me is null then raise exception 'يجب تسجيل الدخول أولًا'; end if;
  select code into v_code from invite_codes where user_id=v_me;
  while v_code is null loop
    begin
      insert into invite_codes(user_id,code) values (v_me, upper(substr(md5(random()::text||clock_timestamp()::text||v_me::text),1,6))) returning code into v_code;
    exception when unique_violation then
      select code into v_code from invite_codes where user_id=v_me;
    end;
  end loop;
  select count(*) into v_n from invite_redemptions where inviter=v_me;
  return jsonb_build_object('code',v_code,'count',v_n,'reward',rs('invite_reward')::int,
    'redeemed', exists(select 1 from invite_redemptions where invitee=v_me),
    'can_redeem', (select created_at > now()-interval '7 days' from profiles where id=v_me) and not exists(select 1 from invite_redemptions where invitee=v_me));
end $function$;

CREATE OR REPLACE FUNCTION public.redeem_invite(p_code text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_me uuid := auth.uid(); v_inv uuid; v_code text := upper(trim(coalesce(p_code,''))); v_created timestamptz; v_bal int; v_rw int := rs('invite_reward')::int;
begin
  if v_me is null then raise exception 'يجب تسجيل الدخول أولًا'; end if;
  if is_effectively_suspended(v_me) then raise exception 'حسابك موقوف'; end if;
  if exists(select 1 from invite_redemptions where invitee=v_me) then raise exception 'لقد استخدمت كود دعوة من قبل'; end if;
  if exists(select 1 from user_devices d join user_devices d2 on d2.device_id=d.device_id and d2.user_id<>d.user_id where d.user_id=v_me) then
    raise exception 'كود الدعوة غير متاح من هذا الجهاز';
  end if;
  select created_at into v_created from profiles where id=v_me;
  if v_created is null or v_created < now()-interval '7 days' then raise exception 'كود الدعوة للحسابات الجديدة فقط، في أول 7 أيام'; end if;
  select user_id into v_inv from invite_codes where code=v_code;
  if v_inv is null or v_inv=v_me or is_effectively_suspended(v_inv) then raise exception 'الكود غير صحيح'; end if;
  insert into invite_redemptions(invitee,inviter,code,reward) values (v_me,v_inv,v_code,v_rw);
  update balances set credits=credits+v_rw, updated_at=now() where user_id in (v_me,v_inv);
  select credits into v_bal from balances where user_id=v_me;
  return jsonb_build_object('reward',v_rw,'balance',v_bal);
end $function$;

-- d15: حد يومي للمُحيل قابل للتعديل من لوحة الأدمن (افتراضي 5، 0 = بلا حد)

insert into reward_settings(key,value) values ('invite_daily_cap','5') on conflict (key) do nothing;

CREATE OR REPLACE FUNCTION public.admin_set_reward_setting(p_key text, p_value text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare x int;
begin
  if not is_admin() then raise exception 'هذه العملية للمشرفين فقط'; end if;
  if p_key in ('cards_daily_cap','cards_max_balance','invite_reward','invite_max','call_rate_voice','call_rate_video','starting_balance','dm_cost','support_max','invite_daily_cap') then
    x := p_value::int;
    if (p_key='cards_daily_cap' and x>100) or (p_key='cards_max_balance' and x>1000) or (p_key='invite_reward' and x>10000) or (p_key='invite_max' and x>1000) or (p_key='invite_daily_cap' and (x<0 or x>1000)) then raise exception 'الرقم خارج الحد المسموح'; end if;
  end if;
  insert into reward_settings(key,value) values (p_key,p_value) on conflict (key) do update set value=excluded.value;
end $function$;

CREATE OR REPLACE FUNCTION public.redeem_invite(p_code text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_me uuid := auth.uid(); v_inv uuid; v_code text := upper(trim(coalesce(p_code,''))); v_created timestamptz; v_bal int; v_rw int := rs('invite_reward')::int; v_cap int := rs('invite_daily_cap')::int; v_today int;
begin
  if v_me is null then raise exception 'يجب تسجيل الدخول أولًا'; end if;
  if is_effectively_suspended(v_me) then raise exception 'حسابك موقوف'; end if;
  if exists(select 1 from invite_redemptions where invitee=v_me) then raise exception 'لقد استخدمت كود دعوة من قبل'; end if;
  if exists(select 1 from user_devices d join user_devices d2 on d2.device_id=d.device_id and d2.user_id<>d.user_id where d.user_id=v_me) then
    raise exception 'كود الدعوة غير متاح من هذا الجهاز';
  end if;
  select created_at into v_created from profiles where id=v_me;
  if v_created is null or v_created < now()-interval '7 days' then raise exception 'كود الدعوة للحسابات الجديدة فقط، في أول 7 أيام'; end if;
  select user_id into v_inv from invite_codes where code=v_code;
  if v_inv is null or v_inv=v_me or is_effectively_suspended(v_inv) then raise exception 'الكود غير صحيح'; end if;
  if v_cap > 0 then
    select count(*) into v_today from invite_redemptions where inviter=v_inv and created_at > now()-interval '1 day';
    if v_today >= v_cap then raise exception 'هذا الكود وصل للحد اليومي، جرّب بكرة'; end if;
  end if;
  insert into invite_redemptions(invitee,inviter,code,reward) values (v_me,v_inv,v_code,v_rw);
  update balances set credits=credits+v_rw, updated_at=now() where user_id in (v_me,v_inv);
  select credits into v_bal from balances where user_id=v_me;
  return jsonb_build_object('reward',v_rw,'balance',v_bal);
end $function$;

-- d16: تنبيهات الأدمن عند مكافآت دعوة سريعة + عرضها في لوحة الإدارة

create table if not exists public.admin_alerts (
  id uuid primary key default gen_random_uuid(),
  kind text not null,
  user_id uuid references public.profiles(id) on delete cascade,
  detail jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);
alter table public.admin_alerts enable row level security;

CREATE OR REPLACE FUNCTION public.trg_invite_alert()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_cap int := rs('invite_daily_cap')::int; v_today int;
begin
  if v_cap <= 0 then return NEW; end if;
  select count(*) into v_today from invite_redemptions where inviter=NEW.inviter and created_at > now()-interval '1 day';
  if v_today >= v_cap and not exists(select 1 from admin_alerts where kind='invite_fast' and user_id=NEW.inviter and created_at > now()-interval '1 day') then
    insert into admin_alerts(kind,user_id,detail) values ('invite_fast',NEW.inviter,jsonb_build_object('count',v_today,'cap',v_cap));
  end if;
  return NEW;
end $function$;

drop trigger if exists invite_alert on public.invite_redemptions;
create trigger invite_alert after insert on public.invite_redemptions for each row execute function public.trg_invite_alert();

CREATE OR REPLACE FUNCTION public.admin_get_alerts(p_limit integer DEFAULT 50)
 RETURNS TABLE(id uuid, kind text, user_id uuid, display_name text, user_code bigint, detail jsonb, created_at timestamptz)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'هذه العملية للمشرفين فقط'; end if;
  return query select a.id, a.kind, a.user_id, coalesce(p.display_name,'مستخدم'), p.user_code, a.detail, a.created_at
    from admin_alerts a left join profiles p on p.id=a.user_id order by a.created_at desc limit p_limit;
end $function$;

CREATE OR REPLACE FUNCTION public.admin_clear_alert(p_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'هذه العملية للمشرفين فقط'; end if;
  delete from admin_alerts where id=p_id;
end $function$;

-- d17: كشف النُسخ (نفس الجهاز/أجهزة كتير) + تجميد المكافآت + حظر تلقائي اختياري + فك التجميد من الأدمن
CREATE OR REPLACE FUNCTION public.record_device(p_device text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_me uuid := auth.uid(); v_others int; v_mine int;
begin
  if v_me is null or p_device is null or length(p_device) > 100 then return; end if;
  insert into user_devices(user_id, device_id) values (v_me, p_device)
  on conflict (user_id, device_id) do update set last_seen = now();
  select count(distinct user_id) into v_others from user_devices where device_id=p_device and user_id<>v_me;
  if v_others > 0 and not exists(select 1 from admin_alerts where kind='device_shared' and user_id=v_me and created_at > now()-interval '1 day') then
    insert into admin_alerts(kind,user_id,detail) values ('device_shared',v_me,jsonb_build_object('other_accounts',v_others));
    update profiles set rewards_frozen=true where id=v_me;
    if rs('clone_autoban')='1' then update profiles set suspended=true where id=v_me; end if;
  end if;
  select count(*) into v_mine from user_devices where user_id=v_me and first_seen > now()-interval '1 day';
  if v_mine >= 3 and not exists(select 1 from admin_alerts where kind='multi_device' and user_id=v_me and created_at > now()-interval '1 day') then
    insert into admin_alerts(kind,user_id,detail) values ('multi_device',v_me,jsonb_build_object('devices_24h',v_mine));
    update profiles set rewards_frozen=true where id=v_me;
    if rs('clone_autoban')='1' then update profiles set suspended=true where id=v_me; end if;
  end if;
end $function$
;
CREATE OR REPLACE FUNCTION public.redeem_invite(p_code text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_me uuid := auth.uid(); v_inv uuid; v_code text := upper(trim(coalesce(p_code,''))); v_created timestamptz; v_bal int; v_rw int := rs('invite_reward')::int; v_cap int := rs('invite_daily_cap')::int; v_today int;
begin
  if v_me is null then raise exception 'يجب تسجيل الدخول أولًا'; end if;
  if is_effectively_suspended(v_me) then raise exception 'حسابك موقوف'; end if;
  if (select rewards_frozen from profiles where id=v_me) then raise exception 'مكافآتك مجمّدة لحين مراجعة الإدارة'; end if;
  if exists(select 1 from invite_redemptions where invitee=v_me) then raise exception 'لقد استخدمت كود دعوة من قبل'; end if;
  if exists(select 1 from user_devices d join user_devices d2 on d2.device_id=d.device_id and d2.user_id<>d.user_id where d.user_id=v_me) then
    raise exception 'كود الدعوة غير متاح من هذا الجهاز';
  end if;
  select created_at into v_created from profiles where id=v_me;
  if v_created is null or v_created < now()-interval '7 days' then raise exception 'كود الدعوة للحسابات الجديدة فقط، في أول 7 أيام'; end if;
  select user_id into v_inv from invite_codes where code=v_code;
  if v_inv is null or v_inv=v_me or is_effectively_suspended(v_inv) then raise exception 'الكود غير صحيح'; end if;
  if v_cap > 0 then
    select count(*) into v_today from invite_redemptions where inviter=v_inv and created_at > now()-interval '1 day';
    if v_today >= v_cap then raise exception 'هذا الكود وصل للحد اليومي، جرّب بكرة'; end if;
  end if;
  insert into invite_redemptions(invitee,inviter,code,reward) values (v_me,v_inv,v_code,v_rw);
  update balances set credits=credits+v_rw, updated_at=now() where user_id in (v_me,v_inv);
  select credits into v_bal from balances where user_id=v_me;
  return jsonb_build_object('reward',v_rw,'balance',v_bal);
end $function$
;
CREATE OR REPLACE FUNCTION public.daily_checkin()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_me uuid := auth.uid(); v_today date := cairo_day(); v_prev int; v_s int; v_r int; v_g int; v_ins int; v_t text := rs('checkin_reward_type');
begin
  if v_me is null then raise exception 'يجب تسجيل الدخول أولًا'; end if;
  if is_effectively_suspended(v_me) then raise exception 'حسابك موقوف'; end if;
  if (select rewards_frozen from profiles where id=v_me) then raise exception 'مكافآتك مجمّدة لحين مراجعة الإدارة'; end if;
  select streak into v_s from daily_checkins where user_id=v_me and day=v_today;
  if found then return jsonb_build_object('already',true,'streak',v_s,'reward',0,'type',v_t); end if;
  if device_has_other_claim(v_me, v_today) then raise exception 'تم تسجيل الحضور اليوم من حساب آخر على نفس الجهاز'; end if;
  select streak into v_prev from daily_checkins where user_id=v_me and day=v_today-1;
  v_s := coalesce(v_prev,0)+1; v_r := checkin_reward_for(v_s);
  insert into daily_checkins(user_id,day,streak,reward) values (v_me,v_today,v_s,v_r) on conflict do nothing;
  get diagnostics v_ins = row_count;
  if v_ins=0 then return jsonb_build_object('already',true,'streak',v_s,'reward',0,'type',v_t); end if;
  if v_t='cards' then v_g := grant_cards(v_me, v_r, 'checkin');
  else update balances set credits=credits+v_r, updated_at=now() where user_id=v_me; v_g := v_r; end if;
  return jsonb_build_object('already',false,'streak',v_s,'reward',v_g,'type',v_t);
end $function$
;
CREATE OR REPLACE FUNCTION public.claim_task(p_id text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_me uuid := auth.uid(); d task_defs; p int; g int; v_bal int;
begin
  if v_me is null then raise exception 'يجب تسجيل الدخول أولًا'; end if;
  if is_effectively_suspended(v_me) then raise exception 'حسابك موقوف'; end if;
  if (select rewards_frozen from profiles where id=v_me) then raise exception 'مكافآتك مجمّدة لحين مراجعة الإدارة'; end if;
  select * into d from task_defs where id=p_id and enabled;
  if not found then raise exception 'المهمة غير موجودة'; end if;
  if d.audience <> 'all' and (select gender from profiles where id=v_me) is distinct from d.audience then raise exception 'هذه المهمة ليست لك'; end if;
  if exists(select 1 from task_claims where user_id=v_me and def_id=d.id and day=cairo_day()) then raise exception 'استلمت مكافأة هذه المهمة اليوم'; end if;
  if device_has_other_claim(v_me, cairo_day()) then raise exception 'تم استلام مكافآت اليوم من حساب آخر على نفس الجهاز'; end if;
  p := task_progress(v_me,d);
  if p < d.target then raise exception 'المهمة لم تكتمل بعد'; end if;
  if d.reward_type='cards' then
    g := grant_cards(v_me, d.reward_amount, 'task:'||d.id);
    if g=0 then raise exception 'وصلت إلى الحد اليومي لبطاقات الدردشة'; end if;
  else
    update balances set credits=credits+d.reward_amount, updated_at=now() where user_id=v_me; g := d.reward_amount;
  end if;
  insert into task_claims(user_id,def_id,day,reward) values (v_me,d.id,cairo_day(),g);
  select credits into v_bal from balances where user_id=v_me;
  return jsonb_build_object('reward',g,'reward_type',d.reward_type,'balance',v_bal,'cards',(select coalesce(cards,0) from user_cards where user_id=v_me));
end $function$
;
CREATE OR REPLACE FUNCTION public.admin_set_reward_setting(p_key text, p_value text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare x int;
begin
  if not is_admin() then raise exception 'هذه العملية للمشرفين فقط'; end if;
  if p_key in ('cards_daily_cap','cards_max_balance','invite_reward','invite_max','call_rate_voice','call_rate_video','starting_balance','dm_cost','support_max','invite_daily_cap','clone_autoban') then
    x := p_value::int;
    if (p_key='cards_daily_cap' and x>100) or (p_key='cards_max_balance' and x>1000) or (p_key='invite_reward' and x>10000) or (p_key='invite_max' and x>1000) or (p_key='invite_daily_cap' and (x<0 or x>1000)) or (p_key='clone_autoban' and x not in (0,1)) then raise exception 'الرقم خارج الحد المسموح'; end if;
  end if;
  insert into reward_settings(key,value) values (p_key,p_value) on conflict (key) do update set value=excluded.value;
end $function$
;

alter table public.profiles add column if not exists rewards_frozen boolean not null default false;
insert into reward_settings(key,value) values ('clone_autoban','1') on conflict (key) do nothing;

CREATE OR REPLACE FUNCTION public.admin_set_frozen(p_user uuid, p_frozen boolean)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not is_admin() then raise exception 'هذه العملية للمشرفين فقط'; end if;
  update profiles set rewards_frozen=p_frozen where id=p_user;
end $function$;

