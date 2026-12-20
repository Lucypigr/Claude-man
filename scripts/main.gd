extends Node2D
## 場地與遊戲總管：主選單、對戰（玩家 vs AI，三戰兩勝）與訓練場（木樁）、暫停、設定。
## 統一處理打擊停頓、畫面震動、命中判定（依陣營）、必殺放慢/變暗、除錯顯示與 HUD。

const FLOOR_Y := 620.0
const WALL_L := 40.0
const WALL_R := 1240.0
const FIGHTER := preload("res://scripts/fighter.gd")
const AI_CTRL := preload("res://scripts/ai_controller.gd")
const KEYBOARD := preload("res://scripts/keyboard_controller.gd")

var start_mode := "menu"     # 開始畫面：menu / versus / training（測試可在加入場景前修改）
var mode := ""
var difficulty := "normal"   # easy / normal / hard
var ai_vs_ai := false        # 測試用：玩家角色也交給 AI

var player: CharacterBody2D  # 玩家角色（陣營 0）
var enemy: CharacterBody2D   # 對戰模式的 AI 對手（陣營 1）
var dummy: CharacterBody2D   # 訓練場木樁（陣營 1）
var actors: Array = []       # 可被命中的所有角色/木樁
var match_ctl: Node2D
var targets: Array = []      # （M01 相容）訓練場的木樁
var fx: Node2D
var camera: Camera2D
var debug_layer: Node2D
var info: Label
var touch: Node2D
var hitstop := 0.0
var shake := 0.0
var debug := false
var hitstop_count := 0      # 測試用統計
var block_count := 0
var last_hitstop := 0.0
var last_shake := 0.0
# ---- M02 ----
var time_scale := 1.0       # 必殺/KO 放慢時 < 1
var dim := 0.0              # 必殺畫面變暗程度
var dim_layer: Node2D
var hud: Node2D
# ---- M03 ----
var ui: CanvasLayer
var btn_restart: Button     # 比賽結束的 REMATCH 按鈕（M03 測試相容）
# ---- M04 ----
var screen := "menu"        # menu / game
var paused := false
var audio: Node
var bg: Node2D
var menus: CanvasLayer
var flash_rect: ColorRect
var flash := 0.0
# ---- M05 ----
var effects_high := true
var fps_label: Label
var debug_panel: CanvasLayer
var perf_us := 0            # 測試/效能：最近一幀邏輯耗時（微秒）
var _dim_drawn := 0.0
# ---- M06 ----
var street_ctl: Node2D
var arena_bodies: Array = []
var stage_id := "street1"
# ---- M07 ----
var run: RunState = null     # 進行中的肉鴿一局（null = 非肉鴿模式）
var run_ctl: Node2D
var run_ui: Control
# ---- M08 ----
var ko_slow_t := 0.0
var room_cfg := {}           # 目前測試房的設定（重來用）

func _ready() -> void:
	_setup_input()
	_build_world()
	audio = Node.new()
	audio.set_script(load("res://scripts/audio.gd"))
	add_child(audio)
	bg = Node2D.new()
	bg.set_script(load("res://scripts/background.gd"))
	add_child(bg)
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
	ui = CanvasLayer.new()
	add_child(ui)
	touch = Node2D.new()
	touch.set_script(load("res://scripts/touch_controls.gd"))
	touch.force_show = OS.has_feature("web_android") or OS.has_feature("web_ios") or "--touch" in OS.get_cmdline_user_args()
	touch.is_ready_fn = func(action): return action != "super" or (player != null and player.meter >= player.meter_max())
	ui.add_child(touch)
	info = Label.new()
	info.position = Vector2(16, 4)
	info.add_theme_font_size_override("font_size", 15)
	info.modulate = Color(1, 1, 1, 0.75)
	ui.add_child(info)
	hud = Node2D.new()
	hud.draw.connect(_draw_hud)
	ui.add_child(hud)
	match_ctl = Node2D.new()
	match_ctl.set_script(load("res://scripts/match.gd"))
	match_ctl.game = self
	ui.add_child(match_ctl)
	street_ctl = Node2D.new()
	street_ctl.set_script(load("res://scripts/street.gd"))
	street_ctl.visible = false
	ui.add_child(street_ctl)
	run_ctl = Node2D.new()
	run_ctl.set_script(load("res://scripts/run.gd"))
	run_ctl.visible = false
	ui.add_child(run_ctl)
	flash_rect = ColorRect.new()
	flash_rect.size = Vector2(1280, 720)
	flash_rect.color = Color(1, 1, 1, 0)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(flash_rect)
	menus = CanvasLayer.new()
	menus.set_script(load("res://scripts/menus.gd"))
	menus.game = self
	add_child(menus)
	btn_restart = menus.btn_rematch
	run_ui = Control.new()
	run_ui.set_script(load("res://scripts/run_ui.gd"))
	menus.root.add_child(run_ui)
	run_ui.setup(self, menus)
	fps_label = Label.new()
	fps_label.position = Vector2(8, 696)
	fps_label.add_theme_font_size_override("font_size", 14)
	fps_label.modulate = Color(0.6, 1, 0.6, 0.85)
	ui.add_child(fps_label)
	debug_panel = CanvasLayer.new()
	debug_panel.set_script(load("res://scripts/debug_panel.gd"))
	debug_panel.game = self
	add_child(debug_panel)
	Tune.load_saved()
	apply_video_settings()
	if start_mode == "menu": go_menu()
	else: set_mode(start_mode)

## 套用特效等級與 FPS 顯示（設定選單呼叫）。
func apply_video_settings() -> void:
	effects_high = audio.effects_high
	fx.quality_high = effects_high
	bg.quality_high = effects_high
	fps_label.visible = audio.show_fps

func set_effects_high(on: bool) -> void:
	audio.effects_high = on; audio.save_settings(); apply_video_settings()

func set_show_fps(on: bool) -> void:
	audio.show_fps = on; audio.save_settings(); apply_video_settings()

func toggle_fullscreen() -> void:
	var fs := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if fs else DisplayServer.WINDOW_MODE_FULLSCREEN)

# ---------------- 畫面流程（M04） ----------------
func sfx(name: String, pitch := 1.0) -> void:
	if audio: audio.play(name, pitch)

func flash_white(a := 0.85) -> void:
	flash = maxf(flash, a)

func go_menu() -> void:
	run = null                 # 中途回主選單：存檔保留，可從 STREET → CONTINUE 繼續
	_clear_actors()
	screen = "menu"
	paused = false
	mode = ""
	match_ctl.visible = false
	menus.over_box.visible = false
	menus.set_in_game(false)
	touch.enabled = false
	info.text = ""
	debug_panel.set_available(false)
	menus.show_panel("main")

func start_versus(diff: String) -> void:
	difficulty = diff
	run = null
	set_mode("versus")

func start_training() -> void:
	run = null
	set_mode("training")

## M06 固定關卡（測試與相容用）。主選單的 STREET 改走 M07 肉鴿（open_street_menu）。
func start_street(sid := "street1") -> void:
	stage_id = sid
	run = null
	set_mode("street")

# ---------------- M07 肉鴿 ----------------
func open_street_menu() -> void:
	run_ui.show_setup()

## 開新的一局（seed_text 空白 = 隨機）。
func start_run(seed_text := "") -> void:
	run = RunState.new_run(RunState.parse_seed(seed_text))
	set_mode("street")

## 繼續存檔中的一局（重新整理網頁後）。回傳是否成功。
func continue_run() -> bool:
	var r := RunState.load_saved()
	if r == null:
		run_ui.show_setup(); return false
	run = r
	set_mode("street")
	if r.phase == "pick": run_ctl._open_pick()
	elif r.phase == "shop":
		hold(true); run_ui.show_shop(r)
	return true

## M08：訓練場測試房。cfg = {kind: "boss"/"enemy", id, affix, upgrades: {id: 層數}, count}
func start_room(cfg: Dictionary) -> void:
	room_cfg = cfg.duplicate(true)
	run = RunState.new_room(str(cfg.kind), str(cfg.id), str(cfg.get("affix", "")), cfg.get("upgrades", {}), int(cfg.get("count", 2)))
	set_mode("street")
	var s: Dictionary = street_ctl.layout.sections[0]
	player.position.x = float(s.x0) + StreetData.LOCK_TRIGGER - 120.0     # 一走就進場
	camera.position.x = street_ctl.camera_x(player.position.x)

func restart_room() -> void:
	if not room_cfg.is_empty(): start_room(room_cfg)

## 局內暫停（選強化卡、商店、過場）：遊戲停止但不開暫停選單。
func hold(on: bool) -> void:
	paused = on
	touch.enabled = not on

func on_run_section_cleared(last: bool) -> void:
	if run != null: run_ctl.section_cleared(last)

func on_mob_killed(m: Node2D) -> void:
	if run != null: run_ctl.on_kill(m)

func on_move_spawn(f: Node2D, ev: String) -> void:
	if mode == "street": street_ctl.on_move_spawn(f, ev)

func on_fighter_event(f: Node2D, ev: String, move_name: String, target: Node2D) -> void:
	if run != null and mode == "street": run_ctl.on_fighter_event(f, ev, move_name, target)

## 換下一條街：重建街道，玩家保留血量/能量/強化。
func rebuild_run_street() -> void:
	street_ctl.teardown()
	street_ctl.setup(self, "", run.street_layout())
	street_ctl.visible = true
	run_ctl.clear_world()
	player.position = Vector2(320, FLOOR_Y)
	player.velocity = Vector2.ZERO
	player.state = "idle"
	actors = [player]
	camera.position = Vector2(640, 360)

## 街頭模式結束（過關或血量歸零）：延遲一下再顯示按鈕。
func on_street_over(cleared: bool) -> void:
	if run != null:
		if not cleared: run_ctl.finish(false)
		return
	get_tree().create_timer(1.4, true, true).timeout.connect(func():
		if mode == "street": menus.show_street_over(cleared))

## 被擊飛的敵人撞到其他敵人：小傷害＋受擊＋火花。
func apply_bump(src: Node2D, dst: Node2D) -> void:
	var dir := 1 if dst.global_position.x >= src.global_position.x else -1
	var prof: Dictionary = Feel.HIT["bump"]
	dst.take_hit(dir, prof, 1.0)
	var point: Vector2 = (src.hurtbox().get_center() + dst.hurtbox().get_center()) * 0.5
	fx.burst(point, dir, int(prof.sparks), 1.0)
	hitstop = maxf(hitstop, float(prof.hitstop) * Tune.hitstop_mul)
	add_shake(float(prof.shake) * Tune.shake_mul)
	sfx(prof.sfx, 0.9)

func pause_game() -> void:
	if screen != "game" or paused: return
	paused = true
	touch.enabled = false
	sfx("ui_open")
	menus.show_panel("pause")
	if run != null and mode == "street": run_ui.show_owned(run)

func resume_game() -> void:
	paused = false
	touch.enabled = true
	sfx("ui_close")
	menus.show_panel("")
	run_ui.show_owned(null)

func restart_current() -> void:
	paused = false
	touch.enabled = true
	menus.show_panel("")
	if mode == "versus": restart_match()
	elif mode == "street" and run != null and run.sandbox: restart_room()
	elif mode == "street" and run != null: start_run(str(run.seed_value))     # 肉鴿：同 seed 重新開始
	else: set_mode(mode)      # 訓練場、街頭模式：重新開始

func _clear_actors() -> void:
	if street_ctl and street_ctl.visible: street_ctl.teardown()
	if run_ctl: run_ctl.teardown()
	if run_ui: run_ui.hide_all(); run_ui.show_owned(null)
	for b in arena_bodies: b.collision_layer = 1
	camera.position = Vector2(640, 360)
	bg.set_theme("arena")
	menus.hide_street_over()
	for a in [player, enemy, dummy]:
		if a != null and is_instance_valid(a): a.queue_free(); remove_child(a)
	player = null; enemy = null; dummy = null
	actors = []; targets = []

func _setup_input() -> void:
	var map := {
		"move_left": [KEY_A], "move_right": [KEY_D], "jump": [KEY_SPACE], "up_jump": [KEY_W], "aim_up": [KEY_W], "super": [KEY_L],
		"dash": [KEY_SHIFT], "light": [KEY_J], "heavy": [KEY_K], "debug": [KEY_F1],
		"guard": [KEY_S], "mode": [KEY_F2], "difficulty": [KEY_F3], "restart": [KEY_R], "pause": [KEY_ESCAPE, KEY_P], "dev_panel": [KEY_F4], "show_fps": [KEY_F5],
	}
	for action in map:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
			for k in map[action]:
				var ev := InputEventKey.new()
				ev.physical_keycode = k
				InputMap.action_add_event(action, ev)

func _add_box(rect: Rect2) -> StaticBody2D:
	var body := StaticBody2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var cs := CollisionShape2D.new()
	cs.shape = shape
	body.position = rect.get_center()
	body.add_child(cs)
	body.collision_layer = 1
	add_child(body)
	arena_bodies.append(body)
	return body

func _build_world() -> void:
	_add_box(Rect2(-200, FLOOR_Y, 1680, 400))           # 地面
	_add_box(Rect2(WALL_L - 400, -800, 400, 1800))       # 左牆
	_add_box(Rect2(WALL_R, -800, 400, 1800))             # 右牆
	_add_box(Rect2(-200, -1200, 1680, 400))              # 天花板（場外）

# ---------------- 模式 ----------------
func _new_fighter(team: int, x: float, col: Color, back: Color) -> CharacterBody2D:
	var f := CharacterBody2D.new()
	f.set_script(FIGHTER)
	f.game = self
	f.team = team
	f.position = Vector2(x, FLOOR_Y)
	f.color = col
	f.back_color = back
	f.z_index = 5
	add_child(f)
	return f

func set_mode(m: String) -> void:
	_clear_actors()
	mode = m
	screen = "game"
	paused = false
	menus.show_panel("")
	menus.set_in_game(true)
	touch.enabled = true
	debug_panel.set_available(m == "training")
	hitstop = 0.0; time_scale = 1.0; dim = 0.0
	player = _new_fighter(0, 420, Color(0.95, 0.97, 1.0), Color(0.55, 0.62, 0.75))
	player.controller = AI_CTRL.new(difficulty) if ai_vs_ai else KEYBOARD.new()
	if m == "versus":
		enemy = _new_fighter(1, 900, Color(1.0, 0.38, 0.32), Color(0.62, 0.22, 0.2))
		enemy.controller = AI_CTRL.new(difficulty)
		player.opponent = enemy
		enemy.opponent = player
		actors = [player, enemy]
		targets = []
		match_ctl.setup(player, enemy)
	elif m == "street":
		for b in arena_bodies: b.collision_layer = 0      # 改用街道自己的地面與牆
		player.position = Vector2(320, FLOOR_Y)
		player.collision_mask = 1 | 8                      # 會被區段隱形牆擋住
		player.opponent = null                             # 多敵人：面向依輸入
		actors = [player]
		targets = []
		bg.set_theme("street")
		camera.position = Vector2(640, 360)
		if run != null:
			street_ctl.setup(self, "", run.street_layout())
			run_ctl.setup(self, run)
			player.max_hp = Feel.FIGHTER_HP
			run_ctl.apply_stats()
			player.hp = player.max_hp if run.hp <= 0 else mini(run.hp, player.max_hp)
			player.meter = minf(run.meter, player.meter_max())
			if run.section_i > 0:              # 讀檔：從下一個區段前的通道開始
				street_ctl.section_i = mini(run.section_i, street_ctl.layout.sections.size())
				var si: int = mini(run.section_i, street_ctl.layout.sections.size() - 1)
				player.position.x = float(street_ctl.layout.sections[si].x0) - 260.0
				camera.position.x = street_ctl.camera_x(player.position.x)
			if run.phase != "pick" and run.phase != "shop": run.phase = "fight"
			run_ctl.save()
		else:
			street_ctl.setup(self, stage_id)
	else:
		dummy = CharacterBody2D.new()
		dummy.set_script(load("res://scripts/dummy.gd"))
		dummy.game = self
		dummy.position = Vector2(820, FLOOR_Y)
		dummy.z_index = 4
		add_child(dummy)
		dummy.set("team", 1)
		actors = [player, dummy]
		targets = [dummy]
	match_ctl.visible = m == "versus"
	street_ctl.visible = m == "street"
	run_ctl.visible = m == "street" and run != null

func cycle_difficulty() -> void:
	var order := ["easy", "normal", "hard"]
	set_difficulty(order[(order.find(difficulty) + 1) % 3])

func set_difficulty(d: String) -> void:
	difficulty = d
	if enemy != null: enemy.controller.set_difficulty(d)
	if ai_vs_ai and player != null: player.controller.set_difficulty(d)

func restart_match() -> void:
	if mode == "versus": match_ctl.restart()

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("pause"):
		if screen == "game":
			if paused and menus.current_panel() == "pause": resume_game()
			elif not paused: pause_game()
		return
	if screen != "game": return
	if e.is_action_pressed("debug"): debug = not debug
	elif e.is_action_pressed("dev_panel") and mode == "training": debug_panel.toggle()
	elif e.is_action_pressed("show_fps"): set_show_fps(not audio.show_fps)
	elif e.is_action_pressed("mode"): set_mode("training" if mode == "versus" else "versus")
	elif e.is_action_pressed("difficulty"): cycle_difficulty()
	elif e.is_action_pressed("restart") and mode == "versus" and match_ctl.state == "over": restart_match()

# ---------------- 主迴圈 ----------------
func _fighters() -> Array:
	if mode == "street": return [player] + street_ctl.mobs.filter(func(x): return is_instance_valid(x))
	return [player, enemy] if enemy != null else [player]

func _process(_dt: float) -> void:
	if fps_label.visible:
		fps_label.text = "FPS %d  %s  logic %.2fms" % [Engine.get_frames_per_second(), "HIGH" if effects_high else "LOW", perf_us / 1000.0]

func _physics_process(dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	flash = move_toward(flash, 0.0, dt * 2.2)
	flash_rect.color.a = flash
	if screen != "game" or paused or player == null:
		audio.duck = false
		return
	for f in _fighters(): f.capture_input()
	time_scale = 1.0
	var want_dim := 0.0
	for f in _fighters():
		time_scale = minf(time_scale, _slowmo_of(f))
		if f.state == "attack" and f.move.get("dim", false): want_dim = Feel.SUPER_DIM
	if mode == "versus": time_scale = minf(time_scale, match_ctl.slowmo())
	if ko_slow_t > 0:                                   # M08：擊敗 Boss 慢動作
		ko_slow_t -= dt
		time_scale = minf(time_scale, BossData.KO_SLOWMO_SCALE)
	var sdt := dt * time_scale
	dim = move_toward(dim, want_dim, dt * 4.0)
	if hitstop > 0:
		hitstop -= dt
	else:
		# M05：每幀輪流決定雙方誰先行動，避免固定先手造成同時出招時左方占優
		var order := actors.duplicate()
		if Engine.get_physics_frames() % 2 == 1: order.reverse()
		for a in order:
			if is_instance_valid(a): a.tick(sdt)
		_push_apart()
		if mode == "street": street_ctl.tick(sdt)
		if mode == "street" and run != null: run_ctl.tick(sdt)
	if mode == "versus": match_ctl.tick(dt)
	if mode == "street":
		var cx: float = street_ctl.camera_x(player.global_position.x)
		camera.position.x = lerpf(camera.position.x, cx, 1.0 - exp(-8.0 * dt))
		dim_layer.position.x = camera.position.x - 640.0
	fx.tick(sdt)
	shake *= exp(-Feel.SHAKE_DECAY * dt)
	if shake < 0.3: shake = 0.0
	camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake
	_update_info()
	var over: bool = mode == "versus" and match_ctl.state == "over"
	if over and not menus.over_box.visible: btn_rematch_focus()
	menus.over_box.visible = over
	audio.duck = dim > 0.1 or time_scale < 0.99
	var fx_x: float = player.global_position.x
	if enemy != null: fx_x = (player.global_position.x + enemy.global_position.x) * 0.5
	elif dummy != null: fx_x = (player.global_position.x + dummy.global_position.x) * 0.5
	bg.focus_x = lerpf(bg.focus_x, fx_x, 0.08)
	bg.cam_x = camera.position.x
	# M05：只重畫有變化的圖層
	if debug or debug_layer.get_meta("was", false): debug_layer.queue_redraw()
	debug_layer.set_meta("was", debug)
	if absf(dim - _dim_drawn) > 0.001:
		_dim_drawn = dim; dim_layer.queue_redraw()
	if mode == "training": hud.queue_redraw()
	if touch.visible: touch.refresh()        # 必殺鍵依能量即時變色（有變化才重畫）
	perf_us = Time.get_ticks_usec() - t0

func btn_rematch_focus() -> void:
	menus.btn_rematch.grab_focus.call_deferred()

func _update_info() -> void:
	if mode != "training":
		info.text = ""
		return
	var mv: String = player.move_name if player.state == "attack" else ""
	if touch.visible:
		info.text = "▲+拳 上挑　空中 拳×3／重 下砸　衝刺中按拳 衝刺斬　必 必殺　防 防禦\n狀態: %s %s" % [player.state, mv]
	else:
		info.text = "A/D 移動  W/空白 跳  Shift 衝刺  J 輕攻擊  K 重攻擊  W+J 上挑  空中 J/K  衝刺+J 衝刺斬  L 必殺  S 防禦  F1 判定框%s  F2 模式\n狀態: %s %s" % [
		" [開]" if debug else "", player.state, mv]

## 雙方角色不重疊（地面上互推）。
func _push_apart() -> void:
	if enemy == null: return
	var d: float = enemy.global_position.x - player.global_position.x
	if absf(d) < Feel.BODY_PUSH_DIST and absf(enemy.global_position.y - player.global_position.y) < 120:
		if player.state in player.HURT_STATES and player.state != "hurt": return
		if enemy.state in enemy.HURT_STATES and enemy.state != "hurt": return
		var s := signf(d) if d != 0 else (1.0 if player.global_position.x < 640 else -1.0)
		var push := (Feel.BODY_PUSH_DIST - absf(d)) * 0.5
		player.position.x = clampf(player.position.x - push * s, WALL_L + 22, WALL_R - 22)
		enemy.position.x = clampf(enemy.position.x + push * s, WALL_L + 22, WALL_R - 22)

func add_shake(v: float) -> void:
	shake = maxf(shake, v)

func _slowmo_of(f: Node2D) -> float:
	if f.state != "attack": return 1.0
	for sm in f.move.get("slowmo", []):
		if f.move_t >= sm[0] and f.move_t <= sm[1]: return sm[2]
	return 1.0

func _player_slowmo() -> float:
	return _slowmo_of(player)

## 由攻擊方在出招影格呼叫：只命中不同陣營；命中觸發停頓、震動、火花；被防住則顯示格擋火花。
## 同一段判定對同一目標只命中一次。
func check_hit(attacker: Node2D, hb: Rect2, hit_name: String, hit_ids: Array, mult: float) -> void:
	for t in actors:
		if t == attacker or t in hit_ids: continue
		if int(t.get("team")) == int(attacker.team): continue
		if t.has_method("can_be_hit") and not t.can_be_hit(): continue
		var hurt: Rect2 = t.hurtbox()
		if not hb.intersects(hurt): continue
		hit_ids.append(t)
		var prof: Dictionary = Moves.hit_profile(hit_name)
		var odm: float = float(attacker.get("out_damage_mul")) if attacker.get("out_damage_mul") != null else 1.0
		if attacker.get("mods") != null and mode == "street" and run != null:     # M07：肉鴿強化傷害
			odm *= run.damage_mul(attacker.hp, attacker.max_hp, street_ctl.combo)
		if odm != 1.0:
			prof = prof.duplicate(); prof.damage = float(prof.damage) * odm
		var dir: int = attacker.facing
		var point := hb.intersection(hurt).get_center()
		if t.has_method("is_blocking_from") and t.is_blocking_from(dir, hit_name):
			t.take_block(dir, prof, mult, hit_name)
			block_count += 1
			hitstop = maxf(hitstop, Feel.GUARD_HITSTOP)
			add_shake(Feel.GUARD_SHAKE)
			fx.block_burst(point, dir)
			sfx("guard")
			if attacker.move_name != "super":
				attacker.meter = minf(attacker.meter_max(), attacker.meter + Feel.METER_GAIN * 0.3)
			continue
		var hang: bool = t.take_hit(dir, prof, mult)
		attacker.on_hit_confirm(t, prof, hang)
		if mode == "street" and attacker == player: street_ctl.on_mob_hurt(t)       # M08：菁英反擊等
		if prof.has("recoil"):
			var rc: Vector2 = prof.recoil
			attacker.velocity = Vector2(rc.x * dir, minf(attacker.velocity.y, rc.y))
		last_hitstop = float(prof.hitstop) * (1.0 + (mult - 1.0) * 0.5) * Tune.hitstop_mul
		hitstop = maxf(hitstop, last_hitstop)
		hitstop_count += 1
		if mode == "street" and attacker == player: street_ctl.on_player_hit()
		if mode == "street" and t == player: street_ctl.on_player_hurt()
		last_shake = float(prof.shake) * mult * Tune.shake_mul
		add_shake(last_shake)
		fx.burst(point, dir, int(prof.sparks), 1.0 if not prof.launch else 1.4)
		sfx(prof.get("sfx", "hit_light"))

## 背景改由 background.gd 繪製（M04）。

func _draw_debug() -> void:
	if not debug: return
	var font: Font = load("res://assets/ui_font.otf")
	for a in actors:
		debug_layer.draw_rect(a.hurtbox(), Color(0.2, 1, 0.3, 0.8), false, 2)
	for f in _fighters():
		for h in f.current_hitboxes():
			debug_layer.draw_rect(h.rect, Color(1, 0.2, 0.2, 0.35), true)
			debug_layer.draw_rect(h.rect, Color(1, 0.2, 0.2, 1), false, 2)
		var extra := ""
		if f.controller != null and f.controller.get("mode") != null: extra = " AI:" + f.controller.mode
		debug_layer.draw_string(font, f.global_position + Vector2(-60, -250), "%s 滯空%.2f%s" % [f.move_name if f.state == "attack" else f.state, maxf(f.hang_t, 0), extra], HORIZONTAL_ALIGNMENT_LEFT, -1, 16)
	if dummy != null:
		debug_layer.draw_string(font, dummy.global_position + Vector2(-60, -250), "連段 %d/%d" % [dummy.juggle_hits, Feel.AIR_JUGGLE_LIMIT], HORIZONTAL_ALIGNMENT_LEFT, -1, 16)

## 訓練場的能量條（畫面上方中央）；對戰模式的 HUD 由 match.gd 繪製。
func _draw_hud() -> void:
	if mode != "training": return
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
