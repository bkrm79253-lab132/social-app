-- =====================================================================
-- تواصل (Tawasol) - بيانات تجريبية (حسابات ورسايل وغرف وهدايا للتجربة)
-- Demo data. All names, emails and text are fictional. No real users.
--
-- قبل التشغيل: غيّر كلمة السر التجريبية في السطر اللي فيه v_pw. لو سبتها زي ما هي الملف هيرفض يشتغل.
-- الحسابات التجريبية إيميلاتها على example.com، وتقدر تمسحها كلها من لوحة Supabase.
-- شغّل الملف بعد schema-complete.sql و seed-config.sql، ومرة واحدة بس.
-- لمسح البيانات التجريبية: شغّل الأمر في آخر الملف (قسم الحذف).
-- =====================================================================
do $demo$
declare
  v_pw text := 'CHANGE_ME_BEFORE_RUNNING';
  v_ahmed uuid := '43b9bcc6-e472-521b-9a61-7e3596c0bbaf'; v_karim uuid := 'e89d1565-09b4-5bc6-b616-ba74b536bcf4'; v_youssef uuid := 'a304f5af-e97d-5228-8166-b3d37fae16b2';
  v_salma uuid := 'b41f56b3-a1f3-5844-98c4-09239a2e92e3'; v_nour uuid := 'f9baf764-3301-52e3-9821-a061db450795'; v_mariam uuid := '144cd8dc-38dd-59be-8d74-3a78f8c6735b';
  v_room1 uuid := '77b267a4-1271-5b1b-8f83-69c5ebf18dda'; v_room2 uuid := '699faee4-f54a-529c-91a3-375da7ad0855';
  v_dm1 text; v_dm2 text; v_m1 bigint; v_r1 bigint;
  u record;
begin
  if v_pw = 'CHANGE_ME_BEFORE_RUNNING' or length(v_pw) < 10 then
    raise exception 'غيّر v_pw لكلمة سر من 10 حروف على الأقل قبل التشغيل';
  end if;
  if exists (select 1 from auth.users where email = 'demo.ahmed@example.com') then
    raise notice 'البيانات التجريبية موجودة بالفعل';
    return;
  end if;

  -- الحسابات
  for u in select * from (values
    (v_ahmed,'demo.ahmed@example.com'),(v_karim,'demo.karim@example.com'),(v_youssef,'demo.youssef@example.com'),
    (v_salma,'demo.salma@example.com'),(v_nour,'demo.nour@example.com'),(v_mariam,'demo.mariam@example.com')) as t(id,email)
  loop
    insert into auth.users (instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
      raw_app_meta_data, raw_user_meta_data, created_at, updated_at, confirmation_token, recovery_token, email_change, email_change_token_new)
    values ('00000000-0000-0000-0000-000000000000', u.id, 'authenticated', 'authenticated', u.email,
      crypt(v_pw, gen_salt('bf')), now(), '{"provider":"email","providers":["email"]}', '{}', now(), now(), '', '', '', '');
    insert into auth.identities (id, user_id, provider_id, identity_data, provider, last_sign_in_at, created_at, updated_at)
    values (gen_random_uuid(), u.id, u.id::text, jsonb_build_object('sub', u.id::text, 'email', u.email, 'email_verified', true), 'email', now(), now(), now());
  end loop;

  insert into public.profiles (id, display_name, gender, avatar, region, bio, age, is_adult_confirmed) values
    (v_ahmed,'أحمد','male','😎','القاهرة','بحب القعدات والكلام الحلو. أنا موجود كل ليلة.',27,true),
    (v_karim,'كريم','male','🎧','الإسكندرية','أنا هاوي موسيقى وبسمع كل حاجة.',25,true),
    (v_youssef,'يوسف','male','🌙','الجيزة','أنا بدوّر على ناس حلوة نتكلم سوا.',29,true),
    (v_salma,'سلمى','female','🌸','القاهرة','بحب الغرف الصوتية، وأنا مستعدة لأي سهرة.',26,true),
    (v_nour,'نور','female','✨','المنصورة','أنا بحب الشعر والموسيقى الهادية.',24,true),
    (v_mariam,'مريم','female','🌷','طنطا','أنا جديدة هنا وبتعرف على الناس.',23,true);

  insert into public.balances (user_id, credits) select id, 10000 from auth.users where email like 'demo.%@example.com' on conflict (user_id) do nothing;

  -- المتابعة (متبادلة بين أحمد وسلمى وبين كريم ونور، ويوسف يتابع مريم)
  alter table public.follows disable trigger user;
  insert into public.follows (follower, followed) values
    (v_ahmed,v_salma),(v_salma,v_ahmed),(v_karim,v_nour),(v_nour,v_karim),(v_youssef,v_mariam);
  alter table public.follows enable trigger user;

  -- الغرف
  insert into public.rooms (id, name, seats, info, owner, support) values
    (v_room1,'قعدة السهرة',8,'غرفة للدردشة والسمر كل ليلة.',v_ahmed,0),
    (v_room2,'غرفة سلمى',8,'غرفة هادية للكلام والموسيقى.',v_salma,600);
  insert into public.room_members (room_id, user_id) values
    (v_room1,v_ahmed),(v_room1,v_karim),(v_room1,v_nour),(v_room2,v_salma),(v_room2,v_ahmed);

  -- دعم الغرفة: أحمد دعم غرفة سلمى بـ 600 (الرصيد متسق مع الدعم)
  insert into public.gifts (sender, receiver, gift_name, cost, room_id) values (v_ahmed, v_salma, 'دعم الغرفة', 600, v_room2);
  update public.balances set credits = credits - 600 where user_id = v_ahmed;
  update public.balances set credits = credits + 600 where user_id = v_salma;
  update public.profiles set supporter_points = supporter_points + 600 where id = v_ahmed;

  -- الرسايل
  alter table public.messages disable trigger user;
  v_dm1 := 'dm_' || (select string_agg(x::text, '_' order by x::text collate "C") from unnest(array[v_ahmed, v_salma]) x);
  v_dm2 := 'dm_' || (select string_agg(x::text, '_' order by x::text collate "C") from unnest(array[v_karim, v_nour]) x);
  insert into public.messages (room, sender, sender_name, body, created_at) values
    (v_dm1, v_ahmed, 'أحمد', 'صباح الخير يا سلمى، عاملة إيه؟', now() - interval '50 minutes');
  insert into public.messages (room, sender, sender_name, body, created_at) values
    (v_dm1, v_salma, 'سلمى', 'الحمد لله يا أحمد، وإنت عامل إيه؟', now() - interval '48 minutes') returning id into v_m1;
  insert into public.messages (room, sender, sender_name, body, created_at, reply_to, reply_body, reply_name) values
    (v_dm1, v_ahmed, 'أحمد', 'تمام. إيه رأيك نقعد في الغرفة الليلة؟', now() - interval '45 minutes', v_m1, 'الحمد لله يا أحمد، وإنت عامل إيه؟', 'سلمى');
  insert into public.messages (room, sender, sender_name, body, created_at) values
    (v_dm1, v_salma, 'سلمى', 'فكرة حلوة، أنا هدخل الغرفة وأستناك.', now() - interval '40 minutes'),
    (v_dm2, v_karim, 'كريم', 'أهلا يا نور، نورتي التطبيق.', now() - interval '30 minutes'),
    (v_dm2, v_nour, 'نور', 'شكرًا يا كريم، التطبيق حلو وسهل.', now() - interval '28 minutes'),
    ('rm_' || v_room1::text, v_ahmed, 'أحمد', 'أهلا بيكم في القعدة يا جماعة.', now() - interval '20 minutes'),
    ('rm_' || v_room1::text, v_nour, 'نور', 'أهلا يا أحمد، أنا سعيدة إني هنا.', now() - interval '18 minutes'),
    ('rm_' || v_room1::text, v_karim, 'كريم', 'يا هلا، أنا جاي أسمع شوية موسيقى.', now() - interval '15 minutes');
  alter table public.messages enable trigger user;

  -- المنشورات
  insert into public.posts (author, body, created_at) values
    (v_ahmed, 'أنا جاهز لسهرة الليلة في الغرفة، تعالوا.', now() - interval '3 hours'),
    (v_salma, 'صباح الجمال. أنا مبسوطة بالتطبيق الجديد.', now() - interval '2 hours'),
    (v_mariam, 'أنا جديدة هنا، ممكن حد يرشدني؟', now() - interval '1 hour');
end
$demo$;

-- قسم الحذف: لمسح كل البيانات التجريبية شغّل ده (بعد إزالة علامة التعليق --):
-- delete from auth.users where email like 'demo.%@example.com';
-- delete from public.rooms where id in ('77b267a4-1271-5b1b-8f83-69c5ebf18dda','699faee4-f54a-529c-91a3-375da7ad0855');
-- delete from public.gifts where gift_name = 'دعم الغرفة' and room_id = '699faee4-f54a-529c-91a3-375da7ad0855';
-- delete from public.messages where room like 'rm\_%' and sender in (select id from auth.users where email like 'demo.%@example.com');
