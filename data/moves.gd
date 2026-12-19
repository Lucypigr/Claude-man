class_name Moves
## 招式資料。新增招式只需在這裡加一筆，並在 poses.gd 加姿勢。
## keys:   [時間, 姿勢名, 插值曲線, (選填)"flip"]；第一格固定 [0, "_from"] = 出招前的姿勢。
##         曲線：slow=預備（慢）、snap=出招（極快）、settle=收招（減速）、linear。
## active: 攻擊判定啟用的時間區間；hitbox: 面向右時的判定框（腳底為原點）。
## hit:    引用 Feel.HIT 的命中手感；next: 時間窗內按輕攻擊接的下一招（時間窗在 Feel.CANCEL）。
## lunge:  [時間, 速度]，在該時間設定位移速度（x 乘面向；y 非 0 才設定）。
## charge: 蓄力，於 hold_at 停住直到放開按鍵或蓄滿。
## trail:  出招時留下拖尾的肢體末端。
const DATA := {
	"jab1": {
		"keys": [[0.0, "_from"], [0.08, "jab1_antic", "slow"], [0.105, "jab1_hit", "snap"],
				 [0.17, "jab1_hit", "linear"], [0.38, "guard", "settle"]],
		"active": Vector2(0.095, 0.16), "end": 0.38,
		"hitbox": Rect2(40, -175, 80, 44), "hit": "light", "next": "jab2",
		"lunge": [[0.09, Vector2(170, 0)]], "trail": ["hand_f"],
	},
	"jab2": {
		"keys": [[0.0, "_from"], [0.07, "jab2_antic", "slow"], [0.095, "jab2_hit", "snap"],
				 [0.17, "jab2_hit", "linear"], [0.40, "guard", "settle"]],
		"active": Vector2(0.085, 0.16), "end": 0.40,
		"hitbox": Rect2(40, -180, 90, 46), "hit": "light2", "next": "spin",
		"lunge": [[0.08, Vector2(200, 0)]], "trail": ["hand_b"],
	},
	"spin": {
		"keys": [[0.0, "_from"], [0.10, "spin_antic", "slow"], [0.16, "spin_mid", "linear", "flip"],
				 [0.185, "spin_hit", "snap"], [0.27, "spin_hit", "linear"], [0.56, "guard", "settle"]],
		"active": Vector2(0.17, 0.26), "end": 0.56,
		"hitbox": Rect2(25, -215, 120, 110), "hit": "finisher", "next": "",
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
}

static func get_move(name: String) -> Dictionary:
	return DATA.get(name, {})
