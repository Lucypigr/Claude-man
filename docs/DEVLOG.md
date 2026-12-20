# DEVLOG

## 2026-12-19 第一階段：火柴人動作與打擊感原型
- 程式繪製火柴人（11 關節骨架、圓頭、粗線圓角），關鍵影格＋插值（預備 slow / 出招 snap / 收招 settle）
- 待機呼吸、跑步、跳躍/落地、衝刺；輕攻擊三段（拳→拳→迴旋踢）、重攻擊蓄力飛踢
- 打擊感：獨立 hitbox、單次命中、hit stop、震動、火花、閃白、擊退、擊飛、攻擊方反彈、殘影與拖尾
- 木樁：受擊搖晃、擊飛彈跳、撞牆反彈、回位、血量歸零重置；F1 顯示判定框
- 修正：蓄力時招式時間越過停住點，飛踢會在蓄力中先飛出去而揮空
- 測試：tests/run_tests.gd 10/10 通過（Godot 4.3 headless）
- 待辦：鍵盤實機手感、Skeleton2D 評估、AI 對手、音效、手機觸控

## 2026-12-19 手機版：觸控操作 + 網頁版
- 新增 scripts/touch_controls.gd：多指觸控按鈕（◀ ▶ 拳 重 跳 衝），直接觸發 InputMap 動作
- 內嵌精簡版 Noto Sans TC（assets/ui_font.otf，只含遊戲用字），網頁上中文不變方框
- 新增網頁匯出設定 export_presets.cfg（無執行緒版，可放 GitHub Pages）；發布在 gh-pages 分支
- 測試：headless 11/11 通過（新增多指觸控案例）；手機尺寸模擬瀏覽器實測畫面與觸控移動正常
- 待辦：iPhone 實機試玩、修改中文字後要重新產生字型子集

## 2026-12-19 改用 GitHub Actions 部署
- 新增 .github/workflows/deploy.yml：推到 main 時下載 Godot 4.3（有快取）、跑 headless 測試、匯出網頁版、部署到 Pages；測試沒過就不部署
- 需要在 Settings → Pages 把 Source 設成 GitHub Actions（一次性）
- gh-pages 分支先保留當備援，之後不再更新

## 2026-12-20 M02：招式擴充與空中連段
- 新招式（皆在 data/moves.gd）：上挑 launcher、跳躍追擊、空中輕攻擊 air1~3、空中下砸 slam、衝刺斬 dash_slash、必殺 super
- 招式資料擴充欄位：hits（多段獨立判定）、next_up / next_heavy（取消接招）、air（落地中斷）、sustain、slowmo、dim、cost、trail_life
- 地面連擊（jab1/jab2/spin）收招可被上挑取消；空中 air1~3 可接下砸
- 空中命中雙方滯空，木樁有空中連段上限（AIR_JUGGLE_LIMIT），超過正常掉落；下砸砸地反彈一次
- 能量條：命中累積，滿了按 L／必 發動必殺（6 段：5 段快打＋大範圍爆發），期間畫面變暗、開頭與爆發放慢，結束歸零
- 觸控：新增 ▲（上）與 必（能量未滿顯示灰色）；按下改為自行比對上一幀判斷，快速點擊至少保留 2 物理幀，修正觸控在幀之間按下會漏掉的問題
- 鍵盤：W 改為「上」＋延遲 0.06 秒起跳（期間按 J 為上挑），空白鍵跳躍不延遲
- F1 顯示所有啟用中判定框、滯空時間與木樁連段計數
- 字型子集重新產生（新增中文字）
- 測試：headless 21/21 通過（M01 11 項 + M02 10 項）；網頁版建置並以手機尺寸瀏覽器開啟確認
- 待辦：iPhone 實機試玩、手感調整、AI 對手

## 2026-12-20 M03：AI 對手與 1v1 對戰
- 還原點：commit 3f143d0（M02 完成狀態；git tag 推送被連線拒絕，以 commit 為準）
- 角色與控制分離：scripts/player.gd → scripts/fighter.gd（角色本身），輸入來自 controller：
  keyboard_controller.gd（鍵盤/觸控）、ai_controller.gd（AI）、scripted+test_input（測試）
- 角色可受擊：硬直、擊飛、空中連段上限、下砸反彈、倒地、起身（無敵）、KO；陣營判定（team）
- 防禦：S 鍵／觸控「防」；正面地面才有效，一般招 15%、必殺 40% 傷害，後退＋格擋火花；背面、空中無法防禦
- AI 狀態機：接近、保持距離、連段（多種招式組合、避免重複）、防禦、閃避、受擊、起身應對、防住後反擊、找機會放必殺；
  只能看到 reaction 秒前的對手狀態；三種難度參數在 Feel.AI
- 對戰流程（scripts/match.gd）：開場 ROUND/FIGHT、60 秒計時、KO/TIME/DOUBLE KO/DRAW、KO 慢動作、三戰兩勝、能量保留、比賽結束可重新開始
- 平手規則：同時歸零或時間到同血量 → 雙方各得 1 勝；雙方同時達到 2 勝 → 比賽平手
- 模式切換：畫面上方按鈕或 F2（對戰/訓練場）、F3（難度）；R 重新開始
- 測試：run_tests.gd 32/32（M01/M02 21 項在訓練場回歸 + M03 11 項）；ai_matches.gd 25 場 AI 自動對戰無卡死/卡牆/發呆/重複
  難度：新手型 vs 簡單 4-0、vs 普通 2-4、vs 困難 0-4；困難 vs 簡單 4-0
- CI：測試改用 --fixed-fps 60（加速），新增 AI 自動對戰步驟
- 待辦：iPhone 實機對戰手感、AI 空中防禦/對空、M04 主選單/音效/場景美術

## 2026-12-20 M04：場景、UI 與音效
- 還原點：commit f453538（M03 完成狀態）
- 素材（皆記錄於 ASSET_CREDITS.md）：Kenney Impact Sounds、Interface Sounds、Kenney Future 字型（CC0）；
  HydroGene「JRPG Epic Rock Battle Theme #1」loop（CC0）；揮空音效為程式生成 Placeholder
  - kenney.nl / opengameart.org 在開發環境被網路設定擋住：授權以網頁讀取確認，檔案改從 GitHub 上內附 CC0 授權的副本取得
  - Loppansson/kenney-impact-sounds-for-godot 已無法存取，改用其分支 Boyquotes/kenney-impact-sounds-for-godot
  - BGM intro 檔取不到，只用 loop 版（OGG，loop=true）
- scripts/audio.gd：音效池（10 聲道、同種 3 個）、音高 ±8%、Music/SFX bus、必殺與 KO 慢動作降 BGM、
  音量存 user://settings.cfg、網頁版第一次點擊/觸控/按鍵後才播 BGM
- 每種命中有對應音效（Feel.HIT 的 sfx 欄位）：輕擊、重擊、上挑、下砸、必殺快打、必殺爆發；另有格擋、揮空、落地、倒地重摔、KO、必殺發動、選單音效
- scripts/background.gd：天空漸層、月亮、3 層視差剪影（遠山＋城市、中景建築、近景欄杆），地面亮邊
- scripts/menus.gd：主選單（STICKFIGHT、VERSUS→難度、TRAINING、SETTINGS）、設定（BGM/SFX 滑桿）、暫停（RESUME/RESTART/SETTINGS/MAIN MENU）、比賽結束（REMATCH/MAIN MENU）
- 對戰 HUD 正式樣式：斜切血條＋延遲白色殘條、低血閃爍、能量條（四格、滿時閃爍＋MAX）、計時器框、回合數、勝場點；
  ROUND N / FIGHT! / K.O. / TIME / YOU WIN / YOU LOSE 彈出動畫；KO 畫面閃白
- 鍵盤：Esc/P 暫停；觸控：畫面上方 II 暫停鍵；選單/暫停時觸控按鍵停用，觸控按鍵改為與選單一致的樣式
- AI：起身與防住後反擊也從多種招式組合挑選（避免一直出同一招）
- 測試：run_tests.gd 40/40（M01–M03 32 項回歸 + M04 8 項）；ai_matches.gd 25 場 problems=0；網頁版手機比例實測選單觸控

## 2026-12-20 M05：平衡、手感、效能與發佈打包（v1.0.0）
- 還原點：commit b083b9f（M04 完成狀態）
- 平衡（數據見 BALANCE.md，由 tests/balance_report.gd 產生）：
  - 連段傷害遞減（第 3 下起每下 -10%，最低 30%）＋單一連段上限 40%；實測最長連段＋必殺 55/150
  - 防禦硬直依招式（Feel.BLOCKSTUN）：拳 -3、第二拳 -5；迴旋踢 -12、上挑 -13、衝刺斬 -18、必殺 -20、重攻擊 -22
  - 起身後再 7 影格無敵（WAKEUP_INVULN）
  - 修正同難度對打左方占優：每幀輪流決定雙方行動順序
  - AI：簡單進攻 0.50、困難防禦 0.82／進攻 0.85；新增「被連續壓制時預先防禦」「防住有破綻的招立即反擊」「中距離用衝刺斬切入」
- 手感：輸入緩衝 0.13 秒（約 8 影格）、連段取消時轉向對手、落地姿勢 0.06 秒、滯空 0.26 秒／滯空重力 0.20、下落重力 ×1.2
- 訓練場除錯面板（F4／DEV）：影格數據、連段數與傷害、輸入紀錄；7 個手感參數滑桿（data/tune.gd），SAVE 存 user://tuning.cfg
- 效能：特效改物件池（粒子 160、光環 16 上限）、殘影上限 6、拖尾點數上限、背景每層只畫一次改移動圖層、只重畫有變化的圖層、
  觸控按鍵只在狀態改變時重畫；特效高/低（手機預設低）、FPS 顯示（F5／設定）；Web 關閉 2D MSAA
- 發佈：project version 1.0.0（標題顯示）；Web 直向旋轉提示；設定加全螢幕鍵（iPhone 隱藏）；Windows 匯出設定；
  CI：推送 v* tag → 建置 Windows 版 zip 並上傳 GitHub Release（只用 GITHUB_TOKEN）；網頁部署限定 main
- 測試：run_tests.gd 48/48；ai_matches.gd problems=0；本機 Windows 匯出成功（StickFight.exe 87 MB）

## 2026-12-20 M06：街頭清關模式核心
- 還原點：commit fe9ab68（M05 v1.0.0 完成狀態）
- 資料：data/street.gd（敵人種類 ENEMIES、關卡 STAGES、戰鬥規則常數）；StreetData.layout() 算出區段位置
- scripts/street.gd：區段鎖定（隱形牆、相機鎖定）→ 波次依資料生成（同時最多 5 名）→ 清空判定 → GO → 解鎖；
  5 個區段打完 STAGE CLEAR；玩家 KO → GAME OVER（RETRY / MAIN MENU）；補血物（掉落 35%、+30）；街頭 HUD
- scripts/mob_controller.gd：雜兵控制來源（進場→游走包夾→拿到攻擊權杖才出手→休息）；近戰雜兵（拳/二連拳）、衝撞型（蓄力飛踢）
- 攻擊權杖同時最多 2 名；玩家被打中後 0.7 秒不發新權杖（喘息）；敵人間距互推；敵人進場後被區段牆擋住
- 被擊飛的敵人撞到其他敵人：bump（Feel.HIT）小傷害＋擊飛；敵人死亡擊飛＋淡出
- 雜兵：不套用單一連段上限（只套遞減）；攻擊力倍率 dmg_mul（近戰 0.5、衝撞 0.3）
- 背景街頭主題：高樓天際線、霓虹招牌店面、路燈、車道線；圖層以 1600px 無縫循環＋視差
- 主選單新增 STREET；修正：雜兵在打擊停頓中按的攻擊被延後出手、權杖已歸還造成同時 3 名出招
- 測試：run_tests.gd 57/57（新增街頭 9 項）；street_bot.gd 自動通關 6/6；ai_matches problems=0（新手 vs 困難驗收改為 12 場、≤5 勝）

## 2026-12-20 M07：街頭肉鴿循環（Roguelike Run）
- 還原點：commit 9b765be（M07 開始前檢查點，內容同 M06 的 18f1c0a）
- 主選單 STREET → 肉鴿選單（CONTINUE／NEW RUN／指定 SEED）；M06 固定關卡保留為 main.start_street()（測試與相容）
- 一局 = 3 條街（DOWNTOWN 3 區、BACK ALLEY 3–4 區、DOCKS 4 區），區段從 StreetData.STAGES 全部區段依敵人數分 5 階抽選，
  街內由易到難；逐街提高敵人血量（1.0/1.25/1.55）、攻擊（1.0/1.15/1.3）、每波追加敵人、衝撞型比例
- seed：路線由 seed 用獨立亂數產生（存檔只存 seed，讀檔時重新產生）；抽卡用 seed＋第幾次抽卡決定，與戰鬥亂數無關
- 強化節奏：每清完一個區段三選一（一局約 10 次）。理由：每條街只選一次只有 3 張，構築變化太少；
  每區一次讓一條街內就感受到成長，也讓「招式強化」有機會疊到第 2 層
- 強化 15 種（data/upgrades.gd）：數值 5、招式強化 4（迴旋踢震波、上挑爆炸、衝刺斬殘影、下砸衝擊波）、機制 4、風險 2；
  稀有度 普通/稀有/傳說 權重 60/30/10；三張不重複；達上限不再出現；街尾商店：回血 $30、重抽 $25
- 修飾器：fighter.mods（RunState）只在肉鴿玩家身上；攻速縮放出招時間、移速、能量獲得、必殺所需能量（meter_max()）、
  受傷倍率、受擊/起身無敵；傷害倍率在 main.check_hit 套用；招式強化由 fighter 發出 active/active_end/hit/land 事件，scripts/run.gd 產生判定
- 存檔 user://street_run.json：每次選卡/商店/進新街時寫入（含選卡中途的三張卡），死亡或通關清除
- 新檔：data/run.gd、data/upgrades.gd、scripts/run_state.gd、scripts/run.gd、scripts/run_ui.gd、tests/run_bot.gd、tests/shots_m07.gd
- assets/ui_font.otf 重新產生（Noto Sans CJK TC Bold，舊字集＋所有 .gd 用到的字，pyftsubset --font-number=3 --layout-features='*'）
- 測試：run_tests.gd 68/68（新增 M07 11 項）；run_bot.gd 6 局隨機 seed：通關 5、死亡 1、problems=0；street_bot 3/3；ai_matches problems=0
- CI 新增「肉鴿多局自動遊玩」（3 局）

## 2026-12-20 M08：敵人種類擴充、菁英怪與 Boss
- 還原點：commit adf5036（M08 開始前檢查點，內容同 M07 的 73896b1）
- 新敵人 4 種（data/street.gd 的 ENEMIES）：防禦型（舉盾，正面被防住只受 15%，上挑/下砸/重攻擊/必殺破防，可繞背）、
  投擲型（保持距離丟拋物線瓶子，瓶子可被攻擊打掉）、快速型（22 血、移速 1.35 倍、出手後後跳、玩家出招時閃避）、
  重型（體型 1.35 倍、140 血、出招霸體、擊退 0.45 倍）。新敵人出手前一律預警（閃光＋頭上「!」，0.22–0.55 秒）
- 敵人專用招式在 data/enemy_moves.gd（與 Moves 同格式，Moves.get_move / Moves.hit_profile 先找玩家資料再找這裡，玩家資料沒動）
- 引入順序：前三種依 seed 洗牌、重型固定第二條街之後；第一條街只有基礎雜兵＋1 種新敵人，第三條街保證 4 種都出現
- 菁英（data/elites.gd）：外框發光＋腳下詞綴色光環、血量 1.8 倍、傷害 1.35 倍、金錢 3 倍、35% 多一次三選一；
  詞綴 5 種：反擊、自爆（0.9 秒預警圈）、加速、召喚（上限 2）、週期護盾；出現機率逐街 6% / 10% / 15%
- Boss（data/bosses.gd、scripts/boss_controller.gd）：每條街尾 Boss 區（進場回 40 血、登場演出 1.8 秒、上方血條）；
  兩階段（半血：1.2 秒無敵＋演出＋移動/出招加速，部分招式第二階段才出現）；所有招式出手前預警（大招紅色）
  - 街頭老大：重拳連打、衝撞、叫小弟（最多 3 隻、受攻擊權杖限制）
  - 雙棍手：長距離三連、跳躍下劈、旋轉攻擊（第二階段，前後都打得到）
  - 影子：用玩家同一套招式的困難 AI（會空中連段、防禦），必殺前 0.6 秒預警；第二階段召喚殘影分身（受權杖限制）
  - 抗擊飛：擊退倍率、地面擊飛高度倍率、空中最多被打 3–4 下就強制落地（落地前無敵）、連續被打 6–7 下進入 1 秒霸體
  - 擊敗：慢動作 1.4 秒＋K.O. 演出，等演出結束才跳三選一，且稀有度提升（保證至少一張稀有以上）
- 訓練場改成選單：DUMMY（原木樁訓練場）、BOSS ROOM（直接挑戰任一 Boss）、ENEMY ROOM（選敵人＋菁英詞綴），可給予任意強化；
  測試房不存檔、不選卡，清空或死亡後自動重來
- 修正：霸體中被打不再累積連段遞減；倒下的敵人卡在空中超過 3 秒也會淡出（避免區段清不掉）
- 存檔版本 v2（路線加入新敵人與 Boss，M07 舊存檔不會出現 CONTINUE）
- 字型子集重新產生（多 46 個字）
- 測試：run_tests.gd 81/81（新增 M08 13 項）；boss_bot（每隻 5 次）：無強化 勝 2/5、5/5、0/5，帶常見強化 勝 5/5、5/5、4/5；
  run_bot 10 局：通關 5、死亡 5、problems=0；street_bot 3/3；ai_matches problems=0
- CI 新增「Boss 自動挑戰」（每隻 2 次，帶常見強化）
