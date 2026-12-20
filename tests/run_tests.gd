extends SceneTree
## 無頭測試：godot --headless --path . -s tests/run_tests.gd
## 以腳本輸入驅動玩家，驗證連擊時間窗、單次命中、打擊回饋、擊飛復位、牆與地面碰撞。

var main: Node
var p: Node
var d: Node
var passed := 0
var failed := 0

func _init() -> void:
	Tune.clear_saved(); Tune.reset()      # 測試用預設手感
	await _run("三段連擊：時間窗內按 J 可接出 拳→拳→迴旋踢", t_combo)
	await _run("超時中斷：時間窗結束後按 J 重新從第一段開始", t_timeout)
	await _run("輸入緩衝：提早約 7 影格按能接上；超出緩衝不接（M05 更新）", t_too_early)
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
	# ---- M04 ----
	await _run_menu("M04 素材：所有音訊/字型引用有效且列在 ASSET_CREDITS.md", t_assets)
	await _run_menu("M04 選單流程：主選單→對戰(難度)→暫停→主選單→訓練場→設定→返回", t_menu_flow)
	await _run_menu("M04 設定：音量調整生效且重開後保留", t_settings_persist)
	await _run_vs("M04 音效：各招式命中音效不同、格擋、揮空、落地、KO", t_sfx_map)
	await _run_menu("M04 音效池：音高隨機 ±8%、同種音效同時播放上限", t_sfx_pool)
	await _run_vs("M04 BGM：循環、必殺/KO 慢動作降音量、KO 閃白", t_bgm_duck)
	await _run_menu("M04 網頁自動播放：第一次互動後才開始播音樂", t_web_unlock)
	await _run_vs("M04 觸控：選單/暫停時停用；按鍵不壓到 HUD 與暫停鍵", t_touch_m04)
	# ---- M05 ----
	await _run_vs("M05 連段傷害遞減與上限（含必殺 ≤ 40%）", t_combo_scaling)
	await _run_menu("M05 防禦硬直：輕攻擊被防大致安全，重攻擊/上挑/衝刺斬/必殺被防有破綻", t_block_frames)
	await _run_vs("M05 起身無敵：倒地、起身與起身後短暫時間打不到", t_wakeup)
	await _run_vs("M05 連段取消時轉向對手", t_turn_on_cancel)
	await _run("M05 除錯面板：顯示影格/連段/輸入、調整參數生效、存檔與還原", t_dev_panel)
	await _run_vs("M05 特效等級：低特效粒子較少、無殘影；物件池上限", t_effects)
	await _run_menu("M05 FPS 顯示與設定保存、標題版本號", t_fps_version)
	await _run_vs("M05 效能：AI 對戰邏輯每幀平均耗時", t_perf, false)
	# ---- M06 ----
	await _run_street("M06 區段：走進區段鎖定、清空前出不去、清空後解鎖可前進", t_street_lock)
	await _run_street("M06 波次：依資料生成、同時在場不超過上限、清空判定", t_street_waves)
	await _run_street("M06 群體 AI：攻擊權杖上限、不疊成一團、不跑出畫面", t_street_tokens)
	await _run_street("M06 多目標：一般攻擊與必殺同時命中多名敵人", t_street_multi)
	await _run_street("M06 敵人互撞：被擊飛的敵人撞到其他敵人造成傷害", t_street_bump)
	await _run_street("M06 補血物與血量不回滿", t_street_pickup)
	await _run_street("M06 GAME OVER 與重新開始", t_street_gameover)
	await _run_street("M06 打完所有區段顯示 STAGE CLEAR", t_street_clear)
	await _run_street("M06 效能：5 名敵人同時在場的邏輯耗時", t_street_perf)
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

func _run_menu(name: String, f: Callable) -> void:
	if main: main.queue_free(); await process_frame
	main = load("res://main.tscn").instantiate()
	root.add_child(main)          # 預設 start_mode = "menu"
	await process_frame
	p = null; e = null; d = null
	var err = await f.call()
	if err == null or err == "":
		passed += 1; print("PASS  ", name)
	else:
		failed += 1; print("FAIL  ", name, "  -> ", err)

var st: Node   # 街頭模式控制器

func _run_street(name: String, f: Callable) -> void:
	if main: main.queue_free(); await process_frame
	main = load("res://main.tscn").instantiate()
	main.start_mode = "street"
	root.add_child(main)
	await process_frame
	p = main.player; e = null; d = null
	st = main.street_ctl
	p.scripted = true
	var err = await f.call()
	if err == null or err == "":
		passed += 1; print("PASS  ", name)
	else:
		failed += 1; print("FAIL  ", name, "  -> ", err)

func step(n := 1, inp := {}) -> void:
	for i in n:
		if p: p.test_input = inp
		await physics_frame
	if p: p.test_input = {}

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
	# M05：輸入緩衝約 8 影格 — 時間窗開啟前 7 影格按下也能接上
	await near_dummy()
	await press("light")
	var w: Vector2 = Feel.CANCEL["jab1"]
	await wait_until(func(): return p.move_t >= w.x - 7.0 / 60.0, 60)
	await press("light")
	await wait_until(func(): return p.state != "attack" or p.move_name == "jab2", 60)
	if not "jab2" in p.combo_log: return "提早 7 影格按沒有接上 jab2: %s" % [p.combo_log]
	await wait_until(func(): return p.state != "attack", 120)
	await step(60)
	# 超出緩衝：spin 的上挑時間窗從 0.30 開始，太早按（緩衝已過期）不會接上挑
	p.combo_log = []
	p.position.x = d.position.x - 95
	await step(5)
	p.start_move("spin")
	await wait_until(func(): return p.move_t >= 0.05, 30)
	await step(1, {"up": true, "light": true})
	await wait_until(func(): return p.state != "attack", 120)
	if "launcher" in p.combo_log: return "超出緩衝的早按也接出上挑: %s" % [p.combo_log]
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
	if m.match_winner != 0 or m.banner != "YOU WIN": return "比賽結果錯誤 %d %s" % [m.match_winner, m.banner]
	if not main.btn_restart.visible: return "沒有顯示重新開始"
	main.restart_match()
	if m.wins != [0, 0] or m.round_no != 1 or m.state != "intro": return "重新開始沒有重置"
	# 比賽平手：雙方各有 1 勝後再平手
	m.wins = [1, 1]
	await wait_until(func(): return m.state == "fight", 300)
	p.hp = 0; e.hp = 0
	await step(2)
	ok = await wait_until(func(): return m.state == "over", 400)
	if not ok or m.match_winner != -1 or m.banner != "DRAW GAME": return "比賽平手錯誤 %d %s" % [m.match_winner, m.banner]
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

# ================= M04 =================
func t_assets():
	var a = main.audio
	if a.missing.size() > 0: return "遺失音訊 %s" % [a.missing]
	for fp in ["res://assets/fonts/kenney_future.ttf", "res://assets/ui_font.otf", a.BGM]:
		if not ResourceLoader.exists(fp): return "遺失 %s" % fp
	var credits := FileAccess.get_file_as_string("res://ASSET_CREDITS.md")
	if credits == "": return "找不到 ASSET_CREDITS.md"
	for dir in ["res://assets/audio/sfx", "res://assets/audio/ui", "res://assets/audio/bgm", "res://assets/fonts"]:
		for fn in DirAccess.get_files_at(dir):
			if fn.ends_with(".import"): continue
			if not ("`" + fn + "`") in credits: return "%s/%s 沒有列在 ASSET_CREDITS.md" % [dir, fn]
	for name in a.SFX:
		for fn in a.SFX[name].files:
			var dir: String = a.SFX[name].get("dir", "sfx")
			if not FileAccess.file_exists("res://assets/audio/%s/%s" % [dir, fn]) and not ResourceLoader.exists("res://assets/audio/%s/%s" % [dir, fn]):
				return "%s 引用不存在的 %s" % [name, fn]
	if a.streams["hit_light"].size() != 3: return "音效載入數量錯誤"
	return ""

func _press_btn(b: Button) -> void:
	b.pressed.emit()
	await process_frame

func _find_btn(text: String) -> Button:
	return _find_in(main.menus.root, text)

func _find_in(n: Node, text: String) -> Button:
	for c in n.get_children():
		if c is Button and c.text == text and c.is_visible_in_tree(): return c
		var r := _find_in(c, text)
		if r: return r
	return null

func t_menu_flow():
	var m = main.menus
	if main.screen != "menu" or m.current_panel() != "main": return "沒有顯示主選單（%s/%s）" % [main.screen, m.current_panel()]
	if main.player != null: return "主選單不應有角色"
	await _press_btn(_find_btn("VERSUS"))
	if m.current_panel() != "difficulty": return "沒有進入難度選擇"
	await _press_btn(_find_btn("BACK"))
	if m.current_panel() != "main": return "BACK 沒有回主選單"
	await _press_btn(_find_btn("VERSUS"))
	await _press_btn(_find_btn("HARD"))
	if main.screen != "game" or main.mode != "versus" or main.difficulty != "hard": return "沒有以困難進入對戰"
	if main.enemy == null or main.enemy.controller.difficulty != "hard": return "AI 難度錯誤"
	await step(120)
	main.pause_game()
	if not main.paused or m.current_panel() != "pause": return "暫停沒有顯示選單"
	var t0: float = main.match_ctl.time_left
	var x0: float = main.enemy.position.x
	await step(90)
	if main.match_ctl.time_left != t0 or main.enemy.position.x != x0: return "暫停時遊戲仍在進行"
	await _press_btn(_find_btn("RESUME"))
	if main.paused: return "RESUME 沒有繼續"
	await step(30)
	main.pause_game()
	await _press_btn(_find_btn("RESTART"))
	if main.paused or main.match_ctl.round_no != 1 or main.match_ctl.state != "intro": return "RESTART 沒有重新開始"
	main.pause_game()
	await _press_btn(_find_btn("MAIN MENU"))
	if main.screen != "menu" or main.player != null or m.current_panel() != "main": return "沒有回到主選單"
	await _press_btn(_find_btn("TRAINING"))
	if main.mode != "training" or main.dummy == null: return "沒有進入訓練場"
	main.pause_game()
	await _press_btn(_find_btn("MAIN MENU"))
	await _press_btn(_find_btn("SETTINGS"))
	if m.current_panel() != "settings": return "沒有進入設定"
	await _press_btn(_find_btn("BACK"))
	if m.current_panel() != "main": return "設定 BACK 沒有回主選單"
	# 從暫停選單進設定再返回暫停
	await _press_btn(_find_btn("TRAINING"))
	main.pause_game()
	await _press_btn(_find_btn("SETTINGS"))
	await _press_btn(_find_btn("BACK"))
	if m.current_panel() != "pause": return "暫停→設定→BACK 沒有回暫停選單"
	return ""

func t_settings_persist():
	var a = main.audio
	var old := [a.bgm_volume, a.sfx_volume]
	main.menus.open_settings("main")
	main.menus.bgm_slider.value = 35
	main.menus.sfx_slider.value = 55
	if absf(a.bgm_volume - 0.35) > 0.001 or absf(a.sfx_volume - 0.55) > 0.001: return "滑桿沒有改變音量"
	var bus_db := AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music"))
	if absf(bus_db - linear_to_db(0.35)) > 0.1: return "Music bus 音量沒有生效（%.1f dB）" % bus_db
	main.queue_free(); await process_frame
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var b = main.audio
	var ok: bool = absf(b.bgm_volume - 0.35) < 0.001 and absf(b.sfx_volume - 0.55) < 0.001
	b.set_bgm_volume(old[0]); b.set_sfx_volume(old[1])      # 還原
	if not ok: return "重開後沒有保留（%.2f, %.2f）" % [b.bgm_volume, b.sfx_volume]
	if main.menus.bgm_slider.value != 0 and false: return ""
	return ""

func t_sfx_map():
	var a = main.audio
	var want := {"light": "hit_light", "heavy": "hit_heavy", "finisher": "hit_heavy", "launcher": "hit_launcher",
		"slam": "hit_slam", "super_hit": "hit_super", "super_final": "hit_super_final", "air_light": "hit_light", "dash_slash": "hit_heavy"}
	for hit in want:
		a.play_log = {}
		await _face_off()
		e.hp = e.max_hp; e.reset_for_round(590, -1)
		await step(2)
		main.check_hit(p, e.hurtbox(), hit, [], 1.0)
		if a.play_log.get(want[hit], 0) != 1: return "%s 命中沒有播放 %s（%s）" % [hit, want[hit], a.play_log]
		await step(80)
	var cats := ["hit_light", "hit_heavy", "hit_launcher", "hit_slam", "hit_super_final"]
	var files := {}
	for c in cats: files[a.SFX[c].files[0]] = true
	if files.size() != cats.size(): return "輕/重/上挑/下砸/必殺 的音效檔不應相同"
	# 格擋
	a.play_log = {}
	await _face_off()
	e.test_input = {"guard": true}; await step(3); e.test_input = {"guard": true}
	main.check_hit(p, e.hurtbox(), "light", [], 1.0)
	if a.play_log.get("guard", 0) != 1: return "格擋沒有音效"
	e.test_input = {}
	# 揮空：遠距離出拳
	a.play_log = {}
	p.position.x = 150; e.position.x = 1000
	await step(5)
	await press("light")
	await wait_until(func(): return p.state != "attack", 60)
	if a.play_log.get("whiff", 0) < 1: return "揮空沒有音效"
	if a.play_log.has("hit_light"): return "揮空不應有命中音"
	# 落地
	a.play_log = {}
	await press("jump")
	await wait_until(func(): return not p.is_on_floor(), 20)
	await wait_until(func(): return p.is_on_floor(), 90)
	await step(2)
	if a.play_log.get("land", 0) < 1: return "落地沒有音效"
	# KO
	a.play_log = {}
	await _face_off()
	e.hp = 1
	main.check_hit(p, e.hurtbox(), "light", [], 1.0)
	await step(2)
	if a.play_log.get("ko", 0) != 1: return "KO 沒有音效"
	return ""

func t_sfx_pool():
	var a = main.audio
	var pitches := []
	for i in 12:
		a.play("hit_light")
	var same := 0
	for v in a.voices:
		if v.playing and v.get_meta("sfx", "") == "hit_light":
			same += 1; pitches.append(v.pitch_scale)
	if same > a.MAX_SAME: return "同時播放 %d 個，超過上限 %d" % [same, a.MAX_SAME]
	if same == 0: return "沒有播放"
	for i in 30: a.play("ui_click")
	if a.active_voices() > a.MAX_VOICES: return "總聲道超過上限"
	var vals := []
	for i in 200:
		a.play("hit_heavy")
		for v in a.voices:
			if v.get_meta("sfx", "") == "hit_heavy": vals.append(v.pitch_scale)
		for v in a.voices: v.stop()
	var mn: float = vals.min(); var mx: float = vals.max()
	if mn < 0.919 or mx > 1.081: return "音高超出 ±8%%（%.3f~%.3f）" % [mn, mx]
	if mx - mn < 0.08: return "音高沒有隨機（%.3f~%.3f）" % [mn, mx]
	return ""

func t_bgm_duck():
	var a = main.audio
	if a.music.stream == null or not a.music.stream.loop: return "BGM 沒有設定循環"
	await _face_off(110)
	p.meter = Feel.METER_MAX
	await press("super")
	await step(4)
	if not a.duck: return "必殺時 BGM 沒有降音量"
	await wait_until(func(): return p.state != "attack", 120)
	await step(60)
	if a.duck: return "必殺結束後沒有恢復音量"
	await step(30)
	e.reset_for_round(p.position.x + 90, -1)      # 必殺後對手可能還倒地（倒地打不到）
	await step(2)
	e.hp = 1
	main.check_hit(p, e.hurtbox(), "light", [], 1.0)
	await step(3)
	if main.match_ctl.state != "end": return "沒有 KO（%s）" % main.match_ctl.state
	if not a.duck: return "KO 慢動作時 BGM 沒有降音量"
	if main.flash <= 0.3: return "KO 沒有閃白（%.2f）" % main.flash
	return ""

func t_web_unlock():
	var a = main.audio
	a.music.stop()
	a.unlocked = false
	a._try_start_music()
	if a.music.playing: return "未互動前就開始播放"
	var ev := InputEventScreenTouch.new()
	ev.pressed = true
	a._input(ev)
	if not a.unlocked or not a.music.playing: return "第一次觸控後沒有播放音樂"
	return ""

func t_touch_m04():
	var t = main.touch
	if not t.enabled: return "對戰中觸控應啟用"
	main.pause_game()
	if t.enabled: return "暫停時觸控應停用"
	main.resume_game()
	if not t.enabled: return "繼續後觸控應啟用"
	var pb: Rect2 = Rect2(main.menus.pause_btn.position, main.menus.pause_btn.size)
	for b in t.buttons:
		var r := Rect2(b.center - Vector2(b.r, b.r), Vector2(b.r, b.r) * 2)
		if r.intersects(pb): return "%s 壓到暫停鍵" % b.label
		if r.position.y < 100: return "%s 壓到上方 HUD" % b.label
	main.go_menu()
	if t.enabled: return "主選單時觸控應停用"
	return ""

# ================= M05 =================
func t_combo_scaling():
	await _face_off()
	var cap := int(round(e.max_hp * Feel.COMBO_DAMAGE_CAP))
	e.position.y = 300; e.state = "launched"; e.velocity = Vector2.ZERO
	await step(1)
	var dmgs := []
	for i in 25:
		var hp0: int = e.hp
		e.state = "launched"            # 維持在連段中
		main.check_hit(p, e.hurtbox(), "super_final" if i % 5 == 4 else "launcher", [], 1.0)
		dmgs.append(hp0 - e.hp)
		e.hang_t = 1.0
	if e.combo_damage > cap: return "連段傷害 %d 超過上限 %d" % [e.combo_damage, cap]
	if e.max_hp - e.hp > cap: return "總扣血 %d 超過上限" % (e.max_hp - e.hp)
	if dmgs[1] != 9 or dmgs[2] >= 9: return "遞減錯誤 %s" % [dmgs.slice(0, 6)]
	if Feel.combo_scale(1) != 1.0 or Feel.combo_scale(20) != Feel.COMBO_SCALE_MIN: return "遞減函式錯誤"
	# 新連段重新計算
	await step(400)
	e.reset_for_round(590, -1); await step(3)
	main.check_hit(p, e.hurtbox(), "light", [], 1.0)
	if e.combo_hits != 1 or e.combo_damage != 6: return "新連段沒有重新計算（%d 下 %d 傷害）" % [e.combo_hits, e.combo_damage]
	return ""

func _remain(name: String) -> int:
	var m := Moves.get_move(name)
	var last: Dictionary = m.hits[m.hits.size() - 1]
	return int(round((float(m.end) - float(last.active.x)) * 60))

func _on_block(name: String) -> int:
	var m := Moves.get_move(name)
	var last: Dictionary = m.hits[m.hits.size() - 1]
	return int(round(float(Feel.BLOCKSTUN.get(last.hit, Feel.GUARD_STUN)) * 60)) - _remain(name)

func t_block_frames():
	var fastest := int(round(Moves.get_move("jab1").hits[0].active.x * 60)) + 1
	for n in ["jab1", "jab2"]:
		if _on_block(n) <= -fastest: return "%s 被防 %d，應大致安全（> -%d）" % [n, _on_block(n), fastest]
	for n in ["heavy", "launcher", "dash_slash", "super", "spin"]:
		if _on_block(n) > -fastest - 3: return "%s 被防只有 %d，破綻不夠明確" % [n, _on_block(n)]
	if not FileAccess.file_exists("res://BALANCE.md"): return "缺少 BALANCE.md"
	var md := FileAccess.get_file_as_string("res://BALANCE.md")
	for n in ["jab1", "heavy", "super", "slam", "dash_slash"]:
		if not ("| " + n + " |") in md: return "BALANCE.md 缺少 %s" % n
	return ""

func t_wakeup():
	await _face_off()
	e.hp = 100
	main.check_hit(p, e.hurtbox(), "heavy", [], 1.0)
	var ok := await wait_until(func(): return e.state == "down", 200)
	if not ok: return "沒有倒地"
	if e.can_be_hit(): return "倒地時可被打"
	await wait_until(func(): return e.state == "getup", 100)
	if e.can_be_hit(): return "起身時可被打"
	await wait_until(func(): return e.state == "idle", 100)
	if e.can_be_hit(): return "起身後立刻可被打（應有 %.2f 秒無敵）" % Feel.WAKEUP_INVULN
	await step(int(Feel.WAKEUP_INVULN * 60) + 2)
	if not e.can_be_hit(): return "無敵沒有結束"
	return ""

func t_turn_on_cancel():
	p.position = Vector2(500, 620); e.position = Vector2(590, 620)
	await step(4)
	await press("light")
	if p.facing != 1: return "起始面向錯誤"
	e.position.x = 420                  # 對手繞到背後
	var w: Vector2 = Feel.CANCEL["jab1"]
	await wait_until(func(): return p.move_t >= w.x + 0.01, 60)
	await press("light")
	if p.move_name != "jab2": return "沒接出 jab2"
	if p.facing != -1: return "取消接招時沒有轉向對手"
	return ""

func t_dev_panel():
	var dp = main.debug_panel
	if not dp.dev_btn.visible: return "訓練場沒有 DEV 鍵"
	dp.toggle()
	if not dp.is_open(): return "面板沒有打開"
	await near_dummy()
	await press("light")
	await step(3)
	if not "jab1" in dp.info.text or not "出招" in dp.info.text: return "沒有顯示招式影格（%s）" % dp.info.text
	await wait_until(func(): return p.state != "attack", 60)
	await step(2)
	if not "連段" in dp.info.text or not "J" in dp.info.text: return "沒有顯示連段/輸入紀錄"
	dp.sliders["hitstop_mul"].value = 2.0
	if Tune.hitstop_mul != 2.0: return "滑桿沒有改變參數"
	dp.sliders["gravity"].value = 3000
	await step(80)
	main.hitstop_count = 0
	await press("light")
	await wait_until(func(): return main.hitstop_count > 0, 30)
	if absf(main.last_hitstop - 0.12) > 0.001: return "打擊停頓倍率沒有生效（%.3f）" % main.last_hitstop
	Tune.save()
	Tune.reset()
	if Tune.gravity != Feel.GRAVITY: return "還原失敗"
	if not Tune.load_saved() or Tune.gravity != 3000 or Tune.hitstop_mul != 2.0: return "存檔讀回失敗"
	Tune.clear_saved(); Tune.reset()
	main.go_menu()
	if dp.dev_btn.visible: return "離開訓練場後 DEV 鍵應隱藏"
	return ""

func t_effects():
	main.set_effects_high(true)
	main.fx.burst(Vector2(400, 400), 1, 20, 1.0)
	var hi: int = main.fx.sparks.size()
	await step(30)
	main.set_effects_high(false)
	main.fx.burst(Vector2(400, 400), 1, 20, 1.0)
	var lo: int = main.fx.sparks.size()
	if lo >= hi: return "低特效粒子沒有減少（%d vs %d）" % [lo, hi]
	await step(30)
	p.position = Vector2(300, 620); await step(3)
	await step(1, {"right": true, "dash": true})
	await step(6, {"right": true})
	if p.afterimages.size() > 0: return "低特效仍產生殘影"
	main.set_effects_high(true)
	for i in 50: main.fx.burst(Vector2(400, 400), 1, 30, 1.0)
	if main.fx.sparks.size() > main.fx.MAX_SPARKS: return "粒子超過物件池上限"
	await step(10, {"right": true})
	await step(1, {"right": true, "dash": true})
	for i in 20:
		await step(1, {"right": true})
		if p.afterimages.size() > p.MAX_AFTERIMAGES: return "殘影超過上限"
	main.audio.effects_high = true; main.audio.save_settings()
	return ""

func t_fps_version():
	var a = main.audio
	var old: bool = a.show_fps
	main.set_show_fps(true)
	if not main.fps_label.visible: return "FPS 沒有顯示"
	await process_frame
	if not main.fps_label.text.begins_with("FPS"): return "FPS 文字錯誤"
	main.queue_free(); await process_frame
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	if not main.fps_label.visible: return "FPS 設定沒有保存"
	main.set_show_fps(old)
	var ver: String = ProjectSettings.get_setting("application/config/version")
	if main.menus.version_label.text != "v" + ver or ver == "": return "標題沒有顯示版本號（%s）" % main.menus.version_label.text
	if not main.menus.version_label.is_visible_in_tree(): return "版本號不可見"
	return ""

func t_perf():
	main.ai_vs_ai = true
	main.set_mode("versus")
	main.match_ctl.state = "fight"
	main.player.input_enabled = true; main.enemy.input_enabled = true
	main.player.controller.set_difficulty("hard"); main.enemy.controller.set_difficulty("hard")
	var total := 0; var mx := 0; var n := 0
	for i in 1500:
		await physics_frame
		total += main.perf_us; mx = maxi(mx, main.perf_us); n += 1
	var avg := float(total) / n / 1000.0
	print("    效能：邏輯平均 %.3f ms / 最高 %.3f ms（%d 幀）" % [avg, mx / 1000.0, n])
	if avg > 3.0: return "邏輯平均 %.2f ms 太慢" % avg
	return ""

# ================= M06 =================
func _enter_section() -> void:
	var s: Dictionary = st.section()
	p.position.x = float(s.x0) + StreetData.LOCK_TRIGGER + 40
	await step(3)

func _kill_all() -> void:
	for m in st.alive_mobs():
		m.hp = 1
		main.check_hit(p, m.hurtbox(), "light", [], 1.0)

func _clear_section(max_frames := 3000, keep_hp := true) -> bool:
	for i in max_frames:
		if keep_hp: p.hp = p.max_hp
		if st.state != "locked": return true
		if i % 20 == 0: await _kill_all()
		await step()
	return st.state != "locked"

func t_street_lock():
	if st.state != "advance": return "開始時應為前進狀態（%s）" % st.state
	await _enter_section()
	if st.state != "locked": return "走進區段沒有鎖定"
	var s: Dictionary = st.section()
	await step(5)
	# 往左走出不去
	for i in 120: await step(1, {"left": true})
	if p.position.x < float(s.x0) - 5: return "鎖定時可以往左離開區段（x=%.0f）" % p.position.x
	p.position.x = float(s.x1) - 100
	for i in 120: await step(1, {"right": true})
	if p.position.x > float(s.x1) + 5: return "鎖定時可以往右離開區段（x=%.0f）" % p.position.x
	var ok := await _clear_section()
	if not ok: return "區段沒有清空"
	if st.state != "advance" or st.section_i != 1: return "清空後沒有解鎖（%s, %d）" % [st.state, st.section_i]
	if st.go_t <= 0: return "沒有顯示 GO"
	for i in 120: await step(1, {"right": true})
	if p.position.x <= float(s.x1) + 5: return "解鎖後無法前進（x=%.0f）" % p.position.x
	return ""

func t_street_waves():
	# 第 5 區段第二波有 6 名敵人，驗證同時在場上限
	st.section_i = 4
	var spawned0: int = st.spawned
	await _enter_section()
	var sec: Dictionary = st.section()
	var total := 0
	for w in sec.waves: total += w.size()
	var maxalive := 0
	for i in 4000:
		p.hp = p.max_hp
		maxalive = maxi(maxalive, st.alive_mobs().size())
		if st.state != "locked": break
		if i % 40 == 0 and st.alive_mobs().size() >= 1:
			var m = st.alive_mobs()[0]
			m.hp = 1; main.check_hit(p, m.hurtbox(), "light", [], 1.0)
		await step()
	if st.state == "locked": return "波次沒有清空"
	if st.spawned - spawned0 != total: return "生成數 %d，資料定義 %d" % [st.spawned - spawned0, total]
	if maxalive > StreetData.MAX_ON_FIELD: return "同時在場 %d 名，超過上限 %d" % [maxalive, StreetData.MAX_ON_FIELD]
	if st.kills != total: return "擊倒數 %d 應為 %d" % [st.kills, total]
	return ""

func t_street_tokens():
	st.section_i = 3
	await _enter_section()
	var max_atk := 0
	var overlap_frames := 0
	var outside := 0
	var frames := 0
	var b: Vector2 = st.bounds()
	for i in 1500:
		p.hp = p.max_hp
		await step()
		if st.tokens.size() > StreetData.MAX_ATTACKERS: return "權杖數 %d 超過上限" % st.tokens.size()
		var alive: Array = st.alive_mobs()
		var atk := 0
		for m in alive:
			if m.state == "attack": atk += 1
			if m.controller.mode != "enter" and (m.position.x < b.x - 10 or m.position.x > b.y + 10): outside += 1
		max_atk = maxi(max_atk, atk)
		if alive.size() >= 3:
			frames += 1
			var stacked := 0
			for a in alive:
				for c in alive:
					if a != c and absf(a.position.x - c.position.x) < 20 and a.state == "idle" and c.state == "idle": stacked += 1
			if stacked > 0: overlap_frames += 1
	if max_atk > StreetData.MAX_ATTACKERS: return "同時有 %d 名敵人在出招" % max_atk
	if st.max_tokens_seen < 1: return "敵人沒有拿權杖攻擊"
	if outside > 0: return "有敵人在區段外（%d 幀）" % outside
	if frames > 0 and float(overlap_frames) / frames > 0.1: return "敵人疊在一起的比例太高（%d/%d）" % [overlap_frames, frames]
	return ""

func t_street_multi():
	await _enter_section()
	await step(2)
	for m in st.alive_mobs(): m.queue_free(); st.mobs.erase(m); main.actors.erase(m)
	st.queue = []
	var ms := []
	for i in 3:
		var m = st.spawn("grunt", "right")
		m.position = Vector2(p.position.x + 70 + i * 45, 620)
		m.controller.mode = "cooldown"; m.controller.mode_t = 99
		ms.append(m)
	await step(3)
	p.facing = 1
	var rect := Rect2(p.global_position + Vector2(20, -220), Vector2(220, 220))
	main.check_hit(p, rect, "light", [], 1.0)
	for m in ms:
		if m.hit_count != 1: return "一般攻擊沒有同時命中所有敵人 %s" % [ms.map(func(x): return x.hit_count)]
	await step(60)
	for m in ms: m.reset_for_round(m.position.x, -1); m.hp = 200; m.max_hp = 200
	await step(3)
	p.meter = Feel.METER_MAX
	await press("super")
	await wait_until(func(): return p.state != "attack", 150)
	var hit := 0
	for m in ms: if m.hit_count >= 2: hit += 1
	if hit < 3: return "必殺只命中 %d / 3 名敵人" % hit
	return ""

func t_street_bump():
	await _enter_section()
	for m in st.alive_mobs(): m.queue_free(); st.mobs.erase(m); main.actors.erase(m)
	st.queue = []
	var a = st.spawn("grunt", "right"); var b = st.spawn("grunt", "right")
	a.position = Vector2(p.position.x + 80, 620); b.position = Vector2(p.position.x + 260, 620)
	for m in [a, b]: m.controller.mode = "cooldown"; m.controller.mode_t = 99; m.hp = 200; m.max_hp = 200
	await step(3)
	var hp0: int = b.hp
	p.facing = 1
	main.check_hit(p, a.hurtbox(), "heavy", [], 1.0)
	var ok := await wait_until(func(): return b.hit_count > 0, 60)
	if not ok: return "被擊飛的敵人撞到別人沒有效果（a vx=%.0f）" % a.velocity.x
	if b.hp >= hp0: return "互撞沒有造成傷害"
	if a.hit_count != 1: return "互撞不應讓撞人的一方再受傷"
	return ""

func t_street_pickup():
	p.hp = 50
	st.spawn_pickup(p.position.x + 10)
	await step(3)
	if p.hp != 50 + StreetData.HEAL_AMOUNT: return "沒有拾取補血（hp=%d）" % p.hp
	p.hp = p.max_hp - 5
	st.spawn_pickup(p.position.x)
	await step(3)
	if p.hp != p.max_hp: return "補血超過上限或沒有回復（%d）" % p.hp
	# 區段之間不回滿
	p.hp = 70
	p.set_meta("x", 0)
	await _enter_section()
	p.hp = 70
	for m in st.alive_mobs(): m.controller.mode = "cooldown"; m.controller.mode_t = 999   # 不讓敵人打玩家
	await _clear_section(3000, false)
	for n in st.pickups: n.queue_free()
	st.pickups = []
	await step(30)
	if st.state != "advance": return "區段沒有清空"
	if p.hp != 70: return "區段之間血量被改變（%d）" % p.hp
	return ""

func t_street_gameover():
	await _enter_section()
	p.hp = 1
	var m = st.alive_mobs()[0] if st.alive_mobs().size() > 0 else st.spawn("grunt", "right")
	main.check_hit(m, p.hurtbox(), "light", [], 1.0)
	await wait_until(func(): return st.state == "game_over", 30)
	if st.state != "game_over": return "血量歸零沒有 GAME OVER（%s）" % st.state
	var ok := await wait_until(func(): return main.menus.street_box.visible, 200)
	if not ok: return "沒有顯示重試按鈕"
	main.menus.btn_street_retry.pressed.emit()
	p = main.player; p.scripted = true; st = main.street_ctl
	await step(3)
	if main.mode != "street" or main.street_ctl.state != "advance" or main.street_ctl.section_i != 0: return "重新開始沒有重置街道"
	if main.player.hp != main.player.max_hp or main.player.ko: return "重新開始玩家沒有回滿"
	if main.menus.street_box.visible: return "重新開始後按鈕應隱藏"
	return ""

func t_street_clear():
	for i in st.layout.sections.size():
		await _enter_section()
		var ok := await _clear_section()
		if not ok: return "第 %d 區段沒有清空" % (i + 1)
	if st.state != "stage_clear": return "打完所有區段沒有 STAGE CLEAR（%s）" % st.state
	var ok2 := await wait_until(func(): return main.menus.street_box.visible, 200)
	if not ok2: return "過關後沒有顯示按鈕"
	main.go_menu()
	if main.screen != "menu" or main.street_ctl.mobs.size() != 0: return "回主選單沒有清理街道"
	return ""

func t_street_perf():
	st.section_i = 4
	await _enter_section()
	for i in 600:                       # 先清掉第一波（3 名），第二波有 6 名（同時最多 5 名）
		if st.wave_i >= 1: break
		if i % 10 == 0: await _kill_all()
		await step()
	await step(240)
	var total := 0; var mx := 0; var n := 0; var most := 0
	for i in 1200:
		p.hp = p.max_hp
		if i % 30 == 0: main.fx.burst(p.global_position + Vector2(0, -100), 1, 26, 1.4)
		await physics_frame
		most = maxi(most, st.alive_mobs().size())
		if st.alive_mobs().size() >= 4:
			total += main.perf_us; mx = maxi(mx, main.perf_us); n += 1
	if n == 0: return "沒有 4 名以上敵人同時在場（最多 %d）" % most
	var avg := float(total) / n / 1000.0
	print("    街頭效能（%d 名以上敵人，%d 幀）：邏輯平均 %.3f ms / 最高 %.3f ms" % [4, n, avg, mx / 1000.0])
	if avg > 3.0: return "邏輯平均 %.2f ms 太慢" % avg
	return ""
