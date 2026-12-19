# 成果発表会スライド（Marp）

成果発表会（持ち時間 15 分・質疑応答含まず）のプレゼン資料を [presentation.md](presentation.md) で管理しています。

## プレビュー方法（Codespaces / VS Code）

`.devcontainer/devcontainer.json` に **Marp for VS Code** 拡張（`marp-team.marp-vscode`）を設定しています。
`docs/slides/presentation.md` を開いて右上のプレビューアイコン（または `Ctrl+Shift+V` / `Cmd+Shift+V`）でスライドを確認しながら編集できます。

## HTML / PDF / PowerPoint（PPTX）への書き出し

Node.js 環境があれば `npx` で書き出せます（ビルド成果物はリポジトリにコミットしないでください）。

```bash
# HTML 出力（ブラウザ投影用）
npx @marp-team/marp-cli --allow-local-files docs/slides/presentation.md -o tmp/presentation.html

# PDF 出力（オフライン保険・配布用）
npx @marp-team/marp-cli --allow-local-files docs/slides/presentation.md --pdf -o tmp/presentation.pdf

# PowerPoint 出力（PPTX が必要な場合）
npx @marp-team/marp-cli --allow-local-files docs/slides/presentation.md --pptx -o tmp/presentation.pptx
```
