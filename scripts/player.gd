extends CharacterBody2D
## 玩家火柴人：移動、跳躍、衝刺與招式狀態機。招式內容全部來自 Moves.DATA。
## 由 main.gd 每個物理幀呼叫 capture_input() 與 tick()，以便統一處理打擊停頓。

var game: Node
var facing := 1
var state := "idle"          # idle, run, air, dash, attack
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

func capture_input() -> void:
	var i: Dictionary
	if scripted:
		i = test_input
	else:
		i = {
			"left": Input.is_action_pressed("move_left"), "right": Input.is_action_pressed("move_right"),
			"jump": Input.is_action_just_pressed("jump"), "dash": Input.is_action_just_pressed("dash"),
			"light": Input.is_action_just_pressed("light"), "heavy": Input.is_action_just_pressed("heavy"),
			"heavy_held": Input.is_action_pressed("heavy"),
		}
	for k in ["jump", "dash", "light", "heavy"]:
		_q[k] = _q.get(k, false) or i.get(k, false)
	_q["mx"] = float(i.get("right", false)) - float(i.get("left", false))
	_q["heavy_held"] = i.get("heavy_held", false)
	if _q.light:
		pending_light = maxf(Feel.INPUT_BUFFER, 0.0001)
		_q.light = false

func tick(dt: float) -> void:
	var inp := _q.duplicate()
	_q = {"mx": _q.get("mx", 0.0), "heavy_held": _q.get("heavy_held", false)}
	anim_t += dt
	dash_cd -= dt
	land_t -= dt
	var mx: float = inp.get("mx", 0.0)

	match state:
		"attack":
			_tick_attack(dt, inp)
		"dash":
			dash_t -= dt
			velocity = Vector2(facing * Feel.DASH_SPEED, 0)
			if dash_t <= 0:
				velocity.x *= 0.35
				state = "idle" if is_on_floor() else "air"
		_:
			if mx != 0: facing = 1 if mx > 0 else -1
			var acc := Feel.GROUND_ACCEL if is_on_floor() else Feel.AIR_ACCEL
			velocity.x = move_toward(velocity.x, mx * Feel.RUN_SPEED, acc * dt)
			if inp.get("jump", false) and is_on_floor():
				velocity.y = Feel.JUMP_VELOCITY
			if inp.get("dash", false) and dash_cd <= 0:
				state = "dash"; dash_t = Feel.DASH_TIME; dash_cd = Feel.DASH_COOLDOWN
			elif pending_light > 0:
				pending_light = 0; start_move("jab1")
			elif inp.get("heavy", false):
				start_move("heavy")

	if state != "dash":
		velocity.y += Feel.GRAVITY * dt
	pending_light -= dt
	move_and_slide()

	if is_on_floor() and not was_on_floor and state != "attack":
		land_t = Feel.LAND_TIME
	was_on_floor = is_on_floor()
	if state in ["idle", "run", "air"]:
		if not is_on_floor(): state = "air"
		elif absf(velocity.x) > 30: state = "run"
		else: state = "idle"
	_update_pose(dt)
	_update_trails(dt)
	queue_redraw()

func start_move(name: String) -> void:
	move = Moves.get_move(name)
	move_name = name
	move_t = 0.0
	hit_ids = []
	from_pose = pose.duplicate()
	charging = move.has("charge")
	charge_t = 0.0
	state = "attack"
	combo_log.append(name)

func charge_ratio() -> float:
	return clampf(charge_t / Feel.HEAVY_CHARGE_MAX, 0.0, 1.0)

func _tick_attack(dt: float, inp: Dictionary) -> void:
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
	if is_on_floor() and not lunged:
		velocity.x = move_toward(velocity.x, 0, Feel.ATTACK_FRICTION * dt)
	var hb = current_hitbox()
	if hb != null:
		game.check_hit(self, hb, move, hit_ids, 1.0 + Feel.HEAVY_CHARGE_BONUS * charge_ratio())
	var w = Feel.CANCEL.get(move_name)
	var nxt: String = move.get("next", "")
	if w != null and nxt != "" and pending_light > 0 and move_t >= w.x and move_t <= w.y:
		pending_light = 0
		start_move(nxt)
		return
	if move_t >= float(move.end):
		state = "idle" if is_on_floor() else "air"
		move = {}
		move_name = ""

## 目前啟用中的攻擊判定框（世界座標），未啟用時回傳 null。
func current_hitbox():
	if state != "attack" or move.is_empty(): return null
	var a: Vector2 = move.active
	if move_t < a.x or move_t > a.y or charging: return null
	var r: Rect2 = move.hitbox
	var x := r.position.x if facing > 0 else -r.position.x - r.size.x
	return Rect2(global_position + Vector2(x, r.position.y), r.size)

func hurtbox() -> Rect2:
	return Rect2(global_position + Vector2(-24, -200), Vector2(48, 200))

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
		trails[k] = trails[k].filter(func(e): return e.age < Feel.TRAIL_LIFE)
	for l in limbs:
		if not trails.has(l): trails[l] = []
		trails[l].append({"p": global_position + j[l], "age": 0.0})
	for a in afterimages: a.age += dt
	afterimages = afterimages.filter(func(a): return a.age < Feel.AFTERIMAGE_LIFE)
	_after_timer -= dt
	if limbs.size() > 0 and _after_timer <= 0:
		_after_timer = Feel.AFTERIMAGE_INTERVAL
		afterimages.append({"j": j, "o": global_position, "age": 0.0})

func _draw() -> void:
	for a in afterimages:
		var al: float = 0.35 * (1.0 - a.age / Feel.AFTERIMAGE_LIFE)
		var c := Color(0.4, 0.8, 1.0, al)
		Poses.draw_stick(self, a.j, a.o - global_position, c, c, Poses.LINE_W * 0.8)
	for k in trails:
		var pts: Array = trails[k]
		for i in range(1, pts.size()):
			var al: float = 1.0 - pts[i].age / Feel.TRAIL_LIFE
			var w: float = Poses.LINE_W * 1.6 * al
			draw_line(pts[i - 1].p - global_position, pts[i].p - global_position, Color(1, 0.95, 0.7, al * 0.85), w, true)
	if state == "attack" and charging:
		var r := 30.0 + 30.0 * charge_ratio()
		draw_arc(Vector2(0, -90), r, 0, TAU, 32, Color(1, 0.8, 0.3, 0.3 + 0.5 * charge_ratio()), 3, true)
	Poses.draw_stick(self, joints_local(), Vector2.ZERO, color, back_color)
