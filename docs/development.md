# 開発環境ガイド

## 1. 環境の種類

| 環境 | アプリの起動 | 接続先 Supabase | 読み込まれる env |
|---|---|---|---|
| ローカル開発 | `npx expo start` | ローカル（`supabase start`、Docker上） | `mobile/.env.development`（＋ `.env.development.local`） |
| 配布（メンバーのスマホ） | `eas build`／`eas update` | クラウドの Supabase プロジェクト | **EAS の環境変数**（`preview`／`production`、§6.1） |

`expo start` は `mobile/.env.development` を自動で読み込む。`eas build`／`eas update --environment …` は、Git 管理外の `.env.*` ではなく EAS に登録した環境変数を使う。`mobile/.env.production` は、手元で `expo export` してクラウドにつながるか確かめたいときだけ使う。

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

すべて人間が実行する（CLAUDE.md）。初回の準備は §6.1 を参照。

```
cd backend
npx supabase db push --remote                                   # テーブル定義・RLS をクラウドに反映（--remote がないとローカルに送られる）
npx supabase functions deploy recommend-facilities recommend-plan
npx supabase secrets set --env-file supabase/.env.production    # Edge Functions のシークレット

cd ../mobile
npx eas-cli@latest update --channel preview --environment preview --message "変更内容"
#   アプリの更新を配信する。EAS の環境変数（preview）の値が入る（§6.1 の 3）
#   授業期間のメンバー配布は preview チャンネル。ストア公開後は production を使う
```

## 6. メンバーのスマホへの配布（授業期間）

授業期間はストアに出さず、メンバーのスマホで動かすことを目標にする（Apple Developer Program には入らない）。

| 端末 | 方法 | 費用・条件 |
|---|---|---|
| Android | EAS Build で APK を作り、ダウンロードリンクを配る（`preview` プロファイル） | 無料。メンバーは「提供元不明のアプリ」を許可して入れる |
| iPhone | Expo Go で、EAS Update で配信した版を開く | 無料。App Store の Expo Go は最新の SDK しか動かないので、Expo の新しい SDK が出たら追従が必要 |

アプリの識別子：`com.kaichoharry.saunaai`（iOS の bundleIdentifier・Android の package。あとから変えない）

### 6.1 初回だけ行う準備（人間が行う）

1. **クラウドの Supabase プロジェクト**を作る（リージョンは Tokyo）。
   - `backend/` で `npx supabase login` → `npx supabase link --project-ref xxxxxxxxxxxxxxxxxxxx`
     （xxxx… はダッシュボードの URL `…/project/` の後ろの英字20文字。`<` `>` は付けない）
   - `npx supabase db push --remote` でテーブル定義と RLS を反映する
     - **`--remote` を付けないと、ローカルの DB に送られる**（Supabase CLI v3 の既定）
     - 出力の1行目が `Target: project sauna-ai (…)` になっていることを確かめてから `Y` を押す
   - プロジェクト作成時の「Data access」は3つともオン（Data API・新しいテーブルへの API 権限の付与・新しいテーブルでの RLS の有効化）
   - Authentication → Sign In / Providers で **Anonymous sign-ins を有効**にする
   - 施設データは seed ではなく、取り込みスクリプトで入れる（seed.sql はローカル専用）
2. **Expo のアカウント**でログインし、プロジェクトを作る。
   - `cd mobile && npx eas-cli@latest login`
   - `npx eas-cli@latest init`（`app.json` に projectId が入る → コミットする）
   - `npx eas-cli@latest update:configure`（`runtimeVersion` と `updates.url` が入る → コミットする）
3. **EAS の環境変数**に、クラウドの Supabase の値を登録する（`preview` と `production` の両方）。
   EAS Build は `.env.*`（Git 管理外）を送らないため、ここに登録した値がアプリに入る。
   - `EXPO_PUBLIC_SUPABASE_URL`、`EXPO_PUBLIC_SUPABASE_ANON_KEY`（anon key は公開前提のキー。service_role は登録しない）
   - 例：`npx eas-cli@latest env:create --environment preview --name EXPO_PUBLIC_SUPABASE_URL --value https://<project-ref>.supabase.co --visibility plaintext`

### 6.2 Android：APK を配る

```
cd mobile
npx eas-cli@latest build -p android --profile preview
```

ビルドが終わるとリンクと QR コードが出る。メンバーはスマホでリンクを開き、APK をダウンロードして入れる。
2回目以降、JS だけの変更なら APK を作り直さず `eas update --channel preview` で届けられる（ネイティブの変更・依存の追加をしたときは APK を作り直す）。

### 6.3 iPhone：Expo Go で開く

```
cd mobile
npx eas-cli@latest update --channel preview --environment preview --message "変更内容"
```

メンバーは App Store から Expo Go を入れ、配信した版を開く（expo.dev のプロジェクトの Updates ページに出る QR コードを読み取る）。
**この流れは初回に実際に試して、手順をここに追記する**（Expo Go で開ける条件が公式ドキュメントに詳しく書かれていないため）。

### 6.4 注意
- Expo Go では Expo Go に入っているネイティブモジュールしか使えない。心拍連携（HealthKit）など独自のネイティブコードを入れる段階で、iPhone は TestFlight（有料アカウント）に切り替える
- `eas build`・`eas update` は人間が実行する（CLAUDE.md）
