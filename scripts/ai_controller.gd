extends RefCounted
## AI 控制來源：狀態機（接近、保持距離、攻擊/連段、防禦、閃避、受擊、倒地起身）。
## 只回傳與玩家相同格式的輸入字典，經由同一套角色/招式系統出招。
## 對手狀態只能看到 reaction 秒以前的快照（不能瞬間反應），難度參數集中在 Feel.AI。

const PLANS := {
	"jabs":     ["jab1", "jab2", "spin"],
	"route":    ["jab1", "jab2", "launcher", "chase", "air1", "air2", "air3", "slam"],
	"launch":   ["launcher", "chase", "air1", "air2", "slam"],
	"poke":     ["jab1"],
	"heavy":    ["heavy"],
	"slash":    ["dash_slash"],
	"super":    ["super"],
}

var difficulty := "normal"
var p: Dictionary
var f: Node2D                 # 自己控制的角色
var mode := "approach"        # approach, space, combo, guard, evade, idle, hurt
var mode_t := 0.0
var think_t := 0.0
var clock := 0.0
var hist: Array = []          # [{t, snap}]
var plan: Array = []
var plan_name := ""
var plan_i := 0
var plan_t := 0.0
var recent: Array = []        # 最近用過的招式組合，避免一直重複
var heavy_hold := 0.0
var dash_then_light := false
var want_dash := false
var stuck_t := 0.0
var last_x := 0.0
var _blocks_seen := 0
var _punish_plan := ""
var _press_hist: Array = []   # M05：最近看到（有延遲）的對手是否在出招，用來判斷是否被連續壓制
var pressure := 0.0           # 0~1：對手最近 1.2 秒出招的比例        # M05：防住有破綻的招後，硬直一結束就反擊
var _punish_ready := false
var log_modes := {}           # 測試用：各狀態出現次數
var log_plans := {}

func _init(diff := "normal") -> void:
	set_difficulty(diff)

func set_difficulty(diff: String) -> void:
	difficulty = diff
	p = Feel.AI[diff]

func _snap(o: Node2D) -> Dictionary:
	var atk: bool = o.state == "attack"
	var recovering := false
	if atk and not o.move.is_empty():
		recovering = o.move_t > float(o.move.active.y)      # 出招判定已結束、正在收招（破綻）
	return {"x": o.global_position.x, "y": o.global_position.y, "state": o.state,
		"attacking": atk and not recovering, "recovering": recovering,
		"air": not o.is_on_floor(), "move": o.move_name}

func _observe() -> Dictionary:
	var target: float = clock - float(p.reaction)
	var obs: Dictionary = hist[0].snap
	for h in hist:
		if h.t <= target: obs = h.snap
		else: break
	while hist.size() > 2 and hist[1].t <= target: hist.pop_front()
	return obs

func _set_mode(m: String, t := 0.0) -> void:
	mode = m; mode_t = t
	log_modes[m] = log_modes.get(m, 0) + 1

func get_input(fighter: Node2D, dt: float) -> Dictionary:
	f = fighter
	var opp: Node2D = f.opponent
	if opp == null: return {}
	clock += dt
	hist.append({"t": clock, "snap": _snap(opp)})
	var obs := _observe()
	_press_hist.append(1.0 if (obs.attacking or obs.recovering) else 0.0)
	if _press_hist.size() > 72: _press_hist.pop_front()
	pressure = 0.0
	for v in _press_hist: pressure += v
	pressure /= maxf(_press_hist.size(), 1)
	if f.state in f.HURT_STATES:
		if mode != "hurt": _set_mode("hurt")
		plan = []
		return {}
	if mode == "hurt":
		_wakeup(obs)      # 受擊硬直結束/起身：依難度選擇防禦、閃避或搶攻
		if mode == "combo": return _run_combo(dt, obs)
	# 卡住偵測：長時間沒移動也沒出招 → 強制接近
	if absf(f.global_position.x - last_x) < 1.0 and f.state != "attack" and mode != "guard":
		stuck_t += dt
	else:
		stuck_t = 0.0
	last_x = f.global_position.x
	if stuck_t > 1.5 and mode != "combo":
		stuck_t = 0.0
		_set_mode("approach", 1.0)
		if absf(obs.x - f.global_position.x) < 120: return {"jump": true, "left": obs.x < f.global_position.x, "right": obs.x > f.global_position.x}
	_check_block_punish(opp)
	if _punish_plan != "" and f.stun_t <= 0 and f.state in ["idle", "run", "guard"]:
		var pp := _punish_plan
		_punish_plan = ""
		_start_plan(pp)
	if mode == "combo":
		return _run_combo(dt, obs)
	think_t -= dt
	mode_t -= dt
	if mode == "guard" and mode_t <= 0 and obs.attacking and absf(obs.x - f.global_position.x) < 240 and randf() < float(p.guard):
		mode_t = randf_range(0.25, 0.45)      # 對手還在連續出招 → 有機率繼續防
	if think_t <= 0 or (mode_t <= 0 and mode in ["guard", "evade", "idle"]):
		think_t = float(p.think) * randf_range(0.7, 1.3)
		_decide(obs)
		if mode == "combo": return _run_combo(dt, obs)
	return _run_mode(dt, obs)

## 剛恢復行動時的選擇（起身、硬直結束）。對手若還貼身出招，弱 AI 常被繼續壓制，強 AI 會防住或脫離。
func _wakeup(obs: Dictionary) -> void:
	var dist: float = absf(obs.x - f.global_position.x)
	think_t = float(p.think)
	if dist < 220:
		var r := randf()
		if r < float(p.guard): _set_mode("guard", randf_range(0.35, 0.6)); return
		r -= float(p.guard)
		if r < float(p.evade) * 2.0: _set_mode("evade", 0.35); return
		if randf() < float(p.aggro) * 0.5: _start_plan(_pick_plan({"poke": 1.5, "jabs": 1.5, "launch": 0.6})); return
	_set_mode("space", 0.2)

## 剛防住一招：依對手這招還要多久才能動、自己的防禦硬直與最快招式出招，判斷是否有確實反擊的破綻。
func _check_block_punish(opp: Node2D) -> void:
	if f.blocked_count <= _blocks_seen: return
	_blocks_seen = f.blocked_count
	_punish_ready = true
	if opp.state != "attack" or opp.move.is_empty(): return
	var remain: float = float(opp.move.end) - opp.move_t
	var fastest: float = float(Moves.get_move("jab1").hits[0].active.x)
	if remain - f.stun_t > fastest + 0.02 and randf() < float(p.aggro) * (0.6 + 0.4 * float(p.combo)):
		var gap: float = remain - f.stun_t
		_punish_plan = "launch" if gap > 0.16 and randf() < float(p.combo) else "jabs"

func _dir_to(x: float) -> int:
	return 1 if x > f.global_position.x else -1

func _decide(obs: Dictionary) -> void:
	var dist: float = absf(obs.x - f.global_position.x)
	if randf() < float(p.mistake):
		_set_mode("idle", randf_range(0.2, 0.5))
		return
	if obs.attacking and dist < 240 and f.is_on_floor() and randf() < float(p.guard):
		_set_mode("guard", randf_range(0.3, 0.55))
		return
	# 被連續壓制（對手一直在出招）且靠近：像人一樣「預先」按住防禦，而不是看到才擋
	if pressure > 0.30 and dist < 200 and f.is_on_floor() and randf() < float(p.guard) * 0.9:
		_set_mode("guard", randf_range(0.45, 0.8))
		return
	# 對手猛攻但還在中距離：用出招快、距離長的衝刺斬切入，不直接走進對方拳頭
	if pressure > 0.30 and dist > 150 and dist < 300 and randf() < float(p.aggro) * float(p.combo):
		_start_plan("slash"); return
	if f.meter >= Feel.METER_MAX and dist < 170 and randf() < float(p.super):
		_start_plan("super"); return
	if obs.recovering and dist < 150 and randf() < float(p.aggro):
		_start_plan(_pick_plan({"jabs": 2.0 * float(p.combo), "poke": 1.0, "launch": 1.2 * float(p.combo), "route": 1.0 * float(p.combo)})); return
	if dist < 90 and randf() < float(p.evade):
		_set_mode("evade", 0.35); return
	if dist > 300:
		want_dash = dist > 450 and randf() < 0.35
		_set_mode("approach", 0.6)
	elif dist <= 160:
		if randf() < float(p.aggro): _start_plan(_pick_plan())
		else: _set_mode("space", randf_range(0.3, 0.7))
	else:
		var r := randf()
		if r < float(p.aggro) * 0.35 and dist > 190: _start_plan("slash")
		elif r < float(p.aggro): _set_mode("approach", 0.4)
		else: _set_mode("space", randf_range(0.3, 0.6))

func _pick_plan(w := {}) -> String:
	if w.is_empty(): w = {"jabs": 3.0, "route": 2.5 * float(p.combo), "launch": 1.5, "poke": 1.5, "heavy": 1.0}
	var total := 0.0
	for k in w:
		if k in recent: w[k] *= 0.25       # 最近用過的降低權重
		total += w[k]
	var r := randf() * total
	for k in w:
		r -= w[k]
		if r <= 0: return k
	return "jabs"

func _start_plan(name: String) -> void:
	plan_name = name
	plan = PLANS[name]
	plan_i = 0
	plan_t = 0.0
	recent.append(name)
	if recent.size() > 3: recent.pop_front()
	log_plans[name] = log_plans.get(name, 0) + 1
	_set_mode("combo")

func _end_plan() -> void:
	plan = []
	_set_mode("space", randf_range(0.15, 0.4))
	think_t = 0.0

func _press_for(name: String) -> Dictionary:
	match name:
		"launcher": return {"up": true, "light": true}
		"heavy":
			heavy_hold = randf_range(0.0, 0.35)
			return {"heavy": true, "heavy_held": true}
		"slam": return {"heavy": true}
		"dash_slash":
			dash_then_light = true
			return {"dash": true}
		"super": return {"super": true}
		"chase": return {"jump": true}
	return {"light": true}

func _run_combo(dt: float, obs: Dictionary) -> Dictionary:
	plan_t += dt
	var out := {}
	if heavy_hold > 0:
		heavy_hold -= dt
		out["heavy_held"] = true
	if dash_then_light and f.state == "dash":
		dash_then_light = false
		out["light"] = true
		return out
	if plan_t > 3.5 or plan.is_empty():
		_end_plan(); return out
	var dist: float = absf(obs.x - f.global_position.x)
	if plan_i == 0:
		# 先靠近到出招距離
		var reach := 260.0 if plan_name in ["slash", "heavy"] else (170.0 if plan_name == "super" else 110.0)
		if dist > reach and plan_t < 1.2:
			var d := _dir_to(obs.x)
			return {"left": d < 0, "right": d > 0}
		if f.state == "attack" or not f.is_on_floor(): return out
		out.merge(_press_for(plan[0]))
		plan_i = 1
		return out
	if plan_i >= plan.size():
		if f.state != "attack" and f.is_on_floor(): _end_plan()
		return out
	var nxt: String = plan[plan_i]
	if nxt == "chase":
		if f.chase_t > 0 and randf() < 0.5:    # 追擊也有一點反應時間
			if randf() < float(p.chase): out.merge(_press_for("chase")); plan_i += 1
			else: _end_plan()
		elif f.state != "attack" and f.chase_t <= 0:
			_end_plan()
		return out
	if plan_i > 0 and plan[plan_i - 1] == "chase":
		# 追擊中：接近對手高度再出空中攻擊
		if f.is_on_floor() and plan_t > 0.4: _end_plan(); return out
		if f.state != "attack" and (absf(obs.y - f.global_position.y) < 70 or f.velocity.y > -220):
			out.merge(_press_for(nxt)); plan_i += 1
		return out
	# 一般取消接招：在前一招的取消時間窗內才按
	var w = Feel.CANCEL.get(f.move_name)
	if f.state == "attack" and f.move_name == plan[plan_i - 1] and w != null:
		if f.move_t >= w.x + 0.02 and f.move_t <= w.y:
			if randf() < float(p.combo):
				out.merge(_press_for(nxt)); plan_i += 1
			else:
				plan_i = plan.size()     # 失誤：連段中斷
	elif f.state != "attack":
		_end_plan()
	return out

func _run_mode(dt: float, obs: Dictionary) -> Dictionary:
	var x: float = f.global_position.x
	var d := _dir_to(obs.x)
	var dist: float = absf(obs.x - x)
	match mode:
		"approach":
			var out := {"left": d < 0, "right": d > 0}
			if want_dash and f.state != "dash" and f.facing == d:
				want_dash = false; out["dash"] = true
			return out
		"space":
			var near_wall: bool = x < 140.0 or x > 1140.0
			if dist < 170 and not near_wall: return {"left": d > 0, "right": d < 0}
			if dist > 240: return {"left": d < 0, "right": d > 0}
			return {}
		"guard":
			# 防住後，對手收招（不在出招中）且在身邊 → 反擊
			if (_punish_ready or pressure > 0.30) and f.stun_t <= 0 and (obs.recovering or not obs.attacking) and dist < 150:
				_punish_ready = false
				if randf() < float(p.aggro):
					_start_plan(_pick_plan({"jabs": 2.0 * float(p.combo), "poke": 1.0, "launch": 1.2 * float(p.combo), "heavy": 0.4}))
					return _run_combo(dt, obs)
			return {"guard": true}
		"evade":
			var o := {"left": d > 0, "right": d < 0}
			if mode_t > 0.3 and f.is_on_floor(): o["jump"] = true
			return o
	return {}
