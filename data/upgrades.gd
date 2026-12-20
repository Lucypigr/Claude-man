class_name UpgradeData
## M07 強化卡資料。新增強化只要在 UPGRADES 加一筆，不必改程式：
##   name / desc：卡片名稱與說明（{v} 會換成目前層數的數值說明，可省略）
##   rarity：common / rare / legend（影響出現機率與邊框顏色）
##   max：可疊加層數上限（達到上限後不再出現）
##   icon：程式繪製的圖示名稱（見 scripts/run_ui.gd 的 draw_icon；未知名稱會畫通用圖示）
##   stats：每層加多少的數值修飾器（鍵名見下方 STAT_KEYS）
##   fx：招式強化（trigger = "招式名:時機"，時機 active/active_end/hit/land；kind 見 FX_KINDS）
## 修飾器只套用在街頭肉鴿模式的玩家身上，不會改到 Moves / Feel 的原始資料（1v1 與訓練場不受影響）。

const RARITY := {
	"common": {"weight": 60, "color": Color(0.82, 0.86, 0.92), "label": "COMMON"},
	"rare":   {"weight": 30, "color": Color(0.35, 0.7, 1.0),   "label": "RARE"},
	"legend": {"weight": 10, "color": Color(1.0, 0.75, 0.2),   "label": "LEGEND"},
}

## 數值修飾器鍵名（全部是「每層加多少」，多個強化會相加）：
##   atk 傷害倍率+、atk_speed 出招速度+、max_hp 最大血量+（固定值）、max_hp_mul 最大血量倍率+（可為負）、
##   move_speed 移動速度+、meter_gain 能量獲得+、invuln 受擊/起身後無敵秒數+、kill_heal 擊倒回血、
##   combo_dmg 每段連段傷害+（上限 combo_cap 段）、meter_cut 必殺能量上限-（比例）、
##   low_hp_atk 血量低於 40% 時傷害+、dmg_taken 受到傷害+
const STAT_KEYS := ["atk", "atk_speed", "max_hp", "max_hp_mul", "move_speed", "meter_gain", "invuln",
	"kill_heal", "combo_dmg", "meter_cut", "low_hp_atk", "dmg_taken"]
const COMBO_CAP := 20           # combo_dmg 最多算到幾段
const LOW_HP_RATIO := 0.4
const METER_CUT_MAX := 0.6      # 必殺能量上限最多降 60%

## 招式強化種類（scripts/run.gd 實作）：
##   wave：從攻擊者前方沿地面推進的震波；burst：命中目標位置的範圍爆炸；
##   ghost：招式路徑上留下一段時間的傷害區；quake：落地點往兩側擴散的衝擊波。
const FX_KINDS := ["wave", "burst", "ghost", "quake"]

const UPGRADES := {
	# ---- 數值 ----
	"power":    {"name": "鐵拳", "desc": "傷害 +15%", "rarity": "common", "max": 5, "icon": "fist", "stats": {"atk": 0.15}},
	"haste":    {"name": "快手", "desc": "出招速度 +10%", "rarity": "common", "max": 3, "icon": "bolt", "stats": {"atk_speed": 0.10}},
	"vitality": {"name": "強壯", "desc": "最大血量 +25 並回復 25", "rarity": "common", "max": 4, "icon": "heart", "stats": {"max_hp": 25}},
	"swift":    {"name": "疾步", "desc": "移動速度 +12%", "rarity": "common", "max": 3, "icon": "boot", "stats": {"move_speed": 0.12}},
	"focus":    {"name": "鬥氣", "desc": "能量獲得 +30%", "rarity": "common", "max": 3, "icon": "star", "stats": {"meter_gain": 0.30}},
	# ---- 招式強化 ----
	"spin_wave": {"name": "旋風震波", "desc": "輕攻擊第三段（迴旋踢）發出地面震波", "rarity": "rare", "max": 2, "icon": "wave",
		"fx": {"trigger": "spin:active", "kind": "wave", "damage": 7, "damage_per_stack": 4, "speed": 900.0, "life": 0.45, "size": Vector2(70, 90)}},
	"launch_blast": {"name": "爆裂上挑", "desc": "上挑命中時在目標處小範圍爆炸", "rarity": "rare", "max": 2, "icon": "burst",
		"fx": {"trigger": "launcher:hit", "kind": "burst", "damage": 6, "damage_per_stack": 4, "radius": 130.0}},
	"slash_ghost": {"name": "殘影斬", "desc": "衝刺斬的路徑留下 0.6 秒的傷害殘影", "rarity": "rare", "max": 2, "icon": "ghost",
		"fx": {"trigger": "dash_slash:active_end", "kind": "ghost", "damage": 4, "damage_per_stack": 3, "life": 0.6, "interval": 0.2}},
	"slam_quake": {"name": "震地", "desc": "下砸落地時往兩側產生衝擊波", "rarity": "rare", "max": 2, "icon": "quake",
		"fx": {"trigger": "slam:land", "kind": "quake", "damage": 8, "damage_per_stack": 5, "speed": 800.0, "life": 0.4, "size": Vector2(60, 70)}},
	# ---- 機制 ----
	"vampire":  {"name": "吸血", "desc": "擊倒敵人回復 4 血量", "rarity": "rare", "max": 3, "icon": "drain", "stats": {"kill_heal": 4}},
	"momentum": {"name": "連擊狂熱", "desc": "連段每一段傷害 +1.5%（最多 20 段）", "rarity": "rare", "max": 2, "icon": "chain", "stats": {"combo_dmg": 0.015}},
	"guardian": {"name": "閃避本能", "desc": "受擊與起身後的無敵時間 +0.35 秒", "rarity": "common", "max": 2, "icon": "shield", "stats": {"invuln": 0.35}},
	"overdrive":{"name": "超載", "desc": "必殺技所需能量 -20%", "rarity": "legend", "max": 2, "icon": "flame", "stats": {"meter_cut": 0.20}},
	# ---- 風險型 ----
	"glass":    {"name": "玻璃大砲", "desc": "傷害 +35%，但最大血量 -20%", "rarity": "rare", "max": 2, "icon": "skull", "stats": {"atk": 0.35, "max_hp_mul": -0.20}},
	"berserk":  {"name": "狂戰士", "desc": "血量低於 40% 時傷害 +50%，但受到傷害 +15%", "rarity": "legend", "max": 1, "icon": "fang", "stats": {"low_hp_atk": 0.50, "dmg_taken": 0.15}},
}
