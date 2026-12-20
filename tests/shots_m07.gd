extends SceneTree
## M07 截圖：xvfb-run godot --path . -s tests/shots_m07.gd（存到 user://m07_*.png）
## 肉鴿選單、強化卡、招式強化特效、暫停持有列表、商店、過場、結算。
var main; var p
func snap(name: String) -> void:
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://m07_%s.png" % name)
func step(n := 1, inp := {}) -> void:
	for i in n:
		p.test_input = inp
		await physics_frame
	p.test_input = {}
func _init() -> void:
	RunState.clear_save()
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.open_street_menu()
	await snap("1_setup")
	main.start_run("2026")
	p = main.player; p.scripted = true
	var r: RunState = main.run
	for id in ["power", "spin_wave", "vampire", "glass", "berserk"]: r.take(id)
	main.run_ctl.apply_stats()
	r.money = 64
	r.pending_offer = []
	main.run_ctl._open_pick()
	await snap("2_cards")
	main.run_ui.card_buttons[1].grab_focus()
	main.run_ctl.choose(0)
	var st = main.street_ctl
	p.position.x = float(st.section().x0) + StreetData.LOCK_TRIGGER + 40
	await step(90)
	for m in st.alive_mobs(): m.position.x = p.position.x + 380
	p.facing = 1
	p.start_move("spin")
	await step(16)
	await snap("3_spin_wave")
	main.pause_game()
	await snap("4_pause_owned")
	main.resume_game()
	r.section_i = r.sections_in_street(); r.phase = "shop"
	main.hold(true); main.run_ui.show_shop(r)
	await snap("5_shop")
	main.run_ctl.leave_shop()
	await create_timer(1.0).timeout
	await snap("6_transition")
	main.run_ctl.finish(true)
	await snap("7_result")
	RunState.clear_save()
	quit()
