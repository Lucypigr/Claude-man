class_name EliteData
## M08 菁英怪與詞綴。任何敵人都可能成為菁英：外框發光、血量/傷害提高、隨機一個詞綴。
## 新增詞綴：在 AFFIXES 加一筆，kind 用下列已實作的行為之一，參數放在同一筆（不必改程式）：
##   counter 受擊時反擊（chance 機率、warn 預警秒數）
##   explode 死亡時爆炸（warn 預警秒數、radius 半徑、damage 傷害）
##   haste   加速（speed 移動倍率、atk 出招速度倍率）
##   summon  生成小弟（type 敵人種類、interval 間隔秒數、max 同時最多幾隻）
##   shield  週期性無敵護盾（interval 間隔、duration 持續秒數）

const ELITE := {
	"hp_mul": 1.8, "dmg_mul": 1.35, "money_mul": 3.0,
	"bonus_pick_chance": 0.35,        # 擊敗後該區段多一次強化三選一的機率
	"glow": Color(1.0, 0.25, 0.9),
}

const AFFIXES := {
	"counter": {"name": "反擊", "kind": "counter", "color": Color(1.0, 0.35, 0.2), "chance": 0.45, "warn": 0.18},
	"explode": {"name": "自爆", "kind": "explode", "color": Color(1.0, 0.6, 0.1), "warn": 0.9, "radius": 170.0, "damage": 18},
	"haste":   {"name": "加速", "kind": "haste", "color": Color(0.3, 0.95, 1.0), "speed": 1.35, "atk": 1.3},
	"summon":  {"name": "召喚", "kind": "summon", "color": Color(0.7, 0.5, 1.0), "type": "grunt", "interval": 6.0, "max": 2},
	"shield":  {"name": "護盾", "kind": "shield", "color": Color(0.5, 0.8, 1.0), "interval": 6.5, "duration": 1.4},
}
