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
    color: #cbd5e1;
    font-weight: 400;
  }
  section h2 {
    color: #0f4c81;
    border-bottom: 2px solid #38bdf8;
    padding-bottom: 8px;
  }
  section table {
    font-size: 22px;
  }
  section code {
    background: #e2e8f0;
    padding: 2px 6px;
    border-radius: 4px;
  }
  .small { font-size: 20px; color: #475569; }
---

<!-- _class: lead -->

# 車なしで届く暮らしを、地図で見える化する

## Matsue Reach Map（仮）

Team OIPIP / Matsue Kosen ハッカソン 2026
Ruby on Rails × OpenStreetMap × GTFS-JP

---

## 自己紹介

| メンバー | 担当 | ひとこと |
| --- | --- | --- |
| `@C4N4242` | 到達圏計算・データ取り込み (#7) | TODO: ひとこと |
| `@ago-izuki`（吾郷惟月） | 地図 UI・検索フォーム (#8) / 施設カテゴリの重み付け・暮らしやすさスコア (#9) | 地図をクリックするだけで、車なしで届く暮らしが見えてきます！ |
| `@hiraten-34` | 認証・検索履歴 (#10) | TODO: ひとこと |

---

## 課題：車がないと、暮らしの範囲が分からない

- 松江市は車社会。免許がない学生・高齢者・移住検討者にとって、
  「バスと徒歩でどこまで行って帰ってこれるか」は直感的に分からない
- 時刻表 PDF や路線図だけでは、**往復 + 滞在**まで含めた判断ができない
- 住む場所・通う場所を選ぶとき、周辺施設（買い物・病院・学校…）への
  アクセスの良し悪しを比較する手段がない

> 「この家から、放課後に買い物してバスで帰れる？」に答えられるツールがほしい

---

## 提案：Matsue Reach Map

起点と条件（出発時刻・移動時間・滞在時間）を指定すると、

1. **徒歩 + 公共交通で往復可能な範囲**を地図上に表示
2. 範囲内の**施設をカテゴリ別に集計・一覧表示**（店舗・公共施設・観光など）
3. 施設カテゴリの**重み付けカスタマイズ**で「暮らしやすさスコア」を算出

<!-- TODO: デモ画面のスクリーンショットを貼る（docs/slides/images/ に配置） -->

---

## デモ

（実演：松江駅を起点に検索 → 到達圏と施設一覧 → 重み付け変更でスコア変化）

- 起点を地図クリックで指定
- 条件を変えると到達圏・施設数がリアルタイムに変化
- ログインすると検索履歴を保存・再利用できる

---

## 技術構成

| レイヤ | 技術 |
| --- | --- |
| Backend / Web | Ruby on Rails 8（Ruby 3.4） |
| Map / Frontend | Leaflet + OpenStreetMap / 地理院タイル、Turbo / Stimulus |
| データ | GTFS-JP（時刻表）、OpenStreetMap（施設・道路） |
| DB | PostgreSQL |
| 開発環境 | GitHub Codespaces（Dev Container） |

- 地域単位（Region）でデータを取り込む汎用設計 → 全国展開可能
- まずは松江市のバス・鉄道データで実用的なデモを構築

---

## 工夫・苦労した点

- **到達圏計算**：時刻表ベースの経路探索を Rails 内で実装。
  「行って・滞在して・帰る」往復条件を満たす停留所集合を効率よく求める
- **データ取り込み**：GTFS-JP / OSM の形式差異を吸収し、Region 単位で再取り込み可能に
- **UI**：地図クリック起点指定と条件変更の即時反映で、試行錯誤しやすい操作感に

### 検証結果（実測値）

- 自動テスト：`bin/rails test` 全件グリーン（CI で常時検証）
- 取り込みデータ規模（松江市）:
  - 停留所数（stops）：1054件 / 便数（trips）：1058便 / 施設数（pois）：1352件
- 松江駅を起点とした到達可能施設：650件
- 検索 API 応答時間：約2.0秒

> TODO: 到達圏表示のスクリーンショット（松江駅起点の例）をここに貼ると説得力が増す

---

## 個人の感想・学び

- `@C4N4242`
  - 工夫した点：TODO
  - 苦労した点 / 感想：TODO
- `@ago-izuki`（吾郷惟月）
  - 工夫した点：地図 UI・検索フォーム（#8）で、起点・条件・結果がひと目でつながる画面を目指した。施設カテゴリの重み付けと暮らしやすさスコア（#9）では、人によって違う「暮らしやすさ」を操作しながら実感できるようにした
  - 苦労した点 / 感想：条件によって到達範囲や施設数が大きく変わるため、結果の見せ方に悩んだ。チームで分担した計算・データ・UI がつながって動いたとき、車なしでも届く暮らしを具体的にイメージできて印象的だった
- `@hiraten-34`
  - 工夫した点：TODO
  - 苦労した点 / 感想：TODO

---

## 今後の展望

- 2 地点の「車なし暮らしやすさ」比較・ランキング表示
- ユーザー投稿（スポット口コミ・坂のきつさ等の注意点）
- 自転車（シェアサイクル）モード・坂道勾配補正
- 松江市以外の地域データ取り込み（全国対応）

---

<!-- _class: lead -->

# ありがとうございました

## 質問・フィードバックをお待ちしています

Team OIPIP / Matsue Kosen ハッカソン 2026

<span class="small">リポジトリ: https://github.com/Team-OIPIP/hackathon2026</span>
