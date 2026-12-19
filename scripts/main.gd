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
	ui.add_child(touch)
	info = Label.new()
	info.position = Vector2(16, 10)
	info.add_theme_font_size_override("font_size", 18)
	info.modulate = Color(1, 1, 1, 0.75)
	ui.add_child(info)

func _setup_input() -> void:
	var map := {
		"move_left": [KEY_A], "move_right": [KEY_D], "jump": [KEY_W, KEY_SPACE],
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
	if hitstop > 0:
		hitstop -= dt
	else:
		player.tick(dt)
		dummy.tick(dt)
	fx.tick(dt)
	shake *= exp(-Feel.SHAKE_DECAY * dt)
	if shake < 0.3: shake = 0.0
	camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake
	var mv: String = player.move_name if player.state == "attack" else ""
	if touch.visible:
		info.text = "◀ ▶ 移動　拳：三段連擊　重：按住蓄力飛踢　跳／衝\n狀態: %s %s" % [player.state, mv]
	else:
		info.text = "A/D 移動  W/空白 跳  Shift 衝刺  J 輕攻擊(三段)  K 重攻擊(按住蓄力)  F1 判定框%s\n狀態: %s %s" % [
		" [開]" if debug else "", player.state, mv]
	queue_redraw()
	debug_layer.queue_redraw()

func add_shake(v: float) -> void:
	shake = maxf(shake, v)

## 由攻擊方在出招影格呼叫：命中則觸發停頓、震動、火花，同一招對同一目標只命中一次。
func check_hit(attacker: Node2D, hb: Rect2, move: Dictionary, hit_ids: Array, mult: float) -> void:
	for t in targets:
		if t in hit_ids: continue
		var hurt: Rect2 = t.hurtbox()
		if not hb.intersects(hurt): continue
		hit_ids.append(t)
		var prof: Dictionary = Feel.HIT[move.hit]
		var dir: int = attacker.facing
		t.take_hit(dir, prof, mult)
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
	var hb = player.current_hitbox()
	if hb != null:
		debug_layer.draw_rect(hb, Color(1, 0.2, 0.2, 0.35), true)
		debug_layer.draw_rect(hb, Color(1, 0.2, 0.2, 1), false, 2)
