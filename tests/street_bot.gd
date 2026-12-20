extends SceneTree
## 自動操控玩家跑完整條街：godot --headless --fixed-fps 60 --path . -s tests/street_bot.gd -- [次數]
## 檢查關卡能完成、沒有卡死（長時間沒有進度）、敵人沒有跑出區段、權杖沒有超過上限。

## 自動玩家：前進 → 找最近的敵人 → 拳連段／上挑 → 有敵人出招時防禦 → 能量滿且周圍有多名敵人放必殺。
class Bot:
	extends RefCounted
	var street
	var t := 0.0
	var guard_t := 0.0
	func get_input(f, dt):
		t += dt
		var out := {}
		var mobs: Array = street.alive_mobs()
		var x: float = f.global_position.x
		if mobs.is_empty():
			if street.state == "advance": out["right"] = true
			return out
		var near = mobs[0]
		for m in mobs:
			if absf(m.global_position.x - x) < absf(near.global_position.x - x): near = m
		var dx: float = near.global_position.x - x
		var close := 0
		var threat := false
		for m in mobs:
			if absf(m.global_position.x - x) < 220: close += 1
			if m.state == "attack" and absf(m.global_position.x - x) < 260 and m.move_t < 0.12: threat = true
			if m.charging and absf(m.global_position.x - x) < 380: threat = true      # 看到蓄力光圈就防
			if m.telegraph_t > 0 and m.telegraph_t < 0.3 and absf(m.global_position.x - x) < 700: threat = true   # M08：看到預警「!」就防
		guard_t -= dt
		if f.state == "attack":
			var w = Feel.CANCEL.get(f.move_name)
			if w != null and f.move_t >= w.x + 0.02:
				out["light"] = true
				if f.move_name == "jab2" and randf() < 0.4: out["up"] = true
			if f.chase_t > 0: out["jump"] = true
			return out
		if f.meter >= f.meter_max() and close >= 2: return {"super": true}
		if threat and randf() < 0.5: guard_t = 0.3
		if guard_t > 0 and f.is_on_floor(): return {"guard": true}
		if not f.is_on_floor():
			if absf(dx) < 140: out["light"] = true
			return out
		if absf(dx) > 95:
			out = {"left": dx < 0, "right": dx > 0}
			if absf(dx) > 260 and (dx > 0) == (f.facing > 0) and randf() < 0.04: out["dash"] = true    # M08：衝刺追上會拉開距離的敵人
		else:
			if (dx > 0) != (f.facing > 0): out = {"left": dx < 0, "right": dx > 0}   # 先轉向
			elif near.state == "guard": out = {"light": true, "up": true}         # M08：防禦中的敵人用上挑破防
			else: out["light"] = true
		return out

var main

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var runs := int(args[0]) if args.size() > 0 else 4
	seed(99)
	var clears := 0
	var problems := []
	for r in runs:
		if main: main.queue_free(); await process_frame
		main = load("res://main.tscn").instantiate()
		main.start_mode = "street"
		root.add_child(main)
		await process_frame
		var st = main.street_ctl
		var bot := Bot.new(); bot.street = st
		main.player.controller = bot
		var frames := 0
		var last_progress := 0
		var last_key := ""
		var outside := 0
		var max_tok := 0
		var min_hp: int = main.player.hp
		while st.state not in ["stage_clear", "game_over"] and frames < 60 * 60 * 6:
			await physics_frame
			frames += 1
			var key := "%d/%d/%d/%d" % [st.section_i, st.wave_i, st.kills, int(main.player.global_position.x / 200)]
			if key != last_key: last_key = key; last_progress = frames
			if frames - last_progress > 60 * 25:
				problems.append("第 %d 次：25 秒沒有進度（%s，state=%s，敵人 %d）" % [r + 1, key, st.state, st.alive_mobs().size()]); break
			max_tok = maxi(max_tok, st.tokens.size())
			min_hp = mini(min_hp, main.player.hp)
			if st.state == "locked":
				var b: Vector2 = st.bounds()
				for m in st.alive_mobs():
					if m.controller.mode != "enter" and (m.position.x < b.x - 10 or m.position.x > b.y + 10): outside += 1
		var res: String = st.state
		if res == "stage_clear": clears += 1
		if outside > 0: problems.append("第 %d 次：敵人在區段外 %d 幀" % [r + 1, outside])
		if max_tok > StreetData.MAX_ATTACKERS: problems.append("第 %d 次：權杖超過上限" % (r + 1))
		print("run %d: %s  時間 %.0f 秒  擊倒 %d  最大連段 %d  最低血量 %d  區段 %d/%d" % [r + 1, res, frames / 60.0, st.kills, st.best_combo, min_hp, st.section_i, st.layout.sections.size()])
	if clears == 0: problems.append("自動玩家一次都沒有過關")
	for p in problems: print("PROBLEM ", p)
	print("==== STREET_BOT clears=%d/%d problems=%d ====" % [clears, runs, problems.size()])
	quit(0 if problems.is_empty() else 1)
