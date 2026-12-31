extends RefCounted
class_name MintRun
## Owns everything that crosses level boundaries. A battle owns its own clock and actors.
signal coins_changed(delta: int)
signal trinity_granted(abilities: Array[Dictionary])

const ELITE := preload("res://scripts/campaign/elite_levels.gd")
var elite_intro_seen := false
var elite_levels_seen: Array[int] = []
var fate_intro_seen := false
# An older run keeps its original three-elite order after a game update.
var fate_in_pool := true
var migration_in_pool := true
var vault_party_in_pool := true
var mystery_trade_anchor := 11
var battle_speed := 1.0
var tools_folded := false
var in_endless := false

var catalog: MintCatalog
var rng := RandomNumberGenerator.new()
var level := 1
var boss_victories: Array[int] = []
var boss_intros_seen: Array[int] = []
const WISDOM := preload("res://scripts/campaign/wisdom.gd")
var first_wisdom_leaf := false
var wisdom: Dictionary = {}
var wisdom_enabled := false

func apply_wisdom(flags: Dictionary) -> void:
	wisdom_enabled = true
	wisdom = WISDOM.effects(flags)
	first_wisdom_leaf = int(wisdom.purple) > 0
	while locked_shop_offers.size() > shop_lock_capacity(): locked_shop_offers.pop_front()

func wisdom_can_draw(id: String, rarity: String) -> bool:
	if not wisdom_enabled or rarity != "gold": return true
	# Only an exclusively gold passive is gated by Wisdom. Gold upgrades of
	# multi-rarity families are ordinary offers, even in old profiles.
	if catalog.passives.get(id, {}).get("rarities", []) != ["gold"]: return true
	return bool(wisdom.abilities.get(id, false))

func boss_sun_bonus() -> int:
	return int(wisdom.get("sun", 0)) if boss_for_level() != "" else 0

func harvest_token() -> String:
	return str(rng.seed)
var plant_loadout: Array
var initial_loadout: Array = []
var used_developer := false
var _loading_state := false
var coins := 0:
	set(value):
		var delta := value - coins
		coins = value
		if delta > 0 and not _loading_state:
			achievement_stats["total_coins_earned"] = int(achievement_stats.get("total_coins_earned", 0)) + delta
		if delta != 0: coins_changed.emit(delta)
var passives: Dictionary
var active_items: Dictionary
var base_item_slots := 2
var invested_coins := 0
# A covered passive stays out of this run even if Alloy is later sold.
var alloy_splash_retired := false
var boss_order: Array
var shop_refresh_count := 0
var free_refreshes := 0
var free_purchases := 0
var shop_sale_available := false
var achievement_stats: Dictionary = MintAchievements.blank_stats()
var locked_shop_offers: Array[Dictionary] = []
# Read-only first lock for callers written against the old single-lock interface.
var locked_shop_offer: Dictionary:
	get: return {} if locked_shop_offers.is_empty() else locked_shop_offers.front()

func _init(definitions: MintCatalog, seed_value: int = -1) -> void:
	catalog = definitions
	if seed_value >= 0:
		rng.seed = seed_value
	reset()

func reset() -> void:
	level = 1
	boss_victories.clear()
	boss_intros_seen.clear()
	elite_levels_seen.clear()
	elite_intro_seen = false
	fate_intro_seen = false
	fate_in_pool = true
	migration_in_pool = true
	vault_party_in_pool = true
	mystery_trade_anchor = 11
	battle_speed = 1.0
	tools_folded = false
	in_endless = false
	plant_loadout = catalog.tuning.DEFAULT_PLANT_LOADOUT.duplicate()
	initial_loadout = plant_loadout.duplicate()
	used_developer = false
	_loading_state = true
	coins = catalog.tuning.INITIAL_COINS
	_loading_state = false
	passives = {}
	active_items = {}
	base_item_slots = 2
	invested_coins = 0
	alloy_splash_retired = false
	achievement_stats = MintAchievements.blank_stats()
	var available: Array = catalog.tuning.BOSS_TYPES.duplicate()
	boss_order = []
	for i in catalog.tuning.BOSS_LEVELS.size():
		boss_order.append(available.pop_at(rng.randi_range(0, available.size() - 1)))
	shop_refresh_count = 0
	free_refreshes = 0
	free_purchases = 0
	shop_sale_available = false
	locked_shop_offers.clear()

func item_slot_count() -> int:
	return base_item_slots + int(passive_value("prepared_bag"))

# Display-only order: highest rarity first, with stable acquisition order within each tier.
func passive_ids_by_quality() -> Array[String]:
	var ordered: Array[String] = []
	for tier in range(catalog.rarities.size() - 1, -1, -1):
		for id: String in passives:
			if passives[id] == catalog.rarities[tier]: ordered.append(id)
	return ordered

func passive_value(id: String, default: Variant = 0) -> Variant:
	if passives.has(id):
		return catalog.value(catalog.passives[id], passives[id])
	return default

func has_passive(id: String) -> bool:
	return passives.has(id)

# Resolve conditional firing roles from current ownership; never cache a class across sales/trades.
func is_projectile_plant(id: String) -> bool:
	return catalog.is_projectile_plant(id, passives)

func has_projectile_loadout() -> bool:
	return plant_loadout.any(is_projectile_plant)

func boss_for_level(at_level: int = 0) -> String:
	var which: int = catalog.tuning.BOSS_LEVELS.find(level if at_level == 0 else at_level)
	return boss_order[which] if which >= 0 else ""

func elite_for_level(at_level: int = 0) -> String:
	var index: int = ELITE.LEVELS.find(level if at_level == 0 else at_level)
	return ELITE.order(rng.seed, fate_in_pool, migration_in_pool, vault_party_in_pool)[index] if index >= 0 else ""

func generate_elite_passive_offers(count: int) -> Array:
	# Sample the eligible purple pool itself; there is no filler at any rarity.
	var eligible := []
	for id: String in catalog.passives:
		var previous_rank: int = catalog.rarities.find(passives.get(id, ""))
		if previous_rank < catalog.rarities.find("purple") and wisdom_can_draw(id, "purple") and can_offer_passive(id, "purple"):
			eligible.append(id)
	var offers := []
	while offers.size() < count and not eligible.is_empty():
		var id: String = eligible.pop_at(rng.randi_range(0, eligible.size() - 1))
		offers.append({"id": id, "rarity": "purple"})
	return offers

func has_valid_loadout(ids: Array) -> bool:
	if ids.size() != catalog.tuning.PLANT_LOADOUT_SIZE:
		return false
	var seen := {}
	for id in ids:
		if not catalog.plants.has(id) or seen.has(id):
			return false
		seen[id] = true
	return true

func _compatible_conflict(id: String, other: String) -> bool:
	return has_passive("ice_fire") and (
		(id == "fire_pea" and other == "ice_pea") or
		(id == "ice_pea" and other == "fire_pea"))

func _alloy_blocks_splash() -> bool:
	return alloy_splash_retired or has_passive("alloy_watermelon")

func _alloy_overrides_offer(offer: Dictionary) -> bool:
	return offer.get("kind") == "passive" and offer.get("id") == "splash_watermelon" and _alloy_blocks_splash()

func _drop_alloy_covered_passive() -> void:
	if not _alloy_blocks_splash(): return
	passives.erase("splash_watermelon")
	for i in range(locked_shop_offers.size() - 1, -1, -1):
		if _alloy_overrides_offer(locked_shop_offers[i]):
			locked_shop_offers.remove_at(i)

func has_required_plant(id: String) -> bool:
	var def: Dictionary = catalog.passives[id]
	return not def.has("requires_plant") or def.requires_plant in plant_loadout

func can_offer_passive(id: String, rarity: String) -> bool:
	return has_required_plant(id) and _can_grant_passive(id, rarity)

# v5 may already have rolled a single-plant offer without that plant. Honor
# existing rewards, trades and reservations, while filtering all new draws.
func _can_grant_passive(id: String, rarity: String) -> bool:
	var def: Dictionary = catalog.passives[id]
	if id == "splash_watermelon" and _alloy_blocks_splash(): return false
	if not wisdom_can_draw(id, rarity): return false
	if id == "ice_fire" and has_passive("ice_pea") == has_passive("fire_pea"): return false
	if rarity not in def.rarities or (id == "double_pea" and has_passive("gatling_pea")):
		return false
	if def.get("requires_projectile_plant", false) and not has_projectile_loadout():
		return false
	for plant in catalog.passive_plants.get(id, []):
		if plant not in plant_loadout:
			return false
	if def.has("requires_any_plant") and not def.requires_any_plant.any(func(plant: String) -> bool: return plant in plant_loadout):
		return false
	if def.has("requires") and not has_passive(def.requires):
		return false
	if def.has("requires_any"):
		if not def.requires_any.any(func(req: String) -> bool:
			return has_passive(req) and catalog.passive_plants.get(req, []).all(func(plant: String) -> bool: return plant in plant_loadout)
		):
			return false
	for conflict: String in def.get("conflicts", []):
		if has_passive(conflict) and not _compatible_conflict(id, conflict):
			return false
	return not passives.has(id) or id == "trinity" or (
		catalog.rarities.find(rarity) > catalog.rarities.find(passives[id]))

func _weighted(values: Array, weights: PackedFloat32Array) -> Variant:
	return values[rng.rand_weighted(weights)]

func passive_rarity_weights() -> PackedFloat32Array:
	var weights := PackedFloat32Array()
	var total := 0.0
	for rarity in catalog.rarities:
		var weight := float(catalog.rarity_weights[rarity])
		weights.append(weight)
		total += weight
	if level % 2 == 1 and (first_wisdom_leaf or not wisdom.is_empty()):
		var white: int = catalog.rarities.find("white")
		var purple: int = catalog.rarities.find("purple")
		var gold: int = catalog.rarities.find("gold")
		if white >= 0 and purple >= 0 and gold >= 0:
			var purple_shift := minf(weights[white], total * 0.01 * int(wisdom.get("purple", int(first_wisdom_leaf))))
			weights[white] -= purple_shift
			weights[purple] += purple_shift
			var gold_shift := minf(weights[white], total * 0.01 * int(wisdom.get("gold", 0)))
			weights[white] -= gold_shift
			weights[gold] += gold_shift
	return weights

func _weighted_rarity() -> String:
	return _weighted(catalog.rarities, passive_rarity_weights())


func generate_passive_offers(count: int = 3, forced_rarity: String = "") -> Array:
	var candidates := {}
	for rarity: String in catalog.rarities:
		if forced_rarity != "" and rarity != forced_rarity:
			continue
		candidates[rarity] = []
		for id: String in catalog.passives:
			if wisdom_can_draw(id, rarity) and can_offer_passive(id, rarity):
				candidates[rarity].append(id)
	var offers := []
	var used := {}
	for attempt in 500:
		if offers.size() >= count or candidates.is_empty():
			break
		var rarity: String = forced_rarity if forced_rarity != "" else _weighted_rarity()
		var ids: Array = candidates[rarity]
		if ids.is_empty():
			continue
		var id: String = ids[rng.randi_range(0, ids.size() - 1)]
		if used.has(id):
			continue
		offers.append({"id": id, "rarity": rarity})
		used[id] = true
	return offers

func acquire_passive(id: String, rarity: String, reserved_picks: Dictionary = {}) -> bool:
	if not _can_grant_passive(id, rarity):
		return false
	var def: Dictionary = catalog.passives[id]
	if def.has("replaces"):
		passives.erase(def.replaces)
	for conflict: String in def.get("conflicts", []):
		if not _compatible_conflict(id, conflict):
			passives.erase(conflict)
	var previous: String = passives.get(id, "")
	if id != "trinity" or catalog.rarities.find(previous) <= catalog.rarities.find(rarity):
		passives[id] = rarity
	match id:
		"alloy_watermelon":
			alloy_splash_retired = true
			_drop_alloy_covered_passive()
		"trinity":
			var lower: String = catalog.rarities[catalog.rarities.find(rarity) - 1]
			var used := reserved_picks.duplicate()
			var granted: Array[Dictionary] = []
			for i in 3:
				var eligible: Array = catalog.passives.keys().filter(
					func(key: String) -> bool:
						# Preserve both manual picks and earlier grants on this receipt.
						return (key != "trinity" and not used.has(key)
							and not used.has(catalog.passives[key].get("replaces", ""))
							and can_offer_passive(key, lower)))
				if eligible.is_empty():
					break
				var chosen: String = eligible[rng.randi_range(0, eligible.size() - 1)]
				used[chosen] = true
				if acquire_passive(chosen, lower):
					granted.append({"id": chosen, "rarity": lower})
			trinity_granted.emit(granted)
		"ice_fire":
			if has_passive("fire_pea") and not has_passive("ice_pea"):
				passives.ice_pea = "gold"
			elif has_passive("ice_pea") and not has_passive("fire_pea"):
				passives.fire_pea = "gold"
		"refresh_ticket", "free_purchase":
			var old_quota := int(catalog.value(def, previous)) if previous in def.rarities else 0
			var additional := maxi(0, int(passive_value(id)) - old_quota)
			# Add only the upgrade difference; spent benefits stay spent in this shop.
			if id == "refresh_ticket": free_refreshes = mini(free_refreshes, old_quota) + additional
			else: free_purchases = mini(free_purchases, old_quota) + additional
		"trade_genius":
			# The first purchase can be used in this same shop; upgrading cannot
			# renew that shop's one sale once it has already been used.
			if previous.is_empty(): shop_sale_available = true
		"financial_expert":
			invested_coins += coins
			coins = 0
	MintAchievements.sync_passive_peaks(self)
	return true

func item_key(id: String, rarity: String) -> String:
	return "%s|%s" % [id, rarity]

func add_item(id: String, rarity: String, count: int = 1) -> bool:
	var key := item_key(id, rarity)
	if not active_items.has(key) and active_items.size() >= item_slot_count():
		return false
	active_items[key] = int(active_items.get(key, 0)) + count
	return true

func consume_item(key: String) -> bool:
	var count: int = int(active_items.get(key, 0))
	if count <= 0:
		return false
	if count == 1:
		active_items.erase(key)
	else:
		active_items[key] = count - 1
	return true

func kill_coin_reward(base: int) -> int:
	return maxi(0, base) + int(passive_value("coin_expert"))

func effective_plant_sun_cost(plant: String, base: int) -> int:
	var discount := 0
	if plant == "starfruit": discount = int(passive_value("cheap_starfruit"))
	elif plant == "coffee_shroom": discount = int(passive_value("free_shroom"))
	return maxi(0, base - discount)

func sun_coin_reward_cap() -> int:
	return int(catalog.tuning.SUN_COIN_REWARD_CAP) + int(passive_value("sun_savings"))

func calculate_level_settlement(remaining_sun: int) -> Dictionary:
	return {
		"sun_coins": mini(floori(remaining_sun / float(catalog.tuning.SUN_TO_COIN_RATE)),
			sun_coin_reward_cap()),
		"finance_coins": int(invested_coins * float(passive_value("financial_expert"))),
		"collector_coins": int(passive_value("sun_collector")) if remaining_sun >= 3000 else 0
	}

func settle_level(remaining_sun: int) -> Dictionary:
	var settlement := calculate_level_settlement(remaining_sun)
	coins += settlement.sun_coins + settlement.finance_coins + settlement.collector_coins
	return settlement

func effective_price(base: float) -> int:
	var price := base * (1.2 if has_passive("supermarket") else 1.0)
	return maxi(1, ceili(price * (1.0 - float(passive_value("membership_card")))))

func wisdom_offer_price(base: float) -> int:
	var price := effective_price(base)
	return maxi(1, floori(price * (100 - int(wisdom.get("shop", 0))) / 100.0))

func roll_shop_offer(kind: String, excluded: Dictionary = {}) -> Dictionary:
	var defs := catalog.passives if kind == "passive" else catalog.items
	var candidates := []
	var weights := PackedFloat32Array()
	for id: String in defs:
		for rarity: String in defs[id].rarities:
			if excluded.has(item_key(id, rarity)):
				continue
			if kind == "passive" and (not wisdom_can_draw(id, rarity) or not can_offer_passive(id, rarity)):
				continue
			candidates.append({"kind": kind, "id": id, "rarity": rarity})
			weights.append(catalog.rarity_weights[rarity])
	if candidates.is_empty():
		return {}
	var offer: Dictionary = _weighted(candidates, weights)
	var prices: Dictionary = catalog.passive_prices if kind == "passive" else catalog.item_prices
	var bounds: Array = prices[offer.rarity]
	offer.base_price = rng.randi_range(bounds[0], bounds[1])
	offer.price = wisdom_offer_price(offer.base_price)
	return offer

func same_offer(offer: Dictionary, other: Dictionary) -> bool:
	return not offer.is_empty() and not other.is_empty() and offer.get("kind") == other.get("kind") \
		and offer.get("id") == other.get("id") and offer.get("rarity") == other.get("rarity")

func shop_lock_capacity() -> int:
	return 1 + clampi(int(wisdom.get("shop_locks", 0)), 0, 3)

func _shop_lock_index(offer: Dictionary) -> int:
	for i in locked_shop_offers.size():
		if same_offer(offer, locked_shop_offers[i]): return i
	return -1

func is_shop_offer_locked(offer: Dictionary) -> bool:
	return _shop_lock_index(offer) >= 0

func toggle_shop_lock(offer: Dictionary) -> bool:
	var previous := _shop_lock_index(offer)
	if previous >= 0:
		locked_shop_offers.remove_at(previous)
		return false
	if offer.get("sold", false) or not _valid_shop_lock(offer): return false
	# Preserve the original right-click behavior at capacity. Retire the oldest
	# reservation, never the rest of the shop's locks.
	while locked_shop_offers.size() >= shop_lock_capacity(): locked_shop_offers.pop_front()
	var locked := offer.duplicate()
	locked.erase("sold")
	locked_shop_offers.append(locked)
	return true

static func valid_offer_price(offer: Dictionary) -> bool:
	# Zero is legal for a free listing. Shop currency has no fractions.
	if not offer.has("price"): return false
	for key in ["price", "base_price"]:
		if not offer.has(key): continue
		var amount: Variant = offer[key]
		if not (amount is int or amount is float) or not is_finite(amount) or amount < 0 or floor(amount) != amount:
			return false
	return true

func _valid_shop_lock(locked: Dictionary) -> bool:
	if _alloy_overrides_offer(locked): return false
	var kind: String = str(locked.get("kind", ""))
	if kind not in ["item", "passive"] or not valid_offer_price(locked): return false
	var definitions := catalog.passives if kind == "passive" else catalog.items
	var id: String = str(locked.get("id", ""))
	if not definitions.has(id) or locked.get("rarity", "") not in definitions[id].rarities: return false
	return kind != "passive" or not definitions[id].get("requires_projectile_plant", false) or has_projectile_loadout()

func reprice_shop_offers(offers: Dictionary) -> void:
	for row: Array in offers.values():
		for offer: Dictionary in row:
			if not offer.get("sold", false) and offer.has("base_price"):
				offer.price = wisdom_offer_price(offer.base_price)
	for locked in locked_shop_offers:
		if locked.has("base_price"): locked.price = wisdom_offer_price(locked.base_price)

func mark_developer_used() -> void:
	used_developer = true

func enter_shop() -> void:
	shop_refresh_count = 0
	free_refreshes = int(passive_value("refresh_ticket"))
	free_purchases = int(passive_value("free_purchase"))
	shop_sale_available = has_passive("trade_genius")

func generate_shop() -> Dictionary:
	var count := 3 + int(passive_value("supermarket"))
	var passive_row := []
	var item_row := []
	var used := {}
	var remaining_locks: Array[Dictionary] = []
	for locked in locked_shop_offers:
		if not _valid_shop_lock(locked): continue
		# A reward between shops can change the price of a reservation.
		if locked.has("base_price"): locked.price = wisdom_offer_price(locked.base_price)
		if locked.kind == "passive":
			if used.has(locked.id) or not _can_grant_passive(locked.id, locked.rarity): continue
			passive_row.append(locked.duplicate())
			used[locked.id] = true
		else:
			item_row.append(locked.duplicate())
		remaining_locks.append(locked)
	locked_shop_offers = remaining_locks
	# A heavily reserved category can display a fourth listing without adding
	# any unrelated inventory. Never discard a reservation to meet base stock.
	for attempt in 500:
		if passive_row.size() >= count:
			break
		var offer := roll_shop_offer("passive")
		if offer.is_empty():
			break
		if not used.has(offer.id):
			passive_row.append(offer)
			used[offer.id] = true
	var item_ids := {}
	for item: Dictionary in item_row:
		item_ids[item_key(item.id, item.rarity)] = true
	while item_row.size() < count:
		var offer := roll_shop_offer("item", item_ids)
		if offer.is_empty():
			break
		item_row.append(offer)
		item_ids[item_key(offer.id, offer.rarity)] = true
	return {"passives": passive_row, "items": item_row}

func refresh_cost() -> int:
	return 0 if free_refreshes > 0 else int(level * 2.5) * (1 << shop_refresh_count)

func pay_refresh() -> bool:
	var cost := refresh_cost()
	if free_refreshes > 0:
		free_refreshes -= 1
		achievement_stats["shop_refreshed"] = true
		return true
	if coins < cost:
		return false
	coins -= cost
	shop_refresh_count += 1
	achievement_stats["shop_refreshed"] = true
	return true

func shop_purchase_price(offer: Dictionary) -> int:
	return 0 if has_passive("free_purchase") else int(offer.price)

func shop_purchase_block(offer: Dictionary) -> String:
	if not valid_offer_price(offer): return "价格异常"
	if _alloy_overrides_offer(offer): return "已被合金西瓜覆盖"
	if offer.get("sold", false):
		return "已售出"
	if has_passive("free_purchase") and free_purchases <= 0:
		return "免费用完"
	if coins < shop_purchase_price(offer):
		return "金币不足"
	if offer.kind == "item":
		if not active_items.has(item_key(offer.id, offer.rarity)) and active_items.size() >= item_slot_count():
			return "道具栏已满"
	elif catalog.passives[offer.id].get("requires_projectile_plant", false) and not has_projectile_loadout():
		return "当前阵容没有发射类植物"
	elif not _can_grant_passive(offer.id, offer.rarity):
		return "无法获得"
	return ""

func buy_offer(offer: Dictionary) -> bool:
	if shop_purchase_block(offer) != "":
		return false
	var free_mode := has_passive("free_purchase")
	coins -= shop_purchase_price(offer)
	if offer.kind == "item":
		add_item(offer.id, offer.rarity)
	else:
		acquire_passive(offer.id, offer.rarity)
	if free_mode:
		free_purchases -= 1
	var reservation := _shop_lock_index(offer)
	if reservation >= 0: locked_shop_offers.remove_at(reservation)
	return true

func can_remove_passive(id: String) -> String:
	if id == "prepared_bag" and active_items.size() > base_item_slots:
		return "背包道具超过默认容量，请先使用或丢弃多余道具"
	for other: String in passives.keys():
		if other == id or not catalog.passives.has(other): continue
		var def: Dictionary = catalog.passives[other]
		if def.get("requires", "") == id and def.get("replaces", "") != id:
			return "已拥有的「%s」依赖该能力，无法移除" % def.name
		if def.has("requires_any") and id in def.requires_any:
			var still_satisfied: bool = def.requires_any.any(func(key: String) -> bool: return key != id and passives.has(key))
			if not still_satisfied:
				return "已拥有的「%s」依赖该能力，无法移除" % def.name
		if other == "ice_fire" and id in ["ice_pea", "fire_pea"]:
			return "已拥有的「%s」依赖该能力，无法移除" % def.name
	return ""

func remove_passive(id: String) -> void:
	passives.erase(id)
	match id:
		"refresh_ticket": free_refreshes = 0
		"free_purchase": free_purchases = 0
		"trade_genius": shop_sale_available = false

func sell_owned(kind: String, key: String) -> int:
	if not shop_sale_available or not has_passive("trade_genius"):
		return 0
	var bounds: Array
	var count := 1
	var price: int
	if kind == "passive":
		if key == "trade_genius" or not passives.has(key) or can_remove_passive(key) != "":
			return 0
		bounds = catalog.passive_prices[passives[key]]
		price = effective_price((bounds[0] + bounds[1]) / 2.0)
		remove_passive(key)
	else:
		if not active_items.has(key):
			return 0
		bounds = catalog.item_prices[key.get_slice("|", 1)]
		count = int(active_items[key])
		price = effective_price((bounds[0] + bounds[1]) / 2.0)
		active_items.erase(key)
	var gained := int(price * count * float(passive_value("trade_genius")))
	coins += gained
	shop_sale_available = false
	return gained

func to_dict() -> Dictionary:
	return {
		"level": level, "plant_loadout": plant_loadout.duplicate(),
		"initial_loadout": (initial_loadout if not initial_loadout.is_empty() else plant_loadout).duplicate(),
		"used_developer": used_developer, "coins": coins,
		"passives": passives.duplicate(), "active_items": active_items.duplicate(),
		"alloy_splash_retired": _alloy_blocks_splash(),
		"boss_victories": boss_victories.duplicate(),
		"boss_intros_seen": boss_intros_seen.duplicate(),
		"elite_intro_seen": elite_intro_seen,
		"elite_levels_seen": elite_levels_seen.duplicate(),
		"fate_intro_seen": fate_intro_seen, "fate_in_pool": fate_in_pool, "migration_in_pool": migration_in_pool, "vault_party_in_pool": vault_party_in_pool,
		"mystery_trade_anchor": mystery_trade_anchor, "battle_speed": battle_speed, "tools_folded": tools_folded,
		"invested_coins": invested_coins, "boss_order": boss_order.duplicate(),
		"shop_refresh_count": shop_refresh_count, "free_refreshes": free_refreshes,
		"free_purchases": free_purchases, "free_purchase_max": int(passive_value("free_purchase")),
		"shop_sale_available": shop_sale_available,
		"achievement_stats": achievement_stats.duplicate(true),
		"locked_shop_offer": null if locked_shop_offer.is_empty() else locked_shop_offer.duplicate(),
		"locked_shop_offers": locked_shop_offers.duplicate(true)
	}

func load_dict(data: Dictionary) -> void:
	level = int(data.get("level", 1))
	elite_intro_seen = bool(data.get("elite_intro_seen", false))
	fate_intro_seen = bool(data.get("fate_intro_seen", false))
	elite_levels_seen.clear()
	var elite_intros: Variant = data.get("elite_levels_seen", [])
	if elite_intros is Array:
		for stage: Variant in elite_intros:
			if (stage is int or stage is float) and int(stage) in ELITE.LEVELS and int(stage) not in elite_levels_seen:
				elite_levels_seen.append(int(stage))
	fate_in_pool = bool(data.get("fate_in_pool", false))
	migration_in_pool = bool(data.get("migration_in_pool", false))
	vault_party_in_pool = bool(data.get("vault_party_in_pool", false))
	mystery_trade_anchor = clampi(int(data.get("mystery_trade_anchor", 11)), 11, 31)
	tools_folded = bool(data.get("tools_folded", false))
	var saved_speed := float(data.get("battle_speed", 1.0))
	battle_speed = saved_speed if saved_speed in [1.0, 1.5, 2.0] else 1.0
	boss_intros_seen.clear()
	var intros: Variant = data.get("boss_intros_seen", [])
	if intros is Array:
		for stage: Variant in intros:
			if (stage is int or stage is float) and int(stage) in catalog.tuning.BOSS_LEVELS and int(stage) not in boss_intros_seen:
				boss_intros_seen.append(int(stage))
	boss_victories.clear()
	var victories: Variant = data.get("boss_victories", [])
	if victories is Array:
		for stage: Variant in victories:
			if (stage is int or stage is float) and int(stage) in catalog.tuning.BOSS_LEVELS and int(stage) <= level and int(stage) not in boss_victories:
				boss_victories.append(int(stage))
	plant_loadout = data.get("plant_loadout", catalog.tuning.DEFAULT_PLANT_LOADOUT).duplicate()
	var saved_initial: Variant = data.get("initial_loadout")
	initial_loadout = saved_initial.duplicate() if saved_initial is Array and not saved_initial.is_empty() else plant_loadout.duplicate()
	used_developer = bool(data.get("used_developer", false))
	_loading_state = true
	coins = int(data.get("coins", 0))
	_loading_state = false
	passives = data.get("passives", {}).duplicate()
	var saved_stats: Variant = data.get("achievement_stats")
	achievement_stats = MintAchievements.blank_stats()
	if saved_stats is Dictionary:
		for k: String in saved_stats:
			achievement_stats[k] = saved_stats[k].duplicate(true) if saved_stats[k] is Dictionary else saved_stats[k]
	MintAchievements.sync_passive_peaks(self)
	alloy_splash_retired = bool(data.get("alloy_splash_retired", false)) or has_passive("alloy_watermelon")
	# Older checkpoints could own both; keep the alloy, never restore its dead offer.
	_drop_alloy_covered_passive()
	active_items = data.get("active_items", {}).duplicate()
	invested_coins = int(data.get("invested_coins", 0))
	var order: Array = data.get("boss_order", [])
	boss_order = order.duplicate() if order.size() == catalog.tuning.BOSS_LEVELS.size() else catalog.tuning.BOSS_TYPES.slice(0, 3)
	shop_refresh_count = int(data.get("shop_refresh_count", 0))
	free_refreshes = clampi(int(data.get("free_refreshes", 0)), 0, int(passive_value("refresh_ticket")))
	free_purchases = 0
	if has_passive("free_purchase") and data.has("free_purchases"):
		var current_quota := int(passive_value("free_purchase"))
		# Old runs had half the allowance. Keep the number already spent in a resumed shop.
		var old_quota := int(data.get("free_purchase_max", current_quota / 2))
		free_purchases = clampi(int(data.free_purchases) + current_quota - old_quota, 0, current_quota)
	shop_sale_available = bool(data.get("shop_sale_available", false))
	locked_shop_offers.clear()
	var saved_locks: Variant = data.get("locked_shop_offers")
	var previous: Variant = data.get("locked_shop_offer")
	var reservations: Array = saved_locks if saved_locks is Array else ([previous] if previous is Dictionary else [])
	for candidate: Variant in reservations:
		if candidate is Dictionary and _valid_shop_lock(candidate) and not is_shop_offer_locked(candidate):
			var offer: Dictionary = candidate.duplicate()
			offer.erase("sold")
			locked_shop_offers.append(offer)
			if locked_shop_offers.size() == 4: break


