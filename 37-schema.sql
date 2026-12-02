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
