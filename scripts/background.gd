extends Node2D
## 剪影風格背景（程式繪製）：天空漸層、月亮、3 層視差（遠山與城市剪影、中景建築、近景欄杆與草叢）。
## 顏色壓暗、低彩度，讓白/紅火柴人與特效保持清楚。依雙方角色中點產生視差。

var focus_x := 640.0            # 由 main 每幀設定（角色中點）
var t := 0.0
var _far: PackedVector2Array
var _city: Array = []           # [Rect2]
var _mid: Array = []
var _near: Array = []
var _stars: Array = []

func _ready() -> void:
	z_index = -20
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	_far = PackedVector2Array()
	_far.append(Vector2(-300, 720))
	var x := -300.0
	while x < 1600:
		_far.append(Vector2(x, 330 + rng.randf_range(-70, 40)))
		x += rng.randf_range(70, 150)
	_far.append(Vector2(1600, 720))
	x = -300.0
	while x < 1600:
		var w := rng.randf_range(30, 70)
		_city.append(Rect2(x, 420 - rng.randf_range(30, 130), w, 400))
		x += w + rng.randf_range(4, 18)
	x = -300.0
	while x < 1650:
		var w := rng.randf_range(80, 150)
		_mid.append(Rect2(x, 470 - rng.randf_range(20, 140), w, 400))
		x += w + rng.randf_range(40, 120)
	x = -300.0
	while x < 1700:
		_near.append(x)
		x += 96.0
	for i in 70:
		_stars.append(Vector3(rng.randf_range(0, 1280), rng.randf_range(0, 300), rng.randf_range(0.5, 1.6)))

func _process(dt: float) -> void:
	t += dt
	queue_redraw()

func _draw() -> void:
	var off := focus_x - 640.0
	# 天空漸層
	var top := Color(0.05, 0.05, 0.11)
	var bottom := Color(0.16, 0.10, 0.20)
	for i in 12:
		var y0 := -60.0 + i * 60.0
		draw_rect(Rect2(-200, y0, 1680, 62), top.lerp(bottom, i / 11.0))
	for s in _stars:
		var a := 0.25 + 0.2 * sin(t * 1.5 + s.x)
		draw_circle(Vector2(s.x - off * 0.02, s.y), s.z, Color(1, 1, 1, a))
	draw_circle(Vector2(980 - off * 0.03, 150), 46, Color(0.92, 0.88, 0.80, 0.85))
	draw_circle(Vector2(980 - off * 0.03, 150), 64, Color(0.92, 0.88, 0.80, 0.08))
	# 遠景：山脈 + 城市剪影（視差 0.08）
	var far := PackedVector2Array()
	for p in _far: far.append(p - Vector2(off * 0.06, 0))
	draw_colored_polygon(far, Color(0.13, 0.11, 0.21))
	for r in _city:
		var rr: Rect2 = r
		rr.position.x -= off * 0.1
		draw_rect(rr, Color(0.10, 0.09, 0.17))
		for wy in range(int(rr.position.y) + 10, 600, 22):
			if int(rr.position.x + wy) % 3 == 0:
				draw_rect(Rect2(rr.position.x + 8, wy, 5, 7), Color(0.95, 0.75, 0.4, 0.18))
	# 中景：近一點的建築剪影（視差 0.22）
	for r in _mid:
		var rr: Rect2 = r
		rr.position.x -= off * 0.22
		draw_rect(rr, Color(0.075, 0.07, 0.12))
		draw_rect(Rect2(rr.position.x + rr.size.x * 0.4, rr.position.y - 18, 6, 18), Color(0.075, 0.07, 0.12))
	# 地平線霧氣（讓角色從背景中分離）
	draw_rect(Rect2(-200, 520, 1680, 100), Color(0.16, 0.10, 0.20, 0.55))
	# 近景：場地後方欄杆（視差 0.45，矮於角色肩膀以下）
	var rail := Color(0.05, 0.05, 0.08)
	var ry := 560.0
	draw_line(Vector2(-200, ry), Vector2(1480, ry), rail, 4)
	draw_line(Vector2(-200, ry + 26), Vector2(1480, ry + 26), rail, 3)
	for x in _near:
		var px: float = x - off * 0.45
		draw_line(Vector2(px, ry - 6), Vector2(px, 620), rail, 5)
	# 地面：清楚的邊界
	draw_rect(Rect2(-200, 620, 1680, 300), Color(0.11, 0.10, 0.15))
	draw_rect(Rect2(-200, 620, 1680, 6), Color(0.65, 0.55, 0.85, 0.9))
	draw_rect(Rect2(-200, 626, 1680, 14), Color(0.65, 0.55, 0.85, 0.12))
	for i in 18:
		var gx := fposmod(i * 90.0 - off * 1.0, 1620.0) - 170.0
		draw_line(Vector2(gx, 640), Vector2(gx - 60, 720), Color(1, 1, 1, 0.04), 2)
	# 左右牆
	draw_rect(Rect2(-200, -100, 240, 1000), Color(0.06, 0.06, 0.10, 0.92))
	draw_rect(Rect2(1240, -100, 240, 1000), Color(0.06, 0.06, 0.10, 0.92))
	draw_line(Vector2(40, 0), Vector2(40, 620), Color(0.65, 0.55, 0.85, 0.35), 2)
	draw_line(Vector2(1240, 0), Vector2(1240, 620), Color(0.65, 0.55, 0.85, 0.35), 2)
