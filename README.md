# Claude-man｜火柴人 2D 格鬥（Godot 4）

第一階段原型：火柴人對木樁打連段，重點是動作與打擊感。

## 線上試玩（手機可玩）
https://lucypigr.github.io/Claude-man/ （iPhone 請橫放）
推到 main 後由 GitHub Actions 自動測試並部署（.github/workflows/deploy.yml）。

## 執行
用 Godot 4.3 以上開啟 `project.godot`，按 F5。

## 操作
A/D 移動、W 或空白鍵跳躍、Shift 衝刺、J 輕攻擊（三段連擊）、K 重攻擊（按住蓄力飛踢）、F1 顯示判定框。
M02：W+J 上挑 → 命中後按跳躍追擊 → 空中 J ×3 → 空中 K 下砸；衝刺中按 J 衝刺斬；能量滿按 L 必殺。
手機：畫面上的 ◀ ▶ ▲ 拳 重 跳 衝 必 按鈕，可多指同時按（▲+拳 上挑）。

## 結構
- `data/feel.gd`：所有手感參數（停頓、震動、擊退、連擊時間窗…）
- `data/moves.gd`：招式資料；`data/poses.gd`：骨架與姿勢
- `scripts/`：玩家、木樁、特效、場地
- `tests/run_tests.gd`：`godot --headless --path . -s tests/run_tests.gd`
- `docs/DEVLOG.md`、`docs/HANDOFF.md`：開發日誌與交接
