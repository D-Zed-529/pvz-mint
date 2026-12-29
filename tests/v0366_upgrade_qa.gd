extends SceneTree
## Comprehensive regression QA for v0.3.66 fixes, shop plant swap, 27 achievements, and Endless Night.

const WISDOM := preload("res://scripts/campaign/wisdom.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _ok(cond: bool, label: String) -> void:
	if cond: return
	failures += 1
	printerr("FAIL: ", label)

func _run() -> void:
	var c := MintCatalog.from_baseline()
	_test_p0_1_prepared_bag(c)
	_test_p1_2_slow_chew(c)
	_test_p1_4_tombstone_items(c)
	_test_p1_5_wrench_and_rolling_mower(c)
	_test_p1_6_writer_invincible_control(c)
	_test_p1_7_gargantuar_imp_breach(c)
	_test_p1_8_backup_dancers_formation(c)
	_test_p2_6_wisdom_descriptions()
	_test_shop_plant_swap(c)
	_test_achievements_and_fertilizer(c)
	_test_endless_mode(c)
	if failures == 0:
		print("PASS v0366_upgrade_qa: all P0/P1/P2 fixes, shop swap, 28 achievements, and Endless Night verified")
	quit(1 if failures else 0)

func _test_p0_1_prepared_bag(c: MintCatalog) -> void:
	var r := MintRun.new(c, 101)
	r.acquire_passive("prepared_bag", "gold")
	r.acquire_passive("trade_genius", "gold")
	r.add_item("watering_can", "white")
	r.add_item("pumpkin", "white")
	r.add_item("first_aid", "white")
	r.enter_shop()
	_ok(r.can_remove_passive("prepared_bag") != "", "P0-1 blocks removing prepared_bag while 3 items held")
	_ok(r.sell_owned("passive", "prepared_bag") == 0, "P0-1 sell_owned refuses prepared_bag while overloaded")
	var trade := MintMysteryTrade.new(r)
	var row := {"left": {"id": "prepared_bag", "rarity": "gold"}, "right": {"id": "sharpshooter", "rarity": "gold"}}
	_ok(not trade._exchange_one(r, row), "P0-1 mystery trade refuses swapping prepared_bag while overloaded")
	# Even if forced over capacity (e.g. old save), HUD must not crash
	r.passives.erase("prepared_bag")
	var b := MintBattle.new(r)
	var battle_scene: PackedScene = load("res://scenes/battle.tscn")
	var view: Node = battle_scene.instantiate()
	view.set("state", b)
	root.add_child(view)
	var hud: Node = view.get("hud")
	hud.call("_update_bag", "", false)
	_ok((hud.get("bag_slots") as Array).size() == 3, "P0-1 HUD expands bag_slots safely when active_items exceed capacity")
	view.queue_free()

func _test_p1_2_slow_chew(c: MintCatalog) -> void:
	var r := MintRun.new(c, 102)
	r.passives["slow_chew"] = "blue"
	var b := MintBattle.new(r)
	b.waves.next_regular_ms = 999999.0
	b.events = null
	var p := b.add_plant("chomper", Vector2i(2, 2))
	b.advance(0.05)
	_ok(p.ready_at <= b.now, "P1-2 slow_chew chomper does not whiff into 2s cooldown on empty lane")
	var z := b.add_zombie(2, "normal", false)
	z.x = p.bounds.end.x + 8.0
	b.advance(0.05)
	_ok(p.ready_at > b.now + 1500.0 and z.life < z.max_life, "P1-2 slow_chew enters 2s cooldown only after hitting target")

func _test_p1_4_tombstone_items(c: MintCatalog) -> void:
	var r := MintRun.new(c, 103)
	r.add_item("garlic", "white")
	r.add_item("spikeweed", "white")
	var b := MintBattle.new(r)
	b.tombstones.append(Vector2i(5, 2))
	var pos := b.lawn.cell_rect(Vector2i(5, 2)).get_center()
	_ok(not MintItems.activate_in_battle(b, "garlic|white", pos), "P1-4 garlic blocked on tombstone")
	_ok(not MintItems.activate_in_battle(b, "spikeweed|white", pos), "P1-4 spikeweed blocked on tombstone")
	_ok(not b.plants.has(Vector2i(5, 2)), "P1-4 tombstone cell remains empty")

func _test_p1_5_wrench_and_rolling_mower(c: MintCatalog) -> void:
	var r := MintRun.new(c, 104)
	r.add_item("wrench", "gold", 2)
	var b := MintBattle.new(r)
	b.events = null
	b.waves.next_regular_ms = 999999.0
	var pos := b.lawn.cell_rect(Vector2i(2, 1)).get_center()
	_ok(MintItems.activate_in_battle(b, "wrench|gold", pos), "P1-5 first wrench succeeds")
	b.active_item_until = 0.0
	_ok(not MintItems.activate_in_battle(b, "wrench|gold", pos), "P1-5 second wrench on same row rejected")
	_ok(b.mowers.size() == 1, "P1-5 no stacked mowers")
	var z_near := b.add_zombie(1, "normal", false)
	z_near.x = b.lawn.origin.x + 5.0
	var z_far := b.add_zombie(1, "normal", false)
	z_far.x = b.lawn.cell_rect(Vector2i(7, 1)).position.x
	b.advance(0.05)
	_ok(b.mowers[0].active and z_near.life <= 0.0 and z_far.life > 0.0, "P1-5 mower crushes near zombie first, not instant col-7 wipe")
	# Newly spawned zombie in front of rolling mower also gets crushed as mower reaches it
	var z_mid := b.add_zombie(1, "normal", false)
	z_mid.x = float(b.mowers[0].x) + 120.0
	for i in 40: b.advance(0.05)
	_ok(z_mid.life <= 0.0 and z_far.life <= 0.0, "P1-5 rolling mower crushes both far and newly arrived zombies")

func _test_p1_6_writer_invincible_control(c: MintCatalog) -> void:
	var r := MintRun.new(c, 105)
	var b := MintBattle.new(r)
	b.events = null
	var p := b.add_plant("wallnut", Vector2i(3, 2))
	var w := b.add_boss("writer", 2, false)
	w.x = p.bounds.end.x - 10.0
	b.advance(0.05)
	_ok(w.action_at >= 0.0 and not w.targetable(), "P1-6 writer enters invincible edit state")
	w.freeze_until = b.now + 5000.0
	w.butter_until = b.now + 5000.0
	w.slow_until = b.now + 5000.0
	b.advance(0.05)
	_ok(w.freeze_until == 0.0 and w.butter_until == 0.0 and w.slow_until == 0.0, "P1-6 writer clears all control timers while invincible")
	var art_script: Script = load("res://scripts/ui/battle_art.gd")
	_ok(art_script.call("_writer_invincible", w), "P1-6 battle art detects writer invincibility to suppress control visuals")

func _test_p1_7_gargantuar_imp_breach(c: MintCatalog) -> void:
	var r := MintRun.new(c, 106)
	var b := MintBattle.new(r)
	b.events = null
	var g := b.add_boss("gargantuar", 2, false)
	g.x = b.lawn.origin.x + 40.0
	g.life = g.max_life * 0.5
	b.advance(0.05)
	_ok(b.done and b.intruder != null and b.intruder.id == "imp", "P1-7 gargantuar in col 1-2 without mower triggers clean immediate imp breach")
	# With mower on row 2, imp should trigger mower instead of instant breach
	var b2 := MintBattle.new(MintRun.new(c, 107))
	b2.events = null
	b2.mowers.append({"row": 2, "x": b2.lawn.origin.x - 32.0, "active": false, "used": false})
	var g2 := b2.add_boss("gargantuar", 2, false)
	g2.x = b2.lawn.origin.x + 40.0
	g2.life = g2.max_life * 0.5
	b2.advance(0.05)
	_ok(not b2.done and b2.mowers[0].used, "P1-7 mower still intercepts thrown imp when present")

func _test_p1_8_backup_dancers_formation(c: MintCatalog) -> void:
	for pair: Array in [[2, "normal"], [12, "conehead"], [29, "buckethead"]]:
		var r := MintRun.new(c, 108)
		r.level = int(pair[0])
		var b := MintBattle.new(r)
		b.events = MintLevelEvents.new(b, "backup_dancers", true)
		b.events._fire_spawn("backup_dancers")
		var dancers := b.zombies.filter(func(z: MintZombie) -> bool: return z.id == "backup_dancer")
		var ref := MintZombie.new(String(pair[1]), 2, r)
		_ok(dancers.size() == 4, "P1-8 backup_dancers spawns 4-dancer formation on Lv %d" % r.level)
		if dancers.size() == 4:
			_ok(is_equal_approx(dancers[0].max_life, ref.max_life) and is_equal_approx(dancers[0].bite, ref.bite),
				"P1-8 backup_dancer HP/bite matches base %s on Lv %d" % [pair[1], r.level])

func _test_p2_6_wisdom_descriptions() -> void:
	for node: Dictionary in WISDOM.nodes():
		if not String(node.get("ability", "")).is_empty():
			var copy := String(node.get("copy", ""))
			_ok(not copy.contains("后续对局可遇到") and copy.length() >= 18,
				"P2-6 wisdom gold node has real description: " + String(node.id))

func _test_shop_plant_swap(c: MintCatalog) -> void:
	var r := MintRun.new(c, 109)
	var shop := MintIntermission.new(r)
	_ok(not shop.has_method("swap_plant") and not r.has_method("swap_loadout_plant"), "P0-1 mid-run shop plant swap removed to prevent dead plant passives")
	# Legacy v0.3.66 save containing shop_swap_available still loads cleanly without error.
	var packed := r.to_dict()
	packed["shop_swap_available"] = false
	var r2 := MintRun.new(c, 109)
	r2.load_dict(packed)
	_ok(r2.plant_loadout == r.plant_loadout and r2.initial_loadout == r.plant_loadout, "Legacy save compatibility preserved")

func _test_achievements_and_fertilizer(c: MintCatalog) -> void:
	_ok(MintAchievements.catalog().size() == 28, "28 total achievements registered")
	var r := MintRun.new(c, 110)
	r.level = 30
	r.coins = 9000
	r.acquire_passive("fire_pea", "gold")
	r.acquire_passive("ice_fire", "gold")
	r.acquire_passive("star_fire", "gold")
	r.acquire_passive("cold_star", "gold")
	r.acquire_passive("freeze_shatter", "gold")
	r.achievement_stats["max_passives_owned"] = 66
	r.achievement_stats["peak_pea_rate"] = 7.2
	r.achievement_stats["max_jalapeno_kills"] = 8
	r.achievement_stats["max_cherry_kills"] = 9
	r.achievement_stats["full_garden_reached"] = true
	r.achievement_stats["clutch_kill"] = true
	r.achievement_stats["thorn_kills"] = 30
	r.achievement_stats["winged_flawless"] = true
	r.achievement_stats["endless_achieved"] = true
	var b := MintBattle.new(r)
	var earned := MintAchievements.evaluate(r, b, true, {})
	for req: String in ["no_items", "no_shovel", "wealthy_8888", "wholesaler_66", "fire_trio", "ice_trio",
			"pea_speed_7x", "jalapeno_8", "cherry_9", "no_mower", "no_refresh", "full_garden",
			"clutch_kill", "thorn_30", "winged_flawless", "endless_night", "unused_peashooter", "unused_sunflower"]:
		_ok(req in earned, "Achievement unlocked: " + req)
	_ok("unused_watermelon" not in earned, "Unselected plant does not unlock unused achievement")
	# Test yard persistence & +1 fertilizer per achievement (idempotent!)
	var tmp_dir := OS.get_user_data_dir().path_join("qa_ach_yards")
	var yards := MintBackyards.new(tmp_dir.path_join("legacy"), tmp_dir)
	var err1 := yards.settle_run(1, r.harvest_token(), 30, true, [10, 20, 30], earned)
	_ok(err1 == OK, "settle_run with achievements succeeds")
	var pts1 := int(yards.describe(1).get("points", 0))
	_ok(pts1 == 3 + earned.size(), "Fertilizer awarded = 3 bosses + %d achievements (got %d)" % [earned.size(), pts1])
	var err2 := yards.settle_run(1, r.harvest_token(), 30, true, [10, 20, 30], earned)
	_ok(err2 == OK and int(yards.describe(1).get("points", 0)) == pts1, "Retry settle_run is idempotent and does not double-grant fertilizer")

func _test_endless_mode(c: MintCatalog) -> void:
	var r := MintRun.new(c, 111)
	r.level = 30
	r.passives["strategist"] = "gold"
	r.passives["lawn_driver"] = "blue"
	r.passives["juggler"] = "white"
	var b := MintBattle.new(r, "", false, true)
	_ok(b.endless and b.has_modifier("overcast") and b.has_modifier("dog_pack"), "Endless starts with overcast + dog_pack")
	_ok(b.sun > int(c.tuning.INITIAL_SUN) and b.mowers.size() == 2 and not r.active_items.is_empty(), "Endless triggers fresh-stage entry buffs")
	_ok(b.endless_boss_buffs.is_empty(), "No boss buffs active before bosses arrive")
	# Spawn first Gargantuar & Dancer -> buffs silently activate
	b.add_boss("gargantuar", 0, false)
	_ok(b.has_boss_buff("gargantuar"), "Gargantuar boss buff activates on first spawn")
	var z_boosted := b.add_zombie(1, "normal", false)
	var z_plain := MintZombie.new("normal", 1, r)
	_ok(z_boosted.max_life > z_plain.max_life * 2.0, "Gargantuar endless buff boosts subsequent zombies")
	b.add_boss("writer", -1, false)
	b.add_boss("writer", -1, false)
	var writers := b.zombies.filter(func(z: MintZombie) -> bool: return z.id == "writer")
	var rows := {}
	for w: MintZombie in writers: rows[w.row] = true
	_ok(writers.size() == 2 and rows.size() == 2, "Endless caps simultaneous writers at 2 on distinct rows")
	var third := b.add_boss("writer", -1, false)
	_ok(third.id != "writer", "3rd writer while 2 active converts to non-writer Boss")
	_ok(not b.waves.finished and not b.waves.final_wave_started(), "Endless waves never finish or lock last_stand")
