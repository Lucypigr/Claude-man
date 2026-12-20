# STICKFIGHT｜火柴人 2D 格鬥（Godot 4）

## ▶ 立即遊玩
- **網頁版（電腦/手機皆可）**：https://lucypigr.github.io/Claude-man/ — 手機請橫放；第一次點擊後才會有聲音
- **Windows 版**：到 [Releases](https://github.com/Lucypigr/Claude-man/releases) 下載 `StickFight-vX.Y.Z-windows.zip`，解壓縮後執行 `StickFight.exe`

## 遊戲內容
主選單 → **VERSUS**（選 AI 難度，三戰兩勝，每回合 60 秒）／**STREET**（肉鴿闖關：3 條隨機組合的街、每清一區三選一強化、街尾 Boss 與商店、死亡整局重來；可指定 seed、重新整理後可繼續）／**TRAINING**（木樁訓練場＋除錯面板，以及 Boss 測試房／敵人測試房）／**SETTINGS**（BGM、音效音量、特效高/低、FPS 顯示、全螢幕）。

## 操作說明

| 動作 | 鍵盤 | 手機觸控 |
|---|---|---|
| 移動 | A / D | ◀ ▶ |
| 跳躍 | 空白鍵（或 W） | 跳 |
| 衝刺 | Shift | 衝 |
| 輕攻擊（拳→拳→迴旋踢） | J | 拳 |
| 重攻擊（按住蓄力飛踢） | K | 重 |
| 上挑 | W + J | ▲ + 拳 |
| 追擊（上挑命中後） | 空白鍵 / W | 跳 |
| 空中三連 / 下砸 | 空中 J / 空中 K | 空中 拳 / 重 |
| 衝刺斬 | 衝刺中 J | 衝 → 拳 |
| 必殺技（能量滿） | L | 必 |
| 防禦（正面、地面） | S | 防 |
| 暫停 | Esc / P | 畫面上方 II |
| 判定框 / 除錯面板 / FPS | F1 / F4（訓練場）/ F5 | 訓練場上方 DEV |

**招牌連段**：拳 → 拳 → 上挑（W+J）→ 跳躍追擊 → 空中拳 ×3 → 空中重（下砸）→ 必殺。

## 開發
- Godot 4.3；主場景 `main.tscn`
- 手感參數 `data/feel.gd`；招式資料 `data/moves.gd`；街頭模式關卡與敵人 `data/street.gd`；肉鴿一局結構/商店 `data/run.gd`；強化卡 `data/upgrades.gd`；敵人招式 `data/enemy_moves.gd`；菁英詞綴 `data/elites.gd`；Boss `data/bosses.gd`；執行中可調參數 `data/tune.gd`（訓練場 DEV 面板，可存回 `user://tuning.cfg`）
- 招式數據與平衡報告：[BALANCE.md](BALANCE.md)（`tests/balance_report.gd` 產生）
- 測試：`godot --headless --fixed-fps 60 --path . -s tests/run_tests.gd`；AI 自動對戰：`-s tests/ai_matches.gd`；街頭自動通關：`-s tests/street_bot.gd`；肉鴿多局自動遊玩：`-s tests/run_bot.gd -- 局數`；Boss 自動挑戰：`-s tests/boss_bot.gd -- 次數 [run]`
- 部署：推到 `main` → GitHub Actions 測試並部署網頁版；推送版本 tag（`v1.0.0`）→ 另外建置 Windows 版並上傳到 GitHub Release
- 開發紀錄 `docs/DEVLOG.md`、交接 `docs/HANDOFF.md`

## 素材
音效、BGM、字型來源與授權見 [ASSET_CREDITS.md](ASSET_CREDITS.md)。
