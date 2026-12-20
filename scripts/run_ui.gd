class_name RunUI
extends Control
## M07 肉鴿介面：開局（繼續／新局／指定 seed）、三選一強化卡、商店、結算、暫停時的持有強化列表。
## 卡片用 Button（滑鼠、觸控、鍵盤方向鍵+Enter 都能選；1/2/3 鍵直接選），內容由程式繪製。

var game: Node
var menus: CanvasLayer
var font: Font
var cjk: Font
var panels := {}
var card_buttons: Array = []
var card_ids: Array = []
var btn_reroll: Button
var btn_continue: Button
var seed_edit: LineEdit
var shop_label: Label
var shop_btns := {}
var result_title: Label
var result_text: Label
var result_icons: Control
var result_run: RunState
var owned_view: Control
var owned_run: RunState

func setup(g: Node, m: CanvasLayer) -> void:
	game = g
	menus = m
	font = load("res://assets/fonts/kenney_future.ttf")
	cjk = load("res://assets/ui_font.otf")
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = m.theme_main
	_build_setup()
	_build_cards()
	_build_shop()
	_build_result()
	_build_owned()
	_build_rooms()

func _layer(name: String, dim: float) -> Control:
	var c := Control.new()
	c.size = Vector2(1280, 720)
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0.02, dim)
	bg.size = Vector2(1280, 720)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(bg)
	c.visible = false
	add_child(c)
	panels[name] = c
	return c

func _vbox(parent: Control, title: String) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 14)
	v.size = Vector2(1280, 720)
	parent.add_child(v)
	if title != "":
		var l := Label.new()
		l.text = title
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 44)
		v.add_child(l)
	return v

func _cjk_label(text: String, fs: int, col := Color(1, 1, 1, 0.9)) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", cjk)
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

func hide_all() -> void:
	for k in panels: panels[k].visible = false

func any_open() -> bool:
	for k in panels:
		if panels[k].visible: return true
	return false

# ---------------- 開局 ----------------
func _build_setup() -> void:
	var v := _vbox(_layer("setup", 0.55), "STREET RUN")
	v.add_child(_cjk_label("3 條街・每清一區選一個強化・死亡整局重來", 20, Color(1, 1, 1, 0.7)))
	btn_continue = menus._btn("CONTINUE", func(): game.continue_run(), Vector2(360, 58), 26, true)
	menus._center(v, btn_continue)
	menus._center(v, menus._btn("NEW RUN", func(): game.start_run(""), Vector2(360, 58), 26, true))
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 12)
	seed_edit = LineEdit.new()
	seed_edit.placeholder_text = "SEED"
	seed_edit.custom_minimum_size = Vector2(220, 52)
	seed_edit.add_theme_font_size_override("font_size", 24)
	seed_edit.max_length = 18
	seed_edit.text_submitted.connect(func(t): game.start_run(t))
	h.add_child(seed_edit)
	h.add_child(menus._btn("START", func(): game.start_run(seed_edit.text), Vector2(130, 52), 22, true))
	v.add_child(h)
	v.add_child(_cjk_label("輸入相同 seed 會得到相同的街區與強化選項（空白 = 隨機）", 16, Color(1, 1, 1, 0.55)))
	menus._center(v, menus._btn("BACK", func(): game.sfx("ui_back"); hide_all(); menus.show_panel("main"), Vector2(360, 54), 24))

func show_setup() -> void:
	hide_all()
	menus.show_panel("")
	btn_continue.visible = RunState.has_save()
	seed_edit.text = ""
	panels.setup.visible = true
	(btn_continue if btn_continue.visible else menus._first_button(panels.setup)).grab_focus()

# ---------------- 三選一 ----------------
func _build_cards() -> void:
	var c := _layer("cards", 0.62)
	var v := _vbox(c, "")
	var t := _cjk_label("選擇一個強化", 34, Color(1, 0.88, 0.4))
	v.add_child(t)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 28)
	v.add_child(h)
	var empty := StyleBoxEmpty.new()
	for i in 3:
		var b := Button.new()
		b.custom_minimum_size = Vector2(300, 400)
		for s in ["normal", "hover", "pressed", "focus", "disabled"]: b.add_theme_stylebox_override(s, empty)
		b.pressed.connect(func(): if game.run_ctl: game.run_ctl.choose(i))
		b.mouse_entered.connect(func(): b.grab_focus())
		b.focus_entered.connect(func(): b.queue_redraw(); game.sfx("ui_select"))
		b.focus_exited.connect(func(): b.queue_redraw())
		b.draw.connect(func(): _draw_card(b, i))
		h.add_child(b)
		card_buttons.append(b)
	btn_reroll = menus._btn("REROLL", func(): if game.run_ctl: game.run_ctl.reroll(), Vector2(260, 50), 20)
	menus._center(v, btn_reroll)
	v.add_child(_cjk_label("滑鼠／觸控點選・方向鍵＋Enter・或按 1 / 2 / 3", 15, Color(1, 1, 1, 0.5)))

func show_cards(ids: Array, rerolls: int) -> void:
	hide_all()
	card_ids = ids.duplicate()
	for i in card_buttons.size():
		card_buttons[i].visible = i < ids.size()
		card_buttons[i].queue_redraw()
	btn_reroll.text = "REROLL (%d)" % rerolls
	btn_reroll.visible = rerolls > 0
	panels.cards.visible = true
	card_buttons[0].grab_focus()

func hide_cards() -> void:
	panels.cards.visible = false

func _draw_card(b: Button, i: int) -> void:
	if i >= card_ids.size(): return
	var id: String = card_ids[i]
	var u: Dictionary = UpgradeData.UPGRADES[id]
	var rar: Dictionary = UpgradeData.RARITY[u.rarity]
	var col: Color = rar.color
	var sel := b.has_focus() or b.is_hovered()
	var r := Rect2(Vector2.ZERO, b.size)
	if sel: r = r.grow(6)
	b.draw_rect(r, Color(0.07, 0.06, 0.13, 0.97))
	b.draw_rect(r, col, false, 6.0 if sel else 3.0)
	b.draw_rect(Rect2(r.position, Vector2(r.size.x, 34)), Color(col.r, col.g, col.b, 0.25))
	b.draw_string(font, r.position + Vector2(0, 24), rar.label, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 16, col)
	var c := r.position + Vector2(r.size.x / 2, 112)
	b.draw_circle(c, 52, Color(col.r, col.g, col.b, 0.18))
	b.draw_arc(c, 52, 0, TAU, 40, col, 3, true)
	draw_icon(b, str(u.get("icon", "")), c, 34.0, Color.WHITE)
	b.draw_string(cjk, r.position + Vector2(0, 210), str(u.name), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 30, Color.WHITE)
	b.draw_multiline_string(cjk, r.position + Vector2(22, 252), str(u.desc), HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 44, 19, -1, Color(1, 1, 1, 0.85))
	var have: int = game.run.stacks(id) if game.run else 0
	var mx := int(u.get("max", 1))
	var lv := "NEW" if have == 0 else "LV %d > %d" % [have, have + 1]
	b.draw_string(font, r.position + Vector2(0, r.size.y - 44), lv, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 18, Color(1, 0.88, 0.4))
	for k in mx:
		var px := r.position.x + r.size.x / 2 + (k - (mx - 1) / 2.0) * 22.0
		var filled := k < have + 1
		b.draw_circle(Vector2(px, r.end.y - 20), 6, col if filled else Color(1, 1, 1, 0.15))

func _unhandled_input(e: InputEvent) -> void:
	if not panels.cards.visible or not (e is InputEventKey) or not e.pressed or e.echo: return
	var k: int = e.physical_keycode
	if k >= KEY_1 and k <= KEY_3:
		get_viewport().set_input_as_handled()
		if game.run_ctl: game.run_ctl.choose(k - KEY_1)

# ---------------- 商店 ----------------
func _build_shop() -> void:
	var v := _vbox(_layer("shop", 0.7), "SHOP")
	shop_label = _cjk_label("", 24, Color(1, 0.85, 0.3))
	v.add_child(shop_label)
	for item in RunData.SHOP:
		var cfg: Dictionary = RunData.SHOP[item]
		var b: Button = menus._btn("", func(): if game.run_ctl: game.run_ctl.buy(item), Vector2(520, 64), 22)
		b.add_theme_font_override("font", cjk)
		menus._center(v, b)
		shop_btns[item] = b
	menus._center(v, menus._btn("NEXT STREET", func(): if game.run_ctl: game.run_ctl.leave_shop(), Vector2(360, 58), 24, true))

func show_shop(r: RunState) -> void:
	hide_all()
	shop_label.text = "$ %d　　血量 %d / %d　　重抽 %d" % [r.money, game.player.hp, game.player.max_hp, r.rerolls]
	var first: Button = null
	for item in shop_btns:
		var cfg: Dictionary = RunData.SHOP[item]
		var b: Button = shop_btns[item]
		b.text = "%s　$%d" % [cfg.desc, int(cfg.price)]
		b.disabled = r.money < int(cfg.price) or (item == "heal" and game.player.hp >= game.player.max_hp)
		if first == null and not b.disabled: first = b
	panels.shop.visible = true
	(first if first else menus._first_button(panels.shop)).grab_focus()

func hide_shop() -> void:
	panels.shop.visible = false

# ---------------- 結算 ----------------
func _build_result() -> void:
	var v := _vbox(_layer("result", 0.75), "")
	result_title = Label.new()
	result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_title.add_theme_font_size_override("font_size", 72)
	v.add_child(result_title)
	result_text = _cjk_label("", 24)
	v.add_child(result_text)
	result_icons = Control.new()
	result_icons.custom_minimum_size = Vector2(1280, 70)
	result_icons.draw.connect(func(): if result_run: _draw_owned_row(result_icons, result_run, Vector2(640, 35), true))
	v.add_child(result_icons)
	menus._center(v, menus._btn("NEW RUN", func(): game.start_run(""), Vector2(360, 56), 24, true))
	menus._center(v, menus._btn("SAME SEED", func(): if result_run: game.start_run(str(result_run.seed_value)), Vector2(360, 56), 24, true))
	menus._center(v, menus._btn("MAIN MENU", func(): game.go_menu(), Vector2(360, 56), 24))

func show_result(r: RunState) -> void:
	hide_all()
	result_run = r
	result_title.text = "RUN CLEAR" if r.cleared else "GAME OVER"
	result_title.add_theme_color_override("font_color", Color(1, 0.88, 0.35) if r.cleared else Color(1, 0.4, 0.35))
	result_text.text = "到達第 %d / %d 條街　　擊倒 %d　　最高連段 %d\n取得強化 %d 個　　$ %d　　SEED %d" % [
		r.street_i + 1, r.plan.size(), r.kills, r.best_combo, r.pick_order.size(), r.money, r.seed_value]
	result_icons.queue_redraw()
	panels.result.visible = true
	menus._first_button(panels.result).grab_focus()

# ---------------- 暫停：持有強化 ----------------
func _build_owned() -> void:
	owned_view = Control.new()
	owned_view.size = Vector2(1280, 720)
	owned_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	owned_view.visible = false
	owned_view.draw.connect(_draw_owned_list)
	add_child(owned_view)

func show_owned(r: RunState) -> void:
	owned_run = r
	owned_view.visible = r != null
	owned_view.queue_redraw()

func _draw_owned_list() -> void:
	if owned_run == null: return
	var x := 900.0
	var y := 120.0
	owned_view.draw_rect(Rect2(x - 20, y - 40, 380, 560), Color(0.05, 0.04, 0.1, 0.85))
	owned_view.draw_rect(Rect2(x - 20, y - 40, 380, 560), Color(1, 1, 1, 0.3), false, 2)
	owned_view.draw_string(cjk, Vector2(x, y - 8), "持有強化　SEED %d" % owned_run.seed_value, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 0.88, 0.4))
	if owned_run.upgrades.is_empty():
		owned_view.draw_string(cjk, Vector2(x, y + 30), "尚未取得", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 1, 0.6))
	var i := 0
	for id in owned_run.upgrades:
		var u: Dictionary = UpgradeData.UPGRADES[id]
		var cy := y + 30 + i * 46.0
		if cy > y + 490: break
		var col: Color = UpgradeData.RARITY[u.rarity].color
		owned_view.draw_arc(Vector2(x + 16, cy), 17, 0, TAU, 24, col, 2.5, true)
		draw_icon(owned_view, str(u.get("icon", "")), Vector2(x + 16, cy), 11.0, Color.WHITE)
		owned_view.draw_string(cjk, Vector2(x + 44, cy - 2), "%s  Lv%d" % [u.name, owned_run.upgrades[id]], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
		owned_view.draw_string(cjk, Vector2(x + 44, cy + 18), str(u.desc), HORIZONTAL_ALIGNMENT_LEFT, 300, 13, Color(1, 1, 1, 0.6))
		i += 1

func _draw_owned_row(ci: CanvasItem, r: RunState, center: Vector2, show_lv: bool) -> void:
	var ids := r.upgrades.keys()
	var x0 := center.x - ids.size() * 28.0
	for i in ids.size():
		var u: Dictionary = UpgradeData.UPGRADES[ids[i]]
		var c := Vector2(x0 + i * 56.0 + 28.0, center.y)
		ci.draw_arc(c, 22, 0, TAU, 28, UpgradeData.RARITY[u.rarity].color, 3, true)
		draw_icon(ci, str(u.get("icon", "")), c, 14.0, Color.WHITE)
		if show_lv and int(r.upgrades[ids[i]]) > 1:
			ci.draw_string(font, c + Vector2(12, 26), "x%d" % r.upgrades[ids[i]], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)

# ---------------- M08 訓練場：測試房 ----------------
var room_enemy := "guard"
var room_affix := ""
var room_ups := {}
var enemy_btns := {}
var affix_btn: Button
var up_btns := {}

func _small(text: String, cb: Callable, w := 200.0, fs := 18) -> Button:
	var b: Button = menus._btn(text, cb, Vector2(w, 42), fs)
	b.add_theme_font_override("font", cjk)
	return b

func _row(v: VBoxContainer, label: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 10)
	if label != "":
		var l := _cjk_label(label, 18, Color(1, 0.88, 0.4))
		l.custom_minimum_size = Vector2(150, 0)
		h.add_child(l)
	v.add_child(h)
	return h

func _build_rooms() -> void:
	var v := _vbox(_layer("rooms", 0.7), "TRAINING")
	v.add_theme_constant_override("separation", 10)
	var h0 := _row(v, "")
	h0.add_child(menus._btn("DUMMY", func(): hide_all(); game.start_training(), Vector2(260, 48), 22, true))
	h0.add_child(_small("木樁訓練場（除錯面板 F4）", func(): hide_all(); game.start_training(), 300))
	var hb := _row(v, "BOSS ROOM")
	for id in BossData.BOSSES:
		hb.add_child(_small(str(BossData.BOSSES[id].name), func(): _start_room("boss", id), 180))
	var he := _row(v, "ENEMY ROOM")
	for id in StreetData.ENEMIES:
		var b := _small(str(StreetData.ENEMIES[id].name), func(): room_enemy = id; _sync_rooms(), 128, 16)
		enemy_btns[id] = b
		he.add_child(b)
	var ha := _row(v, "")
	affix_btn = _small("", func(): _cycle_affix(), 260)
	ha.add_child(affix_btn)
	ha.add_child(_small("開始（2 名）", func(): _start_room("enemy", room_enemy), 200))
	v.add_child(_cjk_label("給予強化（點一下 +1 層，滿了歸零）", 16, Color(1, 1, 1, 0.6)))
	var g := GridContainer.new()
	g.columns = 5
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 6)
	var gc := CenterContainer.new()
	gc.add_child(g)
	v.add_child(gc)
	for id in UpgradeData.UPGRADES:
		var b := _small("", func(): room_ups[id] = (int(room_ups.get(id, 0)) + 1) % (int(UpgradeData.UPGRADES[id].max) + 1); _sync_rooms(), 200, 15)
		b.custom_minimum_size = Vector2(200, 36); b.size = b.custom_minimum_size
		up_btns[id] = b
		g.add_child(b)
	menus._center(v, menus._btn("BACK", func(): game.sfx("ui_back"); hide_all(); menus.show_panel("main"), Vector2(260, 46), 22))
	_sync_rooms()

func _cycle_affix() -> void:
	var keys: Array = [""] + EliteData.AFFIXES.keys()
	room_affix = keys[(keys.find(room_affix) + 1) % keys.size()]
	_sync_rooms()

func _sync_rooms() -> void:
	for id in enemy_btns:
		enemy_btns[id].modulate = Color(1, 0.9, 0.4) if id == room_enemy else Color(1, 1, 1, 0.75)
	affix_btn.text = "菁英：" + ("無" if room_affix == "" else str(EliteData.AFFIXES[room_affix].name))
	for id in up_btns:
		var n := int(room_ups.get(id, 0))
		up_btns[id].text = "%s  %d/%d" % [UpgradeData.UPGRADES[id].name, n, UpgradeData.UPGRADES[id].max]
		up_btns[id].modulate = Color(1, 0.9, 0.4) if n > 0 else Color(1, 1, 1, 0.75)

func _start_room(kind: String, id: String) -> void:
	hide_all()
	game.start_room({"kind": kind, "id": id, "affix": room_affix if kind == "enemy" else "", "upgrades": room_ups.duplicate()})

func show_rooms() -> void:
	hide_all()
	menus.show_panel("")
	panels.rooms.visible = true
	menus._first_button(panels.rooms).grab_focus()

# ---------------- 圖示 ----------------
## 程式繪製的強化圖示。s = 大小（半徑）。未知名稱畫菱形，所以新增資料不需要改程式。
static func draw_icon(ci: CanvasItem, icon: String, c: Vector2, s: float, col: Color) -> void:
	var w := maxf(2.0, s * 0.16)
	match icon:
		"fist":
			ci.draw_rect(Rect2(c + Vector2(-s * 0.6, -s * 0.5), Vector2(s * 1.1, s * 0.9)), col)
			for k in 3: ci.draw_line(c + Vector2(-s * 0.6 + k * s * 0.37, -s * 0.5), c + Vector2(-s * 0.6 + k * s * 0.37, -s * 0.1), Color(0, 0, 0, 0.6), w * 0.6)
			ci.draw_rect(Rect2(c + Vector2(-s * 0.35, s * 0.4), Vector2(s * 0.7, s * 0.5)), col)
		"bolt":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(s * 0.2, -s), c + Vector2(-s * 0.5, s * 0.1), c + Vector2(0, s * 0.1), c + Vector2(-s * 0.2, s), c + Vector2(s * 0.5, -s * 0.15), c + Vector2(0, -s * 0.15)]), col)
		"heart":
			ci.draw_circle(c + Vector2(-s * 0.35, -s * 0.2), s * 0.42, col)
			ci.draw_circle(c + Vector2(s * 0.35, -s * 0.2), s * 0.42, col)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.76, -s * 0.05), c + Vector2(s * 0.76, -s * 0.05), c + Vector2(0, s * 0.85)]), col)
		"boot":
			ci.draw_rect(Rect2(c + Vector2(-s * 0.4, -s * 0.8), Vector2(s * 0.5, s * 1.2)), col)
			ci.draw_rect(Rect2(c + Vector2(-s * 0.4, s * 0.3), Vector2(s * 1.1, s * 0.45)), col)
			for k in 3: ci.draw_line(c + Vector2(-s * 1.0, -s * 0.5 + k * s * 0.35), c + Vector2(-s * 0.6, -s * 0.5 + k * s * 0.35), col, w * 0.7)
		"star":
			var pts := PackedVector2Array()
			for k in 10:
				var rr := s if k % 2 == 0 else s * 0.45
				pts.append(c + Vector2.from_angle(-PI / 2 + k * PI / 5) * rr)
			ci.draw_colored_polygon(pts, col)
		"wave":
			for k in 3:
				var o := Vector2(-s * 0.6 + k * s * 0.5, 0)
				ci.draw_arc(c + o, s * (0.5 + k * 0.2), -PI / 2.2, PI / 2.2, 12, col, w, true)
			ci.draw_line(c + Vector2(-s, s * 0.8), c + Vector2(s, s * 0.8), col, w)
		"burst":
			for k in 8:
				var a := k * PI / 4
				ci.draw_line(c + Vector2.from_angle(a) * s * 0.35, c + Vector2.from_angle(a) * s, col, w)
			ci.draw_circle(c, s * 0.3, col)
		"ghost":
			for k in 3:
				var cc := col; cc.a *= 0.35 + k * 0.3
				ci.draw_line(c + Vector2(-s + k * s * 0.5, s * 0.8), c + Vector2(-s * 0.2 + k * s * 0.5, -s * 0.8), cc, w * 1.4)
		"quake":
			ci.draw_line(c + Vector2(-s, s * 0.5), c + Vector2(s, s * 0.5), col, w)
			ci.draw_polyline(PackedVector2Array([c + Vector2(-s * 0.2, -s), c + Vector2(s * 0.15, -s * 0.3), c + Vector2(-s * 0.15, 0), c + Vector2(s * 0.1, s * 0.5)]), col, w)
			ci.draw_arc(c + Vector2(-s * 0.6, s * 0.5), s * 0.35, PI, TAU, 8, col, w * 0.7)
			ci.draw_arc(c + Vector2(s * 0.6, s * 0.5), s * 0.35, PI, TAU, 8, col, w * 0.7)
		"drain":
			ci.draw_circle(c + Vector2(0, s * 0.25), s * 0.55, col)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.48, s * 0.05), c + Vector2(s * 0.48, s * 0.05), c + Vector2(0, -s)]), col)
		"chain":
			for k in 3:
				ci.draw_arc(c + Vector2(-s * 0.6 + k * s * 0.6, 0), s * 0.38, 0, TAU, 14, col, w)
		"shield":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.8, -s * 0.8), c + Vector2(s * 0.8, -s * 0.8), c + Vector2(s * 0.7, s * 0.1), c + Vector2(0, s), c + Vector2(-s * 0.7, s * 0.1)]), col)
		"flame":
			ci.draw_circle(c + Vector2(0, s * 0.3), s * 0.6, col)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.58, s * 0.15), c + Vector2(s * 0.58, s * 0.15), c + Vector2(s * 0.1, -s), c + Vector2(-s * 0.15, -s * 0.4)]), col)
		"skull":
			ci.draw_circle(c + Vector2(0, -s * 0.15), s * 0.7, col)
			ci.draw_rect(Rect2(c + Vector2(-s * 0.4, s * 0.3), Vector2(s * 0.8, s * 0.55)), col)
			ci.draw_circle(c + Vector2(-s * 0.28, -s * 0.15), s * 0.18, Color(0, 0, 0, 0.8))
			ci.draw_circle(c + Vector2(s * 0.28, -s * 0.15), s * 0.18, Color(0, 0, 0, 0.8))
		"fang":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.8, -s * 0.6), c + Vector2(-s * 0.1, -s * 0.6), c + Vector2(-s * 0.45, s * 0.9)]), col)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(s * 0.1, -s * 0.6), c + Vector2(s * 0.8, -s * 0.6), c + Vector2(s * 0.45, s * 0.9)]), col)
		_:
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s), c + Vector2(s * 0.7, 0), c + Vector2(0, s), c + Vector2(-s * 0.7, 0)]), col)
