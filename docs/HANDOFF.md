# HANDOFF
- 版本：M02 招式擴充與空中連段（2026-12-20）；M01 第一階段原型（2026-12-19），Godot 4.3+，主場景 main.tscn
- 結構：data/feel.gd（手感參數）、data/moves.gd（招式資料）、data/poses.gd（骨架/姿勢/繪製）、
  scripts/player.gd（狀態機）、scripts/dummy.gd、scripts/fx.gd、scripts/main.gd（場地/停頓/命中/除錯）
- 新增招式：poses.gd 加姿勢 → moves.gd 加一筆 → 需要接招就在 feel.gd 的 CANCEL 加時間窗
- 測試：godot --headless --path . -s tests/run_tests.gd；截圖：xvfb-run godot --path . -s tests/shots.gd
- 已知問題：木樁擊飛旋轉時 hurtbox 仍為直立矩形；尚未在實體鍵盤上試玩
- 下一步：試玩調手感 → 加 AI 對手（可沿用 Moves 資料與 check_hit 的 targets）
- M02 新增：上挑/追擊/空中三連/下砸/衝刺斬/必殺；能量條；▲、必 觸控鍵
- 加中文字到程式後要重新產生 assets/ui_font.otf（pyftsubset，見 DEVLOG），否則網頁版缺字
- 測試輸入注意：test_input 要在物理幀開始前設定（tests 的 step() 已處理）
- 已知問題（M02）：必殺可在任何招式中途發動（含空中）；木樁旋轉時 hurtbox 仍為直立矩形
