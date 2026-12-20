class_name RunData
## M07 街頭肉鴿循環（Roguelike Run）的資料：一局的結構、難度成長、金錢與商店。
## 區段與波次從 StreetData.STAGES 的所有區段抽取（新增區段只要加到 StreetData 即可進入抽選池）。
## 強化卡資料在 data/upgrades.gd。

const SAVE_PATH := "user://street_run.json"
const SAVE_VERSION := 2          # M08：路線加入新敵人與 Boss，舊存檔不相容

## 每條街：名稱、區段數範圍、抽選的難度階層範圍（0 = 最簡單）、敵人血量/攻擊倍率、
## 每波追加的敵人數、追加或替換成衝撞型的機率、背景色調（交給 background.gd，可省略）。
const STREETS := [
	{"name": "DOWNTOWN", "sections": Vector2i(3, 3), "tiers": Vector2i(0, 2), "hp_mul": 1.0,  "dmg_mul": 1.0,  "extra": 0, "charger_chance": 0.15,
		"new_types": 1, "new_rate": 0.3, "elite_chance": 0.06, "boss": "boss1", "boss_hp_mul": 1.0},
	{"name": "BACK ALLEY", "sections": Vector2i(3, 4), "tiers": Vector2i(1, 3), "hp_mul": 1.25, "dmg_mul": 1.15, "extra": 1, "charger_chance": 0.3,
		"new_types": 3, "new_rate": 0.35, "elite_chance": 0.10, "boss": "boss2", "boss_hp_mul": 1.0},
	{"name": "DOCKS", "sections": Vector2i(4, 4), "tiers": Vector2i(2, 4), "hp_mul": 1.55, "dmg_mul": 1.3,  "extra": 1, "charger_chance": 0.45,
		"new_types": 4, "new_rate": 0.4, "elite_chance": 0.15, "boss": "boss3", "boss_hp_mul": 1.0},
]
## M08：新敵人依序引入（第一條街只出基礎雜兵＋1 種新敵人）。前三種的順序由 seed 決定，重型固定第二條街之後才出現。
## new_types：這條街可出現的新敵人種類數；new_rate：每名基礎雜兵被換成新敵人的機率。
const NEW_ENEMIES := ["guard", "thrower", "fast"]
const LATE_ENEMIES := ["heavy"]
## 擊敗 Boss 後的三選一：各稀有度權重倍率，且保證至少一張稀有以上。
const BOSS_RARITY_MUL := {"common": 0.25, "rare": 1.6, "legend": 3.5}
## 區段難度階層：依區段內敵人總數排序後切成幾階（越多敵人越難）。
const TIER_COUNT := 5
## 追加敵人在波次開始後幾秒出現（範圍）。
const EXTRA_DELAY := Vector2(0.6, 1.6)

## 擊倒掉落金錢（依敵人種類，沒列出的用 default）。
const MONEY := {"grunt": 6, "charger": 10, "guard": 10, "thrower": 8, "fast": 8, "heavy": 16, "boss": 60, "clone": 0, "default": 6}
const COIN_MAGNET_DELAY := 0.45     # 掉落後多久開始飛向玩家
const COIN_LIFETIME := 15.0
const START_MONEY := 0

## 商店（每條街結束後，最後一條街除外）。
const SHOP := {
	"heal":   {"name": "HEAL", "desc": "回復 40 血量", "price": 30, "heal": 40},
	"reroll": {"name": "REROLL", "desc": "獲得 1 次強化重抽（在三選一時使用）", "price": 25},
}
const START_REROLLS := 0
const TRANSITION_TIME := 2.6        # 街與街之間的過場秒數

## 每條街的區段數。
static func street_count() -> int:
	return STREETS.size()
