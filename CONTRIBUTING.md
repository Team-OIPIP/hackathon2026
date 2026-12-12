# Contributing Guide

`Team-OIPIP/hackathon2026` での開発ルールとコントリビュート手順をまとめています。

## 基本方針

- **`main` ブランチへの直接 push は禁止** です。
- すべての変更は **作業用ブランチを作成 → Pull Request（PR）作成 → レビュー承認 → マージ** の流れで行います。
- 現在のデフォルトレビュアーはリポジトリオーナー（`@C4N4242`）です（`.github/CODEOWNERS` により PR 作成時に自動で割り当てられます）。
- **1 PR = 1 機能 / 1 修正** を目安に、レビューしやすい小さな粒度で PR を出してください。

## Prefix ルール（PR タイトル・コミットメッセージ）

PR タイトル（および可能な限りコミットメッセージ）には、以下の Prefix（Conventional Commits 形式）を付けてください。
Squash and merge 時に **PR タイトルがそのまま `main` のコミットメッセージ** になります。

| Prefix | 用途 | 例 |
| --- | --- | --- |
| `feat:` | 新機能の追加 | `feat: ユーザーログイン機能を追加` |
| `fix:` | バグ修正 | `fix: 投稿保存時のバリデーションエラーを修正` |
| `docs:` | ドキュメントのみの変更 | `docs: README にセットアップ手順を追記` |
| `refactor:` | 挙動を変えないコード改善 | `refactor: 投稿コントローラの共通処理を整理` |
| `style:` | フォーマットや見た目の調整（ロジック変更なし） | `style: ヘッダーの余白を調整` |
| `test:` | テストの追加・修正 | `test: User モデルのバリデーションテストを追加` |
| `chore:` | 設定変更・Gem 更新・ビルド周りなど | `chore: devcontainer の設定を更新` |

## 開発フロー

基本は **GitHub Codespaces（ブラウザ上の VS Code）** の利用を推奨しています。コマンドを使わずに画面操作だけで完結する手順（方法 A）と、ターミナル / SSH 経由で操作する手順（方法 B）のどちらを使っても構いません。

ブランチ名の目安: `feat/<内容>`, `fix/<内容>`, `docs/<内容>`, `chore/<内容>`

### 方法 A: GitHub Codespaces の画面操作だけで進める（コマンド不要・推奨）

1. **Codespace を開く**
   - GitHub のリポジトリページで緑色の **`<> Code`** → **`Codespaces`** タブ → **`Create codespace on main`** をクリックします（すでに作成済みの Codespace があればそれを開きます）。
2. **最新の `main` に合わせる**
   - 画面左下のブランチ名が `main` 以外になっている場合は、ブランチ名をクリックして `main` に切り替えます。
   - 左下の `main` の横にある **同期アイコン（`↻` / Sync Changes）** をクリックして最新を取り込みます。
3. **作業用ブランチを作成する**
   - 画面左下の **`main`** をクリックします。
   - 上部に出るメニューから **`+ Create new branch...`** を選びます。
   - ブランチ名（例: `feat/add-header`）を入力して `Enter` を押します。
   - 画面左下の表示が新しいブランチ名に変わったことを確認してください。
4. **変更を実装して保存・動作確認する**
   - コードを編集・保存し、動作確認を行います。
5. **コミットして GitHub に Push する**
   - 画面左側の **ソース管理アイコン（分岐マーク / Source Control）** を開きます。
   - 変更されたファイルにカーソルを合わせて **`+`（変更をステージ / Stage Changes）** を押します（すべてまとめてステージする場合は「変更（Changes）」見出しの `+` を押します）。
   - 上部の入力欄にコミットメッセージ（例: `feat: ヘッダーを追加`）を入力し、**「コミット（Commit）」** をクリックします。
   - 続けて表示される **「ブランチの発行（Publish Branch）」**（同じブランチで2回目以降は **「変更の同期（Sync Changes）」**）をクリックすると GitHub に push されます。
6. **Pull Request（PR）を作成する**
   - ブラウザで GitHub のリポジトリページを開くと、上部に黄色いバナーで **`Compare & pull request`** ボタンが表示されるのでクリックします（表示されない場合は `Pull requests` タブ → `New pull request` から `base: main` ← `compare: 自分のブランチ` を選択）。
   - PR タイトルに Prefix（`feat:` など）を付け、自動で入るテンプレートに沿って本文を記入し、**`Create pull request`** をクリックします。
7. **Approve 後にマージする**
   - レビュアー（`@C4N4242`）の Approve を得た後、**`Squash and merge`** でマージします（GitHub 上の作業ブランチは自動削除されます）。
   - 次の作業を始めるときは、手順 2 に戻って `main` へ切り替え＆同期してから新しいブランチを切ってください。

### 方法 B: コマンドライン（ターミナル / SSH 経由）で進める

1. 最新の `main` を取得する
   ```bash
   git checkout main
   git pull origin main
   ```
2. 作業用ブランチを作成する
   ```bash
   git checkout -b feat/your-feature-name
   ```
3. 変更を実装し、ローカルまたは Codespace 上で動作確認を行う
4. 変更をコミットして push する
   ```bash
   git add <files>
   git commit -m "feat: 変更内容の要約"
   git push -u origin feat/your-feature-name
   ```
5. `main` をベースブランチにして Pull Request を作成する（GitHub 画面または `gh pr create`）
   - PR テンプレート（`.github/PULL_REQUEST_TEMPLATE.md`）に沿って記入する
   - PR タイトルに上記の Prefix を付ける
6. レビュアー（`@C4N4242`）の Approve を得た後、**Squash and merge** でマージする
   - マージ後、作業ブランチは GitHub 側で自動削除されます

## マージ方式

- **`Squash and merge` に統一** しています（Merge commit / Rebase merge は無効化済み）。
- マージ完了後、マージ済みブランチは自動で削除されます。

## Rails 開発時の注意（コンフリクト・環境ズレ防止）

- **DB マイグレーション & `db/schema.rb`**:
  - `db/migrate/*` を追加したら `bin/rails db:migrate` を実行し、更新された `db/schema.rb` もセットでコミットしてください。
  - `db/schema.rb` が他 PR とコンフリクトした場合は手動で無理に直さず、`main` を取り込んだ上で `bin/rails db:migrate` を再実行して生成し直してください。
- **Gem の追加・更新**:
  - `Gemfile` と `Gemfile.lock` は必ずセットでコミットし、他メンバーが `bundle install` を忘れないよう PR 本文に明記してください。
- **秘密情報・環境変数の管理**:
  - API キー、`config/master.key`、`config/credentials/*.key`、`.env` などの秘密情報は **絶対にコミットしないでください**（`.gitignore` で除外済み）。
  - 新しい環境変数を追加した場合は、ダミー値を入れた `.env.example` のみをコミットし、PR 本文に記載してください。
- **フォーマット・改行コード**:
  - `.editorconfig` と `.gitattributes` で **UTF-8 / LF / スペース2** に統一しています。エディタの EditorConfig サポートを有効にしてください。
- **開発環境**:
  - Ruby バージョン等の環境ズレを防ぐため、GitHub Codespaces（`.devcontainer/`）の利用を推奨します。ローカル開発時はリポジトリの `.ruby-version`（アプリ作成後に設置）に合わせてください。
