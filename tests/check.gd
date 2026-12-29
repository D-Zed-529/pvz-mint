extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: ", message)

func _run() -> void:
	var catalog := MintCatalog.from_baseline()
	_check_catalog(catalog)
	_check_run(catalog)
	_check_schedule(catalog)
	if failures == 0:
		print("PASS: 基线资源、跨关经济、出怪时间表")
	quit(1 if failures else 0)

func _check_catalog(catalog: MintCatalog) -> void:
	check(catalog.plants.size() == 12, "12 植物")
	check(catalog.passives.size() == 140, "140 被动")
	check(catalog.items.size() == 16, "16 主动")
	check(catalog.tuning.BOSS_TYPES.size() == 5, "5 Boss")
	check(catalog.tuning.CAMPAIGN_LEVELS == 30, "30 关")
	check(catalog.tuning.BOSS_LEVELS == [10, 20, 30], "Boss 关卡编号")
	check(catalog.tuning.GAME_DURATION == 120 and catalog.tuning.BOSS_LEVEL_DURATION == 240,
		"普通/Boss 关时长")
	check(catalog.value(catalog.passives.split_pea, "gold") == 80, "裂荚金色基础伤害")
	check(catalog.value(catalog.items.mint, "white") == 2, "白薄荷持续时间")
	for id: String in catalog.plants:
		var portrait_path := "res://assets/combat/watermelon_painted_portrait.png" if id == "watermelon" else "res://assets/portraits_v2/plants/%s.png" % id
		check(ResourceLoader.exists(portrait_path),
			"植物立绘: " + id)

func _check_run(catalog: MintCatalog) -> void:
	var run := MintRun.new(catalog, 20261206)
	check(run.boss_order.size() == 3 and run.boss_order.count(run.boss_order[0]) == 1 and run.boss_order[1] != run.boss_order[2], "Boss 无重复")
	check(run.boss_for_level(20) == run.boss_order[1] and run.boss_for_level(21) == "", "Boss 分布")
	check(run.has_valid_loadout(run.plant_loadout), "默认编队有效")
	run.plant_loadout.erase("peashooter")
	check(not run.can_offer_passive("princess_knight", "white") and not run.can_offer_passive("split_pea", "white"), "专属和联动过滤")
	run.plant_loadout = catalog.tuning.DEFAULT_PLANT_LOADOUT.duplicate()
	check(run.acquire_passive("double_pea", "blue") and run.acquire_passive("gatling_pea", "purple") and not run.has_passive("double_pea"), "机枪覆盖双发")
	check(run.acquire_passive("fire_pea", "gold") and not run.can_offer_passive("ice_pea", "gold") and run.acquire_passive("ice_fire", "gold") and run.has_passive("ice_pea"), "冰火冲突与补齐")
	run.level = 2
	run.coins = 130
	run.enter_shop()
	var offers := run.generate_shop()
	check(offers.passives.size() == 3 and offers.items.size() == 3, "商店默认货架")
	var offer: Dictionary = offers.items[0]
	check(run.toggle_shop_lock(offer) and run.generate_shop().items[0] == offer, "刷新保留锁定商品")
	check(run.refresh_cost() == 5 and run.pay_refresh() and run.refresh_cost() == 10, "刷新首价与翻倍")
	var purchase := run.shop_purchase_price(offer)
	var balance := run.coins
	check(run.buy_offer(offer) and run.coins == balance - purchase and run.locked_shop_offer.is_empty(), "购物扣款并解锁")
	check(run.add_item(offer.id, offer.rarity, 2) and run.active_items[run.item_key(offer.id, offer.rarity)] == 3, "同名同稀有度叠加")
	check(run.acquire_passive("trade_genius", "white") and run.acquire_passive("membership_card", "white"), "商店能力取得")
	run.enter_shop()
	check(run.sell_owned("passive", "membership_card") == 13 and not run.shop_sale_available, "出售会员卡按出售前折扣计价，每店一次")
	var saved := run.to_dict()
	var restored := MintRun.new(catalog)
	restored.load_dict(saved)
	check(saved == restored.to_dict(), "跨关状态存档轮转")
	check(MintRun.new(catalog).calculate_level_settlement(1500).sun_coins == 50, "原始结算上限")

func _check_schedule(catalog: MintCatalog) -> void:
	var run := MintRun.new(catalog, 89)
	var waves := MintWaves.new(run)
	var spawns := []
	waves.zombie_queued.connect(func(row: int, kind: String) -> void: spawns.append([row, kind]))
	waves.advance(14999)
	check(spawns.is_empty(), "首只僵尸未提前")
	waves.advance(15000)
	check(spawns.size() == 1 and spawns[0][1] == "normal", "15秒首只僵尸")
	waves.advance(54000)
	check(spawns.size() == 5 and spawns.map(func(spawn: Array) -> int: return spawn[0]).all(
		func(row: int) -> bool: return row >= 0), "前五只轮换行")
	var used := {}
	for row in spawns:
		used[row[0]] = true
	check(used.size() == 5, "前五只分布五行")
	waves.advance(90000)
	check(waves.final_wave_started() and waves.burst_spawned == 1, "普通关90秒集结")
	waves.advance(120000)
	var count := spawns.size()
	waves.advance(140000)
	check(waves.finished and count == spawns.size(), "120秒后不再出怪")
	run.level = 20
	run.boss_order = ["dancer", "miner", "winged"]
	waves = MintWaves.new(run)
	spawns.clear()
	waves.zombie_queued.connect(func(row: int, kind: String) -> void: spawns.append([row, kind]))
	var bosses := []
	waves.boss_queued.connect(func(kind: String) -> void: bosses.append(kind))
	waves.advance(139999)
	check(waves.burst_spawned == 15 and bosses.is_empty(), "Boss 第一波及爆发数量")
	waves.advance(209999)
	check(waves.completed_waves == [1] and not waves.final_wave_started(), "Boss 两波之间恢复普通刷怪")
	waves.advance(240000)
	check(waves.finished and waves.burst_spawned == 34 and bosses == ["miner"], "第二波生成一个Boss后240秒停刷")
	check(spawns.any(func(spawn: Array) -> bool: return spawn[1].begins_with("worker_")), "矿工帮工")
	check(not waves.random_pool().has("normal") and waves.random_pool().has("newspaper"), "中期随机池")
	run.level = 21
	check(not MintWaves.new(run).random_pool().has("conehead"), "后期随机池")
