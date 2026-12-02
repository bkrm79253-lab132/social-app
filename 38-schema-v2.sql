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
