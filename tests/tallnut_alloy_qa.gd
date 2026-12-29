extends SceneTree

const ALLOY := "alloy_watermelon"
const JUICE := "splash_watermelon"
const TALL := "tall_wallnut"
var cat := MintCatalog.from_baseline()
var errors := 0

func _initialize() -> void:
	call_deferred("_run")

func require(ok: bool, label: String) -> void:
	if ok: return
	errors += 1
	printerr("FAIL: ",label)

func fresh() -> MintRun:
	var run := MintRun.new(cat, 13854)
	run.apply_wisdom({ALLOY:true,"hot_watermelon":true})
	if "watermelon" not in run.plant_loadout: run.plant_loadout.append("watermelon")
	run.coins = 9999
	return run

func offer(id: String, rarity := "gold") -> Dictionary:
	return {"kind":"passive","id":id,"rarity":rarity,"price":25}

func test_alloy() -> void:
	var run := fresh()
	var juice := offer(JUICE)
	var alloy := offer(ALLOY)
	var replacement := offer("bounce_watermelon")
	var shop := MintIntermission.new(run, {"passives":[juice,alloy,replacement],"items":[]})
	require(run.toggle_shop_lock(juice) and run.is_shop_offer_locked(juice),"juice valid and lockable before alloy")
	require(shop.buy(alloy),"buy alloy with stale juice already present")
	require(not run.is_shop_offer_locked(juice) and not run.toggle_shop_lock(juice),"stale lock removed and cannot relock")
	var after := run.coins
	require(not shop.buy(juice) and run.coins == after and not juice.get("sold",false),"stale slot cannot spend or acquire")
	require(run.shop_purchase_block(juice) == "已被合金西瓜覆盖","stale quote discloses why it is blocked")
	require(shop.offers.passives[2] == replacement, "existing offers not re-rolled")
	for rarity: String in cat.rarities:
		require(not run.can_offer_passive(JUICE,rarity), "no offer at "+rarity)
	for i in range(35):
		for row in run.generate_shop().values():
			require(not row.any(func(card): return card.id == JUICE),"no new juice shop")
		require(not run.generate_elite_passive_offers(8).any(func(card): return card.id == JUICE),"no elite juice reward")
		for rarity: String in cat.rarities:
			require(not run.generate_passive_offers(8,rarity).any(func(card): return card.id == JUICE),"no regular juice reward")
	var reverse := fresh()
	require(reverse.acquire_passive(JUICE,"gold"),"buy juice first")
	require(reverse.can_offer_passive(ALLOY,"gold"),"juice does not block alloy")
	require(reverse.acquire_passive(ALLOY,"gold"),"alloy still allowed")
	require(not reverse.has_passive(JUICE) and not reverse.passive_ids_by_quality().has(JUICE),"removed from owned list")
	require(reverse.acquire_passive("bounce_watermelon","gold") and reverse.acquire_passive("ice_watermelon","gold"),"alloy compatible with bounce and ice")
	var warm := fresh()
	require(warm.acquire_passive(ALLOY,"gold") and warm.acquire_passive("hot_watermelon","gold"),"alloy compatible with fire")
	var legacy := MintCheckpoint.pack(null,shop)
	legacy.run_state.erase("alloy_splash_retired")
	legacy.run_state.passives[JUICE] = "gold"
	legacy.run_state.locked_shop_offers = [juice]
	legacy.run_state.locked_shop_offer = juice
	var restored := MintCheckpoint.restore(cat,legacy)
	require(restored.run.has_passive(ALLOY) and not restored.run.has_passive(JUICE),"legacy dual ownership migrated")
	require(restored.run.locked_shop_offers.is_empty() and not restored.shop.buy(restored.shop.offers.passives[0]),"legacy shop stale slot blocked")
	# The player can deliberately sell Alloy, but never reopens the juice pool in this run.
	run.passives["trade_genius"] = "gold"
	run.shop_sale_available = true
	require(run.sell_owned("passive",ALLOY) > 0 and not run.has_passive(ALLOY),"alloy sale fixture")
	require(not run.can_offer_passive(JUICE,"gold") and not shop.buy(juice),"selling alloy cannot reopen the juice pool")
	var sold_restore: MintRun = MintCheckpoint.restore(cat,MintCheckpoint.pack(null,shop)).run
	require(not sold_restore.has_passive(ALLOY) and not sold_restore.can_offer_passive(JUICE,"gold"),"sale plus save retains the retirement")
	sold_restore.reset()
	if "watermelon" not in sold_restore.plant_loadout: sold_restore.plant_loadout.append("watermelon")
	require(sold_restore.can_offer_passive(JUICE,"gold"),"next run resets the gate")
	print("ALLOY: shop, locks, rewards, old save, sale permanence and compatibility verified")

func test_health() -> void:
	var empty := fresh()
	empty.plant_loadout.erase("wallnut")
	require(not empty.can_offer_passive(TALL,"white"),"absent when walnut not in deck")
	var run := fresh()
	var base: float = cat.plants.wallnut.health
	var normal := MintBattle.new(run)
	var normal_hp := normal.add_plant("wallnut",Vector2i(0,0))
	for i in range(cat.rarities.size()):
		var rarity: String = cat.rarities[i]
		require(run.acquire_passive(TALL,rarity),"upgrade "+rarity)
		var b := MintBattle.new(run)
		var p := b.add_plant("wallnut",Vector2i(0,0))
		require(is_equal_approx(p.max_health, base * [1.0,1.25,1.5,2.0][i]) and is_equal_approx(p.health,p.max_health),"real walnut HP "+rarity)
		require(load("res://scripts/ui/seed_looks.gd").portrait("wallnut",run) == "wallnut_tall","seed art "+rarity)
		require(p.bounds == normal_hp.bounds and p.blocks_flight() and p.blocks_vault(),"tall nut shares ground collision but blocks special movement "+rarity)
		print("TALL ",rarity,": ",p.max_health)
	run = fresh()
	require(run.acquire_passive(TALL,"blue") and run.acquire_passive("super_wallnut","blue") and run.acquire_passive("master_gardener","gold") and run.acquire_passive("five_flora","white"),"stack fixture")
	var b := MintBattle.new(run)
	var tall := b.add_plant("wallnut",Vector2i(0,0))
	require(is_equal_approx(tall.max_health,5250.0),"fixed 3000 x (1 + .25 + .50)")
	tall.health = tall.max_health * 0.60
	for i in range(4):
		b.add_plant(["sunflower","peashooter","starfruit","corn_thrower"][i],Vector2i(i+1,0))
	b._plant_synergy()
	require(is_equal_approx(tall.max_health,6000.0) and is_equal_approx(tall.health,3600.0),"fixed 3000 x (1 + .25 + .50 + .25), no healing fraction")
	require(is_equal_approx(tall.direct_damage(20.0),25.0),"five flora damage remains independent multiplier")
	var packed := MintCheckpoint.pack(b)
	var restored: MintBattle = MintCheckpoint.restore(cat,packed).battle
	var replant: MintPlant = restored.plants[Vector2i(0,0)]
	require(is_equal_approx(replant.health,3600.0) and is_equal_approx(replant.health_base_amount,3000.0),"per-plant HP and base survive save")
	restored.plants.erase(Vector2i(4,0))
	restored._plant_synergy()
	require(is_equal_approx(replant.max_health,5250.0) and is_equal_approx(replant.health,3150.0),"same fraction when conditional boost turns off")
	require(is_equal_approx(replant.direct_damage(20.0),20.0),"damage still goes back to baseline")
	var legacy := MintCheckpoint.pack(b)
	var old_state: Dictionary = legacy.battle.plants[0]
	old_state.erase("health_base_amount")
	old_state.base_health = 5000
	old_state.max_health = 6250
	old_state.health = 3750
	var moved: MintBattle = MintCheckpoint.restore(cat,legacy).battle
	var patched: MintPlant = moved.plants[Vector2i(0,0)]
	require(is_equal_approx(patched.max_health,6000.0) and is_equal_approx(patched.health,3600.0),"old checkpoint migrates with HP fraction")
	print("HEALTH: fixed and percentage stack = ", tall.max_health,", remaining=",tall.health," at 60%")

func _run() -> void:
	test_alloy()
	test_health()
	if errors == 0: print("PASS: tall walnut, additive HP, alloy replacement and save migration")
	quit(errors)

