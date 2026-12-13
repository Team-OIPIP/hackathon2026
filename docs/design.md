# 設計書（MVP: DB スキーマ & API 仕様）

`Team-OIPIP/hackathon2026` の MVP における DB 設計（Issue #5）と、到達計算〜地図 UI 間の API 仕様（Issue #7 / #8）をまとめたドキュメントです。

- **基本方針**: 全国対応できる汎用スキーマ（`Region` 単位でデータ管理）とし、初期データ・デモは **松江市** を重点対象とします。
- **実装順序**: Issue #4（Rails 初期セットアップ）のマージ後に、この設計をもとに #5（マイグレーション・モデル）を本実装します。

---

## 1. DB スキーマ設計（Issue #5）

MVP では SQLite + ActiveRecord でシンプルかつ高速に扱える構成にします。

### `regions`（地域マスタ）
| カラム名 | 型 | 制約 / 備考 |
|---|---|---|
| `id` | integer | PK |
| `code` | string | NOT NULL, UNIQUE（例: `"matsue"`） |
| `name` | string | NOT NULL（例: `"松江市"`） |
| `center_lat` | float | NOT NULL（初期表示の中心緯度） |
| `center_lng` | float | NOT NULL（初期表示の中心経度） |
| `default_zoom` | integer | NOT NULL, default: `13` |
| `created_at` / `updated_at` | datetime | timestamps |

### `stops`（駅・バス停）
| カラム名 | 型 | 制約 / 備考 |
|---|---|---|
| `id` | integer | PK |
| `region_id` | integer | FK (`regions.id`), NOT NULL, INDEX |
| `gtfs_stop_id` | string | NOT NULL（`[region_id, gtfs_stop_id]` で UNIQUE） |
| `name` | string | NOT NULL（例: `"松江駅"`） |
| `lat` | float | NOT NULL |
| `lng` | float | NOT NULL |
| `transport_type` | string | NOT NULL, default: `"bus"`（`"bus"` / `"rail"`） |
| `created_at` / `updated_at` | datetime | timestamps |

### `trips`（運行便）
| カラム名 | 型 | 制約 / 備考 |
|---|---|---|
| `id` | integer | PK |
| `region_id` | integer | FK (`regions.id`), NOT NULL, INDEX |
| `gtfs_trip_id` | string | NOT NULL（`[region_id, gtfs_trip_id]` で UNIQUE） |
| `route_name` | string | 路線名（例: `"南北循環線"`） |
| `service_type` | string | NOT NULL, default: `"weekday"`（`"weekday"` / `"holiday"` 等） |
| `created_at` / `updated_at` | datetime | timestamps |

### `stop_times`（発着時刻）
| カラム名 | 型 | 制約 / 備考 |
|---|---|---|
| `id` | integer | PK |
| `trip_id` | integer | FK (`trips.id`), NOT NULL, INDEX |
| `stop_id` | integer | FK (`stops.id`), NOT NULL, INDEX |
| `stop_sequence` | integer | NOT NULL（停車順） |
| `arrival_sec` | integer | NOT NULL（0:00 からの経過秒数。24時超にも対応可） |
| `departure_sec` | integer | NOT NULL（0:00 からの経過秒数） |

> **メモ**: 時刻を `0:00` からの整数秒（例: `10:30:00` → `37800`）で保持することで、SQLite でも乗り継ぎ判定・範囲検索がシンプルかつ高速になります。

### `pois`（施設 / Point of Interest）
| カラム名 | 型 | 制約 / 備考 |
|---|---|---|
| `id` | integer | PK |
| `region_id` | integer | FK (`regions.id`), NOT NULL, INDEX |
| `osm_id` | string | NOT NULL（`[region_id, osm_id]` で UNIQUE） |
| `name` | string | NOT NULL |
| `category` | string | NOT NULL, INDEX（`supermarket`, `convenience`, `hospital`, `cafe`, `restaurant`, `tourism`, `park`, `public` 等） |
| `lat` | float | NOT NULL |
| `lng` | float | NOT NULL |
| `created_at` / `updated_at` | datetime | timestamps |

---

## 2. 往復到達計算の割り切り方針（MVP / Issue #7）

- **徒歩時間**: まずは2点間の直線距離（Haversine）に迂回係数 `1.3` を掛け、歩行速度 `80 m/分` で算出する。
- **往復判定**:
  1. 指定した `departure_time` に起点を出発し、`max_travel_minutes` 以内に到達できる停留所（および徒歩圏）を求める。
  2. 到達した各地点で `stay_minutes` 滞在したあとに、同じ条件（または終電・終バスまで）で起点へ戻れるかを判定し、戻れる最終出発時刻（`latest_return_time`）を算出する。
  3. 往復可能な停留所の徒歩圏内にある `pois` を重複排除して抽出し、カテゴリ別に集計する。
- 余裕が出たら、道路網ベースの徒歩時間・勾配補正・自転車モードを拡張として追加する。

---

## 3. API 仕様（Issue #7 ↔ Issue #8）

地図 UI（Issue #8）は以下の JSON 形式を前提に、ダミーデータで先行開発できます。

### `GET /api/regions`
登録済みの地域一覧を返します。

```json
{
  "regions": [
    {
      "code": "matsue",
      "name": "松江市",
      "center_lat": 35.4681,
      "center_lng": 133.0484,
      "default_zoom": 13
    }
  ]
}
```

### `GET /api/reach`
指定条件で車を使わずに往復できる範囲と周辺施設を返します。

#### クエリパラメータ
| パラメータ | 型 | 必須 | 例 / デフォルト | 説明 |
|---|---|---|---|---|
| `region` | string | 任意 | `"matsue"` | 地域コード |
| `lat` | float | 必須 | `35.4641` | 起点の緯度 |
| `lng` | float | 必須 | `133.0636` | 起点の経度 |
| `departure_time` | string | 任意 | `"10:00"` | 出発時刻（`HH:MM`） |
| `max_travel_minutes` | integer | 任意 | `30` | 片道の目標移動時間（分） |
| `stay_minutes` | integer | 任意 | `60` | 目的地での滞在時間（分） |
| `mode` | string | 任意 | `"transit"` | `"walk"`（徒歩のみ） / `"transit"`（徒歩＋公共交通） |

#### レスポンス例（`200 OK`）
```json
{
  "region": "matsue",
  "query": {
    "lat": 35.4641,
    "lng": 133.0636,
    "departure_time": "10:00",
    "max_travel_minutes": 30,
    "stay_minutes": 60,
    "mode": "transit"
  },
  "origin": {
    "lat": 35.4641,
    "lng": 133.0636,
    "nearest_stop_name": "松江駅"
  },
  "reachable_stops": [
    {
      "id": 1,
      "name": "松江駅",
      "lat": 35.4641,
      "lng": 133.0636,
      "transport_type": "bus",
      "outbound_minutes": 0,
      "latest_return_time": "21:30",
      "walk_radius_m": 600
    },
    {
      "id": 2,
      "name": "県庁前",
      "lat": 35.4723,
      "lng": 133.0505,
      "transport_type": "bus",
      "outbound_minutes": 11,
      "latest_return_time": "20:45",
      "walk_radius_m": 450
    }
  ],
  "poi_summary": {
    "supermarket": 5,
    "convenience": 8,
    "hospital": 3,
    "cafe": 12,
    "tourism": 4
  },
  "pois": [
    {
      "id": 101,
      "name": "松江城",
      "category": "tourism",
      "lat": 35.4751,
      "lng": 133.0507,
      "nearest_stop_name": "県庁前"
    }
  ]
}
```
