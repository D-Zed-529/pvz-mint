extends SceneTree

var errors := 0

func _initialize() -> void:
	call_deferred("_test")

func expect(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL: ", message)

func _test() -> void:
	var catalog := MintCatalog.from_baseline()
	var run := MintRun.new(catalog, 19)
	run.level = 20
	run.boss_order = ["winged", "dancer", "writer"]
	run.passives = {"satellite_orbit": "blue"}
	var world := MintBattle.new(run)
	world.now = 100000.0
	world.waves.early_rows = [4, 2, 0, 1, 3]
	world.waves.started_waves = [1]
	world.waves.warned_waves = [1]
	world.waves.next_regular_ms = 132000
	world.apply_mint(4)
	world.fire_lanes[3] = 107000.0
	var plant := world.add_plant("starfruit", Vector2i(2, 1))
	var dancer := world.add_boss("dancer", 2)
	var companion: MintZombie = dancer.followers.front
	var shot := MintProjectile.new(Vector2(280, 350), 1, 50.0)
	shot.orbit_owner = plant
	shot.type = "star"
	shot.hits[companion.get_instance_id()] = true
	shot.hits[-1] = true
	world.projectiles.append(shot)
	world.cooldowns.starfruit = world.now + 6900
	world.sun = 235
	world.spawn_sun(Vector2(300, 260), 280)
	var space := OS.get_environment("TEMP").path_join("pvz-mint-fixture-" + str(OS.get_process_id()))
	var storage := MintSaveSlots.new(space)
	var packed := MintCheckpoint.pack(world)
	expect(storage.write(1, packed) == OK, "临时目录槽1落盘")
	expect(storage.write(1, packed) == OK, "同一临时槽位覆盖后仍可读")
	expect(storage.summary(1).status == "ready" and storage.summary(2).status == "empty", "三个槽位隔离")
	var out := MintCheckpoint.restore(catalog, storage.read(1))
	var read: MintBattle = out.battle
	expect(read.sun == world.sun and read.now == world.now and read.waves.started_waves == [1], "回到进行中波次")
	expect(read.plants[plant.cell].mint_until == 104000 and read.remaining_cooldown("starfruit") == 6900, "恢复薄荷和冷却")
	expect(read.projectiles[0].orbit_owner == read.plants[plant.cell], "环绕星恢复植物引用")
	var living := read.zombies[0]
	expect(living.followers.front == read.zombies[1] and read.projectiles[0].hits.has(read.zombies[1].get_instance_id()), "恢复伴舞链接与穿透历史")
	expect(read.run.rng.state == run.rng.state and read.fire_lanes[3] == 107000.0, "随机状态与行余火还原")
	run.coins = 1000
	var shop := MintIntermission.new(run)
	var locked: Dictionary = shop.offers.items[0]
	run.toggle_shop_lock(locked)
	shop.pick("item", "shopping_catalog|white")
	expect(storage.write(3, MintCheckpoint.pack(null, shop)) == OK, "商店无需战斗对象即可保存")
	var store: MintIntermission = MintCheckpoint.restore(catalog, storage.read(3)).shop
	expect(store.offers == shop.offers and store.run.locked_shop_offer == run.locked_shop_offer and store.catalog_selected, "续档恢复商店货单、锁定和已选目录")
	var fixture := {
		"version": 4, "scene": "game", "elapsed_time": 30000, "sun": 175, "mint_remaining": 1200,
		"run_state": {"level": 10, "coins": 380, "boss_order": ["miner", "dancer", "writer"]},
		"plants": [{"type": "starfruit", "row": 2, "col": 2, "health": 210, "shot_cooldown": 416}],
		"zombies": [{"type": "miner", "row": 3, "health": 4550, "max_health": 8000, "x": 900.0, "mining_phase": "returning", "mining_remaining": 560}],
		"bullets": [{"x": 300, "y": 350, "row": 2, "element": "star", "star_projectile": true,
			"orbit_owner": {"row": 2, "col": 2}, "orbit_angle": 0.55, "orbit_slot": 1, "damage": 50}],
		"sunshines": [{"x": 364, "y": 400, "target_y": 400, "state": "waiting", "wait_elapsed": 1092}],
		"cooldowns": {"starfruit": 3083}
	}
	for version in [1, 2, 3, 4]:
		fixture.version = version
		var converted := MintLegacyImport.convert(catalog, fixture)
		expect(not converted.is_empty(), "Pygame v%d 结构导入" % version)
		if not converted.is_empty():
			var result: MintBattle = MintCheckpoint.restore(catalog, converted).battle
			expect(result.sun == 175 and result.now == 30000 and result.zombies[0].mining_until == 30560,
				"旧战斗时间轴和矿工返场恢复")
			expect(result.projectiles[0].orbit_owner == result.plants[Vector2i(2, 2)], "旧存档环绕弹体链接恢复")
			expect(result.remaining_cooldown("starfruit") == 3083, "旧档卡片冷却")
			expect(result.run.level == (1 if version == 1 else 10), "旧版缺失字段保持原规则")
	if errors == 0: print("PASS: 三槽隔离、原生战斗和商店续档、旧版 v1–v4 合成存档迁移")
	quit(1 if errors else 0)
