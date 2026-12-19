# HANDOFF
- 版本：第一階段原型（2026-12-19），Godot 4.3+，主場景 main.tscn
- 結構：data/feel.gd（手感參數）、data/moves.gd（招式資料）、data/poses.gd（骨架/姿勢/繪製）、
  scripts/player.gd（狀態機）、scripts/dummy.gd、scripts/fx.gd、scripts/main.gd（場地/停頓/命中/除錯）
- 新增招式：poses.gd 加姿勢 → moves.gd 加一筆 → 需要接招就在 feel.gd 的 CANCEL 加時間窗
- 測試：godot --headless --path . -s tests/run_tests.gd；截圖：xvfb-run godot --path . -s tests/shots.gd
- 已知問題：木樁擊飛旋轉時 hurtbox 仍為直立矩形；尚未在實體鍵盤上試玩
- 下一步：試玩調手感 → 加 AI 對手（可沿用 Moves 資料與 check_hit 的 targets）
