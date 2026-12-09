-- design.md §5.1 のテーブル定義
-- 本人のデータは auth.users の削除で全部消えるよう、on delete cascade でつなぐ（design.md §8）

-- ---------------------------------------------------------------
-- profiles：利用者の属性
-- ---------------------------------------------------------------
create table public.profiles (
  user_id            uuid primary key references auth.users (id) on delete cascade,
  age_group          text check (age_group in ('10s', '20s', '30s', '40s', '50s', '60plus')),
  gender             text,
  occupation         text,  -- S2 以降で区分を決める（design.md §11）。MVP では null
  work_style         text check (work_style in ('day', 'night', 'shift', 'student', 'other')),
  schedule           jsonb not null default '{}'::jsonb,
  transport          text check (transport in ('car', 'train', 'walk', 'bicycle')),
  exercise_days      text check (exercise_days in ('none', '1-2', '3-4', '5+')),
  exercise_intensity text check (exercise_intensity in ('light', 'moderate', 'hard')),
  exercise_minutes   text check (exercise_minutes in ('lt30', '30-60', 'gt60')),
  exercise_load      numeric check (exercise_load >= 0),
  sauna_experience   text check (sauna_experience in ('first', 'sometimes', 'often')),
  preferences        jsonb not null default '{}'::jsonb,
  consented_at       timestamptz,
  created_at         timestamptz not null default now(),
  updated_at         timestamptz not null default now()
);

-- ---------------------------------------------------------------
-- places：登録地点（自宅・活動拠点）
-- ---------------------------------------------------------------
create table public.places (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references auth.users (id) on delete cascade,
  kind       text not null check (kind in ('home', 'base')),
  label      text,
  location   extensions.geography(Point, 4326) not null,
  created_at timestamptz not null default now()
);
create index places_user_id_idx on public.places (user_id);

-- ---------------------------------------------------------------
-- facilities：施設（全員で共有。書き込みは管理者のみ）
-- ---------------------------------------------------------------
create table public.facilities (
  id               uuid primary key default gen_random_uuid(),
  name             text not null,
  address          text,
  prefecture       text not null check (prefecture in (
                     '新潟県', '富山県', '石川県', '福井県', '山梨県',
                     '長野県', '岐阜県', '静岡県', '愛知県')),
  location         extensions.geography(Point, 4326) not null,
  opening_hours    text,  -- OSM 形式
  price_yen        int check (price_yen >= 0),
  sauna_temp_c     numeric,
  water_temp_c     numeric,
  has_outdoor_rest boolean,
  has_parking      boolean,
  source           text not null check (source in ('osm', 'manual')),
  osm_id           text unique,
  verified_at      date,
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now()
);
create index facilities_location_idx on public.facilities using gist (location);
create index facilities_prefecture_idx on public.facilities (prefecture);

-- ---------------------------------------------------------------
-- checkins：提案を求めた時点の状況
-- 生の緯度経度は保存しない（場所の種類と距離のみ）。CLAUDE.md・design.md §8
-- ---------------------------------------------------------------
create table public.checkins (
  id              uuid primary key default gen_random_uuid(),
  user_id         uuid not null references auth.users (id) on delete cascade,
  created_at      timestamptz not null default now(),
  time_band       text not null check (time_band in (
                    'early_morning', 'morning', 'afternoon', 'evening', 'night', 'late_night')),
  is_holiday      boolean not null,
  scene_estimated text check (scene_estimated in ('holiday', 'after_night_shift', 'half_day', 'after_activity', 'other')),
  scene           text check (scene in ('holiday', 'after_night_shift', 'half_day', 'after_activity', 'other')),
  location_type   text check (location_type in ('base_near', 'home_near', 'other')),
  dist_home_km    numeric check (dist_home_km >= 0),
  dist_base_km    numeric check (dist_base_km >= 0),
  fatigue_body    int check (fatigue_body between 1 and 5),
  fatigue_mind    int check (fatigue_mind between 1 and 5),
  sleepiness      int check (sleepiness between 1 and 5)
);
create index checkins_user_id_idx on public.checkins (user_id, created_at desc);

-- ---------------------------------------------------------------
-- recommendations：提示した提案
-- ---------------------------------------------------------------
create table public.recommendations (
  id            uuid primary key default gen_random_uuid(),
  user_id       uuid not null references auth.users (id) on delete cascade,
  checkin_id    uuid not null references public.checkins (id) on delete cascade,
  facility_id   uuid not null references public.facilities (id),
  rank          int not null check (rank >= 1),
  plan          jsonb,
  model_version text not null,
  score         numeric,
  chosen        boolean not null default false,
  created_at    timestamptz not null default now(),
  unique (checkin_id, facility_id)
);
create index recommendations_user_id_idx on public.recommendations (user_id);

-- ---------------------------------------------------------------
-- sessions / session_sets / reviews：記録と結果
-- ---------------------------------------------------------------
create table public.sessions (
  id            uuid primary key default gen_random_uuid(),
  user_id       uuid not null references auth.users (id) on delete cascade,
  checkin_id    uuid unique references public.checkins (id) on delete set null,
  facility_id   uuid not null references public.facilities (id),
  started_at    timestamptz not null default now(),
  ended_at      timestamptz,
  followed_plan boolean,
  check (ended_at is null or ended_at >= started_at)
);
create index sessions_user_id_idx on public.sessions (user_id, started_at desc);

create table public.session_sets (
  id           uuid primary key default gen_random_uuid(),
  user_id      uuid not null references auth.users (id) on delete cascade,
  session_id   uuid not null references public.sessions (id) on delete cascade,
  set_no       int not null check (set_no >= 1),
  sauna_sec    int check (sauna_sec >= 0),
  water_sec    int check (water_sec >= 0),
  rest_sec     int check (rest_sec >= 0),
  sauna_temp_c numeric,
  water_temp_c numeric,
  unique (session_id, set_no)
);
create index session_sets_user_id_idx on public.session_sets (user_id);

create table public.reviews (
  id           uuid primary key default gen_random_uuid(),
  user_id      uuid not null references auth.users (id) on delete cascade,
  session_id   uuid not null unique references public.sessions (id) on delete cascade,
  totonoi      int not null check (totonoi between 1 and 5),
  satisfaction int check (satisfaction between 1 and 5),
  discomfort   text[] not null default '{}',
  memo         text,
  created_at   timestamptz not null default now()
);
create index reviews_user_id_idx on public.reviews (user_id);

-- ---------------------------------------------------------------
-- model_params：学習結果（全員読み取りのみ。書き込みは管理者のみ）
-- ---------------------------------------------------------------
create table public.model_params (
  version    text primary key,
  kind       text not null check (kind in ('rule', 'regression', 'bandit')),
  params     jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  active     boolean not null default false
);
-- 種類ごとに有効なバージョンは1つだけ
create unique index model_params_one_active_per_kind on public.model_params (kind) where active;

-- ---------------------------------------------------------------
-- updated_at の自動更新
-- ---------------------------------------------------------------
create function public.set_updated_at() returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create trigger profiles_set_updated_at before update on public.profiles
  for each row execute function public.set_updated_at();
create trigger facilities_set_updated_at before update on public.facilities
  for each row execute function public.set_updated_at();
