# Contributing Guide

`Team-OIPIP/hackathon2026` での開発ルールとコントリビュート手順をまとめています。

## 基本方針

- **`main` ブランチへの直接 push は禁止** です。
- すべての変更は **作業用ブランチを作成 → Pull Request（PR）作成 → レビュー承認 → マージ** の流れで行います。
- 現在のデフォルトレビュアーはリポジトリオーナー（`@C4N4242`）です（`.github/CODEOWNERS` により PR 作成時に自動で割り当てられます）。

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
   ブランチ名の目安:
   - `feat/<内容>`: 新機能追加
   - `fix/<内容>`: バグ修正
   - `docs/<内容>`: ドキュメント修正
   - `chore/<内容>`: 設定変更・依存更新など
3. 変更を実装し、ローカルまたは Codespace 上で動作確認を行う
4. 変更をコミットして push する
   ```bash
   git push -u origin feat/your-feature-name
   ```
5. `main` をベースブランチにして Pull Request を作成する
   - 変更内容・動作確認した内容を簡潔に記載する
6. レビュアー（`@C4N4242`）の Approve を得た後、マージする
   - マージ済みの作業ブランチは削除する

## 開発環境（Codespaces / Rails）

- このリポジトリは GitHub Codespaces（`.devcontainer/`）に対応しています。
- 秘密情報（API キー、`config/master.key`、`.env` など）は絶対にコミットしないでください。
