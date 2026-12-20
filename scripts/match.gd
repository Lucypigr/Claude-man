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
# ---- M04：HUD 演出 ----
var banner_t := 0.0           # 標語出現後經過的時間（彈出動畫）
var trail_hp := [0.0, 0.0]    # 血條白色殘條（延遲扣血）
var trail_wait := [0.0, 0.0]
var _last_banner := ""
var hud_font: Font
var cjk_font: Font

func setup(a: Node2D, b: Node2D) -> void:
	f1 = a; f2 = b
	hud_font = load("res://assets/fonts/kenney_future.ttf")
	cjk_font = load("res://assets/ui_font.otf")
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
	trail_hp = [float(f1.hp), float(f2.hp)]
	state = "intro"; state_t = 0.0
	slowmo_t = 0.0
	_set_input(false)

func _set_input(on: bool) -> void:
	f1.input_enabled = on; f2.input_enabled = on

## 由 main 每個物理幀以實際時間呼叫。
func tick(dt: float) -> void:
	state_t += dt
	slowmo_t -= dt
	_update_trails(dt)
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
					banner = ["YOU WIN", "YOU LOSE"][match_winner] if match_winner >= 0 else "DRAW GAME"
					sub = ""
					game.sfx("ui_confirm" if match_winner == 0 else "ui_back")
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
	sub = ("DRAW" if winner == -1 else ["PLAYER WINS", "CPU WINS"][winner])
	if reason in ["KO", "DOUBLE KO"]:
		slowmo_t = Feel.KO_SLOWMO_TIME
		game.add_shake(10.0)
		game.flash_white(0.9)
		game.sfx("ko")
	else:
		game.sfx("ui_open")

func slowmo() -> float:
	return Feel.KO_SLOWMO if slowmo_t > 0 else 1.0

# ---------------- HUD ----------------
func _update_trails(dt: float) -> void:
	if banner != _last_banner:
		_last_banner = banner
		banner_t = 0.0
		if banner == "FIGHT!": game.sfx("ui_confirm")
		elif banner.begins_with("ROUND"): game.sfx("ui_select")
	banner_t += dt
	for i in 2:
		var hp := float([f1, f2][i].hp)
		if hp >= trail_hp[i]:
			trail_hp[i] = hp; trail_wait[i] = 0.0
		else:
			trail_wait[i] += dt
			if trail_wait[i] > 0.45:               # 延遲一下再扣白色殘條
				trail_hp[i] = maxf(hp, trail_hp[i] - dt * 90.0)

func _hp_bar(i: int, pos: Vector2, w: float, h: float) -> void:
	var fr: Node2D = [f1, f2][i]
	var right := i == 1
	var mx := float(fr.max_hp)
	var col := Color(0.97, 0.97, 1.0) if i == 0 else Color(1.0, 0.36, 0.30)
	# 斜切外框
	var sl := 14.0 if not right else -14.0
	var poly := PackedVector2Array([pos, pos + Vector2(w, 0), pos + Vector2(w - sl, h), pos + Vector2(-sl, h)]) if not right \
		else PackedVector2Array([pos + Vector2(-sl, 0), pos + Vector2(w - sl, 0), pos + Vector2(w, h), pos + Vector2(0, h)])
	draw_colored_polygon(poly, Color(0.06, 0.04, 0.08, 0.92))
	var ratio := clampf(float(fr.hp) / mx, 0, 1)
	var tr := clampf(trail_hp[i] / mx, 0, 1)
	var inner := Rect2(pos + Vector2(4, 4), Vector2(w - 8 - absf(sl), h - 8))
	var tw := inner.size.x * tr
	var fw := inner.size.x * ratio
	var x0 := inner.position.x + (absf(sl) if right else 0.0)
	if right:
		draw_rect(Rect2(x0 + inner.size.x - tw, inner.position.y, tw, inner.size.y), Color(1, 1, 1, 0.85))
		draw_rect(Rect2(x0 + inner.size.x - fw, inner.position.y, fw, inner.size.y), col)
	else:
		draw_rect(Rect2(x0, inner.position.y, tw, inner.size.y), Color(1, 1, 1, 0.85))
		draw_rect(Rect2(x0, inner.position.y, fw, inner.size.y), col)
	if ratio < 0.25 and int(Time.get_ticks_msec() / 200) % 2 == 0:
		draw_rect(Rect2(x0 + (inner.size.x - fw if right else 0.0), inner.position.y, fw, inner.size.y), Color(1, 0.2, 0.2, 0.35))
	poly.append(poly[0])
	draw_polyline(poly, Color(1, 1, 1, 0.75), 2.0, true)

func _meter_bar(i: int, pos: Vector2, w: float) -> void:
	var fr: Node2D = [f1, f2][i]
	var r: float = clampf(fr.meter / Feel.METER_MAX, 0, 1)
	draw_rect(Rect2(pos, Vector2(w, 12)), Color(0.06, 0.05, 0.1, 0.9))
	var c := Color(0.35, 0.75, 1.0)
	if r >= 1.0:
		c = Color(1, 0.85, 0.25).lerp(Color.WHITE, 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.014))
	var fw := w * r
	draw_rect(Rect2(Vector2(pos.x + (w - fw if i == 1 else 0.0), pos.y), Vector2(fw, 12)), c)
	for k in range(1, 4):
		draw_line(pos + Vector2(w * k / 4.0, 0), pos + Vector2(w * k / 4.0, 12), Color(0, 0, 0, 0.5), 2)
	draw_rect(Rect2(pos, Vector2(w, 12)), Color(1, 1, 1, 0.6), false, 1.5)
	if r >= 1.0:
		draw_string(hud_font, Vector2(pos.x + (w + 8 if i == 0 else -70), pos.y + 12), "MAX", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, c)

func _draw() -> void:
	if f1 == null or hud_font == null: return
	var W := 480.0
	_hp_bar(0, Vector2(36, 16), W, 30)
	_hp_bar(1, Vector2(1280 - 36 - W, 16), W, 30)
	_meter_bar(0, Vector2(36, 52), 240)
	_meter_bar(1, Vector2(1280 - 36 - 240, 52), 240)
	draw_string(hud_font, Vector2(40, 88), "PLAYER", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1, 0.8))
	var dname: String = {"easy": "EASY", "normal": "NORMAL", "hard": "HARD"}.get(game.difficulty, "")
	draw_string(hud_font, Vector2(1240 - 300, 88), "CPU  " + dname, HORIZONTAL_ALIGNMENT_RIGHT, 300, 16, Color(1, 0.6, 0.55, 0.9))
	# 勝場點
	for i in 2:
		for k in Feel.ROUNDS_TO_WIN:
			var cx := (548.0 - 4 - k * 22) if i == 0 else (732.0 + 4 + k * 22)
			var on: bool = wins[i] > k
			draw_circle(Vector2(cx, 70), 8, Color(1, 0.85, 0.3) if on else Color(0.06, 0.05, 0.1, 0.9))
			draw_arc(Vector2(cx, 70), 8, 0, TAU, 20, Color(1, 1, 1, 0.6), 1.5, true)
	# 計時器
	var tb := Rect2(586, 8, 108, 54)
	draw_rect(tb, Color(0.06, 0.05, 0.1, 0.92))
	draw_rect(tb, Color(1, 1, 1, 0.6), false, 2)
	var t := str(int(ceil(time_left)))
	var tc := Color(1, 0.3, 0.3) if time_left <= 10 and int(Time.get_ticks_msec() / 250) % 2 == 0 else Color.WHITE
	draw_string(hud_font, Vector2(586, 52), t, HORIZONTAL_ALIGNMENT_CENTER, 108, 40, tc)
	draw_string(hud_font, Vector2(586, 80), "ROUND %d" % round_no, HORIZONTAL_ALIGNMENT_CENTER, 108, 13, Color(1, 1, 1, 0.75))
	# 標語：彈出（大→正常）＋淡入
	if banner != "":
		var k := clampf(banner_t / 0.22, 0, 1)
		var sc := lerpf(1.8, 1.0, 1.0 - pow(1.0 - k, 3.0))
		var al := k
		var fs := 96 if state != "over" else 84
		var col := Color(1, 0.88, 0.35, al)
		if banner in ["YOU LOSE"]: col = Color(1, 0.45, 0.4, al)
		draw_set_transform(Vector2(640, 330), 0.0, Vector2(sc, sc))
		draw_string(hud_font, Vector2(-640, 0) + Vector2(4, 5), banner, HORIZONTAL_ALIGNMENT_CENTER, 1280, fs, Color(0, 0, 0, 0.6 * al))
		draw_string(hud_font, Vector2(-640, 0), banner, HORIZONTAL_ALIGNMENT_CENTER, 1280, fs, col)
		draw_set_transform(Vector2.ZERO)
		if banner == "FIGHT!" or banner == "K.O.":
			var w := 900.0 * (1.0 - pow(1.0 - k, 2.0))
			draw_rect(Rect2(640 - w / 2, 352, w, 4), Color(1, 0.88, 0.35, 0.7 * al))
	if sub != "":
		draw_string(hud_font, Vector2(0, 395), sub, HORIZONTAL_ALIGNMENT_CENTER, 1280, 26, Color(1, 1, 1, clampf(banner_t / 0.4, 0, 1)))
