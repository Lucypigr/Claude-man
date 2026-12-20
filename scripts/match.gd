extends Node2D
## 1v1 對戰流程：回合開場、計時、KO/TIME 判定、慢動作收尾、三戰兩勝、重新開始。並繪製對戰 HUD。

var game: Node
var f1: Node2D      # 玩家（左）
var f2: Node2D      # 對手（右）
var state := "intro"          # intro, fight, end, over
var state_t := 0.0
var round_no := 1
var wins := [0, 0]
var time_left := Feel.ROUND_TIME
var banner := ""
var sub := ""
var slowmo_t := 0.0
var results: Array = []       # 每回合結果 {"winner": 0/1/-1, "reason": "KO"/"TIME"/"DOUBLE KO"/"DRAW"}
var match_winner := -2        # -2 進行中、-1 平手、0 玩家、1 對手

func setup(a: Node2D, b: Node2D) -> void:
	f1 = a; f2 = b
	restart()

func restart() -> void:
	wins = [0, 0]
	round_no = 1
	results = []
	match_winner = -2
	f1.meter = 0.0; f2.meter = 0.0
	_start_round()

func _start_round() -> void:
	f1.reset_for_round(380, 1)
	f2.reset_for_round(900, -1)
	time_left = Feel.ROUND_TIME
	state = "intro"; state_t = 0.0
	slowmo_t = 0.0
	_set_input(false)

func _set_input(on: bool) -> void:
	f1.input_enabled = on; f2.input_enabled = on

## 由 main 每個物理幀以實際時間呼叫。
func tick(dt: float) -> void:
	state_t += dt
	slowmo_t -= dt
	match state:
		"intro":
			banner = "ROUND %d" % round_no if state_t < Feel.ROUND_INTRO_TIME - 0.45 else "FIGHT!"
			sub = ""
			if state_t >= Feel.ROUND_INTRO_TIME:
				state = "fight"; state_t = 0.0; banner = ""
				_set_input(true)
		"fight":
			if game.hitstop <= 0: time_left = maxf(0.0, time_left - dt * game.time_scale)
			var ko1: bool = f1.hp <= 0
			var ko2: bool = f2.hp <= 0
			if ko1 or ko2:
				if ko1 and ko2: _end_round(-1, "DOUBLE KO")
				else: _end_round(0 if ko2 else 1, "KO")
			elif time_left <= 0:
				if f1.hp == f2.hp: _end_round(-1, "DRAW")
				else: _end_round(0 if f1.hp > f2.hp else 1, "TIME")
		"end":
			if state_t >= Feel.ROUND_END_TIME:
				if wins[0] >= Feel.ROUNDS_TO_WIN or wins[1] >= Feel.ROUNDS_TO_WIN:
					state = "over"; state_t = 0.0
					if wins[0] == wins[1]: match_winner = -1
					else: match_winner = 0 if wins[0] > wins[1] else 1
					banner = ["你贏了！", "你輸了…"][match_winner] if match_winner >= 0 else "平手"
					sub = "按 R 或「重新開始」再戰"
				else:
					round_no += 1
					_start_round()
	queue_redraw()

func _end_round(winner: int, reason: String) -> void:
	state = "end"; state_t = 0.0
	_set_input(false)
	if winner == -1:
		wins[0] += 1; wins[1] += 1     # 平手雙方各得 1 勝
	else:
		wins[winner] += 1
	results.append({"winner": winner, "reason": reason})
	banner = {"KO": "K.O.", "DOUBLE KO": "DOUBLE K.O.", "TIME": "TIME", "DRAW": "DRAW"}[reason]
	sub = ("平手" if winner == -1 else ["玩家勝", "對手勝"][winner])
	if reason in ["KO", "DOUBLE KO"]:
		slowmo_t = Feel.KO_SLOWMO_TIME
		game.add_shake(10.0)

func slowmo() -> float:
	return Feel.KO_SLOWMO if slowmo_t > 0 else 1.0

# ---------------- HUD ----------------
func _bar(pos: Vector2, w: float, h: float, ratio: float, col: Color, right: bool) -> void:
	draw_rect(Rect2(pos, Vector2(w, h)), Color(0.12, 0.05, 0.05, 0.9))
	var fw := w * clampf(ratio, 0, 1)
	draw_rect(Rect2(Vector2(pos.x + (w - fw if right else 0.0), pos.y), Vector2(fw, h)), col)
	draw_rect(Rect2(pos, Vector2(w, h)), Color(1, 1, 1, 0.8), false, 2)

func _draw() -> void:
	if f1 == null: return
	var font: Font = load("res://assets/ui_font.otf")
	var W := 470.0
	_bar(Vector2(40, 18), W, 24, float(f1.hp) / f1.max_hp, Color(0.95, 0.95, 1.0), false)
	_bar(Vector2(1280 - 40 - W, 18), W, 24, float(f2.hp) / f2.max_hp, Color(1.0, 0.4, 0.35), true)
	for i in 2:
		var fr: Node2D = [f1, f2][i]
		var r: float = fr.meter / Feel.METER_MAX
		var c := Color(1, 0.85, 0.25) if r >= 1.0 else Color(0.35, 0.75, 1.0)
		if r >= 1.0: c = c.lerp(Color.WHITE, 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.012))
		_bar(Vector2(40 if i == 0 else 1280 - 40 - 260, 48), 260, 10, r, c, i == 1)
		for k in Feel.ROUNDS_TO_WIN:
			var cx := (530.0 - 18 - k * 22) if i == 0 else (750.0 + 18 + k * 22)
			draw_circle(Vector2(cx, 64), 7, Color(1, 0.85, 0.3) if wins[i] > k else Color(1, 1, 1, 0.2))
	draw_string(font, Vector2(40, 82), "玩家", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1, 0.8))
	draw_string(font, Vector2(1240 - 200, 82), "對手（" + {"easy": "簡單", "normal": "普通", "hard": "困難"}.get(game.difficulty, "") + "）", HORIZONTAL_ALIGNMENT_RIGHT, 200, 16, Color(1, 0.6, 0.55, 0.9))
	var t := str(int(ceil(time_left)))
	draw_string(font, Vector2(590, 50), t, HORIZONTAL_ALIGNMENT_CENTER, 100, 38, Color(1, 0.3, 0.3) if time_left <= 10 else Color.WHITE)
	if banner != "":
		var fs := 84 if state != "over" else 72
		draw_string(font, Vector2(0, 330) + Vector2(2, 3), banner, HORIZONTAL_ALIGNMENT_CENTER, 1280, fs, Color(0, 0, 0, 0.6))
		draw_string(font, Vector2(0, 330), banner, HORIZONTAL_ALIGNMENT_CENTER, 1280, fs, Color(1, 0.9, 0.4))
	if sub != "":
		draw_string(font, Vector2(0, 385), sub, HORIZONTAL_ALIGNMENT_CENTER, 1280, 28, Color.WHITE)
