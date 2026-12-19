extends Node2D
## 命中特效：火花粒子、衝擊光環、放射光芒。

var sparks: Array = []
var rings: Array = []

func burst(pos: Vector2, dir: int, count: int, power: float) -> void:
	for i in count:
		var ang := randf_range(-1.2, 1.2) + (0.0 if dir > 0 else PI)
		if randf() < 0.25: ang += PI
		var spd := randf_range(350, 1100) * power
		sparks.append({"p": pos, "v": Vector2.from_angle(ang) * spd, "life": randf_range(0.1, 0.26), "age": 0.0})
	rings.append({"p": pos, "age": 0.0, "life": 0.14, "size": 50.0 * power, "rays": randf() * TAU})

func tick(dt: float) -> void:
	for s in sparks:
		s.age += dt
		s.v *= exp(-6.0 * dt)
		s.v.y += 900.0 * dt
		s.p += s.v * dt
	sparks = sparks.filter(func(s): return s.age < s.life)
	for r in rings: r.age += dt
	rings = rings.filter(func(r): return r.age < r.life)
	queue_redraw()

func _draw() -> void:
	for r in rings:
		var k: float = r.age / r.life
		var rad: float = 10.0 + r.size * k
		draw_circle(r.p, rad * 0.6 * (1.0 - k), Color(1, 1, 1, 0.9 * (1.0 - k)))
		draw_arc(r.p, rad, 0, TAU, 32, Color(1, 0.85, 0.4, 1.0 - k), 4.0 * (1.0 - k) + 1.0, true)
		for i in 4:
			var a: float = r.rays + i * TAU / 4.0
			draw_line(r.p, r.p + Vector2.from_angle(a) * rad * 1.8, Color(1, 1, 0.8, 0.8 * (1.0 - k)), 3.0, true)
	for s in sparks:
		var al: float = 1.0 - s.age / s.life
		draw_line(s.p, s.p - s.v * 0.025, Color(1, 0.9, 0.5, al), 3.0, true)
