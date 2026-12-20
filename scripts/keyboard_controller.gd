extends RefCounted
## 玩家控制來源：鍵盤與觸控（觸控按鈕直接觸發 InputMap 動作）。
## 角色本身（fighter.gd）只吃 get_input() 回傳的字典，不知道輸入來自玩家、AI 或測試。

var _prev := {}

## 自己比對上一幀判斷「剛按下」：觸控在兩幀之間按下時，is_action_just_pressed 可能漏掉。
func _edge(action: String) -> bool:
	var now := Input.is_action_pressed(action)
	var was: bool = _prev.get(action, false)
	_prev[action] = now
	return now and not was

func get_input(_f: Node, _dt: float) -> Dictionary:
	return {
		"left": Input.is_action_pressed("move_left"), "right": Input.is_action_pressed("move_right"),
		"jump": _edge("jump"), "dash": _edge("dash"),
		"light": _edge("light"), "heavy": _edge("heavy"),
		"heavy_held": Input.is_action_pressed("heavy"),
		"upjump": _edge("up_jump"), "up": Input.is_action_pressed("aim_up"),
		"super": _edge("super"), "guard": Input.is_action_pressed("guard"),
	}
