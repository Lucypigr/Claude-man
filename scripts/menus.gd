extends CanvasLayer
## 主選單、難度選擇、設定（BGM/音效音量）、暫停選單、比賽結束按鈕。
## 按鈕樣式統一（Kenney Future 字型、深色半透明底、白框圓角），並有選單音效。

var game: Node
var root: Control
var panels := {}
var title_font: Font
var cjk_font: Font
var theme_main: Theme
var pause_btn: Button
var over_box: VBoxContainer
var btn_rematch: Button
var btn_over_menu: Button
var bgm_slider: HSlider
var sfx_slider: HSlider
var bgm_label: Label
var sfx_label: Label
var settings_from := "main"     # 從主選單或暫停選單進入設定
var btn_effects: Button
var btn_fps: Button
var btn_fullscreen: Button
var version_label: Label

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	title_font = load("res://assets/fonts/kenney_future.ttf")
	cjk_font = load("res://assets/ui_font.otf")
	theme_main = _make_theme()
	root = Control.new()
	root.size = Vector2(1280, 720)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = theme_main
	add_child(root)
	_build_main()
	_build_difficulty()
	_build_settings()
	_build_pause()
	_build_over()
	_build_street_over()
	pause_btn = _btn("II", func(): game.pause_game(), Vector2(56, 40), 22)
	pause_btn.position = Vector2(612, 92)
	root.add_child(pause_btn)

func _make_theme() -> Theme:
	var t := Theme.new()
	t.default_font = title_font
	t.default_font_size = 26
	var mk := func(bg: Color, border: Color) -> StyleBoxFlat:
		var s := StyleBoxFlat.new()
		s.bg_color = bg
		s.border_color = border
		s.set_border_width_all(3)
		s.set_corner_radius_all(12)
		s.content_margin_left = 18; s.content_margin_right = 18
		s.content_margin_top = 8; s.content_margin_bottom = 8
		return s
	t.set_stylebox("normal", "Button", mk.call(Color(0.07, 0.06, 0.13, 0.88), Color(1, 1, 1, 0.55)))
	t.set_stylebox("hover", "Button", mk.call(Color(0.16, 0.12, 0.26, 0.95), Color(1, 0.85, 0.35, 0.95)))
	t.set_stylebox("pressed", "Button", mk.call(Color(0.30, 0.22, 0.10, 0.95), Color(1, 0.85, 0.35, 1)))
	t.set_stylebox("focus", "Button", mk.call(Color(0, 0, 0, 0), Color(1, 0.85, 0.35, 0.9)))
	t.set_color("font_color", "Button", Color(1, 1, 1, 0.92))
	t.set_color("font_hover_color", "Button", Color(1, 0.9, 0.5))
	t.set_color("font_color", "Label", Color(1, 1, 1, 0.92))
	return t

func _btn(text: String, cb: Callable, size := Vector2(320, 58), fs := 26, confirm := false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = size
	b.size = size
	b.add_theme_font_size_override("font_size", fs)
	b.mouse_entered.connect(func(): if game: game.sfx("ui_select"))
	b.focus_entered.connect(func(): if game and b.is_visible_in_tree(): game.sfx("ui_select"))
	b.pressed.connect(func():
		if game: game.sfx("ui_confirm" if confirm else "ui_click")
		cb.call())
	return b

func _panel(name: String, title: String, dim := 0.0) -> VBoxContainer:
	var c := Control.new()
	c.size = Vector2(1280, 720)
	c.mouse_filter = Control.MOUSE_FILTER_STOP if dim > 0 else Control.MOUSE_FILTER_IGNORE
	root.add_child(c)
	if dim > 0:
		var bg := ColorRect.new()
		bg.color = Color(0, 0, 0.02, dim)
		bg.size = Vector2(1280, 720)
		c.add_child(bg)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 14)
	v.size = Vector2(1280, 720)
	c.add_child(v)
	if title != "":
		var l := Label.new()
		l.text = title
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 40)
		v.add_child(l)
	panels[name] = c
	c.visible = false
	return v

func _center(v: VBoxContainer, b: Control) -> void:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(b)
	v.add_child(h)

func _build_main() -> void:
	var v := _panel("main", "", 0.25)
	var t := Label.new()
	t.text = "STICKFIGHT"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 104)
	t.add_theme_color_override("font_color", Color(1, 1, 1))
	t.add_theme_color_override("font_shadow_color", Color(0.9, 0.3, 0.25, 0.9))
	t.add_theme_constant_override("shadow_offset_x", 6)
	t.add_theme_constant_override("shadow_offset_y", 6)
	v.add_child(t)
	var sub := Label.new()
	sub.text = "火柴人格鬥"
	sub.add_theme_font_override("font", cjk_font)
	sub.add_theme_font_size_override("font_size", 24)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.modulate = Color(1, 1, 1, 0.7)
	v.add_child(sub)
	var gap := Control.new(); gap.custom_minimum_size = Vector2(0, 20); v.add_child(gap)
	_center(v, _btn("VERSUS", func(): show_panel("difficulty")))
	_center(v, _btn("STREET", func(): game.open_street_menu(), Vector2(320, 58), 26, true))
	_center(v, _btn("TRAINING", func(): game.start_training(), Vector2(320, 58), 26, true))
	_center(v, _btn("SETTINGS", func(): open_settings("main")))
	version_label = Label.new()
	version_label.text = "v" + str(ProjectSettings.get_setting("application/config/version", "dev"))
	version_label.position = Vector2(1160, 684)
	version_label.add_theme_font_size_override("font_size", 18)
	version_label.modulate = Color(1, 1, 1, 0.6)
	panels["main"].add_child(version_label)

func _build_difficulty() -> void:
	var v := _panel("difficulty", "SELECT DIFFICULTY", 0.25)
	_center(v, _btn("EASY", func(): game.start_versus("easy"), Vector2(320, 58), 26, true))
	_center(v, _btn("NORMAL", func(): game.start_versus("normal"), Vector2(320, 58), 26, true))
	_center(v, _btn("HARD", func(): game.start_versus("hard"), Vector2(320, 58), 26, true))
	_center(v, _btn("BACK", func(): game.sfx("ui_back"); show_panel("main")))

func _slider_row(v: VBoxContainer, label: String, val: float, cb: Callable) -> Array:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 18)
	var l := Label.new(); l.text = label; l.custom_minimum_size = Vector2(110, 0)
	var s := HSlider.new()
	s.min_value = 0; s.max_value = 100; s.step = 5; s.value = val * 100
	s.custom_minimum_size = Vector2(360, 40)
	var pct := Label.new(); pct.custom_minimum_size = Vector2(90, 0)
	pct.text = "%d%%" % int(s.value)
	s.value_changed.connect(func(x):
		pct.text = "%d%%" % int(x)
		cb.call(x / 100.0)
		if game: game.sfx("ui_toggle"))
	h.add_child(l); h.add_child(s); h.add_child(pct)
	v.add_child(h)
	return [s, pct]

func _build_settings() -> void:
	var v := _panel("settings", "SETTINGS", 0.55)
	var a := _slider_row(v, "BGM", 0.7, func(x): game.audio.set_bgm_volume(x))
	bgm_slider = a[0]; bgm_label = a[1]
	var b := _slider_row(v, "SFX", 0.8, func(x): game.audio.set_sfx_volume(x))
	sfx_slider = b[0]; sfx_label = b[1]
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 14)
	btn_effects = _btn("EFFECTS: HIGH", func(): game.set_effects_high(not game.audio.effects_high); _sync_video(), Vector2(250, 50), 20)
	btn_fps = _btn("FPS: OFF", func(): game.set_show_fps(not game.audio.show_fps); _sync_video(), Vector2(170, 50), 20)
	btn_fullscreen = _btn("FULLSCREEN", func(): game.toggle_fullscreen(), Vector2(210, 50), 20)
	btn_fullscreen.visible = not OS.has_feature("web_ios")       # iPhone Safari 不支援全螢幕 API
	h.add_child(btn_effects); h.add_child(btn_fps); h.add_child(btn_fullscreen)
	v.add_child(h)
	_center(v, _btn("BACK", func(): game.sfx("ui_back"); show_panel(settings_from if settings_from != "main" else "main")))

func open_settings(from: String) -> void:
	settings_from = from
	bgm_slider.set_value_no_signal(game.audio.bgm_volume * 100)
	sfx_slider.set_value_no_signal(game.audio.sfx_volume * 100)
	bgm_label.text = "%d%%" % int(bgm_slider.value)
	sfx_label.text = "%d%%" % int(sfx_slider.value)
	_sync_video()
	show_panel("settings")

func _sync_video() -> void:
	btn_effects.text = "EFFECTS: " + ("HIGH" if game.audio.effects_high else "LOW")
	btn_fps.text = "FPS: " + ("ON" if game.audio.show_fps else "OFF")

func _build_pause() -> void:
	var v := _panel("pause", "PAUSED", 0.6)
	_center(v, _btn("RESUME", func(): game.resume_game()))
	_center(v, _btn("RESTART", func(): game.restart_current(), Vector2(320, 58), 26, true))
	_center(v, _btn("SETTINGS", func(): open_settings("pause")))
	_center(v, _btn("MAIN MENU", func(): game.go_menu()))

var street_box: VBoxContainer
var btn_street_retry: Button
func _build_street_over() -> void:
	street_box = VBoxContainer.new()
	street_box.add_theme_constant_override("separation", 12)
	street_box.position = Vector2(480, 420)
	btn_street_retry = _btn("RETRY", func(): hide_street_over(); game.start_street(game.stage_id), Vector2(320, 54), 24, true)
	street_box.add_child(btn_street_retry)
	street_box.add_child(_btn("MAIN MENU", func(): hide_street_over(); game.go_menu(), Vector2(320, 54), 24))
	street_box.visible = false
	root.add_child(street_box)

func show_street_over(cleared: bool) -> void:
	btn_street_retry.text = "PLAY AGAIN" if cleared else "RETRY"
	street_box.visible = true
	btn_street_retry.grab_focus()

func hide_street_over() -> void:
	if street_box: street_box.visible = false

func _build_over() -> void:
	over_box = VBoxContainer.new()
	over_box.add_theme_constant_override("separation", 12)
	over_box.position = Vector2(480, 430)
	btn_rematch = _btn("REMATCH", func(): game.restart_match(), Vector2(320, 54), 24, true)
	btn_over_menu = _btn("MAIN MENU", func(): game.go_menu(), Vector2(320, 54), 24)
	over_box.add_child(btn_rematch)
	over_box.add_child(btn_over_menu)
	over_box.visible = false
	root.add_child(over_box)

## 只顯示指定面板（"" = 全部隱藏）。
func show_panel(name: String) -> void:
	for k in panels: panels[k].visible = k == name
	if name != "":
		var first := _first_button(panels[name])
		if first: first.grab_focus()

func current_panel() -> String:
	for k in panels:
		if panels[k].visible: return k
	return ""

func _first_button(n: Node) -> Button:
	for c in n.get_children():
		if c is Button and c.visible: return c
		var r := _first_button(c)
		if r: return r
	return null

func set_in_game(on: bool) -> void:
	pause_btn.visible = on
