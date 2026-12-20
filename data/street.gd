class_name StreetData
## 街頭清關模式的資料：敵人種類、關卡區段與敵人波次。場景邏輯（scripts/street.gd）只讀這裡，
## M07 可直接用這些資料隨機組合區段與波次。

# ---- 戰鬥規則 ----
const MAX_ON_FIELD := 5          # 同時在場敵人上限（多的在佇列等）
const MAX_ATTACKERS := 2         # 攻擊權杖數：同時最多幾名敵人可主動攻擊
const TOKEN_TIMEOUT := 2.5       # 拿著權杖太久自動歸還
const HIT_BREATHER := 0.7        # 玩家被打中後，這段時間內不發新的攻擊權杖（給玩家喘息空間）
const DROP_CHANCE := 0.35        # 擊倒敵人掉補血物機率
const HEAL_AMOUNT := 30
const PICKUP_LIFETIME := 20.0
const BUMP_SPEED := 420.0        # 被擊飛的敵人速度超過這個值撞到其他敵人才算數
const ENEMY_SPACING := 58.0      # 敵人之間最小間距（不疊成一團）
const CORRIDOR := 520.0          # 區段之間的通道長度
const START_AREA := 700.0        # 起點空地長度
const LOCK_TRIGGER := 420.0      # 走進區段多深時鎖定
const DEATH_FADE := 0.8          # 死亡淡出秒數

## 敵人種類：血量、顏色、能用的招式、攻擊力倍率（dmg_mul，只影響雜兵造成的傷害）、AI 參數。
## ai.reaction：看到玩家狀態的延遲；hover：沒有攻擊權杖時與玩家保持的距離範圍；
## combo：連段繼續機率；cooldown：攻擊後休息秒數範圍；charge：蓄力秒數範圍（衝撞型）。
const ENEMIES := {
	"grunt": {
		"name": "近戰雜兵", "hp": 38, "color": Color(1.0, 0.55, 0.25), "back": Color(0.6, 0.3, 0.12),
		"moves": ["jab1", "jab2"], "speed_mul": 0.75, "dmg_mul": 0.5,
		"ai": {"style": "melee", "reaction": 0.30, "hover": Vector2(170, 260), "combo": 0.55, "cooldown": Vector2(0.7, 1.4), "reach": 105.0},
	},
	"charger": {
		"name": "衝撞型", "hp": 50, "color": Color(0.75, 0.45, 1.0), "back": Color(0.42, 0.22, 0.6),
		"moves": ["heavy"], "speed_mul": 0.65, "dmg_mul": 0.3,
		"ai": {"style": "charger", "reaction": 0.35, "hover": Vector2(300, 420), "combo": 0.0, "cooldown": Vector2(1.6, 2.6), "charge": Vector2(0.35, 0.6), "reach": 380.0},
	},
}

## 關卡：sections 依序排列；每個區段寬度（≥ 1280，鎖定時相機置中）與波次。
## 每個波次是一串敵人：type、side（left/right，從哪側進場）、delay（波次開始後幾秒出現）。
const STAGES := {
	"street1": {
		"name": "DOWNTOWN",
		"sections": [
			{"width": 1280, "waves": [
				[{"type": "grunt", "side": "right", "delay": 0.0}, {"type": "grunt", "side": "right", "delay": 0.6}],
				[{"type": "grunt", "side": "left", "delay": 0.0}, {"type": "grunt", "side": "right", "delay": 0.3}],
			]},
			{"width": 1280, "waves": [
				[{"type": "grunt", "side": "right", "delay": 0.0}, {"type": "charger", "side": "right", "delay": 0.8}],
				[{"type": "grunt", "side": "left", "delay": 0.0}, {"type": "grunt", "side": "left", "delay": 0.4}, {"type": "grunt", "side": "right", "delay": 0.8}],
			]},
			{"width": 1400, "waves": [
				[{"type": "charger", "side": "left", "delay": 0.0}, {"type": "charger", "side": "right", "delay": 0.5}],
				[{"type": "grunt", "side": "right", "delay": 0.0}, {"type": "grunt", "side": "right", "delay": 0.3}, {"type": "grunt", "side": "left", "delay": 0.6}, {"type": "charger", "side": "left", "delay": 1.0}],
			]},
			{"width": 1280, "waves": [
				[{"type": "grunt", "side": "left", "delay": 0.0}, {"type": "grunt", "side": "right", "delay": 0.0}, {"type": "grunt", "side": "left", "delay": 0.5}, {"type": "grunt", "side": "right", "delay": 0.5}],
				[{"type": "charger", "side": "right", "delay": 0.0}, {"type": "grunt", "side": "left", "delay": 0.3}, {"type": "grunt", "side": "right", "delay": 0.6}, {"type": "charger", "side": "left", "delay": 1.2}, {"type": "grunt", "side": "right", "delay": 1.6}],
			]},
			{"width": 1400, "waves": [
				[{"type": "charger", "side": "left", "delay": 0.0}, {"type": "charger", "side": "right", "delay": 0.0}, {"type": "grunt", "side": "right", "delay": 0.4}],
				[{"type": "grunt", "side": "left", "delay": 0.0}, {"type": "grunt", "side": "right", "delay": 0.0}, {"type": "grunt", "side": "left", "delay": 0.5}, {"type": "grunt", "side": "right", "delay": 0.5}, {"type": "charger", "side": "right", "delay": 1.0}, {"type": "charger", "side": "left", "delay": 1.5}],
			]},
		],
	},
	# M07：額外的區段（只用於肉鴿抽選池；M06 的 STREET 測試仍用 street1）
	"alley": {
		"name": "BACK ALLEY",
		"sections": [
			{"width": 1280, "waves": [
				[{"type": "grunt", "side": "left", "delay": 0.0}, {"type": "grunt", "side": "right", "delay": 0.4}],
				[{"type": "charger", "side": "right", "delay": 0.0}],
			]},
			{"width": 1400, "waves": [
				[{"type": "grunt", "side": "right", "delay": 0.0}, {"type": "grunt", "side": "right", "delay": 0.4}, {"type": "grunt", "side": "right", "delay": 0.8}],
				[{"type": "charger", "side": "left", "delay": 0.0}, {"type": "grunt", "side": "right", "delay": 0.5}],
			]},
			{"width": 1280, "waves": [
				[{"type": "charger", "side": "right", "delay": 0.0}, {"type": "grunt", "side": "left", "delay": 0.3}, {"type": "grunt", "side": "left", "delay": 0.7}],
				[{"type": "grunt", "side": "right", "delay": 0.0}, {"type": "grunt", "side": "left", "delay": 0.2}, {"type": "charger", "side": "right", "delay": 0.9}],
				[{"type": "grunt", "side": "left", "delay": 0.0}, {"type": "grunt", "side": "right", "delay": 0.0}],
			]},
			{"width": 1400, "waves": [
				[{"type": "grunt", "side": "left", "delay": 0.0}, {"type": "grunt", "side": "left", "delay": 0.3}, {"type": "charger", "side": "right", "delay": 0.6}, {"type": "grunt", "side": "right", "delay": 1.0}],
				[{"type": "charger", "side": "left", "delay": 0.0}, {"type": "charger", "side": "right", "delay": 0.4}, {"type": "grunt", "side": "left", "delay": 0.8}, {"type": "grunt", "side": "right", "delay": 1.2}],
			]},
			{"width": 1400, "waves": [
				[{"type": "grunt", "side": "right", "delay": 0.0}, {"type": "grunt", "side": "right", "delay": 0.2}, {"type": "grunt", "side": "left", "delay": 0.4}, {"type": "grunt", "side": "left", "delay": 0.6}, {"type": "charger", "side": "right", "delay": 1.0}],
				[{"type": "charger", "side": "left", "delay": 0.0}, {"type": "charger", "side": "right", "delay": 0.0}, {"type": "grunt", "side": "left", "delay": 0.6}, {"type": "grunt", "side": "right", "delay": 0.6}, {"type": "charger", "side": "left", "delay": 1.4}],
			]},
		],
	},
}

## 依區段資料算出每個區段在世界中的 x 範圍與關卡總長。
static func layout(stage_id: String) -> Dictionary:
	var st: Dictionary = STAGES[stage_id]
	return layout_from(st.name, st.sections)

## M07：用任意區段陣列（肉鴿隨機組合）算出版面。
static func layout_from(stage_name: String, sections: Array) -> Dictionary:
	var x := START_AREA
	var secs := []
	for s in sections:
		secs.append({"x0": x, "x1": x + float(s.width), "waves": s.waves})
		x += float(s.width) + CORRIDOR
	return {"name": stage_name, "sections": secs, "end": x - CORRIDOR + 200.0, "hp_mul": 1.0, "dmg_mul": 1.0}
