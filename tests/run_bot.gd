extends SceneTree
## M07 自動玩家跑肉鴿多局（隨機 seed）：godot --headless --fixed-fps 60 --path . -s tests/run_bot.gd -- [局數]
## 自動選卡（隨機）、商店有錢就回血、等過場；檢查每局都以「通關結算」或「死亡結算」結束，
## 沒有卡死（長時間沒有進度）、沒有腳本錯誤，結束後存檔已清除。

const BOT := preload("res://tests/street_bot.gd")

var main

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var runs := int(args[0]) if args.size() > 0 else 4
	seed(2026)
	var problems := []
	var clears := 0; var deaths := 0
	for r in runs:
		RunState.clear_save()
		if main: main.queue_free(); await process_frame
		main = load("res://main.tscn").instantiate()
		root.add_child(main)
		await process_frame
		main.start_run(str(randi() % 1000000))
		var run: RunState = main.run
		var frames := 0
		var last_key := ""
		var last_progress := 0
		var bot = BOT.Bot.new()
		bot.street = main.street_ctl
		main.player.controller = bot
		var picks := 0
		while frames < 60 * 60 * 25:
			await physics_frame
			frames += 1
			if main.run_ui.panels.result.visible: break
			if main.run_ui.panels.cards.visible and frames % 20 == 0:
				var n: int = run.pending_offer.size()
				main.run_ui.card_buttons[randi() % n].pressed.emit(); picks += 1
			elif main.run_ui.panels.shop.visible and frames % 20 == 0:
				if not main.run_ctl.buy("heal"): main.run_ctl.leave_shop()
			var bh: int = main.street_ctl.boss.hp if main.street_ctl.boss != null and is_instance_valid(main.street_ctl.boss) else -1
			var ehp := 0
			for m in main.street_ctl.alive_mobs(): ehp += m.hp
			var key := "%d/%d/%d/%d/%d/%d" % [run.street_i, main.street_ctl.section_i, main.street_ctl.wave_i, run.kills, bh, ehp]
			if key != last_key: last_key = key; last_progress = frames
			if frames - last_progress > 60 * 30:
				problems.append("第 %d 局：30 秒沒有進度（%s，phase=%s，street=%s，敵人 %s）" % [r + 1, key, run.phase, main.street_ctl.state, str(main.street_ctl.alive_mobs().map(func(m): return "%s%s%s(%d) %s/%s x%.0f y%.0f v%s floor%s inp%s inv%.1f" % [m.get_meta("mob_type", "?"), "*" if m.has_meta("elite") else "", m.get_meta("affix", ""), m.hp, m.controller.get("mode") if m.controller else "-", m.state, m.position.x, m.position.y, str(m.velocity), m.is_on_floor(), m.input_enabled, m.invuln_t]) + ["player x%.0f %s" % [main.player.position.x, main.player.state]])]); break
		var res := "timeout"
		if main.run_ui.panels.result.visible: res = "CLEAR" if run.cleared else "DEATH"
		if res == "CLEAR": clears += 1
		elif res == "DEATH": deaths += 1
		else:
			var b = main.street_ctl.boss
			problems.append("第 %d 局沒有結算（%s，區段 %d，%s，敵人 %d，玩家血 %d）" % [r + 1, run.phase, main.street_ctl.section_i, ("Boss 血 %d/%d 階段 %d" % [b.hp, b.max_hp, b.controller.phase]) if b else "無 Boss", main.street_ctl.alive_mobs().size(), main.player.hp])
		if res != "timeout" and RunState.has_save(): problems.append("第 %d 局結束後存檔沒有清除" % (r + 1))
		var where := "Boss 戰" if main.street_ctl.boss != null else "區段 %d" % (main.street_ctl.section_i + 1)
		print("run %d seed %d: %s（%s）  %.0f 秒  街 %d/%d  擊倒 %d  最高連段 %d  強化 %d  $%d  %s" % [r + 1, run.seed_value, res, where if res == "DEATH" else "-", frames / 60.0,
			run.street_i + 1, run.plan.size(), run.kills, run.best_combo, run.pick_order.size(), run.money, ",".join(run.pick_order)])
	for p in problems: print("PROBLEM ", p)
	print("==== RUN_BOT clears=%d deaths=%d runs=%d problems=%d ====" % [clears, deaths, runs, problems.size()])
	RunState.clear_save()
	quit(0 if problems.is_empty() else 1)
