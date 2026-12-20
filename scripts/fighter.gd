extends CharacterBody2D
## 火柴人角色：移動、跳躍、衝刺、招式、受擊、防禦、倒地起身。招式內容全部來自 Moves.DATA。
## 控制來源與角色分離：controller（鍵盤/觸控、AI）或 scripted+test_input（測試）提供輸入字典。
## 由 main.gd 每個物理幀呼叫 capture_input() 與 tick()，以便統一處理打擊停頓。

var game: Node
var facing := 1
var state := "idle"          # idle, run, air, dash, attack, guard, hurt, launched, down, getup
var move: Dictionary = {}
var move_name := ""
var move_t := 0.0
var hit_ids: Array = []
var charging := false
var charge_t := 0.0
var combo_log: Array = []    # 測試用：依序記錄出過的招式

var pose: Dictionary = Poses.get_pose("idle").duplicate()
var from_pose: Dictionary = {}
var pose_flip := false
var anim_t := 0.0
var run_phase := 0.0
var land_t := 0.0
var dash_t := 0.0
var dash_cd := 0.0
var was_on_floor := true
var pending_light := 0.0
# ---- M02 ----
var pending_heavy := 0.0
var meter := 0.0
var hang_t := 0.0
var chase_t := 0.0
var chase_target: Node2D
var air_light_used := 0
var w_jump_t := 0.0
var aim_up := false
var trail_life := Feel.TRAIL_LIFE

# ---- M03：角色共用 ----
const HURT_STATES := ["hurt", "launched", "down", "getup"]
var team := 0                # 陣營：同陣營不會互相命中
var max_hp := Feel.FIGHTER_HP
var hp := Feel.FIGHTER_HP
var opponent: Node2D         # 對戰時自動面向對手；訓練場為 null（維持 M01/M02 行為）
var controller               # 有 get_input(fighter, dt) 的物件
var input_enabled := true    # 回合開場/結束時關閉
var stun_t := 0.0
var flash := 0.0
var juggle_hits := 0
var slam_pending := false
var bounced := false
var airtime := 0.0
var down_t := 0.0
var ko := false
var hit_count := 0           # 被命中次數（測試用）
var blocked_count := 0       # 成功防禦次數（測試用）
var guard_held := false
# ---- M05 ----
var combo_hits := 0          # 這次連段被打的次數（傷害遞減用）
var combo_damage := 0        # 這次連段累積傷害
var last_combo_damage := 0
var max_combo_damage := 0
var invuln_t := 0.0          # 起身後的額外無敵
var input_log: Array = []    # 除錯面板：最近的輸入 [{f, keys}]
var _last_mx := 0.0
var combo_cap := true        # M06：雜兵不套用單一連段傷害上限
var out_damage_mul := 1.0    # M06：造成傷害的倍率（雜兵較低；1v1 與玩家都是 1）
# ---- M07 ----
var mods = null              # 肉鴿強化修飾器（RunState）；只有街頭肉鴿的玩家有，其他模式為 null
var move_start_x := 0.0      # 出招時的位置（衝刺斬殘影用）
# ---- M08：敵人/Boss 用（預設值 = 玩家與 1v1 行為不變） ----
var telegraph_t := 0.0       # 出手預警（閃光＋「!」）
var telegraph_color := Color(1, 0.3, 0.2)
var armor_attack := false    # 出招中霸體（重型、Boss 大招）
var armor_t := 0.0           # 暫時霸體（Boss 被連打太多下時）
var kb_scale := 1.0          # 被擊退倍率
var launch_mul := 1.0        # 地面被擊飛的高度倍率（Boss 抗擊飛）
var juggle_cap := 999        # 空中最多被打幾下，超過強制落地
var combo_breaker := 0       # 連續被打幾下後進入短暫霸體（0 = 關閉）
var speed_scale := 1.0       # 移動速度倍率
var atk_speed_scale := 1.0   # 出招速度倍率
var body_scale := 1.0        # 體型（繪製與受擊框）
var prop := ""               # 配件（帽子、盾牌、棍棒…）
var glow_color := Color(0, 0, 0, 0)   # 菁英外框發光
var shield_t := 0.0          # 護盾（無敵）視覺
var ring_color := Color(0, 0, 0, 0)   # 菁英詞綴顏色（腳下光環）
var guard_breakers: Array = []        # 能破防的命中名稱
var armor_hits := 0          # 測試用：霸體中被打的次數

# 輸入：scripted=true 時由測試腳本填 test_input
var scripted := false
var test_input := {}
var _q := {}

var trails := {}             # 肢體名 -> [{p, age}]
var afterimages: Array = []  # [{j, age}]
var _after_timer := 0.0
var color := Color(0.92, 0.95, 1.0)
var back_color := Color(0.55, 0.62, 0.75)

func _ready() -> void:
	var shape := CapsuleShape2D.new()
	shape.radius = 22
	shape.height = 190
	var cs := CollisionShape2D.new()
	cs.shape = shape
	cs.position = Vector2(0, -95)
	add_child(cs)
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 8.0

## M07：讀取肉鴿修飾器數值（沒有修飾器時為 0，行為與 M06 相同）。
func _m(key: String) -> float:
	return mods.stat(key) if mods != null else 0.0

## 必殺所需能量／能量上限（「超載」強化會降低）。
func meter_max() -> float:
	return Feel.METER_MAX * (1.0 - _m("meter_cut"))

func _event(ev: String, target: Node2D = null) -> void:
	if mods != null and game and game.has_method("on_fighter_event"): game.on_fighter_event(self, ev, move_name, target)

func capture_input() -> void:
	var i: Dictionary = {}
	if not input_enabled: i = {}
	elif scripted: i = test_input
	elif controller != null: i = controller.get_input(self, get_physics_process_delta_time())
	guard_held = i.get("guard", false)
	_log_input(i)
	for k in ["jump", "dash", "light", "heavy", "upjump", "super"]:
		_q[k] = _q.get(k, false) or i.get(k, false)
	if i.get("move", "") != "": _q["move"] = i.move          # M08：敵人/Boss 指定招式
	_q["mx"] = float(i.get("right", false)) - float(i.get("left", false))
	_q["heavy_held"] = i.get("heavy_held", false)
	aim_up = i.get("up", false)
	if _q.heavy:
		pending_heavy = maxf(Feel.INPUT_BUFFER, 0.0001)
	if _q.light:
		pending_light = maxf(Feel.INPUT_BUFFER, 0.0001)
		_q.light = false

func tick(dt: float) -> void:
	var inp := _q.duplicate()
	_q = {"mx": _q.get("mx", 0.0), "heavy_held": _q.get("heavy_held", false)}
	anim_t += dt
	dash_cd -= dt
	land_t -= dt
	flash -= dt
	var mx: float = inp.get("mx", 0.0)
	_last_mx = mx
	invuln_t -= dt
	telegraph_t -= dt
	armor_t -= dt
	shield_t -= dt
	if state in HURT_STATES:
		_tick_hurt(dt)
		_update_pose(dt)
		_update_trails(dt)
		queue_redraw()
		return

	match state:
		"attack":
			_tick_attack(dt, inp)
		"dash":
			dash_t -= dt
			velocity = Vector2(facing * Feel.DASH_SPEED, 0)
			if pending_light > 0:
				pending_light = 0; start_move("dash_slash")
			elif inp.get("super", false) and meter >= meter_max():
				start_move("super")
			elif dash_t <= 0:
				velocity.x *= 0.35
				state = "idle" if is_on_floor() else "air"
		"guard":
			velocity.x = move_toward(velocity.x, 0, Feel.ATTACK_FRICTION * dt)
			stun_t -= dt
			if stun_t <= 0 and (not guard_held or not is_on_floor()):
				state = "idle"
		_:
			if opponent != null and is_on_floor():
				_face_opponent()
			elif mx != 0: facing = 1 if mx > 0 else -1
			if guard_held and is_on_floor() and pending_light <= 0 and pending_heavy <= 0:
				state = "guard"
				velocity.x = 0
				pending_light = 0
				stun_t = 0
			if state != "guard":
				var acc := Feel.GROUND_ACCEL if is_on_floor() else Feel.AIR_ACCEL
				velocity.x = move_toward(velocity.x, mx * Feel.RUN_SPEED * (1.0 + _m("move_speed")) * speed_scale, acc * dt)
				var jump_now: bool = inp.get("jump", false)
				if inp.get("upjump", false):
					if chase_t > 0: jump_now = true
					elif is_on_floor(): w_jump_t = Feel.UP_ATTACK_GRACE   # W：稍等一下，期間按 J 變上挑
				if w_jump_t > 0:
					w_jump_t -= dt
					if w_jump_t <= 0 and is_on_floor(): jump_now = true
				if jump_now and chase_t > 0 and _try_chase():
					pass
				elif jump_now and is_on_floor():
					velocity.y = Feel.JUMP_VELOCITY
				if inp.get("move", "") != "" and is_on_floor():
					start_move(inp.move)
				elif inp.get("super", false) and meter >= meter_max():
					start_move("super")
				elif inp.get("dash", false) and dash_cd <= 0:
					state = "dash"; dash_t = Feel.DASH_TIME; dash_cd = Feel.DASH_COOLDOWN
				elif pending_light > 0:
					pending_light = 0
					if not is_on_floor():
						if air_light_used < Feel.AIR_LIGHT_MAX: start_move("air1")
					elif aim_up or w_jump_t > 0:
						w_jump_t = 0; start_move("launcher")
					else:
						start_move("jab1")
				elif pending_heavy > 0:
					pending_heavy = 0
					start_move("heavy" if is_on_floor() else "slam")

	if state != "dash" and not _sustaining():
		var g := Tune.gravity * (Tune.hang_gravity if hang_t > 0 else 1.0)
		if hang_t <= 0 and velocity.y > 0: g *= Tune.fall_mul     # 下落較俐落
		velocity.y += g * dt
	hang_t -= dt
	chase_t -= dt
	pending_light -= dt
	pending_heavy -= dt
	_slide()

	if is_on_floor():
		air_light_used = 0
		hang_t = 0
	if is_on_floor() and not was_on_floor and state != "attack":
		land_t = Feel.LAND_TIME
		_sfx("land")
	was_on_floor = is_on_floor()
	if state in ["idle", "run", "air"]:
		if not is_on_floor(): state = "air"
		elif absf(velocity.x) > 30: state = "run"
		else: state = "idle"
	_update_pose(dt)
	_update_trails(dt)
	queue_redraw()

## 依 main 的時間倍率（必殺放慢）移動，避免 move_and_slide 用到未縮放的時間。
func _slide() -> void:
	var ts: float = game.time_scale if game else 1.0
	velocity *= ts
	move_and_slide()
	if ts > 0: velocity /= ts

func _sustaining() -> bool:
	if state != "attack" or not move.has("sustain"): return false
	var su: Array = move.sustain
	return move_t >= su[0] and move_t <= su[1]

## 上挑命中後的追擊：高跳並自動追向目標高度與位置。
func _try_chase() -> bool:
	if chase_target == null or not is_instance_valid(chase_target): return false
	var dy: float = maxf(global_position.y - chase_target.global_position.y + 60.0, 120.0)
	velocity.y = maxf(-sqrt(2.0 * Tune.gravity * dy), Feel.CHASE_MAX_VELOCITY)
	var dx: float = chase_target.global_position.x - global_position.x
	velocity.x = clampf(dx / Feel.CHASE_HOMING_TIME, -700, 700)
	if absf(dx) > 4: facing = 1 if dx > 0 else -1
	chase_t = 0
	w_jump_t = 0
	state = "air"
	combo_log.append("chase")
	return true

## 命中時由 main 呼叫：累積能量、上挑開啟追擊窗、空中命中滯空。
func on_hit_confirm(target: Node2D, prof: Dictionary, hang: bool) -> void:
	if move_name != "super":
		meter = minf(meter_max(), meter + float(prof.get("meter", Feel.METER_GAIN)) * (1.0 + _m("meter_gain")))
	_event("hit", target)
	if prof.get("chase", false):
		chase_t = Feel.CHASE_WINDOW
		chase_target = target
	if hang and not is_on_floor():
		hang_t = Tune.hang_time
		velocity.y = minf(velocity.y, Feel.AIR_HANG_POP)

func _log_input(i: Dictionary) -> void:
	var keys := []
	for k in ["light", "heavy", "jump", "upjump", "dash", "super"]:
		if i.get(k, false): keys.append({"light": "J", "heavy": "K", "jump": "跳", "upjump": "W", "dash": "衝", "super": "L"}[k])
	if keys.is_empty(): return
	if i.get("up", false): keys.push_front("↑")
	if i.get("left", false): keys.push_front("←")
	if i.get("right", false): keys.push_front("→")
	input_log.append({"f": Engine.get_physics_frames(), "keys": "+".join(keys)})
	if input_log.size() > 12: input_log.pop_front()

const MAX_TRAIL_POINTS := 12     # M05：每個肢體拖尾點數上限
const MAX_AFTERIMAGES := 6       # M05：殘影上限（低特效時不產生殘影）

func _fx_high() -> bool:
	return game == null or game.get("effects_high") == null or game.effects_high

func _sfx(name: String) -> void:
	if game and game.has_method("sfx"): game.sfx(name)

func _face_opponent() -> void:
	var dx: float = opponent.global_position.x - global_position.x
	if absf(dx) > 6: facing = 1 if dx > 0 else -1

# ================= M03：受擊 / 防禦 / 倒地 =================
func can_be_hit() -> bool:
	return state != "down" and state != "getup" and not ko and invuln_t <= 0

## 攻擊方面向 dir 時，這次攻擊能否被防住：只有地面、正面、防禦中。
func is_blocking_from(dir: int, hit_name := "") -> bool:
	if hit_name != "" and hit_name in guard_breakers: return false      # M08：防禦型被上挑/下砸等破防
	return state == "guard" and is_on_floor() and facing == -dir

func take_block(dir: int, prof: Dictionary, mult: float, hit_name := "") -> void:
	var rate := Feel.GUARD_SUPER_DAMAGE if prof.get("super", false) else Feel.GUARD_DAMAGE
	hp = max(0, hp - maxi(1, int(round(float(prof.damage) * mult * rate))))
	velocity.x = dir * Feel.GUARD_PUSHBACK * (1.5 if prof.get("launch", false) else 1.0)
	stun_t = float(Feel.BLOCKSTUN.get(hit_name, Feel.GUARD_STUN))
	combo_hits = 0; combo_damage = 0
	blocked_count += 1
	if hp == 0:
		_launch(dir, Vector2(300, -500))

func _cancel_action() -> void:
	move = {}; move_name = ""; charging = false
	pending_light = 0; pending_heavy = 0; w_jump_t = 0; chase_t = 0

## 受擊（與木樁相同介面）。回傳 true 表示觸發空中滯空。
func take_hit(dir: int, prof: Dictionary, mult: float) -> bool:
	if (armor_attack and state == "attack") or armor_t > 0:       # M08：霸體：照常扣血與閃白，但不中斷、不擊退
		armor_hits += 1
		hit_count += 1
		hp = max(0, hp - maxi(1, int(round(float(prof.damage) * mult * (1.0 + _m("dmg_taken"))))))   # 霸體不累積連段遞減
		flash = Feel.FLASH_TIME
		if hp > 0: return false
		ko = true
		_cancel_action()
		_launch(dir, Vector2(350, -550))
		return false
	var airborne := state == "launched" or not is_on_floor()
	if not airborne: juggle_hits = 0
	juggle_hits += 1
	hit_count += 1
	if not (state in ["hurt", "launched"]):
		combo_hits = 0; combo_damage = 0        # 新的連段
	combo_hits += 1
	_cancel_action()
	hp = max(0, hp - _combo_damage(float(prof.damage) * mult * (1.0 + _m("dmg_taken"))))
	flash = Feel.FLASH_TIME
	meter = minf(meter_max(), meter + float(prof.get("meter", Feel.METER_GAIN)) * Feel.METER_GAIN_ON_HURT)
	if prof.get("slam", false): slam_pending = true
	var kb: Vector2 = prof.knockback * mult * Tune.kb_mul * kb_scale
	if not airborne and kb.y < 0: kb.y *= launch_mul
	var can_hang: bool = prof.get("hang", false) and (prof.get("ignore_limit", false) or juggle_hits <= Feel.AIR_JUGGLE_LIMIT)
	if combo_breaker > 0 and combo_hits >= combo_breaker and hp > 0:
		armor_t = 1.0; combo_hits = 0                                   # M08：被連打太多下 → 短暫霸體
	if airborne and juggle_hits > juggle_cap and hp > 0:            # M08：抗空中連段：強制落地
		state = "launched"; airtime = 0.0; hang_t = 0.0; bounced = true
		velocity = Vector2(dir * 120.0, 900.0)
		invuln_t = 0.6                                              # 落地前不能再被打（不能無限連段）
		return false
	if hp == 0:
		ko = true
		_launch(dir, Vector2(maxf(kb.x, 350), minf(kb.y, -550)))
		return false
	if airborne or prof.launch:
		state = "launched"
		airtime = 0.0
		velocity.x = dir * kb.x
		if prof.launch: bounced = false
		if can_hang:
			hang_t = Tune.hang_time
			velocity.y = kb.y if kb.y != 0.0 else velocity.y
		else:
			hang_t = 0.0
			if prof.get("hang", false): velocity.y = maxf(velocity.y, Feel.JUGGLE_DROP_SPEED)
			elif prof.launch: velocity.y = kb.y if kb.y != 0.0 else -450.0
		return can_hang and airborne
	state = "hurt"
	stun_t = float(prof.get("stun", Feel.HITSTUN))
	velocity.x = dir * kb.x
	return false

## 連段傷害：依連段第幾下遞減，且整個連段不超過最大血量的 COMBO_DAMAGE_CAP。
func _combo_damage(base: float) -> int:
	var dmg := maxi(1, int(round(base * Feel.combo_scale(combo_hits))))
	var cap := int(round(max_hp * Feel.COMBO_DAMAGE_CAP)) if combo_cap else 999999
	dmg = clampi(dmg, 0, maxi(0, cap - combo_damage))
	combo_damage += dmg
	last_combo_damage = combo_damage
	max_combo_damage = maxi(max_combo_damage, combo_damage)
	return dmg

func _launch(dir: int, v: Vector2) -> void:
	state = "launched"
	airtime = 0.0
	bounced = false
	hang_t = 0.0
	velocity = Vector2(dir * v.x, v.y)

func _tick_hurt(dt: float) -> void:
	var prev_v := velocity
	match state:
		"hurt":
			velocity.x = move_toward(velocity.x, 0, Feel.DUMMY_FRICTION * dt)
			stun_t -= dt
			if stun_t <= 0:
				state = "idle"; combo_hits = 0; combo_damage = 0
				invuln_t = maxf(invuln_t, _m("invuln"))
		"launched":
			airtime += dt
		"down":
			velocity.x = move_toward(velocity.x, 0, Feel.DUMMY_FRICTION * dt)
			down_t -= dt
			if down_t <= 0 and not ko:
				state = "getup"; down_t = Feel.GETUP_TIME
		"getup":
			velocity.x = 0
			down_t -= dt
			if down_t <= 0:
				state = "idle"
				invuln_t = Feel.WAKEUP_INVULN + _m("invuln")
	velocity.y += Tune.gravity * dt * (Tune.hang_gravity if hang_t > 0 else 1.0)
	hang_t -= dt
	_slide()
	if state == "launched":
		if is_on_wall(): velocity.x = -prev_v.x * 0.45
		if is_on_floor() and airtime > 0.05 and prev_v.y >= 0:
			if slam_pending:
				slam_pending = false; bounced = true
				velocity.y = -maxf(prev_v.y * Feel.SLAM_BOUNCE, 650.0)
				velocity.x = prev_v.x * 0.4
				game.add_shake(12.0)
			elif not bounced and prev_v.y > 500:
				velocity.y = -prev_v.y * Feel.DUMMY_BOUNCE
				velocity.x = prev_v.x * 0.6
				bounced = true
			else:
				state = "down"; down_t = Feel.DOWN_TIME
				juggle_hits = 0; hang_t = 0
				_sfx("thud")

## 回合開始時重置（能量保留）。
func reset_for_round(x: float, face: int) -> void:
	position = Vector2(x, position.y if is_on_floor() else 620.0)
	position.y = 620.0
	velocity = Vector2.ZERO
	facing = face
	hp = max_hp
	ko = false
	state = "idle"
	_cancel_action()
	stun_t = 0; hang_t = 0; down_t = 0; flash = 0; juggle_hits = 0
	combo_hits = 0; combo_damage = 0; invuln_t = 0
	slam_pending = false
	trails = {}; afterimages = []
	pose = Poses.get_pose("idle").duplicate()

func start_move(name: String) -> void:
	var m := Moves.get_move(name)
	if Feel.TURN_ON_CANCEL and state == "attack":     # 連段取消時立即轉向，減少轉向延遲
		if opponent != null and is_on_floor(): _face_opponent()
		elif _last_mx != 0 and is_on_floor(): facing = 1 if _last_mx > 0 else -1
	if m.has("cost"):
		var cost: float = minf(float(m.cost), meter_max())
		if meter < cost: return
		meter = 0.0
	move_start_x = global_position.x
	move = m
	move_name = name
	move_t = 0.0
	hit_ids = []
	for h in move.hits: hit_ids.append([])
	trail_life = move.get("trail_life", Feel.TRAIL_LIFE)
	if name == "super": _sfx("super_start")
	if name.begins_with("air"): air_light_used += 1
	from_pose = pose.duplicate()
	charging = move.has("charge")
	charge_t = 0.0
	state = "attack"
	combo_log.append(name)

func charge_ratio() -> float:
	return clampf(charge_t / Feel.HEAVY_CHARGE_MAX, 0.0, 1.0)

func _tick_attack(dt: float, inp: Dictionary) -> void:
	dt *= (1.0 + _m("atk_speed")) * atk_speed_scale
	var prev_t := move_t
	if charging and move_t >= float(move.charge.hold_at):
		move_t = move.charge.hold_at
		charge_t += dt
		if not inp.get("heavy_held", false) or charge_t >= Feel.HEAVY_CHARGE_MAX:
			charging = false
	elif charging:
		move_t = minf(move_t + dt, float(move.charge.hold_at))   # 蓄力中不可越過停住點，避免提前觸發飛出
	else:
		move_t += dt
	var lunged := false
	for l in move.get("lunge", []):
		if prev_t < l[0] and move_t >= l[0]:
			var v: Vector2 = l[1]
			velocity.x = v.x * facing * (1.0 + Feel.HEAVY_CHARGE_BONUS * charge_ratio() * 0.5)
			if v.y != 0: velocity.y = v.y
			lunged = true
	if _sustaining():
		var sv: Vector2 = move.sustain[2]
		velocity = Vector2(sv.x * facing, sv.y)
	elif is_on_floor() and not lunged:
		velocity.x = move_toward(velocity.x, 0, Feel.ATTACK_FRICTION * dt)
	if mods != null and not charging:
		if prev_t < float(move.active.x) and move_t >= float(move.active.x): _event("active")
		if prev_t <= float(move.active.y) and move_t > float(move.active.y): _event("active_end")
	for ev in move.get("events", []):            # M08：投擲、召喚等
		if prev_t < float(ev[0]) and move_t >= float(ev[0]) and game.has_method("on_move_spawn"): game.on_move_spawn(self, ev[1])
	for h in current_hitboxes():
		game.check_hit(self, h.rect, h.hit, hit_ids[h.seg], 1.0 + Feel.HEAVY_CHARGE_BONUS * charge_ratio())
	if not move.is_empty() and prev_t <= float(move.active.y) and move_t > float(move.active.y) and not charging:
		var any_hit := false
		for ids in hit_ids: if ids.size() > 0: any_hit = true
		if not any_hit: _sfx("whiff")
	if move.is_empty() or state != "attack": return
	# 上挑命中後，收招中按跳躍可直接追擊
	if move_name == "launcher" and chase_t > 0 and (inp.get("jump", false) or inp.get("upjump", false)):
		move = {}; move_name = ""
		_try_chase()
		return
	if inp.get("super", false) and meter >= meter_max() and move_name != "super":
		start_move("super"); return
	# 取消時間窗：J 接 next、上+J 接 next_up、K 接 next_heavy
	var w = Feel.CANCEL.get(move_name)
	if w != null and move_t >= w.x and move_t <= w.y:
		var nxt := ""
		if pending_light > 0:
			nxt = move.get("next_up", "") if aim_up and is_on_floor() else move.get("next", "")
			if nxt != "": pending_light = 0
		if nxt == "" and pending_heavy > 0 and move.get("next_heavy", "") != "":
			nxt = move.next_heavy; pending_heavy = 0
		if nxt != "":
			start_move(nxt)
			return
	# 空中招式落地立即中斷，正常落地
	if move.get("air", false) and is_on_floor() and move_t > 0.03:
		if move_name == "slam": game.add_shake(6.0)
		_event("land")
		_sfx("land")
		state = "idle"; move = {}; move_name = ""
		land_t = Feel.LAND_TIME
		return
	if move_t >= float(move.end):
		state = "idle" if is_on_floor() else "air"
		move = {}
		move_name = ""

## 目前啟用中的所有攻擊判定框（世界座標）：[{rect, hit, seg}]。
func current_hitboxes() -> Array:
	var out := []
	if state != "attack" or move.is_empty() or charging: return out
	for i in move.hits.size():
		var h: Dictionary = move.hits[i]
		var a: Vector2 = h.active
		if move_t < a.x or move_t > a.y: continue
		var r: Rect2 = h.hitbox
		var x := r.position.x if facing > 0 else -r.position.x - r.size.x
		out.append({"rect": Rect2(global_position + Vector2(x, r.position.y), r.size), "hit": h.hit, "seg": i})
	return out

## 第一個啟用中的判定框，未啟用時回傳 null（M01 相容）。
func current_hitbox():
	var hs := current_hitboxes()
	return hs[0].rect if hs.size() > 0 else null

func hurtbox() -> Rect2:
	return Rect2(global_position + Vector2(-24, -200) * body_scale, Vector2(48, 200) * body_scale)

# ---------------- 姿勢 ----------------
func _update_pose(dt: float) -> void:
	pose_flip = false
	if state == "attack":
		var keys: Array = move.keys
		var t := move_t
		for i in range(keys.size() - 1):
			var k0: Array = keys[i]
			var k1: Array = keys[i + 1]
			if t <= k1[0] or i == keys.size() - 2:
				var a: Dictionary = from_pose if k0[1] == "_from" else Poses.get_pose(k0[1])
				var b: Dictionary = Poses.get_pose(k1[1])
				var w := Poses.ease_w(k1[2], (t - k0[0]) / maxf(k1[0] - k0[0], 0.001))
				pose = Poses.blend(a, b, w)
				pose_flip = k1.size() > 3
				break
		if charging and move_t >= float(move.charge.hold_at):
			pose.spine += randf_range(-1.5, 1.5) * (1.0 + charge_ratio() * 2.0)
		return
	var target: Dictionary
	var rate := 20.0
	match state:
		"guard":
			target = Poses.get_pose("guard_block"); rate = 30.0
		"hurt":
			target = Poses.get_pose("hurt"); rate = 35.0
		"launched":
			target = Poses.blend(Poses.get_pose("tumble"), Poses.get_pose("fall"), 0.5 + 0.5 * sin(anim_t * 9.0)); rate = 18.0
		"down":
			target = Poses.get_pose("down"); rate = 14.0
		"getup":
			target = Poses.blend(Poses.get_pose("down"), Poses.get_pose("land"), 1.0 - clampf(down_t / Feel.GETUP_TIME, 0, 1)); rate = 25.0
		"run":
			run_phase += dt * absf(velocity.x) / Feel.RUN_SPEED * 11.0
			target = Poses.blend(Poses.get_pose("run1"), Poses.get_pose("run2"), 0.5 + 0.5 * sin(run_phase))
		"air":
			target = Poses.blend(Poses.get_pose("jump"), Poses.get_pose("fall"), clampf((velocity.y + 300) / 700, 0, 1))
			rate = 14.0
		"dash":
			target = Poses.get_pose("dash"); rate = 40.0
		_:
			target = Poses.get_pose("idle").duplicate()
			var b := sin(anim_t * 2.6)
			target.spine += b * 2.5
			target.ua_f += b * 4.0
			target.ua_b += b * 3.0
			target.th_f -= b * 1.5
			target.th_b += b * 1.5
	if land_t > 0 and state != "air":
		target = Poses.blend(target, Poses.get_pose("land"), land_t / Feel.LAND_TIME)
		rate = 40.0
	pose = Poses.blend(pose, target, 1.0 - exp(-rate * dt))

func joints_local() -> Dictionary:
	return Poses.joints(pose, -facing if pose_flip else facing, is_on_floor())

# ---------------- 殘影 / 拖尾 ----------------
func _fx_active() -> Array:
	if state == "dash": return ["hand_f", "hand_b", "foot_f", "foot_b"]
	if state == "attack" and not charging:
		var a: Vector2 = move.active
		if move_t >= a.x - 0.03 and move_t <= a.y + 0.05:
			return move.get("trail", [])
	return []

func _update_trails(dt: float) -> void:
	var limbs := _fx_active()
	var j := joints_local()
	for k in trails.keys():
		for e in trails[k]: e.age += dt
		trails[k] = trails[k].filter(func(e): return e.age < trail_life)
	for l in limbs:
		if not trails.has(l): trails[l] = []
		trails[l].append({"p": global_position + j[l], "age": 0.0})
		if trails[l].size() > MAX_TRAIL_POINTS: trails[l].pop_front()
	for a in afterimages: a.age += dt
	afterimages = afterimages.filter(func(a): return a.age < Feel.AFTERIMAGE_LIFE)
	_after_timer -= dt
	if limbs.size() > 0 and _after_timer <= 0 and _fx_high():
		_after_timer = Feel.AFTERIMAGE_INTERVAL
		afterimages.append({"j": j, "o": global_position, "age": 0.0})
		if afterimages.size() > MAX_AFTERIMAGES: afterimages.pop_front()

func _draw() -> void:
	for a in afterimages:
		var al: float = 0.35 * (1.0 - a.age / Feel.AFTERIMAGE_LIFE)
		var c := Color(0.4, 0.8, 1.0, al)
		Poses.draw_stick(self, a.j, a.o - global_position, c, c, Poses.LINE_W * 0.8)
	for k in trails:
		var pts: Array = trails[k]
		for i in range(1, pts.size()):
			var al: float = 1.0 - pts[i].age / trail_life
			var w: float = Poses.LINE_W * 1.6 * al
			draw_line(pts[i - 1].p - global_position, pts[i].p - global_position, Color(1, 0.95, 0.7, al * 0.85), w, true)
	if state == "attack" and charging:
		var r := 30.0 + 30.0 * charge_ratio()
		draw_arc(Vector2(0, -90), r, 0, TAU, 32, Color(1, 0.8, 0.3, 0.3 + 0.5 * charge_ratio()), 3, true)
	var c := color
	var bc := back_color
	if flash > 0: c = Color.WHITE; bc = Color.WHITE
	elif state == "getup" and int(anim_t * 20) % 2 == 0: c.a = 0.5; bc.a = 0.5
	if state == "guard":
		draw_arc(Vector2(facing * 30, -120), 70, -PI / 2.6 if facing > 0 else PI - PI / 2.6, (PI / 2.6) if facing > 0 else PI + PI / 2.6, 16, Color(0.5, 0.8, 1.0, 0.35 + (0.4 if stun_t > 0 else 0.0)), 5, true)
	var j := joints_local()
	if ring_color.a > 0:
		var rc := ring_color; rc.a = 0.7
		draw_set_transform(Vector2(0, -4), 0.0, Vector2(1.0, 0.28))
		draw_arc(Vector2.ZERO, 46 * body_scale, 0, TAU, 32, rc, 7, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if body_scale != 1.0: draw_set_transform(Vector2.ZERO, 0.0, Vector2(body_scale, body_scale))
	if glow_color.a > 0:                     # M08：菁英外框發光
		var g := glow_color; g.a = 0.45 + 0.25 * sin(anim_t * 8.0)
		Poses.draw_stick(self, j, Vector2.ZERO, g, g, Poses.LINE_W * 2.4)
	if telegraph_t > 0 and int(anim_t * 24) % 2 == 0:     # M08：出手預警：閃光
		c = telegraph_color.lerp(Color.WHITE, 0.3); bc = telegraph_color
	Poses.draw_stick(self, j, Vector2.ZERO, c, bc)
	if prop != "": _draw_prop(j, c)
	if body_scale != 1.0: draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if telegraph_t > 0:
		var hy := -230.0 * body_scale - 20.0
		draw_circle(Vector2(0, hy), 17, telegraph_color)
		draw_rect(Rect2(-3, hy - 11, 6, 14), Color.WHITE)
		draw_circle(Vector2(0, hy + 8), 3, Color.WHITE)
	if shield_t > 0:
		draw_arc(Vector2(0, -105 * body_scale), 120 * body_scale, 0, TAU, 40, Color(0.5, 0.85, 1.0, 0.5 + 0.3 * sin(anim_t * 14.0)), 6, true)

## M08：配件（體型縮放後的座標）。
func _draw_prop(j: Dictionary, c: Color) -> void:
	var f := float(facing)
	var head: Vector2 = j.head
	var R := Poses.HEAD_R
	match prop:
		"shield":
			var hpos: Vector2 = j.hand_f + Vector2(f * 10, 0)
			draw_rect(Rect2(hpos + Vector2(-7, -55), Vector2(14, 95)), Color(0.75, 0.8, 0.85))
			draw_rect(Rect2(hpos + Vector2(-7, -55), Vector2(14, 95)), Color(0.3, 0.35, 0.4), false, 3)
		"cap":
			draw_arc(head, R + 1, PI, TAU, 16, Color(1, 0.4, 0.2), 8)
			draw_line(head + Vector2(f * R * 0.2, -R * 0.35), head + Vector2(f * R * 1.6, -R * 0.35), Color(1, 0.4, 0.2), 5)
			draw_circle(j.hand_b, 7, Color(0.4, 0.85, 0.5))       # 瓶子
		"bandana":
			draw_line(head + Vector2(-R, -R * 0.3), head + Vector2(R, -R * 0.3), Color(0.1, 0.2, 0.3), 6)
			draw_line(head + Vector2(-f * R, -R * 0.3), head + Vector2(-f * R * 2.0, -R * 0.1 + sin(anim_t * 20) * 4), Color(0.1, 0.2, 0.3), 4)
		"helmet":
			draw_arc(head, R + 2, PI * 0.95, TAU * 1.02, 18, Color(0.35, 0.35, 0.4), 11)
		"boss_cap":
			draw_rect(Rect2(head + Vector2(-R * 1.1, -R * 1.5), Vector2(R * 2.2, R * 0.8)), Color(0.15, 0.12, 0.12))
			draw_line(head + Vector2(-R * 1.6, -R * 0.75), head + Vector2(R * 1.6, -R * 0.75), Color(0.15, 0.12, 0.12), 5)
			draw_line(j.neck + Vector2(-14, 4), j.neck + Vector2(14, 4), Color(1, 0.85, 0.3), 5)        # 金項鍊
		"twin_sticks":
			for k in ["hand_f", "hand_b"]:
				var hp2: Vector2 = j[k]
				var dirv: Vector2 = (hp2 - j["elbow_" + k.substr(5)]).normalized()
				draw_line(hp2 - dirv * 20, hp2 + dirv * 95, Color(0.55, 0.35, 0.2), 7, true)
		"shadow":
			draw_circle(head + Vector2(f * R * 0.35, -2), 3.5, Color(0.8, 0.3, 1.0))
			draw_circle(head + Vector2(f * R * 0.75, -2), 3.5, Color(0.8, 0.3, 1.0))
