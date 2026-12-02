-- schema v8: charging agents + block/report + feature-flagged withdrawals + adult confirmation

-- 1) profiles: role, adult confirmation, optional phone
alter table profiles add column if not exists role text not null default 'user';
alter table profiles add column if not exists is_adult_confirmed boolean not null default false;
alter table profiles add column if not exists phone text;

-- 2) blocks (ensure exists; RPC-only via RLS)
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

-- 4) agent wallets (pre-funded stock, daily limit, freeze)
create table if not exists agent_wallets (
  agent_id uuid primary key references profiles(id),
  stock int not null default 0 check (stock >= 0),
  daily_limit int not null default 10000 check (daily_limit >= 0),
  frozen boolean not null default false
);
alter table agent_wallets enable row level security;

-- 5) immutable ledger (RPC-only)
create table if not exists agent_ledger (
  id uuid primary key default gen_random_uuid(),
  actor_id uuid not null,
  target_id uuid not null,
  amount int not null check (amount > 0),
  kind text not null check (kind in ('agent_credit','admin_fund')),
  method text not null default '',
  reference text not null default '',
  note text not null default '',
  created_at timestamptz not null default now()
);
alter table agent_ledger enable row level security;

-- 6) feature flags (RPC-only writes; withdrawals ON for testing per owner)
create table if not exists feature_flags (
  key text primary key,
  enabled boolean not null default false
);
insert into feature_flags (key, enabled) values ('withdrawals_enabled', true) on conflict (key) do nothing;
alter table feature_flags enable row level security;

-- 7) withdrawal requests (record-only; the app pays nothing)
create table if not exists withdrawal_requests (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null,
  points int not null check (points > 0),
  method text not null default '',
  reference text not null default '',
  note text not null default '',
  status text not null default 'pending' check (status in ('pending','approved','rejected')),
  created_at timestamptz not null default now()
);
alter table withdrawal_requests enable row level security;

-- 8) RPCs
create or replace function is_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists(select 1 from profiles where id = auth.uid() and role = 'admin')
$$;

create or replace function get_my_role() returns text
language sql stable security definer set search_path = public as $$
  select coalesce((select role from profiles where id = auth.uid()), 'user')
$$;

create or replace function get_flag(p_key text) returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce((select enabled from feature_flags where key = p_key), false)
$$;

-- resolve identifier: uuid, phone, or unique display_name
create or replace function resolve_user(p_identifier text) returns uuid
language plpgsql stable security definer set search_path = public as $$
declare v_target uuid; v_matches int;
begin
  if p_identifier is null or length(trim(p_identifier)) = 0 then raise exception 'empty identifier'; end if;
  begin
    select id into v_target from profiles where id = p_identifier::uuid;
    if v_target is not null then return v_target; end if;
  exception when others then null;
  end;
  select id into v_target from profiles where phone is not null and phone = trim(p_identifier) limit 1;
  if v_target is not null then return v_target; end if;
  select count(*), min(id) into v_matches, v_target from profiles where display_name = trim(p_identifier);
  if v_matches is null or v_matches = 0 then raise exception 'user not found'; end if;
  if v_matches > 1 then raise exception 'name not unique, use phone'; end if;
  return v_target;
end $$;

create or replace function admin_set_role(p_identifier text, p_role text) returns void
language plpgsql security definer set search_path = public as $$
declare v_target uuid;
begin
  if not is_admin() then raise exception 'not admin'; end if;
  if p_role not in ('user','agent','admin') then raise exception 'bad role'; end if;
  v_target := resolve_user(p_identifier);
  update profiles set role = p_role where id = v_target;
  if p_role = 'agent' then
    insert into agent_wallets (agent_id) values (v_target) on conflict (agent_id) do nothing;
  end if;
end $$;

create or replace function admin_fund_agent(p_identifier text, p_amount int, p_note text default '') returns void
language plpgsql security definer set search_path = public as $$
declare v_target uuid;
begin
  if not is_admin() then raise exception 'not admin'; end if;
  if p_amount is null or p_amount <= 0 then raise exception 'bad amount'; end if;
  v_target := resolve_user(p_identifier);
  if not exists(select 1 from profiles where id = v_target and role = 'agent') then raise exception 'not an agent'; end if;
  insert into agent_wallets (agent_id, stock) values (v_target, p_amount)
  on conflict (agent_id) do update set stock = agent_wallets.stock + p_amount;
  insert into agent_ledger (actor_id, target_id, amount, kind, note)
  values (auth.uid(), v_target, p_amount, 'admin_fund', p_note);
end $$;

create or replace function admin_freeze_agent(p_identifier text, p_frozen boolean) returns void
language plpgsql security definer set search_path = public as $$
declare v_target uuid;
begin
  if not is_admin() then raise exception 'not admin'; end if;
  v_target := resolve_user(p_identifier);
  update agent_wallets set frozen = p_frozen where agent_id = v_target;
end $$;

create or replace function admin_set_daily_limit(p_identifier text, p_limit int) returns void
language plpgsql security definer set search_path = public as $$
declare v_target uuid;
begin
  if not is_admin() then raise exception 'not admin'; end if;
  if p_limit is null or p_limit < 0 then raise exception 'bad limit'; end if;
  v_target := resolve_user(p_identifier);
  update agent_wallets set daily_limit = p_limit where agent_id = v_target;
end $$;

create or replace function admin_set_flag(p_key text, p_enabled boolean) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  insert into feature_flags (key, enabled) values (p_key, p_enabled)
  on conflict (key) do update set enabled = p_enabled;
end $$;

create or replace function admin_get_reports(p_limit int default 100)
returns setof reports
language plpgsql stable security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  return query select * from reports order by created_at desc limit least(p_limit, 500);
end $$;

create or replace function admin_get_withdrawals(p_limit int default 100)
returns setof withdrawal_requests
language plpgsql stable security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'not admin'; end if;
  return query select * from withdrawal_requests order by created_at desc limit least(p_limit, 500);
end $$;

create or replace function admin_get_wallet(p_identifier text)
returns table(stock int, daily_limit int, frozen boolean, spent_24h int)
language plpgsql stable security definer set search_path = public as $$
declare v_target uuid;
begin
  if not is_admin() then raise exception 'not admin'; end if;
  v_target := resolve_user(p_identifier);
  return query
    select w.stock, w.daily_limit, w.frozen,
      coalesce((select sum(l.amount) from agent_ledger l
        where l.actor_id = v_target and l.kind = 'agent_credit'
          and l.created_at >= now() - interval '24 hours'), 0)::int
    from agent_wallets w where w.agent_id = v_target;
end $$;

create or replace function get_ledger(p_limit int default 100)
returns setof agent_ledger
language plpgsql stable security definer set search_path = public as $$
begin
  if is_admin() then
    return query select * from agent_ledger order by created_at desc limit least(p_limit, 500);
  elsif exists(select 1 from profiles where id = auth.uid() and role = 'agent') then
    return query select * from agent_ledger where actor_id = auth.uid() order by created_at desc limit least(p_limit, 500);
  else
    return;
  end if;
end $$;

create or replace function get_my_wallet()
returns table(stock int, daily_limit int, frozen boolean, spent_24h int)
language plpgsql stable security definer set search_path = public as $$
begin
  return query
    select w.stock, w.daily_limit, w.frozen,
      coalesce((select sum(l.amount) from agent_ledger l
        where l.actor_id = auth.uid() and l.kind = 'agent_credit'
          and l.created_at >= now() - interval '24 hours'), 0)::int
    from agent_wallets w where w.agent_id = auth.uid();
end $$;

create or replace function agent_credit_user(p_identifier text, p_amount int, p_method text default '', p_reference text default '', p_note text default '')
returns uuid
language plpgsql security definer set search_path = public as $$
declare v_agent uuid := auth.uid();
declare v_target uuid;
declare v_stock int; v_limit int; v_frozen boolean; v_spent int;
declare v_ledger uuid;
begin
  if not exists(select 1 from profiles where id = v_agent and role = 'agent') then
    raise exception 'not an agent';
  end if;
  if p_amount is null or p_amount <= 0 then raise exception 'bad amount'; end if;
  select w.stock, w.daily_limit, w.frozen into v_stock, v_limit, v_frozen
    from agent_wallets w where w.agent_id = v_agent for update;
  if v_stock is null then raise exception 'no wallet'; end if;
  if v_frozen then raise exception 'agent frozen'; end if;
  v_target := resolve_user(p_identifier);
  if v_target = v_agent then raise exception 'cannot credit yourself'; end if;
  select coalesce(sum(l.amount),0) into v_spent from agent_ledger l
    where l.actor_id = v_agent and l.kind = 'agent_credit'
      and l.created_at >= now() - interval '24 hours';
  if v_spent + p_amount > v_limit then raise exception 'daily limit exceeded'; end if;
  if v_stock < p_amount then raise exception 'insufficient stock'; end if;
  update agent_wallets set stock = stock - p_amount where agent_id = v_agent;
  insert into balances (user_id, credits) values (v_target, p_amount)
  on conflict (user_id) do update set credits = balances.credits + p_amount, updated_at = now();
  insert into agent_ledger (actor_id, target_id, amount, kind, method, reference, note)
  values (v_agent, v_target, p_amount, 'agent_credit', p_method, p_reference, p_note) returning id into v_ledger;
  return v_ledger;
end $$;

create or replace function request_withdrawal(p_points int, p_method text default '', p_reference text default '', p_note text default '') returns uuid
language plpgsql security definer set search_path = public as $$
declare v_id uuid; v_bal int;
begin
  if not get_flag('withdrawals_enabled') then raise exception 'withdrawals disabled'; end if;
  if p_points is null or p_points <= 0 then raise exception 'bad points'; end if;
  select credits into v_bal from balances where user_id = auth.uid();
  if v_bal is null or v_bal < p_points then raise exception 'not enough balance'; end if;
  insert into withdrawal_requests (user_id, points, method, reference, note)
  values (auth.uid(), p_points, p_method, p_reference, p_note) returning id into v_id;
  return v_id;
end $$;

-- block / unblock / report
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
  insert into reports (reporter, reported, reason) values (auth.uid(), p_target, p_reason);
end $$;

-- account deletion
create or replace function delete_my_account() returns void
language plpgsql security definer set search_path = public as $$
declare v_me uuid := auth.uid();
begin
  if v_me is null then raise exception 'not authenticated'; end if;
  delete from balances where user_id = v_me;
  delete from agent_wallets where agent_id = v_me;
  delete from blocks where blocker = v_me or blocked = v_me;
  delete from profiles where id = v_me;
  delete from auth.users where id = v_me;
end $$;

-- enforce blocks in DMs too (redefine message trigger with block check added)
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

-- 9) bootstrap: حازم = admin, صاحبي = agent (demo)
update profiles set role = 'admin' where id = 'a51b0dee-2bc1-4780-8a61-8b71d2e2e135';
update profiles set role = 'agent' where id = '5a2dff6e-dc5c-4774-823e-d3d9d16b4ce8';
insert into agent_wallets (agent_id) values ('5a2dff6e-dc5c-4774-823e-d3d9d16b4ce8') on conflict (agent_id) do nothing;
