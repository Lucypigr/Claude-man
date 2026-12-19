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
}

# ---- 連擊取消時間窗（招式內時間，Vector2(開始, 結束)） ----
const CANCEL := {
	"jab1": Vector2(0.15, 0.38),
	"jab2": Vector2(0.14, 0.40),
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
