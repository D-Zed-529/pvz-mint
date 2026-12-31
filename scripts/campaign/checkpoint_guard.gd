extends RefCounted
## Check before the yard advertises a save or replaces a working file. Only
## require fields dereferenced unconditionally by the v5 reader. Older saves
## may omit the additions for new plants, boss actions and achievements.

static var definitions: MintCatalog

static func valid(data: Dictionary) -> bool:
	if data.get("version") != MintCheckpoint.VERSION or not data.get("run_state") is Dictionary:
		return false
	if definitions == null: definitions = MintCatalog.from_baseline()
	var run: Dictionary = data.run_state
	if not _index(run.get("level")) or run.level < 1 or not _number(run.get("coins")): return false
	if not _fields(run, ["passives", "active_items", "achievement_stats"], TYPE_DICTIONARY): return false
	if not _fields(run, ["plant_loadout", "initial_loadout", "boss_order", "boss_victories",
			"boss_intros_seen", "elite_levels_seen"], TYPE_ARRAY): return false
	if not _fields(run, ["tools_folded"], TYPE_BOOL): return false
	if not _numbers(run, ["battle_speed", "invested_coins", "mystery_trade_anchor", "free_purchase_max",
			"shop_refresh_count", "free_refreshes", "free_purchases"]): return false
	if not _fields(data, ["settlement"], TYPE_DICTIONARY) or not _numbers(data, ["base_item_slots"]): return false
	for key in ["seed", "rng"]:
		if data.has(key) and not (data[key] is int or (data[key] is String and data[key].is_valid_int())):
			return false
	for key in ["plant_loadout", "initial_loadout", "boss_order"]:
		for id: Variant in run.get(key, []):
			if not id is String: return false
	for id: Variant in run.get("passives", {}):
		if not _known(definitions.passives, id, run.passives[id]): return false
	for key: Variant in run.get("active_items", {}):
		if not key is String or key.count("|") != 1 or not _index(run.active_items[key]): return false
		if not _known(definitions.items, key.get_slice("|", 0), key.get_slice("|", 1)): return false
	# Obsolete reservations are filtered on import. Negative prices must
	# never be copied into a live shelf or included in the next reprice.
	var lock: Variant = run.get("locked_shop_offer")
	if lock != null and not (lock is Dictionary and (lock.is_empty() or MintRun.valid_offer_price(lock))): return false
	var locks: Variant = run.get("locked_shop_offers", [])
	if not _records(locks): return false
	for saved: Dictionary in locks:
		if not MintRun.valid_offer_price(saved): return false
	match data.get("scene"):
		"game": return data.get("battle") is Dictionary and _battle(data.battle)
		"shop": return data.get("shop") is Dictionary and _shop(data.shop)
	return false

static func _known(table: Dictionary, id: Variant, rarity: Variant) -> bool:
	return id is String and table.has(id) and rarity is String and rarity in table[id].rarities

static func _shop(shop: Dictionary) -> bool:
	if not shop.get("offers") is Dictionary or not shop.get("kind") is String \
			or not shop.get("key") is String or not shop.get("catalog_selected") is bool: return false
	for shelf: String in ["passives", "items"]:
		if not _records(shop.offers.get(shelf)): return false
		var table := definitions.items if shelf == "items" else definitions.passives
		for offer: Dictionary in shop.offers[shelf]:
			if offer.get("kind") != shelf.trim_suffix("s") or not MintRun.valid_offer_price(offer): return false
			if not _known(table, offer.get("id"), offer.get("rarity")): return false
	return true

static func _battle(battle: Dictionary) -> bool:
	if not battle.get("waves") is Dictionary or not battle.get("fire_lanes") is Dictionary: return false
	if not _fields(battle, ["cooldowns", "events", "elite_costs", "writer_prelude"], TYPE_DICTIONARY): return false
	if not _numbers(battle, ["now", "sun", "collected_sun", "plants_planted", "zombies_defeated"]): return false
	if not _fields(battle, ["free_seed_ids", "tombstones"], TYPE_ARRAY): return false
	for time: Variant in battle.get("cooldowns", {}).values():
		if not _number(time): return false
	for key: String in ["early_rows", "started_waves", "completed_waves", "warned_waves"]:
		if not battle.waves.get(key, []) is Array: return false
		for entry: Variant in battle.waves.get(key, []):
			if not _index(entry) or (key == "early_rows" and not _row(entry)): return false
	for stone: Variant in battle.get("tombstones", []):
		if not _cell(stone): return false
	for key: String in ["plants", "zombies", "projectiles", "suns"]:
		if not _records(battle.get(key)): return false
	if not _records(battle.get("mowers", [])): return false
	for mower: Dictionary in battle.get("mowers", []):
		if not _row(mower.get("row")) or not _number(mower.get("x")): return false
	var count: int = battle.zombies.size()
	var occupied := {}
	for plant: Dictionary in battle.plants:
		if not plant.get("id") is String or not _cell(plant.get("cell")): return false
		if not _fields(plant, ["bonus_passives"], TYPE_ARRAY): return false
		if not _fields(plant, ["front_ate_plant"], TYPE_BOOL): return false
		for id: Variant in plant.get("bonus_passives", []):
			if not id is String: return false
		if not _numbers(plant, ["health", "max_health", "shield", "ready_at", "rear_chomp_ready_at", "shroom_sun_ms",
				"front_chomp_bite_at", "rear_chomp_bite_at"]): return false
		for key: String in ["front_chomp_sweep", "rear_chomp_sweep"]:
			if plant.has(key) and not _sweep(plant[key], count): return false
		var cell := Vector2i(plant.cell[0], plant.cell[1])
		if occupied.has(cell): return false
		occupied[cell] = true
	for zombie: Dictionary in battle.zombies:
		if not _actor(zombie) or not zombie.get("followers") is Dictionary or not zombie.has("blocked"): return false
		if not _source(zombie.blocked) or not _source(zombie.get("burn_source_cell")): return false
		if zombie.has("release_group"):
			var group: Variant = zombie.release_group
			if not group is Dictionary or not _index(group.get("index")) or not group.get("id") is String \
					or not _cell(group.get("cell")): return false
		for link: Variant in zombie.followers.values():
			if link is Dictionary:
				if not _actor(link): return false
			elif not _index(link) or link >= count: return false
	for shot: Dictionary in battle.projectiles:
		if not shot.get("hits") is Array or not _number(shot.get("amount")) or not _row(shot.get("row")): return false
		if not _source(shot.get("source_cell")) or not _source(shot.get("orbit_cell")): return false
		for key: String in ["position", "velocity", "origin", "landing"]:
			if not _pair(shot.get(key)): return false
		for hit: Variant in shot.hits:
			if hit != null and (not _index(hit) or hit >= count): return false
	for drop: Dictionary in battle.suns:
		if not _fields(drop, ["small"], TYPE_BOOL): return false
		if not _pair(drop.get("position")) or not _number(drop.get("value")) or not _number(drop.get("target_y")): return false
	return true

static func _actor(actor: Dictionary) -> bool:
	return actor.get("id") is String and _row(actor.get("row")) and _numbers(actor, ["x", "life", "max_life", "speed"])

static func _sweep(value: Variant, count: int) -> bool:
	if not value is Dictionary: return false
	if value.is_empty(): return true
	var names := ["start", "far", "reach", "damage", "mouth_x"]
	if not value.has_all(names) or not _numbers(value, names) or not value.get("targets") is Array: return false
	for flag: String in ["pressure", "ate", "out_done"]:
		if not value.get(flag) is bool: return false
	for target: Variant in value.targets:
		if not _index(target) or target >= count: return false
	return true

static func _source(value: Variant) -> bool:
	return value == null or _cell(value)

static func _fields(record: Dictionary, keys: Array, kind: int) -> bool:
	for key in keys:
		if record.has(key) and typeof(record[key]) != kind:
			return false
	return true


static func _numbers(record: Dictionary, keys: Array) -> bool:
	for key in keys:
		if record.has(key) and not _number(record[key]):
			return false
	return true


static func _number(value: Variant) -> bool:
	return value is int or (value is float and is_finite(value))


static func _pair(value: Variant) -> bool:
	return value is Array and value.size() == 2 and _number(value[0]) and _number(value[1])


static func _index(value: Variant) -> bool:
	# The JSON importer also returns floats for whole numbers.
	return _number(value) and value >= 0 and floor(value) == value


static func _row(value: Variant) -> bool:
	return _index(value) and value < definitions.tuning.GRID_ROWS


static func _cell(value: Variant) -> bool:
	return _pair(value) and _index(value[0]) and value[0] < definitions.tuning.GRID_COLS and _row(value[1])


static func _records(value: Variant) -> bool:
	if not value is Array:
		return false
	for record in value:
		if not record is Dictionary:
			return false
	return true
