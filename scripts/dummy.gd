extends CharacterBody2D
## 木樁：受擊搖晃、擊退、擊飛（含落地彈跳）、回到原位；血量歸零後落地重置。

var game: Node
var home_x := 0.0
var hp := Feel.DUMMY_HP
var state := "idle"     # idle, hurt, launched, down, wait, returning
var timer := 0.0
var flash := 0.0
var rot := 0.0
var rot_v := 0.0
var wob := 0.0
var wob_v := 0.0
var bounced := false
var airtime := 0.0
var hit_count := 0
var resets := 0
var team := 1
# ---- M02 ----
var hang_t := 0.0
var juggle_hits := 0       # 這次離地後被打的次數（空中連段上限用）
var slam_pending := false
var slam_bounces := 0      # 測試用
var combo_hits := 0        # M05：連段計數與傷害（訓練場顯示，遞減規則同角色）
var combo_damage := 0
var max_combo_damage := 0
var max_hp := Feel.DUMMY_HP

func _ready() -> void:
	var shape := RectangleShape2D.new()
	shape.size = Vector2(44, 170)
	var cs := CollisionShape2D.new()
	cs.shape = shape
	cs.position = Vector2(0, -85)
	add_child(cs)
	collision_layer = 4
	collision_mask = 1
	home_x = position.x

func hurtbox() -> Rect2:
	return Rect2(global_position + Vector2(-26, -175), Vector2(52, 175))

## 受擊。回傳 true 表示這次觸發了空中滯空（攻擊方也跟著滯空）。
func take_hit(dir: int, prof: Dictionary, mult: float) -> bool:
	var airborne := state == "launched" or not is_on_floor()
	if not airborne: juggle_hits = 0
	juggle_hits += 1
	hit_count += 1
	if state in ["idle", "returning", "wait", "down"]:
		combo_hits = 0; combo_damage = 0
	combo_hits += 1
	var dmg := maxi(1, int(round(float(prof.damage) * mult * Feel.combo_scale(combo_hits))))
	dmg = clampi(dmg, 0, maxi(0, int(round(max_hp * Feel.COMBO_DAMAGE_CAP)) - combo_damage))
	combo_damage += dmg
	max_combo_damage = maxi(max_combo_damage, combo_damage)
	hp = max(0, hp - dmg)
	flash = Feel.FLASH_TIME
	var kb: Vector2 = prof.knockback * mult * Tune.kb_mul
	if prof.get("slam", false):
		slam_pending = true
	var can_hang: bool = prof.get("hang", false) and (prof.get("ignore_limit", false) or juggle_hits <= Feel.AIR_JUGGLE_LIMIT)
	if airborne and prof.get("hang", false) and not prof.launch:
		# 空中輕擊：未超過上限 → 滯空；超過 → 正常掉落
		state = "launched"
		velocity.x = dir * kb.x
		if can_hang:
			hang_t = Tune.hang_time
			velocity.y = kb.y
		else:
			hang_t = 0.0
			velocity.y = maxf(velocity.y, Feel.JUGGLE_DROP_SPEED)
		rot_v = dir * 300.0
		return can_hang
	if prof.launch or hp == 0:
		if can_hang: hang_t = Tune.hang_time
		elif prof.get("hang", false):
			hang_t = 0.0
		state = "launched"
		velocity = Vector2(dir * kb.x, kb.y if kb.y != 0.0 else -450.0)
		rot_v = dir * 900.0
		bounced = false
		airtime = 0.0
		if prof.get("hang", false) and not can_hang:
			velocity.y = maxf(velocity.y, Feel.JUGGLE_DROP_SPEED)
	else:
		state = "hurt"
		velocity.x = dir * kb.x
		timer = 0.25
		wob_v += dir * 14.0
	return can_hang and airborne

func tick(dt: float) -> void:
	flash -= dt
	wob_v += (-wob * 220.0 - wob_v * 10.0) * dt
	wob += wob_v * dt
	var prev_v := velocity
	match state:
		"hurt":
			velocity.x = move_toward(velocity.x, 0, Feel.DUMMY_FRICTION * dt)
			timer -= dt
			if timer <= 0: state = "wait"; timer = Feel.DUMMY_RECOVER_DELAY * 0.5
		"launched":
			airtime += dt
			rot += rot_v * dt
		"down":
			velocity.x = move_toward(velocity.x, 0, Feel.DUMMY_FRICTION * dt)
			rot = lerpf(rot, 0.0, 1.0 - exp(-10.0 * dt))
			timer -= dt
			if timer <= 0:
				if hp <= 0:
					hp = Feel.DUMMY_HP; resets += 1; flash = Feel.FLASH_TIME * 2
				state = "returning"
		"wait":
			timer -= dt
			if timer <= 0: state = "returning"
		"returning":
			rot = lerpf(rot, 0.0, 1.0 - exp(-10.0 * dt))
			var d := home_x - position.x
			if absf(d) < 4.0:
				position.x = home_x; velocity.x = 0; rot = 0; state = "idle"
			else:
				velocity.x = signf(d) * Feel.DUMMY_RETURN_SPEED
		"idle":
			velocity.x = 0
			if absf(home_x - position.x) > 4.0: state = "returning"
	velocity.y += Tune.gravity * dt * (Tune.hang_gravity if hang_t > 0 else 1.0)
	hang_t -= dt
	var ts: float = game.time_scale if game else 1.0
	velocity *= ts
	move_and_slide()
	if ts > 0: velocity /= ts
	if state == "launched":
		if is_on_wall():
			velocity.x = -prev_v.x * 0.45
			rot_v = -rot_v
		if is_on_floor() and airtime > 0.05 and prev_v.y >= 0:
			if slam_pending:
				# 下砸：重重砸地後高高反彈一次
				slam_pending = false
				bounced = true
				slam_bounces += 1
				velocity.y = -maxf(prev_v.y * Feel.SLAM_BOUNCE, 650.0)
				velocity.x = prev_v.x * 0.4
				game.add_shake(12.0)
				game.fx.burst(global_position + Vector2(0, -10), 1, 14, 1.2)
				game.fx.burst(global_position + Vector2(0, -10), -1, 14, 1.2)
			elif not bounced and prev_v.y > 500:
				velocity.y = -prev_v.y * Feel.DUMMY_BOUNCE
				velocity.x = prev_v.x * 0.6
				bounced = true
				game.add_shake(4.0)
			else:
				state = "down"; timer = Feel.DUMMY_RECOVER_DELAY
				if game and game.has_method("sfx"): game.sfx("thud")
				juggle_hits = 0; hang_t = 0.0
	queue_redraw()

func _draw() -> void:
	var jitter := Vector2.ZERO
	if game and game.hitstop > 0 and flash > 0:
		jitter = Vector2(randf_range(-4, 4), randf_range(-2, 2))
	var white := flash > 0
	var wood := Color.WHITE if white else Color(0.62, 0.42, 0.25)
	var dark := Color.WHITE if white else Color(0.42, 0.27, 0.15)
	draw_set_transform(Vector2(0, -85) + jitter, deg_to_rad(rot + wob), Vector2.ONE)
	draw_rect(Rect2(-18, -85, 36, 170), wood)
	draw_rect(Rect2(-46, -55, 92, 14), dark)
	draw_circle(Vector2(0, -100), 20, wood)
	for y in [-30, 10, 50]:
		draw_line(Vector2(-18, y), Vector2(18, y), dark, 2)
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(-30, -2, 60, 6), Color(0.3, 0.3, 0.35))
	# 血量條（不隨木樁旋轉）
	var w := 90.0
	var pos := Vector2(-w / 2, -235)
	draw_rect(Rect2(pos, Vector2(w, 10)), Color(0.2, 0.05, 0.05))
	draw_rect(Rect2(pos, Vector2(w * hp / Feel.DUMMY_HP, 10)), Color(0.95, 0.35, 0.3))
	draw_rect(Rect2(pos, Vector2(w, 10)), Color.WHITE, false, 1.5)
