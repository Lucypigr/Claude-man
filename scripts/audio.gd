extends Node
## 音效與音樂：音效池（同時播放上限）、每次播放輕微音高隨機、BGM 循環與降音量（ducking）、
## 音量設定存檔（user://settings.cfg）、網頁版第一次互動後才開始播放音樂（瀏覽器自動播放限制）。

const SETTINGS_PATH := "user://settings.cfg"
const MAX_VOICES := 10          # 同時播放的音效上限
const MAX_SAME := 3             # 同一種音效同時播放上限
const PITCH_JITTER := 0.08      # 音高隨機 ±8%
const DUCK_DB := -12.0          # 必殺/KO 慢動作時 BGM 降低的音量
const BGM := "res://assets/audio/bgm/jrpg_battle_loop.ogg"

## 音效名稱 -> {files, db, pitch}。素材來源見 ASSET_CREDITS.md。
const SFX := {
	"hit_light":    {"files": ["impact_punch_medium_000.ogg", "impact_punch_medium_001.ogg", "impact_punch_medium_002.ogg"], "db": 0.0},
	"hit_heavy":    {"files": ["impact_punch_heavy_000.ogg", "impact_punch_heavy_001.ogg", "impact_punch_heavy_002.ogg"], "db": 2.0},
	"hit_launcher": {"files": ["impact_wood_heavy_000.ogg", "impact_wood_heavy_001.ogg", "impact_wood_heavy_002.ogg"], "db": 2.0},
	"hit_slam":     {"files": ["impact_plate_heavy_000.ogg", "impact_plate_heavy_001.ogg", "impact_plate_heavy_002.ogg"], "db": 3.0, "pitch": 0.85},
	"hit_super":    {"files": ["impact_soft_heavy_000.ogg", "impact_soft_heavy_001.ogg", "impact_soft_heavy_002.ogg"], "db": 1.0, "pitch": 1.1},
	"hit_super_final": {"files": ["impact_metal_heavy_000.ogg", "impact_metal_heavy_001.ogg", "impact_metal_heavy_002.ogg"], "db": 4.0, "pitch": 0.8},
	"guard":        {"files": ["impact_metal_light_000.ogg", "impact_metal_light_001.ogg", "impact_metal_light_002.ogg"], "db": -2.0},
	"whiff":        {"files": ["whoosh_placeholder_000.wav", "whoosh_placeholder_001.wav", "whoosh_placeholder_002.wav"], "db": -8.0},
	"land":         {"files": ["footstep_concrete_000.ogg", "footstep_concrete_001.ogg", "footstep_concrete_002.ogg"], "db": -4.0},
	"thud":         {"files": ["footstep_concrete_000.ogg", "footstep_concrete_001.ogg", "footstep_concrete_002.ogg"], "db": 2.0, "pitch": 0.6},
	"ko":           {"files": ["impact_bell_heavy_000.ogg", "impact_bell_heavy_001.ogg", "impact_bell_heavy_002.ogg"], "db": 3.0, "pitch": 0.75},
	"super_start":  {"files": ["impact_bell_heavy_000.ogg", "impact_bell_heavy_001.ogg", "impact_bell_heavy_002.ogg"], "db": 0.0, "pitch": 1.3},
	"ui_click":     {"files": ["click_001.wav"], "db": -4.0, "dir": "ui"},
	"ui_select":    {"files": ["select_001.wav", "select_002.wav"], "db": -8.0, "dir": "ui"},
	"ui_confirm":   {"files": ["confirmation_001.wav"], "db": -3.0, "dir": "ui"},
	"ui_back":      {"files": ["back_001.wav"], "db": -4.0, "dir": "ui"},
	"ui_toggle":    {"files": ["toggle_001.wav"], "db": -6.0, "dir": "ui"},
	"ui_open":      {"files": ["open_001.wav"], "db": -4.0, "dir": "ui"},
	"ui_close":     {"files": ["close_001.wav"], "db": -4.0, "dir": "ui"},
}

var bgm_volume := 0.7
# ---- M05：畫面設定（同一個設定檔） ----
var effects_high := true        # 手機預設低特效（沒有存檔時）
var show_fps := false
var sfx_volume := 0.8
var unlocked := false           # 瀏覽器：使用者互動後才可播放
var want_music := true
var duck := false
var music: AudioStreamPlayer
var voices: Array = []
var streams := {}               # 名稱 -> [AudioStream]
var play_log := {}              # 測試用：各音效播放次數
var missing: Array = []         # 載入失敗的路徑（測試用）
var _duck_db := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_buses()
	for name in SFX:
		var e: Dictionary = SFX[name]
		var arr := []
		for fname in e.files:
			var path := "res://assets/audio/%s/%s" % [e.get("dir", "sfx"), fname]
			var s = load(path) if ResourceLoader.exists(path) else null
			if s == null: missing.append(path)
			else: arr.append(s)
		streams[name] = arr
	for i in MAX_VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		voices.append(p)
	music = AudioStreamPlayer.new()
	music.bus = "Music"
	var bgm = load(BGM) if ResourceLoader.exists(BGM) else null
	if bgm == null: missing.append(BGM)
	else:
		bgm.loop = true            # loop 版本本身可無縫循環
		music.stream = bgm
	add_child(music)
	load_settings()
	unlocked = not OS.has_feature("web")
	_try_start_music()

func _setup_buses() -> void:
	for b in ["Music", "SFX"]:
		if AudioServer.get_bus_index(b) == -1:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, b)
			AudioServer.set_bus_send(i, "Master")

func _input(e: InputEvent) -> void:
	if unlocked: return
	if (e is InputEventMouseButton or e is InputEventScreenTouch or e is InputEventKey) and e.pressed:
		unlocked = true
		_try_start_music()

func _try_start_music() -> void:
	if unlocked and want_music and music.stream != null and not music.playing:
		music.play()

func _process(dt: float) -> void:
	var target := DUCK_DB if duck else 0.0
	_duck_db = move_toward(_duck_db, target, dt * 40.0)
	music.volume_db = _duck_db

## 播放音效：隨機選一個變化、音高 ±8%，超過同時播放上限就搶最舊的聲道。
func play(name: String, pitch_mul := 1.0) -> void:
	play_log[name] = play_log.get(name, 0) + 1
	var arr: Array = streams.get(name, [])
	if arr.is_empty(): return
	var e: Dictionary = SFX[name]
	var same := 0
	for v in voices:
		if v.playing and v.get_meta("sfx", "") == name: same += 1
	if same >= MAX_SAME: return
	var player: AudioStreamPlayer = null
	var oldest: AudioStreamPlayer = voices[0]
	for v in voices:
		if not v.playing: player = v; break
		if v.get_playback_position() > oldest.get_playback_position(): oldest = v
	if player == null: player = oldest
	player.stream = arr[randi() % arr.size()]
	player.volume_db = float(e.get("db", 0.0))
	player.pitch_scale = float(e.get("pitch", 1.0)) * pitch_mul * randf_range(1.0 - PITCH_JITTER, 1.0 + PITCH_JITTER)
	player.set_meta("sfx", name)
	player.play()

func active_voices() -> int:
	var n := 0
	for v in voices: if v.playing: n += 1
	return n

# ---------------- 設定 ----------------
func set_bgm_volume(v: float) -> void:
	bgm_volume = clampf(v, 0, 1); _apply(); save_settings()

func set_sfx_volume(v: float) -> void:
	sfx_volume = clampf(v, 0, 1); _apply(); save_settings()

func _apply() -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(maxf(bgm_volume, 0.0001)))
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"), bgm_volume <= 0.001)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), linear_to_db(maxf(sfx_volume, 0.0001)))
	AudioServer.set_bus_mute(AudioServer.get_bus_index("SFX"), sfx_volume <= 0.001)

func save_settings() -> void:
	var c := ConfigFile.new()
	c.set_value("audio", "bgm", bgm_volume)
	c.set_value("audio", "sfx", sfx_volume)
	c.set_value("video", "effects_high", effects_high)
	c.set_value("video", "show_fps", show_fps)
	c.save(SETTINGS_PATH)

func load_settings() -> void:
	var c := ConfigFile.new()
	effects_high = not (OS.has_feature("web_ios") or OS.has_feature("web_android") or OS.has_feature("mobile"))
	if c.load(SETTINGS_PATH) == OK:
		bgm_volume = float(c.get_value("audio", "bgm", bgm_volume))
		sfx_volume = float(c.get_value("audio", "sfx", sfx_volume))
		effects_high = bool(c.get_value("video", "effects_high", effects_high))
		show_fps = bool(c.get_value("video", "show_fps", show_fps))
	_apply()
