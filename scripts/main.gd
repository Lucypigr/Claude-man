extends Node2D
## 測試場地：建立地面/牆、玩家、木樁；統一處理打擊停頓、畫面震動、命中判定與除錯顯示。

const FLOOR_Y := 620.0
const WALL_L := 40.0
const WALL_R := 1240.0

var player: CharacterBody2D
var dummy: CharacterBody2D
var targets: Array = []
var fx: Node2D
var camera: Camera2D
var debug_layer: Node2D
var info: Label
var touch: Node2D
var hitstop := 0.0
var shake := 0.0
var debug := false
var hitstop_count := 0      # 測試用統計
var last_hitstop := 0.0
var last_shake := 0.0
# ---- M02 ----
var time_scale := 1.0       # 必殺放慢時 < 1
var dim := 0.0              # 必殺畫面變暗程度
var dim_layer: Node2D
var hud: Node2D

func _ready() -> void:
	_setup_input()
	_build_world()
	player = CharacterBody2D.new()
	player.set_script(load("res://scripts/player.gd"))
	player.game = self
	player.position = Vector2(420, FLOOR_Y)
	add_child(player)
	dummy = CharacterBody2D.new()
	dummy.set_script(load("res://scripts/dummy.gd"))
	dummy.game = self
	dummy.position = Vector2(820, FLOOR_Y)
	add_child(dummy)
	targets = [dummy]
	player.z_index = 5
	dummy.z_index = 4
	dim_layer = Node2D.new()
	dim_layer.z_index = 3
	dim_layer.draw.connect(func(): if dim > 0.01: dim_layer.draw_rect(Rect2(-200, -200, 1680, 1120), Color(0, 0, 0.03, dim)))
	add_child(dim_layer)
	fx = Node2D.new()
	fx.set_script(load("res://scripts/fx.gd"))
	fx.z_index = 10
	add_child(fx)
	debug_layer = Node2D.new()
	debug_layer.z_index = 20
	debug_layer.draw.connect(_draw_debug)
	add_child(debug_layer)
	camera = Camera2D.new()
	camera.position = Vector2(640, 360)
	add_child(camera)
	var ui := CanvasLayer.new()
	add_child(ui)
	touch = Node2D.new()
	touch.set_script(load("res://scripts/touch_controls.gd"))
	touch.force_show = OS.has_feature("web_android") or OS.has_feature("web_ios") or "--touch" in OS.get_cmdline_user_args()
	touch.is_ready_fn = func(action): return action != "super" or player.meter >= Feel.METER_MAX
	ui.add_child(touch)
	info = Label.new()
	info.position = Vector2(16, 10)
	info.add_theme_font_size_override("font_size", 18)
	info.modulate = Color(1, 1, 1, 0.75)
	ui.add_child(info)
	hud = Node2D.new()
	hud.draw.connect(_draw_hud)
	ui.add_child(hud)

func _setup_input() -> void:
	var map := {
		"move_left": [KEY_A], "move_right": [KEY_D], "jump": [KEY_SPACE], "up_jump": [KEY_W], "aim_up": [KEY_W], "super": [KEY_L],
		"dash": [KEY_SHIFT], "light": [KEY_J], "heavy": [KEY_K], "debug": [KEY_F1],
	}
	for action in map:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
			for k in map[action]:
				var ev := InputEventKey.new()
				ev.physical_keycode = k
				InputMap.action_add_event(action, ev)

func _add_box(rect: Rect2) -> void:
	var body := StaticBody2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var cs := CollisionShape2D.new()
	cs.shape = shape
	body.position = rect.get_center()
	body.add_child(cs)
	body.collision_layer = 1
	add_child(body)

func _build_world() -> void:
	_add_box(Rect2(-200, FLOOR_Y, 1680, 400))           # 地面
	_add_box(Rect2(WALL_L - 400, -800, 400, 1800))       # 左牆
	_add_box(Rect2(WALL_R, -800, 400, 1800))             # 右牆
	_add_box(Rect2(-200, -1200, 1680, 400))              # 天花板（場外）

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("debug"):
		debug = not debug

func _physics_process(dt: float) -> void:
	player.capture_input()
	time_scale = _player_slowmo()
	var sdt := dt * time_scale
	var want_dim := Feel.SUPER_DIM if (player.state == "attack" and player.move.get("dim", false)) else 0.0
	dim = move_toward(dim, want_dim, dt * 4.0)
	if hitstop > 0:
		hitstop -= dt
	else:
		player.tick(sdt)
		dummy.tick(sdt)
	fx.tick(sdt)
	shake *= exp(-Feel.SHAKE_DECAY * dt)
	if shake < 0.3: shake = 0.0
	camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake
	var mv: String = player.move_name if player.state == "attack" else ""
	if touch.visible:
		info.text = "▲+拳 上挑　空中 拳×3／重 下砸　衝刺中按拳 衝刺斬　必 必殺\n狀態: %s %s" % [player.state, mv]
	else:
		info.text = "A/D 移動  W/空白 跳  Shift 衝刺  J 輕攻擊  K 重攻擊  W+J 上挑  空中 J/K  衝刺+J 衝刺斬  L 必殺  F1 判定框%s\n狀態: %s %s" % [
		" [開]" if debug else "", player.state, mv]
	queue_redraw()
	debug_layer.queue_redraw()
	dim_layer.queue_redraw()
	hud.queue_redraw()
	if touch.visible: touch.queue_redraw()   # 必殺鍵依能量即時變色

func add_shake(v: float) -> void:
	shake = maxf(shake, v)

func _player_slowmo() -> float:
	if player.state != "attack": return 1.0
	for sm in player.move.get("slowmo", []):
		if player.move_t >= sm[0] and player.move_t <= sm[1]: return sm[2]
	return 1.0

## 由攻擊方在出招影格呼叫：命中則觸發停頓、震動、火花，同一段判定對同一目標只命中一次。
func check_hit(attacker: Node2D, hb: Rect2, hit_name: String, hit_ids: Array, mult: float) -> void:
	for t in targets:
		if t in hit_ids: continue
		var hurt: Rect2 = t.hurtbox()
		if not hb.intersects(hurt): continue
		hit_ids.append(t)
		var prof: Dictionary = Feel.HIT[hit_name]
		var dir: int = attacker.facing
		var hang: bool = t.take_hit(dir, prof, mult)
		attacker.on_hit_confirm(t, prof, hang)
		if prof.has("recoil"):
			var rc: Vector2 = prof.recoil
			attacker.velocity = Vector2(rc.x * dir, minf(attacker.velocity.y, rc.y))
		last_hitstop = float(prof.hitstop) * (1.0 + (mult - 1.0) * 0.5)
		hitstop = maxf(hitstop, last_hitstop)
		hitstop_count += 1
		last_shake = float(prof.shake) * mult
		add_shake(last_shake)
		var point := hb.intersection(hurt).get_center()
		fx.burst(point, dir, int(prof.sparks), 1.0 if not prof.launch else 1.4)

func _draw() -> void:
	draw_rect(Rect2(-100, -100, 1480, 920), Color(0.07, 0.07, 0.1))
	for i in 12:
		var x := 60.0 + i * 110.0
		draw_line(Vector2(x, 0), Vector2(x, FLOOR_Y), Color(1, 1, 1, 0.03), 2)
	draw_rect(Rect2(-100, FLOOR_Y, 1480, 300), Color(0.15, 0.15, 0.2))
	draw_line(Vector2(WALL_L, FLOOR_Y), Vector2(WALL_R, FLOOR_Y), Color(0.6, 0.6, 0.75), 3)
	draw_rect(Rect2(-100, -100, WALL_L + 100, 920), Color(0.12, 0.12, 0.17))
	draw_rect(Rect2(WALL_R, -100, 200, 920), Color(0.12, 0.12, 0.17))

func _draw_debug() -> void:
	if not debug: return
	debug_layer.draw_rect(player.hurtbox(), Color(0.2, 1, 0.3, 0.8), false, 2)
	for t in targets:
		debug_layer.draw_rect(t.hurtbox(), Color(0.2, 1, 0.3, 0.8), false, 2)
	for h in player.current_hitboxes():
		debug_layer.draw_rect(h.rect, Color(1, 0.2, 0.2, 0.35), true)
		debug_layer.draw_rect(h.rect, Color(1, 0.2, 0.2, 1), false, 2)
	var font: Font = load("res://assets/ui_font.otf")
	debug_layer.draw_string(font, player.global_position + Vector2(-60, -250), "%s 滯空%.2f" % [player.move_name, maxf(player.hang_t, 0)], HORIZONTAL_ALIGNMENT_LEFT, -1, 16)
	debug_layer.draw_string(font, dummy.global_position + Vector2(-60, -250), "連段 %d/%d" % [dummy.juggle_hits, Feel.AIR_JUGGLE_LIMIT], HORIZONTAL_ALIGNMENT_LEFT, -1, 16)

## 能量條（畫面上方中央）
func _draw_hud() -> void:
	var w := 360.0
	var pos := Vector2(640 - w / 2, 66)
	var ratio: float = player.meter / Feel.METER_MAX
	var full := ratio >= 1.0
	hud.draw_rect(Rect2(pos, Vector2(w, 16)), Color(0.1, 0.1, 0.18, 0.9))
	var c := Color(1, 0.85, 0.25) if full else Color(0.35, 0.75, 1.0)
	if full: c = c.lerp(Color.WHITE, 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.012))
	hud.draw_rect(Rect2(pos, Vector2(w * ratio, 16)), c)
	hud.draw_rect(Rect2(pos, Vector2(w, 16)), Color(1, 1, 1, 0.7), false, 2)
	var font: Font = load("res://assets/ui_font.otf")
	var txt := "必殺 READY！（L）" if full else "能量"
	hud.draw_string(font, pos + Vector2(0, -6), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 1, 0.9))
