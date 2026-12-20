class_name Poses
## 火柴人骨架與關鍵姿勢。角度單位為度，面向右時：0=前、90=下、-90=上。
## 每個肢體段使用「絕對方向」，方便直接擺姿勢。

const S := 1.5
const TORSO := 46.0 * S
const NECK := 9.0 * S
const HEAD_R := 13.0 * S
const UPPER_ARM := 24.0 * S
const FOREARM := 24.0 * S
const THIGH := 29.0 * S
const SHIN := 29.0 * S
const LINE_W := 6.0 * S

const P := {
	"idle":  {"spine": -84, "head": 0, "ua_f": 70, "fa_f": -40, "ua_b": 85, "fa_b": -55, "th_f": 72, "sh_f": 100, "th_b": 108, "sh_b": 84},
	"guard": {"spine": -82, "head": 4, "ua_f": 55, "fa_f": -45, "ua_b": 80, "fa_b": -70, "th_f": 65, "sh_f": 102, "th_b": 115, "sh_b": 82},
	"run1":  {"spine": -68, "head": 8, "ua_f": 135, "fa_f": 70, "ua_b": 25, "fa_b": -60, "th_f": 40, "sh_f": 105, "th_b": 125, "sh_b": 165},
	"run2":  {"spine": -68, "head": 8, "ua_f": 25, "fa_f": -60, "ua_b": 135, "fa_b": 70, "th_f": 125, "sh_f": 165, "th_b": 40, "sh_b": 105},
	"jump":  {"spine": -80, "head": -5, "ua_f": -55, "fa_f": -95, "ua_b": -120, "fa_b": -150, "th_f": 35, "sh_f": 100, "th_b": 100, "sh_b": 135},
	"fall":  {"spine": -86, "head": 5, "ua_f": -15, "fa_f": -5, "ua_b": 195, "fa_b": 180, "th_f": 65, "sh_f": 110, "th_b": 95, "sh_b": 100},
	"land":  {"spine": -55, "head": 15, "ua_f": 45, "fa_f": -20, "ua_b": 115, "fa_b": 60, "th_f": 15, "sh_f": 115, "th_b": 150, "sh_b": 60},
	"dash":  {"spine": -28, "head": 20, "ua_f": 165, "fa_f": 175, "ua_b": 150, "fa_b": 172, "th_f": 25, "sh_f": 100, "th_b": 150, "sh_b": 172},
	"jab1_antic": {"spine": -95, "head": 0, "ua_f": 125, "fa_f": -65, "ua_b": 70, "fa_b": -45, "th_f": 58, "sh_f": 100, "th_b": 122, "sh_b": 88},
	"jab1_hit":   {"spine": -72, "head": 6, "ua_f": -2, "fa_f": -2, "ua_b": 110, "fa_b": -80, "th_f": 50, "sh_f": 92, "th_b": 128, "sh_b": 84},
	"jab2_antic": {"spine": -92, "head": 0, "ua_f": 40, "fa_f": -65, "ua_b": 135, "fa_b": -55, "th_f": 60, "sh_f": 98, "th_b": 125, "sh_b": 86},
	"jab2_hit":   {"spine": -66, "head": 8, "ua_f": 105, "fa_f": -75, "ua_b": -6, "fa_b": -6, "th_f": 45, "sh_f": 92, "th_b": 132, "sh_b": 80},
	"spin_antic": {"spine": -102, "head": -6, "ua_f": -120, "fa_f": -160, "ua_b": 150, "fa_b": 115, "th_f": 82, "sh_f": 92, "th_b": 100, "sh_b": 88},
	"spin_mid":   {"spine": -100, "head": 0, "ua_f": 160, "fa_f": 140, "ua_b": -20, "fa_b": 20, "th_f": 5, "sh_f": 95, "th_b": 95, "sh_b": 88},
	"spin_hit":   {"spine": -122, "head": -10, "ua_f": 205, "fa_f": 215, "ua_b": 160, "fa_b": 150, "th_f": -22, "sh_f": -22, "th_b": 95, "sh_b": 88},
	"heavy_charge": {"spine": -42, "head": 25, "ua_f": 150, "fa_f": 120, "ua_b": 165, "fa_b": 140, "th_f": 8, "sh_f": 112, "th_b": 160, "sh_b": 75},
	# ---- M02 ----
	"launch_antic": {"spine": -60, "head": 15, "ua_f": 120, "fa_f": 150, "ua_b": 60, "fa_b": -20, "th_f": 25, "sh_f": 110, "th_b": 150, "sh_b": 70},
	"launch_hit":   {"spine": -100, "head": -15, "ua_f": -85, "fa_f": -95, "ua_b": 130, "fa_b": 100, "th_f": 75, "sh_f": 95, "th_b": 110, "sh_b": 95},
	"air_antic":    {"spine": -95, "head": 0, "ua_f": 140, "fa_f": -60, "ua_b": 60, "fa_b": -30, "th_f": 40, "sh_f": 120, "th_b": 110, "sh_b": 150},
	"air_punch":    {"spine": -75, "head": 6, "ua_f": -10, "fa_f": -15, "ua_b": 120, "fa_b": -70, "th_f": 50, "sh_f": 110, "th_b": 115, "sh_b": 150},
	"air_antic2":   {"spine": -100, "head": -5, "ua_f": -100, "fa_f": -140, "ua_b": 160, "fa_b": 130, "th_f": 100, "sh_f": 140, "th_b": 60, "sh_b": 120},
	"air_kick":     {"spine": -115, "head": -10, "ua_f": 200, "fa_f": 210, "ua_b": -150, "fa_b": -160, "th_f": -10, "sh_f": -10, "th_b": 110, "sh_b": 160},
	"dive_antic":   {"spine": -100, "head": -10, "ua_f": -120, "fa_f": -150, "ua_b": -60, "fa_b": -30, "th_f": 10, "sh_f": 100, "th_b": 60, "sh_b": 150},
	"dive":         {"spine": -140, "head": 10, "ua_f": -110, "fa_f": -130, "ua_b": -160, "fa_b": -175, "th_f": 50, "sh_f": 52, "th_b": 150, "sh_b": 80},
	"slash_antic":  {"spine": -40, "head": 20, "ua_f": 150, "fa_f": 170, "ua_b": 160, "fa_b": 175, "th_f": 20, "sh_f": 100, "th_b": 150, "sh_b": 170},
	"slash_hit":    {"spine": -22, "head": 25, "ua_f": 5, "fa_f": -5, "ua_b": 170, "fa_b": 180, "th_f": 15, "sh_f": 95, "th_b": 160, "sh_b": 175},
	"super_burst":  {"spine": -90, "head": -20, "ua_f": -35, "fa_f": -45, "ua_b": -145, "fa_b": -135, "th_f": 55, "sh_f": 75, "th_b": 125, "sh_b": 105},
	# ---- M03 ----
	"guard_block": {"spine": -78, "head": 10, "ua_f": 25, "fa_f": -85, "ua_b": 45, "fa_b": -88, "th_f": 55, "sh_f": 105, "th_b": 125, "sh_b": 80},
	"hurt":   {"spine": -112, "head": -20, "ua_f": 160, "fa_f": 190, "ua_b": 130, "fa_b": 160, "th_f": 70, "sh_f": 95, "th_b": 115, "sh_b": 90},
	"tumble": {"spine": -160, "head": -30, "ua_f": 200, "fa_f": 230, "ua_b": -40, "fa_b": -10, "th_f": 20, "sh_f": 60, "th_b": 100, "sh_b": 140},
	"down":   {"spine": 182, "head": 0, "ua_f": 150, "fa_f": 170, "ua_b": 200, "fa_b": 185, "th_f": 2, "sh_f": 4, "th_b": -4, "sh_b": 2},
	"flykick":    {"spine": -122, "head": -15, "ua_f": 205, "fa_f": 222, "ua_b": -150, "fa_b": -172, "th_f": -6, "sh_f": -6, "th_b": 115, "sh_b": 175},
}

static func get_pose(name: String) -> Dictionary:
	return P.get(name, P["idle"])

static func blend(a: Dictionary, b: Dictionary, w: float) -> Dictionary:
	var out := {}
	for k in a:
		out[k] = rad_to_deg(lerp_angle(deg_to_rad(a[k]), deg_to_rad(b.get(k, a[k])), w))
	return out

static func ease_w(kind: String, x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	match kind:
		"snap": return 1.0 - pow(1.0 - x, 4.0)
		"slow": return 4.0 * x * x * x if x < 0.5 else 1.0 - pow(-2.0 * x + 2.0, 3.0) / 2.0
		"settle": return 1.0 - (1.0 - x) * (1.0 - x)
	return x

static func _d(deg: float) -> Vector2:
	return Vector2.from_angle(deg_to_rad(deg))

## 由姿勢算出各關節位置（腳底中心為原點）。grounded=true 時自動讓最低的腳貼地。
static func joints(p: Dictionary, facing: int, grounded: bool) -> Dictionary:
	var hip := Vector2.ZERO
	var spine: float = p.spine
	var neck := hip + _d(spine) * TORSO
	var sh := hip + _d(spine) * TORSO * 0.92
	var head := neck + _d(spine + float(p.head)) * (NECK + HEAD_R)
	var elbow_f := sh + _d(p.ua_f) * UPPER_ARM
	var elbow_b := sh + _d(p.ua_b) * UPPER_ARM
	var knee_f := hip + _d(p.th_f) * THIGH
	var knee_b := hip + _d(p.th_b) * THIGH
	var j := {
		"hip": hip, "neck": neck, "shoulder": sh, "head": head,
		"elbow_f": elbow_f, "hand_f": elbow_f + _d(p.fa_f) * FOREARM,
		"elbow_b": elbow_b, "hand_b": elbow_b + _d(p.fa_b) * FOREARM,
		"knee_f": knee_f, "foot_f": knee_f + _d(p.sh_f) * SHIN,
		"knee_b": knee_b, "foot_b": knee_b + _d(p.sh_b) * SHIN,
	}
	var dy: float = -maxf(j.foot_f.y, j.foot_b.y) if grounded else -(THIGH + SHIN) * 0.9
	for k in j:
		var v: Vector2 = j[k] + Vector2(0, dy)
		v.x *= facing
		j[k] = v
	return j

## 繪製火柴人：圓頭 + 粗線、圓角端點（在每個關節補圓）。
static func draw_stick(ci: CanvasItem, j: Dictionary, offset: Vector2, col: Color, back_col: Color, w: float = LINE_W) -> void:
	var segs_back := [["shoulder", "elbow_b"], ["elbow_b", "hand_b"], ["hip", "knee_b"], ["knee_b", "foot_b"]]
	var segs_front := [["hip", "neck"], ["hip", "knee_f"], ["knee_f", "foot_f"], ["shoulder", "elbow_f"], ["elbow_f", "hand_f"]]
	for s in segs_back: _cap_line(ci, j[s[0]] + offset, j[s[1]] + offset, back_col, w)
	for s in segs_front: _cap_line(ci, j[s[0]] + offset, j[s[1]] + offset, col, w)
	ci.draw_circle(j.head + offset, HEAD_R, col)

static func _cap_line(ci: CanvasItem, a: Vector2, b: Vector2, col: Color, w: float) -> void:
	ci.draw_line(a, b, col, w, true)
	ci.draw_circle(a, w * 0.5, col)
	ci.draw_circle(b, w * 0.5, col)
