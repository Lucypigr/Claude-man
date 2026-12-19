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
