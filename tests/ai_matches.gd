extends SceneTree
## AI 自動對戰：godot --headless --fixed-fps 60 --path . -s tests/ai_matches.gd
## 檢查：比賽能正常結束、無卡死、不卡牆、不原地發呆、不無限重複同一招；難度有差異；新手型玩家能贏簡單 AI。

const AI_CTRL := preload("res://scripts/ai_controller.gd")

## 模擬「新手」：走過去亂按輕攻擊（節奏不固定），偶爾停手、後退、亂跳；不防禦、不刻意連段。
class Novice:
	extends RefCounted
	var next_press := 0.0
	var pause := 0.0
	var back := 0.0
	func get_input(f, dt):
		var o = f.opponent
		var dx: float = o.global_position.x - f.global_position.x
		var out := {}
		pause -= dt; back -= dt; next_press -= dt
		if pause > 0: return out
		if back > 0: return {"left": dx > 0, "right": dx < 0}
		if randf() < 0.004: pause = randf_range(0.3, 0.8)
		if randf() < 0.004: back = randf_range(0.2, 0.5)
		if absf(dx) > 100: out = {"left": dx < 0, "right": dx > 0}
		elif next_press <= 0:
			out["light"] = true
			next_press = randf_range(0.2, 0.6)
		if randf() < 0.008: out["jump"] = true
		return out

var main
var problems: Array = []

func _init() -> void:
	seed(12345)
	var plan := [
		["normal", "normal"], ["normal", "normal"], ["normal", "normal"],
		["hard", "easy"], ["hard", "easy"], ["hard", "easy"], ["hard", "easy"],
		["novice", "easy"], ["novice", "easy"], ["novice", "easy"], ["novice", "easy"],
		["novice", "normal"], ["novice", "normal"], ["novice", "normal"], ["novice", "normal"],
		["novice", "normal"], ["novice", "normal"],
		["normal", "easy"], ["normal", "easy"], ["hard", "normal"], ["hard", "normal"],
		["novice", "hard"], ["novice", "hard"], ["novice", "hard"], ["novice", "hard"],
		["novice", "hard"], ["novice", "hard"], ["novice", "hard"], ["novice", "hard"],
		["novice", "hard"], ["novice", "hard"], ["novice", "hard"], ["novice", "hard"],
	]
	var stats := {}
	var modes_total := {}
	var plans_total := {}
	for i in plan.size():
		var r = await _play(plan[i][0], plan[i][1], i)
		var key: String = "%s vs %s" % plan[i]
		if not stats.has(key): stats[key] = [0, 0, 0]
		stats[key][0 if r.winner == 0 else (1 if r.winner == 1 else 2)] += 1
		for c in r.ctrls:
			for m in c.log_modes: modes_total[m] = modes_total.get(m, 0) + c.log_modes[m]
			for p in c.log_plans: plans_total[p] = plans_total.get(p, 0) + c.log_plans[p]
		print("match %2d %-16s winner=%2d rounds=%s frames=%d" % [i, key, r.winner, r.reasons, r.frames])
	print("---- 勝/負/平（左方視角）----")
	for k in stats: print("  %-16s %s" % [k, stats[k]])
	print("AI 狀態次數: ", modes_total)
	print("AI 招式組合次數: ", plans_total)
	# 驗收
	if modes_total.get("guard", 0) == 0: problems.append("AI 從未防禦")
	if plans_total.get("super", 0) == 0: problems.append("AI 從未使用必殺")
	for need in ["approach", "combo", "space", "evade"]:
		if modes_total.get(need, 0) == 0: problems.append("AI 從未進入 %s" % need)
	if stats["hard vs easy"][0] < 3: problems.append("困難沒有明顯強過簡單 %s" % [stats["hard vs easy"]])
	if stats["novice vs easy"][0] < 2: problems.append("新手型玩家贏不了簡單 AI %s" % [stats["novice vs easy"]])
	if stats["novice vs hard"][0] > 5: problems.append("困難 AI 太容易被新手打敗 %s" % [stats["novice vs hard"]])
	for pr in problems: print("PROBLEM ", pr)
	print("==== AI_RESULT problems=%d ====" % problems.size())
	quit(0 if problems.is_empty() else 1)

func _play(left: String, right: String, idx: int) -> Dictionary:
	if main: main.queue_free(); await process_frame
	main = load("res://main.tscn").instantiate()
	main.start_mode = "versus"
	main.ai_vs_ai = left != "novice"
	main.difficulty = right
	root.add_child(main)
	await process_frame
	var p = main.player; var e = main.enemy
	if left == "novice": p.controller = Novice.new()
	else: p.controller.set_difficulty(left)
	e.controller.set_difficulty(right)
	var m = main.match_ctl
	var frames := 0
	var still := [0.0, 0.0]; var wall := [0.0, 0.0]; var lastx := [p.position.x, e.position.x]
	var dt := 1.0 / 60.0
	while m.state != "over" and frames < 16000:
		await physics_frame
		frames += 1
		if m.state != "fight": continue
		var fs := [p, e]
		for k in 2:
			var f = fs[k]
			var moved: bool = absf(f.position.x - lastx[k]) > 0.5
			lastx[k] = f.position.x
			if not moved and f.state in ["idle", "run"] and not (k == 0 and left == "novice"): still[k] += dt
			else: still[k] = 0.0
			var at_wall: bool = f.position.x < main.WALL_L + 40 or f.position.x > main.WALL_R - 40
			var opp_far: bool = absf(fs[1 - k].position.x - f.position.x) > 250
			if at_wall and opp_far and f.state in ["idle", "run", "guard"]: wall[k] += dt
			else: wall[k] = 0.0
			if still[k] > 3.0: problems.append("match %d：%s 原地發呆超過 3 秒" % [idx, ["左", "右"][k]]); still[k] = -999
			if wall[k] > 4.0: problems.append("match %d：%s 卡牆超過 4 秒" % [idx, ["左", "右"][k]]); wall[k] = -999
	if m.state != "over": problems.append("match %d 沒有結束（卡死？）state=%s" % [idx, m.state])
	var ctrls := []
	for f in [p, e]:
		if f.controller.get("log_plans") != null:
			ctrls.append(f.controller)
			var tot := 0; var mx := 0
			for k in f.controller.log_plans:
				tot += f.controller.log_plans[k]; mx = maxi(mx, f.controller.log_plans[k])
			if tot >= 10 and float(mx) / tot > 0.7: problems.append("match %d：AI 重複同一招組合 %s" % [idx, f.controller.log_plans])
	var reasons := []
	for r in m.results: reasons.append(r.reason)
	return {"winner": m.match_winner, "reasons": reasons, "frames": frames, "ctrls": ctrls}
