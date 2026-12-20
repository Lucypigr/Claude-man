extends RefCounted
## M08 Boss 控制來源：狀態機（登場 → 接近/保持距離 → 預警 → 出招 → 休息）＋招式池（data/bosses.gd）。
## 鏡像型（影子）改用玩家同一套招式的 AI（ai_controller.gd），必殺前強制預警，第二階段召喚殘影分身。
## Boss 不受攻擊權杖限制；召喚出來的小弟/分身受權杖限制（分身用 CloneCtrl 包裝）。
## 只回傳輸入字典，經由同一套角色/招式系統出招。

const AI_CTRL := preload("res://scripts/ai_controller.gd")

var id := "boss1"
var cfg: Dictionary
var street: Node
var f: Node2D
var mode := "intro"            # intro, approach, warn, attack, recover, phase
var mode_t := 0.0
var phase := 1
var next_move := ""
var uses := {}                 # 招式 -> 使用次數（max_uses）
var log_moves := {}            # 測試用：各招式出招次數
var warns := 0                 # 測試用：預警次數
var inner                      # 鏡像型：玩家同款 AI
var super_hold := 0.0
var clone_t := 0.0

func _init(boss_id := "boss1", s: Node = null) -> void:
	id = boss_id
	cfg = BossData.BOSSES[boss_id]
	street = s
	mode_t = BossData.INTRO_TIME
	if cfg.get("style", "") == "mirror":
		inner = AI_CTRL.new(str(cfg.get("ai", "hard")))

func _release() -> void:
	pass                       # Boss 不使用攻擊權杖

func get_input(fighter: Node2D, dt: float) -> Dictionary:
	f = fighter
	var opp: Node2D = f.opponent
	if opp == null: return {}
	mode_t -= dt
	if f.ko: return {}
	_check_phase()
	if mode == "intro" or mode == "phase":
		if mode_t > 0: return {}
		mode = "approach"
	if inner != null: return _mirror(dt)
	if f.state in f.HURT_STATES:
		f.telegraph_t = 0.0
		if mode == "warn": mode = "approach"
		return {}
	var dx: float = opp.global_position.x - f.global_position.x
	var dist := absf(dx)
	match mode:
		"approach":
			if f.state == "attack" or not f.is_on_floor(): return {}
			next_move = _pick(dist)
			if next_move == "":
				# 沒有可用的招式：調整距離（往最近一招的射程靠近）
				return {"left": dx < 0, "right": dx > 0}
			if (dx > 0) != (f.facing > 0): return {"left": dx < 0, "right": dx > 0}
			var m: Dictionary = cfg.moves[next_move]
			mode = "warn"; mode_t = float(m.warn) / maxf(f.atk_speed_scale, 0.01)
			f.telegraph_t = mode_t
			f.telegraph_color = Color(1, 0.25, 0.15) if float(m.warn) >= 0.5 else Color(1, 0.75, 0.2)   # 大招紅色
			warns += 1
			return {}
		"warn":
			if mode_t > 0: return {}
			mode = "attack"; mode_t = 0.3
			uses[next_move] = int(uses.get(next_move, 0)) + 1
			log_moves[next_move] = int(log_moves.get(next_move, 0)) + 1
			return {"move": next_move}
		"attack":
			if f.state == "attack" or mode_t > 0: return {}
			var cd: Vector2 = cfg.moves[next_move].cooldown
			mode = "recover"; mode_t = randf_range(cd.x, cd.y) / (1.0 if phase == 1 else float(cfg.phase2.atk))
			return {}
		"recover":
			if mode_t <= 0: mode = "approach"
			# 休息時與玩家保持中距離
			if dist < 150: return {"left": dx > 0, "right": dx < 0}
			return {}
	return {}

## 依距離與階段從招式池加權抽一招；都不在射程內回傳 ""。
func _pick(dist: float) -> String:
	var pool := []
	var total := 0.0
	for name in cfg.moves:
		var m: Dictionary = cfg.moves[name]
		if int(m.get("phase", 1)) > phase: continue
		if m.has("max_uses") and int(uses.get(name, 0)) >= int(m.max_uses): continue
		if name == "b_summon" and street and street.boss_minions(f).size() >= BossData.MINION_CAP: continue
		if dist < m.range.x or dist > m.range.y: continue
		pool.append(name); total += float(m.weight)
	if pool.is_empty(): return ""
	var r := randf() * total
	for name in pool:
		r -= float(cfg.moves[name].weight)
		if r <= 0: return name
	return pool[-1]

func _check_phase() -> void:
	if phase == 1 and f.hp <= f.max_hp / 2 and f.hp > 0:
		phase = 2
		var p2: Dictionary = cfg.phase2
		f.speed_scale *= float(p2.speed)
		f.atk_speed_scale *= float(p2.atk)
		f.invuln_t = float(p2.invuln)
		f.telegraph_t = 0.0
		mode = "phase"; mode_t = float(p2.invuln)
		if street: street.on_boss_phase(f)

# ---------------- 鏡像（影子） ----------------
func _mirror(dt: float) -> Dictionary:
	if super_hold > 0:                 # 必殺預警中：站著不動
		super_hold -= dt
		if super_hold <= 0: return {"super": true}
		return {}
	var out: Dictionary = inner.get_input(f, dt)
	if out.get("super", false) and f.meter >= f.meter_max():
		out.erase("super")
		super_hold = float(cfg.get("super_warn", 0.6))
		f.telegraph_t = super_hold
		f.telegraph_color = Color(0.85, 0.3, 1.0)
		warns += 1
		log_moves["super"] = int(log_moves.get("super", 0)) + 1
		return {}
	if phase >= 2 and cfg.has("clones") and street:
		clone_t -= dt
		if clone_t <= 0:
			clone_t = float(cfg.clones.interval)
			street.spawn_clones(f)
	return out

## 分身用：包一層玩家同款 AI，沒有攻擊權杖時去掉攻擊輸入（只能移動/防禦）。
class CloneCtrl:
	extends RefCounted
	var inner
	var street: Node
	var has_token := false
	var token_t := 0.0
	func _init(diff: String, s: Node) -> void:
		inner = preload("res://scripts/ai_controller.gd").new(diff)
		street = s
	func _release() -> void:
		if has_token and street: street.release_token(self)
		has_token = false
	func get_input(fighter: Node2D, dt: float) -> Dictionary:
		if fighter.ko: _release(); return {}
		var out: Dictionary = inner.get_input(fighter, dt)
		if has_token:
			token_t += dt
			if token_t > StreetData.TOKEN_TIMEOUT and fighter.state != "attack": _release()
		var wants := false
		for k in ["light", "heavy", "super", "dash"]:
			if out.get(k, false): wants = true
		if wants and not has_token and fighter.state != "attack":
			if street.request_token(self): has_token = true; token_t = 0.0
		if not has_token:
			for k in ["light", "heavy", "super", "dash", "upjump"]: out.erase(k)
		return out
