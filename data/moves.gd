class_name Moves
## 招式資料。新增招式只需在這裡加一筆，並在 poses.gd 加姿勢。
## keys:   [時間, 姿勢名, 插值曲線, (選填)"flip"]；第一格固定 [0, "_from"] = 出招前的姿勢。
##         曲線：slow=預備（慢）、snap=出招（極快）、settle=收招（減速）、linear。
## active: 攻擊判定啟用的時間區間；hitbox: 面向右時的判定框（腳底為原點）。
## hit:    引用 Feel.HIT 的命中手感；next: 時間窗內按輕攻擊接的下一招（時間窗在 Feel.CANCEL）。
## lunge:  [時間, 速度]，在該時間設定位移速度（x 乘面向；y 非 0 才設定）。
## charge: 蓄力，於 hold_at 停住直到放開按鍵或蓄滿。
## trail:  出招時留下拖尾的肢體末端；trail_life 可覆寫拖尾長度。
## ---- M02 擴充欄位 ----
## hits:   多段招式，每段 {active, hitbox, hit} 獨立判定（沒有 hits 時用 active/hitbox/hit 當單段）。
## next_up / next_heavy: 時間窗內按 上+J / K 接的招式。
## air:    空中招式，落地立即中斷。 sustain: [開始, 結束, 速度] 期間維持速度（衝刺斬、下砸）。
## slowmo: [[開始, 結束, 倍率]] 放慢；dim: 畫面變暗。 cost: 需要的能量。
const DATA := {
	"jab1": {
		"keys": [[0.0, "_from"], [0.08, "jab1_antic", "slow"], [0.105, "jab1_hit", "snap"],
				 [0.17, "jab1_hit", "linear"], [0.38, "guard", "settle"]],
		"active": Vector2(0.095, 0.16), "end": 0.38,
		"hitbox": Rect2(40, -175, 80, 44), "hit": "light", "next": "jab2", "next_up": "launcher",
		"lunge": [[0.09, Vector2(170, 0)]], "trail": ["hand_f"],
	},
	"jab2": {
		"keys": [[0.0, "_from"], [0.07, "jab2_antic", "slow"], [0.095, "jab2_hit", "snap"],
				 [0.17, "jab2_hit", "linear"], [0.40, "guard", "settle"]],
		"active": Vector2(0.085, 0.16), "end": 0.40,
		"hitbox": Rect2(40, -180, 90, 46), "hit": "light2", "next": "spin", "next_up": "launcher",
		"lunge": [[0.08, Vector2(200, 0)]], "trail": ["hand_b"],
	},
	"spin": {
		"keys": [[0.0, "_from"], [0.10, "spin_antic", "slow"], [0.16, "spin_mid", "linear", "flip"],
				 [0.185, "spin_hit", "snap"], [0.27, "spin_hit", "linear"], [0.56, "guard", "settle"]],
		"active": Vector2(0.17, 0.26), "end": 0.56,
		"hitbox": Rect2(25, -215, 120, 110), "hit": "finisher", "next": "", "next_up": "launcher",
		"lunge": [[0.15, Vector2(260, 0)]], "trail": ["foot_f"],
	},
	"heavy": {
		"keys": [[0.0, "_from"], [0.12, "heavy_charge", "slow"], [0.16, "flykick", "snap"],
				 [0.42, "flykick", "linear"], [0.62, "fall", "settle"]],
		"charge": {"hold_at": 0.12},
		"active": Vector2(0.14, 0.42), "end": 0.62,
		"hitbox": Rect2(30, -150, 120, 70), "hit": "heavy", "next": "",
		"lunge": [[0.125, Vector2(820, -420)]], "trail": ["foot_f", "foot_b"],
	},

	# ================= M02 =================
	"launcher": {
		"keys": [[0.0, "_from"], [0.09, "launch_antic", "slow"], [0.12, "launch_hit", "snap"],
				 [0.22, "launch_hit", "linear"], [0.46, "guard", "settle"]],
		"active": Vector2(0.105, 0.20), "end": 0.46,
		"hitbox": Rect2(10, -300, 95, 260), "hit": "launcher",
		"lunge": [[0.10, Vector2(120, 0)]], "trail": ["hand_f"],
	},
	"air1": {
		"keys": [[0.0, "_from"], [0.05, "air_antic", "slow"], [0.075, "air_punch", "snap"],
				 [0.14, "air_punch", "linear"], [0.30, "fall", "settle"]],
		"active": Vector2(0.065, 0.14), "end": 0.30, "air": true,
		"hitbox": Rect2(10, -230, 125, 210), "hit": "air_light", "next": "air2", "next_heavy": "slam",
		"trail": ["hand_f"],
	},
	"air2": {
		"keys": [[0.0, "_from"], [0.05, "air_antic2", "slow"], [0.075, "air_kick", "snap"],
				 [0.14, "air_kick", "linear"], [0.30, "fall", "settle"]],
		"active": Vector2(0.065, 0.14), "end": 0.30, "air": true,
		"hitbox": Rect2(10, -200, 130, 200), "hit": "air_light", "next": "air3", "next_heavy": "slam",
		"trail": ["foot_f"],
	},
	"air3": {
		"keys": [[0.0, "_from"], [0.08, "spin_antic", "slow"], [0.12, "spin_mid", "linear", "flip"],
				 [0.145, "spin_hit", "snap"], [0.22, "spin_hit", "linear"], [0.36, "fall", "settle"]],
		"active": Vector2(0.13, 0.22), "end": 0.36, "air": true,
		"hitbox": Rect2(0, -240, 145, 240), "hit": "air_last", "next": "", "next_heavy": "slam",
		"trail": ["foot_f"],
	},
	"slam": {
		"keys": [[0.0, "_from"], [0.10, "dive_antic", "slow"], [0.14, "dive", "snap"],
				 [0.70, "dive", "linear"], [0.80, "land", "settle"]],
		"active": Vector2(0.12, 0.70), "end": 0.80, "air": true,
		"hitbox": Rect2(0, -120, 120, 130), "hit": "slam",
		"sustain": [0.12, 0.70, Vector2(520, 1300)], "trail": ["foot_f", "foot_b"],
	},
	"dash_slash": {
		"keys": [[0.0, "_from"], [0.04, "slash_antic", "slow"], [0.07, "slash_hit", "snap"],
				 [0.24, "slash_hit", "linear"], [0.46, "guard", "settle"]],
		"active": Vector2(0.05, 0.24), "end": 0.46,
		"hitbox": Rect2(-40, -200, 150, 180), "hit": "dash_slash",
		"sustain": [0.05, 0.24, Vector2(Feel.DASH_SLASH_SPEED, 0)],
		"trail": ["hand_f", "hand_b", "foot_f"], "trail_life": Feel.DASH_SLASH_TRAIL_LIFE,
	},
	"super": {
		"cost": Feel.METER_MAX, "dim": true,
		"slowmo": [[0.0, 0.16, 0.3], [0.62, 0.74, 0.35]],
		"keys": [[0.0, "_from"], [0.16, "heavy_charge", "slow"],
				 [0.19, "jab1_hit", "snap"], [0.23, "jab2_antic", "linear"], [0.26, "jab2_hit", "snap"],
				 [0.30, "jab1_antic", "linear"], [0.33, "jab1_hit", "snap"], [0.37, "air_antic2", "linear"],
				 [0.40, "air_kick", "snap"], [0.44, "spin_mid", "linear", "flip"], [0.47, "spin_hit", "snap"],
				 [0.58, "heavy_charge", "slow"], [0.63, "super_burst", "snap"], [0.80, "super_burst", "linear"],
				 [1.05, "guard", "settle"]],
		"hits": [
			{"active": Vector2(0.18, 0.22), "hitbox": Rect2(20, -260, 130, 260), "hit": "super_hit"},
			{"active": Vector2(0.25, 0.29), "hitbox": Rect2(20, -270, 130, 270), "hit": "super_hit"},
			{"active": Vector2(0.32, 0.36), "hitbox": Rect2(20, -280, 130, 280), "hit": "super_hit"},
			{"active": Vector2(0.39, 0.43), "hitbox": Rect2(20, -290, 140, 290), "hit": "super_hit"},
			{"active": Vector2(0.46, 0.51), "hitbox": Rect2(0, -300, 150, 300), "hit": "super_hit"},
			{"active": Vector2(0.62, 0.70), "hitbox": Rect2(-170, -360, 360, 370), "hit": "super_final"},
		],
		"end": 1.05,
		"lunge": [[0.17, Vector2(380, 0)], [0.25, Vector2(120, 0)], [0.32, Vector2(120, 0)], [0.39, Vector2(120, 0)]],
		"trail": ["hand_f", "hand_b", "foot_f", "foot_b"],
	},
}

## 取得招式資料，並把單段招式整理成 hits 陣列。
static func get_move(name: String) -> Dictionary:
	var m: Dictionary = DATA.get(name, EnemyMoves.DATA.get(name, {})).duplicate()     # M08：敵人/Boss 招式在 EnemyMoves
	if m.is_empty(): return m
	if not m.has("hits"):
		m["hits"] = [{"active": m.active, "hitbox": m.hitbox, "hit": m.hit}]
	var a := Vector2(99, -1)
	for h in m.hits:
		a.x = minf(a.x, h.active.x); a.y = maxf(a.y, h.active.y)
	m["active"] = a      # 整招的判定涵蓋範圍（拖尾、殘影用）
	return m

## M08：命中手感（玩家用 Feel.HIT，敵人/Boss 專用的在 EnemyMoves.HIT）。
static func hit_profile(hit_name: String) -> Dictionary:
	return Feel.HIT[hit_name] if Feel.HIT.has(hit_name) else EnemyMoves.HIT[hit_name]
