---
marp: true
theme: gaia
paginate: true
size: 16:9
style: |
  section {
    background: #f8fafc;
    color: #0f172a;
    font-family: "Noto Sans JP", "Hiragino Kaku Gothic ProN", "Yu Gothic", sans-serif;
    padding: 48px 60px;
    font-size: 26px;
    line-height: 1.5;
  }
  section.lead {
    background: linear-gradient(135deg, #0f172a 0%, #1e3a5f 100%) !important;
    color: #f8fafc !important;
    text-align: left;
    justify-content: center;
  }
  section.lead h1 {
    font-size: 52px;
    color: #38bdf8;
    border-bottom: 3px solid #38bdf8;
    margin-bottom: 20px;
  }
  section.lead h2 {
    font-size: 28px;
    color: #f1f5f9;
    font-weight: normal;
  }
  section.lead h3,
  section.lead strong,
  section.lead li,
  section.lead p {
    color: #f8fafc;
  }
  section.lead code {
    background: rgba(255, 255, 255, 0.14);
    color: #e0f2fe;
  }
  h1 {
    color: #0369a1;
    font-size: 38px;
    border-bottom: 3px solid #38bdf8;
    padding-bottom: 8px;
    margin-bottom: 24px;
  }
  h2 {
    color: #1e293b;
    font-size: 28px;
  }
  table {
    width: 100%;
    font-size: 22px;
  }
  th {
    background-color: #e0f2fe;
    color: #0c4a6e;
  }
  .columns {
    display: grid;
    grid-template-columns: 1fr 1fr;
    gap: 32px;
    align-items: start;
  }
  .demo-grid {
    display: grid;
    grid-template-columns: 470px 1fr;
    gap: 28px;
    align-items: center;
  }
  .demo-grid img {
    border-radius: 8px;
    border: 1px solid #cbd5e1;
    box-shadow: 0 2px 8px rgba(0, 0, 0, 0.12);
  }
  .card {
    background: #ffffff;
    border: 1px solid #cbd5e1;
    border-left: 6px solid #0284c7;
    border-radius: 8px;
    padding: 18px 22px;
    margin-bottom: 16px;
  }
  .muted {
    color: #64748b;
    font-size: 20px;
  }
---

<!-- _class: lead -->
<!-- _paginate: false -->

# 車なし往復到達マップ（仮）
## ある地点から目標時間内に「行って・滞在して・帰れる」<br>範囲と施設を可視化する Rails アプリ

**Team-OIPIP**（Organic Ignorance -Power is power.-）
松江高専 ハッカソン 成果発表会（持ち時間：15分）

---

# 本日の発表内容（目安：15分）

1. **グループ名・自己紹介**（約 2 分）
2. **アプリの説明・ライブデモ**（約 6 分）
3. **検証（方法・結果）・評価と改修**（約 4 分）
4. **個人の感想・チーム開発の振り返り**（約 3 分）

---

# 1. グループ名・メンバー自己紹介

**グループ名：Team-OIPIP（Organic Ignorance -Power is power.-）**

| メンバー（氏名 / GitHub） | 主な担当 | ひとこと |
|---|---|---|
| 三國 祐太郎（`@C4N4242`） | リーダー / 環境構築 / DB 設計 (#5) / 到達計算 API (#7) / #6 統合 | 設計と環境づくりから往復到達計算まで、松江で車なしでも動ける土台を作りました！ |
| 平木 天麻（`@hiraten-34`） | Rails 初期セットアップ (#4) / 松江データ取り込み (#6) | 松江にどんな施設があるかをカテゴリ別に取り込みました |
| 吾郷 惟月（`@ago-izuki`） | 地図 UI・検索フォーム (#8) / 施設カテゴリの重み付け・暮らしやすさスコア (#9) | 地図をクリックするだけで、車なしで届く暮らしが見えてきます！ |

---

# 2. 背景：なぜこのアプリを作ったか

<div class="columns">
<div class="card">

### 地方都市での「車なし生活」の悩み
- 「バスで行けるか」は乗換案内で調べられる
- しかし **「滞在したあと、ちゃんと帰ってこられるか」** は一目で分かりにくい
- 結果として「車がないと行動範囲が分からない・狭い」と感じやすい

</div>
<div class="card">

### 目指したもの
- **Ruby の聖地・松江市** をモデルケースに、公共交通と徒歩だけで行ける範囲を見える化
- 単なる片道到達圏ではなく **「行って・滞在して・帰れる範囲」** と **周辺施設数** を地図に表示
- **全国どこでも拡張できる汎用基盤** として設計

</div>
</div>

---

# 2. アプリの概要と主な機能

- **条件指定**: 地域・起点（地図クリック等）・出発時刻・目標移動時間・滞在時間・移動モード（徒歩 / 徒歩＋公共交通）
- **往復可能範囲の可視化**: 目標時間内に着けて、滞在後に起点へ戻れる停留所と徒歩圏を地図上に表示
- **施設（POI）の自動集計**: 到達可能な範囲内の施設をカテゴリ別（医療・スーパー・コンビニ・商業・観光・娯楽・飲食）に集計・一覧表示
- **オープンデータ活用**:
  - 時刻表：松江市営バス・一畑バス 共同 **GTFS-JP**
  - 施設：**OpenStreetMap**（Overpass API）
  - 背景地図：**地理院タイル**（淡色地図）

---

# 2. ライブデモ（実演：約 3〜4 分）

<div class="demo-grid">
<div class="card">

### デモシナリオ
1. **松江駅**起点（12時・30分・滞在60分）
2. **徒歩のみ vs バス＋徒歩**を比較
3. **昼 vs 夜**の終バス制約を確認
4. **カテゴリ・重み付け**でスコア確認

</div>
<div>

![w:640](images/demo-isochrone.png)

</div>
</div>

---

# 2. システム構成・技術スタック

| レイヤー | 採用技術 | 採用理由 |
|---|---|---|
| **フレームワーク** | Ruby on Rails 8.1（Ruby 3.4） | 講義で学んだ構成を活かし、DB・API・UI を一体開発 |
| **データベース** | SQLite3（ActiveRecord） | Codespaces で全員が即起動でき、ハッカソン速度を最大化 |
| **地図 UI** | Leaflet + 地理院タイル | 軽量でオープンデータとの相性が良い |
| **データ基盤** | `regions` / `stops` / `trips` / `stop_times` / `pois` | `Region` 単位の汎用設計で全国へそのまま拡張可能 |
| **開発環境** | GitHub Codespaces（`.devcontainer/`） | メンバー間の環境ズレをゼロに |

---

# 2. 技術的な工夫：往復到達計算（CSA）

**Connection Scan Algorithm（CSA）** を前向き・後ろ向きの 2 方向で適用し、滞在時間込みの往復判定を高速に算出しています。

1. **時刻の整数秒化**: GTFS の `25:10:00` のような 24 時超えも含め、0:00 からの経過秒数で統一
2. **往路（前向き CSA）**: 出発時刻 `t0` から目標移動時間以内に各停留所へ着ける **最早到着時刻** を算出
3. **復路（後ろ向き CSA）**: 起点へ徒歩帰宅できる停留所から逆算し、起点へ戻れる **最終出発時刻** を算出
4. **往復可能判定**:
   - `往路到着時刻 <= t0 + 目標移動時間` **かつ** `往路到着時刻 + 滞在時間 <= 復路最終出発時刻`

---

# 3. 検証（方法）

- **自動テスト（Minitest）**
  - モデル（制約・関連）の単体テスト
  - 往路は着けるが滞在後に帰れない便が除外されるかの検証
  - API 正常系（200）/ 異常系（400・404）のリクエストテスト
- **CI（GitHub Actions）**
  - PR ごとに `RuboCop` ＋ `bin/rails test` を自動実行
- **実データ検証（松江市）**
  - 松江市営バス・一畑バス GTFS-JP と OSM 施設データを取り込み、実測の応答時間・到達結果を確認

---

# 3. 検証（結果）

<div class="demo-grid">
<div class="card">

### 検証結果（実測値）
- **自動テスト**: `bin/rails test` 全件パス
- **松江市データ**:
  - 停留所 `1,054` / 便 `1,058` / 施設 `1,352`
- **到達可能施設**: `650`〜`799` 件
- **API 応答時間**: 約 `2.0` 秒

</div>
<div>

![w:640](images/demo-tourism.png)

</div>
</div>

---

# 3. 評価（アプリの改修）と今後の展望

### 開発中に見つかった課題と改修
- **環境・CI の安定化**: Dev Container の apt 署名エラー解消、CI の Ruby 3.4 対応
- **実データ取り込みの安定化**: Overpass API の 502 対策として複数ミラー自動フォールバックを追加
- **結合時の仕様統一**: PR レビューで実 API 接続へ統一し、カテゴリ 7 種や入力バグを解消

### 今後の展望
- **他地域への展開**: 全国の GTFS-JP データを `Region` として追加
- **精度・機能拡張**: 道路網・坂道勾配補正、自転車モード、2地点比較、ユーザー口コミ機能

---

# 4. 個人の感想（1/3）：三國 祐太郎（`@C4N4242`）

<div class="card">

### 工夫した点
- ブランチ保護・PR テンプレート・設計書（`docs/design.md` / `docs/logic.md`）を先に共有し、DB・データ・API・UI を並列で進められる開発基盤を整えた

### 苦労した点 / 感想
- 並列開発で起きたスキーマ競合やカテゴリ名のズレ、Overpass API の 502 エラーを PR レビューと引き継ぎで乗り越えた
- チーム全員の成果が松江の実データで一つに繋がったときの達成感が大きかった

</div>

---

# 4. 個人の感想（2/3）：平木 天麻（`@hiraten-34`）

<div class="card">

### 工夫した点
- 複数タグに当てはまる施設は優先度順にカテゴリを割り当てるようにした

### 苦労した点 / 感想
- ファイル名などのズレを修正していくのが大変だった
- 繋がりの強い作業を分担するときは、共有するものがないかなどを予め相談してから取り組む方がスムーズに出来ると感じた

</div>

---

# 4. 個人の感想（3/3）：吾郷 惟月（`@ago-izuki`）

<div class="card">

### 工夫した点
- 地図 UI・検索フォーム（#8）で、起点・条件・結果がひと目でつながる画面を目指した
- 施設カテゴリの重み付けと暮らしやすさスコア（#9）では、人によって違う「暮らしやすさ」を操作しながら実感できるようにした

### 苦労した点 / 感想
- 条件によって到達範囲や施設数が大きく変わるため、結果の見せ方に悩んだ
- チームで分担した計算・データ・UI がつながって動いたとき、車なしでも届く暮らしを具体的にイメージできて印象的だった

</div>

---

<!-- _class: lead -->

# まとめ・出典

### ご清聴ありがとうございました！（質疑応答）

<br>

**利用オープンデータ・出典**
- 時刻表データ：松江市交通局・一畑バス オープンデータ（GTFS-JP）
- 施設データ：© OpenStreetMap contributors（ODbL）
- 背景地図：出典 国土地理院（地理院タイル 淡色地図）

**リポジトリ**: `https://github.com/Team-OIPIP/hackathon2026`
