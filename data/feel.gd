class_name Feel
## ★ 所有手感參數集中在這裡調整 ★
## 時間單位：秒；距離：像素；速度：像素/秒。

# recoil：命中時攻擊方的反彈速度（x 為反方向），讓飛踢踢中後彈回而不是穿過去。
# ---- 命中手感：每招透過 "hit" 欄位引用這裡的設定 ----
const HIT := {
	"light":    {"damage": 6,  "hitstop": 0.06, "shake": 5.0,  "knockback": Vector2(240, 0),    "launch": false, "sparks": 10},
	"light2":   {"damage": 7,  "hitstop": 0.07, "shake": 6.0,  "knockback": Vector2(300, 0),    "launch": false, "sparks": 12},
	"finisher": {"damage": 12, "hitstop": 0.10, "shake": 11.0, "knockback": Vector2(620, -620), "launch": true,  "sparks": 20, "recoil": Vector2(-120, -200)},
	"heavy":    {"damage": 18, "hitstop": 0.12, "shake": 15.0, "knockback": Vector2(900, -680), "launch": true,  "sparks": 26, "recoil": Vector2(-220, -320)},
	# ---- M02 ----
	"launcher":  {"damage": 9, "hitstop": 0.09, "shake": 8.0,  "knockback": Vector2(40, -1120), "launch": true, "sparks": 18, "chase": true},
	"air_light": {"damage": 5, "hitstop": 0.06, "shake": 4.0,  "knockback": Vector2(60, -90),   "launch": false, "sparks": 10, "hang": true},
	"air_last":  {"damage": 8, "hitstop": 0.08, "shake": 7.0,  "knockback": Vector2(160, -160), "launch": false, "sparks": 14, "hang": true},
	"slam":      {"damage": 14, "hitstop": 0.12, "shake": 16.0, "knockback": Vector2(220, 1500), "launch": true, "sparks": 24, "slam": true},
	"dash_slash":{"damage": 10, "hitstop": 0.08, "shake": 9.0,  "knockback": Vector2(260, -320), "launch": true, "sparks": 18},
	"super_hit": {"damage": 4, "hitstop": 0.04, "shake": 5.0,  "knockback": Vector2(60, -260),  "launch": true, "sparks": 10, "hang": true, "ignore_limit": true, "meter": 0},
	"super_final":{"damage": 25, "hitstop": 0.20, "shake": 24.0, "knockback": Vector2(1100, -900), "launch": true, "sparks": 40, "meter": 0},
}

# ---- 連擊取消時間窗（招式內時間，Vector2(開始, 結束)） ----
const CANCEL := {
	"jab1": Vector2(0.15, 0.38),
	"jab2": Vector2(0.14, 0.40),
	"spin": Vector2(0.30, 0.56),     # 只能被上挑取消（M02）
	"air1": Vector2(0.10, 0.30),
	"air2": Vector2(0.10, 0.30),
	"air3": Vector2(0.14, 0.36),     # 只能接下砸
}
## 輸入緩衝：時間窗開啟前多久按下仍算數。設 0 = 必須嚴格在時間窗內按。
const INPUT_BUFFER := 0.08

# ---- 重攻擊蓄力 ----
const HEAVY_CHARGE_MAX := 0.6      # 最長蓄力時間
const HEAVY_CHARGE_BONUS := 0.6    # 滿蓄力時傷害/擊退/震動的額外倍率

# ---- 畫面震動與受擊閃白 ----
const SHAKE_DECAY := 9.0           # 震動指數衰減速度（越大停得越快）
const FLASH_TIME := 0.09           # 閃白時間

# ---- 角色移動 ----
const GRAVITY := 2400.0
const RUN_SPEED := 430.0
const GROUND_ACCEL := 4200.0
const AIR_ACCEL := 2200.0
const JUMP_VELOCITY := -860.0
const LAND_TIME := 0.09
const DASH_SPEED := 1200.0
const DASH_TIME := 0.15
const DASH_COOLDOWN := 0.35
const ATTACK_FRICTION := 2600.0

# ---- 殘影 / 拖尾 ----
const TRAIL_LIFE := 0.12
const AFTERIMAGE_INTERVAL := 0.03
const AFTERIMAGE_LIFE := 0.16

# ---- 木樁 ----
const DUMMY_HP := 100
const DUMMY_RECOVER_DELAY := 0.7   # 倒地/受擊後多久開始回位
const DUMMY_RETURN_SPEED := 320.0
const DUMMY_FRICTION := 1800.0
const DUMMY_BOUNCE := 0.35         # 擊飛落地彈跳係數

# ================= M02：招式擴充與空中連段 =================
# ---- 上挑 / 追擊 ----
const UP_ATTACK_GRACE := 0.06      # 按 W 後延遲多久才起跳，期間按 J 會變成上挑（空白鍵跳躍不延遲）
const CHASE_WINDOW := 0.55         # 上挑命中後多久內按跳躍可追擊
const CHASE_MAX_VELOCITY := -1350.0
const CHASE_HOMING_TIME := 0.35    # 追擊時水平方向約幾秒追上目標

# ---- 空中滯空與上限 ----
const AIR_HANG_TIME := 0.32        # 空中命中後的滯空時間（雙方）
const AIR_HANG_GRAVITY := 0.12     # 滯空時的重力倍率
const AIR_HANG_POP := -90.0        # 滯空開始時給的微小上升速度
const AIR_JUGGLE_LIMIT := 7        # 同一次滯空最多被打幾下仍有滯空效果，超過就正常掉落
const JUGGLE_DROP_SPEED := 350.0   # 超過上限後的最低下墜速度
const AIR_LIGHT_MAX := 3           # 一次跳躍內的空中輕攻擊段數

# ---- 下砸 ----
const SLAM_BOUNCE := 0.55          # 被砸地後的反彈係數（只彈一次）

# ---- 衝刺斬 ----
const DASH_SLASH_SPEED := 1550.0
const DASH_SLASH_TRAIL_LIFE := 0.35

# ---- 必殺技 ----
const METER_MAX := 100.0
const METER_GAIN := 7.0            # 每次命中的預設能量（可在 HIT 內用 "meter" 覆寫）
const SUPER_DIM := 0.62            # 必殺期間畫面變暗程度
