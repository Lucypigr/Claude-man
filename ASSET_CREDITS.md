# ASSET CREDITS｜素材來源

新增素材皆為 CC0（公眾領域）或本專案自行產生；中文字型 Noto Sans CJK 為 SIL OFL 1.1（M02 起使用）。下載前已確認授權；只複製實際使用的檔案。

| 素材 | 作者 | 授權 | 來源 | 專案內路徑 |
|---|---|---|---|---|
| Impact Sounds（打擊、格擋、落地、KO、必殺音效） | Kenney | CC0 1.0 | 官方：https://kenney.nl/assets/impact-sounds ；實際取得自 Godot 移植版 https://github.com/Boyquotes/kenney-impact-sounds-for-godot （Loppansson/kenney-impact-sounds-for-godot 的分支，原 repo 已無法存取；內附 CC0 LICENSE） | `assets/audio/sfx/`（見下方檔案清單） |
| Interface Sounds（選單音效） | Kenney | CC0 1.0 | 官方：https://kenney.nl/assets/interface-sounds （頁面標示 CC0）；實際取得自 https://github.com/Calinou/kenney-interface-sounds （內附 Kenney 原始 License.txt：CC0） | `assets/audio/ui/` |
| JRPG Epic Rock Battle Theme #1（BGM，loop 版） | HydroGene | CC0 1.0 | https://opengameart.org/content/jrpg-epic-rock-battle-theme-1 （頁面標示 CC0）；opengameart.org 無法從開發環境直接下載，檔案取自 https://github.com/bjs2939/brads_card_game 中標示為原始 `jrpg_battle_loop.mp3` 的副本（2,893,343 bytes，與官方頁面 2.9 MB 相符），轉為 OGG Vorbis 以便無縫循環 | `assets/audio/bgm/jrpg_battle_loop.ogg` |
| Kenney Future（英文標題/數字字型） | Kenney | CC0 1.0 | 官方：https://kenney.nl/assets/kenney-fonts ；實際取得自 https://github.com/ereborstudios/kenney-fonts （內附 Kenney 原始 License.txt：CC0） | `assets/fonts/kenney_future.ttf` |
| Noto Sans CJK TC Bold（中文介面字型，子集） | Google / Adobe | SIL Open Font License 1.1 | 系統字型 Noto Sans CJK，以 pyftsubset 只保留遊戲用字 | `assets/ui_font.otf` |
| 揮空音效 **Placeholder** | 本專案以程式生成（帶通濾波雜訊） | CC0（自製） | `docs/HANDOFF.md` 記錄生成方式；Kenney Impact Sounds 沒有揮空聲，之後可替換 | `assets/audio/sfx/whoosh_placeholder_*.wav` |

## 檔案清單

### assets/audio/sfx/（Kenney Impact Sounds）
- `footstep_concrete_000.ogg`
- `footstep_concrete_001.ogg`
- `footstep_concrete_002.ogg`
- `impact_bell_heavy_000.ogg`
- `impact_bell_heavy_001.ogg`
- `impact_bell_heavy_002.ogg`
- `impact_metal_heavy_000.ogg`
- `impact_metal_heavy_001.ogg`
- `impact_metal_heavy_002.ogg`
- `impact_metal_light_000.ogg`
- `impact_metal_light_001.ogg`
- `impact_metal_light_002.ogg`
- `impact_plate_heavy_000.ogg`
- `impact_plate_heavy_001.ogg`
- `impact_plate_heavy_002.ogg`
- `impact_punch_heavy_000.ogg`
- `impact_punch_heavy_001.ogg`
- `impact_punch_heavy_002.ogg`
- `impact_punch_medium_000.ogg`
- `impact_punch_medium_001.ogg`
- `impact_punch_medium_002.ogg`
- `impact_soft_heavy_000.ogg`
- `impact_soft_heavy_001.ogg`
- `impact_soft_heavy_002.ogg`
- `impact_wood_heavy_000.ogg`
- `impact_wood_heavy_001.ogg`
- `impact_wood_heavy_002.ogg`

### assets/audio/sfx/（Placeholder，自製）
- `whoosh_placeholder_000.wav`
- `whoosh_placeholder_001.wav`
- `whoosh_placeholder_002.wav`

### assets/audio/ui/（Kenney Interface Sounds）
- `back_001.wav`
- `click_001.wav`
- `close_001.wav`
- `confirmation_001.wav`
- `open_001.wav`
- `select_001.wav`
- `select_002.wav`
- `toggle_001.wav`

### assets/audio/bgm/
- `jrpg_battle_loop.ogg`

### assets/fonts/
- `kenney_future.ttf`

### assets/
- `ui_font.otf`

## 備註
- 官方 BGM 另有 intro 檔（jrpg_battle_intro.mp3），但開發環境無法存取 opengameart.org，也找不到可存取的副本，因此只使用 loop 版（本身即為循環設計）。之後若能下載 intro，可在 scripts/audio.gd 加上 intro→loop 串接。
