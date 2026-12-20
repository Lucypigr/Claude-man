class_name Tune
## 可在執行中調整的手感參數（訓練場除錯面板用）。預設值取自 Feel，可存回 user://tuning.cfg。
## 程式中原本直接使用 Feel 常數的重力、滯空、停頓、震動、擊退都改讀這裡。

const PATH := "user://tuning.cfg"
const KEYS := ["hitstop_mul", "shake_mul", "kb_mul", "gravity", "hang_time", "hang_gravity", "fall_mul"]
## 面板滑桿範圍：[最小, 最大, 間隔]
const RANGES := {
	"hitstop_mul": [0.0, 2.0, 0.05], "shake_mul": [0.0, 2.0, 0.05], "kb_mul": [0.5, 1.5, 0.05],
	"gravity": [1600.0, 3200.0, 50.0], "hang_time": [0.0, 0.6, 0.02], "hang_gravity": [0.0, 0.6, 0.02],
	"fall_mul": [1.0, 1.6, 0.05],
}

static var hitstop_mul := 1.0
static var shake_mul := 1.0
static var kb_mul := 1.0
static var gravity := Feel.GRAVITY
static var hang_time := Feel.AIR_HANG_TIME
static var hang_gravity := Feel.AIR_HANG_GRAVITY
static var fall_mul := Feel.FALL_GRAVITY_MUL

static func get_value(k: String) -> float:
	match k:
		"hitstop_mul": return hitstop_mul
		"shake_mul": return shake_mul
		"kb_mul": return kb_mul
		"gravity": return gravity
		"hang_time": return hang_time
		"hang_gravity": return hang_gravity
		"fall_mul": return fall_mul
	return 0.0

static func set_value(k: String, v: float) -> void:
	match k:
		"hitstop_mul": hitstop_mul = v
		"shake_mul": shake_mul = v
		"kb_mul": kb_mul = v
		"gravity": gravity = v
		"hang_time": hang_time = v
		"hang_gravity": hang_gravity = v
		"fall_mul": fall_mul = v

static func reset() -> void:
	hitstop_mul = 1.0; shake_mul = 1.0; kb_mul = 1.0
	gravity = Feel.GRAVITY; hang_time = Feel.AIR_HANG_TIME; hang_gravity = Feel.AIR_HANG_GRAVITY
	fall_mul = Feel.FALL_GRAVITY_MUL

static func save() -> int:
	var c := ConfigFile.new()
	for k in KEYS: c.set_value("tune", k, get_value(k))
	return c.save(PATH)

static func load_saved() -> bool:
	var c := ConfigFile.new()
	if c.load(PATH) != OK: return false
	for k in KEYS: set_value(k, float(c.get_value("tune", k, get_value(k))))
	return true

static func clear_saved() -> void:
	if FileAccess.file_exists(PATH): DirAccess.remove_absolute(PATH)
