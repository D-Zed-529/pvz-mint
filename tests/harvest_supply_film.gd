extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var folder := args[0]
	var before := args.has("before")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1200, 720)
	var catalog := MintCatalog.from_baseline()
	var run := MintRun.new(catalog, 112)
	run.level = 8
	run.coins = 420
	var shop := MintIntermission.new(run)
	shop.offers.passives = [
		{"kind": "passive", "id": "membership_card", "rarity": "gold", "price": 62},
		{"kind": "passive", "id": "butter_time", "rarity": "gold", "price": 52},
		{"kind": "passive", "id": "five_flora", "rarity": "gold", "price": 60},
		{"kind": "passive", "id": "super_wallnut", "rarity": "gold", "price": 67},
	]
	var store = load("res://scenes/shop.tscn").instantiate()
	store.state = shop
	root.add_child(store)
	await create_timer(0.27).timeout
	var items: Array[Texture2D] = []
	# r109 adopted the thin frame for white, blue and purple batteries on the
	# market only. Check that exception independently of the original gold rule.
	var nonmarket: MintCard = load("res://scenes/components/garden_card.tscn").instantiate()
	nonmarket.hide()
	nonmarket.size = Vector2(121,132)
	root.add_child(nonmarket)
	for quality: String in catalog.rarities:
		shop.offers.items = [{"kind": "item", "id": "fertilizer", "rarity": quality, "price": 24},
			{"kind": "item", "id": "sun_battery", "rarity": quality, "price": 34}]
		store.update_market(false)
		await process_frame
		var fertilizer: MintCard = store.market_cards.items[0][0]
		var battery: MintCard = store.market_cards.items[1][0]
		if items.is_empty(): items.assign([fertilizer.portrait.texture, battery.portrait.texture])
		if fertilizer.portrait.texture != items[0] or battery.portrait.texture != items[1]:
			return _fail("items keep one portrait across editions")
		var gold: MintCard = store.market_cards.passives[0][0]
		var ornate: MintCard = store.market_cards.passives[1][0]
		var legacy: MintCard = store.market_cards.passives[3][0]
		var gold_frame := MintRarityFrame.texture("gold")
		if gold.surface.texture != gold_frame or legacy.surface.texture != gold_frame or ornate.surface.texture != gold_frame:
			return _fail("all gold cards must share one frame")
		nonmarket.configure("sun_battery",quality,items[1],catalog.items.sun_battery.name)
		var tier := MintRarityFrame.texture(quality)
		if not battery.market_listing or fertilizer.surface.texture != tier or battery.surface.texture != tier or nonmarket.surface.texture != tier:
			return _fail("the real shared frame is independent of the item or scene: " + quality)
		if not before:
			for item: Texture2D in items:
				if not item is AtlasTexture or item.atlas.resource_path.get_file() != "harvest_supply_icons.png":
					return _fail("the bag and battery use dedicated painted portraits")
			for card: MintCard in [gold, fertilizer]:
				if card.caption.position.y < card.portrait.get_rect().end.y or card.footer.position.y < card.caption.get_rect().end.y:
					return _fail("portraits, names and prices have distinct space")
		if not await _capture(folder, "shelf-" + quality): return _fail("each true rarity on the shelf")
	var fertilizer: MintCard = store.market_cards.items[0][0]
	var battery: MintCard = store.market_cards.items[1][0]
	nonmarket.queue_free()
	var starting := run.coins
	fertilizer.pressed.emit()
	battery.pressed.emit()
	await create_timer(0.29).timeout
	var bag: Node = store.get_node("Bag/Inventory/Slots")
	var left := bag.get_child(0) as MintCard
	var right := bag.get_child(1) as MintCard
	if run.coins != starting - 58 or not fertilizer.sold or not battery.sold or left.portrait.texture != items[0] or right.portrait.texture != items[1]:
		return _fail("actual purchase and bag use the same art and original prices")
	root.size = Vector2i(800, 480)
	right.mouse_entered.emit()
	await create_timer(0.29).timeout
	if store.tip.icon.texture != items[1] or store.tip.description.text != catalog.description(catalog.items.sun_battery, "gold"):
		return _fail("bag tooltip using original gold action")
	if not await _capture(folder, "bag-small"): return _fail("compact sold cards and bag tooltip")
	root.remove_child(store)
	store.queue_free()

	var reward := MintReward.new(run, true)
	reward.offers = [{"id": "membership_card", "rarity": "gold"}, {"id": "super_wallnut", "rarity": "gold"},
		{"id": "plump_corn", "rarity": "gold"}]
	var table = load("res://scenes/reward.tscn").instantiate()
	table.state = reward
	root.add_child(table)
	await create_timer(0.58).timeout
	table.cards[0].mouse_entered.emit()
	table.cards[0].pressed.emit()
	await create_timer(0.26).timeout
	if not table.cards[0].selected or table.cards[2].surface.texture != MintRarityFrame.texture("gold") or table.get_node("Actions/Confirm").disabled:
		return _fail("the golden reward keeps selection and the same rank frame")
	if not await _capture(folder, "gold-reward-small"): return _fail("actual golden reward")
	root.remove_child(table)
	table.queue_free()

	root.size = Vector2i(1200, 720)
	var world := MintBattle.new(run)
	world.waves.next_regular_ms = 30000.0
	world.next_sky = 30000.0
	var cell := Vector2i(3, 2)
	var at := world.lawn.cell_rect(cell).get_center()
	var plant := world.add_plant("peashooter", cell)
	world.spawn_sun(at + Vector2(140, 10), at.y + 10)
	var board = load("res://scenes/battle.tscn").instantiate()
	board.state = world
	root.add_child(board)
	await create_timer(0.09).timeout
	board._select_item(1)
	# The cursor is suppressed over the HUD. Drive the same canvas events as
	# tactical_bag_art instead of depending on the desktop's pointer position.
	var cursor := InputEventMouseMotion.new()
	cursor.position = Vector2(970,25)
	root.push_input(cursor, true)
	await process_frame
	await process_frame
	if board.hud.held.visible: return _fail("battery cursor over status rail")
	cursor = InputEventMouseMotion.new()
	cursor.position = board.projection.point(at + Vector2(190,0))
	root.push_input(cursor, true)
	await create_timer(0.065).timeout
	if not await _capture(folder, "battery-held"): return _fail("compare the item and sunlight in battle")
	if not board.hud.held.visible or board.hud.held.texture != items[1]:
		return _fail("battle selection must use the battery (%s, %s, %s)" % [board.item_key, board.hud.held.visible, world.run.active_items])
	var sun := world.sun
	board._use_item(at + Vector2(190, 0))
	if world.suns.size() != 9 or world.sun != sun or run.active_items.has("sun_battery|gold"):
		return _fail("eight generated suns and no direct credit")
	board._select_item(0)
	board._use_item(at)
	var duration := float(catalog.value(catalog.items.fertilizer, "gold")) * 1000.0
	if not is_equal_approx(plant.fertilizer_until, world.now + duration) or run.active_items.has("fertilizer|gold"):
		return _fail("fertilizer's original duration and consumption")
	print("PASS: gold card, protected ornate editions, supply art, economy and combat actions")
	quit()

func _capture(folder: String, name: String) -> bool:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().save_png(folder.path_join(name + ".png")) == OK

func _fail(reason: String) -> void:
	printerr("FAIL: " + reason)
	quit(1)
