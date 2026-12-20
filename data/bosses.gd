class_name BossData
## M08 Boss 資料（每條街尾一隻）。scripts/boss_controller.gd 依這裡的招式池與參數行動。
## 招式池 moves：招式名（data/enemy_moves.gd 或玩家招式）→
##   range 出招距離 Vector2(最近, 最遠)、warn 預警秒數（大招都有）、weight 權重、cooldown 收招後休息、phase 第幾階段開始可用
## 抗擊飛：kb_mul 擊退倍率、launch_mul 地面擊飛高度倍率、juggle_cap 空中最多被打幾下就強制落地、
##   combo_breaker 連續被打幾下後進入短暫霸體（避免被無限壓制）。
## phase2：血量降到一半進入第二階段（變身演出、無敵 invuln 秒、移動/出招速度提高）。

const INTRO_TIME := 1.8            # 登場演出秒數（期間雙方不能動）
const PHASE_BANNER := 1.4
const KO_SLOWMO := 1.4             # 擊敗 Boss 的慢動作秒數（實際時間）
const KO_SLOWMO_SCALE := 0.3
const MINION_CAP := 3              # Boss 召喚的小弟同時上限（小弟受攻擊權杖限制）
const ARENA_WIDTH := 1500
const ENTRY_HEAL := 40             # 進入 Boss 區時回復的血量（街頭補給）

const BOSSES := {
	"boss1": {
		"name": "街頭老大", "title": "STREET BOSS", "hp": 320, "color": Color(1.0, 0.6, 0.3), "back": Color(0.55, 0.3, 0.12),
		"scale": 1.4, "prop": "boss_cap", "speed": 0.75, "dmg_mul": 0.7,
		"kb_mul": 0.4, "launch_mul": 0.3, "juggle_cap": 3, "combo_breaker": 6,
		"phase2": {"speed": 1.15, "atk": 1.2, "invuln": 1.2},
		"summon": {"type": "grunt", "count": 2},
		"moves": {
			"b1_rush":   {"range": Vector2(0, 190), "warn": 0.35, "weight": 3.0, "cooldown": Vector2(1.0, 1.5), "phase": 1},
			"b1_charge": {"range": Vector2(260, 900), "warn": 0.60, "weight": 2.0, "cooldown": Vector2(1.1, 1.6), "phase": 1},
			"b_summon":  {"range": Vector2(0, 2000), "warn": 0.50, "weight": 1.0, "cooldown": Vector2(1.0, 1.4), "phase": 1, "max_uses": 3},
		},
	},
	"boss2": {
		"name": "雙棍手", "title": "TWIN STICKS", "hp": 420, "color": Color(0.4, 0.8, 1.0), "back": Color(0.18, 0.4, 0.6),
		"scale": 1.2, "prop": "twin_sticks", "speed": 0.9, "dmg_mul": 0.6,
		"kb_mul": 0.45, "launch_mul": 0.35, "juggle_cap": 3, "combo_breaker": 6,
		"phase2": {"speed": 1.2, "atk": 1.2, "invuln": 1.2},
		"moves": {
			"b2_combo":  {"range": Vector2(0, 260), "warn": 0.35, "weight": 3.0, "cooldown": Vector2(0.9, 1.4), "phase": 1},
			"b2_cleave": {"range": Vector2(200, 650), "warn": 0.55, "weight": 2.0, "cooldown": Vector2(1.1, 1.6), "phase": 1},
			"b2_whirl":  {"range": Vector2(0, 230), "warn": 0.60, "weight": 1.5, "cooldown": Vector2(1.0, 1.4), "phase": 2},
		},
	},
	"boss3": {
		"name": "影子", "title": "THE SHADOW", "hp": 360, "color": Color(0.22, 0.18, 0.32), "back": Color(0.12, 0.1, 0.18),
		"scale": 1.0, "prop": "shadow", "speed": 1.0, "dmg_mul": 0.6, "glow": Color(0.6, 0.3, 0.95, 0.8),
		"kb_mul": 0.6, "launch_mul": 0.55, "juggle_cap": 4, "combo_breaker": 7,
		"phase2": {"speed": 1.1, "atk": 1.15, "invuln": 1.2},
		"style": "mirror", "ai": "hard",           # 鏡像：用玩家同一套招式的 AI（ai_controller.gd），必殺前會預警
		"super_warn": 0.6,
		"clones": {"count": 2, "hp": 30, "interval": 9.0, "ai": "easy", "dmg_mul": 0.4},   # 第二階段召喚殘影分身
	},
}
