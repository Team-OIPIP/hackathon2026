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

1. 最新の `main` を取得する
   ```bash
   git checkout main
   git pull origin main
   ```
2. 作業用ブランチを作成する
   ```bash
   git checkout -b feat/your-feature-name
   ```
   ブランチ名の目安: `feat/<内容>`, `fix/<内容>`, `docs/<内容>`, `chore/<内容>`
3. 変更を実装し、ローカルまたは Codespace 上で動作確認を行う
4. 変更をコミットして push する
   ```bash
   git push -u origin feat/your-feature-name
   ```
5. `main` をベースブランチにして Pull Request を作成する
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
