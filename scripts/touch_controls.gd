extends Node2D
## 手機觸控按鈕：支援多指同時按（例如邊跑邊攻擊）。
## 直接觸發 InputMap 動作，玩家邏輯不需要知道輸入來自鍵盤或觸控。
## 只在觸控裝置顯示；桌面可在 main.gd 用 force_show 打開測試。

const R := 62.0
var buttons: Array = []     # {action, label, center, r}
var fingers := {}           # 手指 index -> action
var force_show := false
var enabled := true          # 選單/暫停時停用（M04）
var touched_once := false
var is_ready_fn: Callable   # 回傳某動作目前是否可用（必殺能量未滿時為 false）

func _ready() -> void:
	z_index = 50
	visible = force_show or DisplayServer.is_touchscreen_available()
	buttons = [
		{"action": "move_left",  "label": "◀", "center": Vector2(110, 610), "r": R},
		{"action": "move_right", "label": "▶", "center": Vector2(260, 610), "r": R},
		{"action": "light", "label": "拳",  "center": Vector2(1010, 615), "r": R},
		{"action": "heavy", "label": "重",  "center": Vector2(1160, 545), "r": R},
		{"action": "jump",  "label": "跳",  "center": Vector2(1040, 470), "r": R * 0.85},
		{"action": "dash",  "label": "衝",  "center": Vector2(1180, 385), "r": R * 0.75},
		# ---- M02 ----
		{"action": "aim_up", "label": "▲", "center": Vector2(185, 480), "r": R * 0.8},
		{"action": "super",  "label": "必", "center": Vector2(870, 640), "r": R * 0.8},
		# ---- M03 ----
		{"action": "guard",  "label": "防", "center": Vector2(400, 645), "r": R * 0.8},
	]

func _process(_dt: float) -> void:
	visible = enabled and (force_show or touched_once or DisplayServer.is_touchscreen_available())
	if not enabled and not fingers.is_empty():
		for idx in fingers.keys(): _release(fingers[idx], idx)

func _input(e: InputEvent) -> void:
	if not enabled: return
	if e is InputEventScreenTouch or e is InputEventScreenDrag:
		touched_once = true
		var idx: int = e.index
		var pos: Vector2 = get_canvas_transform().affine_inverse() * e.position
		var hit := ""
		if not (e is InputEventScreenTouch and not e.pressed):
			for b in buttons:
				if pos.distance_to(b.center) <= b.r * 1.15:
					hit = b.action
		var old: String = fingers.get(idx, "")
		if old != hit:
			if old != "": _release(old, idx)
			if hit != "":
				fingers[idx] = hit
				press_frame[hit] = Engine.get_physics_frames()
				Input.action_press(hit)
			else:
				fingers.erase(idx)
		queue_redraw()
		if hit != "" or old != "":
			get_viewport().set_input_as_handled()   # 沒按到觸控鍵的點擊留給畫面上的模式按鈕

var press_frame := {}       # 動作 -> 按下時的物理幀

func _release(action: String, idx: int) -> void:
	fingers.erase(idx)
	if fingers.values().has(action): return
	# 很快的點擊：至少保留 2 個物理幀再放開，確保遊戲讀得到這次按下
	while Engine.get_physics_frames() - int(press_frame.get(action, -10)) < 2:
		await get_tree().physics_frame
	if not fingers.values().has(action):
		Input.action_release(action)

var _last_sig := ""
## 只有按鍵狀態或可用狀態改變時才重畫（M05 效能）。
func refresh() -> void:
	var sig := str(fingers.values())
	if is_ready_fn.is_valid(): sig += str(is_ready_fn.call("super"))
	if sig != _last_sig:
		_last_sig = sig
		queue_redraw()

func is_held(action: String) -> bool:
	return fingers.values().has(action)

func _draw() -> void:
	var font: Font = load("res://assets/ui_font.otf")
	for b in buttons:
		var held := is_held(b.action)
		var usable: bool = is_ready_fn.call(b.action) if is_ready_fn.is_valid() else true
		var a := 1.0 if usable else 0.35
		# 與選單按鈕同樣式：深色半透明底、白框；按下或必殺可用時金框
		var ring := Color(1, 0.85, 0.35, 0.95) if (held or (b.action == "super" and usable)) else Color(1, 1, 1, 0.55 * a)
		draw_circle(b.center, b.r, Color(0.07, 0.06, 0.13, (0.75 if held else 0.45) * a))
		if held: draw_circle(b.center, b.r, Color(1, 0.85, 0.35, 0.18))
		draw_arc(b.center, b.r, 0, TAU, 40, ring, 3, true)
		var fs := int(b.r * 0.6)
		var sz := font.get_string_size(b.label, HORIZONTAL_ALIGNMENT_CENTER, -1, fs)
		draw_string(font, b.center + Vector2(-sz.x / 2, fs * 0.35), b.label, HORIZONTAL_ALIGNMENT_CENTER, -1, fs, Color(1, 1, 1, 0.85 * a))
