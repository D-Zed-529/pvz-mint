extends MintSaveSlots
class_name MintBackyards
## Durable profile; battle/shop snapshots keep the original v5 checkpoint format.
## New files never overwrite an earlier 0.3.2/0.3.3 slot_N.json.

const WISDOM := preload("res://scripts/campaign/wisdom.gd")
const SCHEMA := 1
const FIRST_WISDOM_LEAF := "xin_ya"
# These two multi-rarity abilities briefly had mistaken paid gold leaves.
const RETIRED_WISDOM_LEAVES := {"butter_splash": 3, "sunflower_seed_barrage": 3}
const NAMES := ["薄荷", "金盏", "月见"]
var yard_directory: String

func _init(legacy: String = "user://saves", yards: String = "user://backyards") -> void:
	super(legacy)
	yard_directory = yards

func yard_path(index: int) -> String:
	return yard_directory.path_join("yard_%d.json" % index)

static func checkpoint_ok(data: Dictionary) -> bool:
	var rs: Variant = data.get("run_state")
	if data.get("version") != MintCheckpoint.VERSION or not rs is Dictionary: return false
	var level: Variant = rs.get("level", 0)
	if not (level is int or level is float) or level < 1: return false
	if data.get("scene") == "game":
		return data.get("battle") is Dictionary and data.battle.get("waves") is Dictionary
	return data.get("scene") == "shop" and data.get("shop") is Dictionary and data.shop.get("offers") is Dictionary

func _blank(index: int) -> Dictionary:
	return {"schema": SCHEMA, "name": NAMES[index - 1], "growth": {"points": 0, "unlocks": {}},
		"history": {"highest_level": 0, "clears": 0}, "campaign": {}}

func load_yard(index: int) -> Dictionary:
	if index < 1 or index > COUNT: return {}
	var dst := yard_path(index)
	if FileAccess.file_exists(dst):
		var record := read_path(dst)
		if record.get("schema") != SCHEMA or not record.get("name") is String or not record.get("growth") is Dictionary \
				or not record.get("history") is Dictionary or not record.get("campaign") is Dictionary:
			return {}
		var bank: Variant = record.growth.get("points")
		var peak: Variant = record.history.get("highest_level")
		var wins: Variant = record.history.get("clears")
		if not bank is int or not peak is int or not wins is int or bank < 0 or peak < 0 or wins < 0:
			return {}
		if not record.campaign.is_empty() and not checkpoint_ok(record.campaign): return {}
		if _refund_retired_wisdom(record):
			# Persist the refund and deletion in a single atomic yard write. If disk
			# access fails, future reads of the unchanged record compute the same
			# refund, rather than stacking it; the next successful save commits it.
			if _persist(index, record) != OK: push_warning("Unable to persist retired Wisdom leaf refund")
		return record
	var yard := _blank(index)
	if FileAccess.file_exists(path(index)):
		var previous := super.read(index)
		if not checkpoint_ok(previous): return {}
		yard.campaign = previous
		yard.history.highest_level = int(previous.run_state.level)
	return yard

static func _refund_retired_wisdom(yard: Dictionary) -> bool:
	var flags: Variant = yard.growth.get("unlocks", {})
	if not flags is Dictionary: return false
	var changed := false
	var refund := 0
	for id: String in RETIRED_WISDOM_LEAVES:
		if not flags.has(id): continue
		var paid: Variant = flags[id]
		if paid is bool and paid: refund += int(RETIRED_WISDOM_LEAVES[id])
		flags.erase(id)
		changed = true
	if not changed: return false
	yard.growth.points = int(yard.growth.points) + refund
	yard.growth.unlocks = flags
	return true

static func first_leaf_is_unlocked(yard: Dictionary) -> bool:
	var growth: Variant = yard.get("growth", {})
	if not growth is Dictionary: return false
	var flags: Variant = growth.get("unlocks", {})
	return flags is Dictionary and flags.get(FIRST_WISDOM_LEAF, false) == true

static func wisdom_flags(yard: Dictionary) -> Dictionary:
	var growth: Variant = yard.get("growth", {})
	if not growth is Dictionary: return {}
	var flags: Variant = growth.get("unlocks", {})
	return flags if flags is Dictionary else {}

func nourish_leaf(index: int, leaf_index: int) -> Error:
	var yard := load_yard(index)
	var nodes := WISDOM.nodes()
	if yard.is_empty() or leaf_index < 0 or leaf_index >= nodes.size(): return ERR_INVALID_DATA
	var flags := wisdom_flags(yard)
	var leaf: Dictionary = nodes[leaf_index]
	if flags.get(leaf.id, false) == true: return ERR_ALREADY_EXISTS
	if leaf.parent >= 0 and flags.get(nodes[int(leaf.parent)].id, false) != true: return ERR_UNAUTHORIZED
	var cost := int(leaf.cost)
	if int(yard.growth.points) < cost: return ERR_UNAVAILABLE
	yard.growth.points -= cost
	flags[leaf.id] = true
	yard.growth.unlocks = flags
	return _persist(index, yard)

func add_fertilizer(index: int, amount: int) -> Error:
	if amount <= 0: return ERR_INVALID_PARAMETER
	var yard := load_yard(index)
	if yard.is_empty(): return ERR_INVALID_DATA
	yard.growth.points = int(yard.growth.points) + amount
	return _persist(index, yard)

static func yard_achievements(yard: Dictionary) -> Dictionary:
	var growth: Variant = yard.get("growth", {})
	if not growth is Dictionary: return {}
	var earned: Variant = growth.get("achievements", {})
	return earned if earned is Dictionary else {}

func achievements(index: int) -> Dictionary:
	return yard_achievements(load_yard(index)).duplicate(true)

func settle_run(index: int, token: String, level: int, won: bool, defeated: Array, new_achievements: Array = []) -> Error:
	var yard := load_yard(index)
	if yard.is_empty() or token.is_empty() or level < 1: return ERR_INVALID_DATA
	if yard.campaign.is_empty() and yard.history.get("last_settled_run", "") == token:
		return _grant_achievements_only(index, yard, new_achievements)
	if not yard.campaign.is_empty() and str(yard.campaign.get("seed", "")) != token: return ERR_INVALID_DATA
	# Reuse the old ledger to preserve earlier payments and make settlement safe to retry.
	var ledger: Dictionary = yard.growth.get("boss_yields", {})
	var paid: Array = ledger.get(token, [])
	for milestone: int in defeated:
		if milestone not in paid:
			paid.append(milestone)
			yard.growth.points += 1
	if not paid.is_empty():
		ledger[token] = paid
		yard.growth.boss_yields = ledger
	_apply_achievements(yard, new_achievements)
	yard.history.last_settled_run = token
	yard.history.highest_level = maxi(yard.history.highest_level, level)
	if won:
		yard.history.clears = int(yard.history.clears) + 1
		yard.history.completed_at = Time.get_datetime_string_from_system()
	yard.campaign = {}
	return _persist(index, yard)

func settle_endless(index: int, new_achievements: Array = [], survived_seconds: int = 0, bosses_defeated: int = 0) -> Error:
	var yard := load_yard(index)
	if yard.is_empty(): return ERR_INVALID_DATA
	_apply_achievements(yard, new_achievements)
	yard.history["endless_best_seconds"] = maxi(int(yard.history.get("endless_best_seconds", 0)), survived_seconds)
	yard.history["endless_best_bosses"] = maxi(int(yard.history.get("endless_best_bosses", 0)), bosses_defeated)
	return _persist(index, yard)

func _apply_achievements(yard: Dictionary, new_achievements: Array) -> bool:
	var earned: Dictionary = yard.growth.get("achievements", {})
	var changed := false
	for aid: Variant in new_achievements:
		var key := str(aid)
		if key.is_empty() or bool(earned.get(key, false)): continue
		earned[key] = true
		yard.growth.points = int(yard.growth.points) + 1
		changed = true
	if changed:
		yard.growth["achievements"] = earned
	return changed

func _grant_achievements_only(index: int, yard: Dictionary, new_achievements: Array) -> Error:
	if not _apply_achievements(yard, new_achievements): return OK
	return _persist(index, yard)

func harvest(index: int, token: String) -> Array:
	var yard := load_yard(index)
	var ledger: Dictionary = yard.get("growth", {}).get("boss_yields", {})
	return ledger.get(token, []).duplicate()

func unlock_first_wisdom_leaf(index: int) -> Error:
	var yard := load_yard(index)
	if yard.is_empty(): return ERR_INVALID_DATA
	if first_leaf_is_unlocked(yard): return OK
	var flags: Variant = yard.growth.get("unlocks", {})
	if not flags is Dictionary: return ERR_INVALID_DATA
	flags[FIRST_WISDOM_LEAF] = true
	yard.growth.unlocks = flags
	return _persist(index, yard)


func describe(index: int) -> Dictionary:
	var yard := load_yard(index)
	if yard.is_empty(): return {"name": NAMES[index - 1], "unreadable": true}
	var snapshot: Dictionary = yard.campaign
	return {"name": yard.name, "unreadable": false, "points": yard.growth.points, "first_wisdom_leaf": first_leaf_is_unlocked(yard),
		"highest": yard.history.highest_level, "clears": yard.history.clears, "active": not snapshot.is_empty(),
		"level": int(snapshot.get("run_state", {}).get("level", 0)), "phase": snapshot.get("scene", ""),
		"legacy": not FileAccess.file_exists(yard_path(index)) and not snapshot.is_empty()}

static func valid_default_loadout(ids: Variant, catalog: MintCatalog) -> bool:
	if not ids is Array or ids.size() != int(catalog.tuning.PLANT_LOADOUT_SIZE): return false
	var seen := {}
	for id in ids:
		if not id is String or not catalog.plants.has(id) or seen.has(id): return false
		seen[id] = true
	return true

func default_loadout(index: int, catalog: MintCatalog) -> Array:
	var ids: Variant = load_yard(index).get("default_loadout")
	if valid_default_loadout(ids, catalog): return ids.duplicate()
	return catalog.tuning.DEFAULT_PLANT_LOADOUT.duplicate()

func save_default_loadout(index: int, ids: Array, catalog: MintCatalog) -> Error:
	if not valid_default_loadout(ids, catalog): return ERR_INVALID_PARAMETER
	var yard := load_yard(index)
	if yard.is_empty(): return ERR_INVALID_DATA
	yard.default_loadout = ids.duplicate()
	return _persist(index, yard)

func read(index: int) -> Dictionary:
	return load_yard(index).get("campaign", {})

func summary(index: int) -> Dictionary:
	var yard := load_yard(index)
	if yard.is_empty(): return {"status": "unreadable"}
	var result: Dictionary = yard.campaign
	if result.is_empty(): return {"status": "empty"}
	var origin := yard_path(index) if FileAccess.file_exists(yard_path(index)) else path(index)
	return {"status": "ready", "level": int(result.run_state.level), "coins": int(result.run_state.coins),
		"phase": "商店" if result.scene == "shop" else "战斗",
		"date": Time.get_datetime_string_from_unix_time(FileAccess.get_modified_time(origin)).replace("T", " ").left(16)}

func write(index: int, data: Dictionary) -> Error:
	var yard := load_yard(index)
	if yard.is_empty() or not checkpoint_ok(data): return ERR_INVALID_DATA
	yard.campaign = data
	yard.history.highest_level = maxi(yard.history.highest_level, int(data.run_state.level))
	return _persist(index, yard)

func rename_yard(index: int, value: String) -> Error:
	var yard := load_yard(index)
	if yard.is_empty(): return ERR_INVALID_DATA
	value = value.strip_edges().trim_suffix("的后院").strip_edges()
	if value.is_empty() or value.length() > 12 or value.contains("\n") or value.contains("\r") or value.contains("\t"):
		return ERR_INVALID_PARAMETER
	for other in range(1, COUNT + 1):
		if other == index: continue
		var neighbor := load_yard(other)
		if value.nocasecmp_to(neighbor.get("name", NAMES[other - 1])) == 0: return ERR_ALREADY_EXISTS
	yard.name = value
	return _persist(index, yard)

func abandon(index: int) -> Error:
	var yard := load_yard(index)
	if yard.is_empty(): return ERR_INVALID_DATA
	yard.campaign = {}
	return _persist(index, yard)

func finish_campaign(index: int, final_level: int) -> Error:
	var yard := load_yard(index)
	if yard.is_empty() or final_level < 1: return ERR_INVALID_DATA
	# _end may be retried after a transient write error; no duplicate award when already closed.
	if yard.campaign.is_empty(): return ERR_DOES_NOT_EXIST
	yard.history.highest_level = maxi(yard.history.highest_level, final_level)
	yard.history.clears = int(yard.history.clears) + 1
	yard.history.completed_at = Time.get_datetime_string_from_system()
	yard.campaign = {}
	return _persist(index, yard)

func _persist(index: int, yard: Dictionary) -> Error:
	var target := ProjectSettings.globalize_path(yard_path(index))
	var status := DirAccess.make_dir_recursive_absolute(target.get_base_dir())
	if status != OK: return status
	var tmp := target + ".tmp"
	var handle := FileAccess.open(tmp, FileAccess.WRITE)
	if handle == null: return FileAccess.get_open_error()
	handle.store_string(JSON.stringify(yard, "\t", false, true) + "\n")
	handle.flush()
	var error := handle.get_error()
	handle.close()
	if error != OK: return error
	return DirAccess.rename_absolute(tmp, target)
