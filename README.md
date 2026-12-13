# hackathon2026（Team-OIPIP）

車を使わずに **「ある地点から目標の時間内に行って、滞在して、帰ってこれる範囲」** と、その範囲内に **どんな施設がどれだけあるか** を地図上で可視化する Ruby on Rails 製マップアプリケーションです。

OpenStreetMap（OSM）および公共交通の時刻表オープンデータ（GTFS-JP 等）を活用し、**全国どの地域にも拡張できる汎用基盤**として設計しつつ、Ruby の聖地であり松江高専の地元でもある **松江市** を重点対象エリアとして作り込みます。

## プロジェクトのコンセプト

- **「行って帰ってこれる」を可視化**: 単なる片道の到達圏ではなく、出発時刻・移動時間・滞在時間を考慮し、帰りの便も含めて無理なく往復できる範囲を表示します。
- **周辺施設の見える化**: 到達可能な範囲内にある店舗・公共施設・観光スポットなどをカテゴリ別に集計・表示します。
- **全国対応の汎用設計 × 松江市重点**: 地域単位（`Region`）でデータを取り込める構成にしつつ、まずは松江市の公共交通（バス・鉄道）と施設データで実用的なデモを目指します。

## 主な機能（MVP 予定）

- 起点（駅・バス停・任意地点）と条件（出発時刻、目標移動時間、滞在時間など）の指定
- 徒歩・公共交通で往復可能な範囲の地図表示
- 範囲内にある施設のカテゴリ別集計・一覧表示
- 地域データの管理・切り替え基盤（初期対象: 松江市）

## 技術スタック（予定）

- **Backend / Web**: Ruby on Rails（Ruby 3.4）
- **Map / Frontend**: OpenStreetMap / 地理院タイル + Leaflet または MapLibre GL JS
- **Open Data**: GTFS-JP（時刻表オープンデータ）、OpenStreetMap（施設・道路データ）
- **Dev Environment**: GitHub Codespaces（`.devcontainer/`）

## 開発環境の立ち上げ（GitHub Codespaces 推奨）

1. GitHub リポジトリページの **`<> Code`** → **`Codespaces`** タブ → **`Create codespace on main`** をクリックします。
2. コンテナ起動後、自動的に Ruby 3.4 / Bundler / GitHub CLI が利用可能な環境が立ち上がります。

## コントリビュート方法

`main` ブランチへの直接 push は禁止しています。開発手順（Codespaces の GUI 操作手順・ブランチ命名・PR ルール・Rails 開発時の注意点）は [CONTRIBUTING.md](CONTRIBUTING.md) を参照してください。

## アプリ起動方法

`bin/rails server`で起動

## ライセンス

[MIT License](LICENSE)
