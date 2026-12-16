-- RLS のテスト（npx supabase test db で実行）
-- ・ユーザーAでログインしたとき、ユーザーBのデータが見えない・書き換えられない
-- ・facilities と model_params は読み取りだけできる
-- ・未ログイン（anon）は何も読めない
-- 全体を1つのトランザクションで実行し、最後に rollback するので DB には何も残らない

begin;
create extension if not exists pgtap with schema extensions;

select plan(22);

-- ---------------------------------------------------------------
-- 準備（postgres ロール＝RLS を通らない状態で投入）
-- ---------------------------------------------------------------
insert into auth.users (id, aud, role, email) values
  ('aaaaaaaa-0000-0000-0000-000000000001', 'authenticated', 'authenticated', 'user-a@example.test'),
  ('bbbbbbbb-0000-0000-0000-000000000002', 'authenticated', 'authenticated', 'user-b@example.test');

insert into public.facilities (id, name, prefecture, location, source) values
  ('ffffffff-0000-0000-0000-000000000001', 'テスト施設', '愛知県',
   'SRID=4326;POINT(136.9 35.17)'::extensions.geography, 'manual');

insert into public.model_params (version, kind, params, active) values
  ('test-v0', 'rule', '{}'::jsonb, false);

insert into public.profiles (user_id, age_group) values
  ('aaaaaaaa-0000-0000-0000-000000000001', '20s'),
  ('bbbbbbbb-0000-0000-0000-000000000002', '30s');

insert into public.places (user_id, kind, label, location) values
  ('aaaaaaaa-0000-0000-0000-000000000001', 'home', 'Aの自宅', 'SRID=4326;POINT(136.90 35.17)'::extensions.geography),
  ('bbbbbbbb-0000-0000-0000-000000000002', 'home', 'Bの自宅', 'SRID=4326;POINT(136.95 35.18)'::extensions.geography);

insert into public.checkins (id, user_id, time_band, is_holiday) values
  ('aaaaaaaa-1111-0000-0000-000000000001', 'aaaaaaaa-0000-0000-0000-000000000001', 'evening', false),
  ('bbbbbbbb-1111-0000-0000-000000000002', 'bbbbbbbb-0000-0000-0000-000000000002', 'evening', false);

insert into public.recommendations (user_id, checkin_id, facility_id, rank, model_version) values
  ('aaaaaaaa-0000-0000-0000-000000000001', 'aaaaaaaa-1111-0000-0000-000000000001', 'ffffffff-0000-0000-0000-000000000001', 1, 'rule-v1'),
  ('bbbbbbbb-0000-0000-0000-000000000002', 'bbbbbbbb-1111-0000-0000-000000000002', 'ffffffff-0000-0000-0000-000000000001', 1, 'rule-v1');

insert into public.sessions (id, user_id, checkin_id, facility_id) values
  ('aaaaaaaa-2222-0000-0000-000000000001', 'aaaaaaaa-0000-0000-0000-000000000001', 'aaaaaaaa-1111-0000-0000-000000000001', 'ffffffff-0000-0000-0000-000000000001'),
  ('bbbbbbbb-2222-0000-0000-000000000002', 'bbbbbbbb-0000-0000-0000-000000000002', 'bbbbbbbb-1111-0000-0000-000000000002', 'ffffffff-0000-0000-0000-000000000001');

insert into public.session_sets (user_id, session_id, set_no, sauna_sec, water_sec, rest_sec) values
  ('aaaaaaaa-0000-0000-0000-000000000001', 'aaaaaaaa-2222-0000-0000-000000000001', 1, 480, 60, 420),
  ('bbbbbbbb-0000-0000-0000-000000000002', 'bbbbbbbb-2222-0000-0000-000000000002', 1, 480, 60, 420);

insert into public.reviews (user_id, session_id, totonoi) values
  ('aaaaaaaa-0000-0000-0000-000000000001', 'aaaaaaaa-2222-0000-0000-000000000001', 4),
  ('bbbbbbbb-0000-0000-0000-000000000002', 'bbbbbbbb-2222-0000-0000-000000000002', 3);

-- ---------------------------------------------------------------
-- ユーザーAとしてログイン
-- ---------------------------------------------------------------
set local role authenticated;
select set_config('request.jwt.claims',
  '{"sub": "aaaaaaaa-0000-0000-0000-000000000001", "role": "authenticated"}', true);

-- 1〜7：各テーブルで、Aには自分の行だけが見える（Bの行は見えない）
select is((select array_agg(user_id) from public.profiles),
  array['aaaaaaaa-0000-0000-0000-000000000001']::uuid[], 'profiles: Aには自分の行だけが見える');
select is((select array_agg(user_id) from public.places),
  array['aaaaaaaa-0000-0000-0000-000000000001']::uuid[], 'places: Aには自分の行だけが見える');
select is((select array_agg(user_id) from public.checkins),
  array['aaaaaaaa-0000-0000-0000-000000000001']::uuid[], 'checkins: Aには自分の行だけが見える');
select is((select array_agg(user_id) from public.recommendations),
  array['aaaaaaaa-0000-0000-0000-000000000001']::uuid[], 'recommendations: Aには自分の行だけが見える');
select is((select array_agg(user_id) from public.sessions),
  array['aaaaaaaa-0000-0000-0000-000000000001']::uuid[], 'sessions: Aには自分の行だけが見える');
select is((select array_agg(user_id) from public.session_sets),
  array['aaaaaaaa-0000-0000-0000-000000000001']::uuid[], 'session_sets: Aには自分の行だけが見える');
select is((select array_agg(user_id) from public.reviews),
  array['aaaaaaaa-0000-0000-0000-000000000001']::uuid[], 'reviews: Aには自分の行だけが見える');

-- 8〜10：Bの名義のデータや、Bの親の行にぶら下がるデータは作れない
select throws_ok(
  $$ insert into public.checkins (user_id, time_band, is_holiday)
     values ('bbbbbbbb-0000-0000-0000-000000000002', 'evening', false) $$,
  '42501', null, 'checkins: AはBの名義で追加できない');
select throws_ok(
  $$ insert into public.recommendations (user_id, checkin_id, facility_id, rank, model_version)
     values ('aaaaaaaa-0000-0000-0000-000000000001', 'bbbbbbbb-1111-0000-0000-000000000002',
             'ffffffff-0000-0000-0000-000000000001', 2, 'rule-v1') $$,
  '42501', null, 'recommendations: AはBのチェックインに提案を追加できない');
select throws_ok(
  $$ insert into public.session_sets (user_id, session_id, set_no)
     values ('aaaaaaaa-0000-0000-0000-000000000001', 'bbbbbbbb-2222-0000-0000-000000000002', 2) $$,
  '42501', null, 'session_sets: AはBのセッションにセットを追加できない');

-- Bの行の更新・削除を試みる（RLS により対象0行になる。結果は後で postgres ロールで確かめる）
update public.places set label = '書き換え' where user_id = 'bbbbbbbb-0000-0000-0000-000000000002';
delete from public.checkins where user_id = 'bbbbbbbb-0000-0000-0000-000000000002';

-- 11〜15：facilities / model_params は読めるが書けない
select ok((select count(*) from public.facilities
           where id = 'ffffffff-0000-0000-0000-000000000001') = 1,
  'facilities: ログイン済みなら読める');
select throws_ok(
  $$ insert into public.facilities (name, prefecture, location, source)
     values ('不正な施設', '愛知県', 'SRID=4326;POINT(136.9 35.17)'::extensions.geography, 'manual') $$,
  '42501', null, 'facilities: 利用者は追加できない');
select ok((select count(*) from public.model_params where version = 'test-v0') = 1,
  'model_params: ログイン済みなら読める');
select throws_ok(
  $$ insert into public.model_params (version, kind) values ('evil-v1', 'rule') $$,
  '42501', null, 'model_params: 利用者は追加できない');

update public.facilities set name = '書き換え' where id = 'ffffffff-0000-0000-0000-000000000001';
update public.model_params set active = true where version = 'test-v0';
select pass('facilities / model_params の更新を試みた（結果は後で確認）');

-- ---------------------------------------------------------------
-- 未ログイン（anon）
-- ---------------------------------------------------------------
reset role;
set local role anon;
select set_config('request.jwt.claims', '{"role": "anon"}', true);

-- 16〜17
select is((select count(*)::int from public.profiles), 0, 'anon: profiles は読めない');
select is((select count(*)::int from public.facilities), 0, 'anon: facilities は読めない');

-- ---------------------------------------------------------------
-- postgres ロールに戻り、Aの書き換えが効いていないことを確かめる
-- ---------------------------------------------------------------
reset role;

-- 18〜21
select is((select label from public.places where user_id = 'bbbbbbbb-0000-0000-0000-000000000002'),
  'Bの自宅', 'places: AはBの行を更新できていない');
select is((select count(*)::int from public.checkins where user_id = 'bbbbbbbb-0000-0000-0000-000000000002'),
  1, 'checkins: AはBの行を削除できていない');
select is((select name from public.facilities where id = 'ffffffff-0000-0000-0000-000000000001'),
  'テスト施設', 'facilities: 利用者は更新できていない');
select is((select active from public.model_params where version = 'test-v0'),
  false, 'model_params: 利用者は更新できていない');

-- 22：public スキーマの全テーブルで RLS が有効
select is(
  (select array_agg(c.relname::text order by c.relname)
     from pg_class c join pg_namespace n on n.oid = c.relnamespace
    where n.nspname = 'public' and c.relkind = 'r' and not c.relrowsecurity),
  null, 'public の全テーブルで RLS が有効');

select * from finish();
rollback;
