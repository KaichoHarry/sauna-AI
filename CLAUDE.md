# sauna-AI 開発ルール

AIによるサウナ「ととのい」最適化アプリ。授業「地域AIサービス応用」のチーム開発（開発は南口のみ、メンバーはテスト・データ収集担当）。

## 最初に読むもの
- 要件：`docs/requirements.md`
- 設計：`docs/design.md`（画面・テーブル・提案ロジック・API）
- 環境：`docs/development.md`（起動方法・env の扱い）
- 実装前に該当する設計を読み、**設計と違う実装をする場合は先に `docs/` を更新する**

## 技術スタック
- アプリ：Expo（React Native, TypeScript, expo-router）→ `mobile/`
- バックエンド：Supabase（Postgres + PostGIS, Auth 匿名ログイン, Edge Functions）→ `backend/supabase/`
- 学習：Python（pandas, scikit-learn）→ `ml/`
- 施設データ取り込み：`scripts/import_osm/`

## コマンド
- アプリ起動：`cd mobile && npx expo start`
- ローカル Supabase：`cd backend && supabase start` ／ `supabase db reset` ／ `supabase functions serve`

## 絶対に守ること
- `.env` 系ファイルを読まない・書かない・表示しない（`*.example` のみ編集可）。値が必要なら人間に頼む
- service_role キーなどの秘密を `mobile/` に書かない（`EXPO_PUBLIC_` の値はアプリに平文で入る）
- 全テーブルで RLS を有効にする。RLS を無効化・緩和しない
- チェックイン時の現在地（生の緯度経度）を保存しない。保存するのは場所の種類と距離のみ
- 安全上限（サウナ・水風呂の最大時間、最大セット数）を勝手に変えない。変更は人間の確認を取る
- 医療的な診断・効果を断定する表現をアプリ内の文言に使わない
- `ml/data/` の学習データをコミットしない
- `git push`、本番への反映（`supabase db push`、`functions deploy`、`eas update`）は人間が行う。エージェントは実行しない

## 進め方
- 1スプリント＝1ブランチ（例：`sprint/s1`）。`main` へはプルリクエストで取り込む
- コミットは小さく、メッセージは日本語で「何をしたか」を書く
- テーブル変更は必ず `backend/supabase/migrations/` にマイグレーションとして追加する
- スプリントの作業内容は `docs/sprints/S{n}.md` に記録する
- 不明点・設計の未決事項（`docs/design.md` §11）に関わる判断は、勝手に決めずに確認する
