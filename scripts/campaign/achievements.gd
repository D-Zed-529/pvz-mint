extends RefCounted
class_name MintAchievements
## Yard-persistent achievement registry (+1 fertilizer per newly unlocked achievement).

const FIRE_PASSIVES := [
	"fire_pea", "star_fire", "hot_watermelon", "fire_spread",
	"pepper_afterheat", "jiangxi_jalapeno", "skyward_pepper",
	"zombie_cooking", "ice_fire"
]
const ICE_PASSIVES := [
	"ice_pea", "cold_star", "ice_watermelon", "calm_jalapeno",
	"freeze_shatter", "ice_fire"
]
const PEA_SPEED_TARGET := 5.0

const UNUSED_PLANT_TITLES := {
	"peashooter": ["哑火射手", "square", "#355a3b"],
	"sunflower": ["靠天吃饭", "pentagon", "#6e5520"],
	"wallnut": ["拒绝挨打", "hexagon", "#5d4227"],
	"squash": ["冷静大叔", "diamond", "#3d5c2b"],
	"cherry_bomb": ["禁爆令", "square", "#6d262b"],
	"potato_mine": ["排雷专家", "pentagon", "#5d442b"],
	"chomper": ["轻断食", "hexagon", "#4f2c5b"],
	"jalapeno": ["清淡饮食", "diamond", "#74261f"],
	"starfruit": ["无星之夜", "pentagon", "#68561e"],
	"corn_thrower": ["低碳水", "square", "#645824"],
	"watermelon": ["不吃瓜群众", "hexagon", "#2b5b34"],
	"coffee_shroom": ["早睡早起", "pentagon", "#4e3368"],
}

static var _cached: Array[Dictionary] = []

static func catalog() -> Array[Dictionary]:
	if not _cached.is_empty(): return _cached
	var rows: Array[Dictionary] = [
		{
			"id": "no_items", "title": "游刃有余",
			"desc": "整轮通关且全程未使用任何主动道具。",
			"shape": "diamond", "tint": Color("#346b7a"), "tier": "silver",
			"icon_kind": "item", "icon_ref": "watering_can", "accent": "slash"
		},
		{
			"id": "no_shovel", "title": "绝不后悔",
			"desc": "整轮通关且全程未使用过铲子。",
			"shape": "square", "tint": Color("#59432b"), "tier": "silver",
			"icon_kind": "effect", "icon_ref": "res://assets/effects/shovel.png", "accent": "slash"
		},
		{
			"id": "wealthy_8888", "title": "财神爷",
			"desc": "单轮累计获取总金币数达到 8888。",
			"shape": "hexagon", "tint": Color("#755117"), "tier": "gold",
			"icon_kind": "effect", "icon_ref": "res://assets/effects/coin.png", "accent": "spark"
		},
		{
			"id": "wholesaler_66", "title": "批发商",
			"desc": "单轮拥有过的被动能力总数达到 66 个。",
			"shape": "pentagon", "tint": Color("#513769"), "tier": "gold",
			"icon_kind": "passive", "icon_ref": "supermarket", "accent": "crown"
		},
		{
			"id": "fire_trio", "title": "天火出鞘",
			"desc": "单轮同时拥有至少 3 个火焰属性能力。",
			"shape": "diamond", "tint": Color("#822d19"), "tier": "silver",
			"icon_kind": "passive", "icon_ref": "fire_pea", "accent": "flame"
		},
		{
			"id": "ice_trio", "title": "冰山",
			"desc": "单轮同时拥有至少 3 个冰冻属性能力。",
			"shape": "hexagon", "tint": Color("#215376"), "tier": "silver",
			"icon_kind": "passive", "icon_ref": "ice_pea", "accent": "ice"
		},
		{
			"id": "pea_speed_7x", "title": "快快快快快",
			"desc": "单株豌豆射手攻速达到过基础射速的 5 倍。",
			"shape": "pentagon", "tint": Color("#2a633d"), "tier": "gold",
			"icon_kind": "passive", "icon_ref": "gatling_pea", "accent": "bolt"
		},
		{
			"id": "jalapeno_8", "title": "江西老表",
			"desc": "单次火爆辣椒一次性击败不少于 8 个敌人。",
			"shape": "diamond", "tint": Color("#8b3016"), "tier": "silver",
			"icon_kind": "passive", "icon_ref": "jiangxi_jalapeno", "accent": "flame"
		},
		{
			"id": "cherry_9", "title": "大伊万",
			"desc": "单次樱桃炸弹一次性击败不少于 9 个敌人。",
			"shape": "hexagon", "tint": Color("#761f33"), "tier": "silver",
			"icon_kind": "passive", "icon_ref": "cherry_nuke", "accent": "spark"
		},
	]
	var plant_names := {
		"peashooter": "豌豆射手", "sunflower": "向日葵", "wallnut": "坚果墙",
		"squash": "窝瓜", "cherry_bomb": "樱桃炸弹", "potato_mine": "土豆地雷",
		"chomper": "大嘴花", "jalapeno": "火爆辣椒", "starfruit": "杨桃",
		"corn_thrower": "玉米投手", "watermelon": "西瓜投手", "coffee_shroom": "咖啡菇"
	}
	for pid: String in UNUSED_PLANT_TITLES:
		var spec: Array = UNUSED_PLANT_TITLES[pid]
		rows.append({
			"id": "unused_" + pid,
			"title": String(spec[0]),
			"desc": "将%s选入出战阵容，且整轮一次未种并通关。" % String(plant_names.get(pid, pid)),
			"shape": String(spec[1]),
			"tint": Color(String(spec[2])),
			"tier": "bronze",
			"icon_kind": "plant", "icon_ref": pid, "accent": "slash"
		})
	rows.append_array([
		{
			"id": "no_mower", "title": "无车胜有车",
			"desc": "整轮通关且全程未触发过任何一辆小推车。",
			"shape": "square", "tint": Color("#2d5066"), "tier": "silver",
			"icon_kind": "effect", "icon_ref": "res://assets/effects/lawn_mower.png", "accent": "slash"
		},
		{
			"id": "no_refresh", "title": "铁公鸡",
			"desc": "整轮通关且全程未在商店刷新过商品。",
			"shape": "pentagon", "tint": Color("#2e4f58"), "tier": "silver",
			"icon_kind": "passive", "icon_ref": "refresh_ticket", "accent": "slash"
		},
		{
			"id": "full_garden", "title": "满园春色",
			"desc": "单场战斗中草坪 45 格同时种满植物。",
			"shape": "hexagon", "tint": Color("#2d6639"), "tier": "silver",
			"icon_kind": "passive", "icon_ref": "five_flora", "accent": "spark"
		},
		{
			"id": "clutch_kill", "title": "压哨绝杀",
			"desc": "在僵尸距失守线不足半格时将其击杀且该行未触发推车。",
			"shape": "diamond", "tint": Color("#69243d"), "tier": "silver",
			"icon_kind": "passive", "icon_ref": "last_stand", "accent": "bolt"
		},
		{
			"id": "thorn_30", "title": "以牙还牙",
			"desc": "单轮用坚果反伤或积怨爆发累计击败 30 个敌人。",
			"shape": "pentagon", "tint": Color("#5d3e28"), "tier": "silver",
			"icon_kind": "passive", "icon_ref": "thorn_nut", "accent": "spark"
		},
		{
			"id": "winged_flawless", "title": "空军克星",
			"desc": "击败翼人 Boss 关，且翼人及其空投僵尸均未摧毁任何植物。",
			"shape": "diamond", "tint": Color("#255078"), "tier": "silver",
			"icon_kind": "zombie", "icon_ref": "winged", "accent": "crown"
		},
		{
			"id": "endless_night", "title": "不眠之夜",
			"desc": "在无尽守夜模式中坚持超过 10 分钟，或击败 5 只 Boss。",
			"shape": "hexagon", "tint": Color("#332c63"), "tier": "gold",
			"icon_kind": "passive", "icon_ref": "overtime_refusal", "accent": "crown"
		},
	])
	_cached = rows
	return _cached

static func by_id(id: String) -> Dictionary:
	for entry: Dictionary in catalog():
		if entry.id == id: return entry
	return {}

static func blank_stats() -> Dictionary:
	return {
		"used_active_items": false,
		"used_shovel": false,
		"planted_kinds": {},
		"total_coins_earned": 0,
		"max_passives_owned": 0,
		"max_fire_passives": 0,
		"max_ice_passives": 0,
		"peak_pea_rate": 1.0,
		"max_jalapeno_kills": 0,
		"max_cherry_kills": 0,
		"triggered_mower": false,
		"shop_refreshed": false,
		"full_garden_reached": false,
		"clutch_kill": false,
		"thorn_kills": 0,
		"winged_flawless": false,
		"endless_achieved": false,
	}

static func count_tag(passives: Dictionary, tag_ids: Array) -> int:
	var n := 0
	for id: String in tag_ids:
		if passives.has(id): n += 1
	return n

static func sync_passive_peaks(run: MintRun) -> void:
	if run == null: return
	var s: Dictionary = run.achievement_stats
	s["max_passives_owned"] = maxi(int(s.get("max_passives_owned", 0)), run.passives.size())
	s["max_fire_passives"] = maxi(int(s.get("max_fire_passives", 0)), count_tag(run.passives, FIRE_PASSIVES))
	s["max_ice_passives"] = maxi(int(s.get("max_ice_passives", 0)), count_tag(run.passives, ICE_PASSIVES))

static func evaluate(run: MintRun, battle: MintBattle, won: bool, already: Dictionary) -> Array[String]:
	var newly: Array[String] = []
	if run == null or run.used_developer: return newly
	sync_passive_peaks(run)
	var s: Dictionary = run.achievement_stats
	var is_endless := battle != null and battle.endless
	var campaign_win := won and not is_endless and run.level >= int(run.catalog.tuning.CAMPAIGN_LEVELS)
	var planted: Dictionary = s.get("planted_kinds", {})
	var check := func(id: String, ok: bool) -> void:
		if ok and not bool(already.get(id, false)) and id not in newly:
			newly.append(id)

	check.call("no_items", campaign_win and not bool(s.get("used_active_items", false)))
	check.call("no_shovel", campaign_win and not bool(s.get("used_shovel", false)))
	check.call("wealthy_8888", int(s.get("total_coins_earned", 0)) >= 8888)
	check.call("wholesaler_66", int(s.get("max_passives_owned", 0)) >= 66)
	check.call("fire_trio", int(s.get("max_fire_passives", 0)) >= 3)
	check.call("ice_trio", int(s.get("max_ice_passives", 0)) >= 3)
	check.call("pea_speed_7x", float(s.get("peak_pea_rate", 1.0)) >= PEA_SPEED_TARGET - 0.001)
	check.call("jalapeno_8", int(s.get("max_jalapeno_kills", 0)) >= 8)
	check.call("cherry_9", int(s.get("max_cherry_kills", 0)) >= 9)
	for pid: String in UNUSED_PLANT_TITLES:
		var in_initial := run.initial_loadout.is_empty() or pid in run.initial_loadout
		check.call("unused_" + pid, campaign_win and pid in run.plant_loadout and in_initial and not bool(planted.get(pid, false)))
	check.call("no_mower", campaign_win and not bool(s.get("triggered_mower", false)))
	check.call("no_refresh", campaign_win and not bool(s.get("shop_refreshed", false)))
	check.call("full_garden", bool(s.get("full_garden_reached", false)))
	check.call("clutch_kill", bool(s.get("clutch_kill", false)))
	check.call("thorn_30", int(s.get("thorn_kills", 0)) >= 30)
	check.call("winged_flawless", bool(s.get("winged_flawless", false)))
	var endless_ok := bool(s.get("endless_achieved", false))
	if is_endless and battle != null and (battle.now >= 600000.0 or battle.endless_bosses_defeated >= 5):
		endless_ok = true
	check.call("endless_night", endless_ok)
	return newly
