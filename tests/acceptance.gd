extends SceneTree

var failed := 0

func _initialize() -> void:
	call_deferred("_test")

func _check(condition: bool, message: String) -> void:
	if not condition:
		failed += 1
		printerr("FAIL: ", message)

func _test() -> void:
	var c := MintCatalog.from_baseline()
	_items(c)
	_zombies(c)
	await _full_campaign(c)
	if failed == 0: print("PASS: 16件道具接口、各僵尸与Boss、30关计时/转场与最终结算")
	quit(1 if failed else 0)

func _with_item(c: MintCatalog, id: String, quality: String = "white") -> MintBattle:
	var run := MintRun.new(c, 330)
	run.add_item(id, quality)
	var battle := MintBattle.new(run)
	battle.now = 8000.0
	return battle

func _items(c: MintCatalog) -> void:
	var cell := Vector2i(2, 1)
	var pos := Vector2(285, 250)
	var b := _with_item(c, "first_aid")
	var p := b.add_plant("wallnut", cell)
	p.health = 20
	_check(MintItems.activate_in_battle(b, "first_aid|white", pos) and p.health == 220, "急救 +200")
	b = _with_item(c, "pumpkin", "gold")
	p = b.add_plant("wallnut", cell)
	_check(MintItems.activate_in_battle(b, "pumpkin|gold", pos) and p.shield == 1200, "金南瓜罩1200")
	p.damage(500, b.now, b.run)
	_check(p.shield == 700 and p.health == p.max_health, "先消耗护罩")
	b = _with_item(c, "fertilizer", "blue")
	p = b.add_plant("sunflower", cell)
	_check(MintItems.activate_in_battle(b, "fertilizer|blue", pos) and p.fertilizer_until == b.now + 5000, "蓝肥料持续5秒")
	b = _with_item(c, "spikeweed")
	_check(MintItems.activate_in_battle(b, "spikeweed|white", pos) and not b.plants[cell].blocks and b.plants[cell].expiry == b.now + 10000, "白地刺不阻挡，10秒寿命")
	b = _with_item(c, "garlic", "purple")
	_check(MintItems.activate_in_battle(b, "garlic|purple", pos) and b.plants[cell].health == 900, "紫大蒜900生命")
	b = _with_item(c, "ice_shroom", "gold")
	var normal := b.add_zombie(1, "normal")
	var boss := b.add_boss("gargantuar", 2)
	_check(MintItems.activate_in_battle(b, "ice_shroom|gold", pos) and normal.freeze_until == b.now + 10000 and boss.freeze_until == 0, "寒冰菇不冻结Boss")
	b = _with_item(c, "melon_meteor")
	normal = b.add_zombie(1, "normal")
	normal.x = 280
	boss = b.add_boss("winged", 1)
	boss.x = 280
	_check(MintItems.activate_in_battle(b, "melon_meteor|white", pos) and normal.life == -800 and boss.life == boss.max_life, "西瓜陨石范围伤害，翼人免疫")
	b = _with_item(c, "coin_magnet", "purple")
	_check(MintItems.activate_in_battle(b, "coin_magnet|purple", pos) and b.magnet_until == b.now + 20000, "紫金币磁铁20秒")
	b = _with_item(c, "sun_battery", "gold")
	_check(MintItems.activate_in_battle(b, "sun_battery|gold", pos) and b.suns.size() == 8 and b.sun == 100, "金电池生成8阳光，不直接到账")
	b = _with_item(c, "time_hourglass", "blue")
	normal = b.add_zombie(1, "normal")
	normal.x = 400
	_check(MintItems.activate_in_battle(b, "time_hourglass|blue", pos) and normal.x == 590 and normal.released_until == b.now + 1000, "蓝沙漏后退两格")
	b = _with_item(c, "wrench", "gold")
	_check(MintItems.activate_in_battle(b, "wrench|gold", pos) and b.mowers[0].row == 1, "扳手指定行创建小车")
	b = _with_item(c, "lucky_coin", "gold")
	_check(MintItems.activate_in_battle(b, "lucky_coin|gold", pos) and b.run.coins in range(50, 201), "金币范围50～200")
	b = _with_item(c, "copy_glove", "blue")
	b.run.add_item("mint", "gold")
	_check(not MintItems.activate_in_battle(b, "copy_glove|blue", pos, "", "mint|gold"), "不能复制更高稀有度")
	b.run.active_items.erase("mint|gold")
	b.run.add_item("mint", "blue")
	_check(MintItems.activate_in_battle(b, "copy_glove|blue", pos, "", "mint|blue") and b.run.active_items["mint|blue"] == 2, "同阶复制一件")
	b = _with_item(c, "shopping_catalog", "gold")
	b.run.coins = 100
	var shop := MintIntermission.new(b.run)
	var locked: Dictionary = shop.offers.items[0]
	b.run.toggle_shop_lock(locked)
	shop.pick("item", "shopping_catalog|gold")
	_check(shop.apply_catalog() and shop.offers.items[0] == locked and b.run.shop_refresh_count == 0 and not b.run.active_items.has("shopping_catalog|gold"), "金目录换货且不换锁定或收费")
	# Mint and watering-can duration/target behavior are exercised in battle_checks.gd.

func _zombies(c: MintCatalog) -> void:
	var run := MintRun.new(c, 923)
	var world := MintBattle.new(run)
	var z := world.add_zombie(2, "newspaper")
	z.life = z.max_life * 0.75
	world.advance(0.001)
	_check(not z.upgraded and z.targetable(), "读报愣住期间仍可攻击")
	world.advance(0.5)
	_check(z.upgraded and z.speed == 44 and z.bite_interval == 1000 and z.bite == 100, "读报速度/频率翻倍，伤害不变")
	z = world.add_zombie(4, "pole_vault")
	var wall := world.add_plant("wallnut", Vector2i(4, 4))
	z.x = wall.bounds.end.x + 5
	world.advance(0.05)
	world.advance(0.65)
	_check(z.upgraded and z.x + z.width < wall.bounds.position.x and wall.health == wall.max_health, "撑杆只跳一次")
	z = world.add_zombie(0, "exploder")
	wall = world.add_plant("wallnut", Vector2i(3, 0))
	z.x = wall.bounds.get_center().x - 10
	world.advance(0.001)
	world.advance(0.5)
	_check(z.life == 0 and wall.health == 0, "自爆按接触格结算")
	z = world.add_boss("gargantuar", 0)
	z.life = z.max_life * 0.8
	world.advance(0.02)
	_check(z.upgraded and world.zombies.any(func(actor: MintZombie) -> bool: return actor.id == "imp"), "巨人80%扔小鬼")
	z = world.add_boss("dancer", 2)
	_check(z.followers.size() == 4, "四名伴舞")
	var follower: MintZombie = z.followers.front
	follower.life = 0
	world.advance(0.002)
	world.advance(3.0)
	_check(z.followers.front != follower and z.followers.front.life > 0, "伴舞3秒重召")
	for id: String in ["normal","conehead","buckethead","football","imp","worker_normal","worker_conehead","worker_buckethead","winged","miner","writer"]:
		z = world.add_zombie(3, id)
		_check(z.life > 0.0, "单位可生成 " + id)

func _full_campaign(catalog: MintCatalog) -> void:
	var app = load("res://scenes/campaign.tscn").instantiate()
	var temp_root := OS.get_environment("TEMP").path_join("pvz-acceptance-" + str(OS.get_process_id()))
	app.storage = MintBackyards.new(temp_root, temp_root.path_join("yards"))
	root.add_child(app)
	current_scene = app
	app._start_campaign(catalog.tuning.DEFAULT_PLANT_LOADOUT)
	for number in range(1, 31):
		_check(app.mode == "game" and app.run.level == number, "进入关卡 %d" % number)
		var boss_level := number in [10,20,30]
		_check(app.battle.waves.duration_ms == (240000 if boss_level else 120000), "第%d关战斗时长" % number)
		app.battle.sun = 0
		app.battle.done = true
		app._battle_ended(true)
		if number == 30:
			_check(app.mode == "end", "最终胜利，不展示无用奖励")
		elif boss_level:
			_check(app.mode == "reward" and app.reward.gold, "奖励稀有度与关卡一致 %d" % number)
			var reward_node = app.get_node("Stage").get_child(0)
			reward_node.advanced.emit()
			_check(app.mode == "shop", "Boss 奖励后进商店")
			app.shop_view.next_requested.emit()
		elif not app.battle.elite_id.is_empty():
			_check(app.mode == "elite_coins", "精英关先领金币 %d" % number)
			app.settlement.elite_coins_left = 0
			app._resume_elite_reward()
			_check(app.mode == "reward" and not app.reward.gold and app.reward.elite, "精英关金币后进精英奖励 %d" % number)
			var elite_reward = app.get_node("Stage").get_child(0)
			elite_reward.advanced.emit()
		elif number % 2 == 1:
			_check(app.mode == "reward" and not app.reward.gold, "奖励稀有度与关卡一致 %d" % number)
			var reward_node = app.get_node("Stage").get_child(0)
			reward_node.advanced.emit()
		else:
			_check(app.mode == "shop", "偶数关进补给铺 %d" % number)
			app.shop_view.next_requested.emit()
		await process_frame
	# The 30th scene starts the victory cue as it appears; let it finish before shutdown.
	for cue: AudioStreamPlayer in app.get_node("Stage").find_children("*", "AudioStreamPlayer", true, false):
		if cue.playing: await cue.finished
	await preload("res://tests/scene_cleanup.gd").finish(self, app)
