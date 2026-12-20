extends Node2D
## 剪影風格背景（程式繪製）：天空漸層、月亮、3 層視差（遠山與城市剪影、中景建築、近景欄杆）。
## M05 效能：每層只繪製一次，視差改為移動圖層位置（不再每幀重畫整個背景）。

var focus_x := 640.0            # 由 main 每幀設定（角色中點）
var quality_high := true:
	set(v):
		quality_high = v
		if sky: sky.queue_redraw()
var sky: Node2D
var far: Node2D
var mid: Node2D
var near: Node2D
var ground: Node2D
var _far: PackedVector2Array
var _city: Array = []
var _mid: Array = []
var _stars: Array = []

func _layer(fn: Callable) -> Node2D:
	var n := Node2D.new()
	n.draw.connect(fn.bind(n))
	add_child(n)
	return n

func _ready() -> void:
	z_index = -20
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	_far.append(Vector2(-400, 720))
	var x := -400.0
	while x < 1700:
		_far.append(Vector2(x, 330 + rng.randf_range(-70, 40)))
		x += rng.randf_range(70, 150)
	_far.append(Vector2(1700, 720))
	x = -400.0
	while x < 1700:
		var w := rng.randf_range(30, 70)
		_city.append(Rect2(x, 420 - rng.randf_range(30, 130), w, 400))
		x += w + rng.randf_range(4, 18)
	x = -400.0
	while x < 1750:
		var w := rng.randf_range(80, 150)
		_mid.append(Rect2(x, 470 - rng.randf_range(20, 140), w, 400))
		x += w + rng.randf_range(40, 120)
	for i in 70:
		_stars.append(Vector3(rng.randf_range(0, 1280), rng.randf_range(0, 300), rng.randf_range(0.5, 1.6)))
	sky = _layer(_draw_sky)
	far = _layer(_draw_far)
	mid = _layer(_draw_mid)
	near = _layer(_draw_near)
	ground = _layer(_draw_ground)

func _process(_dt: float) -> void:
	var off := focus_x - 640.0
	sky.position.x = -off * 0.02
	far.position.x = -off * 0.08
	mid.position.x = -off * 0.22
	near.position.x = -off * 0.45

func _draw_sky(n: Node2D) -> void:
	var top := Color(0.05, 0.05, 0.11)
	var bottom := Color(0.16, 0.10, 0.20)
	for i in 12:
		n.draw_rect(Rect2(-300, -60.0 + i * 60.0, 1880, 62), top.lerp(bottom, i / 11.0))
	if quality_high:
		for s in _stars: n.draw_circle(Vector2(s.x, s.y), s.z, Color(1, 1, 1, 0.35))
		n.draw_circle(Vector2(980, 150), 64, Color(0.92, 0.88, 0.80, 0.08))
	n.draw_circle(Vector2(980, 150), 46, Color(0.92, 0.88, 0.80, 0.85))

func _draw_far(n: Node2D) -> void:
	n.draw_colored_polygon(_far, Color(0.13, 0.11, 0.21))
	for r in _city:
		n.draw_rect(r, Color(0.10, 0.09, 0.17))
		for wy in range(int(r.position.y) + 10, 600, 22):
			if int(r.position.x + wy) % 3 == 0:
				n.draw_rect(Rect2(r.position.x + 8, wy, 5, 7), Color(0.95, 0.75, 0.4, 0.18))

func _draw_mid(n: Node2D) -> void:
	for r in _mid:
		n.draw_rect(r, Color(0.075, 0.07, 0.12))
		n.draw_rect(Rect2(r.position.x + r.size.x * 0.4, r.position.y - 18, 6, 18), Color(0.075, 0.07, 0.12))
	n.draw_rect(Rect2(-400, 520, 2200, 100), Color(0.16, 0.10, 0.20, 0.55))   # 地平線霧氣

func _draw_near(n: Node2D) -> void:
	var rail := Color(0.05, 0.05, 0.08)
	var ry := 560.0
	n.draw_line(Vector2(-500, ry), Vector2(1800, ry), rail, 4)
	n.draw_line(Vector2(-500, ry + 26), Vector2(1800, ry + 26), rail, 3)
	var x := -480.0
	while x < 1800:
		n.draw_line(Vector2(x, ry - 6), Vector2(x, 620), rail, 5)
		x += 96.0

func _draw_ground(n: Node2D) -> void:
	n.draw_rect(Rect2(-200, 620, 1680, 300), Color(0.11, 0.10, 0.15))
	n.draw_rect(Rect2(-200, 620, 1680, 6), Color(0.65, 0.55, 0.85, 0.9))
	n.draw_rect(Rect2(-200, 626, 1680, 14), Color(0.65, 0.55, 0.85, 0.12))
	for i in 18:
		var gx := i * 90.0 - 170.0
		n.draw_line(Vector2(gx, 640), Vector2(gx - 60, 720), Color(1, 1, 1, 0.04), 2)
	n.draw_rect(Rect2(-200, -100, 240, 1000), Color(0.06, 0.06, 0.10, 0.92))
	n.draw_rect(Rect2(1240, -100, 240, 1000), Color(0.06, 0.06, 0.10, 0.92))
	n.draw_line(Vector2(40, 0), Vector2(40, 620), Color(0.65, 0.55, 0.85, 0.35), 2)
	n.draw_line(Vector2(1240, 0), Vector2(1240, 620), Color(0.65, 0.55, 0.85, 0.35), 2)
