extends Node2D
## 街頭清關模式：區段鎖定/解鎖、波次生成與清空判定、攻擊權杖、敵人間距與互撞、相機目標、
## 補血物、擊倒/連段計數、STAGE CLEAR / GAME OVER，並繪製街頭模式 HUD（放在 UI 層）。
## 關卡與敵人資料在 data/street.gd。

const FIGHTER := preload("res://scripts/fighter.gd")
const MOB := preload("res://scripts/mob_controller.gd")
const BOSS := preload("res://scripts/boss_controller.gd")
const LOCK_LAYER := 8

var game: Node
var stage_id := "street1"
var layout: Dictionary
var state := "advance"         # advance / locked / stage_clear / game_over
var section_i := 0             # 目前（或下一個）區段
var wave_i := 0
var queue: Array = []          # 待生成 [{type, side, t}]
var wave_t := 0.0
var mobs: Array = []           # 在場敵人（含死亡淡出中）
var tokens: Array = []         # 持有攻擊權杖的控制器
var max_tokens_seen := 0       # 測試用
var breather := 0.0            # 玩家剛被打中：暫停發放新權杖
var kills := 0
var combo := 0
var combo_t := 0.0
var best_combo := 0
var go_t := 0.0                # GO → 顯示時間
var end_t := 0.0
var bodies: Array = []
var lock_l: StaticBody2D
var lock_r: StaticBody2D
var pickups: Array = []
var _bumped := {}              # 被擊飛的敵人 -> 已撞過的敵人
var _counted := {}
var font: Font
var cjk: Font
var spawned := 0               # 測試用
# ---- M08 ----
var boss: Node2D               # 目前的 Boss
var boss_id := ""
var intro_t := 0.0             # Boss 登場演出
var banner := ""               # 畫面中央大字（Boss 名稱、PHASE 2、K.O.）
var banner_sub := ""
var banner_t := 0.0
var projectiles: Array = []    # [{pos, vel, owner_mul, alive}]
var bombs: Array = []          # 菁英自爆：[{pos, t, warn, radius, damage}]
var world: Node2D              # 世界座標圖層（瓶子、自爆預警）
var proj_destroyed := 0        # 測試用
var proj_thrown := 0
var bombs_exploded := 0
var boss_kills := 0

## sid：M06 固定關卡；lay：M07 肉鴿隨機組合的版面（StreetData.layout_from），有給就用它。
func setup(g: Node, sid: String, lay := {}) -> void:
	game = g
	stage_id = sid
	font = load("res://assets/fonts/kenney_future.ttf")
	cjk = load("res://assets/ui_font.otf")
	layout = lay if not lay.is_empty() else StreetData.layout(sid)
	_build_bodies()
	if world == null or not is_instance_valid(world):
		world = Node2D.new()
		world.z_index = 8
		world.draw.connect(_draw_world)
		game.add_child(world)
	projectiles = []; bombs = []; boss = null; boss_id = ""; intro_t = 0.0; banner_t = 0.0
	state = "advance"; section_i = 0; wave_i = 0; queue = []
	kills = 0; combo = 0; best_combo = 0; go_t = 0.0; end_t = 0.0
	visible = true

func teardown() -> void:
	for m in mobs: if is_instance_valid(m): game.actors.erase(m); m.queue_free()
	mobs = []; tokens = []; _bumped = {}; _counted = {}
	for p in pickups: if is_instance_valid(p): p.queue_free()
	pickups = []
	for b in bodies: if is_instance_valid(b): b.queue_free()
	bodies = []
	projectiles = []; bombs = []; boss = null; intro_t = 0.0; banner_t = 0.0
	if world and is_instance_valid(world): world.queue_redraw()
	if game and game.player: game.player.input_enabled = true
	visible = false

func _box(rect: Rect2, layer: int) -> StaticBody2D:
	var body := StaticBody2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var cs := CollisionShape2D.new()
	cs.shape = shape
	body.position = rect.get_center()
	body.add_child(cs)
	body.collision_layer = layer
	body.collision_mask = 0
	game.add_child(body)
	bodies.append(body)
	return body

func _build_bodies() -> void:
	var end: float = layout.end
	_box(Rect2(-600, 620, end + 1200, 400), 1)          # 長地面
	_box(Rect2(-400, -800, 400, 1800), 1)               # 起點牆
	_box(Rect2(end, -800, 400, 1800), 1)                # 終點牆
	_box(Rect2(-600, -1200, end + 1200, 400), 1)        # 天花板
	lock_l = _box(Rect2(-5000, -800, 200, 1800), LOCK_LAYER)   # 區段鎖定用隱形牆（先放遠處）
	lock_r = _box(Rect2(-5000, -800, 200, 1800), LOCK_LAYER)

func section() -> Dictionary:
	return layout.sections[mini(section_i, layout.sections.size() - 1)]

## 目前可活動範圍（鎖定時為區段範圍，否則為整條街）。
func bounds() -> Vector2:
	if state == "locked":
		var s := section()
		return Vector2(s.x0, s.x1)
	return Vector2(0.0, float(layout.end))

func camera_x(player_x: float) -> float:
	if state == "locked":
		var s := section()
		return clampf(player_x, float(s.x0) + 640.0, float(s.x1) - 640.0)
	return clampf(player_x, 640.0, float(layout.end) - 640.0)

# ---------------- 攻擊權杖 ----------------
func request_token(ctrl) -> bool:
	if ctrl in tokens: return true
	if tokens.size() >= StreetData.MAX_ATTACKERS or breather > 0: return false
	tokens.append(ctrl)
	max_tokens_seen = maxi(max_tokens_seen, tokens.size())
	return true

func release_token(ctrl) -> void:
	tokens.erase(ctrl)

func on_mob_entered(m: Node2D) -> void:
	m.collision_mask = 1 | LOCK_LAYER       # 進場後才會被區段牆擋住（不會跑到畫面外）

func on_player_hurt() -> void:
	breather = StreetData.HIT_BREATHER

func on_player_hit() -> void:
	combo += 1
	combo_t = 1.4
	best_combo = maxi(best_combo, combo)

# ---------------- 主流程 ----------------
func tick(dt: float) -> void:
	var p: Node2D = game.player
	combo_t -= dt
	breather -= dt
	if combo_t <= 0: combo = 0
	go_t -= dt
	match state:
		"advance":
			if section_i < layout.sections.size():
				var s := section()
				if p.global_position.x > float(s.x0) + StreetData.LOCK_TRIGGER:
					_lock(s)
		"locked":
			if intro_t > 0:
				intro_t -= dt
				if intro_t <= 0: p.input_enabled = true
			else:
				_tick_waves(dt)
		"stage_clear", "game_over":
			end_t += dt
	_tick_mobs(dt)
	_tick_pickups(dt)
	_tick_projectiles(dt)
	_tick_affixes(dt)
	banner_t -= dt
	if world: world.queue_redraw()
	if state not in ["game_over", "stage_clear"] and p.ko:
		state = "game_over"; end_t = 0.0
		game.on_street_over(false)
	queue_redraw()

func _lock(s: Dictionary) -> void:
	state = "locked"
	wave_i = 0
	lock_l.position.x = float(s.x0) - 100.0
	lock_r.position.x = float(s.x1) + 100.0
	_start_wave()
	game.sfx("ui_open")
	if s.get("boss", "") != "": start_boss(str(s.boss))

# ---------------- M08 Boss ----------------
func start_boss(id: String) -> Node2D:
	var cfg: Dictionary = BossData.BOSSES[id]
	var s := section()
	boss_id = id
	var m: Node2D = game._new_fighter(1, float(s.x1) - 260.0, cfg.color, cfg.back)
	var hpv := int(round(float(cfg.hp) * float(layout.get("boss_hp_mul", 1.0))))
	m.max_hp = hpv; m.hp = hpv
	m.out_damage_mul = float(cfg.get("dmg_mul", 1.0))
	m.body_scale = float(cfg.get("scale", 1.0))
	m.prop = str(cfg.get("prop", ""))
	m.glow_color = cfg.get("glow", Color(0, 0, 0, 0))
	m.speed_scale = float(cfg.get("speed", 1.0))
	m.kb_scale = float(cfg.kb_mul); m.launch_mul = float(cfg.launch_mul)
	m.juggle_cap = int(cfg.juggle_cap); m.combo_breaker = int(cfg.combo_breaker)
	m.armor_attack = cfg.get("style", "") != "mirror"        # 大招出招中霸體（影子用玩家招式，不霸體但會防禦）
	m.opponent = game.player
	m.facing = -1
	m.collision_mask = 1 | LOCK_LAYER
	var c = BOSS.new(id, self)
	m.controller = c
	m.set_meta("mob_type", "boss")
	m.set_meta("boss", id)
	mobs.append(m)
	game.actors.append(m)
	boss = m
	intro_t = BossData.INTRO_TIME
	game.player.input_enabled = false
	game.player.hp = mini(game.player.max_hp, game.player.hp + BossData.ENTRY_HEAL)
	_banner(str(cfg.name), str(cfg.title), BossData.INTRO_TIME)
	game.sfx("super_start")
	game.add_shake(10.0)
	return m

func _banner(text: String, sub: String, t: float) -> void:
	banner = text; banner_sub = sub; banner_t = t

func on_boss_phase(f: Node2D) -> void:
	_banner("PHASE 2", str(BossData.BOSSES[str(f.get_meta("boss"))].name), BossData.PHASE_BANNER)
	game.flash_white(0.6)
	game.add_shake(14.0)
	game.sfx("super_start")
	game.fx.burst(f.hurtbox().get_center(), 1, 30, 1.6)

func boss_minions(f: Node2D) -> Array:
	return alive_mobs().filter(func(m): return m.has_meta("minion_of") and m.get_meta("minion_of") == f)

func spawn_clones(f: Node2D) -> void:
	var cc: Dictionary = BossData.BOSSES[str(f.get_meta("boss"))].clones
	var n: int = mini(int(cc.count), BossData.MINION_CAP - boss_minions(f).size())
	for i in n:
		var m: Node2D = game._new_fighter(1, f.global_position.x + (i * 2 - 1) * 160.0, Color(0.5, 0.35, 0.8, 0.55), Color(0.3, 0.2, 0.5, 0.55))
		m.max_hp = int(cc.hp); m.hp = int(cc.hp)
		m.combo_cap = false
		m.out_damage_mul = float(cc.dmg_mul)
		m.prop = "shadow"
		m.opponent = game.player
		m.collision_mask = 1 | LOCK_LAYER
		m.controller = BOSS.CloneCtrl.new(str(cc.ai), self)
		m.set_meta("mob_type", "clone")
		m.set_meta("minion_of", f)
		m.modulate.a = 0.8
		mobs.append(m); game.actors.append(m)
		game.fx.burst(m.hurtbox().get_center(), 1, 14, 1.0)

func _on_boss_ko(m: Node2D) -> void:
	boss_kills += 1
	for o in boss_minions(m):              # 小弟/分身跟著倒下
		o.hp = 1
		o.invuln_t = 0
		o.take_hit(1 if o.global_position.x > m.global_position.x else -1, Feel.HIT["heavy"], 1.0)
	game.ko_slow_t = BossData.KO_SLOWMO
	game.flash_white(0.9)
	game.add_shake(20.0)
	game.sfx("hit_super_final")
	_banner("K.O.", str(BossData.BOSSES[str(m.get_meta("boss"))].name), 2.0)
	if game.get("run") != null: game.run.pick_boost = true      # 下一次三選一稀有度提升
	boss = null

# ---------------- M08 投射物／自爆／菁英詞綴 ----------------
func on_move_spawn(f: Node2D, ev: String) -> void:
	match ev:
		"bottle": throw_bottle(f)
		"summon":
			var cfg: Dictionary = BossData.BOSSES.get(str(f.get_meta("boss", "")), {})
			var sm: Dictionary = cfg.get("summon", {"type": "grunt", "count": 2})
			var n: int = mini(int(sm.count), BossData.MINION_CAP - boss_minions(f).size())
			for i in n:
				var m := spawn(str(sm.type), "left" if i % 2 == 0 else "right")
				m.set_meta("minion_of", f)
			game.add_shake(8.0)

func throw_bottle(f: Node2D) -> void:
	if projectiles.size() >= StreetData.MAX_PROJECTILES: return
	var pr: Dictionary = StreetData.PROJECTILE
	var start: Vector2 = f.global_position + Vector2(f.facing * 30, -200 * f.body_scale)
	var p: Node2D = game.player
	var tx: float = p.global_position.x + p.velocity.x * float(pr.lead)
	var T: float = pr.flight
	var target := Vector2(tx, 560.0)
	var vel := Vector2((target.x - start.x) / T, (target.y - start.y - 0.5 * float(pr.gravity) * T * T) / T)
	projectiles.append({"pos": start, "vel": vel, "mul": float(f.out_damage_mul), "t": 0.0})
	proj_thrown += 1
	game.sfx("whiff", 0.8)

func _tick_projectiles(dt: float) -> void:
	var p: Node2D = game.player
	var pr: Dictionary = StreetData.PROJECTILE
	var sz := float(pr.size)
	for b in projectiles.duplicate():
		b.t += dt
		b.vel.y += float(pr.gravity) * dt
		b.pos += b.vel * dt
		var r := Rect2(b.pos - Vector2(sz, sz) * 0.5, Vector2(sz, sz))
		var gone := false
		for h in p.current_hitboxes():          # 玩家攻擊可以把瓶子打掉
			if h.rect.intersects(r):
				gone = true; proj_destroyed += 1
				game.fx.burst(b.pos, p.facing, 10, 0.8)
				game.sfx("guard", 1.3)
				break
		if not gone and r.intersects(p.hurtbox()) and not p.ko:
			gone = true
			var dir := 1 if b.vel.x >= 0 else -1
			var prof: Dictionary = EnemyMoves.HIT["bottle"].duplicate()
			prof.damage = float(prof.damage) * float(b.mul)
			if p.is_blocking_from(dir):
				p.take_block(dir, prof, 1.0, "bottle")
				game.fx.block_burst(b.pos, dir); game.sfx("guard")
			elif p.can_be_hit():
				p.take_hit(dir, prof, 1.0)
				on_player_hurt()
				game.fx.burst(b.pos, dir, int(prof.sparks), 1.0)
				game.hitstop = maxf(game.hitstop, float(prof.hitstop))
				game.add_shake(float(prof.shake))
				game.sfx(prof.sfx)
			else:
				gone = false
		if not gone and (b.pos.y > 615 or b.t > 3.0):
			gone = true
			game.fx.burst(Vector2(b.pos.x, 610), 1, 6, 0.6)
		if gone: projectiles.erase(b)

func on_mob_hurt(m: Node2D) -> void:
	var aff: Dictionary = EliteData.AFFIXES.get(str(m.get_meta("affix", "")), {})
	if aff.get("kind", "") == "counter" and m.controller and m.controller.get("counter_pending") != null and not m.ko:
		if randf() < float(aff.chance): m.controller.counter_pending = true

func _tick_affixes(dt: float) -> void:
	for m in alive_mobs():
		var aff: Dictionary = EliteData.AFFIXES.get(str(m.get_meta("affix", "")), {})
		match str(aff.get("kind", "")):
			"summon":
				var t: float = float(m.get_meta("aff_t", float(aff.interval) * 0.5)) - dt
				if t <= 0:
					t = float(aff.interval)
					if boss_minions(m).size() < int(aff.max) and alive_mobs().size() < StreetData.MAX_ON_FIELD + 2:
						var o := spawn(str(aff.type), "left" if randf() < 0.5 else "right")
						o.set_meta("minion_of", m)
				m.set_meta("aff_t", t)
			"shield":
				var t2: float = float(m.get_meta("aff_t", float(aff.interval))) - dt
				if t2 <= 0 and m.state not in m.HURT_STATES:
					t2 = float(aff.interval)
					m.shield_t = float(aff.duration); m.invuln_t = float(aff.duration)
				m.set_meta("aff_t", t2)
	for b in bombs.duplicate():
		b.t += dt
		if b.t >= b.warn:
			bombs.erase(b)
			bombs_exploded += 1
			var p: Node2D = game.player
			game.fx.burst(b.pos + Vector2(0, -60), 1, 40, 1.8)
			game.add_shake(16.0)
			game.sfx("hit_slam")
			if not p.ko and p.can_be_hit() and p.hurtbox().get_center().distance_to(b.pos + Vector2(0, -80)) < float(b.radius) + 30.0:
				var dir := 1 if p.global_position.x >= b.pos.x else -1
				var prof: Dictionary = EnemyMoves.HIT["explosion"].duplicate()
				prof.damage = float(b.damage)
				p.take_hit(dir, prof, 1.0)
				on_player_hurt()

func _make_elite(m: Node2D, affix: String) -> void:
	if affix == "random" or not EliteData.AFFIXES.has(affix):
		var keys := EliteData.AFFIXES.keys()
		affix = keys[randi() % keys.size()]
	var e: Dictionary = EliteData.ELITE
	var aff: Dictionary = EliteData.AFFIXES[affix]
	m.max_hp = int(round(m.max_hp * float(e.hp_mul))); m.hp = m.max_hp
	m.out_damage_mul *= float(e.dmg_mul)
	m.glow_color = e.glow
	m.ring_color = aff.get("color", e.glow)
	m.set_meta("elite", true)
	m.set_meta("affix", affix)
	if aff.kind == "haste":
		m.speed_scale *= float(aff.speed); m.atk_speed_scale *= float(aff.atk)

func _start_wave() -> void:
	var waves: Array = section().waves
	queue = []
	if waves.is_empty(): return
	for e in waves[wave_i]: queue.append({"type": e.type, "side": e.side, "t": float(e.delay), "elite": str(e.get("elite", ""))})
	wave_t = 0.0

func alive_mobs() -> Array:
	return mobs.filter(func(m): return is_instance_valid(m) and not m.ko)

func _tick_waves(dt: float) -> void:
	wave_t += dt
	# 依延遲生成，但同時在場不超過上限
	while not queue.is_empty() and queue[0].t <= wave_t and alive_mobs().size() < StreetData.MAX_ON_FIELD:
		var e: Dictionary = queue.pop_front()
		var el: String = e.get("elite", "")
		if el == "" and randf() < float(layout.get("elite_chance", 0.0)): el = "random"     # M08：隨機菁英
		spawn(e.type, e.side, el)
	var boss_done: bool = section().get("boss", "") == "" or (game.ko_slow_t <= 0 and banner_t <= 0.0 and mobs.filter(func(m): return is_instance_valid(m)).is_empty())
	if queue.is_empty() and alive_mobs().is_empty() and bombs.is_empty() and boss_done:     # Boss 區：等 K.O. 演出結束
		wave_i += 1
		if wave_i < section().waves.size():
			_start_wave()
		else:
			_unlock()

func _unlock() -> void:
	lock_l.position.x = -5000; lock_r.position.x = -5000
	section_i += 1
	var last: bool = section_i >= layout.sections.size()
	if last:
		state = "stage_clear"; end_t = 0.0
		game.sfx("ui_confirm")
		if game.get("run") == null: game.on_street_over(true)
	else:
		state = "advance"
		go_t = 3.0
		game.sfx("ui_confirm")
	if game.get("run") != null: game.on_run_section_cleared(last)      # M07：三選一強化

func spawn(type: String, side_name: String, elite := "") -> Node2D:
	var cfg: Dictionary = StreetData.ENEMIES[type]
	var b := bounds()
	var x := b.x - 80.0 if side_name == "left" else b.y + 80.0       # 從畫面兩側外進場
	var m: Node2D = game._new_fighter(1, x, cfg.color, cfg.back)
	var hpv := int(round(float(cfg.hp) * float(layout.get("hp_mul", 1.0))))     # M07：依局內進度提高血量
	m.max_hp = hpv; m.hp = hpv
	m.combo_cap = false                      # 雜兵不套用連段上限（只套遞減），否則打不死
	m.out_damage_mul = float(cfg.get("dmg_mul", 1.0)) * float(layout.get("dmg_mul", 1.0))
	m.opponent = game.player
	m.body_scale = float(cfg.get("scale", 1.0))                 # M08：新敵人的體型、配件、特性
	m.prop = str(cfg.get("prop", ""))
	m.speed_scale = float(cfg.get("speed_scale", 1.0))
	m.armor_attack = bool(cfg.get("armor", false))
	m.kb_scale = float(cfg.get("kb_mul", 1.0))
	m.guard_breakers = cfg.get("guard_breakers", [])
	var c = MOB.new(type, self)
	c.side = -1 if side_name == "left" else 1
	m.controller = c
	m.set_meta("mob_type", type)
	mobs.append(m)
	game.actors.append(m)
	spawned += 1
	if elite != "": _make_elite(m, elite)
	return m

func _tick_mobs(dt: float) -> void:
	var p: Node2D = game.player
	var alive := alive_mobs()
	# 擊倒計數、死亡淡出與掉落
	for m in mobs.duplicate():
		if not is_instance_valid(m): mobs.erase(m); continue
		if m.ko and not _counted.has(m):
			_counted[m] = true
			kills += 1
			if m.controller: m.controller._release()
			if game.has_method("on_mob_killed"): game.on_mob_killed(m)
			if m.has_meta("boss"): _on_boss_ko(m)
			var aff: Dictionary = EliteData.AFFIXES.get(str(m.get_meta("affix", "")), {})
			if aff.get("kind", "") == "explode":
				bombs.append({"pos": m.global_position, "t": 0.0, "warn": float(aff.warn), "radius": float(aff.radius), "damage": float(aff.damage)})
		if m.ko:                                     # M08 安全網：倒下太久還沒落地（卡在空中/牆邊）也開始淡出
			m.set_meta("ko_t", float(m.get_meta("ko_t", 0.0)) + dt)
		if m.ko and (m.state == "down" or float(m.get_meta("ko_t", 0.0)) > 3.0):
			var t: float = float(m.get_meta("fade", 0.0)) + dt
			m.set_meta("fade", t)
			m.modulate.a = clampf(1.0 - t / StreetData.DEATH_FADE, 0, 1)
			if t >= StreetData.DEATH_FADE:
				if randf() < StreetData.DROP_CHANCE: spawn_pickup(m.global_position.x)
				game.actors.erase(m); mobs.erase(m); _bumped.erase(m); _counted.erase(m)
				m.queue_free()
	# 敵人間距（只在地面、都能行動時互推，不疊成一團）
	for i in alive.size():
		for j in range(i + 1, alive.size()):
			var a: Node2D = alive[i]; var c: Node2D = alive[j]
			if a.state in a.HURT_STATES or c.state in c.HURT_STATES: continue
			var d: float = c.global_position.x - a.global_position.x
			if absf(d) < StreetData.ENEMY_SPACING and absf(a.global_position.y - c.global_position.y) < 100:
				var s := signf(d) if d != 0 else 1.0
				var push := (StreetData.ENEMY_SPACING - absf(d)) * 0.25
				a.position.x -= push * s; c.position.x += push * s
	# 被擊飛的敵人撞到其他敵人
	for m in mobs:
		if not is_instance_valid(m): continue
		if m.state != "launched":
			_bumped.erase(m); continue
		if absf(m.velocity.x) < StreetData.BUMP_SPEED: continue
		var hit: Array = _bumped.get(m, [])
		for o in alive:
			if o == m or o in hit or not o.can_be_hit(): continue
			if m.hurtbox().intersects(o.hurtbox()):
				hit.append(o)
				game.apply_bump(m, o)
		_bumped[m] = hit
	# 安全網：敵人不會離開整條街範圍
	for m in alive:
		m.position.x = clampf(m.position.x, 20.0, float(layout.end) - 20.0)

# ---------------- 補血物 ----------------
func spawn_pickup(x: float) -> Node2D:
	var n := Node2D.new()
	n.position = Vector2(x, 600)
	n.z_index = 6
	n.set_meta("t", 0.0)
	n.draw.connect(func():
		var t: float = n.get_meta("t")
		var y := sin(t * 4.0) * 4.0
		var c := Color(1, 0.35, 0.4)
		n.draw_circle(Vector2(-7, -8 + y), 8, c)
		n.draw_circle(Vector2(7, -8 + y), 8, c)
		n.draw_colored_polygon(PackedVector2Array([Vector2(-14.5, -5 + y), Vector2(14.5, -5 + y), Vector2(0, 12 + y)]), c)
		n.draw_arc(Vector2(0, -2 + y), 22, 0, TAU, 24, Color(1, 1, 1, 0.25 + 0.15 * sin(t * 6.0)), 2, true)
		n.draw_line(Vector2(-4, -6 + y), Vector2(4, -6 + y), Color.WHITE, 2)
		n.draw_line(Vector2(0, -10 + y), Vector2(0, -2 + y), Color.WHITE, 2))
	game.add_child(n)
	pickups.append(n)
	return n

func _tick_pickups(dt: float) -> void:
	var p: Node2D = game.player
	for n in pickups.duplicate():
		var t: float = float(n.get_meta("t")) + dt
		n.set_meta("t", t)
		n.queue_redraw()
		if t > StreetData.PICKUP_LIFETIME:
			pickups.erase(n); n.queue_free(); continue
		if not p.ko and absf(n.position.x - p.global_position.x) < 40 and p.global_position.y > 480:
			p.hp = mini(p.max_hp, p.hp + StreetData.HEAL_AMOUNT)
			game.sfx("ui_confirm", 1.3)
			pickups.erase(n); n.queue_free()

# ---------------- HUD ----------------
func _draw() -> void:
	if game == null or game.player == null: return
	var p: Node2D = game.player
	# 玩家血條（含白色殘條略化）＋能量
	var W := 420.0
	draw_rect(Rect2(36, 16, W, 26), Color(0.06, 0.04, 0.08, 0.92))
	draw_rect(Rect2(40, 20, (W - 8) * clampf(float(p.hp) / p.max_hp, 0, 1), 18), Color(0.97, 0.97, 1.0))
	draw_rect(Rect2(36, 16, W, 26), Color(1, 1, 1, 0.75), false, 2)
	var r: float = clampf(p.meter / p.meter_max(), 0, 1)
	var mc := Color(1, 0.85, 0.25).lerp(Color.WHITE, 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.014)) if r >= 1.0 else Color(0.35, 0.75, 1.0)
	draw_rect(Rect2(36, 48, 240, 12), Color(0.06, 0.05, 0.1, 0.9))
	draw_rect(Rect2(36, 48, 240 * r, 12), mc)
	draw_rect(Rect2(36, 48, 240, 12), Color(1, 1, 1, 0.6), false, 1.5)
	draw_string(font, Vector2(40, 82), "PLAYER  %d / %d" % [p.hp, p.max_hp], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 1, 1, 0.8))
	# 區段進度
	var n: int = layout.sections.size()
	draw_string(font, Vector2(760, 34), "AREA %d / %d" % [mini(section_i + 1, n), n], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
	for i in n:
		var cx := 770.0 + i * 26.0
		var done := i < section_i
		var cur := i == section_i and state == "locked"
		draw_circle(Vector2(cx, 54), 8, Color(1, 0.85, 0.3) if done else (Color(1, 0.4, 0.35) if cur else Color(0.06, 0.05, 0.1, 0.9)))
		draw_arc(Vector2(cx, 54), 8, 0, TAU, 20, Color(1, 1, 1, 0.6), 1.5, true)
	draw_string(cjk, Vector2(1050, 36), "KO %d" % kills, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1, 0.85, 0.4))     # Kenney 字型的 K 小字時像 H
	if state == "locked":
		var left := alive_mobs().size() + queue.size()
		draw_string(cjk, Vector2(1050, 62), "ENEMY %d" % left, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1, 0.6, 0.55))
	_draw_boss_hud()
	if combo >= 2:
		var a := clampf(combo_t / 0.4, 0, 1)
		draw_string(font, Vector2(36, 140), "%d HITS" % combo, HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Color(1, 0.88, 0.35, a))
	if state == "advance" and go_t > 0 and int(go_t * 3) % 2 == 0:
		draw_string(font, Vector2(1000, 300), "GO", HORIZONTAL_ALIGNMENT_LEFT, -1, 64, Color(1, 0.88, 0.35))
		draw_colored_polygon(PackedVector2Array([Vector2(1130, 255), Vector2(1190, 280), Vector2(1130, 305)]), Color(1, 0.88, 0.35))
		draw_rect(Rect2(1090, 270, 42, 20), Color(1, 0.88, 0.35))
	if (state == "stage_clear" and game.get("run") == null) or state == "game_over":
		var txt := "STAGE CLEAR" if state == "stage_clear" else "GAME OVER"
		var k := clampf(end_t / 0.25, 0, 1)
		var col := Color(1, 0.88, 0.35, k) if state == "stage_clear" else Color(1, 0.4, 0.35, k)
		draw_string(font, Vector2(4, 305), txt, HORIZONTAL_ALIGNMENT_CENTER, 1280, 88, Color(0, 0, 0, 0.6 * k))
		draw_string(font, Vector2(0, 300), txt, HORIZONTAL_ALIGNMENT_CENTER, 1280, 88, col)
		draw_string(cjk, Vector2(0, 362), "KO %d   BEST COMBO %d" % [kills, best_combo], HORIZONTAL_ALIGNMENT_CENTER, 1280, 26, Color(1, 1, 1, k))


# ---------------- M08 繪製 ----------------
func _draw_world() -> void:
	for b in projectiles:
		var a: float = b.t * 14.0
		var d := Vector2.from_angle(a) * 12.0
		world.draw_line(b.pos - d, b.pos + d, Color(0.35, 0.85, 0.45), 9, true)
		world.draw_line(b.pos + d * 0.6, b.pos + d, Color(0.85, 0.95, 0.85), 5, true)
	for b in bombs:
		var k: float = clampf(b.t / b.warn, 0, 1)
		var blink := int(b.t * (6.0 + 18.0 * k)) % 2 == 0
		world.draw_arc(b.pos + Vector2(0, -80), float(b.radius), 0, TAU, 40, Color(1, 0.45, 0.1, 0.5 + 0.5 * k), 4, true)
		world.draw_circle(b.pos + Vector2(0, -80), float(b.radius) * k, Color(1, 0.4, 0.1, 0.18 if blink else 0.08))

func _draw_boss_hud() -> void:
	var b: Node2D = boss
	if b != null and is_instance_valid(b) and not b.ko:
		var cfg: Dictionary = BossData.BOSSES[str(b.get_meta("boss"))]
		var W := 640.0; var x := 320.0; var y := 168.0
		draw_rect(Rect2(x - 4, y - 4, W + 8, 28), Color(0.05, 0.03, 0.06, 0.92))
		draw_rect(Rect2(x, y, W * clampf(float(b.hp) / b.max_hp, 0, 1), 20), Color(1, 0.3, 0.3) if b.controller.phase == 2 else Color(1, 0.6, 0.3))
		draw_line(Vector2(x + W * 0.5, y - 4), Vector2(x + W * 0.5, y + 24), Color(1, 1, 1, 0.7), 2)
		draw_rect(Rect2(x - 4, y - 4, W + 8, 28), Color(1, 1, 1, 0.75), false, 2)
		draw_string(cjk, Vector2(x, y - 10), "%s  %s" % [cfg.name, "PHASE 2" if b.controller.phase == 2 else ""], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)
	if banner_t > 0 and banner != "":
		var k := clampf(banner_t / 0.3, 0, 1) * clampf((2.2 - banner_t) / 0.2 + 1.0, 0, 1)
		draw_rect(Rect2(0, 230, 1280, 130), Color(0, 0, 0, 0.55 * k))
		draw_string(cjk, Vector2(0, 312), banner, HORIZONTAL_ALIGNMENT_CENTER, 1280, 64, Color(1, 0.88, 0.35, k))
		draw_string(font, Vector2(0, 348), banner_sub, HORIZONTAL_ALIGNMENT_CENTER, 1280, 22, Color(1, 1, 1, 0.8 * k))
