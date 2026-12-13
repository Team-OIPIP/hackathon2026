# オープンデータ入手先・ライセンス調査（Issue #6）

全国対応の汎用基盤としつつ、初期重点対象である **松江市** で利用するオープンデータの入手先・フォーマット・ライセンス・クレジット表記をまとめています。

---

## 1. 公共交通時刻表（GTFS-JP）

### 松江市交通局（市営バス）・一畑バス 共同フィード
- **配布ページ**: https://matsue-bus.jp/opendata
- **確認済み最新ファイル（2026-12-13 時点）**:
  - `https://matsuekk.rgr.jp/wp-content/uploads/2026/10/GTFS1101-2.zip`
  - 2026年11月1日改正データ（有効期間: 2026年11月1日〜2027年1月31日 / GTFS-JP 第3版）
- **特徴**:
  - 松江市交通局と一畑バスの2社データが1つの Zip に混在しており、`agency_id` で運行事業者を区別可能。
  - アカウント登録なしで Zip を直接ダウンロードできるため、MVP の Rake タスク取り込みに最適。
  - リアルタイムデータ（GTFS-RT）は公共交通オープンデータセンター（https://www.odpt.org/）で提供されている（要登録・MVP では静的 GTFS-JP のみ使用）。
- **ライセンス / 免責事項**:
  - 公式サイトのオープンデータとして自由利用可能（正確性保証なし・利用による損害は事業者免責）。
- **アプリ内クレジット表記（推奨）**:
  - `出典：松江市交通局・一畑バス オープンデータ（GTFS-JP）`

### 拡張候補（余裕があれば追加）
- **松江市コミュニティバス**: CC BY 4.0（松江市・プロジェクトゆうあい整備データ）
- **鉄道（一畑電車・JR 山陰本線等）**: オープンデータの公開状況を確認のうえ、必要に応じて追加

---

## 2. 施設データ（OpenStreetMap / Overpass API）

- **取得元**: Overpass API（`https://overpass-api.de/api/interpreter`）
- **対象範囲（bbox 目安: `[南, 西, 北, 東]`）**:
  - 松江市中心部〜周辺: `[35.38, 132.92, 35.53, 133.16]`
  - （出雲市エリアまで広げる場合: `[35.33, 132.66, 35.50, 133.12]`）
- **ライセンス**: **ODbL（Open Database License）**
- **アプリ内クレジット表記（必須）**:
  - `© OpenStreetMap contributors`（https://www.openstreetmap.org/copyright へのリンク付き）
- **運用上の注意**:
  - 公開 Overpass サーバーへの負荷を避けるため、ユーザーリクエスト毎には呼ばず **Rake タスクでバッチ取得して DB（`pois`）へ保存** する。
  - 取得した生データファイルはリポジトリにコミットしない。

### 施設カテゴリと OSM タグ対応案
複数カテゴリに該当する場合は上から優先して割り当てます。

| `category` | 表示名 | 対応する OSM タグ |
|---|---|---|
| `medical` | 医療 | `amenity` = `hospital`, `clinic`, `doctors`, `dentist`, `pharmacy` |
| `supermarket` | スーパー | `shop` = `supermarket` |
| `commercial` | 商業施設 | `shop` = `mall`, `department_store` |
| `convenience` | コンビニ | `shop` = `convenience` |
| `tourism` | 観光・公園 | `tourism` = `attraction`, `museum`, `viewpoint` / `leisure` = `park` |
| `entertainment` | 娯楽 | `amenity` = `cinema`, `karaoke_box`, `theatre`, `nightclub` / `leisure` = `amusement_arcade`, `bowling_alley` |
| `food` | 飲食・カフェ | `amenity` = `restaurant`, `cafe`, `fast_food`, `food_court`, `pub`, `bar`, `ice_cream` |

---

## 3. 背景地図（地理院タイル）

- **タイル URL（淡色地図）**: `https://cyberjapandata.gsi.go.jp/xyz/pale/{z}/{x}/{y}.png`
- **ライセンス**: 国土地理院コンテンツ利用規約
- **アプリ内クレジット表記（必須）**:
  - 地図表示中は常時見える位置に `出典：地理院タイル（淡色地図）`（https://maps.gsi.go.jp/development/ichiran.html へのリンク）を表示し、到達範囲・施設データを重ねる旨を記載する。

---

## 4. アプリ画面での統合クレジット表記例（Issue #8 向け）

Leaflet / MapLibre の attribution 欄に以下を表示すれば全データソースの要件を満たせます：

```text
背景地図: 地理院タイル（淡色地図） / 施設データ: © OpenStreetMap contributors (ODbL) / 時刻表: 松江市交通局・一畑バス GTFS-JP
```
