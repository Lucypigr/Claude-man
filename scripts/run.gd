extends Node2D
## M07 街頭肉鴿流程控制：區段清空 → 三選一強化 → 街尾商店 → 過場 → 下一條街；死亡/通關結算；
## 招式強化特效（震波、爆炸、殘影、衝擊波）的判定與繪製；金錢掉落；局內存檔。
## 狀態與規則在 scripts/run_state.gd，介面在 scripts/run_ui.gd，資料在 data/run.gd、data/upgrades.gd。

var game: Node
var run: RunState
var font: Font
var cjk: Font
var world: Node2D               # 世界座標圖層：特效與金幣
var effects: Array = []         # 進行中的招式強化特效
var coins: Array = []           # [{pos, vel, t, value}]
var transition_t := 0.0
var fx_hits := 0                # 測試用：招式強化命中次數
var coin_collected := 0         # 測試用

func setup(g: Node, r: RunState) -> void:
	game = g
	run = r
	font = load("res://assets/fonts/kenney_future.ttf")
	cjk = load("res://assets/ui_font.otf")
	if world == null or not is_instance_valid(world):
		world = Node2D.new()
		world.z_index = 9
		world.draw.connect(_draw_world)
		game.add_child(world)
	clear_world()
	visible = true

func teardown() -> void:
	clear_world()
	transition_t = 0.0
	visible = false

func clear_world() -> void:
	effects = []; coins = []
	if world and is_instance_valid(world): world.queue_redraw()

## 把強化的數值套到玩家（最大血量變化時，增加的部分同時回血）。
func apply_stats() -> void:
	var p: Node2D = game.player
	if p == null: return
	p.mods = run
	var new_max := run.max_hp(Feel.FIGHTER_HP)
	var delta: int = new_max - p.max_hp
	p.max_hp = new_max
	if delta > 0: p.hp += delta
	p.hp = clampi(p.hp, 1 if not p.ko else 0, p.max_hp)
	p.meter = minf(p.meter, p.meter_max())

func snapshot_player() -> void:
	if game.player:
		run.hp = game.player.hp
		run.meter = game.player.meter
	run.best_combo = maxi(run.best_combo, game.street_ctl.best_combo)

func save() -> void:
	snapshot_player()
	run.save()

# ---------------- 流程 ----------------
## street.gd 在區段清空時呼叫。
func section_cleared(last: bool) -> void:
	run.section_i = game.street_ctl.section_i
	if run.sandbox:                                  # M08：測試房：清空後 1.5 秒重來
		get_tree().create_timer(1.5, true, true).timeout.connect(func(): if game.run == run: game.restart_room())
		return
	_open_pick()

func _open_pick() -> void:
	if run.pending_offer.is_empty(): run.roll_offer()
	run.phase = "pick"
	if run.pending_offer.is_empty():        # 所有強化都已達上限：直接略過
		_after_pick(); return
	save()
	game.hold(true)
	game.run_ui.show_cards(run.pending_offer, run.rerolls)

func choose(index: int) -> void:
	if run.phase != "pick" or index < 0 or index >= run.pending_offer.size(): return
	var id: String = run.pending_offer[index]
	if not run.take(id): return
	apply_stats()
	game.sfx("ui_confirm", 1.1)
	game.run_ui.hide_cards()
	_after_pick()

func reroll() -> void:
	if run.phase != "pick" or run.rerolls <= 0: return
	run.reroll()
	save()
	game.sfx("ui_toggle")
	game.run_ui.show_cards(run.pending_offer, run.rerolls)

func _after_pick() -> void:
	if run.bonus_picks > 0 and not run.available().is_empty():      # M08：菁英掉落的額外三選一
		run.bonus_picks -= 1
		run.pending_offer = []
		_open_pick(); return
	if run.section_i >= run.sections_in_street():
		if run.is_last_street():
			finish(true); return
		run.phase = "shop"
		save()
		game.hold(true)
		game.run_ui.show_shop(run)
	else:
		run.phase = "fight"
		save()
		game.hold(false)

func buy(item: String) -> bool:
	if run.phase != "shop" or not RunData.SHOP.has(item): return false
	var cfg: Dictionary = RunData.SHOP[item]
	if run.money < int(cfg.price): return false
	var p: Node2D = game.player
	if item == "heal":
		if p.hp >= p.max_hp: return false
		p.hp = mini(p.max_hp, p.hp + int(cfg.heal))
	elif item == "reroll":
		run.rerolls += 1
	run.money -= int(cfg.price)
	game.sfx("ui_confirm", 1.2)
	save()
	game.run_ui.show_shop(run)
	return true

func leave_shop() -> void:
	if run.phase != "shop": return
	game.run_ui.hide_shop()
	next_street()

func next_street() -> void:
	run.street_i += 1
	run.section_i = 0
	run.phase = "fight"
	game.rebuild_run_street()
	save()
	transition_t = RunData.TRANSITION_TIME
	game.hold(true)
	game.sfx("ui_open")

## 死亡或通關：清除存檔並顯示結算。
func finish(cleared: bool) -> void:
	if run.phase == "over": return
	if run.sandbox:
		run.phase = "over"
		get_tree().create_timer(1.4, true, true).timeout.connect(func(): if game.run == run: game.restart_room())
		return
	snapshot_player()
	run.cleared = cleared
	run.phase = "over"
	RunState.clear_save()
	if cleared:
		game.hold(true)
		game.sfx("ui_confirm")
		game.run_ui.show_result(run)
	else:
		get_tree().create_timer(1.4, true, true).timeout.connect(func():
			if game.run == run: game.run_ui.show_result(run))

func on_kill(m: Node2D) -> void:
	run.kills += 1
	var t: String = str(m.get_meta("mob_type", "default"))
	var value := int(RunData.MONEY.get(t, RunData.MONEY.default))
	if m.has_meta("elite"):                         # M08：菁英掉較多金錢，並可能多一次強化選擇
		value = int(round(value * float(EliteData.ELITE.money_mul)))
		if randf() < float(EliteData.ELITE.bonus_pick_chance): run.bonus_picks += 1
	if value > 0: coins.append({"pos": m.global_position + Vector2(0, -80), "vel": Vector2(randf_range(-180, 180), -420), "t": 0.0, "value": value})
	var heal := int(run.stat("kill_heal"))
	var p: Node2D = game.player
	if heal > 0 and not p.ko: p.hp = mini(p.max_hp, p.hp + heal)

# ---------------- 每幀 ----------------
func _process(dt: float) -> void:
	if transition_t > 0 and game and game.mode == "street":
		transition_t -= dt
		if transition_t <= 0: game.hold(false)
		queue_redraw()

func tick(dt: float) -> void:
	var p: Node2D = game.player
	for c in coins.duplicate():
		c.t += dt
		if c.t < RunData.COIN_MAGNET_DELAY:
			c.vel.y += 1600.0 * dt
			c.pos += c.vel * dt
			if c.pos.y > 600: c.pos.y = 600; c.vel = Vector2(c.vel.x * 0.5, -c.vel.y * 0.3)
		else:
			var target: Vector2 = p.global_position + Vector2(0, -100)
			var k := minf(1.0, (c.t - RunData.COIN_MAGNET_DELAY) * 3.0)
			c.pos = c.pos.move_toward(target, (500.0 + 1600.0 * k) * dt)
			if c.pos.distance_to(target) < 30:
				run.money += int(c.value); coin_collected += int(c.value)
				coins.erase(c)
				game.sfx("ui_select", 1.6)
				continue
		if c.t > RunData.COIN_LIFETIME: coins.erase(c)
	_tick_effects(dt)
	world.queue_redraw()
	queue_redraw()

# ---------------- 招式強化 ----------------
func on_fighter_event(f: Node2D, ev: String, move_name: String, target: Node2D) -> void:
	if f != game.player or run == null: return
	for e in run.fx_for(move_name + ":" + ev): spawn_fx(f, e, target)

func spawn_fx(f: Node2D, e: Dictionary, target: Node2D) -> void:
	var fx: Dictionary = e.fx
	var dir: int = f.facing
	var base := {"kind": fx.kind, "t": 0.0, "damage": float(e.damage), "dir": dir, "ids": []}
	match fx.kind:
		"wave":
			var sz: Vector2 = fx.get("size", Vector2(70, 90))
			base.merge({"pos": Vector2(f.global_position.x + dir * 60, 620), "vel": dir * float(fx.get("speed", 900)), "life": float(fx.get("life", 0.45)), "size": sz})
			effects.append(base)
		"quake":
			var sz2: Vector2 = fx.get("size", Vector2(60, 70))
			for d in [-1, 1]:
				var q := base.duplicate(true)
				q.merge({"pos": Vector2(f.global_position.x + d * 30, 620), "vel": d * float(fx.get("speed", 800)), "life": float(fx.get("life", 0.4)), "size": sz2, "dir": d}, true)
				effects.append(q)
			game.add_shake(8.0)
		"burst":
			var c: Vector2 = target.hurtbox().get_center() if target and is_instance_valid(target) else f.global_position + Vector2(dir * 90, -120)
			var r := float(fx.get("radius", 130))
			base.merge({"pos": c, "radius": r, "life": 0.28})
			effects.append(base)
			_fx_hit(Rect2(c - Vector2(r, r), Vector2(r, r) * 2), base)     # 爆炸瞬間判定
			game.add_shake(7.0)
			game.sfx("hit_heavy", 1.3)
		"ghost":
			var x0: float = minf(f.move_start_x, f.global_position.x)
			var x1: float = maxf(f.move_start_x, f.global_position.x)
			base.merge({"rect": Rect2(x0 - 40, 440, (x1 - x0) + 80, 180), "life": float(fx.get("life", 0.6)), "interval": float(fx.get("interval", 0.2)), "next": 0.0})
			effects.append(base)

func _tick_effects(dt: float) -> void:
	for e in effects.duplicate():
		e.t += dt
		match e.kind:
			"wave", "quake":
				e.pos.x += e.vel * dt
				_fx_hit(Rect2(e.pos - Vector2(e.size.x / 2, e.size.y), e.size), e)
			"ghost":
				e.next -= dt
				if e.next <= 0:
					e.next = e.interval; e.ids = []        # 每隔一段時間可再命中
					_fx_hit(e.rect, e)
		if e.t >= e.life: effects.erase(e)

func _fx_hit(rect: Rect2, e: Dictionary) -> void:
	var p: Node2D = game.player
	for m in game.street_ctl.alive_mobs():
		if m in e.ids or not m.can_be_hit(): continue
		if not rect.intersects(m.hurtbox()): continue
		e.ids.append(m)
		var prof: Dictionary = Feel.HIT["bump"].duplicate()
		prof.damage = float(e.damage) * run.damage_mul(p.hp, p.max_hp, game.street_ctl.combo)
		prof.meter = 2
		var dir: int = 1 if m.global_position.x >= rect.get_center().x else -1
		if e.kind == "wave": dir = e.dir
		m.take_hit(dir, prof, 1.0)
		p.meter = minf(p.meter_max(), p.meter + 2.0 * (1.0 + run.stat("meter_gain")))
		fx_hits += 1
		game.street_ctl.on_player_hit()
		game.fx.burst(m.hurtbox().get_center(), dir, 12, 1.0)
		game.hitstop = maxf(game.hitstop, 0.04)
		game.sfx("hit_light", 1.15)

# ---------------- 繪製 ----------------
func _draw_world() -> void:
	for e in effects:
		var a: float = clampf(1.0 - e.t / e.life, 0, 1)
		match e.kind:
			"wave", "quake":
				var col := Color(0.55, 0.85, 1.0, 0.8 * a) if e.kind == "wave" else Color(1.0, 0.7, 0.3, 0.8 * a)
				var h: float = e.size.y
				var x: float = e.pos.x
				var d: float = float(e.dir)
				world.draw_colored_polygon(PackedVector2Array([Vector2(x - d * 40, 620), Vector2(x + d * 10, 620 - h), Vector2(x + d * 30, 620)]), col)
				world.draw_line(Vector2(x - d * 90, 618), Vector2(x + d * 30, 618), Color(1, 1, 1, 0.6 * a), 4)
			"burst":
				var r: float = e.radius * (0.4 + 0.6 * clampf(e.t / 0.12, 0, 1))
				world.draw_circle(e.pos, r, Color(1, 0.55, 0.2, 0.35 * a))
				world.draw_arc(e.pos, r, 0, TAU, 32, Color(1, 0.9, 0.5, a), 5, true)
			"ghost":
				var rc: Rect2 = e.rect
				for i in 4:
					var gx := rc.position.x + rc.size.x * (i + 0.5) / 4.0
					world.draw_line(Vector2(gx - 30, rc.end.y - 10), Vector2(gx + 30, rc.position.y + 20), Color(0.6, 0.9, 1.0, 0.5 * a), 6, true)
				world.draw_rect(rc, Color(0.4, 0.8, 1.0, 0.12 * a))
	for c in coins:
		var s := 1.0 + 0.15 * sin(c.t * 12.0)
		world.draw_circle(c.pos, 9 * s, Color(1, 0.82, 0.25))
		world.draw_arc(c.pos, 9 * s, 0, TAU, 16, Color(0.7, 0.45, 0.05), 2, true)
		world.draw_line(c.pos + Vector2(0, -4), c.pos + Vector2(0, 4), Color(0.7, 0.45, 0.05), 2)

## 局內 HUD（金錢、第幾條街）與街道過場（UI 層）。
func _draw() -> void:
	if run == null or game == null or game.mode != "street": return
	draw_string(cjk, Vector2(760, 96), "$ %d" % run.money, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1, 0.85, 0.3))
	draw_string(font, Vector2(880, 96), "STREET %d / %d" % [run.street_i + 1, run.plan.size()], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1, 1, 1, 0.8))
	if transition_t > 0:
		var k := clampf(minf(RunData.TRANSITION_TIME - transition_t, transition_t) / 0.3, 0, 1)
		draw_rect(Rect2(0, 0, 1280, 720), Color(0.02, 0.02, 0.05, 0.85 * k))
		draw_string(font, Vector2(0, 280), "STREET %d" % (run.street_i + 1), HORIZONTAL_ALIGNMENT_CENTER, 1280, 84, Color(1, 0.88, 0.35, k))
		draw_string(font, Vector2(0, 336), str(run.street().name), HORIZONTAL_ALIGNMENT_CENTER, 1280, 30, Color(1, 1, 1, 0.85 * k))
		var ids := run.upgrades.keys()
		var x0 := 640.0 - ids.size() * 30.0
		for i in ids.size():
			var c := Vector2(x0 + i * 60.0 + 30.0, 420)
			var u: Dictionary = UpgradeData.UPGRADES[ids[i]]
			var col: Color = UpgradeData.RARITY[u.rarity].color
			col.a = k
			draw_arc(c, 24, 0, TAU, 28, col, 3, true)
			RunUI.draw_icon(self, str(u.get("icon", "")), c, 16.0, Color(1, 1, 1, k))
			if int(run.upgrades[ids[i]]) > 1:
				draw_string(font, c + Vector2(14, 26), "x%d" % run.upgrades[ids[i]], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, k))
		if ids.is_empty():
			draw_string(cjk, Vector2(0, 430), "尚未取得強化", HORIZONTAL_ALIGNMENT_CENTER, 1280, 20, Color(1, 1, 1, 0.6 * k))
