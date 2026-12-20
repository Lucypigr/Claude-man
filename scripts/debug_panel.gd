extends CanvasLayer
## 訓練場除錯面板（F4 或畫面上方 DEV 鍵）：招式影格數據、即時連段數與傷害、輸入紀錄；
## 即時調整打擊停頓、震動、擊退、重力、滯空等手感參數（Tune），SAVE 存回 user://tuning.cfg。

const LABELS := {"hitstop_mul": "HITSTOP x", "shake_mul": "SHAKE x", "kb_mul": "KNOCKBACK x", "gravity": "GRAVITY",
	"hang_time": "HANG TIME", "hang_gravity": "HANG GRAV", "fall_mul": "FALL x"}
var game: Node
var panel: Panel
var info: Label
var sliders := {}
var values := {}
var dev_btn: Button
var available := false
var status := ""

func _ready() -> void:
	layer = 8
	process_mode = Node.PROCESS_MODE_ALWAYS
	var cjk: Font = load("res://assets/ui_font.otf")
	var en: Font = load("res://assets/fonts/kenney_future.ttf")
	dev_btn = Button.new()
	dev_btn.text = "DEV"
	dev_btn.position = Vector2(676, 92)
	dev_btn.size = Vector2(70, 40)
	dev_btn.focus_mode = Control.FOCUS_NONE
	dev_btn.add_theme_font_override("font", en)
	dev_btn.add_theme_font_size_override("font_size", 18)
	dev_btn.pressed.connect(toggle)
	add_child(dev_btn)
	panel = Panel.new()
	panel.position = Vector2(16, 140)
	panel.size = Vector2(420, 470)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.03, 0.07, 0.86)
	sb.border_color = Color(1, 1, 1, 0.35)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	panel.add_theme_stylebox_override("panel", sb)
	add_child(panel)
	info = Label.new()
	info.position = Vector2(12, 8)
	info.size = Vector2(396, 200)
	info.add_theme_font_override("font", cjk)
	info.add_theme_font_size_override("font_size", 15)
	panel.add_child(info)
	var y := 214.0
	for k in Tune.KEYS:
		var l := Label.new()
		l.text = LABELS[k]
		l.position = Vector2(12, y)
		l.add_theme_font_override("font", en)
		l.add_theme_font_size_override("font_size", 13)
		panel.add_child(l)
		var s := HSlider.new()
		var rg: Array = Tune.RANGES[k]
		s.min_value = rg[0]; s.max_value = rg[1]; s.step = rg[2]
		s.position = Vector2(140, y)
		s.size = Vector2(190, 20)
		s.focus_mode = Control.FOCUS_NONE        # 不搶鍵盤焦點，邊調邊打
		s.value_changed.connect(func(v): Tune.set_value(k, v); _show_values())
		panel.add_child(s)
		var vl := Label.new()
		vl.position = Vector2(338, y)
		vl.add_theme_font_size_override("font_size", 13)
		panel.add_child(vl)
		sliders[k] = s; values[k] = vl
		y += 28.0
	var save := _small_btn("SAVE", Vector2(12, y + 6), func():
		status = "已存檔 %s" % Tune.PATH if Tune.save() == OK else "存檔失敗"
		game.sfx("ui_confirm"))
	var reset := _small_btn("RESET", Vector2(132, y + 6), func():
		Tune.reset(); sync(); status = "已還原預設"; game.sfx("ui_back"))
	panel.add_child(save); panel.add_child(reset)
	panel.visible = false
	dev_btn.visible = false

func _small_btn(t: String, pos: Vector2, cb: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.position = pos
	b.size = Vector2(110, 34)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	return b

func set_available(on: bool) -> void:
	available = on
	dev_btn.visible = on
	if not on: panel.visible = false

func toggle() -> void:
	if not available: return
	panel.visible = not panel.visible
	if panel.visible: sync()

func is_open() -> bool:
	return panel.visible

## 把滑桿同步成目前的 Tune 值。
func sync() -> void:
	for k in sliders: sliders[k].set_value_no_signal(Tune.get_value(k))
	_show_values()

func _show_values() -> void:
	for k in values: values[k].text = "%.2f" % Tune.get_value(k) if Tune.get_value(k) < 50 else "%d" % int(Tune.get_value(k))

func _process(_dt: float) -> void:
	if not panel.visible or game.player == null: return
	var p = game.player
	var d = game.dummy
	var txt := ""
	if p.state == "attack" and not p.move.is_empty():
		var m: Dictionary = p.move
		var h0: Dictionary = m.hits[0]
		var hl: Dictionary = m.hits[m.hits.size() - 1]
		txt += "招式 %s  第 %d / %d 影格\n" % [p.move_name, int(p.move_t * 60) + 1, int(round(float(m.end) * 60))]
		txt += "出招 %d  有效 %d  收招 %d\n" % [int(round(h0.active.x * 60)) + 1, int(round((hl.active.y - h0.active.x) * 60)) + 1, int(round((float(m.end) - hl.active.y) * 60))]
	else:
		txt += "狀態 %s\n\n" % p.state
	if d != null:
		txt += "連段 %d 下  傷害 %d（最高 %d）\n" % [d.combo_hits if d.state != "idle" else 0, d.combo_damage, d.max_combo_damage]
	txt += "輸入紀錄：\n"
	var now: int = Engine.get_physics_frames()
	var lines := []
	for e in p.input_log.slice(maxi(0, p.input_log.size() - 6)):
		lines.append("  %4d 影格前  %s" % [now - int(e.f), e.keys])
	txt += "\n".join(lines)
	if status != "": txt += "\n" + status
	info.text = txt
