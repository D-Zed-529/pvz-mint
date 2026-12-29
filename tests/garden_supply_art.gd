extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var folder := OS.get_cmdline_user_args()[0]
	if OS.get_cmdline_user_args().has("wrench"):
		await _wrench(folder)
		return
	if OS.get_cmdline_user_args().has("watering"):
		await _watering(folder, OS.get_cmdline_user_args().has("before"))
		return
	if OS.get_cmdline_user_args().has("pumpkin"):
		await _pumpkin(folder, OS.get_cmdline_user_args().has("before"))
		return
	var catalog := MintCatalog.from_baseline()
	var library := root.get_node("Library")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1200, 720)
	var run := MintRun.new(catalog, 112)
	run.level = 8
	run.coins = 420
	run.add_item("garlic", "purple")
	var shop := MintIntermission.new(run)
	var offers: Array = []
	for quality: String in catalog.items.garlic.rarities:
		offers.append({"kind": "item", "id": "garlic", "rarity": quality, "price": 24})
	shop.offers.items = offers
	var store = load("res://scenes/shop.tscn").instantiate()
	store.state = shop
	root.add_child(store)
	await create_timer(0.35).timeout
	var portrait: Texture2D = library.plant_art("garlic")
	for entry: Array in store.market_cards.items:
		if entry[0].portrait.texture != portrait: return _fail("garlic in all item editions")
	var bag := store.get_node("Bag/Inventory/Slots").get_child(0) as MintCard
	bag.mouse_entered.emit()
	await process_frame
	if bag.portrait.texture != portrait or store.tip.icon.texture != portrait or store.tip.description.text != catalog.description(catalog.items.garlic, "purple"):
		return _fail("bag and tooltip art and effect")
	if not await _capture(folder, "garlic-shop"): return _fail("item screenshot")
	root.remove_child(store)
	store.queue_free()
	await process_frame

	var world := MintBattle.new(run)
	var cell := Vector2i(4, 2)
	if not MintItems.activate_in_battle(world, "garlic|purple", world.lawn.cell_rect(cell).get_center()):
		return _fail("original item placement")
	var plant: MintPlant = world.plants[cell]
	if plant.health != 900.0 or run.active_items.has("garlic|purple"):
		return _fail("original 900 HP and item consumption")
	var enemy := world.add_zombie(cell.y, "normal", false)
	enemy.x = plant.bounds.end.x - 10.0
	enemy.last_bite = -10000.0
	var board = load("res://scenes/battle.tscn").instantiate()
	board.state = world
	root.add_child(board)
	board.set_physics_process(false)
	await process_frame
	await process_frame
	var actor: Sprite2D = board.art.peeks[plant.get_instance_id()].sprite
	var texture := actor.texture
	if texture != portrait and (not texture is AtlasTexture or texture.atlas != portrait):
		return _fail("battle sprite matches the inventory art")
	if not await _capture(folder, "garlic-battle"): return _fail("battle screenshot")
	world.advance(0.016)
	if enemy.row == cell.y or plant.health >= 900.0:
		return _fail("the first bite still costs health and turns the enemy")
	root.size = Vector2i(800, 480)
	await process_frame
	await process_frame
	if not await _capture(folder, "garlic-small"): return _fail("small battle screenshot")
	print("PASS: garlic shares its art in the shop, bag, details and field; the existing bite lane redirect and 900 HP still apply")
	quit()

func _capture(folder: String, name: String) -> bool:
	await RenderingServer.frame_post_draw
	var status := root.get_texture().get_image().save_png(folder.path_join(name + ".png"))
	await process_frame
	return status == OK

func _wrench(folder: String) -> void:
	var args := OS.get_cmdline_user_args()
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800, 480)
	var run := MintRun.new(MintCatalog.from_baseline(), 403)
	run.level = 8
	run.coins = 200
	var shop := MintIntermission.new(run)
	shop.offers.items = [{"kind": "item", "id": "wrench", "rarity": "gold", "price": 45}]
	var store = load("res://scenes/shop.tscn").instantiate()
	store.state = shop
	root.add_child(store)
	await create_timer(0.28).timeout
	var card: MintCard = store.market_cards.items[0][0]
	var brush := card.portrait.texture
	var source := "item_wrench.png" if args.has("wrench-before") else "wrench_forged.png"
	if brush.resource_path.get_file() != source or not await _capture(folder, "wrench-shelf"):
		return _fail("actual gold wrench on the shelf")
	card.pressed.emit()
	await create_timer(0.26).timeout
	var bag: MintCard = store.get_node("Bag/Inventory/Slots").get_child(0)
	bag.mouse_entered.emit()
	await create_timer(0.13).timeout
	if run.coins != 155 or bag.portrait.texture != brush or store.tip.icon.texture != brush:
		return _fail("wrench uses original purchase and same preview across shelf, bag and tooltip")
	if not await _capture(folder, "wrench-bag"): return _fail("compact wrench tooltip")
	root.remove_child(store)
	store.queue_free()
	var world := MintBattle.new(run)
	world.waves.next_regular_ms = 30000.0
	world.next_sky = 30000.0
	var board = load("res://scenes/battle.tscn").instantiate()
	board.state = world
	root.add_child(board)
	await create_timer(0.11).timeout
	board._select_item(0)
	await create_timer(0.07).timeout
	if not board.hud.held.visible or board.hud.held.texture != brush or not await _capture(folder, "wrench-held"):
		return _fail("actual held wrench matches the same tool")
	var row := 3
	var before := world.mowers.size()
	board._use_item(world.lawn.cell_rect(Vector2i(1, row)).get_center())
	await create_timer(0.16).timeout
	if world.mowers.size() != before + 1 or world.mowers.back().row != row or run.active_items.has("wrench|gold"):
		return _fail("original selected lane gains one actual backup mower")
	if not await _capture(folder, "wrench-placed"): return _fail("real mower placement after using the tool")
	print("PASS: same wrench art and original active-item mower placement")
	quit()

func _fail(reason: String) -> void:
	printerr("FAIL: " + reason)
	quit(1)

func _watering(folder: String, before: bool) -> void:
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800, 480)
	var run := MintRun.new(MintCatalog.from_baseline(), 651)
	run.level = 8
	run.coins = 300
	var shop := MintIntermission.new(run)
	shop.offers.items = []
	for rank: String in run.catalog.rarities:
		shop.offers.items.append({"kind": "item", "id": "watering_can", "rarity": rank, "price": 32})
	var store = load("res://scenes/shop.tscn").instantiate()
	store.state = shop
	root.add_child(store)
	await create_timer(0.27).timeout
	var portrait: Texture2D = store.market_cards.items[0][0].portrait.texture
	if portrait == null or portrait.resource_path.get_file() != "item_watering_can.png": return _fail("the shelf still uses the original watering can emblem")
	for entry: Array in store.market_cards.items:
		var card: MintCard = entry[0]
		if card.portrait.texture != portrait or card.surface.texture != MintRarityFrame.texture(card.visual) or card.portrait.get_rect().end.y > card.caption.position.y:
			return _fail("watering-can editions keep the same icon and separated nameplate")
	if not await _capture(folder, "watering-shelf"): return _fail("real shelf at compact width")
	var white: MintCard = store.market_cards.items[0][0]
	white.mouse_entered.emit()
	await create_timer(0.18).timeout
	if not store.tip.visible or store.tip.icon.texture != portrait or store.tip.description.text != run.catalog.description(run.catalog.items.watering_can, "white"):
		return _fail("hover reveals the real cooldown reduction and icon")
	if not await _capture(folder, "watering-tip"): return _fail("actual hovered card and tip")
	white.pressed.emit()
	await create_timer(0.23).timeout
	if run.coins != 268 or run.active_items.get("watering_can|white") != 1 or not white.sold or not white.seal.visible:
		return _fail("the selected card still buys one item and shows sold state")
	if not await _capture(folder, "watering-sold"): return _fail("real sold card and backpack")
	root.remove_child(store)
	store.queue_free()
	var world := MintBattle.new(run)
	world.waves.next_regular_ms = 30000.0
	world.next_sky = 30000.0
	var view = load("res://scenes/battle.tscn").instantiate()
	view.state = world
	root.add_child(view)
	await process_frame
	var original := world.now + 20000.0
	world.cooldowns.sunflower = original
	view._select_item(0)
	view.cards.sunflower.pressed.emit()
	var reduction := float(run.catalog.value(run.catalog.items.watering_can, "white")) * 1000.0
	if run.active_items.has("watering_can|white") or not is_equal_approx(world.cooldowns.sunflower, original - reduction):
		return _fail("the same original planting-card action consumes the can and subtracts its original cooldown")
	print("PASS: watering can editions, live hover and purchase, sold state and real cooldown reduction")
	quit()

func _pumpkin(folder: String, before: bool) -> void:
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800, 480)
	var run := MintRun.new(MintCatalog.from_baseline(), 467)
	run.level = 8
	run.coins = 300
	var shop := MintIntermission.new(run)
	shop.offers.items = []
	for rank: String in run.catalog.rarities:
		shop.offers.items.append({"kind": "item", "id": "pumpkin", "rarity": rank, "price": 39})
	var store = load("res://scenes/shop.tscn").instantiate()
	store.state = shop
	root.add_child(store)
	await create_timer(0.28).timeout
	var gold: MintCard = store.market_cards.items[3][0]
	var art: Texture2D = gold.portrait.texture
	var source: String = art.resource_path.get_file() if before else (art.atlas.resource_path.get_file() if art is AtlasTexture else "")
	if source != ("item_pumpkin.png" if before else "pumpkin_shield_badge.png"):
		return _fail("pumpkin icon source at the actual shelf")
	for entry: Array in store.market_cards.items:
		var card: MintCard = entry[0]
		if card.portrait.texture != art or card.surface.texture != MintRarityFrame.texture(card.visual):
			return _fail("one actual badge and scope across the pumpkin editions")
	if not await _capture(folder, "pumpkin-shelf"): return _fail("pumpkin shelf")
	gold.pressed.emit()
	await create_timer(0.23).timeout
	var bag: MintCard = store.get_node("Bag/Inventory/Slots").get_child(0)
	bag.mouse_entered.emit()
	await create_timer(0.17).timeout
	if run.coins != 261 or not gold.sold or bag.portrait.texture != art or store.tip.icon.texture != art or store.tip.description.text != run.catalog.description(run.catalog.items.pumpkin, "gold"):
		return _fail("unchanged price, original gold details, sold state and shared small icon")
	if not await _capture(folder, "pumpkin-bag"): return _fail("small icon and tooltip")
	root.remove_child(store)
	store.queue_free()
	var world := MintBattle.new(run)
	world.waves.next_regular_ms = 30000.0
	world.next_sky = 30000.0
	var view = load("res://scenes/battle.tscn").instantiate()
	view.state = world
	root.add_child(view)
	var plant := world.add_plant("peashooter", Vector2i(4, 2))
	await process_frame
	view._select_item(0)
	await process_frame
	if not view.hud.held.visible or view.hud.held.texture != art or not await _capture(folder, "pumpkin-held"):
		return _fail("same actual held icon")
	view._use_item(plant.bounds.get_center())
	await process_frame
	if plant.shield != 1200.0 or run.active_items.has("pumpkin|gold") or not await _capture(folder, "pumpkin-applied"):
		return _fail("original field shield and item consumption")
	print("PASS: pumpkin icon, four cards, sale, compact tooltip and original 1200 shield")
	quit()
