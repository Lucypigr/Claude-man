extends SceneTree
## M08 截圖：xvfb-run godot --path . -s tests/shots_m08.gd（存到 user://m08_*.png）
var main; var p; var st
func snap(name: String) -> void:
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://m08_%s.png" % name)
func step(n := 1, inp := {}) -> void:
	for i in n:
		if p and is_instance_valid(p): p.test_input = inp
		await physics_frame
	if p and is_instance_valid(p): p.test_input = {}
func room(kind: String, id: String, affix := "") -> void:
	main.start_room({"kind": kind, "id": id, "affix": affix, "upgrades": {}})
	p = main.player; p.scripted = true; st = main.street_ctl
	p.position.x += 160
	await step(4)
func _init() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.run_ui.show_rooms()
	await snap("1_rooms")
	# 新敵人一字排開
	await room("enemy", "guard")
	await step(30)
	for m in st.alive_mobs(): m.queue_free(); st.mobs.erase(m); main.actors.erase(m)
	var x0: float = p.position.x + 140
	var i := 0
	for t in ["guard", "thrower", "fast", "heavy", "grunt", "charger"]:
		var m = st.spawn(t, "right", "explode" if t == "grunt" else "")
		m.position = Vector2(x0 + i * 150, 620); m.controller = null; m.facing = -1
		i += 1
	await step(10)
	st.alive_mobs()[3].telegraph_t = 1.0
	await snap("2_enemies")
	await room("enemy", "thrower")
	for k in 200:
		await step()
		if st.projectiles.size() > 0 and k > 60: break
	await snap("3_bottle")
	for id in ["boss1", "boss2", "boss3"]:
		await room("boss", id)
		p.position.x = float(st.section().x0) + StreetData.LOCK_TRIGGER + 40
		await step(40)
		await snap("4_%s_intro" % id)
		await step(100)
		var b = st.boss
		b.hp = b.max_hp / 2
		await step(20)
		await snap("5_%s_phase2" % id)
	quit()
