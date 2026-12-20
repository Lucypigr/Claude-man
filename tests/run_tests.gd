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
	# ---- M02 ----
	await _run("M02 上挑：W+J 把木樁垂直擊飛", t_launcher)
	await _run("M02 W 延遲起跳：W 後馬上按 J 是上挑不是跳；只按 W 會正常跳", t_w_grace)
	await _run("M02 完整連段：拳×2→上挑→追擊→空中拳×3→下砸（反彈一次）", t_full_route)
	await _run("M02 滯空與上限：上限內滯空，超過上限正常掉落", t_juggle_limit)
	await _run("M02 空中輕攻擊一次跳躍最多 3 段", t_air_max)
	await _run("M02 落地中斷：空中招式落地後恢復正常、不卡空中不穿地", t_air_land)
	await _run("M02 衝刺斬：衝刺中按 J 高速穿過木樁並命中一次", t_dash_slash)
	await _run("M02 能量：未滿不能必殺；命中累積；必殺多段各命中一次、結束後歸零", t_super)
	await _run("M02 F1：所有新招式在出招時都有判定框", t_all_hitboxes)
	await _run("M02 觸控：▲+拳 上挑、必殺鍵未滿不可用、按鍵不重疊不出界", t_touch_m02)
	# ---- M03 ----
	await _run_vs("M03 防禦：正面防住只受少量傷害、後退、不硬直", t_guard_front)
	await _run_vs("M03 防禦：背面與空中無法防禦", t_guard_back_air)
	await _run_vs("M03 防禦：必殺被防住削血較多", t_guard_super)
	await _run_vs("M03 陣營：同陣營不互相命中、不同陣營會命中", t_teams)
	await _run_vs("M03 回合：KO 勝負、慢動作、回合重置（血量/位置重置、能量保留）", t_round_ko)
	await _run_vs("M03 計時：時間到血多者勝、同血量平手", t_round_time)
	await _run_vs("M03 平手：雙方同時歸零為 DOUBLE KO", t_double_ko)
	await _run_vs("M03 比賽：三戰兩勝結束、平手比賽、重新開始", t_match_flow)
	await _run_vs("M03 開場期間不能操作", t_intro_lock)
	await _run_vs("M03 觸控防禦鍵", t_touch_guard)
	await _run_vs("M03 AI：會接近、攻擊並造成傷害（普通難度 15 秒）", t_ai_basic, false)
	print("==== RESULT passed=%d failed=%d ====" % [passed, failed])
	quit(0 if failed == 0 else 1)

func _run(name: String, f: Callable) -> void:
	if main: main.queue_free(); await process_frame
	main = load("res://main.tscn").instantiate()
	main.start_mode = "training"     # M01/M02 測試在訓練場執行
	root.add_child(main)
	await process_frame
	p = main.player; d = main.dummy
	p.scripted = true
	var err = await f.call()
	if err == null or err == "":
		passed += 1; print("PASS  ", name)
	else:
		failed += 1; print("FAIL  ", name, "  -> ", err)

var e: Node   # 對戰模式的對手

## 對戰模式測試：跳過開場，freeze_ai=true 時對手改由腳本控制。
func _run_vs(name: String, f: Callable, freeze_ai := true) -> void:
	if main: main.queue_free(); await process_frame
	main = load("res://main.tscn").instantiate()
	main.start_mode = "versus"
	root.add_child(main)
	await process_frame
	p = main.player; e = main.enemy; d = null
	p.scripted = true
	if freeze_ai: e.scripted = true
	main.match_ctl.state = "fight"
	main.match_ctl.banner = ""
	p.input_enabled = true; e.input_enabled = true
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

# ================= M02 =================
func t_launcher():
	await near_dummy()
	await step(1, {"up": true, "light": true})
	if p.move_name != "launcher": return "沒有出上挑 move=%s" % p.move_name
	var ok := await wait_until(func(): return d.state == "launched", 30)
	if not ok: return "上挑沒有擊飛"
	if d.velocity.y > -700: return "擊飛不夠高 vy=%.0f" % d.velocity.y
	if absf(d.velocity.x) > 120: return "應接近垂直擊飛 vx=%.0f" % d.velocity.x
	if p.chase_t <= 0: return "沒有開啟追擊窗"
	return ""

func t_w_grace():
	await near_dummy()
	await step(1, {"upjump": true, "up": true})
	await step(1, {"up": true, "light": true})
	if p.move_name != "launcher": return "W 後按 J 應為上挑，實際 %s" % p.move_name
	if not p.is_on_floor(): return "上挑時不應起跳"
	await wait_until(func(): return p.state != "attack", 90)
	await step(30)
	p.position.x = 300
	await step(5)
	await step(1, {"upjump": true, "up": true})
	await step(8, {"up": true})
	if p.is_on_floor(): return "只按 W 沒有起跳"
	return ""

func _press_in_window(inp: Dictionary) -> void:
	var w: Vector2 = Feel.CANCEL[p.move_name]
	await wait_until(func(): return p.state != "attack" or p.move_t >= w.x + 0.01, 60)
	await step(1, inp)

func t_full_route():
	await near_dummy()
	await press("light")
	await _press_in_window({"light": true})
	if p.move_name != "jab2": return "沒接出 jab2"
	await _press_in_window({"light": true, "up": true})
	if p.move_name != "launcher": return "jab2 沒被上挑取消（%s）" % p.move_name
	var ok := await wait_until(func(): return p.chase_t > 0, 30)
	if not ok: return "上挑沒命中"
	await step(4)
	await press("jump")
	await wait_until(func(): return "chase" in p.combo_log, 12)   # 停頓期間按的跳躍，停頓結束才生效
	if not "chase" in p.combo_log: return "沒有追擊"
	ok = await wait_until(func(): return p.velocity.y > -250 or absf(p.global_position.y - d.global_position.y) < 40, 90)
	await press("light")
	if p.move_name != "air1": return "空中沒出 air1（state=%s）" % p.state
	for nxt in ["air2", "air3"]:
		await _press_in_window({"light": true})
		if p.move_name != nxt: return "沒接出 %s（move=%s 在地=%s）" % [nxt, p.move_name, p.is_on_floor()]
	await _press_in_window({"heavy": true})
	if p.move_name != "slam": return "air3 後沒出下砸（%s）" % p.move_name
	ok = await wait_until(func(): return d.slam_bounces > 0, 120)
	if not ok: return "木樁沒有被砸地反彈"
	await wait_until(func(): return p.state != "attack", 120)
	var want := ["jab1", "jab2", "launcher", "chase", "air1", "air2", "air3", "slam"]
	if p.combo_log != want: return "招式順序 %s" % [p.combo_log]
	if d.hit_count < 7: return "命中次數不足 %d（應 ≥7）" % d.hit_count
	ok = await wait_until(func(): return d.state == "idle", 600)
	if not ok: return "木樁沒有復位"
	return ""

func t_juggle_limit():
	d.position.y = 300
	d.state = "launched"; d.juggle_hits = 1
	await step(1)
	var prof: Dictionary = Feel.HIT.air_light
	for i in range(Feel.AIR_JUGGLE_LIMIT - 1):
		d.take_hit(1, prof, 1.0)
		if d.hang_t <= 0: return "第 %d 下（上限內）沒有滯空" % d.juggle_hits
		await step(3)
	if d.juggle_hits != Feel.AIR_JUGGLE_LIMIT: return "計數錯誤 %d" % d.juggle_hits
	var hang: bool = d.take_hit(1, prof, 1.0)
	if hang or d.hang_t > 0: return "超過上限仍滯空"
	if d.velocity.y < Feel.JUGGLE_DROP_SPEED: return "超過上限沒有下墜 vy=%.0f" % d.velocity.y
	var ok := await wait_until(func(): return d.state == "down", 120)
	if not ok: return "超過上限後沒有掉到地面（state=%s y=%.0f）" % [d.state, d.position.y]
	if d.juggle_hits != 0: return "落地後連段計數沒歸零"
	return ""

func t_air_max():
	p.position = Vector2(300, 200)
	p.velocity = Vector2.ZERO
	await step(1)
	var count := 0
	for i in 6:
		await step(1, {"light": true})
		if p.move_name.begins_with("air"): count += 1
		p.hang_t = 0.2
		await wait_until(func(): return p.state != "attack", 30)
		p.position.y = 200
		p.velocity.y = 0
	if count != Feel.AIR_LIGHT_MAX: return "空中輕攻擊次數 %d" % count
	return ""

func t_air_land():
	p.position = Vector2(300, 400)
	p.velocity = Vector2(0, 300)
	await step(3)     # 瞬移後等物理更新「是否在地面」
	await press("light")
	if p.move_name != "air1": return "沒有出空中攻擊"
	var ok := await wait_until(func(): return p.is_on_floor(), 60)
	await step(2)
	if p.state == "attack": return "落地後空中招式沒有中斷"
	if absf(p.position.y - main.FLOOR_Y) > 1: return "落地高度異常 y=%.1f" % p.position.y
	# 下砸落地
	p.position = Vector2(300, 300); p.velocity = Vector2.ZERO
	await step(1)
	await press("heavy")
	if p.move_name != "slam": return "沒有出下砸"
	ok = await wait_until(func(): return p.state != "attack", 90)
	if not ok: return "下砸落地後沒有恢復"
	if absf(p.position.y - main.FLOOR_Y) > 1: return "下砸後穿地 y=%.1f" % p.position.y
	await press("light")
	if p.move_name != "jab1": return "落地後無法正常出招（%s）" % p.move_name
	return ""

func t_dash_slash():
	p.position.x = d.position.x - 260
	await step(5)
	await step(1, {"right": true, "dash": true})
	await step(2, {"right": true})
	await press("light")
	if p.move_name != "dash_slash": return "衝刺中按 J 沒出衝刺斬（%s/%s）" % [p.state, p.move_name]
	await wait_until(func(): return p.state != "attack", 60)
	if d.hit_count != 1: return "應命中 1 次，實際 %d" % d.hit_count
	if p.position.x < d.home_x: return "沒有穿過木樁 px=%.0f" % p.position.x
	if p.trail_life != Feel.DASH_SLASH_TRAIL_LIFE: return "拖尾長度沒有加長"
	return ""

func t_super():
	await near_dummy()
	await press("super")
	if p.move_name == "super": return "能量未滿卻發動必殺"
	await press("light")
	await wait_until(func(): return p.state != "attack", 60)
	if p.meter <= 0: return "命中沒有累積能量"
	var gained: float = p.meter
	if absf(gained - Feel.METER_GAIN) > 0.01: return "能量增加 %.1f，應為 %.1f" % [gained, Feel.METER_GAIN]
	await step(60)
	p.position.x = d.position.x - 110
	await step(5)
	p.meter = Feel.METER_MAX
	d.hit_count = 0
	await press("super")
	if p.move_name != "super": return "能量滿卻無法發動"
	if p.meter != 0: return "發動後能量沒有歸零"
	var slowed := false; var dimmed := false
	for i in 120:
		await step()
		if main.time_scale < 1.0: slowed = true
		if main.dim > 0.1: dimmed = true
		if p.state != "attack": break
	if not slowed: return "沒有放慢"
	if not dimmed: return "沒有變暗"
	if p.meter != 0: return "必殺結束後能量不是 0（%.1f）" % p.meter
	var segs := 0
	for ids in p.hit_ids:
		if ids.size() > 1: return "同一段命中多次"
		segs += ids.size()
	if segs != d.hit_count: return "命中數 %d 與段數 %d 不符（有重複命中）" % [d.hit_count, segs]
	if segs < 5: return "必殺多段只命中 %d 段" % segs
	if p.hit_ids[p.hit_ids.size() - 1].size() != 1: return "最後爆發沒有命中"
	if d.state != "launched" and d.state != "down": return "結尾沒有擊飛"
	return ""

func t_all_hitboxes():
	var r := []
	for name in ["launcher", "air1", "air2", "air3", "slam", "dash_slash", "super"]:
		p.position = Vector2(300, 620 if name in ["launcher", "dash_slash", "super"] else 250)
		p.velocity = Vector2.ZERO
		p.meter = Feel.METER_MAX
		p.air_light_used = 0
		await step(2)
		p.start_move(name)
		var seen := 0
		var segs := {}
		main.debug = true
		for i in 90:
			for h in p.current_hitboxes():
				seen += 1; segs[h.seg] = true
			await step()
			if p.state != "attack": break
		if seen == 0: r.append(name)
		elif segs.size() != p.move.get("hits", []).size() and p.move_name == name: r.append("%s(%d段)" % [name, segs.size()])
	return "沒有判定框: " + ", ".join(r) if r.size() > 0 else ""

func t_touch_m02():
	var bs: Array = main.touch.buttons
	for i in bs.size():
		var a: Dictionary = bs[i]
		if a.center.x - a.r < 0 or a.center.x + a.r > 1280 or a.center.y - a.r < 0 or a.center.y + a.r > 720:
			return "%s 超出畫面" % a.label
		for j in range(i + 1, bs.size()):
			var b: Dictionary = bs[j]
			if a.center.distance_to(b.center) < a.r + b.r + 4:
				return "%s 與 %s 重疊" % [a.label, b.label]
	p.scripted = false
	await near_dummy()
	_touch(0, Vector2(185, 480), true)       # ▲
	await step(1)
	_touch(1, Vector2(1010, 615), true)      # 拳
	await step(1)
	_touch(1, Vector2(1010, 615), false)
	_touch(0, Vector2(185, 480), false)
	if p.move_name != "launcher": return "觸控 ▲+拳 沒出上挑（%s）" % p.move_name
	await wait_until(func(): return p.state != "attack", 60)
	await step(10)
	if main.touch.is_ready_fn.call("super"): return "能量未滿時必殺鍵顯示可用"
	p.meter = Feel.METER_MAX - 1
	_touch(2, Vector2(870, 640), true); await step(1); _touch(2, Vector2(870, 640), false); await step(4)
	if p.move_name == "super": return "能量未滿可由觸控發動必殺"
	p.meter = Feel.METER_MAX
	if not main.touch.is_ready_fn.call("super"): return "能量滿時必殺鍵仍不可用"
	_touch(2, Vector2(870, 640), true); await step(1); _touch(2, Vector2(870, 640), false)
	await step(1)
	if p.move_name != "super": return "觸控必殺鍵沒有發動"
	return ""

# ================= M03 =================
func _face_off(gap := 90.0) -> void:
	p.position = Vector2(500, 620); e.position = Vector2(500 + gap, 620)
	await step(4)

func t_guard_front():
	await _face_off()
	e.test_input = {"guard": true}
	await step(3, {})
	e.test_input = {"guard": true}
	if e.state != "guard": return "對手沒有進入防禦（%s）" % e.state
	var hp0: int = e.hp
	var x0: float = e.position.x
	main.check_hit(p, e.hurtbox(), "light", [], 1.0)
	var lost: int = hp0 - e.hp
	if lost != maxi(1, int(round(6 * Feel.GUARD_DAMAGE))): return "防禦傷害 %d" % lost
	if e.state != "guard" or e.blocked_count != 1: return "防禦後狀態錯誤 %s" % e.state
	if main.block_count != 1 or main.hitstop_count != 0: return "應算格擋而非命中"
	for i in 6:
		e.test_input = {"guard": true}; await step()
	if e.position.x <= x0 + 3: return "防禦沒有後退"
	# 沒防禦時受到完整傷害
	e.test_input = {}
	await step(15)
	hp0 = e.hp
	main.check_hit(p, e.hurtbox(), "light", [], 1.0)
	if hp0 - e.hp != 6: return "未防禦傷害應為 6，實際 %d" % (hp0 - e.hp)
	if e.state != "hurt": return "未防禦應進入硬直（%s）" % e.state
	return ""

func t_guard_back_air():
	await _face_off()
	e.test_input = {"guard": true}
	await step(3)
	e.facing = 1          # 背對玩家
	var hp0: int = e.hp
	main.check_hit(p, e.hurtbox(), "light", [], 1.0)
	if hp0 - e.hp != 6: return "背面應無法防禦，傷害 %d" % (hp0 - e.hp)
	await step(30)
	e.position = Vector2(590, 400); e.velocity = Vector2.ZERO
	e.test_input = {"guard": true}
	await step(2)
	e.test_input = {"guard": true}
	if e.state == "guard": return "空中不應進入防禦"
	hp0 = e.hp
	main.check_hit(p, e.hurtbox(), "light", [], 1.0)
	if hp0 - e.hp != 6: return "空中應無法防禦，傷害 %d" % (hp0 - e.hp)
	return ""

func t_guard_super():
	await _face_off()
	e.test_input = {"guard": true}
	await step(3)
	e.test_input = {"guard": true}
	var hp0: int = e.hp
	main.check_hit(p, e.hurtbox(), "super_final", [], 1.0)
	var chip: int = hp0 - e.hp
	if chip != int(round(25 * Feel.GUARD_SUPER_DAMAGE)): return "必殺被防削血 %d" % chip
	if chip <= int(round(25 * Feel.GUARD_DAMAGE)): return "必殺削血沒有比一般多"
	if e.state != "guard": return "必殺被防住後應仍在防禦"
	return ""

func t_teams():
	await _face_off()
	var hp0: int = p.hp
	main.check_hit(p, p.hurtbox(), "light", [], 1.0)
	if p.hp != hp0: return "打到自己"
	e.team = 0
	var ehp: int = e.hp
	main.check_hit(p, e.hurtbox(), "light", [], 1.0)
	if e.hp != ehp: return "同陣營被命中"
	e.team = 1
	main.check_hit(p, e.hurtbox(), "light", [], 1.0)
	if e.hp == ehp: return "不同陣營沒被命中"
	# 對手打玩家
	await step(20)
	hp0 = p.hp
	main.check_hit(e, p.hurtbox(), "light", [], 1.0)
	if p.hp == hp0: return "對手打不到玩家"
	return ""

func t_round_ko():
	await _face_off()
	p.meter = 40.0
	e.hp = 3
	main.check_hit(p, e.hurtbox(), "light", [], 1.0)
	await step(2)
	var m = main.match_ctl
	if m.state != "end": return "KO 後回合沒有結束（%s）" % m.state
	if m.results[0].reason != "KO" or m.results[0].winner != 0: return "結果錯誤 %s" % [m.results]
	if m.wins != [1, 0]: return "勝場錯誤 %s" % [m.wins]
	if main.time_scale >= 1.0: return "KO 沒有慢動作"
	if m.banner != "K.O.": return "沒有顯示 K.O."
	if p.input_enabled: return "回合結束仍可操作"
	var ok := await wait_until(func(): return m.state == "intro", 400)
	if not ok: return "沒有進入下一回合"
	if m.round_no != 2: return "回合數錯誤"
	if e.hp != e.max_hp or p.hp != p.max_hp: return "血量沒有重置"
	if absf(p.position.x - 380) > 1 or absf(e.position.x - 900) > 1: return "位置沒有重置"
	if p.meter < 40.0: return "能量沒有保留（%.1f）" % p.meter
	if e.state != "idle" or e.ko: return "對手狀態沒有重置 %s" % e.state
	return ""

func t_round_time():
	var m = main.match_ctl
	m.time_left = 0.05
	p.hp = 100; e.hp = 80
	await step(6)
	if m.results.size() != 1 or m.results[0].reason != "TIME" or m.results[0].winner != 0: return "時間到判定錯誤 %s" % [m.results]
	if m.banner != "TIME": return "沒有顯示 TIME"
	await wait_until(func(): return m.state == "fight" or m.state == "intro", 400)
	await wait_until(func(): return m.state == "fight", 200)
	m.time_left = 0.05
	p.hp = 70; e.hp = 70
	await step(6)
	if m.results.size() != 2 or m.results[1].reason != "DRAW" or m.results[1].winner != -1: return "同血量應平手 %s" % [m.results]
	if m.wins != [2, 1]: return "平手應雙方各得 1 勝 %s" % [m.wins]
	# 計時會隨時間減少
	return ""

func t_double_ko():
	var m = main.match_ctl
	p.hp = 0; e.hp = 0
	await step(2)
	if m.results.size() != 1 or m.results[0].reason != "DOUBLE KO" or m.results[0].winner != -1: return "雙方歸零判定錯誤 %s" % [m.results]
	if m.banner != "DOUBLE K.O.": return "文字錯誤 %s" % m.banner
	return ""

func t_match_flow():
	var m = main.match_ctl
	for r in 2:
		await wait_until(func(): return m.state == "fight", 300)
		e.hp = 0
		await step(2)
	var ok := await wait_until(func(): return m.state == "over", 400)
	if not ok: return "比賽沒有結束（%s）" % m.state
	if m.match_winner != 0 or m.banner != "你贏了！": return "比賽結果錯誤 %d %s" % [m.match_winner, m.banner]
	if not main.btn_restart.visible: return "沒有顯示重新開始"
	main.restart_match()
	if m.wins != [0, 0] or m.round_no != 1 or m.state != "intro": return "重新開始沒有重置"
	# 比賽平手：雙方各有 1 勝後再平手
	m.wins = [1, 1]
	await wait_until(func(): return m.state == "fight", 300)
	p.hp = 0; e.hp = 0
	await step(2)
	ok = await wait_until(func(): return m.state == "over", 400)
	if not ok or m.match_winner != -1 or m.banner != "平手": return "比賽平手錯誤 %d %s" % [m.match_winner, m.banner]
	return ""

func t_intro_lock():
	var m = main.match_ctl
	m.restart()
	var x0: float = p.position.x
	await step(20, {"right": true})
	if absf(p.position.x - x0) > 1: return "開場期間可以移動"
	await wait_until(func(): return m.state == "fight", 200)
	await step(20, {"right": true})
	if p.position.x <= x0 + 10: return "開打後不能移動"
	var t0: float = m.time_left
	await step(60)
	if t0 - m.time_left < 0.9: return "計時沒有倒數（%.2f→%.2f）" % [t0, m.time_left]
	return ""

func t_touch_guard():
	p.scripted = false
	await _face_off()
	_touch(0, Vector2(400, 645), true)
	await step(3)
	if p.state != "guard": return "觸控防禦鍵沒有進入防禦（%s）" % p.state
	_touch(0, Vector2(400, 645), false)
	await step(3)
	if p.state == "guard": return "放開後仍在防禦"
	return ""

func t_ai_basic():
	var x0: float = e.position.x
	var hp0: int = p.hp
	for i in 900:
		await step()
		if p.hp < hp0 and absf(e.position.x - x0) > 50: break
	if absf(e.position.x - x0) < 50: return "AI 沒有移動"
	if p.hp >= hp0: return "AI 15 秒內沒有造成傷害"
	if e.controller.log_plans.size() == 0: return "AI 沒有出招計畫"
	return ""
