-- 行単位アクセス制御（design.md §8、CLAUDE.md：全テーブルで RLS を有効にする）
-- ・本人のデータ：user_id = auth.uid() の行だけ読み書きできる
-- ・facilities / model_params：ログイン済みなら読み取りのみ。書き込みのポリシーは作らない
--   （取り込み・学習結果の保存は service_role で行う。service_role は RLS を通らない）

alter table public.profiles        enable row level security;
alter table public.places          enable row level security;
alter table public.facilities      enable row level security;
alter table public.checkins        enable row level security;
alter table public.recommendations enable row level security;
alter table public.sessions        enable row level security;
alter table public.session_sets    enable row level security;
alter table public.reviews         enable row level security;
alter table public.model_params    enable row level security;

-- ---------------------------------------------------------------
-- 本人のデータ（親を持たないテーブル）
-- ---------------------------------------------------------------
create policy "profiles: 本人のみ参照" on public.profiles
  for select to authenticated using (user_id = (select auth.uid()));
create policy "profiles: 本人のみ追加" on public.profiles
  for insert to authenticated with check (user_id = (select auth.uid()));
create policy "profiles: 本人のみ更新" on public.profiles
  for update to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy "profiles: 本人のみ削除" on public.profiles
  for delete to authenticated using (user_id = (select auth.uid()));

create policy "places: 本人のみ参照" on public.places
  for select to authenticated using (user_id = (select auth.uid()));
create policy "places: 本人のみ追加" on public.places
  for insert to authenticated with check (user_id = (select auth.uid()));
create policy "places: 本人のみ更新" on public.places
  for update to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy "places: 本人のみ削除" on public.places
  for delete to authenticated using (user_id = (select auth.uid()));

create policy "checkins: 本人のみ参照" on public.checkins
  for select to authenticated using (user_id = (select auth.uid()));
create policy "checkins: 本人のみ追加" on public.checkins
  for insert to authenticated with check (user_id = (select auth.uid()));
create policy "checkins: 本人のみ更新" on public.checkins
  for update to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy "checkins: 本人のみ削除" on public.checkins
  for delete to authenticated using (user_id = (select auth.uid()));

-- ---------------------------------------------------------------
-- 本人のデータ（親を持つテーブル）
-- 書き込み時は、親の行も本人のものであることを確かめる
-- ---------------------------------------------------------------
create policy "recommendations: 本人のみ参照" on public.recommendations
  for select to authenticated using (user_id = (select auth.uid()));
create policy "recommendations: 本人のみ追加" on public.recommendations
  for insert to authenticated with check (
    user_id = (select auth.uid())
    and exists (select 1 from public.checkins c
                where c.id = checkin_id and c.user_id = (select auth.uid())));
create policy "recommendations: 本人のみ更新" on public.recommendations
  for update to authenticated
  using (user_id = (select auth.uid()))
  with check (
    user_id = (select auth.uid())
    and exists (select 1 from public.checkins c
                where c.id = checkin_id and c.user_id = (select auth.uid())));
create policy "recommendations: 本人のみ削除" on public.recommendations
  for delete to authenticated using (user_id = (select auth.uid()));

create policy "sessions: 本人のみ参照" on public.sessions
  for select to authenticated using (user_id = (select auth.uid()));
create policy "sessions: 本人のみ追加" on public.sessions
  for insert to authenticated with check (
    user_id = (select auth.uid())
    and (checkin_id is null or exists (
      select 1 from public.checkins c
      where c.id = checkin_id and c.user_id = (select auth.uid()))));
create policy "sessions: 本人のみ更新" on public.sessions
  for update to authenticated
  using (user_id = (select auth.uid()))
  with check (
    user_id = (select auth.uid())
    and (checkin_id is null or exists (
      select 1 from public.checkins c
      where c.id = checkin_id and c.user_id = (select auth.uid()))));
create policy "sessions: 本人のみ削除" on public.sessions
  for delete to authenticated using (user_id = (select auth.uid()));

create policy "session_sets: 本人のみ参照" on public.session_sets
  for select to authenticated using (user_id = (select auth.uid()));
create policy "session_sets: 本人のみ追加" on public.session_sets
  for insert to authenticated with check (
    user_id = (select auth.uid())
    and exists (select 1 from public.sessions s
                where s.id = session_id and s.user_id = (select auth.uid())));
create policy "session_sets: 本人のみ更新" on public.session_sets
  for update to authenticated
  using (user_id = (select auth.uid()))
  with check (
    user_id = (select auth.uid())
    and exists (select 1 from public.sessions s
                where s.id = session_id and s.user_id = (select auth.uid())));
create policy "session_sets: 本人のみ削除" on public.session_sets
  for delete to authenticated using (user_id = (select auth.uid()));

create policy "reviews: 本人のみ参照" on public.reviews
  for select to authenticated using (user_id = (select auth.uid()));
create policy "reviews: 本人のみ追加" on public.reviews
  for insert to authenticated with check (
    user_id = (select auth.uid())
    and exists (select 1 from public.sessions s
                where s.id = session_id and s.user_id = (select auth.uid())));
create policy "reviews: 本人のみ更新" on public.reviews
  for update to authenticated
  using (user_id = (select auth.uid()))
  with check (
    user_id = (select auth.uid())
    and exists (select 1 from public.sessions s
                where s.id = session_id and s.user_id = (select auth.uid())));
create policy "reviews: 本人のみ削除" on public.reviews
  for delete to authenticated using (user_id = (select auth.uid()));

-- ---------------------------------------------------------------
-- 共有データ（読み取りのみ）
-- ---------------------------------------------------------------
create policy "facilities: ログイン済みなら参照可" on public.facilities
  for select to authenticated using (true);

create policy "model_params: ログイン済みなら参照可" on public.model_params
  for select to authenticated using (true);
