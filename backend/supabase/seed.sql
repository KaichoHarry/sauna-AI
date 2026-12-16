-- ローカル開発用のダミーデータ（supabase db reset で投入される）
-- 施設は動作確認用の架空のもの。本物の施設は scripts/import_osm で取り込む

insert into public.facilities
  (name, address, prefecture, location, opening_hours, price_yen,
   sauna_temp_c, water_temp_c, has_outdoor_rest, has_parking, source)
values
  ('【ダミー】栄テストサウナ', '愛知県名古屋市中区（架空）', '愛知県',
   extensions.st_setsrid(extensions.st_makepoint(136.9085, 35.1681), 4326)::extensions.geography,
   'Mo-Su 10:00-24:00', 1500, 92, 16, true, false, 'manual'),
  ('【ダミー】名駅テスト湯', '愛知県名古屋市中村区（架空）', '愛知県',
   extensions.st_setsrid(extensions.st_makepoint(136.8816, 35.1709), 4326)::extensions.geography,
   'Mo-Su 06:00-02:00', 1200, 88, 17, false, false, 'manual'),
  ('【ダミー】郊外テストスパ', '愛知県長久手市（架空）', '愛知県',
   extensions.st_setsrid(extensions.st_makepoint(137.0490, 35.1830), 4326)::extensions.geography,
   'Mo-Su 09:00-23:00', 900, 95, 15, true, true, 'manual');

insert into public.model_params (version, kind, params, active)
values ('rule-v1', 'rule', '{}'::jsonb, true);
