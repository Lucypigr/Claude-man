# HANDOFF
- 版本：M08 敵人擴充、菁英與 Boss（2026-12-20）；M07 街頭肉鴿循環（2026-12-20）；M06 街頭清關模式核心（2026-12-20）；v1.0.0／M05 平衡、手感、效能與發佈（2026-12-20）；M04 場景、UI 與音效（2026-12-20）；M03 AI 對手與 1v1 對戰（2026-12-20）；M02 招式擴充與空中連段（2026-12-20）；M01 第一階段原型（2026-12-19），Godot 4.3+，主場景 main.tscn
- 結構：data/feel.gd（手感參數）、data/moves.gd（招式資料）、data/poses.gd（骨架/姿勢/繪製）、
  scripts/fighter.gd（角色狀態機，M03 前為 player.gd）、scripts/dummy.gd、scripts/fx.gd、scripts/main.gd（場地/停頓/命中/除錯）
- 新增招式：poses.gd 加姿勢 → moves.gd 加一筆 → 需要接招就在 feel.gd 的 CANCEL 加時間窗
- 測試：godot --headless --path . -s tests/run_tests.gd；截圖：xvfb-run godot --path . -s tests/shots.gd
- 已知問題：木樁擊飛旋轉時 hurtbox 仍為直立矩形；尚未在實體鍵盤上試玩
- 下一步：試玩調手感 → 加 AI 對手（可沿用 Moves 資料與 check_hit 的 targets）
- M02 新增：上挑/追擊/空中三連/下砸/衝刺斬/必殺；能量條；▲、必 觸控鍵
- 加中文字到程式後要重新產生 assets/ui_font.otf（pyftsubset，見 DEVLOG），否則網頁版缺字
- 測試輸入注意：test_input 要在物理幀開始前設定（tests 的 step() 已處理）
- 已知問題（M02）：必殺可在任何招式中途發動（含空中）；木樁旋轉時 hurtbox 仍為直立矩形
- M03：fighter.gd + controller（keyboard/ai/scripted）；match.gd 回合流程；main.gd 模式（versus/training）
- AI 參數：data/feel.gd 的 AI；防禦參數：GUARD_*；回合參數：ROUND_*、KO_*
- 測試：godot --headless --fixed-fps 60 --path . -s tests/run_tests.gd；AI 對戰：-s tests/ai_matches.gd（約 1 分鐘）
- 已知問題（M03）：AI 不會空中防禦/對空攔截；必殺可在空中發動；AI 偶爾在對手倒地時走近被起身反擊
- M04：audio.gd（音效/BGM/設定）、background.gd、menus.gd；main.gd 有 screen（menu/game）與 paused；start_mode 預設 menu（測試可設 versus/training 直接進遊戲）
- 新增音效：在 audio.gd 的 SFX 加一筆，檔案放 assets/audio/，並更新 ASSET_CREDITS.md（測試會檢查每個檔案都有列出）
- 揮空 Placeholder 生成方式：帶通濾波白噪音、中心頻率 1.8k→4.4kHz 滑動、sin^1.5 包絡、0.18–0.24 秒（M04 對話中的 Python 腳本）
- 已知問題（M04）：沒有 BGM intro；Web 版 2D MSAA 不支援（只有警告）；KO 閃白強度固定
- M05：平衡數據 BALANCE.md（重新產生：godot --headless --fixed-fps 60 --path . -s tests/balance_report.gd -- 40，約 8 分鐘；
  檔尾「M05 調整紀錄」是手寫的，重新產生前先備份）
- 執行中可調手感：data/tune.gd（訓練場 F4/DEV 面板）；正式預設值仍在 data/feel.gd，滿意後把數值抄回 feel.gd
- 發佈 Windows 版：git tag v1.0.0 && git push origin v1.0.0（或在 GitHub 網頁 Releases 建立 tag）→ Actions 自動上傳 zip
- 已知問題（M05）：普通難度對新手型偏弱（約 25% 勝率）；首次載入 wasm 約 35 MB（gzip 後約 8 MB）
- M06：街頭模式資料 data/street.gd（新增敵人在 ENEMIES、新增關卡在 STAGES；M07 隨機組合可直接用 sections/waves 結構）
- 雜兵 AI：scripts/mob_controller.gd；關卡流程/權杖/互撞：scripts/street.gd；main.gd mode = "street"
- 自動通關測試：godot --headless --fixed-fps 60 --path . -s tests/street_bot.gd -- 6
- 已知問題（M06）：會防衝撞型蓄力的玩家打起來偏簡單（自動玩家最低剩 86–119/150 血）；敵人可能被打到觸控按鍵後方；
  Kenney Future 字型小字的 K 像 H（設定頁 BACK）
- M07：肉鴿資料 data/run.gd（一局結構、逐街難度、金錢、商店）、data/upgrades.gd（強化卡：stats 數值鍵或 fx 招式強化）；
  規則/存檔 scripts/run_state.gd（RunState，可單獨測試）；流程與特效 scripts/run.gd；介面 scripts/run_ui.gd
- 新增強化：data/upgrades.gd 加一筆即可（用既有 stats 鍵或 fx kind）；新增區段：加到 StreetData.STAGES 任一關卡就會進入抽選池
- 肉鴿測試：godot --headless --fixed-fps 60 --path . -s tests/run_bot.gd -- 6（約 1.5 分鐘）；截圖：xvfb-run godot --path . -s tests/shots_m07.gd
- 已知問題（M07）：金錢過剩（自動玩家通關時剩約 $500，商店只有回血/重抽）；自動玩家 6 局 5 勝偏簡單（M08 Boss 後再調）；
  讀檔從該區段開頭重來（區段中途的進度不保存）；尚未在 iPhone 實機試玩
- 下一步：M08 每條街尾加 Boss（plan 已依街分組，可在 street 加 boss 欄位）
- M08：新敵人在 data/street.gd ENEMIES（AI 風格 guard/thrower/fast/heavy 在 scripts/mob_controller.gd 的 _attack_warned）；
  敵人/Boss 招式 data/enemy_moves.gd；菁英詞綴 data/elites.gd（新增詞綴用既有 kind 即可）；Boss data/bosses.gd（招式池、抗擊飛、第二階段）
- Boss 流程在 scripts/street.gd（start_boss、on_boss_phase、_on_boss_ko、投射物、自爆、詞綴）；Boss AI 在 scripts/boss_controller.gd
- 角色新增欄位（fighter.gd，預設值不影響玩家）：telegraph_t、armor_attack/armor_t、kb_scale、launch_mul、juggle_cap、combo_breaker、
  speed_scale、atk_speed_scale、body_scale、prop、glow_color、ring_color、shield_t、guard_breakers；控制來源可回傳 {"move": 招式名}
- 測試房：主選單 TRAINING → BOSS ROOM / ENEMY ROOM（main.start_room(cfg)，cfg = {kind, id, affix, upgrades, count}）
- Boss 測試：godot --headless --fixed-fps 60 --path . -s tests/boss_bot.gd -- 5 [run]；截圖 xvfb-run godot --path . -s tests/shots_m08.gd
- 已知問題（M08）：影子對沒有強化的自動玩家偏難（0/5）；自動玩家整局通關率 5/10；金錢仍過剩（$1000 左右）；
  Boss 戰邏輯最高單幀約 3–5 ms（桌機無頭模式），尚未在 iPhone 實機確認流暢度
- 下一步：M09 可拾取武器與新場景主題
