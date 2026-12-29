extends SceneTree
## Deterministic smoke tests against the real combat and campaign models.

const Catalog = preload("res://scripts/data/catalog.gd")
const Run = preload("res://scripts/campaign/run_state.gd")
const Battle = preload("res://scripts/battle/battle_state.gd")
const Checkpoint = preload("res://scripts/campaign/checkpoint.gd")
const Items = preload("res://scripts/campaign/item_actions.gd")
const Shop = preload("res://scripts/campaign/intermission.gd")
const Yards = preload("res://scripts/campaign/backyards.gd")
const PREREQUISITES := {
	"zombie_cooking": ["fire_pea", "butter_time"],
	"ice_fire": ["fire_pea"],
	"fire_spread": ["fire_pea"],
	"freeze_shatter": ["ice_pea"],
	"gatling_pea": ["double_pea"],
	"thorn_burst": ["thorn_nut"],
}

var catalog := Catalog.from_baseline()
var failures := 0
var assertions := 0


func _initialize() -> void:
	_test.call_deferred()


func check(ok: bool, reason: String) -> void:
	assertions += 1
	if not ok:
		failures += 1
		push_error(reason)


func _test() -> void:
	var count := 0
	for id in catalog.passives:
		for rarity in catalog.passives[id].rarities:
			_passive(id, rarity)
			count += 1
	print("Passives: %d definitions, %d quality combinations" % [catalog.passives.size(), count])
	for id in catalog.items:
		for rarity in catalog.items[id].rarities:
			_item(id, rarity)
	_boundaries()
	_settlement()
	print("Mechanics: %d checks, %d failures" % [assertions, failures])
	quit(1 if failures else 0)


func _restore(battle):
	var data := Checkpoint.pack(battle)
	var parsed: Dictionary = JSON.parse_string(JSON.stringify(data, "", false, true))
	check(Yards.checkpoint_ok(parsed), "Guard rejected a valid checkpoint")
	return Checkpoint.restore(catalog, parsed).battle


func _passive(id: String, rarity: String) -> void:
	var run := Run.new(catalog, 92)
	var required: Array = catalog.passive_plants.get(id, [])
	for plant in required:
		if plant not in run.plant_loadout:
			run.plant_loadout[6] = plant
	run.initial_loadout = run.plant_loadout.duplicate()
	check(run.has_valid_loadout(run.plant_loadout), "Bad test loadout for " + id)
	for needed in PREREQUISITES.get(id, []):
		run.acquire_passive(needed, catalog.passives[needed].rarities[-1])
	run.acquire_passive(id, rarity)
	var battle := Battle.new(run)
	battle.sun = 1000
	battle.plant_seed("peashooter" if required.is_empty() else required[0], Vector2i(1, 2))
	battle.add_zombie(2, "buckethead").x = 561
	battle.add_zombie(1, "imp").x = 493
	for tick in 85:
		battle.advance(0.05)
	var saved = _restore(battle)
	check(saved.run.passives.get(id) == rarity, "Acquisition/restore: %s %s" % [id, rarity])


func _item(id: String, rarity: String) -> void:
	var run := Run.new(catalog, 18)
	var key := run.item_key(id, rarity)
	run.add_item(id, rarity, 2)
	var value = catalog.value(catalog.items[id], rarity)
	if id == "shopping_catalog":
		run.enter_shop()
		var shop := Shop.new(run)
		var previous := shop.offers.duplicate(true)
		var refreshes := run.shop_refresh_count
		shop.pick("item", key)
		# The gold tier replaces the entire eligible shelf. The raw data says 4.
		var expected: int = 6 if rarity == "gold" else int(value)
		check(shop.catalog_target_count() == expected, "Catalog count " + key)
		check(shop.apply_catalog(), "Catalog failed " + key)
		var replaced := 0
		for shelf in previous:
			for i in previous[shelf].size():
				if previous[shelf][i] != shop.offers[shelf][i]:
					replaced += 1
		check(run.shop_refresh_count == refreshes and run.active_items[key] == 1
				and replaced == expected, "Catalog refresh or cost " + key)
		if rarity == "gold":
			run.coins = 1000
			var locked: Dictionary = shop.offers.items[0]
			var sold: Dictionary = shop.offers.passives[0]
			var stale: Dictionary = shop.offers.items[1]
			run.toggle_shop_lock(locked)
			shop.pick("item", key)
			check(shop.catalog_target_count() == 5, "Count includes locked offer")
			check(shop.buy(sold), "Purchase before catalog failed")
			shop.pick("item", key)
			check(shop.catalog_target_count() == 4 and shop.apply_catalog(), "Count includes sold offer")
			check(shop.offers.passives[0].get("sold", false) and run.is_shop_offer_locked(locked)
					and shop.offers.items[0] == locked, "Lock or purchase lost on replacement")
			check(not shop.buy(stale), "Bought a catalog replacement through its old callback")
		return

	var battle := Battle.new(run)
	var cell := Vector2i(2, 1)
	var empty := Vector2i(4, 2)
	var target: Vector2 = battle.lawn.cell_rect(cell).get_center()
	battle.plant_seed("peashooter", cell)
	var plant = battle.plants[cell]
	plant.health = 80
	var enemy = battle.add_zombie(1, "normal")
	enemy.x = target.x - 20
	var boss = battle.add_boss("gargantuar", 3)
	boss.x = 300
	var cooldown := battle.remaining_cooldown("peashooter")
	if id in ["garlic", "spikeweed"]:
		check(not Items.activate_in_battle(battle, key, target), "Overwrote occupied cell " + key)
		target = battle.lawn.cell_rect(empty).get_center()
	if id in ["first_aid", "pumpkin", "fertilizer"]:
		var miss: Vector2 = battle.lawn.cell_rect(empty).get_center()
		check(not Items.activate_in_battle(battle, key, miss), "Used on empty cell " + key)
	if id == "copy_glove":
		run.add_item("sun_battery", "white")
	check(Items.activate_in_battle(battle, key, target, "peashooter", "sun_battery|white"),
			"Valid use failed " + key)
	check(not Items.activate_in_battle(battle, key, target, "peashooter", "sun_battery|white"),
			"Bypassed shared cooldown " + key)
	var saved = _restore(battle)
	check(saved.run.active_items.get(key) == 1 and Items.remaining_cooldown(saved) == 2000,
			"Wrong quantity/cooldown after restore " + key)
	match id:
		"watering_can":
			check(saved.remaining_cooldown("peashooter") == cooldown - value * 1000, key)
		"fertilizer":
			check(saved.plants[cell].fertilizer_until == value * 1000, key)
		"spikeweed", "garlic":
			check(saved.plants[empty].id == id, key)
		"ice_shroom":
			check(enemy.freeze_until == value * 1000 and boss.freeze_until == 0, key)
		"mint":
			check(saved.mint_until == value * 1000, key)
		"melon_meteor":
			check(enemy.life <= 0 and boss.life == boss.max_life, key)
		"first_aid":
			check(saved.plants[cell].health == min(plant.max_health, 80 + value), key)
		"sun_battery":
			check(saved.suns.size() == value, key)
		"coin_magnet":
			check(saved.magnet_until == value * 1000, key)
		"time_hourglass":
			battle.advance(0.05)
			check(enemy.x > target.x and boss.x <= 300, key)
		"pumpkin":
			check(saved.plants[cell].shield == value, key)
		"copy_glove":
			check(saved.run.active_items["sun_battery|white"] == 2, key)
		"wrench":
			var intruder = saved.add_zombie(1, "normal")
			intruder.x = 40
			saved.advance(0.05)
			check(saved.mowers[0].used and intruder.life <= 0 and not saved.done, key)
		"lucky_coin":
			check(saved.run.coins >= value[0] and saved.run.coins <= value[1], key)


func _boundaries() -> void:
	var run := Run.new(catalog, 13)
	for id in ["last_bequest", "stingy_shovel", "sun_inflation"]:
		run.acquire_passive(id, catalog.passives[id].rarities[-1])
	var battle := Battle.new(run)
	for cell in [Vector2i(-1, 0), Vector2i(9, 0), Vector2i(8, 5), Vector2i(500, 800)]:
		check(not battle.plant_seed("sunflower", cell) and battle.sun == 100,
				"Invalid planting charged sun")
	battle.plant_seed("sunflower", Vector2i.ZERO)
	var at: Vector2 = battle.lawn.cell_rect(Vector2i.ZERO).get_center()
	check(battle.shovel(at) and not battle.shovel(at), "Shovel consumed a plant twice")
	var refund := 0
	for drop in battle.suns:
		refund += drop.value
	check(refund == 50, "Refund plus bequest exceeded cost or lost sun")

	var copier := Run.new(catalog, 24)
	copier.add_item("copy_glove", "white")
	copier.add_item("mint", "gold")
	var world := Battle.new(copier)
	check(not Items.activate_in_battle(world, "copy_glove|white", at, "", "mint|gold"),
			"Copied an item above glove rarity")
	check(copier.active_items["copy_glove|white"] == 1 and Items.remaining_cooldown(world) == 0,
			"Invalid copy cost a charge or cooldown")


func _settlement() -> void:
	var path := "user://mint-results-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var yards := Yards.new(path.path_join("legacy"), path.path_join("yards"))
	var run := Run.new(catalog, 233)
	run.level = 30
	check(yards.write(1, Checkpoint.pack(Battle.new(run))) == OK, "Endgame checkpoint")
	for repeat in 2:
		check(yards.settle_run(1, run.harvest_token(), 30, true, [10, 20, 30], []) == OK,
				"Campaign settlement")
	var data := yards.load_yard(1)
	check(data.history.clears == 1 and data.growth.points == 3, "Duplicate boss or clear credit")
	check(yards.settle_endless(1, [], 81, 3) == OK, "Endless record")
	check(yards.settle_endless(1, [], 72, 1) == OK, "Repeat endless settlement")
	data = yards.load_yard(1)
	check(data.history.endless_best_seconds == 81 and data.history.endless_best_bosses == 3,
			"Lower endless results replaced the record")
