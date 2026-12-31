extends SceneTree
## Exercise the real shop and scene binding with a fresh, private save path.

const Yards = preload("res://scripts/campaign/backyards.gd")
const Shop = preload("res://scripts/campaign/intermission.gd")
const Run = preload("res://scripts/campaign/run_state.gd")
const Battle = preload("res://scripts/battle/battle_state.gd")
const Checkpoint = preload("res://scripts/campaign/checkpoint.gd")
const Catalog = preload("res://scripts/data/catalog.gd")

var failures := 0
var assertions := 0
var catalog := Catalog.from_baseline()


func _initialize() -> void:
	_test.call_deferred()


func check(ok: bool, reason: String) -> void:
	assertions += 1
	if not ok:
		failures += 1
		push_error(reason)


func _test() -> void:
	var campaign = load("res://scenes/campaign.tscn").instantiate()
	campaign.entry_mode = "yards"
	var tmp := "user://mint-tests-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	campaign.storage = Yards.new(tmp.path_join("legacy"), tmp.path_join("yards"))
	root.add_child(campaign)
	current_scene = campaign
	await process_frame
	check(campaign.storage is Yards, "Campaign storage was replaced")
	check(campaign.storage.yard_directory == tmp.path_join("yards"), "Test yard path changed")
	if failures != 0:
		quit(1)
		return
	var run := Run.new(catalog, 13)
	var battle := Battle.new(run)
	_save_cases(campaign.storage, battle)
	_reference_cases()
	_shop_cases(campaign, battle)
	await preload("res://tests/scene_cleanup.gd").finish(self, campaign)
	print("Guards: %d checks, %d failures" % [assertions, failures])
	quit(1 if failures else 0)


func _save_cases(yards, battle) -> void:
	battle.plant_seed("sunflower", Vector2i.ZERO)
	battle.run.acquire_passive("ice_pea", "white")
	battle.add_zombie(0, "normal")
	battle.advance(0.05)
	var clean := Checkpoint.pack(battle)
	check(yards.write(1, clean) == OK, "Legitimate battle save refused")
	var saved: Dictionary = yards.read(1)
	var file_before := FileAccess.get_file_as_string(yards.yard_path(1))
	var loaded := Checkpoint.restore(catalog, saved)
	check(loaded.battle.plants.size() == 1, "Lost the plant on restore")
	check(loaded.run.has_passive("ice_pea"), "Lost the passive on restore")
	check(loaded.battle.sun == 50, "Wrong sun on restore")
	for section in ["battle", "run_state"]:
		var keys := ["plants", "zombies", "suns", "projectiles", "cooldowns", "sun", "now"]
		if section == "run_state":
			keys = ["passives", "active_items", "coins", "plant_loadout", "battle_speed"]
		for key in keys:
			var bad: Dictionary = saved.duplicate(true)
			bad[section][key] = null
			check(yards.write(1, bad) != OK, "Accepted %s.%s = null" % [section, key])
	var damaged := saved.duplicate(true)
	damaged.battle.plants[0].cell = [2]
	check(yards.write(1, damaged) != OK, "Truncated plant coordinate accepted")
	for case_id in ["health", "bonus", "outside", "duplicate", "subtile", "row", "mower", "wave",
			"cooldown", "passive", "active", "fractional_count", "tombstone"]:
		var bad := saved.duplicate(true)
		match case_id:
			"health": bad.battle.plants[0].health = null
			"bonus": bad.battle.plants[0].bonus_passives = [null]
			"outside": bad.battle.plants[0].cell = [9, 5]
			"duplicate": bad.battle.plants.append(bad.battle.plants[0].duplicate(true))
			"subtile": bad.battle.plants[0].cell = [0.5, 1]
			"row": bad.battle.zombies[0].row = -1
			"mower": bad.battle.mowers.append({"row": null})
			"wave": bad.battle.waves.early_rows = null
			"cooldown": bad.battle.cooldowns.sunflower = null
			"passive": bad.run_state.passives.ice_pea = null
			"active": bad.run_state.active_items["mint|blue"] = null
			"fractional_count": bad.run_state.active_items["mint|blue"] = 1.5
			"tombstone": bad.battle.tombstones.append([7, -1])
		check(yards.write(1, bad) == ERR_INVALID_DATA, "Accepted invalid " + case_id)
	check(file_before == FileAccess.get_file_as_string(yards.yard_path(1)),
			"A failed save modified the previous checkpoint")
	var file := FileAccess.open(yards.yard_path(2), FileAccess.WRITE)
	var yard: Dictionary = JSON.parse_string(file_before)
	yard.campaign = damaged
	var raw := JSON.stringify(yard)
	file.store_string(raw)
	file.close()
	check(yards.summary(2).status == "unreadable", "Damaged save still advertised as ready")
	check(yards.read(2).is_empty(), "Damaged checkpoint reached restore")
	check(FileAccess.get_file_as_string(yards.yard_path(2)) == raw, "Load changed damaged file")
	var older := saved.duplicate(true)
	older.run_state.erase("achievement_stats")
	older.battle.erase("writer_prelude")
	check(Yards.checkpoint_ok(older), "Rejected missing optional fields")


func _shop_cases(campaign, battle) -> void:
	var run = battle.run
	run.coins = 800
	run.enter_shop()
	var store := Shop.new(run)
	var locked = store.offers.items[0]
	run.toggle_shop_lock(locked)
	var packed := Checkpoint.pack(battle, store)
	var rng_state = run.rng.state
	check(campaign.storage.write(1, packed) == OK, "Cannot save a shop")
	for offer in ["shelf", "locks", "legacy"]:
		var bad := packed.duplicate(true)
		match offer:
			"shelf": bad.shop.offers.items[0].price = -100
			"locks": bad.run_state.locked_shop_offers[0].base_price = -100
			"legacy": bad.run_state.locked_shop_offer.price = -100
		check(campaign.storage.write(1, bad) == ERR_INVALID_DATA, "Negative price in " + offer)
	campaign._restore(campaign.storage.read(1))
	store = campaign.shop
	check(store is Shop and campaign.shop_view.state == store, "Shop view has a different model")
	check(store.run.rng.state == rng_state, "Opening the shop changed random state")
	check(store.run.is_shop_offer_locked(store.offers.items[0]), "Lost lock during load")
	var item: Dictionary = store.offers.items[0]
	var copy := item.duplicate(true)
	var stale: Dictionary = store.offers.items[1]
	var price: int = store.run.shop_purchase_price(item)
	var base = item.base_price
	item.base_price = -100
	item.price = -100
	check(not store.buy(item) and store.run.coins == 800, "Negative price credited the player")
	item.base_price = base
	item.price = copy.price
	check(not store.buy(copy), "Detached offer accepted")
	check(store.buy(item), "Live item refused")
	check(not store.buy(item) and not store.buy(copy), "Sold item charged again")
	check(store.run.coins == 800 - price, "Incorrect deductions")
	check(store.refresh(), "Refresh failed")
	var wallet: int = store.run.coins
	var bag: Dictionary = store.run.active_items.duplicate()
	campaign.shop_view._lock(stale, null)
	check(not store.run.is_shop_offer_locked(stale), "Expired listing replaced a lock")
	campaign.shop_view._buy(stale, null)
	check(not store.buy(stale), "Expired offer survived refresh")
	check(store.run.coins == wallet and store.run.active_items == bag, "Expired callback changed state")
	check(store.buy(store.offers.passives[0]), "Live passive refused")
	var free = store.offers.items[2]
	free.base_price = 0
	free.price = 0
	wallet = store.run.coins
	check(store.buy(free) and store.run.coins == wallet, "Free item refused or charged")


func _reference_cases() -> void:
	var run := Run.new(catalog, 101)
	run.passives = {"double_chomper": "purple", "long_neck_chomper": "gold"}
	var b := Battle.new(run)
	var p := b.add_plant("chomper", Vector2i(4, 2))
	for side: int in [-1, 1]:
		var z := b.add_zombie(2, "normal")
		z.x = p.bounds.get_center().x + side * 238.0 - z.width / 2.0
		z.speed = 0.0
	b.advance(0.10)
	var projectile := MintProjectile.new(Vector2(110, 215), 1, 5)
	projectile.hits[b.zombies[1].get_instance_id()] = true
	b.projectiles.append(projectile)
	var data := Checkpoint.pack(b)
	check(Yards.checkpoint_ok(data), "Rejected a valid pair of moving mouths")
	var resumed: MintBattle = Checkpoint.restore(catalog, data).battle
	var copy: MintPlant = resumed.plants[p.cell]
	check(copy.front_chomp_sweep.mouth_x == p.front_chomp_sweep.mouth_x and
			copy.rear_chomp_sweep.mouth_x == p.rear_chomp_sweep.mouth_x, "Lost independent mouth positions")
	check(copy.front_chomp_sweep.targets == [resumed.zombies[1].get_instance_id()] and
			copy.rear_chomp_sweep.targets == [resumed.zombies[0].get_instance_id()], "Lost pending bite targets")
	check(resumed.projectiles[0].hits.has(resumed.zombies[1].get_instance_id()), "Lost a projectile hit")
	resumed.advance(0.3)
	check(resumed.zombies_defeated == 2, "Bites duplicated or lost after restore")
	for fault in ["missing", "shot", "lane", "link", "source", "sweep", "angle", "rarity", "slot", "seed"]:
		var bad := data.duplicate(true)
		match fault:
			"missing": bad.battle.erase("fire_lanes")
			"shot": bad.battle.projectiles[0].hits = [2]
			"lane": bad.battle.projectiles[0].row = b.lawn.shape.y
			"link": bad.battle.zombies[0].followers = {"left": -1}
			"source": bad.battle.zombies[0].blocked = [7]
			"sweep": bad.battle.plants[0].rear_chomp_sweep.targets = [2]
			"angle": bad.battle.plants[0].front_chomp_sweep.mouth_x = INF
			"rarity": bad.run_state.passives.double_chomper = "blue"
			"slot": bad.run_state.active_items["unknown|gold"] = 1
			"seed": bad.seed = "damaged"
		check(not Yards.checkpoint_ok(bad), "Invalid checkpoint reference accepted: " + fault)
