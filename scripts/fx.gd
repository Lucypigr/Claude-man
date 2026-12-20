extends Node2D
## 命中特效：火花粒子、衝擊光環、放射光芒、格擋火花。
## M05：固定容量物件池（不在每次命中建立/丟棄物件），低特效時粒子數減少。

const MAX_SPARKS := 160
const MAX_RINGS := 16
var sparks: Array = []        # 存活中的粒子（相容舊測試：size() = 存活數）
var rings: Array = []
var _spark_pool: Array = []
var _ring_pool: Array = []
var _si := 0
var _ri := 0
var quality_high := true

func _ready() -> void:
	for i in MAX_SPARKS: _spark_pool.append({"p": Vector2.ZERO, "v": Vector2.ZERO, "life": 0.0, "age": 99.0, "col": Color(1, 0.9, 0.5)})
	for i in MAX_RINGS: _ring_pool.append({"p": Vector2.ZERO, "age": 99.0, "life": 0.1, "size": 0.0, "rays": 0.0, "col": Color(1, 0.85, 0.4)})

func _spark(p: Vector2, v: Vector2, life: float, col: Color) -> void:
	var s: Dictionary = _spark_pool[_si]
	_si = (_si + 1) % MAX_SPARKS          # 滿了就覆蓋最舊的
	s.p = p; s.v = v; s.life = life; s.age = 0.0; s.col = col

func _ring(p: Vector2, life: float, size: float, col: Color, rays: float) -> void:
	var r: Dictionary = _ring_pool[_ri]
	_ri = (_ri + 1) % MAX_RINGS
	r.p = p; r.life = life; r.size = size; r.age = 0.0; r.col = col; r.rays = rays

func burst(pos: Vector2, dir: int, count: int, power: float) -> void:
	var n := count if quality_high else maxi(3, int(count * 0.4))
	for i in n:
		var ang := randf_range(-1.2, 1.2) + (0.0 if dir > 0 else PI)
		if randf() < 0.25: ang += PI
		_spark(pos, Vector2.from_angle(ang) * randf_range(350, 1100) * power, randf_range(0.1, 0.26), Color(1, 0.9, 0.5))
	_ring(pos, 0.14, 50.0 * power, Color(1, 0.85, 0.4), randf() * TAU)
	_refresh()

## 格擋火花：藍白色、往防守方前方小範圍散開。
func block_burst(pos: Vector2, dir: int) -> void:
	for i in (8 if quality_high else 4):
		var ang := randf_range(-0.9, 0.9) + (PI if dir > 0 else 0.0)
		_spark(pos, Vector2.from_angle(ang) * randf_range(250, 600), randf_range(0.08, 0.18), Color(0.6, 0.85, 1.0))
	_ring(pos, 0.12, 34.0, Color(0.55, 0.85, 1.0), 0.0)
	_refresh()

func _refresh() -> void:
	sparks = _spark_pool.filter(func(s): return s.age < s.life)
	rings = _ring_pool.filter(func(r): return r.age < r.life)

func tick(dt: float) -> void:
	if sparks.is_empty() and rings.is_empty(): return     # 沒有特效時不重畫
	for s in sparks:
		s.age += dt
		s.v *= exp(-6.0 * dt)
		s.v.y += 900.0 * dt
		s.p += s.v * dt
	for r in rings: r.age += dt
	_refresh()
	queue_redraw()

func _draw() -> void:
	for r in rings:
		var k: float = r.age / r.life
		var rad: float = 10.0 + r.size * k
		draw_circle(r.p, rad * 0.6 * (1.0 - k), Color(1, 1, 1, 0.9 * (1.0 - k)))
		var rc: Color = r.col
		draw_arc(r.p, rad, 0, TAU, 32 if quality_high else 16, Color(rc.r, rc.g, rc.b, 1.0 - k), 4.0 * (1.0 - k) + 1.0, true)
		if quality_high and r.rays != 0.0:
			for i in 4:
				var a: float = r.rays + i * TAU / 4.0
				draw_line(r.p, r.p + Vector2.from_angle(a) * rad * 1.8, Color(1, 1, 0.8, 0.8 * (1.0 - k)), 3.0, true)
	for s in sparks:
		var al: float = 1.0 - s.age / s.life
		var sc: Color = s.col
		draw_line(s.p, s.p - s.v * 0.025, Color(sc.r, sc.g, sc.b, al), 3.0, quality_high)
