class_name EnemyMoves
## M08 敵人與 Boss 專用招式（格式與 data/moves.gd 相同；玩家不會用到）。
## 命中手感在下方 HIT（與 Feel.HIT 同格式）。Moves.get_move / Moves.hit_profile 會先找玩家資料再找這裡，
## 所以玩家的 Moves.DATA、Feel.HIT 完全沒有改動。
## events：[[時間, 事件名]]，招式進行到該時間時呼叫 game.on_move_event_spawn（投擲瓶子、叫小弟）。
## 所有招式出手前，控制來源都會先「預警」（角色閃光＋頭上「!」，秒數在各敵人/Boss 資料的 warn）。

const HIT := {
	"e_shove":   {"damage": 7,  "hitstop": 0.06, "shake": 5.0,  "knockback": Vector2(420, 0),    "launch": false, "sparks": 10, "sfx": "hit_light"},
	"e_dart":    {"damage": 6,  "hitstop": 0.05, "shake": 4.0,  "knockback": Vector2(260, 0),    "launch": false, "sparks": 8,  "sfx": "hit_light"},
	"e_hammer":  {"damage": 20, "hitstop": 0.12, "shake": 15.0, "knockback": Vector2(700, -520), "launch": true,  "sparks": 24, "sfx": "hit_slam"},
	"bottle":    {"damage": 8,  "hitstop": 0.05, "shake": 5.0,  "knockback": Vector2(240, -120), "launch": false, "sparks": 12, "sfx": "hit_light"},
	"explosion": {"damage": 18, "hitstop": 0.10, "shake": 16.0, "knockback": Vector2(650, -600), "launch": true,  "sparks": 30, "sfx": "hit_slam"},
	# ---- Boss ----
	"b_punch":   {"damage": 4,  "hitstop": 0.05, "shake": 5.0,  "knockback": Vector2(160, 0),    "launch": false, "sparks": 10, "stun": 0.36, "sfx": "hit_light"},
	"b_punch_last": {"damage": 8, "hitstop": 0.10, "shake": 11.0, "knockback": Vector2(620, -380), "launch": true, "sparks": 18, "sfx": "hit_heavy"},
	"b_charge":  {"damage": 12, "hitstop": 0.10, "shake": 13.0, "knockback": Vector2(850, -450), "launch": true,  "sparks": 22, "sfx": "hit_heavy"},
	"b_stick":   {"damage": 5,  "hitstop": 0.06, "shake": 6.0,  "knockback": Vector2(280, 0),    "launch": false, "sparks": 12, "stun": 0.4, "sfx": "hit_light"},
	"b_stick_last": {"damage": 9, "hitstop": 0.10, "shake": 10.0, "knockback": Vector2(700, -420), "launch": true, "sparks": 18, "sfx": "hit_heavy"},
	"b_cleave":  {"damage": 18, "hitstop": 0.13, "shake": 17.0, "knockback": Vector2(500, -650), "launch": true,  "sparks": 26, "sfx": "hit_slam"},
	"b_whirl":   {"damage": 5,  "hitstop": 0.04, "shake": 5.0,  "knockback": Vector2(380, -260), "launch": true,  "sparks": 10, "sfx": "hit_light"},
}

const DATA := {
	# ---- 防禦型：從防禦姿勢推擊 ----
	"e_shove": {
		"keys": [[0.0, "_from"], [0.10, "jab2_antic", "slow"], [0.14, "jab2_hit", "snap"], [0.24, "jab2_hit", "linear"], [0.50, "guard", "settle"]],
		"active": Vector2(0.13, 0.22), "end": 0.50, "hitbox": Rect2(30, -180, 95, 60), "hit": "e_shove",
		"lunge": [[0.12, Vector2(220, 0)]], "trail": ["hand_b"],
	},
	# ---- 投擲型：舉手 → 丟出瓶子（瓶子由 street.gd 產生，可被攻擊打掉） ----
	"throw": {
		"keys": [[0.0, "_from"], [0.30, "spin_antic", "slow"], [0.36, "jab1_hit", "snap"], [0.60, "guard", "settle"]],
		"hits": [], "end": 0.60, "events": [[0.34, "bottle"]],
	},
	# ---- 快速型：衝刺刺擊 ----
	"e_dart": {
		"keys": [[0.0, "_from"], [0.06, "jab1_antic", "slow"], [0.09, "jab1_hit", "snap"], [0.18, "jab1_hit", "linear"], [0.34, "guard", "settle"]],
		"active": Vector2(0.08, 0.17), "end": 0.34, "hitbox": Rect2(30, -175, 90, 46), "hit": "e_dart",
		"lunge": [[0.07, Vector2(560, 0)]], "trail": ["hand_f"],
	},
	# ---- 重型：慢速過頭重錘（出招中有霸體） ----
	"e_hammer": {
		"keys": [[0.0, "_from"], [0.30, "spin_antic", "slow"], [0.36, "launch_hit", "snap"], [0.42, "jab2_hit", "snap"], [0.56, "jab2_hit", "linear"], [0.95, "guard", "settle"]],
		"active": Vector2(0.38, 0.52), "end": 0.95, "hitbox": Rect2(10, -260, 170, 270), "hit": "e_hammer",
		"lunge": [[0.37, Vector2(160, 0)]], "trail": ["hand_f", "hand_b"],
	},
	# ================= Boss 1 街頭老大 =================
	"b1_rush": {
		"keys": [[0.0, "_from"], [0.10, "jab1_antic", "slow"], [0.13, "jab1_hit", "snap"], [0.20, "jab2_antic", "linear"], [0.23, "jab2_hit", "snap"],
				 [0.30, "jab1_antic", "linear"], [0.33, "jab1_hit", "snap"], [0.44, "spin_antic", "slow"], [0.49, "jab2_hit", "snap"], [0.62, "jab2_hit", "linear"], [0.95, "guard", "settle"]],
		"hits": [
			{"active": Vector2(0.12, 0.17), "hitbox": Rect2(30, -200, 120, 70), "hit": "b_punch"},
			{"active": Vector2(0.22, 0.27), "hitbox": Rect2(30, -200, 120, 70), "hit": "b_punch"},
			{"active": Vector2(0.32, 0.37), "hitbox": Rect2(30, -200, 120, 70), "hit": "b_punch"},
			{"active": Vector2(0.48, 0.58), "hitbox": Rect2(20, -230, 150, 120), "hit": "b_punch_last"},
		],
		"end": 0.95, "lunge": [[0.12, Vector2(200, 0)], [0.22, Vector2(140, 0)], [0.32, Vector2(140, 0)], [0.47, Vector2(260, 0)]],
		"trail": ["hand_f", "hand_b"],
	},
	"b1_charge": {
		"keys": [[0.0, "_from"], [0.10, "heavy_charge", "slow"], [0.14, "dash", "snap"], [0.70, "dash", "linear"], [0.95, "land", "settle"]],
		"active": Vector2(0.14, 0.70), "end": 0.95, "hitbox": Rect2(0, -200, 120, 190), "hit": "b_charge",
		"sustain": [0.14, 0.70, Vector2(1050, 0)], "trail": ["hand_f", "foot_b"],
	},
	"b_summon": {
		"keys": [[0.0, "_from"], [0.25, "heavy_charge", "slow"], [0.35, "super_burst", "snap"], [0.80, "super_burst", "linear"], [1.0, "guard", "settle"]],
		"hits": [], "end": 1.0, "events": [[0.40, "summon"]],
	},
	# ================= Boss 2 雙棍手 =================
	"b2_combo": {
		"keys": [[0.0, "_from"], [0.10, "jab2_antic", "slow"], [0.14, "jab2_hit", "snap"], [0.24, "jab1_antic", "linear"], [0.28, "jab1_hit", "snap"],
				 [0.40, "spin_antic", "slow"], [0.46, "spin_mid", "linear", "flip"], [0.50, "spin_hit", "snap"], [0.62, "spin_hit", "linear"], [0.95, "guard", "settle"]],
		"hits": [
			{"active": Vector2(0.13, 0.19), "hitbox": Rect2(20, -210, 210, 70), "hit": "b_stick"},
			{"active": Vector2(0.27, 0.33), "hitbox": Rect2(20, -190, 220, 70), "hit": "b_stick"},
			{"active": Vector2(0.49, 0.58), "hitbox": Rect2(10, -240, 230, 160), "hit": "b_stick_last"},
		],
		"end": 0.95, "lunge": [[0.12, Vector2(160, 0)], [0.26, Vector2(160, 0)], [0.48, Vector2(220, 0)]],
		"trail": ["hand_f", "hand_b"],
	},
	"b2_cleave": {
		"keys": [[0.0, "_from"], [0.22, "heavy_charge", "slow"], [0.30, "jump", "snap"], [0.55, "spin_antic", "slow"], [0.62, "dive", "snap"], [1.10, "dive", "linear"], [1.2, "land", "settle"]],
		"active": Vector2(0.60, 1.10), "end": 1.2, "air": true, "hitbox": Rect2(-20, -170, 200, 190), "hit": "b_cleave",
		"lunge": [[0.24, Vector2(380, -1050)]], "sustain": [0.60, 1.10, Vector2(260, 1500)], "trail": ["hand_f", "hand_b"],
	},
	"b2_whirl": {
		"keys": [[0.0, "_from"], [0.30, "spin_antic", "slow"], [0.40, "spin_mid", "linear", "flip"], [0.50, "spin_hit", "linear"], [0.60, "spin_mid", "linear", "flip"],
				 [0.70, "spin_hit", "linear"], [0.80, "spin_mid", "linear", "flip"], [0.90, "spin_hit", "linear"], [1.0, "spin_mid", "linear", "flip"], [1.10, "spin_hit", "linear"], [1.4, "guard", "settle"]],
		"hits": [
			{"active": Vector2(0.36, 0.46), "hitbox": Rect2(-200, -230, 400, 230), "hit": "b_whirl"},
			{"active": Vector2(0.56, 0.66), "hitbox": Rect2(-200, -230, 400, 230), "hit": "b_whirl"},
			{"active": Vector2(0.76, 0.86), "hitbox": Rect2(-200, -230, 400, 230), "hit": "b_whirl"},
			{"active": Vector2(0.96, 1.08), "hitbox": Rect2(-210, -240, 420, 240), "hit": "b_stick_last"},
		],
		"end": 1.4, "sustain": [0.36, 1.08, Vector2(140, 0)], "trail": ["hand_f", "hand_b", "foot_f"],
	},
}
