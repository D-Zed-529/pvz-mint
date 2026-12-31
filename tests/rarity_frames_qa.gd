extends "res://tests/scroll_trim_qa.gd"
## Real title / yard / shop / next level and four-tiers fixture. Never use the live user://.

const GRADES := ["white", "blue", "purple", "gold"]
const PASSIVES := ["sun_blessing", "double_pea", "super_wallnut", "satellite_orbit"]
const ITEMS := ["first_aid", "mint", "pumpkin", "time_hourglass"]

func _settle() -> void:
	await create_timer(0.48).timeout
	await _frames(2)

func _range(rack: Node, ids: Array, model: MintRun) -> void:
	for i in ids.size():
		var face := rack.get_child(i).get_node("Paint") as Control
		var card := face.get_child(0) as TextureRect
		var tier := MintRarityFrame.texture(model.passives[ids[i]])
		_expect(card.texture == tier, "victory/defeat reuses the frame for " + ids[i])
		_expect(Rect2(Vector2.ZERO, card.size).grow(-6).encloses((face.get_child(1) as Control).get_rect()), "report artwork inside its frame")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty(): quit(2); return
	folder = args[0].replace("\\", "/").simplify_path()
	if not OS.get_user_data_dir().replace("\\", "/").simplify_path().begins_with(folder + "/"):
		printerr("Refusing a non-isolated save profile")
		quit(2)
		return
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800, 480) if args.has("small") else Vector2i(1200, 720)
	if change_scene_to_file("res://scenes/title.tscn") != OK: quit(2); return
	await _settle()
	var campaign = current_scene
	_click(_find("Yard1"))
	await _settle()
	_click(_find("NewCampaign"))
	await _settle()
	_click(_find("Fill"))
	await _frames()
	_click(_find("Start"))
	await _settle()
	_expect(campaign.mode == "game", "normal title to lawn")
	var run: MintRun = campaign.run
	run.level = 18
	run.coins = 576
	run.base_item_slots = 12
	var stock := {"passives": [], "items": []}
	for i in GRADES.size():
		var rarity: String = GRADES[i]
		_expect(rarity in run.catalog.passives[PASSIVES[i]].rarities and rarity in run.catalog.items[ITEMS[i]].rarities, "fixture uses live editions")
		stock.passives.append({"id": PASSIVES[i], "kind": "passive", "rarity": rarity, "price": [28, 52, 76, 112][i]})
		stock.items.append({"id": ITEMS[i], "kind": "item", "rarity": rarity, "price": [15, 23, 41, 107][i]})
		_expect(run.add_item(ITEMS[i], rarity, i + 2), "inventory fixture")
	for id: String in run.catalog.passives:
		if run.passives.size() == 29: break
		if id not in PASSIVES and id != "free_purchase":
			run.passives[id] = run.catalog.passives[id].rarities[0]
	campaign._show_shop(MintIntermission.new(run, stock))
	await _settle()
	var view = campaign.shop_view
	var bag: Node = view.get_node("Bag/Inventory/Slots")
	for i in GRADES.size():
		var upper: MintCard = view.market_cards.passives[i][0]
		var lower: MintCard = view.market_cards.items[i][0]
		var pocket: MintCard = bag.get_child(i)
		var frame := MintRarityFrame.texture(GRADES[i])
		_expect(upper.surface.texture == frame and lower.surface.texture == frame and pocket.surface.texture == frame, "all current " + GRADES[i] + " sockets share the same texture")
		_expect(upper.size == MintShopTrim.STOCK_SIZE and lower.size == MintShopTrim.STOCK_SIZE, "same shape and shelf contact")
	_expect(view.get_node("Build/Count").text == "29 项", "overflow totals unchanged")
	await _shot("shelf-four-rarities")
	var pointer := Vector2(480, 54)
	var golden: MintCard = view.market_cards.passives[3][0]
	_mouse(golden.get_global_rect().get_center(), Vector2.ONE)
	await _settle()
	_expect(view.tip.visible and view.tip.description.text == run.catalog.description(run.catalog.passives[PASSIVES[3]], "gold"), "full hover description")
	await _shot("shelf-hover")
	_button(golden.get_global_rect().get_center(), true, MOUSE_BUTTON_RIGHT)
	_button(golden.get_global_rect().get_center(), false, MOUSE_BUTTON_RIGHT)
	await _settle()
	_expect(golden.locked and golden.seal.visible and run.locked_shop_offer.id == PASSIVES[3], "shop right-button lock")
	_expect(golden.surface.texture == MintRarityFrame.texture("gold"), "lock never swaps a frame")
	await _shot("shelf-locked")
	var bill := run.coins
	var purple: MintCard = view.market_cards.items[2][0]
	var cost := run.shop_purchase_price(stock.items[2])
	_click(purple)
	_mouse(pointer, Vector2.ONE)
	await _settle()
	_expect(purple.sold and purple.seal.visible and not purple.coin_mark.visible and run.coins == bill - cost, "real purchase and sold stamp")
	_expect(purple.surface.texture == MintRarityFrame.texture("purple") and run.active_items["pumpkin|purple"] == 5, "sold retains frame and item stack")
	await _shot("shelf-sold")
	_click(view.get_node("Buttons/Next"))
	await _settle()
	_expect(campaign.mode == "game" and run.level == 19, "real continue to next lawn")
	var hud = campaign.battle_view.hud
	for i in GRADES.size():
		_expect(hud.bag_slots[i].face.texture == MintRarityFrame.texture(GRADES[i]), "combat-tool trim uses the mother frame")
	await _shot("battle-tool-wells")
	_key(KEY_ESCAPE)
	await _settle()
	_expect(_find("PausePassives") != null and _find("PauseItems") != null, "Esc retained separate stock lists")
	await _shot("esc-stock")
	_key(KEY_ESCAPE)
	await _frames()
	campaign._open_reward(false)
	await _settle()
	var reward = campaign.get_node("Stage").get_child(0)
	var choices: Array = []
	for i in GRADES.size():
		choices.append({"id": PASSIVES[i], "rarity": GRADES[i]})
	reward.state.offers = choices
	reward._draw_cards(false)
	await _settle()
	for i in GRADES.size():
		_expect(reward.cards[i].surface.texture == MintRarityFrame.texture(GRADES[i]) and reward.cards[i].packet != null, "reward uses matching illustrated frame")
	await _shot("reward-four-rarities")
	_click(reward.cards[3])
	await _settle()
	_expect(reward.cards[3].selected and reward.cards[3].seal.visible, "reward selection mark still works")
	await _shot("reward-selected")
	run.passives.clear()
	for i in GRADES.size(): run.passives[PASSIVES[i]] = GRADES[i]
	for victory in [false, true]:
		if victory:
			run.level = 30
			run.boss_victories.assign([10, 20, 30])
			campaign._new_battle(false)
			await _settle()
		campaign._end(victory)
		await _settle()
		_click(_find("OpenReport"))
		await _settle()
		_click(_find("Page1"))
		await _settle()
		var rack := _find("Badges")
		_range(rack, run.passive_ids_by_quality(), run)
		await _shot("clear-badges" if victory else "loss-badges")
	if not errors: print("PASS: four grades shared by items/abilities, bag/HUD/reward/reports, gameplay purchase & lock and .33 layout")
	campaign.queue_free()
	# Give the dummy audio thread time to release the terminal chime at exit.
	await create_timer(0.20).timeout
	quit(1 if errors else 0)
