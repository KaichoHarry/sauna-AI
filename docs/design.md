# 全体設計書（ドラフト v0.1）

- プロジェクト：sauna-AI
- 作成日：2026-12-09（Sprint 1）
- 前提：[要件定義書 v0.2](./requirements.md)

---

## 1. 設計方針

1. **MVPは「記録が回る」ことを最優先**。提案はルールベースで始め、集まったデータでAIに置き換える。
2. **AIの推論はサーバー側（Supabase Edge Functions）に置く**。アプリを再配布せずにモデルを更新できるようにするため。
3. **学習はPython（`ml/`）でオフライン実行し、学習結果（係数など）だけをデータベースに置く**。推論は線形モデル中心にし、TypeScriptで計算できる形にする。
4. **位置情報は必要最小限だけ保存する**。チェックイン時の現在地はその場の計算にだけ使い、保存するのは「場所の種類」と距離。

## 2. システム構成

```mermaid
flowchart LR
  subgraph Phone["スマホ（iPhone / Android）"]
    App["Expoアプリ<br/>expo-router / expo-location"]
  end
  subgraph Supabase
    Auth["Auth<br/>匿名ログイン"]
    DB[("Postgres + PostGIS<br/>RLSで本人のデータのみ")]
    Fn["Edge Function<br/>recommend"]
  end
  subgraph Dev["開発者のPC（南口）"]
    Train["ml/src<br/>学習スクリプト（Python）"]
    Import["scripts/import_osm<br/>施設データ取り込み"]
  end
  OSM["OpenStreetMap<br/>Overpass API"]
  EAS["EAS Update"]

  App -- "記録の保存・取得" --> DB
  App -- "ログイン" --> Auth
  App -- "提案の依頼" --> Fn
  Fn -- "施設・モデル係数を参照" --> DB
  Train -- "セッションデータを取得 / 係数を保存" --> DB
  OSM --> Import --> DB
  EAS -- "アプリ更新を配信" --> App
```

## 3. 技術スタック

| 区分 | 採用技術 | 理由 |
|---|---|---|
| アプリ | Expo（React Native, TypeScript）、expo-router | iPhone/Android共通。Expo Goで配布できる |
| 位置情報 | expo-location | Expo Goで利用可能 |
| 認証 | Supabase Auth（匿名ログイン） | 登録なしで使い始められ、後でメール等に引き継げる |
| データベース | Supabase Postgres ＋ PostGIS | 施設の距離検索を地理空間クエリで行うため |
| 推論API | Supabase Edge Functions（TypeScript） | アプリを更新せずに提案ロジックを差し替えられる |
| 学習 | Python（pandas, scikit-learn） | 回帰モデル・バンディットの実装と評価 |
| 配布 | Expo Go ＋ EAS Update → TestFlight／APK → 各ストア | 要件定義書 §7 |

## 4. 画面設計

### 4.1 画面一覧

| # | 画面 | 主な内容 | 対応機能 | 実装時期 |
|---|---|---|---|---|
| S01 | 同意 | 利用目的（位置・体調の扱い）、医療的助言ではない旨 | 非機能 | MVP |
| S02 | プロフィール登録 | 年代・性別・職業、サウナ経験、好み | F01 | MVP |
| S03 | 場所の登録 | 自宅・活動拠点（地図でピン、複数可） | F01 | MVP |
| S04 | 生活パターン・移動手段 | 働き方（日勤／夜勤あり／シフト／学生／その他）、通う曜日・時間帯、移動手段 | F01 | MVP |
| S05 | ホーム | 「サウナに行く」ボタン、直近の記録 | — | MVP |
| S06 | チェックイン | 推定した利用シーンの確認・修正、疲労の1タップ申告 | F02 | MVP |
| S07 | 提案 | 施設の候補（距離・営業状況・特徴）、選んだ施設での入り方 | F03・F04 | MVP |
| S08 | セッション | サウナ／水風呂／休憩のタイマー、セットの繰り返し、上限警告 | F05・F08 | MVP |
| S09 | 振り返り | ととのい度、満足度、不調チェック、メモ | F06 | MVP |
| S10 | 履歴 | セッション一覧、ととのい度の推移 | F07 | S2〜 |
| S11 | 設定 | プロフィール・場所の編集、データ削除 | — | S2〜 |

### 4.2 画面遷移

```mermaid
flowchart TD
  S01[同意] --> S02[プロフィール] --> S03[場所の登録] --> S04[生活パターン・移動手段] --> S05
  S05[ホーム] -->|サウナに行く| S06[チェックイン]
  S06 --> S07[提案]
  S07 -->|施設を選んで開始| S08[セッション]
  S08 -->|終了| S09[振り返り]
  S09 --> S05
  S05 --> S10[履歴]
  S05 --> S11[設定]
```

## 5. データ設計

全テーブルに `user_id`（Supabase Auth のユーザーID）を持たせ、RLSで本人の行のみ読み書きできるようにする（`facilities` は全員読み取りのみ）。

```mermaid
erDiagram
  profiles ||--o{ places : has
  profiles ||--o{ checkins : makes
  checkins ||--o{ recommendations : gets
  checkins ||--o| sessions : leads_to
  facilities ||--o{ recommendations : suggested
  facilities ||--o{ sessions : visited
  sessions ||--o{ session_sets : contains
  sessions ||--o| reviews : has
```

### 5.1 テーブル定義

**profiles**（利用者の属性）
| 列 | 型 | 説明 |
|---|---|---|
| user_id | uuid PK | Auth のユーザーID |
| age_group | text | 10代／20代／…／60代以上 |
| gender | text | 任意 |
| occupation | text | 学生／会社員／医療・介護／その他 |
| work_style | text | 日勤／夜勤あり／シフト／学生／その他 |
| schedule | jsonb | 通う曜日と時間帯（選択式の結果） |
| transport | text | 車／電車／徒歩／自転車 |
| sauna_experience | text | 初めて／たまに／よく行く |
| preferences | jsonb | 高温・低温の好み、水風呂の得意不得意 |
| consented_at | timestamptz | 同意日時 |

**places**（登録地点）
| 列 | 型 | 説明 |
|---|---|---|
| id | uuid PK | |
| user_id | uuid | |
| kind | text | home／base（活動拠点） |
| label | text | 「会社」「大学」など |
| location | geography(Point) | 緯度経度 |

**facilities**（施設。全員で共有）
| 列 | 型 | 説明 |
|---|---|---|
| id | uuid PK | |
| name, address | text | |
| prefecture | text | 対象：新潟・富山・石川・福井・山梨・長野・岐阜・静岡・愛知 |
| location | geography(Point) | |
| opening_hours | text | OSM形式の営業時間 |
| price_yen | int | |
| sauna_temp_c, water_temp_c | numeric | 未確認ならnull |
| has_outdoor_rest, has_parking | boolean | |
| source | text | osm／manual |
| osm_id | text | OSM由来の場合 |
| verified_at | date | メンバーが確認した日 |

**checkins**（提案を求めた時点の状況）
| 列 | 型 | 説明 |
|---|---|---|
| id | uuid PK | |
| user_id | uuid | |
| created_at | timestamptz | |
| time_band | text | 早朝／午前／午後／夕方／夜／深夜 |
| is_holiday | boolean | 祝日を含む |
| scene_estimated | text | 推定した利用シーン |
| scene | text | ユーザーが確定した利用シーン |
| location_type | text | base_near／home_near／other |
| dist_home_km, dist_base_km | numeric | 現在地からの距離（生の座標は保存しない） |
| fatigue_body, fatigue_mind, sleepiness | int | 1〜5 |

**recommendations**（提示した提案）
| 列 | 型 | 説明 |
|---|---|---|
| id | uuid PK | |
| checkin_id | uuid | |
| facility_id | uuid | |
| rank | int | 表示順位 |
| plan | jsonb | セット数と各時間 |
| model_version | text | rule-v1／reg-v1／bandit-v1 など |
| score | numeric | 予測値など |
| chosen | boolean | ユーザーが選んだか |

**sessions / session_sets / reviews**（記録と結果）
| テーブル | 主な列 |
|---|---|
| sessions | id, user_id, checkin_id, facility_id, started_at, ended_at, followed_plan（提案どおりか） |
| session_sets | session_id, set_no, sauna_sec, water_sec, rest_sec, sauna_temp_c, water_temp_c |
| reviews | session_id, totonoi（1〜5）, satisfaction（1〜5）, discomfort（のぼせ・めまい等の配列）, memo |

**model_params**（学習結果）
| 列 | 型 | 説明 |
|---|---|---|
| version | text PK | 例：reg-v1 |
| kind | text | regression／bandit |
| params | jsonb | 係数、特徴量の並び、正規化の値など |
| created_at | timestamptz | |
| active | boolean | 推論で使うバージョン |

## 6. 提案ロジック

### 6.1 処理の流れ（Edge Function `recommend`）

```mermaid
sequenceDiagram
  participant A as アプリ
  participant F as recommend
  participant D as DB
  A->>A: 現在地取得・利用シーン推定・疲労申告
  A->>F: 現在地, 利用シーン, 疲労, 時刻
  F->>D: プロフィール・登録地点・有効なモデルを取得
  F->>D: 候補施設を検索（距離・営業時間）
  F->>F: 施設のスコア計算 → 上位5件
  F->>F: 各施設での入り方を決定（安全上限で丸める）
  F->>D: checkins / recommendations を保存
  F-->>A: 施設候補と入り方
```

### 6.2 利用シーンの推定（ルール）

| 条件（上から順に判定） | 推定する利用シーン |
|---|---|
| 休日（土日祝）で、生活パターン上その曜日に通っていない | 休日 |
| 夜勤ありで、早朝〜午前、かつ活動拠点付近 | 夜勤明け |
| 平日の通う日で、通う時間帯の終了前に活動拠点付近 | 半休 |
| 平日の通う日で、通う時間帯の終了後 | 活動後 |
| 上記以外 | その他 |

推定結果はチェックイン画面で必ず表示し、ユーザーが確定する。確定値（`scene`）を学習に使い、推定値（`scene_estimated`）は推定ルールの精度確認に使う。

### 6.3 施設の候補抽出

1. 到着予定時刻（移動手段ごとの平均速度で概算）に営業している施設
2. 現在地の種類に応じた範囲
   - **帰り道沿い**（活動拠点付近・外出先から）：寄り道の距離 ＝ d(現在地→施設) ＋ d(施設→自宅) − d(現在地→自宅) が、移動手段ごとの上限以内
   - **周辺**（自宅付近など）：現在地からの距離が移動手段ごとの上限以内
3. 車の場合は駐車場ありを優先（不明の施設は除外せず減点）

移動手段ごとの上限（仮）：車 10km、電車 5km（駅からの距離は考慮しない簡易版）、自転車 3km、徒歩 1.5km

### 6.4 施設のスコア

```
score = w1·(距離の近さ) + w2·(好みとの一致：室温・水温・外気浴)
      + w3·(過去のととのい度：同じ施設での平均) + w4·(情報の確からしさ：確認済みか)
```
MVPは重みを手で決める。Phase 2以降は、過去に選ばれた施設・ととのい度の高かった施設から重みを学習する。

### 6.5 入り方の決定

**Phase 1（ルールベース・MVP）**

| 条件 | セット数 | サウナ | 水風呂 | 休憩 |
|---|---|---|---|---|
| 基本 | 3 | 8分 | 1分 | 7分 |
| 初めて | 2 | 6分 | 30秒 | 7分 |
| 体の疲れ4以上、または夜勤明け | 2 | 6分 | 45秒 | 10分 |
| 頭の疲れ4以上 | 3 | 8分 | 1分 | 10分 |
| 休日・半休（時間に余裕） | 3〜4 | 10分 | 1分 | 10分 |
| 前回不調の記録あり | 基本より1段階控えめ | | | |

**安全上限（仮・要確認）**：サウナ1回12分、水風呂1回2分、最大4セット。どのPhaseでもこの上限で丸める。

**Phase 2（回帰）**
- 目的変数：ととのい度
- 特徴量：年代、サウナ経験、利用シーン、時間帯、休日か、疲労3項目、施設の室温・水温、入り方（セット数・各時間）
- モデル：リッジ回帰（データが少ないため正則化つきの線形モデル）
- 推論：入り方の候補（約20通り）それぞれの予測ととのい度を計算し、最大のものを提案

**Phase 3（文脈付きバンディット）**
- 方式：LinUCB（線形モデル＋不確かさのボーナス）
- 行動：入り方の候補、報酬：ととのい度
- 「よさそうなもの」だけでなく「まだ試していないもの」も一定の割合で提案し、学習を進める
- 事前知識：Phase 1 のルールに近い入り方に初期の高評価を与え、データが少ない時期の極端な提案を防ぐ

### 6.6 学習の流れ
1. `ml/src/export.py`：Supabase からセッション・振り返りを取得し、`ml/data/` に保存（Git管理外）
2. `ml/src/train_regression.py` ／ `train_bandit.py`：学習・評価（MAE、交差検証）
3. 評価が前のバージョンより良ければ `model_params` に保存し、`active` を切り替える
4. 毎スプリントの開発時（週1回）に実行

## 7. API

データの保存・取得は、アプリから Supabase クライアントで直接行う（RLSで保護）。サーバー処理は次のみ。

| 名前 | 種別 | 入力 | 出力 |
|---|---|---|---|
| `recommend` | Edge Function（POST） | lat, lng, scene, scene_estimated, fatigue_body, fatigue_mind, sleepiness, time | checkin_id, 施設候補（最大5件）と各入り方 |

## 8. セキュリティ・プライバシー

- 全テーブルでRLSを有効化。`facilities` と `model_params` は全員読み取りのみ、書き込みは管理者のみ
- チェックイン時の現在地は `recommend` 内の計算にのみ使い、保存しない（種類と距離のみ保存）
- 登録地点（自宅・活動拠点）の座標は保存するが、本人のみ参照可能
- 設定画面から本人のデータを全削除できるようにする
- APIキーは `.env` で管理し、Git に含めない（`.env.example` のみ管理）
- 施設データにOpenStreetMapを使う場合、アプリ内に出典（© OpenStreetMap contributors）を表示

## 9. リポジトリ構成

```
sauna-AI/
├── docs/
│   ├── requirements.md
│   ├── design.md
│   ├── sprints/            # S1.md, S2.md …（スプリントごとの記録）
│   └── feedback/           # テスト・フィードバックの記録
├── mobile/                 # Expoアプリ
│   ├── app/                #   画面（expo-router のファイルベースルーティング）
│   │   ├── (onboarding)/   #     S01〜S04
│   │   ├── index.tsx       #     S05 ホーム
│   │   ├── checkin.tsx     #     S06
│   │   ├── recommend.tsx   #     S07
│   │   ├── session.tsx     #     S08
│   │   └── review.tsx      #     S09
│   ├── components/
│   ├── lib/                #   supabaseクライアント、利用シーン推定など
│   └── app.json
├── backend/
│   └── supabase/
│       ├── migrations/     #   テーブル定義・RLS
│       ├── functions/
│       │   └── recommend/  #   提案API
│       └── seed.sql
├── ml/
│   ├── data/               #   Git管理外
│   ├── notebooks/
│   └── src/                #   export.py / train_regression.py / train_bandit.py
└── scripts/
    └── import_osm/         #   OSMから施設を取り込むスクリプト
```

## 10. スプリントごとの実装範囲

| スプリント | 実装する範囲 | モデル |
|---|---|---|
| S1（12/9） | S01〜S09、テーブル・RLS、`recommend`（ルール）、愛知の施設の取り込み | rule-v1 |
| S2（12/16） | 初期登録をメンバーで実施、授業後のサウナで実地テスト、フィードバックで画面を修正 | rule-v1 |
| S3（12/23〜冬休み） | 履歴画面、データ出力・回帰モデルの試作、岐阜・静岡の施設 | rule-v1 → reg-v1 |
| S4（1/6） | 回帰モデルでの提案、心拍連携の検討（TestFlight配布） | reg-v1 |
| S5〜S6 | バンディット導入、残りの中部の県の施設、発表用の評価 | bandit-v1 |
| S7（1/27） | 合同発表会 | — |

## 11. 未決事項

- [ ] 安全上限の値（現在は仮の値）
- [ ] 移動手段ごとの距離上限の値
- [ ] アプリの利用状況を特徴量に含めるか
- [ ] 施設スコアの初期の重み
