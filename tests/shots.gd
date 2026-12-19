extends SceneTree
## 截圖：連擊中（第二拳出招）、命中瞬間（迴旋踢停頓）、蓄力飛踢、F1 判定框。
var main; var p; var d
func snap(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://%s.png" % name)
func step(n := 1, inp := {}) -> void:
	for i in n:
		p.test_input = inp
		await physics_frame
	p.test_input = {}
func _init() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	p = main.player; d = main.dummy; p.scripted = true
	p.position.x = d.position.x - 95
	await step(30)
	await step(1, {"light": true})
	await step(12)
	await step(1, {"light": true})
	for i in 30:
		await step()
		if p.move_name == "jab2" and p.move_t >= 0.09: break
	await snap("1_combo_jab2")
	await step(6)
	await step(1, {"light": true})
	for i in 40:
		await step()
		if p.move_name == "spin" and main.hitstop > 0: break
	await snap("2_hit_spin")
	for i in 400:
		await step()
		if d.state == "idle": break
	main.debug = true
	p.position.x = d.position.x - 240
	await step(10)
	await step(1, {"heavy": true})
	await step(20, {"heavy_held": true})
	for i in 30:
		await step()
		if main.hitstop > 0: break
	await snap("3_heavy_hit_debug")
	await step(10)
	await snap("4_launch")
	quit()
