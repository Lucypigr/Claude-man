class_name Feel
## ★ 所有手感參數集中在這裡調整 ★
## 時間單位：秒；距離：像素；速度：像素/秒。

# sfx：命中音效名稱（scripts/audio.gd 的 SFX）
# recoil：命中時攻擊方的反彈速度（x 為反方向），讓飛踢踢中後彈回而不是穿過去。
# ---- 命中手感：每招透過 "hit" 欄位引用這裡的設定 ----
const HIT := {
	"light":    {"damage": 6,  "hitstop": 0.06, "shake": 5.0,  "knockback": Vector2(240, 0),    "launch": false, "sparks": 10, "sfx": "hit_light"},
	"light2":   {"damage": 7,  "hitstop": 0.07, "shake": 6.0,  "knockback": Vector2(300, 0),    "launch": false, "sparks": 12, "sfx": "hit_light"},
	"finisher": {"damage": 12, "hitstop": 0.10, "shake": 11.0, "knockback": Vector2(620, -620), "launch": true,  "sparks": 20, "recoil": Vector2(-120, -200), "sfx": "hit_heavy"},
	"heavy":    {"damage": 18, "hitstop": 0.12, "shake": 15.0, "knockback": Vector2(900, -680), "launch": true,  "sparks": 26, "recoil": Vector2(-220, -320), "sfx": "hit_heavy"},
	# ---- M02 ----
	"launcher":  {"damage": 9, "hitstop": 0.09, "shake": 8.0,  "knockback": Vector2(40, -1120), "launch": true, "sparks": 18, "chase": true, "sfx": "hit_launcher"},
	"air_light": {"damage": 5, "hitstop": 0.06, "shake": 4.0,  "knockback": Vector2(60, -90),   "launch": false, "sparks": 10, "hang": true, "sfx": "hit_light"},
	"air_last":  {"damage": 8, "hitstop": 0.08, "shake": 7.0,  "knockback": Vector2(160, -160), "launch": false, "sparks": 14, "hang": true, "sfx": "hit_heavy"},
	"slam":      {"damage": 14, "hitstop": 0.12, "shake": 16.0, "knockback": Vector2(220, 1500), "launch": true, "sparks": 24, "slam": true, "sfx": "hit_slam"},
	"dash_slash":{"damage": 10, "hitstop": 0.08, "shake": 9.0,  "knockback": Vector2(260, -320), "launch": true, "sparks": 18, "sfx": "hit_heavy"},
	"super_hit": {"damage": 4, "hitstop": 0.04, "shake": 5.0,  "knockback": Vector2(60, -260),  "launch": true, "sparks": 10, "hang": true, "ignore_limit": true, "meter": 0, "super": true, "sfx": "hit_super"},
	"super_final":{"damage": 25, "hitstop": 0.20, "shake": 24.0, "knockback": Vector2(1100, -900), "launch": true, "sparks": 40, "meter": 0, "super": true, "sfx": "hit_super_final"},
	# ---- M06：街頭模式，被擊飛的敵人撞到其他敵人 ----
	"bump":      {"damage": 4, "hitstop": 0.04, "shake": 4.0, "knockback": Vector2(320, -260), "launch": true, "sparks": 10, "sfx": "hit_light", "meter": 3},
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
const INPUT_BUFFER := 0.13       # M05：約 8 影格（原 0.08）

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
const LAND_TIME := 0.06           # M05：落地姿勢縮短（原 0.09；落地不鎖操作）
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
const AIR_HANG_TIME := 0.26        # 空中命中後的滯空時間（雙方）。M05：0.32→0.26 減少飄浮感
const AIR_HANG_GRAVITY := 0.20     # 滯空時的重力倍率。M05：0.12→0.20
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

# ================= M03：AI 對手與 1v1 對戰 =================
# ---- 角色受擊 ----
const FIGHTER_HP := 150
const HITSTUN := 0.30              # 地面受擊硬直（可在 HIT 內用 "stun" 覆寫）
const DOWN_TIME := 0.55            # 倒地時間
const GETUP_TIME := 0.35           # 起身時間（期間無敵）
const METER_GAIN_ON_HURT := 0.5    # 被打時獲得攻擊方能量的倍率
const BODY_PUSH_DIST := 46.0       # 雙方身體最小距離（互推）

# ---- 防禦 ----
const GUARD_DAMAGE := 0.15         # 一般招被防住時的傷害倍率
const GUARD_SUPER_DAMAGE := 0.40   # 必殺被防住時的傷害倍率（削血較多）
const GUARD_PUSHBACK := 260.0      # 防禦後退速度
const GUARD_STUN := 0.18           # 防禦硬直
const GUARD_HITSTOP := 0.05
const GUARD_SHAKE := 2.5

# ---- 回合 ----
const ROUND_TIME := 60.0
const ROUNDS_TO_WIN := 2           # 三戰兩勝
const ROUND_INTRO_TIME := 1.4      # 「ROUND N / FIGHT」期間不能操作
const ROUND_END_TIME := 2.4        # KO/TIME 文字顯示到下一回合的時間
const KO_SLOWMO := 0.3             # KO 慢動作倍率
const KO_SLOWMO_TIME := 1.1        # KO 慢動作持續（實際秒數）
## 平手規則：同時歸零或時間到同血量 → 雙方各得 1 勝；若因此雙方同時達到勝場 → 比賽平手。

# ---- AI 難度（只調整這些參數） ----
## reaction：看到玩家狀態的延遲秒數；think：多久重新決策一次；guard：玩家出招時防禦機率；
## combo：連段每一段繼續接下去的機率；mistake：決策失誤（發呆/揮空）機率；aggro：主動進攻傾向；
## super：能量滿且距離合適時放必殺的機率；evade：近身時後跳/衝刺閃避機率；chase：上挑命中後追擊的機率。
const AI := {
	"easy":   {"reaction": 0.50, "think": 0.38, "guard": 0.12, "combo": 0.30, "mistake": 0.30, "aggro": 0.50, "super": 0.25, "evade": 0.05, "chase": 0.3},
	"normal": {"reaction": 0.20, "think": 0.18, "guard": 0.66, "combo": 0.80, "mistake": 0.06, "aggro": 0.72, "super": 0.65, "evade": 0.14, "chase": 0.75},
	"hard":   {"reaction": 0.15, "think": 0.13, "guard": 0.82, "combo": 0.93, "mistake": 0.03, "aggro": 0.85, "super": 0.95, "evade": 0.20, "chase": 0.95},
}

# ================= M05：平衡與手感 =================
# ---- 連段傷害遞減與上限 ----
const COMBO_SCALE_START := 3        # 連段第幾下開始遞減
const COMBO_SCALE_STEP := 0.10      # 之後每多一下傷害倍率再減多少
const COMBO_SCALE_MIN := 0.30       # 最低倍率
const COMBO_DAMAGE_CAP := 0.40      # 單一連段傷害上限（佔最大血量比例，含必殺）
## 回傳第 n 下（從 1 起算）的傷害倍率。
static func combo_scale(n: int) -> float:
	if n < COMBO_SCALE_START: return 1.0
	return maxf(COMBO_SCALE_MIN, 1.0 - COMBO_SCALE_STEP * float(n - COMBO_SCALE_START + 1))

# ---- 防禦硬直（依招式；沒列的用 GUARD_STUN） ----
## 目標：輕攻擊被防約 -2～-4 影格（大致安全），重攻擊、上挑、衝刺斬、必殺被防有明確破綻。
const BLOCKSTUN := {
	"light": 0.24, "light2": 0.24, "finisher": 0.18, "launcher": 0.14, "heavy": 0.12,
	"dash_slash": 0.12, "slam": 0.16, "super_hit": 0.20, "super_final": 0.10,
}
# ---- 起身 ----
const WAKEUP_INVULN := 0.12         # 起身完成後額外的無敵時間，避免被貼身壓制
# ---- 手感 ----
const FALL_GRAVITY_MUL := 1.2       # 角色下落時的重力倍率（較俐落，減少飄浮感）
const TURN_ON_CANCEL := true        # 連段取消時立即轉向對手（減少轉向延遲）
