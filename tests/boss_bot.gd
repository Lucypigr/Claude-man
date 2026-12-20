extends SceneTree
## M08 自動玩家在 Boss 測試房挑戰每隻 Boss：godot --headless --fixed-fps 60 --path . -s tests/boss_bot.gd -- [每隻次數]
## 回報平均擊敗時間、玩家受傷量、勝率；檢查無卡死、兩階段都出現、空中連段次數不超過上限、召喚數不超過上限、大招都有預警。

const BOT := preload("res://tests/street_bot.gd")

var main

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var n := int(args[0]) if args.size() > 0 else 3
	var ups := {}                 # 第二個參數 "run"：模擬一局打到 Boss 時常見的強化
	if args.size() > 1 and args[1] == "run": ups = {"power": 2, "vitality": 2, "haste": 1, "focus": 1}
	print("強化：%s" % str(ups))
	seed(808)
	var problems := []
	for id in BossData.BOSSES:
		var wins := 0; var times := []; var dmg := []; var max_jug := 0; var max_min := 0; var p2 := 0
		var perf_max := 0; var perf_sum := 0; var perf_n := 0
		for r in n:
			if main: main.queue_free(); await process_frame
			main = load("res://main.tscn").instantiate()
			root.add_child(main)
			await process_frame
			main.start_room({"kind": "boss", "id": id, "upgrades": ups})
			var st = main.street_ctl
			var bot = BOT.Bot.new(); bot.street = st
			main.player.controller = bot
			var frames := 0; var last_hp := -1; var last_prog := 0; var started := -1
			var hp0: int = main.player.max_hp
			var result := "timeout"
			var boss = null
			while frames < 60 * 180:
				await physics_frame
				frames += 1
				if boss == null and st.boss != null: boss = st.boss; started = frames
				if boss != null and is_instance_valid(boss):
					if boss.hp != last_hp: last_hp = boss.hp; last_prog = frames
					if boss.state == "launched": max_jug = maxi(max_jug, boss.juggle_hits)
					max_min = maxi(max_min, st.boss_minions(boss).size())
					if boss.controller.phase == 2: p2 = maxi(p2, 1)
					if boss.state == "attack" and boss.move_t < 0.02 and boss.controller.inner == null and boss.controller.cfg.moves.has(boss.move_name):
						if float(boss.controller.cfg.moves[boss.move_name].warn) <= 0: problems.append("%s 的 %s 沒有預警" % [id, boss.move_name])
					perf_sum += main.perf_us; perf_n += 1; perf_max = maxi(perf_max, main.perf_us)
				if st.boss_kills > 0: result = "WIN"; break
				if main.player.ko: result = "LOSE"; break
				if boss != null and frames - last_prog > 60 * 30: result = "STALL"; break
			if result == "WIN":
				wins += 1; times.append((frames - started) / 60.0)
			dmg.append(hp0 - main.player.hp)
			if result == "STALL" or result == "timeout": problems.append("%s 第 %d 次：%s（Boss 血 %d）" % [id, r + 1, result, last_hp])
			print("  %s #%d: %s  %.0f 秒  玩家受傷 %d  Boss 剩 %d" % [id, r + 1, result, (frames - maxi(started, 0)) / 60.0, hp0 - main.player.hp, last_hp])
		var cap: int = int(BossData.BOSSES[id].juggle_cap)
		if max_jug > cap + 1: problems.append("%s 空中被連打 %d 下（上限 %d）" % [id, max_jug, cap])
		if max_min > BossData.MINION_CAP: problems.append("%s 召喚數 %d 超過上限" % [id, max_min])
		if wins > 0 and p2 == 0: problems.append("%s 沒有進入第二階段" % id)
		var avg_t := 0.0
		for t in times: avg_t += t
		avg_t = avg_t / maxf(times.size(), 1)
		var avg_d := 0.0
		for d in dmg: avg_d += d
		avg_d /= maxf(dmg.size(), 1)
		print("BOSS %s：勝 %d/%d  平均擊敗 %.1f 秒  平均受傷 %.0f/150  最多空中連段 %d  最多小弟 %d  邏輯平均 %.2f ms 最高 %.2f ms" % [
			id, wins, n, avg_t, avg_d, max_jug, max_min, perf_sum / 1000.0 / maxf(perf_n, 1), perf_max / 1000.0])
	for p in problems: print("PROBLEM ", p)
	print("==== BOSS_BOT problems=%d ====" % problems.size())
	quit(0 if problems.is_empty() else 1)
