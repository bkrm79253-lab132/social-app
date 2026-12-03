-- تواصل (Tawasol) - consolidated database schema
-- Run once in the Supabase SQL Editor of a fresh project, top to bottom.
-- Migration history in application order. Mostly idempotent; if a statement
-- errors on a fresh project, run the sections separately and report it.
-- Deliberately EXCLUDED: any payments/recharge/withdrawal schema (not built).

-- ============================================================
-- v1: profiles + messages + base RLS
-- ============================================================
-- شغّل الملف ده في Supabase -> SQL Editor

-- جدول الملفات الشخصية
create table if not exists profiles (
  id uuid primary key references auth.users on delete cascade,
  display_name text,
  created_at timestamptz not null default now()
);

-- جدول الرسايل
create table if not exists messages (
  id bigint generated always as identity primary key,
  room text not null default 'lobby',
  sender uuid not null references auth.users on delete cascade default auth.uid(),
  sender_name text,
  body text not null check (char_length(body) <= 2000),
  created_at timestamptz not null default now()
);

-- حماية الصفوف
alter table profiles enable row level security;
alter table messages enable row level security;

create policy "profiles readable by members"
  on profiles for select to authenticated using (true);

create policy "insert own profile"
  on profiles for insert to authenticated with check (auth.uid() = id);

create policy "update own profile"
  on profiles for update to authenticated using (auth.uid() = id);

create policy "messages readable by members"
  on messages for select to authenticated using (true);

create policy "insert own messages"
  on messages for insert to authenticated with check (auth.uid() = sender);

-- تفعيل الاستقبال اللحظي للرسايل
alter publication supabase_realtime add table messages;

-- ============================================================
-- v2: balances + calls + blocks
-- ============================================================
-- المرحلة 1.5: نوع المستخدم، رصيد تجريبي، مكالمات، حظر وإبلاغ، إشراف على الرسايل
-- شغّل الملف ده كله في Supabase -> SQL Editor -> Run

-- 1) نوع المستخدم في الملف الشخصي
alter table profiles add column if not exists gender text check (gender in ('male','female'));

-- 2) أرصدة تجريبية (للتجربة فقط، مش فلوس حقيقية)
create table if not exists balances (
  user_id uuid primary key references auth.users on delete cascade,
  credits int not null default 100,
  updated_at timestamptz not null default now()
);
alter table balances enable row level security;
drop policy if exists "read own balance" on balances;
create policy "read own balance" on balances for select to authenticated using (auth.uid() = user_id);
grant select on balances to authenticated;

-- 3) سجل المكالمات
create table if not exists calls (
  id uuid primary key default gen_random_uuid(),
  caller uuid not null references auth.users,
  callee uuid not null references auth.users,
  channel text not null default 'test-room',
  started_at timestamptz not null default now(),
  ended_at timestamptz,
  seconds int,
  charged int not null default 0
);
alter table calls enable row level security;
drop policy if exists "read own calls" on calls;
create policy "read own calls" on calls for select to authenticated using (auth.uid() in (caller, callee));
grant select on calls to authenticated;

-- 4) الحظر
create table if not exists blocks (
  blocker uuid not null references auth.users,
  blocked uuid not null references auth.users,
  created_at timestamptz not null default now(),
  primary key (blocker, blocked)
);
alter table blocks enable row level security;
drop policy if exists "own blocks" on blocks;
create policy "own blocks" on blocks for all to authenticated using (auth.uid() = blocker) with check (auth.uid() = blocker);
grant select, insert, delete on blocks to authenticated;

-- 5) البلاغات
create table if not exists reports (
  id bigint generated always as identity primary key,
  reporter uuid not null references auth.users,
  reported uuid not null references auth.users,
  reason text,
  created_at timestamptz not null default now()
);
alter table reports enable row level security;
drop policy if exists "insert own reports" on reports;
create policy "insert own reports" on reports for insert to authenticated with check (auth.uid() = reporter);
grant insert on reports to authenticated;
grant usage on sequence reports_id_seq to authenticated;

-- 6) بدء مكالمة (الخصم بيتم من السيرفر فقط)
create or replace function start_call(p_callee uuid)
returns uuid language plpgsql security definer set search_path = public as $$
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
end $$;

-- 7) إنهاء مكالمة وتسوية الرصيد التجريبي (ذكر يكلم أنثى: يتخصم منه ويتحول لها)
create or replace function end_call(p_call uuid)
returns int language plpgsql security definer set search_path = public as $$
declare v_call calls%rowtype; v_secs int; v_min int := 0; v_g_caller text; v_g_callee text;
begin
  select * into v_call from calls where id = p_call;
  if v_call.id is null then raise exception 'call not found'; end if;
  if auth.uid() not in (v_call.caller, v_call.callee) then raise exception 'not your call'; end if;
  if v_call.ended_at is not null then return v_call.charged; end if;
  v_secs := greatest(1, extract(epoch from (now() - v_call.started_at))::int);
  select gender into v_g_caller from profiles where id = v_call.caller;
  select gender into v_g_callee from profiles where id = v_call.callee;
  if v_g_caller = 'male' and v_g_callee = 'female' then
    v_min := ceil(v_secs / 60.0);
    insert into balances (user_id) values (v_call.caller), (v_call.callee) on conflict (user_id) do nothing;
    v_min := least(v_min, (select credits from balances where user_id = v_call.caller for update));
    update balances set credits = credits - v_min, updated_at = now() where user_id = v_call.caller;
    update balances set credits = credits + v_min, updated_at = now() where user_id = v_call.callee;
  end if;
  update calls set ended_at = now(), seconds = v_secs, charged = v_min where id = p_call;
  return v_min;
end $$;

revoke all on function start_call(uuid) from public, anon;
revoke all on function end_call(uuid) from public, anon;
grant execute on function start_call(uuid) to authenticated;
grant execute on function end_call(uuid) to authenticated;

-- 8) الإشراف على الرسايل + رصيد الشات (سيرفر، مش من العميل)
create or replace function moderate_and_charge_message()
returns trigger language plpgsql security definer set search_path = public as $$
declare v_g_sender text; v_other uuid; v_g_other text; v_bal int;
declare v_clean text;
begin
  v_clean := lower(coalesce(NEW.body, ''));

  -- منع أرقام الهواتف (8 أرقام أو أكتر، حتى لو بينها مسافات أو شرطات)
  if regexp_replace(v_clean, '[^0-9٠-٩۰-۹]', '', 'g') ~ '[0-9٠-٩۰-۹]{8,}' then
    raise exception 'ممنوع تبعت أرقام هواتف في الشات';
  end if;

  -- منع أسماء التطبيقات التانية (إنجليزي وعربي، حتى بحروف متباعدة)
  if v_clean ~* 'w[\s.\-_]*h[\s.\-_]*a[\s.\-_]*t[\s.\-_]*s[\s.\-_]*a[\s.\-_]*p'
    or v_clean ~* 't[\s.\-_]*e[\s.\-_]*l[\s.\-_]*e[\s.\-_]*g[\s.\-_]*r[\s.\-_]*a[\s.\-_]*m'
    or v_clean ~* 'i[\s.\-_]*n[\s.\-_]*s[\s.\-_]*t[\s.\-_]*a[\s.\-_]*g[\s.\-_]*r[\s.\-_]*a[\s.\-_]*m'
    or v_clean ~* 's[\s.\-_]*n[\s.\-_]*a[\s.\-_]*p[\s.\-_]*c[\s.\-_]*h[\s.\-_]*a[\s.\-_]*t'
    or v_clean ~ '(و[\s.\-_]*ا[\s.\-_]*ت[\s.\-_]*س|ت[\s.\-_]*ل[\s.\-_]*ي[\s.\-_]*ج[\s.\-_]*ر[\s.\-_]*ا[\s.\-_]*م|ت[\s.\-_]*ي[\s.\-_]*ل[\s.\-_]*ي[\s.\-_]*ج[\s.\-_]*ر[\s.\-_]*ا[\s.\-_]*م|ا[\s.\-_]*ن[\s.\-_]*س[\s.\-_]*ت[\s.\-_]*(ا|ج)[\s.\-_]*ر[\s.\-_]*ا[\s.\-_]*م|إ[\s.\-_]*ن[\s.\-_]*س[\s.\-_]*ت[\s.\-_]*ق[\s.\-_]*ر[\s.\-_]*ا[\s.\-_]*م|س[\s.\-_]*ن[\s.\-_]*ا[\s.\-_]*ب)'
  then
    raise exception 'ممنوع ذكر أسماء تطبيقات تانية في الشات';
  end if;

  -- منع الكلام الخارج (قائمة مختصرة)
  if v_clean ~ '(خ[\s.\-_]*ر[\s.\-_]*ا|ك[\s.\-_]*س|ز[\s.\-_]*ب|ش[\s.\-_]*ر[\s.\-_]*م[\s.\-_]*و[\s.\-_]*ط|ع[\s.\-_]*ا[\s.\-_]*ر|ق[\s.\-_]*ح[\s.\-_]*ب|f[\s.\-_]*u[\s.\-_]*c[\s.\-_]*k|s[\s.\-_]*h[\s.\-_]*i[\s.\-_]*t|b[\s.\-_]*i[\s.\-_]*t[\s.\-_]*c[\s.\-_]*h)' then
    raise exception 'ممنوع الكلام الخارج أو الإهانات في الشات';
  end if;

  -- رصيد الشات التجريبي في الغرف الخاصة (dm_<uuid>_<uuid>)
  if NEW.room like 'dm\_%' then
    select gender into v_g_sender from profiles where id = NEW.sender;
    select id into v_other from profiles
      where id::text = any (string_to_array(substring(NEW.room from 4), '_')) and id <> NEW.sender
      limit 1;
    if v_other is not null then
      select gender into v_g_other from profiles where id = v_other;
      insert into balances (user_id) values (NEW.sender), (v_other) on conflict (user_id) do nothing;
      if v_g_sender = 'male' and v_g_other = 'female' then
        select credits into v_bal from balances where user_id = NEW.sender for update;
        if v_bal < 1 then raise exception 'رصيدك التجريبي خلص، مفيش رسايل مدفوعة دلوقتي'; end if;
        update balances set credits = credits - 1, updated_at = now() where user_id = NEW.sender;
      elsif v_g_sender = 'female' and v_g_other = 'male' then
        update balances set credits = credits + 1, updated_at = now() where user_id = NEW.sender;
      end if;
    end if;
  end if;

  return NEW;
end $$;

drop trigger if exists trg_moderate_message on messages;
create trigger trg_moderate_message
  before insert on messages
  for each row execute function moderate_and_charge_message();

-- ============================================================
-- v3
-- ============================================================
alter table profiles add column if not exists supporter_points int not null default 0;

create table if not exists gifts (
  id bigint generated always as identity primary key,
  sender uuid references auth.users not null,
  receiver uuid references auth.users not null,
  gift_name text not null,
  cost int not null,
  created_at timestamptz default now()
);
alter table gifts enable row level security;
grant select on gifts to authenticated;
grant insert on gifts to authenticated;
create policy "users see own gifts" on gifts for select to authenticated
  using (auth.uid() = sender or auth.uid() = receiver);

do $$
begin
  if not exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime' and tablename = 'gifts') then
    alter publication supabase_realtime add table gifts;
  end if;
end $$;

create or replace function send_gift(p_receiver uuid, p_gift_name text, p_cost int)
returns void language plpgsql security definer set search_path = public as $$
declare
  v_sender uuid := auth.uid();
  v_bal int;
begin
  if v_sender is null then raise exception 'not authenticated'; end if;
  if p_cost <= 0 then raise exception 'invalid cost'; end if;
  insert into balances (user_id, credits) values (v_sender, 100)
    on conflict (user_id) do nothing;
  insert into balances (user_id, credits) values (p_receiver, 100)
    on conflict (user_id) do nothing;
  select credits into v_bal from balances where user_id = v_sender for update;
  if v_bal < p_cost then raise exception 'رصيدك التجريبي مش كفاية'; end if;
  update balances set credits = credits - p_cost where user_id = v_sender;
  update balances set credits = credits + p_cost where user_id = p_receiver;
  insert into profiles (id, display_name, gender, supporter_points)
    values (v_sender, '', '', p_cost)
    on conflict (id) do update set supporter_points = profiles.supporter_points + p_cost;
  insert into gifts (sender, receiver, gift_name, cost) values (v_sender, p_receiver, p_gift_name, p_cost);
end $$;

-- ============================================================
-- v4
-- ============================================================
-- v4: pricing + 10k starting balance
alter table balances alter column credits set default 10000;
update balances set credits = 10000;

alter table calls add column if not exists mode text not null default 'voice';

create or replace function start_call(p_callee uuid, p_mode text default 'voice')
returns uuid language plpgsql security definer set search_path = public as $$
declare v_caller uuid := auth.uid();
declare v_g_caller text; v_g_callee text; v_call uuid; v_bal int; v_rate int;
begin
  if v_caller is null then raise exception 'not authenticated'; end if;
  if v_caller = p_callee then raise exception 'cannot call yourself'; end if;
  select gender into v_g_caller from profiles where id = v_caller;
  select gender into v_g_callee from profiles where id = p_callee;
  if exists (select 1 from blocks where (blocker = v_caller and blocked = p_callee) or (blocker = p_callee and blocked = v_caller)) then
    raise exception 'user blocked';
  end if;
  insert into balances (user_id) values (v_caller) on conflict (user_id) do nothing;
  v_rate := case when p_mode = 'video' then 100 else 50 end;
  if v_g_caller = 'male' and v_g_callee = 'female' then
    select credits into v_bal from balances where user_id = v_caller;
    if v_bal < v_rate then raise exception 'رصيدك التجريبي مش كفاية'; end if;
  end if;
  insert into calls (caller, callee, mode) values (v_caller, p_callee, p_mode) returning id into v_call;
  return v_call;
end $$;

create or replace function end_call(p_call uuid)
returns int language plpgsql security definer set search_path = public as $$
declare v_call calls%rowtype; v_secs int; v_min int := 0; v_cost int := 0; v_g_caller text; v_g_callee text; v_rate int;
begin
  select * into v_call from calls where id = p_call;
  if v_call.id is null then raise exception 'call not found'; end if;
  if auth.uid() not in (v_call.caller, v_call.callee) then raise exception 'not your call'; end if;
  if v_call.ended_at is not null then return v_call.charged; end if;
  v_secs := greatest(1, extract(epoch from (now() - v_call.started_at))::int);
  select gender into v_g_caller from profiles where id = v_call.caller;
  select gender into v_g_callee from profiles where id = v_call.callee;
  if v_g_caller = 'male' and v_g_callee = 'female' then
    v_rate := case when v_call.mode = 'video' then 100 else 50 end;
    v_min := ceil(v_secs / 60.0);
    v_cost := v_min * v_rate;
    insert into balances (user_id) values (v_call.caller), (v_call.callee) on conflict (user_id) do nothing;
    v_cost := least(v_cost, (select credits from balances where user_id = v_call.caller for update));
    update balances set credits = credits - v_cost, updated_at = now() where user_id = v_call.caller;
    update balances set credits = credits + v_cost, updated_at = now() where user_id = v_call.callee;
  end if;
  update calls set ended_at = now(), seconds = v_secs, charged = v_cost where id = p_call;
  return v_cost;
end $$;

revoke all on function start_call(uuid, text) from public, anon;
revoke all on function end_call(uuid) from public, anon;
grant execute on function start_call(uuid, text) to authenticated;
grant execute on function end_call(uuid) to authenticated;

-- ============================================================
-- v5
-- ============================================================
create or replace function public.moderate_and_charge_message() returns trigger language plpgsql security definer set search_path to 'public' as $function$ declare v_g_sender text; v_other uuid; v_g_other text; v_bal int; declare v_clean text; begin v_clean := lower(coalesce(NEW.body, '')); if regexp_replace(v_clean, '[^0-9٠-٩۰-۹]', '', 'g') ~ '[0-9٠-٩۰-۹]{8,}' then raise exception 'ممنوع تبعت أرقام هواتف في الشات'; end if; if v_clean ~* 'w[\s.\-_]*h[\s.\-_]*a[\s.\-_]*t[\s.\-_]*s[\s.\-_]*a[\s.\-_]*p' or v_clean ~* 't[\s.\-_]*e[\s.\-_]*l[\s.\-_]*e[\s.\-_]*g[\s.\-_]*r[\s.\-_]*a[\s.\-_]*m' or v_clean ~* 'i[\s.\-_]*n[\s.\-_]*s[\s.\-_]*t[\s.\-_]*a[\s.\-_]*g[\s.\-_]*r[\s.\-_]*a[\s.\-_]*m' or v_clean ~* 's[\s.\-_]*n[\s.\-_]*a[\s.\-_]*p[\s.\-_]*c[\s.\-_]*h[\s.\-_]*a[\s.\-_]*t' or v_clean ~ '(و[\s.\-_]*ا[\s.\-_]*ت[\s.\-_]*س|ت[\s.\-_]*ل[\s.\-_]*ي[\s.\-_]*ج[\s.\-_]*ر[\s.\-_]*ا[\s.\-_]*م|ت[\s.\-_]*ي[\s.\-_]*ل[\s.\-_]*ي[\s.\-_]*ج[\s.\-_]*ر[\s.\-_]*ا[\s.\-_]*م|ا[\s.\-_]*ن[\s.\-_]*س[\s.\-_]*ت[\s.\-_]*(ا|ج)[\s.\-_]*ر[\s.\-_]*ا[\s.\-_]*م|إ[\s.\-_]*ن[\s.\-_]*س[\s.\-_]*ت[\s.\-_]*ق[\s.\-_]*ر[\s.\-_]*ا[\s.\-_]*م|س[\s.\-_]*ن[\s.\-_]*ا[\s.\-_]*ب)' then raise exception 'ممنوع ذكر أسماء تطبيقات تانية في الشات'; end if; if v_clean ~ '(خ[\s.\-_]*ر[\s.\-_]*ا|ك[\s.\-_]*س|ز[\s.\-_]*ب|ش[\s.\-_]*ر[\s.\-_]*م[\s.\-_]*و[\s.\-_]*ط|ع[\s.\-_]*ا[\s.\-_]*ر|ق[\s.\-_]*ح[\s.\-_]*ب|f[\s.\-_]*u[\s.\-_]*c[\s.\-_]*k|s[\s.\-_]*h[\s.\-_]*i[\s.\-_]*t|b[\s.\-_]*i[\s.\-_]*t[\s.\-_]*c[\s.\-_]*h)' then raise exception 'ممنوع الكلام الخارج أو الإهانات في الشات'; end if; if NEW.room like 'dm\_%' then select gender into v_g_sender from profiles where id = NEW.sender; select id into v_other from profiles where id::text = any (string_to_array(substring(NEW.room from 4), '_')) and id <> NEW.sender limit 1; if v_other is not null then select gender into v_g_other from profiles where id = v_other; insert into balances (user_id) values (NEW.sender), (v_other) on conflict (user_id) do nothing; if v_g_sender = 'male' and v_g_other = 'female' then select credits into v_bal from balances where user_id = NEW.sender for update; if v_bal < 1 then raise exception 'رصيدك التجريبي خلص، مفيش رسايل مدفوعة دلوقتي'; end if; update balances set credits = credits - 1, updated_at = now() where user_id = NEW.sender; update balances set credits = credits + 1, updated_at = now() where user_id = v_other; end if; end if; end if; return NEW; end $function$;
alter table profiles add column if not exists height int, add column if not exists weight int, add column if not exists region text, add column if not exists avatar text default '🙂';

-- ============================================================
-- v6
-- ============================================================
alter table profiles add column if not exists dnd boolean not null default false;

create or replace function start_call(p_callee uuid, p_mode text default 'voice')
returns uuid language plpgsql security definer set search_path = public as $$
declare v_caller uuid := auth.uid();
declare v_g_caller text; v_g_callee text; v_call uuid; v_bal int; v_rate int; v_dnd boolean;
begin
  if v_caller is null then raise exception 'not authenticated'; end if;
  if v_caller = p_callee then raise exception 'cannot call yourself'; end if;
  select gender into v_g_caller from profiles where id = v_caller;
  select gender, dnd into v_g_callee, v_dnd from profiles where id = p_callee;
  if exists (select 1 from blocks where (blocker = v_caller and blocked = p_callee) or (blocker = p_callee and blocked = v_caller)) then
    raise exception 'user blocked';
  end if;
  if v_dnd then raise exception 'المستخدم غير متاح دلوقتي (وضع عدم الإزعاج)'; end if;
  insert into balances (user_id) values (v_caller) on conflict (user_id) do nothing;
  v_rate := case when p_mode = 'video' then 100 else 50 end;
  if v_g_caller = 'male' and v_g_callee = 'female' then
    select credits into v_bal from balances where user_id = v_caller;
    if v_bal < v_rate then raise exception 'رصيدك التجريبي مش كفاية'; end if;
  end if;
  insert into calls (caller, callee, mode) values (v_caller, p_callee, p_mode) returning id into v_call;
  return v_call;
end $$;

revoke all on function start_call(uuid, text) from public, anon;
grant execute on function start_call(uuid, text) to authenticated;

-- ============================================================
-- v7
-- ============================================================
-- v7: إصلاح محاسبة المكالمات
-- 1) الخصم حسب النوع (الذكر يدفع لما الطرف التاني أنثى) مش حسب مين بدأ المكالمة
-- 2) end_call آمن ضد التكرار (قفل الصف)
-- 3) heartbeat كل 15 ثانية + إنهاء تلقائي لو الرصيد مش كفاية
-- 4) إنهاء أمان للمكالمات المعلقة (العميل اختفى) بحد أقصى لآخر نبضة + سماحية

alter table calls add column if not exists last_beat timestamptz not null default now();

-- تحديد الطرف الدافع والمستفيد حسب النوع
create or replace function call_parties(p_call uuid, out payer uuid, out payee uuid, out rate int)
language plpgsql security definer set search_path = public as $$
declare v_call calls%rowtype; v_g_caller text; v_g_callee text;
begin
  select * into v_call from calls where id = p_call;
  if v_call.id is null then raise exception 'call not found'; end if;
  select gender into v_g_caller from profiles where id = v_call.caller;
  select gender into v_g_callee from profiles where id = v_call.callee;
  rate := case when v_call.mode = 'video' then 100 else 50 end;
  if v_g_caller = 'male' and v_g_callee = 'female' then payer := v_call.caller; payee := v_call.callee;
  elsif v_g_callee = 'male' and v_g_caller = 'female' then payer := v_call.callee; payee := v_call.caller;
  else payer := null; payee := null; end if;
end $$;

-- بدء مكالمة: فحص رصيد الدافع + منع مكالمتين متزامنتين + إنهاء المكالمات المعلقة القديمة
create or replace function start_call(p_callee uuid, p_mode text default 'voice')
returns uuid language plpgsql security definer set search_path = public as $$
declare v_caller uuid := auth.uid();
declare v_g_caller text; v_g_callee text; v_call uuid; v_bal int; v_rate int; v_dnd boolean; v_payer uuid;
begin
  if v_caller is null then raise exception 'not authenticated'; end if;
  if v_caller = p_callee then raise exception 'cannot call yourself'; end if;
  if p_mode not in ('voice','video') then raise exception 'bad mode'; end if;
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
end $$;

-- نبضة كل 15 ثانية من الطرفين. بترجع false لو المكالمة لازم تقفل (رصيد خلص أو المكالمة مقفولة)
create or replace function heartbeat_call(p_call uuid)
returns boolean language plpgsql security definer set search_path = public as $$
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
end $$;

-- إنهاء مكالمة وتسوية الرصيد: آمن ضد التكرار، والمدة بحد أقصى آخر نبضة + 45 ثانية
create or replace function end_call(p_call uuid)
returns int language plpgsql security definer set search_path = public as $$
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
end $$;

revoke all on function start_call(uuid, text) from public, anon;
revoke all on function end_call(uuid) from public, anon;
revoke all on function heartbeat_call(uuid) from public, anon;
revoke all on function call_parties(uuid) from public, anon;
grant execute on function start_call(uuid, text) to authenticated;
grant execute on function end_call(uuid) to authenticated;
grant execute on function heartbeat_call(uuid) to authenticated;

-- ============================================================
-- v8-moderation (no payments)
-- ============================================================
-- schema v8 (moderation only): block + report + account deletion + adult confirmation + admin queue
-- NO payments, recharge, agents, withdrawals or flags in this schema.

-- 1) profiles: admin role + adult confirmation
alter table profiles add column if not exists role text not null default 'user';
alter table profiles add column if not exists is_adult_confirmed boolean not null default false;

-- 2) blocks (ensure exists; RPC-only via RLS, no client policies)
create table if not exists blocks (
  blocker uuid not null,
  blocked uuid not null,
  created_at timestamptz not null default now(),
  primary key (blocker, blocked)
);
alter table blocks enable row level security;

-- 3) reports queue (RPC-only)
create table if not exists reports (
  id uuid primary key default gen_random_uuid(),
  reporter uuid not null,
  reported uuid not null,
  reason text not null default '',
  status text not null default 'pending' check (status in ('pending','reviewed')),
  created_at timestamptz not null default now()
);
alter table reports enable row level security;

-- 4) RPCs
create or replace function is_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists(select 1 from profiles where id = auth.uid() and role = 'admin')
$$;

create or replace function get_my_role() returns text
language sql stable security definer set search_path = public as $$
  select coalesce((select role from profiles where id = auth.uid()), 'user')
$$;

create or replace function block_user(p_target uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  if p_target is null or p_target = auth.uid() then raise exception 'bad target'; end if;
  insert into blocks (blocker, blocked) values (auth.uid(), p_target) on conflict do nothing;
end $$;

create or replace function unblock_user(p_target uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  delete from blocks where blocker = auth.uid() and blocked = p_target;
end $$;

create or replace function get_my_blocks() returns setof uuid
language sql stable security definer set search_path = public as $$
  select blocked from blocks where blocker = auth.uid()
$$;

create or replace function report_user(p_target uuid, p_reason text default '') returns void
language plpgsql security definer set search_path = public as $$
begin
  if p_target is null or p_target = auth.uid() then raise exception 'bad target'; end if;
  insert into reports (reporter, reported, reason) values (auth.uid(), p_target, left(coalesce(p_reason,''), 500));
end $$;

create or replace function admin_get_reports(p_limit int default 100)
returns setof reports
language plpgsql stable security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  return query select * from reports order by created_at desc limit least(p_limit, 500);
end $$;

create or replace function admin_mark_report(p_id uuid, p_status text) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  if p_status not in ('pending','reviewed') then raise exception 'bad status'; end if;
  update reports set status = p_status where id = p_id;
end $$;

create or replace function delete_my_account() returns void
language plpgsql security definer set search_path = public as $$
declare v_me uuid := auth.uid();
begin
  if v_me is null then raise exception 'not authenticated'; end if;
  delete from balances where user_id = v_me;
  delete from blocks where blocker = v_me or blocked = v_me;
  delete from profiles where id = v_me;
  delete from auth.users where id = v_me;
end $$;

-- 5) enforce blocks in DMs (redefine message trigger with block check added)
create or replace function public.moderate_and_charge_message() returns trigger language plpgsql security definer set search_path to 'public' as $function$
declare v_g_sender text; v_other uuid; v_g_other text; v_bal int;
declare v_clean text;
begin
  v_clean := lower(coalesce(NEW.body, ''));
  if regexp_replace(v_clean, '[^0-9٠-٩۰-۹]', '', 'g') ~ '[0-9٠-٩۰-۹]{8,}' then raise exception 'ممنوع تبعت أرقام هواتف في الشات'; end if;
  if v_clean ~* 'w[\s.\-_]*h[\s.\-_]*a[\s.\-_]*t[\s.\-_]*s[\s.\-_]*a[\s.\-_]*p' or v_clean ~* 't[\s.\-_]*e[\s.\-_]*l[\s.\-_]*e[\s.\-_]*g[\s.\-_]*r[\s.\-_]*a[\s.\-_]*m' or v_clean ~* 'i[\s.\-_]*n[\s.\-_]*s[\s.\-_]*t[\s.\-_]*a[\s.\-_]*g[\s.\-_]*r[\s.\-_]*a[\s.\-_]*m' or v_clean ~* 's[\s.\-_]*n[\s.\-_]*a[\s.\-_]*p[\s.\-_]*c[\s.\-_]*h[\s.\-_]*a[\s.\-_]*t' then raise exception 'ممنوع ذكر أسماء تطبيقات تانية في الشات'; end if;
  if v_clean ~ '(و[\s.\-_]*ا[\s.\-_]*ت[\s.\-_]*س|ت[\s.\-_]*ل[\s.\-_]*ي[\s.\-_]*ج[\s.\-_]*ر[\s.\-_]*ا[\s.\-_]*م|ت[\s.\-_]*ي[\s.\-_]*ل[\s.\-_]*ي[\s.\-_]*ج[\s.\-_]*ر[\s.\-_]*ا[\s.\-_]*م|ا[\s.\-_]*ن[\s.\-_]*س[\s.\-_]*ت[\s.\-_]*(ا|ج)[\s.\-_]*ر[\s.\-_]*ا[\s.\-_]*م|إ[\s.\-_]*ن[\s.\-_]*س[\s.\-_]*ت[\s.\-_]*ق[\s.\-_]*ر[\s.\-_]*ا[\s.\-_]*م|س[\s.\-_]*ن[\s.\-_]*ا[\s.\-_]*ب)' then raise exception 'ممنوع ذكر أسماء تطبيقات تانية في الشات'; end if;
  if v_clean ~ '(خ[\s.\-_]*ر[\s.\-_]*ا|ك[\s.\-_]*س|ز[\s.\-_]*ب|ش[\s.\-_]*ر[\s.\-_]*م[\s.\-_]*و[\s.\-_]*ط|ع[\s.\-_]*ا[\s.\-_]*ر|ق[\s.\-_]*ح[\s.\-_]*ب|f[\s.\-_]*u[\s.\-_]*c[\s.\-_]*k|s[\s.\-_]*h[\s.\-_]*i[\s.\-_]*t|b[\s.\-_]*i[\s.\-_]*t[\s.\-_]*c[\s.\-_]*h)' then raise exception 'ممنوع الكلام الخارج أو الإهانات في الشات'; end if;
  if NEW.room like 'dm\_%' then
    select gender into v_g_sender from profiles where id = NEW.sender;
    select id into v_other from profiles where id::text = any (string_to_array(substring(NEW.room from 4), '_')) and id <> NEW.sender limit 1;
    if v_other is not null then
      if exists (select 1 from blocks where (blocker = NEW.sender and blocked = v_other) or (blocker = v_other and blocked = NEW.sender)) then
        raise exception 'user blocked';
      end if;
      select gender into v_g_other from profiles where id = v_other;
      insert into balances (user_id) values (NEW.sender), (v_other) on conflict (user_id) do nothing;
      if v_g_sender = 'male' and v_g_other = 'female' then
        select credits into v_bal from balances where user_id = NEW.sender;
        if v_bal is null or v_bal < 1 then raise exception 'مفيش رصيد كفاية للرسايل المدفوعة'; end if;
        update balances set credits = credits - 1, updated_at = now() where user_id = NEW.sender;
        update balances set credits = credits + 1, updated_at = now() where user_id = v_other;
      end if;
    end if;
  end if;
  return NEW;
end $function$;

-- 6) bootstrap: حازم test account = admin (for the reports queue)
update profiles set role = 'admin' where id = 'a51b0dee-2bc1-4780-8a61-8b71d2e2e135';

-- ============================================================
-- fix2
-- ============================================================
drop function if exists public.admin_mark_report(uuid, text);

-- ============================================================
-- fix3
-- ============================================================
alter table public.reports add column if not exists status text not null default 'pending';

-- ============================================================
-- tables
-- ============================================================
select table_name, string_agg(column_name::text || ' ' || data_type, ', ' order by ordinal_position) as cols
from information_schema.columns
where table_schema='public' and table_name in ('calls','follows','conversation_hides','messages','profiles')
group by table_name;

-- ============================================================
-- follows
-- ============================================================
create table if not exists public.follows (
  follower uuid not null references profiles(id) on delete cascade,
  followed uuid not null references profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (follower, followed)
);
alter table public.follows enable row level security;
drop policy if exists "follows read own" on public.follows;
create policy "follows read own" on public.follows for select using (follower = auth.uid() or followed = auth.uid());
drop policy if exists "follows insert own" on public.follows;
create policy "follows insert own" on public.follows for insert with check (follower = auth.uid() and followed <> auth.uid());
drop policy if exists "follows delete own" on public.follows;
create policy "follows delete own" on public.follows for delete using (follower = auth.uid());

create table if not exists public.conversation_hides (
  user_id uuid not null references auth.users(id) on delete cascade,
  room text not null,
  hidden_at timestamptz not null default now(),
  primary key (user_id, room)
);
alter table public.conversation_hides enable row level security;
drop policy if exists "hides own" on public.conversation_hides;
create policy "hides own" on public.conversation_hides for all using (user_id = auth.uid()) with check (user_id = auth.uid());

alter table public.calls enable row level security;
drop policy if exists "calls read own" on public.calls;
create policy "calls read own" on public.calls for select using (caller = auth.uid() or callee = auth.uid());

create or replace function public.follow_user(p_target uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  if p_target is null or p_target = auth.uid() then raise exception 'bad target'; end if;
  if exists (select 1 from blocks where (blocker = auth.uid() and blocked = p_target) or (blocker = p_target and blocked = auth.uid())) then raise exception 'user blocked'; end if;
  insert into follows (follower, followed) values (auth.uid(), p_target) on conflict do nothing;
end $$;

create or replace function public.unfollow_user(p_target uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  delete from follows where follower = auth.uid() and followed = p_target;
end $$;

create or replace function public.hide_conversation(p_room text) returns void
language plpgsql security definer set search_path = public as $$
begin
  if p_room is null or p_room not like 'dm\_%' then raise exception 'bad room'; end if;
  if not (auth.uid()::text = any (string_to_array(substring(p_room from 4), '_'))) then raise exception 'not a participant'; end if;
  insert into conversation_hides (user_id, room) values (auth.uid(), p_room) on conflict do nothing;
end $$;

create or replace function public.moderate_and_charge_message() returns trigger language plpgsql security definer set search_path to 'public' as $function$
declare v_g_sender text; v_other uuid; v_g_other text; v_bal int;
declare v_clean text;
begin
  v_clean := lower(coalesce(NEW.body, ''));
  if regexp_replace(v_clean, '[^0-9٠-٩۰-۹]', '', 'g') ~ '[0-9٠-٩۰-۹]{8,}' then raise exception 'ممنوع تبعت أرقام هواتف في الشات'; end if;
  if v_clean ~* 'w[\s.\-_]*h[\s.\-_]*a[\s.\-_]*t[\s.\-_]*s[\s.\-_]*a[\s.\-_]*p' or v_clean ~* 't[\s.\-_]*e[\s.\-_]*l[\s.\-_]*e[\s.\-_]*g[\s.\-_]*r[\s.\-_]*a[\s.\-_]*m' or v_clean ~* 'i[\s.\-_]*n[\s.\-_]*s[\s.\-_]*t[\s.\-_]*a[\s.\-_]*g[\s.\-_]*r[\s.\-_]*a[\s.\-_]*m' or v_clean ~* 's[\s.\-_]*n[\s.\-_]*a[\s.\-_]*p[\s.\-_]*c[\s.\-_]*h[\s.\-_]*a[\s.\-_]*t' then raise exception 'ممنوع ذكر أسماء تطبيقات تانية في الشات'; end if;
  if v_clean ~ '(و[\s.\-_]*ا[\s.\-_]*ت[\s.\-_]*س|ت[\s.\-_]*ل[\s.\-_]*ي[\s.\-_]*ج[\s.\-_]*ر[\s.\-_]*ا[\s.\-_]*م|ت[\s.\-_]*ي[\s.\-_]*ل[\s.\-_]*ي[\s.\-_]*ج[\s.\-_]*ر[\s.\-_]*ا[\s.\-_]*م|ا[\s.\-_]*ن[\s.\-_]*س[\s.\-_]*ت[\s.\-_]*(ا|ج)[\s.\-_]*ر[\s.\-_]*ا[\s.\-_]*م|س[\s.\-_]*ن[\s.\-_]*ا[\s.\-_]*ب)' then raise exception 'ممنوع ذكر أسماء تطبيقات تانية في الشات'; end if;
  if v_clean ~ '(خ[\s.\-_]*ر[\s.\-_]*ا|ك[\s.\-_]*س|ز[\s.\-_]*ب|ش[\s.\-_]*ر[\s.\-_]*م[\s.\-_]*و[\s.\-_]*ط|ع[\s.\-_]*ا[\s.\-_]*ر|ق[\s.\-_]*ح[\s.\-_]*ب|f[\s.\-_]*u[\s.\-_]*c[\s.\-_]*k|s[\s.\-_]*h[\s.\-_]*i[\s.\-_]*t|b[\s.\-_]*i[\s.\-_]*t[\s.\-_]*c[\s.\-_]*h)' then raise exception 'ممنوع الكلام الخارج أو الإهانات في الشات'; end if;
  if NEW.room like 'dm\_%' then
    select gender into v_g_sender from profiles where id = NEW.sender;
    select id into v_other from profiles where id::text = any (string_to_array(substring(NEW.room from 4), '_')) and id <> NEW.sender limit 1;
    if v_other is not null then
      if exists (select 1 from blocks where (blocker = NEW.sender and blocked = v_other) or (blocker = v_other and blocked = NEW.sender)) then
        raise exception 'user blocked';
      end if;
      delete from conversation_hides where room = NEW.room and user_id <> NEW.sender;
      select gender into v_g_other from profiles where id = v_other;
      insert into balances (user_id) values (NEW.sender), (v_other) on conflict (user_id) do nothing;
      if v_g_sender = 'male' and v_g_other = 'female' then
        select credits into v_bal from balances where user_id = NEW.sender;
        if v_bal is null or v_bal < 1 then raise exception 'مفيش رصيد كفاية للرسايل المدفوعة'; end if;
        update balances set credits = credits - 1, updated_at = now() where user_id = NEW.sender;
        update balances set credits = credits + 1, updated_at = now() where user_id = v_other;
      end if;
    end if;
  end if;
  return NEW;
end $function$;

-- ============================================================
-- grants
-- ============================================================
grant select, insert, delete on public.follows to authenticated;
grant select, insert, delete on public.conversation_hides to authenticated;
delete from public.messages where room='dm_5a2dff6e-dc5c-4774-823e-d3d9d16b4ce8_a51b0dee-2bc1-4780-8a61-8b71d2e2e135' and body='اختبار إظهار';

-- ============================================================
-- admin
-- ============================================================
alter table public.profiles add column if not exists suspended boolean not null default false;

create or replace function public.admin_suspend_user(p_target uuid, p_suspend boolean) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  if p_target is null or p_target = auth.uid() then raise exception 'cannot suspend yourself'; end if;
  if exists (select 1 from profiles where id = p_target and role = 'admin') then raise exception 'cannot suspend admin'; end if;
  update profiles set suspended = p_suspend where id = p_target;
  update auth.users set banned_until = case when p_suspend then '2999-01-01'::timestamptz else null end where id = p_target;
end $$;

create or replace function public.admin_get_reports2(p_limit int default 100)
returns table (id bigint, reporter uuid, reported uuid, reporter_name text, reported_name text, reason text, status text, reported_suspended boolean, created_at timestamptz)
language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  return query select r.id::bigint, r.reporter, r.reported, coalesce(pr.display_name,'مستخدم'), coalesce(pd.display_name,'مستخدم'), r.reason, r.status, coalesce(pd.suspended,false), r.created_at
    from reports r
    left join profiles pr on pr.id = r.reporter
    left join profiles pd on pd.id = r.reported
    order by r.created_at desc limit least(p_limit, 500);
end $$;

create or replace function public.admin_mark_report(p_id text, p_status text) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  if p_status not in ('pending','reviewed','dismissed') then raise exception 'bad status'; end if;
  update reports set status = p_status where id::text = p_id;
end $$;

create or replace function public.admin_pending_reports_count() returns int
language plpgsql stable security definer set search_path = public as $$
begin
  if not is_admin() then return 0; end if;
  return (select count(*)::int from reports where status = 'pending');
end $$;

create or replace function public.check_sender_not_suspended() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if exists (select 1 from profiles where id = NEW.sender and suspended) then raise exception 'account suspended'; end if;
  return NEW;
end $$;
drop trigger if exists messages_check_suspended on public.messages;
create trigger messages_check_suspended before insert on public.messages for each row execute function public.check_sender_not_suspended();

create or replace function public.check_caller_not_suspended() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if exists (select 1 from profiles where id = NEW.caller and suspended) then raise exception 'account suspended'; end if;
  return NEW;
end $$;
drop trigger if exists calls_check_suspended on public.calls;
create trigger calls_check_suspended before insert on public.calls for each row execute function public.check_caller_not_suspended();

-- ============================================================
-- admin2
-- ============================================================
create or replace function public.admin_list_users(p_search text default '', p_limit int default 50)
returns table (id uuid, display_name text, gender text, suspended boolean, role text, created_at timestamptz)
language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  return query select p.id, p.display_name, p.gender, coalesce(p.suspended,false), coalesce(p.role,'user'), p.created_at
    from profiles p
    where p_search = '' or p.display_name ilike '%' || p_search || '%'
    order by p.created_at desc limit least(p_limit, 200);
end $$;

create or replace function public.admin_stats()
returns table (users_count int, calls_today int, minutes_today int, pending_reports int)
language plpgsql stable security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  return query select
    (select count(*)::int from profiles),
    (select count(*)::int from calls where started_at >= date_trunc('day', now())),
    (select coalesce(sum(seconds),0)::int / 60 from calls where started_at >= date_trunc('day', now())),
    (select count(*)::int from reports where status = 'pending');
end $$;

-- ============================================================
-- agencies
-- ============================================================
create table if not exists public.agencies (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  created_at timestamptz not null default now()
);
alter table public.agencies enable row level security;
alter table public.profiles add column if not exists agency_id uuid references public.agencies(id) on delete set null;

create or replace function public.admin_create_agency(p_name text) returns uuid
language plpgsql security definer set search_path = public as $$
declare v_id uuid;
begin
  if not is_admin() then raise exception 'not admin'; end if;
  if p_name is null or length(trim(p_name)) < 2 then raise exception 'bad name'; end if;
  insert into agencies (name) values (trim(p_name)) returning id into v_id;
  return v_id;
end $$;

create or replace function public.admin_list_agencies()
returns table (id uuid, name text, members json)
language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  return query select a.id, a.name,
    coalesce((select json_agg(json_build_object('id', p.id, 'display_name', p.display_name)) from profiles p where p.agency_id = a.id), '[]'::json)
    from agencies a order by a.created_at desc;
end $$;

create or replace function public.admin_assign_agency(p_user uuid, p_agency uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  if p_agency is not null and not exists (select 1 from agencies where id = p_agency) then raise exception 'bad agency'; end if;
  update profiles set agency_id = p_agency where id = p_user;
end $$;

create or replace function public.admin_delete_agency(p_agency uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  delete from agencies where id = p_agency;
end $$;

-- ============================================================
-- admin4
-- ============================================================
drop function if exists public.admin_list_users(text, int);
create or replace function public.admin_list_users(p_search text default '', p_limit int default 50)
returns table (id uuid, display_name text, gender text, suspended boolean, role text, agency_id uuid, created_at timestamptz)
language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  return query select p.id, p.display_name, p.gender, coalesce(p.suspended,false), coalesce(p.role,'user'), p.agency_id, p.created_at
    from profiles p
    where p_search = '' or p.display_name ilike '%' || p_search || '%'
    order by p.created_at desc limit least(p_limit, 200);
end $$;
alter table public.profiles add column if not exists agency_id uuid references public.agencies(id) on delete set null;

-- ============================================================
-- admin5
-- ============================================================
alter table public.agencies add column if not exists suspended boolean not null default false;

create table if not exists public.app_settings (key text primary key, value text not null default '');
alter table public.app_settings enable row level security;
drop policy if exists "settings read" on public.app_settings;
create policy "settings read" on public.app_settings for select using (true);
grant select on public.app_settings to authenticated;

create or replace function public.admin_suspend_agency(p_agency uuid, p_suspend boolean) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  update agencies set suspended = p_suspend where id = p_agency;
end $$;

create or replace function public.is_effectively_suspended(p_user uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from profiles p
    left join agencies a on a.id = p.agency_id
    where p.id = p_user and (coalesce(p.suspended,false) or coalesce(a.suspended,false))
  )
$$;

create or replace function public.feature_enabled(p_key text) returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce((select value from app_settings where key = p_key), 'true') = 'true'
$$;

create or replace function public.check_sender_not_suspended() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if is_effectively_suspended(NEW.sender) then raise exception 'account suspended'; end if;
  if NEW.room like 'dm\_%' and not feature_enabled('dm_enabled') then raise exception 'الميزة متوقفة مؤقتًا'; end if;
  return NEW;
end $$;

create or replace function public.check_caller_not_suspended() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if is_effectively_suspended(NEW.caller) then raise exception 'account suspended'; end if;
  if not feature_enabled('calls_enabled') then raise exception 'الميزة متوقفة مؤقتًا'; end if;
  return NEW;
end $$;

create or replace function public.admin_set_setting(p_key text, p_value text) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  insert into app_settings (key, value) values (p_key, p_value)
  on conflict (key) do update set value = excluded.value;
end $$;

drop function if exists public.admin_user_detail(uuid);
create or replace function public.admin_user_detail(p_user uuid)
returns table (id uuid, display_name text, gender text, region text, suspended boolean, role text, agency_name text, calls_count int, minutes_total int, reports_against int, created_at timestamptz)
language plpgsql stable security definer set search_path = public as $$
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
end $$;

drop function if exists public.admin_active_calls();
create or replace function public.admin_active_calls()
returns table (id uuid, caller_name text, callee_name text, mode text, started_at timestamptz)
language plpgsql stable security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  return query select c.id, coalesce(p1.display_name,'مستخدم'), coalesce(p2.display_name,'مستخدم'), c.mode, c.started_at
    from calls c left join profiles p1 on p1.id = c.caller left join profiles p2 on p2.id = c.callee
    where c.ended_at is null order by c.started_at desc limit 50;
end $$;

create or replace function public.admin_end_call(p_call uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  update calls set ended_at = now(), seconds = coalesce(seconds, extract(epoch from now() - started_at)::int) where id = p_call and ended_at is null;
end $$;

-- ============================================================
-- cleanup
-- ============================================================
delete from public.messages where body like 'اختبار وكالة%';

-- ============================================================
-- dm_reads
-- ============================================================
create table if not exists public.dm_reads (user_id uuid not null, room text not null, last_read_at timestamptz not null default now(), primary key (user_id, room));
alter table public.dm_reads enable row level security;
drop policy if exists "reads own" on public.dm_reads;
create policy "reads own" on public.dm_reads for all using (user_id = auth.uid()) with check (user_id = auth.uid());
grant select, insert, update, delete on public.dm_reads to authenticated;

-- ============================================================
-- cleanup2
-- ============================================================
delete from public.messages where body like 'رسالة تجريبية للبادج%';

-- ============================================================
-- posts/comments/albums/rate limits/storage
-- ============================================================
-- posts
create table if not exists public.posts (
  id uuid primary key default gen_random_uuid(),
  author uuid not null references profiles(id) on delete cascade,
  body text not null default '',
  image_path text,
  hidden boolean not null default false,
  created_at timestamptz not null default now()
);
alter table public.posts enable row level security;
drop policy if exists "posts read" on public.posts;
create policy "posts read" on public.posts for select using (not hidden);
drop policy if exists "posts insert own" on public.posts;
create policy "posts insert own" on public.posts for insert with check (author = auth.uid() and not is_effectively_suspended(auth.uid()));
drop policy if exists "posts delete own" on public.posts;
create policy "posts delete own" on public.posts for delete using (author = auth.uid());
grant select, insert, delete on public.posts to authenticated;

-- comments
create table if not exists public.comments (
  id uuid primary key default gen_random_uuid(),
  post_id uuid not null references public.posts(id) on delete cascade,
  author uuid not null references profiles(id) on delete cascade,
  body text not null,
  hidden boolean not null default false,
  created_at timestamptz not null default now()
);
alter table public.comments enable row level security;
drop policy if exists "comments read" on public.comments;
create policy "comments read" on public.comments for select using (not hidden);
drop policy if exists "comments insert own" on public.comments;
create policy "comments insert own" on public.comments for insert with check (author = auth.uid() and not is_effectively_suspended(auth.uid()));
drop policy if exists "comments delete" on public.comments;
create policy "comments delete" on public.comments for delete using (author = auth.uid() or exists (select 1 from posts p where p.id = post_id and p.author = auth.uid()));
grant select, insert, delete on public.comments to authenticated;

-- album photos (visible to owner + their followers + admin)
create table if not exists public.album_photos (
  id uuid primary key default gen_random_uuid(),
  owner uuid not null references profiles(id) on delete cascade,
  path text not null,
  caption text not null default '',
  hidden boolean not null default false,
  created_at timestamptz not null default now()
);
alter table public.album_photos enable row level security;
drop policy if exists "album read followers" on public.album_photos;
create policy "album read followers" on public.album_photos for select using (
  not hidden and (owner = auth.uid() or is_admin() or exists (select 1 from follows f where f.follower = auth.uid() and f.followed = owner))
);
drop policy if exists "album insert own" on public.album_photos;
create policy "album insert own" on public.album_photos for insert with check (owner = auth.uid() and not is_effectively_suspended(auth.uid()));
drop policy if exists "album delete own" on public.album_photos;
create policy "album delete own" on public.album_photos for delete using (owner = auth.uid());
grant select, insert, delete on public.album_photos to authenticated;

-- rate limits
create or replace function public.rl_posts() returns trigger language plpgsql security definer set search_path = public as $$
begin
  if not feature_enabled('posts_enabled') then raise exception 'الميزة متوقفة مؤقتًا'; end if;
  if (select count(*) from posts where author = NEW.author and created_at > now() - interval '1 hour') >= 20 then raise exception 'نشرت بوستات كتير في وقت قصير، استنى شوية'; end if;
  return NEW;
end $$;
drop trigger if exists posts_rl on public.posts;
create trigger posts_rl before insert on public.posts for each row execute function public.rl_posts();

create or replace function public.rl_comments() returns trigger language plpgsql security definer set search_path = public as $$
begin
  if (select count(*) from comments where author = NEW.author and created_at > now() - interval '1 hour') >= 40 then raise exception 'علّقت كتير في وقت قصير، استنى شوية'; end if;
  return NEW;
end $$;
drop trigger if exists comments_rl on public.comments;
create trigger comments_rl before insert on public.comments for each row execute function public.rl_comments();

create or replace function public.rl_messages() returns trigger language plpgsql security definer set search_path = public as $$
begin
  if NEW.room like 'dm\_%' and (select count(*) from messages where sender = NEW.sender and created_at > now() - interval '1 minute') >= 30 then raise exception 'بعت رسايل كتير بسرعة، استنى دقيقة'; end if;
  return NEW;
end $$;
drop trigger if exists messages_rl on public.messages;
create trigger messages_rl before insert on public.messages for each row execute function public.rl_messages();

create or replace function public.rl_calls() returns trigger language plpgsql security definer set search_path = public as $$
begin
  if (select count(*) from calls where caller = NEW.caller and started_at > now() - interval '1 hour') >= 30 then raise exception 'عملت مكالمات كتير في وقت قصير'; end if;
  return NEW;
end $$;
drop trigger if exists calls_rl on public.calls;
create trigger calls_rl before insert on public.calls for each row execute function public.rl_calls();

-- storage buckets with size/type limits
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('post-images','post-images',true,5242880,array['image/jpeg','image/png','image/webp']),
       ('album-photos','album-photos',true,5242880,array['image/jpeg','image/png','image/webp'])
on conflict (id) do nothing;
drop policy if exists "img insert own folder" on storage.objects;
create policy "img insert own folder" on storage.objects for insert with check (bucket_id in ('post-images','album-photos') and (storage.foldername(name))[1] = auth.uid()::text);
drop policy if exists "img delete own folder" on storage.objects;
create policy "img delete own folder" on storage.objects for delete using (bucket_id in ('post-images','album-photos') and (storage.foldername(name))[1] = auth.uid()::text);

-- reports: content context
alter table public.reports add column if not exists content_type text;
alter table public.reports add column if not exists content_id text;
create or replace function public.report_content(p_target uuid, p_type text, p_content_id text, p_reason text default '') returns void
language plpgsql security definer set search_path = public as $$
begin
  if p_target is null or p_target = auth.uid() then raise exception 'bad target'; end if;
  if p_type not in ('post','comment','photo','user') then raise exception 'bad type'; end if;
  insert into reports (reporter, reported, reason, content_type, content_id) values (auth.uid(), p_target, left(coalesce(p_reason,''), 500), p_type, p_content_id);
end $$;

create or replace function public.admin_hide_content(p_type text, p_id text) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  if p_type = 'post' then update posts set hidden = true where id::text = p_id;
  elsif p_type = 'comment' then update comments set hidden = true where id::text = p_id;
  elsif p_type = 'photo' then update album_photos set hidden = true where id::text = p_id;
  else raise exception 'bad type'; end if;
end $$;

drop function if exists public.admin_get_reports2(int);
create or replace function public.admin_get_reports2(p_limit int default 100)
returns table (id bigint, reporter uuid, reported uuid, reporter_name text, reported_name text, reason text, status text, reported_suspended boolean, content_type text, content_id text, created_at timestamptz)
language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  return query select r.id::bigint, r.reporter, r.reported, coalesce(pr.display_name,'مستخدم'), coalesce(pd.display_name,'مستخدم'), r.reason, r.status, coalesce(pd.suspended,false), r.content_type, r.content_id, r.created_at
    from reports r
    left join profiles pr on pr.id = r.reporter
    left join profiles pd on pd.id = r.reported
    order by r.created_at desc limit least(p_limit, 500);
end $$;

-- ============================================================
-- rooms
-- ============================================================
create table if not exists public.rooms (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  seats int not null default 8,
  enabled boolean not null default true,
  created_at timestamptz not null default now()
);
alter table public.rooms enable row level security;
drop policy if exists "rooms read" on public.rooms;
create policy "rooms read" on public.rooms for select using (enabled or is_admin());
grant select on public.rooms to authenticated;

create or replace function public.admin_create_room(p_name text, p_seats int default 8) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  insert into rooms (name, seats) values (left(p_name, 60), least(greatest(p_seats, 2), 20));
end $$;
create or replace function public.admin_delete_room(p_id uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  delete from rooms where id = p_id;
end $$;
create or replace function public.admin_toggle_room(p_id uuid, p_enabled boolean) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  update rooms set enabled = p_enabled where id = p_id;
end $$;

insert into public.rooms (name, seats) values
  ('قعدة بلدي', 8), ('أهوة شعبي', 8), ('ستوديو الغنا', 6), ('سهرة طرب', 12)
on conflict do nothing;
insert into app_settings (key, value) values ('rooms_enabled','true') on conflict (key) do nothing;

-- ============================================================
-- rooms info/price/password
-- ============================================================
create extension if not exists pgcrypto;
alter table public.rooms add column if not exists info text not null default '';
alter table public.rooms add column if not exists entry_price int not null default 0;
alter table public.rooms add column if not exists password_hash text;

create or replace function public.admin_create_room(p_name text, p_seats int default 8, p_info text default '', p_password text default '', p_price int default 0) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  insert into rooms (name, seats, info, entry_price, password_hash)
  values (left(p_name, 60), least(greatest(p_seats, 2), 20), left(p_info, 300), greatest(p_price, 0),
          case when p_password is null or p_password = '' then null else crypt(p_password, gen_salt('bf')) end);
end $$;
drop function if exists public.admin_create_room(text, int);

create or replace function public.admin_update_room(p_id uuid, p_name text, p_info text, p_seats int, p_price int, p_password text) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  update rooms set name = left(p_name, 60), info = left(p_info, 300), seats = least(greatest(p_seats, 2), 20), entry_price = greatest(p_price, 0),
    password_hash = case when p_password is null or p_password = '' then null else crypt(p_password, gen_salt('bf')) end
  where id = p_id;
end $$;

create or replace function public.join_room(p_room uuid, p_password text default '') returns void
language plpgsql security definer set search_path = public as $$
declare r record; price int;
begin
  if is_effectively_suspended(auth.uid()) then raise exception 'حسابك موقوف'; end if;
  select * into r from rooms where id = p_room and enabled;
  if not found then raise exception 'الغرفة مش موجودة'; end if;
  if r.password_hash is not null and (p_password is null or crypt(p_password, r.password_hash) <> r.password_hash) then
    raise exception 'كلمة السر غلط';
  end if;
  price := case when feature_enabled('rooms_paid_enabled') then r.entry_price else 0 end;
  if price > 0 then
    insert into balances (user_id, credits) values (auth.uid(), 10000) on conflict (user_id) do nothing;
    update balances set credits = credits - price where user_id = auth.uid() and credits >= price;
    if not found then raise exception 'رصيدك مش كفاية لدخول الغرفة دي'; end if;
  end if;
end $$;
insert into app_settings (key, value) values ('rooms_paid_enabled','false') on conflict (key) do nothing;

-- ============================================================
-- rooms flag policy
-- ============================================================
drop policy if exists "rooms read" on public.rooms;
create policy "rooms read" on public.rooms for select using ((enabled and feature_enabled('rooms_enabled')) or is_admin());

-- ============================================================
-- rooms final functions
-- ============================================================
create or replace function public.admin_create_room(p_name text, p_seats int default 8, p_info text default '', p_password text default '', p_price int default 0) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  insert into rooms (name, seats, info, entry_price, password_hash)
  values (left(p_name, 60), least(greatest(p_seats, 2), 20), left(p_info, 300), greatest(p_price, 0),
          case when p_password is null or p_password = '' then null else extensions.crypt(p_password, extensions.gen_salt('bf')) end);
end $$;

create or replace function public.join_room(p_room uuid, p_password text default null) returns void
language plpgsql security definer set search_path = public as $$
declare r rooms%rowtype; price int;
begin
  if is_effectively_suspended(auth.uid()) then raise exception 'حسابك موقوف'; end if;
  select * into r from rooms where id = p_room and enabled;
  if not found then raise exception 'الغرفة مش موجودة'; end if;
  if r.password_hash is not null and (p_password is null or extensions.crypt(p_password, r.password_hash) <> r.password_hash) then
    raise exception 'كلمة السر غلط';
  end if;
  price := case when feature_enabled('rooms_paid_enabled') then r.entry_price else 0 end;
  if price > 0 then
    insert into balances (user_id, credits) values (auth.uid(), 10000) on conflict (user_id) do nothing;
    update balances set credits = credits - price where user_id = auth.uid() and credits >= price;
    if not found then raise exception 'رصيدك مش كفاية لدخول الغرفة دي'; end if;
  end if;
end $$;

-- ============================================================
-- room moderation
-- ============================================================
alter table public.rooms add column if not exists owner uuid references auth.users(id);
update public.rooms set owner = 'a51b0dee-2bc1-4780-8a61-8b71d2e2e135' where owner is null;
update public.rooms set seats = 12 where seats < 12;

create table if not exists public.room_seats (
  room_id uuid not null references public.rooms(id) on delete cascade,
  seat int not null,
  user_id uuid not null references auth.users(id) on delete cascade,
  muted boolean not null default false,
  created_at timestamptz not null default now(),
  primary key (room_id, seat)
);
create unique index if not exists room_seats_user on public.room_seats(room_id, user_id);
alter table public.room_seats enable row level security;
drop policy if exists "room_seats read" on public.room_seats;
create policy "room_seats read" on public.room_seats for select to authenticated using (true);
grant select on public.room_seats to authenticated;

create table if not exists public.room_bans (
  room_id uuid not null references public.rooms(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  banned_by uuid references auth.users(id),
  created_at timestamptz not null default now(),
  primary key (room_id, user_id)
);
alter table public.room_bans enable row level security;
drop policy if exists "room_bans read" on public.room_bans;
create policy "room_bans read" on public.room_bans for select to authenticated using (true);
grant select on public.room_bans to authenticated;

create table if not exists public.room_mods (
  room_id uuid not null references public.rooms(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  granted_by uuid references auth.users(id),
  created_at timestamptz not null default now(),
  primary key (room_id, user_id)
);
alter table public.room_mods enable row level security;
drop policy if exists "room_mods read" on public.room_mods;
create policy "room_mods read" on public.room_mods for select to authenticated using (true);
grant select on public.room_mods to authenticated;

create or replace function public.is_room_mod(p_room uuid) returns boolean
language sql security definer stable set search_path = public as $$
  select public.is_admin()
     or exists(select 1 from public.rooms r where r.id = p_room and r.owner = auth.uid())
     or exists(select 1 from public.room_mods m where m.room_id = p_room and m.user_id = auth.uid());
$$;

create or replace function public.join_room(p_room uuid, p_password text default null) returns void
language plpgsql security definer set search_path = public as $$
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
end $$;

create or replace function public.take_seat(p_room uuid, p_seat int) returns void
language plpgsql security definer set search_path = public as $$
declare r rooms%rowtype;
begin
  if is_effectively_suspended(auth.uid()) then raise exception 'حسابك موقوف'; end if;
  select * into r from rooms where id = p_room and enabled;
  if not found then raise exception 'الغرفة مش موجودة'; end if;
  if exists(select 1 from room_bans where room_id = p_room and user_id = auth.uid()) then
    raise exception 'اتحظرت من الغرفة دي';
  end if;
  if p_seat < 0 or p_seat >= r.seats then raise exception 'مقعد غلط'; end if;
  delete from room_seats where room_id = p_room and user_id = auth.uid();
  insert into room_seats (room_id, seat, user_id) values (p_room, p_seat, auth.uid());
exception when unique_violation then
  raise exception 'المقعد ده اتاخد';
end $$;

create or replace function public.leave_seat(p_room uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  delete from room_seats where room_id = p_room and user_id = auth.uid();
end $$;

create or replace function public.set_seat_muted(p_room uuid, p_muted boolean) returns void
language plpgsql security definer set search_path = public as $$
begin
  update room_seats set muted = p_muted where room_id = p_room and user_id = auth.uid();
end $$;

create or replace function public.mod_set_muted(p_room uuid, p_user uuid, p_muted boolean) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not is_room_mod(p_room) then raise exception 'مش مشرف'; end if;
  update room_seats set muted = p_muted where room_id = p_room and user_id = p_user;
end $$;

create or replace function public.mod_kick_seat(p_room uuid, p_user uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not is_room_mod(p_room) then raise exception 'مش مشرف'; end if;
  if exists(select 1 from rooms where id = p_room and owner = p_user) and not is_admin() then raise exception 'مينفعش تنزل صاحب الغرفة'; end if;
  delete from room_seats where room_id = p_room and user_id = p_user;
end $$;

create or replace function public.mod_kick_room(p_room uuid, p_user uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not is_room_mod(p_room) then raise exception 'مش مشرف'; end if;
  if exists(select 1 from rooms where id = p_room and owner = p_user) and not is_admin() then raise exception 'مينفعش تطرد صاحب الغرفة'; end if;
  delete from room_seats where room_id = p_room and user_id = p_user;
  insert into room_bans (room_id, user_id, banned_by) values (p_room, p_user, auth.uid()) on conflict do nothing;
end $$;

create or replace function public.mod_unban(p_room uuid, p_user uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not is_room_mod(p_room) then raise exception 'مش مشرف'; end if;
  delete from room_bans where room_id = p_room and user_id = p_user;
end $$;

create or replace function public.room_mod_add(p_room uuid, p_user uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not (is_admin() or exists(select 1 from rooms where id = p_room and owner = auth.uid())) then raise exception 'مش صاحب الغرفة'; end if;
  insert into room_mods (room_id, user_id, granted_by) values (p_room, p_user, auth.uid()) on conflict do nothing;
end $$;

create or replace function public.room_mod_remove(p_room uuid, p_user uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not (is_admin() or exists(select 1 from rooms where id = p_room and owner = auth.uid())) then raise exception 'مش صاحب الغرفة'; end if;
  delete from room_mods where room_id = p_room and user_id = p_user;
end $$;

create or replace function public.follow_counts(p_user uuid) returns table(followers bigint, following bigint)
language sql security definer stable set search_path = public as $$
  select (select count(*) from follows where followed = p_user),
         (select count(*) from follows where follower = p_user);
$$;

-- ============================================================
-- realtime publication
-- ============================================================
do $$
begin
  if not exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime' and tablename = 'room_seats') then
    alter publication supabase_realtime add table room_seats; end if;
  if not exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime' and tablename = 'room_bans') then
    alter publication supabase_realtime add table room_bans; end if;
  if not exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime' and tablename = 'room_mods') then
    alter publication supabase_realtime add table room_mods; end if;
end $$;

-- ============================================================
-- notifications
-- ============================================================
create table if not exists public.notifications (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  kind text not null,
  body text not null,
  read boolean not null default false,
  created_at timestamptz not null default now()
);
alter table public.notifications enable row level security;
drop policy if exists "notif read own" on public.notifications;
create policy "notif read own" on public.notifications for select to authenticated using (user_id = auth.uid());
drop policy if exists "notif update own" on public.notifications;
create policy "notif update own" on public.notifications for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
grant select, update on public.notifications to authenticated;

do $$
begin
  if not exists (select 1 from pg_publication_tables where pubname='supabase_realtime' and tablename='notifications') then
    alter publication supabase_realtime add table notifications; end if;
end $$;

create or replace function public.notify_follow() returns trigger
language plpgsql security definer set search_path = public as $$
declare nm text;
begin
  select display_name into nm from profiles where id = NEW.follower;
  insert into notifications (user_id, kind, body)
  values (NEW.followed, 'follow', coalesce(nm, 'حد') || ' بدأ يتابعك');
  return NEW;
end $$;
drop trigger if exists follows_notify on public.follows;
create trigger follows_notify after insert on public.follows for each row execute function public.notify_follow();

create or replace function public.notify_dm() returns trigger
language plpgsql security definer set search_path = public as $$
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
end $$;
drop trigger if exists messages_notify on public.messages;
create trigger messages_notify after insert on public.messages for each row execute function public.notify_dm();

-- ============================================================
-- hardening
-- ============================================================
-- 1. lock down room password hashes: generated flag + revoke column read
alter table public.rooms add column if not exists has_password boolean generated always as (password_hash is not null) stored;
-- a table-level GRANT overrides a column-level REVOKE, so revoke the table
-- privilege and grant only the columns clients need (password_hash excluded)
revoke select on public.rooms from authenticated;
revoke select on public.rooms from anon;
grant select (id, name, seats, info, entry_price, enabled, created_at, owner, has_password) on public.rooms to authenticated;

-- 2. room membership for chat read enforcement
create table if not exists public.room_members (
  room_id uuid not null references public.rooms(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  joined_at timestamptz not null default now(),
  primary key (room_id, user_id)
);
alter table public.room_members enable row level security;
drop policy if exists "room_members read own" on public.room_members;
create policy "room_members read own" on public.room_members for select to authenticated
  using (user_id = auth.uid() or is_room_mod(room_id));
grant select on public.room_members to authenticated;

-- 3. join_room records membership (same checks as before)
create or replace function public.join_room(p_room uuid, p_password text default null) returns void
language plpgsql security definer set search_path = public as $$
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
end $$;

create or replace function public.leave_room(p_room uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  delete from room_seats where room_id = p_room and user_id = auth.uid();
  delete from room_members where room_id = p_room and user_id = auth.uid();
end $$;

-- kick from room also removes membership
create or replace function public.mod_kick_room(p_room uuid, p_user uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not is_room_mod(p_room) then raise exception 'مش مشرف'; end if;
  if exists(select 1 from rooms where id = p_room and owner = p_user) and not is_admin() then raise exception 'مينفعش تطرد صاحب الغرفة'; end if;
  delete from room_seats where room_id = p_room and user_id = p_user;
  delete from room_members where room_id = p_room and user_id = p_user;
  insert into room_bans (room_id, user_id, banned_by) values (p_room, p_user, auth.uid()) on conflict do nothing;
end $$;

-- 4. tighten messages read: own DMs, lobby/public rooms, joined rm_ rooms only
drop policy if exists "messages readable by members" on public.messages;
create policy "messages readable by members" on public.messages for select to authenticated using (
  (room like 'dm\_%' escape '\' and room like '%' || auth.uid()::text || '%')
  or (room not like 'dm\_%' escape '\' and room not like 'rm\_%' escape '\')
  or (room like 'rm\_%' escape '\' and exists (
        select 1 from public.room_members m
        where m.room_id = nullif(substring(room from 4), '')::uuid and m.user_id = auth.uid()))
);

-- ============================================================
-- post likes + user search
-- ============================================================
create table if not exists public.post_likes (
  post_id uuid not null references public.posts(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (post_id, user_id)
);
alter table public.post_likes enable row level security;
drop policy if exists "likes read own" on public.post_likes;
create policy "likes read own" on public.post_likes for select to authenticated using (user_id = auth.uid());
grant select, insert, delete on public.post_likes to authenticated;

create or replace function public.toggle_like(p_post uuid) returns boolean
language plpgsql security definer set search_path = public as $$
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
end $$;

create or replace function public.like_counts(p_posts uuid[]) returns table(post_id uuid, likes bigint, mine boolean)
language sql security definer stable set search_path = public as $$
  select p.id,
         (select count(*) from post_likes l where l.post_id = p.id),
         exists(select 1 from post_likes l where l.post_id = p.id and l.user_id = auth.uid())
  from posts p where p.id = any(p_posts);
$$;

create or replace function public.search_users(p_q text) returns table(id uuid, display_name text, gender text, region text, avatar text)
language sql security definer stable set search_path = public as $$
  select p.id, p.display_name, p.gender, p.region, p.avatar
  from profiles p
  where coalesce(p.suspended, false) = false
    and p.id <> auth.uid()
    and length(coalesce(p_q, '')) >= 1
    and p.display_name ilike '%' || p_q || '%'
  order by p.display_name
  limit 30;
$$;

-- ============================================================
-- levels (supporter/host): admin-assigned or earned from activity, never bought
-- ============================================================
create table if not exists public.levels (
  id uuid primary key default gen_random_uuid(),
  kind text not null check (kind in ('supporter','host')),
  name text not null,
  badge text not null default '⭐',
  color text not null default '#c9a227',
  rank int not null default 1,
  metric text check (metric in ('call_minutes','room_minutes','followers')),
  threshold int not null default 0 check (threshold >= 0),
  perk_frame boolean not null default false,
  perk_highlight boolean not null default false,
  created_at timestamptz not null default now()
);
alter table public.levels enable row level security;
drop policy if exists "levels read" on public.levels;
create policy "levels read" on public.levels for select to authenticated using (true);
grant select on public.levels to authenticated;

create table if not exists public.user_level_overrides (
  user_id uuid not null references auth.users(id) on delete cascade,
  kind text not null check (kind in ('supporter','host')),
  level_id uuid references public.levels(id) on delete set null,
  blocked boolean not null default false,
  primary key (user_id, kind)
);
alter table public.user_level_overrides enable row level security;
drop policy if exists "ulo admin read" on public.user_level_overrides;
create policy "ulo admin read" on public.user_level_overrides for select to authenticated using (is_admin());
grant select on public.user_level_overrides to authenticated;

create table if not exists public.room_time (
  user_id uuid primary key references auth.users(id) on delete cascade,
  minutes int not null default 0
);
alter table public.room_time enable row level security;
revoke all on public.room_time from authenticated, anon;

create or replace function public.leave_room(p_room uuid) returns void
language plpgsql security definer set search_path = public as $$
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
end $$;

create or replace function public.user_metric(p_user uuid, p_metric text) returns int
language sql stable security definer set search_path = public as $$
  select case p_metric
    when 'call_minutes' then (select coalesce(sum(c.seconds),0)::int / 60 from calls c where c.caller = p_user or c.callee = p_user)
    when 'room_minutes' then (select coalesce(sum(t.minutes),0)::int from room_time t where t.user_id = p_user)
    when 'followers' then (select count(*)::int from follows f where f.followed = p_user)
    else 0 end;
$$;

create or replace function public.get_user_levels(p_users uuid[]) returns table(user_id uuid, kind text, level_id uuid, name text, badge text, color text, rank int, perk_frame boolean, perk_highlight boolean)
language sql stable security definer set search_path = public as $$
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
$$;

create or replace function public.admin_upsert_level(p_id uuid, p_kind text, p_name text, p_badge text, p_color text, p_rank int, p_metric text, p_threshold int, p_frame boolean, p_highlight boolean) returns uuid
language plpgsql security definer set search_path = public as $$
declare nid uuid;
begin
  if not is_admin() then raise exception 'not admin'; end if;
  if p_kind not in ('supporter','host') then raise exception 'نوع غلط'; end if;
  if p_metric is not null and p_metric not in ('call_minutes','room_minutes','followers') then raise exception 'مقياس غلط'; end if;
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
end $$;

create or replace function public.admin_delete_level(p_id uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  delete from levels where id = p_id;
end $$;

create or replace function public.admin_set_user_level(p_user uuid, p_kind text, p_level uuid, p_blocked boolean) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  if p_kind not in ('supporter','host') then raise exception 'نوع غلط'; end if;
  if p_level is null and not coalesce(p_blocked,false) then
    delete from user_level_overrides where user_id = p_user and kind = p_kind;
  else
    insert into user_level_overrides (user_id, kind, level_id, blocked) values (p_user, p_kind, p_level, coalesce(p_blocked,false))
    on conflict (user_id, kind) do update set level_id = excluded.level_id, blocked = excluded.blocked;
  end if;
end $$;

create or replace function public.admin_user_level_info(p_user uuid) returns table(call_minutes int, room_minutes int, followers int, sup_level uuid, sup_blocked boolean, host_level uuid, host_blocked boolean)
language plpgsql stable security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  return query select user_metric(p_user,'call_minutes'), user_metric(p_user,'room_minutes'), user_metric(p_user,'followers'),
    (select o.level_id from user_level_overrides o where o.user_id = p_user and o.kind = 'supporter'),
    coalesce((select o.blocked from user_level_overrides o where o.user_id = p_user and o.kind = 'supporter'), false),
    (select o.level_id from user_level_overrides o where o.user_id = p_user and o.kind = 'host'),
    coalesce((select o.blocked from user_level_overrides o where o.user_id = p_user and o.kind = 'host'), false);
end $$;

insert into levels (kind, name, badge, color, rank, metric, threshold, perk_frame, perk_highlight)
select * from (values
  ('supporter','صاحب','🤝','#d9a441',1,'call_minutes',30,false,false),
  ('supporter','جدع','🌟','#e08a2e',2,'call_minutes',300,false,true),
  ('supporter','ابن البلد','👑','#c9a227',3,'call_minutes',1500,true,true),
  ('supporter','كبير الحتة','💎','#b84a1a',4,null,0,true,true),
  ('host','مضيف جديد','🎤','#d9a441',1,'followers',5,false,false),
  ('host','نجم القعدة','⭐','#e08a2e',2,'followers',25,false,true),
  ('host','معلم القعدة','🏆','#c9a227',3,'followers',100,true,true),
  ('host','سلطان الطرب','🎻','#b84a1a',4,null,0,true,true)
) as v(kind,name,badge,color,rank,metric,threshold,perk_frame,perk_highlight)
where not exists (select 1 from levels);


-- ---------- agency & host centers (v9) ----------
alter table public.agencies add column if not exists kind text not null default 'hosting';
alter table public.agencies drop constraint if exists agencies_kind_check;
alter table public.agencies add constraint agencies_kind_check check (kind in ('hosting','charging'));
alter table public.agencies add column if not exists agent_id uuid references auth.users(id) on delete set null;
alter table public.agencies add column if not exists details text not null default '';
create unique index if not exists agencies_one_per_agent on public.agencies(agent_id) where agent_id is not null;

create or replace function public.admin_create_agency_kind(p_name text, p_kind text, p_details text default '') returns uuid
language plpgsql security definer set search_path = public as $$
declare v_id uuid;
begin
  if not is_admin() then raise exception 'not admin'; end if;
  if p_kind not in ('hosting','charging') then raise exception 'نوع الوكالة غلط'; end if;
  if p_name is null or length(trim(p_name)) < 2 then raise exception 'bad name'; end if;
  insert into agencies (name, kind, details) values (trim(p_name), p_kind, left(coalesce(p_details,''), 500)) returning id into v_id;
  return v_id;
end $$;

create or replace function public.admin_update_agency(p_agency uuid, p_name text, p_details text) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  if p_name is null or length(trim(p_name)) < 2 then raise exception 'bad name'; end if;
  update agencies set name = trim(p_name), details = left(coalesce(p_details,''), 500) where id = p_agency;
end $$;

create or replace function public.admin_set_agency_agent(p_agency uuid, p_user uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  if p_user is not null and exists (select 1 from agencies where agent_id = p_user and id <> p_agency) then raise exception 'المستخدم ده وكيل في وكالة تانية'; end if;
  update agencies set agent_id = p_user where id = p_agency;
end $$;

create or replace function public.admin_assign_agency(p_user uuid, p_agency uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  if p_agency is not null and not exists (select 1 from agencies where id = p_agency) then raise exception 'bad agency'; end if;
  if p_agency is not null and exists (select 1 from agencies where id = p_agency and kind = 'charging') then raise exception 'وكالات الشحن مفيهاش مضيفين'; end if;
  update profiles set agency_id = p_agency where id = p_user;
end $$;

create or replace function public.admin_list_agencies2()
returns table (id uuid, name text, kind text, details text, suspended boolean, agent_id uuid, agent_name text, created_at timestamptz, members json)
language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  return query select a.id, a.name, a.kind, a.details, coalesce(a.suspended,false), a.agent_id,
    (select p.display_name from profiles p where p.id = a.agent_id), a.created_at,
    coalesce((select json_agg(json_build_object('id', p.id, 'display_name', p.display_name)) from profiles p where p.agency_id = a.id), '[]'::json)
    from agencies a order by a.created_at desc;
end $$;

create or replace function public.agency_center(p_agency uuid default null) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare a agencies%rowtype; res jsonb; rk int; tot int; hosts jsonb; hc int; tm int; tf int;
begin
  if p_agency is null then
    select * into a from agencies where agent_id = auth.uid();
  else
    if not is_admin() then raise exception 'not admin'; end if;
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
    select coalesce(jsonb_agg(jsonb_build_object('id', p.id, 'display_name', p.display_name, 'avatar', p.avatar, 'gender', p.gender,
        'call_minutes', user_metric(p.id,'call_minutes'), 'room_minutes', user_metric(p.id,'room_minutes'), 'followers', user_metric(p.id,'followers'))
        order by p.display_name), '[]'::jsonb) into hosts from profiles p where p.agency_id = a.id;
    select count(*)::int, coalesce(sum(user_metric(p.id,'call_minutes')),0)::int, coalesce(sum(user_metric(p.id,'followers')),0)::int
      into hc, tm, tf from profiles p where p.agency_id = a.id;
    res := res || jsonb_build_object('rank', rk, 'agencies_total', tot, 'host_count', hc, 'total_call_minutes', tm, 'total_followers', tf, 'hosts', hosts);
  end if;
  return res;
end $$;

create or replace function public.host_center() returns jsonb
language plpgsql stable security definer set search_path = public as $$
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
end $$;


-- ---------- user IDs & agency join codes (v10) ----------
-- short unique numeric profile ID
create sequence if not exists public.profiles_user_code_seq start 100001;
alter table public.profiles add column if not exists user_code bigint;
update public.profiles set user_code = nextval('public.profiles_user_code_seq') where user_code is null;
alter table public.profiles alter column user_code set default nextval('public.profiles_user_code_seq');
alter table public.profiles alter column user_code set not null;
create unique index if not exists profiles_user_code_uq on public.profiles(user_code);

-- unique random agent code per agency
alter table public.agencies add column if not exists code text;
create unique index if not exists agencies_code_uq on public.agencies(code) where code is not null;

create or replace function public.gen_agency_code() returns text
language plpgsql volatile security definer set search_path = public as $$
declare c text; i int := 0;
begin
  loop
    c := lpad(floor(random()*1000000)::bigint::text, 6, '0');
    exit when not exists (select 1 from agencies where code = c);
    i := i + 1; if i > 50 then raise exception 'code gen failed'; end if;
  end loop;
  return c;
end $$;

update public.agencies set code = public.gen_agency_code() where kind = 'hosting' and code is null;

create or replace function public.admin_create_agency_kind(p_name text, p_kind text, p_details text default '') returns uuid
language plpgsql security definer set search_path = public as $$
declare v_id uuid;
begin
  if not is_admin() then raise exception 'not admin'; end if;
  if p_kind not in ('hosting','charging') then raise exception 'نوع الوكالة غلط'; end if;
  if p_name is null or length(trim(p_name)) < 2 then raise exception 'bad name'; end if;
  insert into agencies (name, kind, details, code) values (trim(p_name), p_kind, left(coalesce(p_details,''), 500), case when p_kind = 'hosting' then gen_agency_code() else null end) returning id into v_id;
  return v_id;
end $$;

drop function if exists public.admin_list_agencies2();
create function public.admin_list_agencies2()
returns table (id uuid, name text, kind text, details text, suspended boolean, agent_id uuid, agent_name text, code text, created_at timestamptz, members json)
language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  return query select a.id, a.name, a.kind, a.details, coalesce(a.suspended,false), a.agent_id,
    (select p.display_name from profiles p where p.id = a.agent_id), a.code, a.created_at,
    coalesce((select json_agg(json_build_object('id', p.id, 'display_name', p.display_name, 'user_code', p.user_code)) from profiles p where p.agency_id = a.id), '[]'::json)
    from agencies a order by a.created_at desc;
end $$;

create or replace function public.agency_center(p_agency uuid default null) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare a agencies%rowtype; res jsonb; rk int; tot int; hosts jsonb; hc int; tm int; tf int;
begin
  if p_agency is null then
    select * into a from agencies where agent_id = auth.uid();
  else
    if not is_admin() then raise exception 'not admin'; end if;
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
        'call_minutes', user_metric(p.id,'call_minutes'), 'room_minutes', user_metric(p.id,'room_minutes'), 'followers', user_metric(p.id,'followers'))
        order by p.display_name), '[]'::jsonb) into hosts from profiles p where p.agency_id = a.id;
    select count(*)::int, coalesce(sum(user_metric(p.id,'call_minutes')),0)::int, coalesce(sum(user_metric(p.id,'followers')),0)::int
      into hc, tm, tf from profiles p where p.agency_id = a.id;
    res := res || jsonb_build_object('code', a.code, 'rank', rk, 'agencies_total', tot, 'host_count', hc, 'total_call_minutes', tm, 'total_followers', tf, 'hosts', hosts);
  end if;
  return res;
end $$;

create or replace function public.join_agency_by_code(p_code text) returns text
language plpgsql security definer set search_path = public as $$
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
end $$;

create or replace function public.admin_assign_agency_by_code(p_user_code bigint, p_agency uuid) returns void
language plpgsql security definer set search_path = public as $$
declare v_user uuid;
begin
  if not is_admin() then raise exception 'not admin'; end if;
  select id into v_user from profiles where user_code = p_user_code;
  if not found then raise exception 'مفيش مستخدم بالرقم ده'; end if;
  if p_agency is not null and not exists (select 1 from agencies where id = p_agency) then raise exception 'bad agency'; end if;
  if p_agency is not null and exists (select 1 from agencies where id = p_agency and kind = 'charging') then raise exception 'وكالات الشحن مفيهاش مضيفين'; end if;
  update profiles set agency_id = p_agency where id = v_user;
end $$;

drop function if exists public.search_users(text);
create function public.search_users(p_q text) returns table(id uuid, display_name text, gender text, region text, avatar text, user_code bigint)
language sql security definer stable set search_path = public as $$
  select p.id, p.display_name, p.gender, p.region, p.avatar, p.user_code
  from profiles p
  where coalesce(p.suspended, false) = false
    and p.id <> auth.uid()
    and length(coalesce(p_q, '')) >= 1
    and (p.display_name ilike '%' || p_q || '%' or p.user_code::text = trim(p_q))
  order by p.display_name
  limit 30;
$$;

drop function if exists public.admin_list_users(text, int);
create function public.admin_list_users(p_search text default '', p_limit int default 50)
returns table (id uuid, display_name text, gender text, suspended boolean, role text, agency_id uuid, created_at timestamptz, user_code bigint)
language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  return query select p.id, p.display_name, p.gender, coalesce(p.suspended,false), coalesce(p.role,'user'), p.agency_id, p.created_at, p.user_code
    from profiles p
    where p_search = '' or p.display_name ilike '%' || p_search || '%' or p.user_code::text = trim(p_search)
    order by p.created_at desc limit least(p_limit, 200);
end $$;

-- ============================================================
-- v10: random matching (مطابقة عشوائية)
-- ============================================================
-- طابور المطابقة: وصول عبر RPC فقط (مفيش سياسات RLS)
create table if not exists public.match_queue (
  user_id uuid primary key references auth.users on delete cascade,
  mode text not null check (mode in ('voice','video')),
  state text not null default 'waiting' check (state in ('waiting','matched')),
  matched_call uuid,
  matched_partner uuid,
  updated_at timestamptz not null default now()
);
alter table public.match_queue enable row level security;
revoke all on public.match_queue from public, anon, authenticated;

-- بحث عن مطابقة: يسجّل المستخدم في الطابور ويطابقه بأقدم منتظر مناسب
create or replace function public.match_find(p_mode text)
returns jsonb language plpgsql security definer set search_path = public as $$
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
end $$;

create or replace function public.match_leave() returns void
language plpgsql security definer set search_path = public as $$
begin
  delete from match_queue where user_id = auth.uid();
end $$;

revoke all on function public.match_find(text) from public, anon;
revoke all on function public.match_leave() from public, anon;
grant execute on function public.match_find(text) to authenticated;
grant execute on function public.match_leave() to authenticated;
-- ============================================================
-- v11: rooms — user-created rooms, images, admin control
-- ============================================================
alter table public.rooms add column if not exists image text;
alter table public.rooms add column if not exists owner uuid;

create or replace function public.create_my_room(p_name text, p_image text default null)
returns uuid language plpgsql security definer set search_path = public as $$
declare v_me-- ============================================================
-- v11: rooms — user-created rooms, images, admin control
-- ============================================================
alter table public.rooms add column if not exists image text;
alter table public.rooms add column if not exists owner uuid;

create or replace function public.create_my_room(p_name text, p_image text default null)
returns uuid language plpgsql security definer set search_path = public as $$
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
end $$;

create or replace function public.update_my_room(p_room uuid, p_name text default null, p_image text default null)
returns void language plpgsql security definer set search_path = public as $$
declare r rooms%rowtype; v_name text;
begin
  select * into r from rooms where id = p_room;
  if not found then raise exception 'الغرفة مش موجودة'; end if;
  if r.owner is distinct from auth.uid() and not is_admin() then raise exception 'not your room'; end if;
  v_name := trim(coalesce(p_name, r.name));
  if length(v_name) < 2 or length(v_name) > 40 then raise exception 'اسم الغرفة لازم يكون من 2 لـ 40 حرف'; end if;
  if p_image is not null and p_image <> '' and length(p_image) > 200000 then raise exception 'الصورة كبيرة، اختار صورة أصغر'; end if;
  update rooms set name = v_name, image = coalesce(nullif(p_image, ''), image) where id = p_room;
end $$;

revoke all on function public.create_my_room(text, text) from public, anon;
revoke all on function public.update_my_room(uuid, text, text) from public, anon;
grant execute on function public.create_my_room(text, text) to authenticated;
grant execute on function public.update_my_room(uuid, text, text) to authenticated;

-- حذف الغرف الافتراضية (نسخة احتياطية محفوظة)
delete from public.room_seats where room_id in (select id from public.rooms where owner = 'a51b0dee-2bc1-4780-8a61-8b71d2e2e135' and created_at < '2026-12-03T02:00:00Z');
delete from public.room_members where room_id in (select id from public.rooms where owner = 'a51b0dee-2bc1-4780-8a61-8b71d2e2e135' and created_at < '2026-12-03T02:00:00Z');
delete from public.room_bans where room_id in (select id from public.rooms where owner = 'a51b0dee-2bc1-4780-8a61-8b71d2e2e135' and created_at < '2026-12-03T02:00:00Z');
delete from public.room_mods where room_id in (select id from public.rooms where owner = 'a51b0dee-2bc1-4780-8a61-8b71d2e2e135' and created_at < '2026-12-03T02:00:00Z');
delete from public.rooms where owner = 'a51b0dee-2bc1-4780-8a61-8b71d2e2e135' and created_at < '2026-12-03T02:00:00Z';

insert into public.app_settings (key, value) values ('rooms_user_create', 'true')
  on conflict (key) do nothing;

-- ============================================================
-- v12: rooms visible to all + ordered by support + members + join/leave basics
-- ============================================================
alter table public.rooms add column if not exists support bigint not null default 0;
alter table public.profiles add column if not exists supporter_points int not null default 0;

-- جدول الهدايا (كان في السكيما بس ماكانش متطبق على الداتابيز)
create table if not exists public.gifts (
  id bigint generated always as identity primary key,
  sender uuid references auth.users not null,
  receiver uuid references auth.users not null,
  gift_name text not null,
  cost int not null,
  room_id uuid references public.rooms(id) on delete set null,
  created_at timestamptz default now()
);
alter table public.gifts add column if not exists room_id uuid references public.rooms(id) on delete set null;
alter table public.gifts enable row level security;
grant select, insert on public.gifts to authenticated;
drop policy if exists "users see own gifts" on public.gifts;
create policy "users see own gifts" on public.gifts for select to authenticated
  using (auth.uid() = sender or auth.uid() = receiver);
grant select (image, support) on public.rooms to authenticated;
create index if not exists rooms_support_idx on public.rooms (support desc, created_at desc);

-- قائمة الغرف لكل المستخدمين، مرتبة بالدعم (الأكتر دعم فوق)
create or replace function public.rooms_list()
returns table(id uuid, name text, seats int, info text, entry_price int, has_password boolean,
              owner uuid, image text, support bigint, members int, is_member boolean, created_at timestamptz)
language sql stable security definer set search_path = public as $$
  select r.id, r.name, r.seats, coalesce(r.info, '')::text, r.entry_price, r.has_password,
         r.owner, r.image, r.support,
         (select count(*)::int from public.room_members m where m.room_id = r.id),
         exists (select 1 from public.room_members m2 where m2.room_id = r.id and m2.user_id = auth.uid()),
         r.created_at
  from public.rooms r
  where r.enabled and public.feature_enabled('rooms_enabled')
  order by r.support desc, r.created_at desc;
$$;

-- أعضاء الغرفة (لأي عضو فيها أو صاحبها أو مشرفها)
create or replace function public.room_members_list(p_room uuid)
returns table(user_id uuid, name text, avatar text, seat int, is_owner boolean, is_mod boolean, joined_at timestamptz)
language sql stable security definer set search_path = public as $$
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
$$;

-- دعم الغرفة بالرصيد التجريبي (بيزيد ترتيب الغرفة)
create or replace function public.support_room(p_room uuid, p_amount int)
returns bigint language plpgsql security definer set search_path = public as $$
declare v_me uuid := auth.uid(); v_bal int; v_owner uuid; v_total bigint;
begin
  if v_me is null then raise exception 'not authenticated'; end if;
  if public.is_effectively_suspended(v_me) then raise exception 'حسابك موقوف'; end if;
  if p_amount is null or p_amount <= 0 then raise exception 'مبلغ الدعم غلط'; end if;
  if p_amount > 1000 then raise exception 'أقصى دعم في المرة 1000'; end if;
  select r.owner, r.support into v_owner, v_total from public.rooms r where r.id = p_room and r.enabled;
  if not found then raise exception 'الغرفة مش موجودة'; end if;
  if not exists (select 1 from public.room_members m where m.room_id = p_room and m.user_id = v_me) then
    raise exception 'ادخل الغرفة الأول وبعدين ادعمها';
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
end $$;

revoke all on function public.rooms_list() from public, anon;
revoke all on function public.room_members_list(uuid) from public, anon;
revoke all on function public.support_room(uuid, int) from public, anon;
grant execute on function public.rooms_list() to authenticated;
grant execute on function public.room_members_list(uuid) to authenticated;
grant execute on function public.support_room(uuid, int) to authenticated;
