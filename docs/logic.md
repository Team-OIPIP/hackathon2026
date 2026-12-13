# 往復到達範囲・施設集計ロジック仕様（Issue #7）

指定された起点・出発時刻・目標移動時間・滞在時間から、**「車を使わずに目標時間内に行って、滞在して、起点へ帰ってこれる範囲」** と **「その範囲内にある施設のカテゴリ別件数」** を算出するためのアルゴリズム仕様書です。

Rails のサービス層（`app/services/`）として新規実装する前提で設計しています。

---

## 1. 入力パラメータと基本定数

### 入力
- `region`: 対象地域（`Region`）
- `origin`: 起点の緯度経度 `(lat, lng)`
- `t0`: 出発時刻（当日 `0:00` からの経過秒数。例: `10:00` → `36000`）
- `budget_sec`: 片道の目標移動時間の上限（秒。デフォルト `30分 = 1800秒`）
- `stay_sec`: 目的地での滞在時間（秒。デフォルト `60分 = 3600秒`）
- `mode`: 移動モード（`"walk"` / `"transit"`）
- `service_type`: 運行ダイヤ区分（`"weekday"` / `"holiday"` 等）

### デフォルト定数（MVP）
| 定数名 | 値 | 意味 |
|---|---|---|
| `WALK_SPEED_M_PER_MIN` | `80.0` | 平坦な徒歩速度（m/分、約 4.8 km/h） |
| `DETOUR_FACTOR` | `1.3` | 直線距離から実歩行距離への迂回係数（MVP 用） |
| `TRANSFER_WALK_MAX_SEC` | `600` | 乗り換え・停留所↔目的地間の徒歩上限（10分） |
| `HOME_WALK_MAX_SEC` | `900` | 起点まで徒歩のみで帰宅可能とみなす上限（15分） |
| `MIN_TRANSFER_BUFFER_SEC` | `60` | バス・鉄道乗り換え時の最低バッファ時間（1分） |

---

## 2. 時刻と距離の扱い

### 時刻の正規化
- GTFS の時刻（`HH:MM:SS`）には `25:10:00` のような 24 時超えの表記が含まれるため、すべて **当日 0:00 からの整数秒** に変換して保持・計算します。
  - 例: `08:30:00` → `30600`、`24:15:00` → `87300`

### 徒歩時間の算出（MVP）
2地点 `(lat1, lng1)` と `(lat2, lng2)` の徒歩時間は、MVP では Haversine 距離 `d`（m）を使って次式で求めます。

```text
walk_sec(A, B) = (haversine_m(A, B) * DETOUR_FACTOR) / (WALK_SPEED_M_PER_MIN / 60.0)
```

> **将来拡張**: 道路ネットワーク（OSM）と標高データを取り込む場合は、この関数を道路網上の最短経路時間（Tobler の式による勾配補正つき）に差し替えられるようインターフェースを分離します。

---

## 3. 公共交通の到達計算（Connection Scan Algorithm: CSA）

時刻表テーブル（`trips`, `stop_times`）から、対象地域・対象ダイヤの隣接する停車ペアを **区間（Connection）** として展開します。

```text
Connection = (trip_id, dep_stop_id, arr_stop_id, dep_sec, arr_sec)
```

### 3.1 往路（前向き CSA：各停留所への最早到着時刻）

出発時刻 `t0` に起点を出たとき、各停留所 `s` に最も早く着ける時刻 `earliest[s]` を求めます。

1. **初期化**:
   - 全停留所について `earliest[s] = +∞`、`in_trip[trip_id] = false` とする。
   - 起点から徒歩 `budget_sec` 以内の各停留所 `s` に対し、`earliest[s] = t0 + walk_sec(origin, s)` を設定する。
2. **区間スキャン**（`dep_sec` 昇順、同一時刻は `arr_sec` 昇順）:
   - `dep_sec > t0 + budget_sec` になったら以降の区間は予算超過のため打ち切る。
   - 次のいずれかを満たせばこの便に乗車可能：
     - `in_trip[c.trip_id] == true`（すでに同じ便に乗車中）
     - `earliest[c.dep_stop_id] + MIN_TRANSFER_BUFFER_SEC <= c.dep_sec`（乗り換え可能）
   - 乗車可能なら `in_trip[c.trip_id] = true` とし、`c.arr_sec < earliest[c.arr_stop_id]` のとき：
     - `earliest[c.arr_stop_id] = c.arr_sec` に更新する。
     - さらに、`c.arr_stop_id` から徒歩 `TRANSFER_WALK_MAX_SEC` 以内の近隣停留所 `u` に対し、`c.arr_sec + walk_sec(c.arr_stop_id, u) < earliest[u]` なら `earliest[u]` を緩和（徒歩乗り換え）する。

### 3.2 復路（後ろ向き CSA：起点へ戻れる最終出発時刻）

各停留所 `s` から、起点へ戻れる **最も遅い出発時刻 `latest[s]`** を逆向きに求めます。

1. **初期化**:
   - 全停留所について `latest[s] = -∞`、`return_trip[trip_id] = false` とする。
   - 起点へ徒歩 `HOME_WALK_MAX_SEC` 以内で帰れる各停留所 `s` に対し、`latest[s] = +∞`（最終便を気にせず歩いて帰れる）とマークし、同時に「起点近くの降車停留所集合 `home_stops`」として保持する。
2. **区間スキャン**（`arr_sec` 降順）:
   - 各区間 `c` について、次のいずれかを満たせば「この便に乗れば起点へ帰れる」と判定：
     - `return_trip[c.trip_id] == true`（同じ便の後ろの区間から起点へ帰れる）
     - `c.arr_stop_id` が `home_stops` に含まれる（ここで降りて起点へ歩いて帰れる）
     - `c.arr_sec + MIN_TRANSFER_BUFFER_SEC <= latest[c.arr_stop_id]`（降りたあと別の帰り便に乗り継げる）
   - 帰れる場合、`return_trip[c.trip_id] = true` とし、`c.dep_sec > latest[c.dep_stop_id]` なら：
     - `latest[c.dep_stop_id] = c.dep_sec` に更新する。
     - さらに、`c.dep_stop_id` へ徒歩 `TRANSFER_WALK_MAX_SEC` 以内で来られる近隣停留所 `u` に対し、`c.dep_sec - walk_sec(u, c.dep_stop_id) > latest[u]` なら `latest[u]` を緩和する。

> **補足（帰り所要時間の上限を入れたい場合）**: 復路も「片道 `budget_sec` 以内で帰れること」を厳密に課す場合は、滞在終了時刻 `t_return = earliest[s] + stay_sec` ごとに前向き CSA で起点への帰着時刻をチェックするか、MVP では「終バス・終電までに起点へ帰れるか（最終出発時刻 `latest[s]`）」を指標として表示します。

---

## 4. 往復可能範囲と施設（POI）の集計

### 4.1 各地点・施設 `p` の到達判定

施設 `p` について、往路の最早到着時刻 `arr(p)` と、復路の最終出発時刻 `ret(p)` を求めます。

- **徒歩のみ（`mode == "walk"`）**:
  - `arr(p) = t0 + walk_sec(origin, p)`
  - `walk_sec(origin, p) <= HOME_WALK_MAX_SEC` なら `ret(p) = +∞`、そうでなければ `-∞`（または徒歩圏内なら往復可）
- **徒歩＋公共交通（`mode == "transit"`）**:
  - `arr(p) = min(t0 + walk_sec(origin, p), min_{s} { earliest[s] + walk_sec(s, p) | walk_sec(s, p) <= TRANSFER_WALK_MAX_SEC })`
  - `ret(p)`: 起点から `HOME_WALK_MAX_SEC` 以内なら `+∞`、そうでなければ `max_{s} { latest[s] - walk_sec(p, s) | walk_sec(p, s) <= TRANSFER_WALK_MAX_SEC }`

### 4.2 往復可能条件

次の2条件をともに満たす施設 `p` を **往復可能** と判定します。

1. **行きが目標時間内**: `arr(p) <= t0 + budget_sec`
2. **滞在後に帰れる**: `arr(p) + stay_sec <= ret(p)`

### 4.3 停留所の徒歩圏半径と集計結果

- 地図描画用の `reachable_stops` には、往路・復路の両条件を満たす停留所を抽出し、残り徒歩可能時間から `walk_radius_m` を算出して返却します。
  ```text
  remaining_sec = min(TRANSFER_WALK_MAX_SEC, (t0 + budget_sec) - earliest[s])
  walk_radius_m = remaining_sec * (WALK_SPEED_M_PER_MIN / 60.0) / DETOUR_FACTOR
  ```
- 往復可能と判定された `pois` は重複を排除し、`category` ごとに件数を集計して `poi_summary` を生成します。

---

## 5. Rails サービス層での構成イメージ

`docs/design.md` の API 仕様に合わせ、以下のように責務を分割して実装します（`#4`・`#5` マージ後に作成）。

- `app/services/reach/walk_calculator.rb`: Haversine 距離と徒歩時間計算
- `app/services/reach/timetable_loader.rb`: 地域・ダイヤ単位の区間リスト（Connection）構築・キャッシュ
- `app/services/reach/csa_solver.rb`: 前向き CSA（最早到着）と後ろ向き CSA（最終帰着）
- `app/services/reach/query_service.rb`: 入力パラメータを受け取り、`reachable_stops`・`poi_summary`・`pois` を組み立てて返すファサード

---

## 6. 将来拡張（MVP 後）

- **カテゴリ重み付けスコア**: ユーザー設定の重み `w_c` による総合スコア `Σ (w_c * count_c)` の算出
- **自転車モード**: 平坦速度 `250 m/分` での到達範囲比較
- **道路網・標高勾配補正**: OSM 道路グラフと標高データを用いた実歩行時間への高度化
