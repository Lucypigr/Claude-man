extends SceneTree
## 產生 BALANCE.md：招式數據表（由 Moves/Feel 計算）＋實測最大連段傷害＋AI 自動對戰統計。
## godot --headless --fixed-fps 60 --path . -s tests/balance_report.gd -- [matches_per_pair]

const AI_CTRL := preload("res://scripts/ai_controller.gd")
const F := 60.0
var main

func f(sec: float) -> int: return int(round(sec * F))

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var n := int(args[0]) if args.size() > 0 else 12
	var md := "# BALANCE｜招式數據與平衡報告\n\n"
	md += "由 `tests/balance_report.gd` 自動產生（%s）。影格以 60fps 計算；招式資料在 `data/moves.gd`，數值在 `data/feel.gd`。\n\n" % Time.get_date_string_from_system()
	md += _rules()
	md += _frame_table()
	var combo := await _max_combo()
	md += combo.md
	var sim := await _simulate(n)
	md += sim.md
	var fa := FileAccess.open("res://BALANCE.md", FileAccess.WRITE)
	fa.store_string(md)
	fa.close()
	print(md)
	print("==== BALANCE_DONE max_combo=%d cap=%d ====" % [combo.max, int(round(Feel.FIGHTER_HP * Feel.COMBO_DAMAGE_CAP))])
	quit()

func _rules() -> String:
	var s := "## 平衡規則\n\n"
	s += "- 角色血量 %d；單一連段傷害上限 %d%%（%d）。\n" % [Feel.FIGHTER_HP, int(Feel.COMBO_DAMAGE_CAP * 100), int(round(Feel.FIGHTER_HP * Feel.COMBO_DAMAGE_CAP))]
	var sc := []
	for i in range(1, 11): sc.append("%d%%" % int(round(Feel.combo_scale(i) * 100)))
	s += "- 連段傷害遞減（第 1～10 下）：%s（最低 %d%%）。\n" % [" / ".join(sc), int(Feel.COMBO_SCALE_MIN * 100)]
	s += "- 空中連段上限 %d 下（超過即正常掉落）；空中輕攻擊每次跳躍 %d 段。\n" % [Feel.AIR_JUGGLE_LIMIT, Feel.AIR_LIGHT_MAX]
	s += "- 倒地 %d 影格＋起身 %d 影格皆無敵，起身後再 %d 影格無敵；倒地中不能被追打。\n" % [f(Feel.DOWN_TIME), f(Feel.GETUP_TIME), f(Feel.WAKEUP_INVULN)]
	s += "- 防禦：一般招 %d%% 傷害、必殺 %d%%；防禦硬直依招式（下表）。\n" % [int(Feel.GUARD_DAMAGE * 100), int(Feel.GUARD_SUPER_DAMAGE * 100)]
	s += "- 最快的招式（拳）出招 %d 影格：被防時硬直差 ≤ -%d 即可被確實反擊。\n\n" % [_startup("jab1"), _startup("jab1")]
	return s

func _startup(name: String) -> int:
	var m := Moves.get_move(name)
	return f(m.hits[0].active.x) + 1

func _frame_table() -> String:
	var s := "## 招式數據表\n\n"
	s += "| 招式 | 輸入 | 傷害 | 出招 | 有效 | 收招 | 命中硬直差 | 被防硬直差 | 擊退 (x, y) | 能量 | 備註 |\n|---|---|---|---|---|---|---|---|---|---|---|\n"
	var inputs := {"jab1": "J", "jab2": "J（接）", "spin": "J（接）", "heavy": "K（可蓄力）", "launcher": "W+J", "air1": "空中 J", "air2": "空中 J（接）",
		"air3": "空中 J（接）", "slam": "空中 K", "dash_slash": "衝刺中 J", "super": "L（能量滿）"}
	for name in ["jab1", "jab2", "spin", "heavy", "launcher", "dash_slash", "air1", "air2", "air3", "slam", "super"]:
		var m := Moves.get_move(name)
		var hits: Array = m.hits
		var first: Dictionary = hits[0]
		var last: Dictionary = hits[hits.size() - 1]
		var dmg := 0
		for h in hits: dmg += int(Feel.HIT[h.hit].damage)
		var prof: Dictionary = Feel.HIT[last.hit]
		var startup := f(first.active.x) + 1
		var active := 0
		for h in hits: active += f(h.active.y - h.active.x) + 1
		var recovery := f(float(m.end) - float(last.active.y))
		var remain := f(float(m.end) - float(last.active.x))   # 最後一段在第一個有效影格命中後，攻擊方還要多久才能動
		var on_hit := ""
		if prof.launch: on_hit = "擊倒/浮空"
		elif prof.get("hang", false): on_hit = "空中滯空"
		else: on_hit = "%+d" % (f(float(prof.get("stun", Feel.HITSTUN))) - remain)
		var bs := f(float(Feel.BLOCKSTUN.get(last.hit, Feel.GUARD_STUN)))
		var on_block := "%+d" % (bs - remain) if not m.get("air", false) else "空中招"
		var kb: Vector2 = prof.knockback
		var meter := 0.0
		for h in hits: meter += float(Feel.HIT[h.hit].get("meter", Feel.METER_GAIN))
		var note := []
		if Feel.CANCEL.has(name):
			var w: Vector2 = Feel.CANCEL[name]
			note.append("取消窗 %d–%d" % [f(w.x), f(w.y)])
		if m.has("charge"): note.append("蓄力最多 +%d 影格，傷害最多 ×%.1f" % [f(Feel.HEAVY_CHARGE_MAX), 1.0 + Feel.HEAVY_CHARGE_BONUS])
		if hits.size() > 1: note.append("%d 段" % hits.size())
		if not m.get("air", false) and bs - remain <= -_startup("jab1"): note.append("**被防有破綻**")
		elif not m.get("air", false) and bs - remain > -_startup("jab1"): note.append("被防大致安全")
		s += "| %s | %s | %d | %d | %d | %d | %s | %s | (%d, %d) | %d | %s |\n" % [name, inputs[name], dmg, startup, active, recovery, on_hit, on_block, kb.x, kb.y, int(meter), "；".join(note)]
	s += "\n- 出招 = 第一個有效影格；收招 = 最後有效影格結束到可行動；硬直差以最後一段的第一個有效影格命中計算（雙方同時被打擊停頓凍結，不影響差值）。\n"
	s += "- 能量為攻擊方命中獲得；被打方另得 %d%%。被防時攻擊方獲得 30%%。\n\n" % int(Feel.METER_GAIN_ON_HURT * 100)
	return s

# ---------- 實測最大連段傷害 ----------
func _step(p, n := 1, inp := {}) -> void:
	for i in n:
		p.test_input = inp
		await physics_frame
	p.test_input = {}

func _until(p, c: Callable, n := 200) -> void:
	for i in n:
		if c.call(): return
		await _step(p)

func _window(p, inp: Dictionary) -> void:
	var w: Vector2 = Feel.CANCEL[p.move_name]
	await _until(p, func(): return p.state != "attack" or p.move_t >= w.x + 0.01, 60)
	await _step(p, 1, inp)

func _new_vs() -> Array:
	if main: main.queue_free(); await process_frame
	main = load("res://main.tscn").instantiate()
	main.start_mode = "versus"
	root.add_child(main)
	await process_frame
	var p = main.player; var e = main.enemy
	p.scripted = true; e.scripted = true
	main.match_ctl.state = "fight"; main.match_ctl.banner = ""
	p.input_enabled = true; e.input_enabled = true
	p.position = Vector2(500, 620); e.position = Vector2(595, 620)
	await _step(p, 5)
	return [p, e]

func _max_combo() -> Dictionary:
	var rows := []
	var best := 0
	# 1) 完整空中連段 + 下砸反彈後接必殺
	var pe := await _new_vs()
	var p = pe[0]; var e = pe[1]
	p.meter = Feel.METER_MAX
	await _step(p, 1, {"light": true})
	await _window(p, {"light": true})
	await _window(p, {"light": true, "up": true})
	await _until(p, func(): return p.chase_t > 0, 30)
	await _until(p, func(): return main.hitstop <= 0, 10)
	await _step(p, 1, {"jump": true})
	await _until(p, func(): return p.velocity.y > -250 or absf(p.global_position.y - e.global_position.y) < 40, 90)
	await _step(p, 1, {"light": true})
	await _window(p, {"light": true})
	await _window(p, {"light": true})
	await _window(p, {"heavy": true})
	await _until(p, func(): return e.slam_pending == false and e.state == "launched" and e.velocity.y < 0, 120)
	await _until(p, func(): return p.state != "attack", 60)
	await _step(p, 1, {"super": true})
	await _until(p, func(): return p.state != "attack" and (e.state == "down" or e.state == "idle"), 200)
	rows.append(["拳→拳→上挑→追擊→空中×3→下砸→必殺", e.max_combo_damage, p.combo_log.size()])
	best = maxi(best, e.max_combo_damage)
	# 2) 地面三連 + 必殺
	pe = await _new_vs(); p = pe[0]; e = pe[1]
	p.meter = Feel.METER_MAX
	await _step(p, 1, {"light": true})
	await _window(p, {"light": true})
	await _window(p, {"light": true})
	await _until(p, func(): return main.hitstop <= 0 and p.move_t > 0.2, 60)
	await _step(p, 1, {"super": true})
	await _until(p, func(): return p.state != "attack" and e.state in ["down", "idle"], 200)
	rows.append(["拳→拳→迴旋踢→必殺（取消）", e.max_combo_damage, 4])
	best = maxi(best, e.max_combo_damage)
	# 3) 單發滿蓄力重攻擊
	pe = await _new_vs(); p = pe[0]; e = pe[1]
	p.position.x = e.position.x - 230
	await _step(p, 3)
	await _step(p, 1, {"heavy": true})
	await _step(p, 50, {"heavy_held": true})
	await _until(p, func(): return p.state != "attack", 90)
	rows.append(["滿蓄力飛踢", e.max_combo_damage, 1])
	best = maxi(best, e.max_combo_damage)
	var cap := int(round(Feel.FIGHTER_HP * Feel.COMBO_DAMAGE_CAP))
	var s := "## 連段傷害實測\n\n| 連段 | 傷害 | 佔血量 |\n|---|---|---|\n"
	for r in rows: s += "| %s | %d | %d%% |\n" % [r[0], r[1], int(round(100.0 * r[1] / Feel.FIGHTER_HP))]
	s += "\n最高 %d（上限 %d = %d%%）。%s\n\n" % [best, cap, int(Feel.COMBO_DAMAGE_CAP * 100), "✅ 未超過上限" if best <= cap else "❌ 超過上限"]
	return {"md": s, "max": best}

# ---------- AI 自動對戰統計 ----------
func _simulate(n: int) -> Dictionary:
	seed(2026)
	var s := "## AI 自動對戰統計（同難度對打，每組 %d 場，加速執行）\n\n" % n
	s += "| 難度 | 左方勝 | 右方勝 | 平手 | 左方勝率 | 平均回合秒數 | KO / TIME / 平手回合 | 平均每場回合 |\n|---|---|---|---|---|---|---|---|\n"
	var usage := {}
	var all_rounds := []
	for diff in ["easy", "normal", "hard"]:
		var w := [0, 0, 0]
		var rt := []
		var reasons := {"KO": 0, "TIME": 0, "DRAW": 0, "DOUBLE KO": 0}
		var rounds := 0
		for i in n:
			var r := await _play(diff, diff)
			w[0 if r.winner == 0 else (1 if r.winner == 1 else 2)] += 1
			rt.append_array(r.round_times)
			rounds += r.round_times.size()
			for x in r.reasons: reasons[x] += 1
			for k in r.usage: usage[k] = usage.get(k, 0) + r.usage[k]
		all_rounds.append_array(rt)
		var avg := 0.0
		for x in rt: avg += x
		avg /= maxf(rt.size(), 1)
		s += "| %s | %d | %d | %d | %d%% | %.1f | %d / %d / %d | %.1f |\n" % [diff, w[0], w[1], w[2], int(round(100.0 * w[0] / maxf(w[0] + w[1], 1))), avg,
			reasons.KO + reasons["DOUBLE KO"], reasons.TIME, reasons.DRAW, float(rounds) / n]
	var total := 0
	for k in usage: total += usage[k]
	var keys := usage.keys()
	keys.sort_custom(func(a, b): return usage[a] > usage[b])
	s += "\n### 招式使用率（所有場次合計，雙方）\n\n| 招式 | 次數 | 比例 |\n|---|---|---|\n"
	for k in keys: s += "| %s | %d | %d%% |\n" % [k, usage[k], int(round(100.0 * usage[k] / maxf(total, 1)))]
	s += "\n"
	return {"md": s}

func _play(l: String, r: String) -> Dictionary:
	if main: main.queue_free(); await process_frame
	main = load("res://main.tscn").instantiate()
	main.start_mode = "versus"
	main.ai_vs_ai = true
	main.difficulty = r
	root.add_child(main)
	await process_frame
	main.player.controller.set_difficulty(l)
	main.enemy.controller.set_difficulty(r)
	var m = main.match_ctl
	var frames := 0
	var round_times := []
	var last_results := 0
	while m.state != "over" and frames < 20000:
		await physics_frame
		frames += 1
		if m.results.size() > last_results:
			last_results = m.results.size()
			round_times.append(Feel.ROUND_TIME - m.time_left)
	var usage := {}
	for fgt in [main.player, main.enemy]:
		for mv in fgt.combo_log: usage[mv] = usage.get(mv, 0) + 1
	var reasons := []
	for x in m.results: reasons.append(x.reason)
	return {"winner": m.match_winner, "round_times": round_times, "reasons": reasons, "usage": usage}
