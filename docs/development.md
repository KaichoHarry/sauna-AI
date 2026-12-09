# 開発環境ガイド

## 1. 環境の種類

| 環境 | アプリの起動 | 接続先 Supabase | 読み込まれる env |
|---|---|---|---|
| ローカル開発 | `npx expo start` | ローカル（`supabase start`、Docker上） | `mobile/.env.development`（＋ `.env.development.local`） |
| 本番（配布） | `eas update` | クラウドの Supabase プロジェクト | `mobile/.env.production` |

Expo CLI はコマンドによって読み込む env ファイルを自動で切り替える（`expo start` は development、`expo export`／`eas update` は production）。

## 2. env ファイルの置き場所

```
sauna-AI/
├── mobile/
│   ├── .env.development.example   # ← Git管理（ひな形）
│   ├── .env.development           # ローカル用（Git管理外）
│   ├── .env.development.local     # 実機テスト用の上書き：MacのIPなど（Git管理外）
│   ├── .env.production.example    # ← Git管理（ひな形）
│   └── .env.production            # 本番用（Git管理外）
└── backend/supabase/
    ├── functions/.env.example     # ← Git管理（ひな形）
    ├── functions/.env             # Edge Functions のローカル用シークレット（Git管理外）
    ├── .env.production.example    # ← Git管理（ひな形）
    └── .env.production            # Edge Functions の本番シークレット（Git管理外）
```

初回は `*.example` をコピーして値を入れる。

```
cp mobile/.env.development.example mobile/.env.development
cp mobile/.env.production.example  mobile/.env.production
```

**注意**：`EXPO_PUBLIC_` で始まる値はアプリに平文で埋め込まれる。anon key は公開前提のキーなので可。service_role キーなどの秘密は絶対に mobile 側に書かない。

## 3. スマホ画面の確認方法（Mac）

| 方法 | 準備 | Supabase URL の書き方 | 向いている用途 |
|---|---|---|---|
| iOSシミュレーター | Xcode をインストール | `http://127.0.0.1:54321` | 普段の画面確認 |
| Androidエミュレーター | Android Studio をインストール | `http://10.0.2.2:54321` | Android の見た目確認 |
| 実機（Expo Go） | スマホに Expo Go、Mac と同じWi-Fi | `http://<MacのIP>:54321` を `.env.development.local` に | 操作感・位置情報の確認 |

起動後、ターミナルで `i`（iOS）／`a`（Android）を押すか、実機は表示されたQRコードを Expo Go で読み取る。

## 4. ローカルの Supabase

Supabase CLI はグローバルに入れず、`npx supabase …` で実行する（下のコマンドの `supabase` は `npx supabase` と読み替える）。
`supabase start` は Docker イメージをいくつも取得するため、ディスクに数GBの空きが必要。

```
cd backend
supabase start      # Docker（OrbStack など）が必要
supabase status     # URL と anon key を表示 → mobile/.env.development に書く
supabase db reset   # migrations と seed.sql を適用し直す
supabase functions serve   # Edge Functions をローカルで起動
```

## 5. 本番への反映

```
cd backend && supabase db push                     # テーブル定義を本番に反映
supabase functions deploy recommend-facilities recommend-plan
supabase secrets set --env-file supabase/.env.production
cd ../mobile && eas update --branch production    # アプリの更新を配信（.env.production を使用）
```
