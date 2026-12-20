extends RefCounted
## 雜兵控制來源（街頭模式）：只回傳與玩家相同格式的輸入字典，透過同一套角色/招式系統行動。
## 狀態：enter（進場）→ hover（沒有攻擊權杖時在玩家周圍游走、保持距離、包夾）→ attack（拿到權杖才出手）→ cooldown。
## 攻擊權杖由 street.gd 管理，同時最多 StreetData.MAX_ATTACKERS 名敵人主動攻擊。

var type := "grunt"
var cfg: Dictionary
var ai: Dictionary
var street: Node               # 提供 request_token / release_token / bounds
var f: Node2D
var mode := "enter"
var mode_t := 0.0
var side := 1                  # 包夾：站在玩家的哪一側（1 = 右）
var hover_dist := 220.0
var has_token := false
var token_t := 0.0
var step := 0
var hold_t := 0.0
var hist: Array = []
var clock := 0.0
var jitter := 0.0
var attacks := 0               # 測試用
var press_t := 0.0             # 按下攻擊鍵後經過的時間（遇到打擊停頓時招式會晚一點才開始）
# ---- M08 ----
var counter_pending := false   # 菁英「反擊」：受擊結束後立刻反擊（不需權杖）
var counters := 0              # 測試用
var hop_t := 0.0               # 快速型：後跳中
var guard_flip_t := 0.0        # 防禦型：偶爾放開防禦重新面向玩家
var warned := 0                # 測試用：預警次數

func _init(t := "grunt", s: Node = null) -> void:
	type = t
	cfg = StreetData.ENEMIES[t]
	ai = cfg.ai
	street = s
	hover_dist = randf_range(ai.hover.x, ai.hover.y)

func _observe(opp: Node2D) -> Dictionary:
	clock += street.get_physics_process_delta_time() if street else 1.0 / 60.0
	hist.append({"t": clock, "x": opp.global_position.x, "atk": opp.state == "attack"})
	var target: float = clock - float(ai.reaction)
	var o: Dictionary = hist[0]
	for h in hist:
		if h.t <= target: o = h
		else: break
	while hist.size() > 2 and hist[1].t <= target: hist.pop_front()
	return o

func _release() -> void:
	if has_token and street: street.release_token(self)
	has_token = false

func _toward(x: float, speed_ok := true) -> Dictionary:
	var dx: float = x - f.global_position.x
	if absf(dx) < 12.0: return {}
	# 雜兵走比較慢：用間歇按方向鍵模擬較低速度
	if speed_ok and randf() > float(cfg.speed_mul): return {}
	return {"left": dx < 0, "right": dx > 0}

func get_input(fighter: Node2D, dt: float) -> Dictionary:
	f = fighter
	var opp: Node2D = f.opponent
	if opp == null or street == null: return {}
	var obs := _observe(opp)
	if f.state in f.HURT_STATES or f.ko:
		f.telegraph_t = 0.0
		if mode == "counter": mode = "cooldown"; mode_t = 0.5
		_release()
		if mode == "attack": mode = "cooldown"; mode_t = randf_range(ai.cooldown.x, ai.cooldown.y)
		return {}
	mode_t -= dt
	var b: Vector2 = street.bounds()
	var x: float = f.global_position.x
	if hop_t > 0:                                     # M08：快速型後跳
		hop_t -= dt
		var away := -1 if obs.x > x else 1
		return {"left": away < 0, "right": away > 0}
	if counter_pending and mode != "enter" and f.is_on_floor() and f.state != "attack":
		counter_pending = false
		mode = "counter"; hold_t = float(street_counter_warn(f)); f.telegraph_t = hold_t
		counters += 1; warned += 1
		return {}
	match mode:
		"enter":
			# 從畫面外走進鎖定範圍
			if x > b.x + 60 and x < b.y - 60:
				mode = "hover"; street.on_mob_entered(f)
				return {}
			return {"left": x > b.y - 60, "right": x < b.x + 60}
		"cooldown":
			if mode_t <= 0: mode = "hover"
			return _hover(obs, b)
		"hover":
			if not has_token and street.request_token(self):
				has_token = true; token_t = 0.0
				mode = "attack"; step = 0; hold_t = 0.0
				attacks += 1
				return {}
			return _hover(obs, b)
		"counter":
			hold_t -= dt
			if hold_t > 0: return {}
			mode = "cooldown"; mode_t = randf_range(ai.cooldown.x, ai.cooldown.y)
			return {"move": str(ai.get("move", "e_shove")) if ai.get("move", "") != "throw" else "e_shove"}
		"attack":
			token_t += dt
			if token_t > StreetData.TOKEN_TIMEOUT and f.state != "attack":
				_end_attack(); return {}          # 出招中不歸還，避免同時超過上限名敵人在出招
			return _attack(obs, dt)
	return {}

## 沒有權杖：站在玩家指定一側的距離帶上游走（左右各分配，達成包夾），不擠成一團。
func street_counter_warn(_f) -> float:
	var aff: Dictionary = EliteData.AFFIXES.get(str(_f.get_meta("affix", "")), {})
	return float(aff.get("warn", 0.2))

func _hover(obs: Dictionary, b: Vector2) -> Dictionary:
	var dist: float = absf(obs.x - f.global_position.x)
	match str(ai.style):
		"guard":                                            # 防禦型：靠近時一直舉防禦，偶爾放開重新面向玩家
			guard_flip_t -= f.get_physics_process_delta_time()
			if dist < float(ai.guard_range) and f.is_on_floor():
				if guard_flip_t <= 0:
					guard_flip_t = randf_range(1.0, 1.8); return {}
				if dist > float(ai.hover.y): return _toward(obs.x).merged({"guard": false})
				return {"guard": true}
		"thrower":                                          # 投擲型：太近就後退
			if dist < float(ai.min_dist):
				return _toward(f.global_position.x + signf(f.global_position.x - obs.x) * 200.0, false)
		"fast":                                             # 快速型：玩家出招時後跳閃避
			if obs.atk and dist < 240 and randf() < float(ai.evade) and f.is_on_floor():
				hop_t = 0.28
				return {"jump": true}
	jitter += randf_range(-1, 1) * 4.0
	jitter = clampf(jitter, -50, 50)
	var target: float = clampf(obs.x + side * hover_dist + jitter, b.x + 40, b.y - 40)
	var dx: float = target - f.global_position.x
	if absf(dx) < 25: return {}
	return _toward(target)

func _attack(obs: Dictionary, dt: float) -> Dictionary:
	var dist: float = absf(obs.x - f.global_position.x)
	press_t += dt
	var settled := press_t > 0.25        # 按下後至少等一下才判定「招式已結束」
	if ai.has("warn"): return _attack_warned(obs, dist, dt, settled)      # M08：新敵人（出手前預警）
	if ai.style == "melee":
		if step == 0:
			if dist > float(ai.reach):
				return _toward(obs.x, false)
			if f.state == "attack": return {}
			step = 1; press_t = 0.0
			return {"light": true}
		# 第二拳：在取消時間窗內按，依 combo 機率
		if step == 1 and f.state == "attack" and f.move_name == "jab1":
			var w: Vector2 = Feel.CANCEL["jab1"]
			if f.move_t >= w.x + 0.03:
				step = 2
				if randf() < float(ai.combo): return {"light": true}
			return {}
		if f.state != "attack" and settled: _end_attack()
		return {}
	else:
		# 衝撞型：保持在遠距離 → 面向玩家蓄力 → 放開飛踢衝過去
		if step == 0:
			if dist > float(ai.reach) + 60: return _toward(obs.x, false)
			if dist < 180: return _toward(f.global_position.x + (f.global_position.x - obs.x), false)   # 太近先拉開
			if f.state == "attack" or not f.is_on_floor(): return {}
			step = 1; press_t = 0.0
			hold_t = randf_range(ai.charge.x, ai.charge.y)
			return {"heavy": true, "heavy_held": true}
		if step == 1:
			hold_t -= dt
			if hold_t > 0 and f.state == "attack": return {"heavy_held": true}
			step = 2
			return {}
		if f.state != "attack" and f.is_on_floor() and settled: _end_attack()
		return {}

func _end_attack() -> void:
	_release()
	if f:
		f.pending_light = 0.0; f.pending_heavy = 0.0     # 清掉還沒出手的緩衝輸入（沒有權杖不能出招）
	mode = "cooldown"
	mode_t = randf_range(ai.cooldown.x, ai.cooldown.y)
	side = -side if randf() < 0.35 else side      # 偶爾換邊，繼續包夾
	hover_dist = randf_range(ai.hover.x, ai.hover.y)

## M08：新敵人的出手流程：接近到距離 → 預警（閃光＋「!」，站著不動）→ 出招 → 收招（快速型會後跳）。
func _attack_warned(obs: Dictionary, dist: float, dt: float, settled: bool) -> Dictionary:
	match step:
		0:
			var reach := float(ai.reach)
			if ai.style == "thrower":
				if dist < float(ai.min_dist): return _toward(f.global_position.x + signf(f.global_position.x - obs.x) * 200.0, false)
				if dist > reach: return _toward(obs.x, false)
			elif dist > reach:
				return _toward(obs.x, false)
			if f.state == "attack" or not f.is_on_floor(): return {}
			var dx: float = obs.x - f.global_position.x
			if (dx > 0) != (f.facing > 0): return {"left": dx < 0, "right": dx > 0}      # 先轉向
			step = 1; hold_t = float(ai.warn); f.telegraph_t = hold_t; warned += 1
			return {}
		1:
			hold_t -= dt
			if hold_t > 0: return {}
			step = 2; press_t = 0.0
			return {"move": str(ai.move)}
		_:
			if f.state != "attack" and settled:
				if ai.style == "fast": hop_t = 0.35
				_end_attack()
			return {}
