# sauna-AI

AIによるサウナ「ととのい」最適化アプリ（仮）
授業「地域AIサービス応用」チーム8パチ屋（南口・松岡・大谷・北岩）

## 概要
サウナ・水風呂・休憩の記録と「ととのい度」の自己評価をもとに、
AIが利用者ごとに最適な入り方（時間・セット数）を提案するスマホアプリ。

## 構成
| フォルダ | 内容 |
|---|---|
| `docs/` | 要件定義書・全体設計書・スプリント記録（`sprints/`）・フィードバック（`feedback/`） |
| `mobile/` | Expo（React Native）アプリ。iPhone / Android 共通 |
| `backend/` | データ保存・AI推論のAPI（Supabase 予定） |
| `ml/` | 学習コード（`src/`）・実験（`notebooks/`）・学習データ（`data/`、Git管理外） |

## 配布
- MVP〜授業期間：Expo Go ＋ EAS Update
- 心拍連携以降：TestFlight（iPhone）／APK・Google Play 内部テスト（Android）
- 最終目標：App Store・Google Play で公開

## 開発の進め方
1週間＝1スプリント（毎週水曜の授業日に開始）。
南口が開発、メンバーは学習用データの収集・テスト・フィードバックを担当。
