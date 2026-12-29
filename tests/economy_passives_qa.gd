extends SceneTree
const TREASURY := "sun_collector"
var failures := 0
var catalog := MintCatalog.from_baseline()

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, label: String) -> void:
	if ok: return
	failures += 1
	printerr("FAIL: ",label)

func stock(id: String, tier: String = "white", kind: String = "passive") -> Dictionary:
	return {"kind":kind,"id":id,"rarity":tier,"price":10}

func purchase(store: MintIntermission, id: String, tier: String, kind := "passive") -> bool:
	var listing := stock(id, tier, kind)
	store.offers[kind + "s"].append(listing)
	return store.buy(listing)

func check_models() -> void:
	var ladder := ["white","blue","purple","gold"]
	for i in ladder.size():
		var r := MintRun.new(catalog, 101)
		r.level = 5
		r.coins = 500
		r.passives["free_purchase"] = ladder[i]
		var shop := MintIntermission.new(r)
		var maximum := (i + 1) * 2
		check(r.free_purchases == maximum, "free shop starts with selected tier")
		for unit in maximum:
			check(purchase(shop, "sun_battery", "white", "item"), "free goods available")
		check(not purchase(shop, "sun_battery","white","item") and r.coins == 500 and r.free_purchases == 0, "all goods after fixed quota are blocked")
		r.invested_coins = 1000
		r.passives["financial_expert"] = ladder[i]
		r.passives[TREASURY] = ladder[i]
		for sun in [2999,3000,3001]:
			var result := r.calculate_level_settlement(sun)
			check(result.finance_coins == 100 * (i + 1), "10/20/30/40% finance payout")
			check(result.collector_coins == (50 * (i + 1) if sun >= 3000 else 0), "collector threshold includes exactly 3000")
	var run := MintRun.new(catalog, 102)
	run.level = 5
	run.coins = 500
	run.passives["refresh_ticket"] = "purple"
	var store := MintIntermission.new(run)
	check(store.refresh() and store.refresh() and run.free_refreshes == 1, "spend two refreshes")
	check(purchase(store, "refresh_ticket","gold") and run.free_refreshes == 2, "+1 extra refresh, not whole tier")
	check(run.coins == 490 and store.refresh() and store.refresh() and run.free_refreshes == 0, "upgraded remaining refreshes actually usable")
	check(store.refresh() and run.coins < 490 and run.shop_refresh_count == 1, "normal paid refresh after using all credits")
	check(purchase(store, "free_purchase","white") and run.free_purchases == 2, "purchasing starter free quota opens credits")
	check(purchase(store, "sun_battery","white","item") and purchase(store, "free_purchase","blue") and run.free_purchases == 2, "free quota upgrade counts as a purchase and adds the difference")
	var record := run.to_dict()
	var restored := MintRun.new(catalog, 103)
	restored.load_dict(record)
	check(restored.free_purchases == 2 and restored.free_refreshes == 0, "save retains remaining benefit")
	record.erase("free_purchase_max")
	record.free_purchases = 1
	restored.load_dict(record)
	check(restored.free_purchases == 3, "legacy shop migration keeps prior usage")
	run.passives.clear()
	run.passives["prepared_choice"] = "gold"
	run.passives["choice_problem"] = "gold"
	var elite := MintReward.new(run,false,true)
	check(elite.offers.size() == 7 and elite.limit == 3,"elite offers and picks both account for passive")
	for i in range(3): elite.toggle(i)
	check(elite.chosen == [0,1,2],"elite can simultaneously select three")
	check(MintReward.new(run,true).limit == 1,"boss stays single pick")

func stage(game: Node) -> Node:
	return game.get_node("Stage").get_child(0)

func await_test(checker: Callable, ticks := 700) -> bool:
	for i in ticks:
		if checker.call(): return true
		await process_frame
	return false

func _run() -> void:
	var base := OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	var temp := OS.get_environment("TEMP").replace("\\","/").simplify_path()
	if base.get_base_dir() != temp or not base.get_file().begins_with("MintEconomyQA-") or ProjectSettings.globalize_path("user://").simplify_path().trim_suffix("/") != base.path_join("PVZ Mint Godot"):
		printerr("FAIL: isolated economy QA APPDATA required")
		quit(1)
		return
	check_models()
	Engine.time_scale = 5.0
	change_scene_to_file("res://scenes/title.tscn")
	await process_frame
	await process_frame
	current_scene.get_node("Stack/Play").pressed.emit()
	var game := current_scene
	stage(game).get_node("Yard2").pressed.emit()
	stage(game).get_node("NewCampaign").pressed.emit()
	stage(game).get_node("Bottom/Fill").pressed.emit()
	stage(game).get_node("Bottom/Start").pressed.emit()
	if game.mode != "game":
		printerr("FAIL: title to game")
		quit(1)
		return
	for sun in [2999,3000]:
		game.run.level = 2
		game.run.passives = {TREASURY:"gold","financial_expert":"purple"}
		game.run.invested_coins = 100
		game.run.coins = 17
		game._new_battle(false)
		game.battle.sun = sun
		game.battle.done = true
		game.battle_view.next_requested.emit(true)
		var expected: int = 17 + game.run.sun_coin_reward_cap() + 30 + (200 if sun >= 3000 else 0)
		if sun >= 3000:
			if not await await_test(func() -> bool: return game.mode == "game" and int(game.settlement.get("credited",0)) > 0):
				check(false,"did not reach unsettled animation")
				break
			game.battle_view.pause_requested.emit()
			game.panel.get_child(1).pressed.emit()
			await process_frame
			await process_frame
			var save := MintBackyards.new().read(2)
			check(int(save.get("settlement",{}).get("collector",0)) == 200,"save preserves qualified pending collector before sun consumption")
			current_scene.get_node("Stack/Continue").pressed.emit()
			game = current_scene
			stage(game).get_node("Yard2").pressed.emit()
			stage(game).get_node("ResumeCampaign").pressed.emit()
		check(await await_test(func() -> bool: return game.mode == "shop") and game.run.coins == expected, "live collector settlement expected %d from %d" % [expected,sun])
	if failures == 0:
		print("PASS: elite picks, free goods and refresh upgrades, finance and live collector threshold/continuation")
	await preload("res://tests/scene_cleanup.gd").finish(self, current_scene)
	quit(1 if failures else 0)

