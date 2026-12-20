class_name RunState
extends RefCounted
## M07 一局肉鴿的狀態與規則（不含節點，方便測試）：依 seed 產生整局路線、三選一強化抽卡、
## 修飾器數值、存檔/讀檔。玩家角色透過 fighter.mods 讀取這裡的數值，其他模式 mods 為 null。

var seed_value := 0
var plan: Array = []            # [{name, hp_mul, dmg_mul, sections: [{width, waves}]}]
var street_i := 0
var section_i := 0              # 目前街道中下一個（或正在打的）區段
var upgrades := {}              # id -> 層數
var pick_order: Array = []      # 取得順序（結算顯示用）
var money := RunData.START_MONEY
var kills := 0
var best_combo := 0
var rerolls := RunData.START_REROLLS
var offer_n := 0                # 已抽過幾次卡（決定下一次抽卡的亂數）
var pending_offer: Array = []   # 尚未選擇的三張卡
var phase := "fight"            # fight / pick / shop / transition / over
var hp := -1                    # 存檔時的玩家血量（-1 = 滿血）
var meter := 0.0
var cleared := false
var pick_boost := false         # M08：擊敗 Boss 後下一次三選一稀有度提升
var bonus_picks := 0            # M08：菁英掉落的額外強化選擇
var sandbox := false            # M08：訓練場測試房（不存檔、不選卡、清空後重來）

## M08：測試房用的一局：kind = "boss" / "enemy"；id = Boss 或敵人種類；affix = 菁英詞綴（""=一般）；
## upgrades = {強化 id: 層數}。只有一個區段。
static func new_room(kind: String, id: String, affix := "", ups := {}, count := 2) -> RunState:
	var r := RunState.new()
	r.sandbox = true
	r.seed_value = 0
	var secs := []
	if kind == "enemy":
		var wave := []
		for i in count: wave.append({"type": id, "side": "right" if i % 2 == 0 else "left", "delay": i * 0.6, "elite": affix})
		secs.append({"width": 1400, "waves": [wave]})
	r.plan = [{"name": "TEST ROOM", "hp_mul": 1.0, "dmg_mul": 1.0, "sections": secs, "boss": id if kind == "boss" else "",
		"boss_hp_mul": 1.0, "elite_chance": 0.0}]
	for k in ups:
		if UpgradeData.UPGRADES.has(k): r.upgrades[k] = clampi(int(ups[k]), 0, int(UpgradeData.UPGRADES[k].max))
	return r

# ---------------- 建立 ----------------
static func new_run(seed_in: int) -> RunState:
	var r := RunState.new()
	r.seed_value = seed_in
	r.plan = generate_plan(seed_in)
	return r

## 由文字產生 seed：純數字直接用，其他文字取雜湊；空白則隨機。
static func parse_seed(text: String) -> int:
	var t := text.strip_edges()
	if t == "": return randi() % 1000000
	if t.is_valid_int(): return absi(int(t)) % 1000000000
	return absi(t.hash()) % 1000000000

## 所有可抽選的區段：StreetData.STAGES 裡每個區段，依敵人總數排序後分成 TIER_COUNT 階。
static func section_pool() -> Array:
	var pool := []
	for sid in StreetData.STAGES.keys():
		var secs: Array = StreetData.STAGES[sid].sections
		for i in secs.size():
			var n := 0
			for w in secs[i].waves: n += w.size()
			pool.append({"id": "%s/%d" % [sid, i], "count": n, "data": secs[i]})
	pool.sort_custom(func(a, b): return a.count < b.count or (a.count == b.count and a.id < b.id))
	for i in pool.size():
		pool[i]["tier"] = int(float(i) * RunData.TIER_COUNT / pool.size())
	return pool

## 依 seed 產生整局路線（同一 seed 一定得到相同結果；只使用自己的亂數產生器）。
static func generate_plan(seed_in: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_in * 2654435761 + 12345
	var pool := section_pool()
	var out := []
	var intro: Array = RunData.NEW_ENEMIES.duplicate()          # M08：新敵人引入順序
	for i in range(intro.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = intro[i]; intro[i] = intro[j]; intro[j] = tmp
	intro.insert(mini(2, intro.size()), RunData.LATE_ENEMIES[0])
	for k in RunData.STREETS.size():
		var cfg: Dictionary = RunData.STREETS[k]
		var cands := pool.filter(func(p): return p.tier >= cfg.tiers.x and p.tier <= cfg.tiers.y)
		if cands.is_empty(): cands = pool.duplicate()
		var n := rng.randi_range(cfg.sections.x, cfg.sections.y)
		var picked := []
		var bag := []
		while picked.size() < n:
			if bag.is_empty():
				bag = cands.duplicate()
				for i in range(bag.size() - 1, 0, -1):          # Fisher–Yates（用自己的 rng）
					var j := rng.randi_range(0, i)
					var tmp = bag[i]; bag[i] = bag[j]; bag[j] = tmp
			picked.append(bag.pop_back())
		picked.sort_custom(func(a, b): return a.count < b.count)  # 街內由易到難
		var allowed: Array = intro.slice(0, int(cfg.get("new_types", 0)))
		var secs := []
		for p in picked: secs.append(_mutate_section(p.data, cfg, rng, p.id, allowed))
		_ensure_types(secs, allowed, rng)
		out.append({"name": cfg.name, "hp_mul": float(cfg.hp_mul), "dmg_mul": float(cfg.dmg_mul), "sections": secs,
			"new_types": allowed, "boss": str(cfg.get("boss", "")), "boss_hp_mul": float(cfg.get("boss_hp_mul", 1.0)),
			"elite_chance": float(cfg.get("elite_chance", 0.0))})
	return out

## M08：保證這條街允許的每種新敵人至少出現一次（把隨機一名近戰雜兵換掉）。
static func _ensure_types(secs: Array, allowed: Array, rng: RandomNumberGenerator) -> void:
	for t in allowed:
		var found := false
		var grunts := []
		for s in secs:
			for w in s.waves:
				for e in w:
					if e.type == t: found = true
					if e.type == "grunt": grunts.append(e)
		if not found and not grunts.is_empty():
			grunts[rng.randi_range(0, grunts.size() - 1)].type = t

## 區段變化：部分近戰雜兵換成衝撞型、每波追加敵人。
static func _mutate_section(src: Dictionary, cfg: Dictionary, rng: RandomNumberGenerator, id: String, allowed: Array = []) -> Dictionary:
	var waves := []
	for w in src.waves:
		var nw := []
		for e in w:
			var t: String = e.type
			if t == "grunt" and rng.randf() < float(cfg.charger_chance) * 0.4: t = "charger"
			elif t == "grunt" and not allowed.is_empty() and rng.randf() < float(cfg.get("new_rate", 0.0)):
				t = allowed[rng.randi_range(0, allowed.size() - 1)]
			nw.append({"type": t, "side": e.side, "delay": float(e.delay)})
		for i in int(cfg.extra):
			nw.append({"type": "charger" if rng.randf() < float(cfg.charger_chance) else "grunt",
				"side": "left" if rng.randf() < 0.5 else "right",
				"delay": snappedf(rng.randf_range(RunData.EXTRA_DELAY.x, RunData.EXTRA_DELAY.y), 0.01)})
		nw.sort_custom(func(a, b): return a.delay < b.delay)        # street.gd 依序生成，必須照時間排
		waves.append(nw)
	return {"width": int(src.width), "waves": waves, "src": id}

func street() -> Dictionary:
	return plan[mini(street_i, plan.size() - 1)]

func sections_in_street() -> int:
	return street().sections.size() + (1 if street().get("boss", "") != "" else 0)

func is_last_street() -> bool:
	return street_i >= plan.size() - 1

## 給 street.gd 用的版面（區段世界座標、敵人倍率）。
func street_layout() -> Dictionary:
	var s := street()
	var secs: Array = s.sections.duplicate()
	if s.get("boss", "") != "": secs.append({"width": BossData.ARENA_WIDTH, "waves": [], "boss": s.boss})
	var lay := StreetData.layout_from(s.name, secs)
	lay["hp_mul"] = s.hp_mul
	lay["dmg_mul"] = s.dmg_mul
	lay["elite_chance"] = float(s.get("elite_chance", 0.0))
	lay["boss_hp_mul"] = float(s.get("boss_hp_mul", 1.0))
	return lay

# ---------------- 強化抽卡 ----------------
func stacks(id: String) -> int:
	return int(upgrades.get(id, 0))

func available() -> Array:
	return UpgradeData.UPGRADES.keys().filter(func(id): return stacks(id) < int(UpgradeData.UPGRADES[id].get("max", 1)))

## 抽三張不重複、未達上限的卡（依稀有度權重）。同一 seed、同一次抽卡結果相同。
func roll_offer(count := 3) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 1000003 + offer_n * 7919 + 99991
	offer_n += 1
	var pool := available()
	var boost := pick_boost
	pick_boost = false
	var w := func(id: String) -> float:
		var rar: String = UpgradeData.UPGRADES[id].rarity
		return float(UpgradeData.RARITY[rar].weight) * (float(RunData.BOSS_RARITY_MUL.get(rar, 1.0)) if boost else 1.0)
	var out := []
	while out.size() < count and not pool.is_empty():
		var total := 0.0
		for id in pool: total += w.call(id)
		var r := rng.randf() * total
		var chosen: String = pool[pool.size() - 1]
		for id in pool:
			r -= w.call(id)
			if r < 0: chosen = id; break
		out.append(chosen)
		pool.erase(chosen)
	if boost and not out.is_empty():          # Boss 獎勵：保證至少一張稀有以上
		var has_rare := out.any(func(id): return UpgradeData.UPGRADES[id].rarity != "common")
		var rares := pool.filter(func(id): return UpgradeData.UPGRADES[id].rarity != "common")
		if not has_rare and not rares.is_empty(): out[out.size() - 1] = rares[rng.randi_range(0, rares.size() - 1)]
	pending_offer = out
	return out

func reroll() -> Array:
	if rerolls <= 0: return pending_offer
	rerolls -= 1
	return roll_offer()

## 取得強化；回傳是否成功（超過上限則失敗）。
func take(id: String) -> bool:
	if not UpgradeData.UPGRADES.has(id): return false
	if stacks(id) >= int(UpgradeData.UPGRADES[id].get("max", 1)): return false
	upgrades[id] = stacks(id) + 1
	pick_order.append(id)
	pending_offer = []
	return true

# ---------------- 修飾器 ----------------
func stat(key: String) -> float:
	var v := 0.0
	for id in upgrades:
		var st: Dictionary = UpgradeData.UPGRADES[id].get("stats", {})
		if st.has(key): v += float(st[key]) * int(upgrades[id])
	if key == "meter_cut": v = minf(v, UpgradeData.METER_CUT_MAX)
	return v

func max_hp(base: int) -> int:
	return maxi(30, int(round((base + stat("max_hp")) * (1.0 + stat("max_hp_mul")))))

## 玩家造成傷害的倍率（combo：目前連段數）。
func damage_mul(hp_now: int, hp_max: int, combo: int) -> float:
	var m := 1.0 + stat("atk") + stat("combo_dmg") * mini(combo, UpgradeData.COMBO_CAP)
	if hp_max > 0 and float(hp_now) / hp_max < UpgradeData.LOW_HP_RATIO: m += stat("low_hp_atk")
	return m

## 某個觸發時機（"招式名:時機"）啟用的招式強化：[{fx, stacks, damage}]。
func fx_for(trigger: String) -> Array:
	var out := []
	for id in upgrades:
		var fx: Dictionary = UpgradeData.UPGRADES[id].get("fx", {})
		if fx.get("trigger", "") == trigger:
			var n := int(upgrades[id])
			out.append({"id": id, "fx": fx, "stacks": n, "damage": float(fx.damage) + float(fx.get("damage_per_stack", 0)) * (n - 1)})
	return out

# ---------------- 存檔 ----------------
func to_dict() -> Dictionary:
	return {"v": RunData.SAVE_VERSION, "seed": seed_value, "street_i": street_i, "section_i": section_i,
		"upgrades": upgrades, "pick_order": pick_order, "money": money, "kills": kills, "best_combo": best_combo,
		"rerolls": rerolls, "offer_n": offer_n, "pending_offer": pending_offer, "phase": phase, "hp": hp, "meter": meter,
		"pick_boost": pick_boost, "bonus_picks": bonus_picks}

static func from_dict(d: Dictionary) -> RunState:
	if int(d.get("v", 0)) != RunData.SAVE_VERSION: return null
	var r := RunState.new_run(int(d.seed))     # 路線由 seed 重新產生，不存在檔案裡
	r.street_i = clampi(int(d.street_i), 0, r.plan.size() - 1)
	r.section_i = int(d.section_i)
	for id in d.get("upgrades", {}):
		if UpgradeData.UPGRADES.has(id): r.upgrades[id] = int(d.upgrades[id])
	r.pick_order = Array(d.get("pick_order", [])).filter(func(id): return UpgradeData.UPGRADES.has(id))
	r.money = int(d.get("money", 0)); r.kills = int(d.get("kills", 0)); r.best_combo = int(d.get("best_combo", 0))
	r.rerolls = int(d.get("rerolls", 0)); r.offer_n = int(d.get("offer_n", 0))
	r.pending_offer = Array(d.get("pending_offer", [])).filter(func(id): return UpgradeData.UPGRADES.has(id))
	r.phase = str(d.get("phase", "fight")); r.hp = int(d.get("hp", -1)); r.meter = float(d.get("meter", 0.0))
	r.pick_boost = bool(d.get("pick_boost", false)); r.bonus_picks = int(d.get("bonus_picks", 0))
	return r

func save() -> void:
	if sandbox: return
	var f := FileAccess.open(RunData.SAVE_PATH, FileAccess.WRITE)
	if f == null: return
	f.store_string(JSON.stringify(to_dict()))
	f.close()

static func has_save() -> bool:
	return load_saved() != null

static func load_saved() -> RunState:
	if not FileAccess.file_exists(RunData.SAVE_PATH): return null
	var txt := FileAccess.get_file_as_string(RunData.SAVE_PATH)
	var d = JSON.parse_string(txt)
	if typeof(d) != TYPE_DICTIONARY: return null
	return from_dict(d)

static func clear_save() -> void:
	if FileAccess.file_exists(RunData.SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(RunData.SAVE_PATH))
