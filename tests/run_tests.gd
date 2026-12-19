extends SceneTree
## 無頭測試：godot --headless --path . -s tests/run_tests.gd
## 以腳本輸入驅動玩家，驗證連擊時間窗、單次命中、打擊回饋、擊飛復位、牆與地面碰撞。

var main: Node
var p: Node
var d: Node
var passed := 0
var failed := 0

func _init() -> void:
	await _run("三段連擊：時間窗內按 J 可接出 拳→拳→迴旋踢", t_combo)
	await _run("超時中斷：時間窗結束後按 J 重新從第一段開始", t_timeout)
	await _run("太早按：時間窗開啟前過早按 J 不會接招", t_too_early)
	await _run("單次命中：同一招判定持續多幀只命中一次", t_single_hit)
	await _run("命中回饋：停頓、震動、火花、閃白、擊退", t_hit_feedback)
	await _run("揮空：沒有停頓、震動、火花", t_whiff)
	await _run("擊飛復位：重攻擊擊飛木樁，落地後回到原位", t_launch_return)
	await _run("滿蓄力飛踢：蓄滿自動放出仍能命中並彈回", t_full_charge)
	await _run("血量歸零：木樁落地後重置血量並回位", t_hp_reset)
	await _run("碰撞：衝刺/跳躍不穿牆、不陷地；木樁擊飛撞牆不穿出", t_walls)
	await _run("觸控：多指同時按住移動並出拳", t_touch)
	print("==== RESULT passed=%d failed=%d ====" % [passed, failed])
	quit(0 if failed == 0 else 1)

func _run(name: String, f: Callable) -> void:
	if main: main.queue_free(); await process_frame
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	p = main.player; d = main.dummy
	p.scripted = true
	var err = await f.call()
	if err == null or err == "":
		passed += 1; print("PASS  ", name)
	else:
		failed += 1; print("FAIL  ", name, "  -> ", err)

func step(n := 1, inp := {}) -> void:
	for i in n:
		p.test_input = inp
		await physics_frame
	p.test_input = {}

func press(key: String) -> void:
	await step(1, {key: true})

func wait_until(cond: Callable, max_frames := 300) -> bool:
	for i in max_frames:
		if cond.call(): return true
		await step()
	return false

func near_dummy() -> void:
	p.position.x = d.position.x - 95
	await step(5)

func t_combo():
	await near_dummy()
	await press("light")
	if p.move_name != "jab1": return "沒有出第一段, move=%s" % p.move_name
	for nxt in ["jab2", "spin"]:
		var cur: String = p.move_name
		var w: Vector2 = Feel.CANCEL[cur]
		await wait_until(func(): return p.move_t >= w.x + 0.02)
		await press("light")
		if p.move_name != nxt: return "%s 後沒接出 %s（move=%s t=%.2f）" % [cur, nxt, p.move_name, p.move_t]
	await wait_until(func(): return p.state != "attack", 200)
	if p.combo_log != ["jab1", "jab2", "spin"]: return "招式順序錯誤 %s" % [p.combo_log]
	if d.hit_count != 3: return "應命中 3 次，實際 %d" % d.hit_count
	return ""

func t_timeout():
	await near_dummy()
	await press("light")
	var ok := await wait_until(func(): return p.state != "attack", 120)
	if not ok: return "招式沒有結束"
	await step(3)
	await press("light")
	if p.move_name != "jab1": return "超時後應重新出 jab1，實際 %s" % p.move_name
	if "jab2" in p.combo_log: return "不應出現 jab2"
	return ""

func t_too_early():
	await near_dummy()
	await press("light")
	await step(1)
	await press("light")   # 約 t=0.03，遠早於時間窗 0.15 - 緩衝 0.08
	await wait_until(func(): return p.state != "attack", 120)
	if "jab2" in p.combo_log: return "過早按也接出了 jab2: %s" % [p.combo_log]
	return ""

func t_single_hit():
	await near_dummy()
	await press("light")
	var active_frames := 0
	for i in 40:
		if p.current_hitbox() != null: active_frames += 1
		await step()
	if active_frames < 2: return "判定幀太少，無法驗證（%d）" % active_frames
	if d.hit_count != 1: return "判定 %d 幀卻命中 %d 次" % [active_frames, d.hit_count]
	return ""

func t_hit_feedback():
	await near_dummy()
	var x0: float = d.position.x
	await press("light")
	var ok := await wait_until(func(): return main.hitstop_count > 0, 30)
	if not ok: return "沒有命中"
	var r := []
	if main.hitstop <= 0: r.append("沒有停頓")
	if main.last_hitstop < 0.05 or main.last_hitstop > 0.12: r.append("停頓時間 %.3f 不在 50–120ms" % main.last_hitstop)
	if main.shake <= 0: r.append("沒有震動")
	if main.fx.sparks.size() == 0: r.append("沒有火花")
	if d.flash <= 0: r.append("沒有閃白")
	# 停頓期間木樁與玩家都凍結
	var pt: float = p.move_t
	await step(2)
	if main.hitstop > 0 and p.move_t != pt: r.append("停頓期間招式時間仍在走")
	await step(6)
	if d.position.x <= x0 + 5: r.append("沒有擊退 (dx=%.1f)" % (d.position.x - x0))
	return ", ".join(r)

func t_whiff():
	p.position.x = 200
	await step(5)
	await press("light")
	await wait_until(func(): return p.state != "attack", 120)
	await press("heavy")
	await wait_until(func(): return p.state != "attack", 120)
	if main.hitstop_count != 0 or main.shake > 0 or main.fx.sparks.size() > 0 or d.hit_count != 0:
		return "揮空卻有回饋 hitstop=%d shake=%.1f sparks=%d" % [main.hitstop_count, main.shake, main.fx.sparks.size()]
	return ""

func t_launch_return():
	p.position.x = d.position.x - 230
	await step(5)
	await press("heavy")
	await step(12, {"heavy_held": true})    # 蓄力約 0.2 秒後放開
	var ok := await wait_until(func(): return d.state == "launched", 60)
	if not ok: return "重攻擊沒有擊飛（dummy=%s hits=%d）" % [d.state, d.hit_count]
	var hx: float = d.home_x
	ok = await wait_until(func(): return d.state == "idle" and d.is_on_floor(), 600)
	if not ok: return "木樁沒有回到待機（state=%s x=%.1f）" % [d.state, d.position.x]
	if absf(d.position.x - hx) > 1.0: return "沒有回到原位 x=%.1f home=%.1f" % [d.position.x, hx]
	if absf(d.position.y - main.FLOOR_Y) > 1.0: return "木樁高度異常 y=%.1f" % d.position.y
	return ""

func t_hp_reset():
	d.hp = 5
	await near_dummy()
	await press("light")
	var ok := await wait_until(func(): return d.hp == 0, 30)
	if not ok: return "血量沒有歸零 hp=%d" % d.hp
	if d.state != "launched": return "血量歸零應擊飛，state=%s" % d.state
	ok = await wait_until(func(): return d.state == "idle", 600)
	if not ok: return "沒有復位"
	if d.hp != Feel.DUMMY_HP or d.resets != 1: return "血量沒有重置 hp=%d resets=%d" % [d.hp, d.resets]
	return ""

func t_walls():
	var r := []
	# 往左牆連續衝刺 + 跳躍
	for i in 12:
		await step(1, {"left": true, "dash": true})
		await step(6, {"left": true, "jump": i % 2 == 0})
	var min_x: float = main.WALL_L + 22 - 1
	if p.position.x < min_x: r.append("穿左牆 x=%.1f" % p.position.x)
	await wait_until(func(): return p.is_on_floor(), 120)
	if p.position.y > main.FLOOR_Y + 1: r.append("陷入地面 y=%.1f" % p.position.y)
	# 往右牆
	for i in 30:
		await step(1, {"right": true, "dash": true})
		await step(5, {"right": true})
	if p.position.x > main.WALL_R - 22 + 1: r.append("穿右牆 x=%.1f" % p.position.x)
	# 木樁被大力擊飛撞右牆
	p.position.x = 900; d.position.x = 1000; d.home_x = 1000
	await step(3)
	d.take_hit(1, Feel.HIT.heavy, 3.0)
	for i in 120:
		await step()
		if d.position.x > main.WALL_R - 22 + 1 or d.position.y > main.FLOOR_Y + 1:
			r.append("木樁穿出 (%.1f, %.1f)" % [d.position.x, d.position.y]); break
	return ", ".join(r)

func t_full_charge():
	p.position.x = d.position.x - 240
	await step(5)
	await press("heavy")
	await step(50, {"heavy_held": true})
	await wait_until(func(): return p.state != "attack", 90)
	if d.hit_count != 1: return "滿蓄力沒有命中 hits=%d" % d.hit_count
	if p.position.x > d.home_x + 150: return "踢中後仍穿過太遠 px=%.0f" % p.position.x
	return ""

func _touch(idx: int, pos: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = idx; e.position = pos; e.pressed = pressed
	main.touch._input(e)

func t_touch():
	p.scripted = false
	var x0: float = p.position.x
	_touch(0, Vector2(260, 610), true)       # 按住 ▶
	await step(10)
	if p.position.x <= x0 + 20: return "按住右鍵沒有移動 dx=%.1f" % (p.position.x - x0)
	_touch(1, Vector2(1010, 615), true)      # 第二指按拳
	await step(2)
	_touch(1, Vector2(1010, 615), false)
	if p.move_name != "jab1": return "第二指出拳失敗 state=%s" % p.state
	_touch(0, Vector2(260, 610), false)
	await step(2)
	if Input.is_action_pressed("move_right") or Input.is_action_pressed("light"): return "放開後動作沒有釋放"
	return ""
