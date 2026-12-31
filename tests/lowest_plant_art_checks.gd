extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var folder := args[0]
	var before := args.has("before")
	var spike_folio := args.has("spike-folio")
	var catalog := MintCatalog.from_baseline()
	var library := root.get_node("Library")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1200, 720)
	var run := MintRun.new(catalog, 78)
	run.level = 12
	run.coins = 420
	run.passives = {"double_pea": "blue", "split_pea": "gold"}
	run.add_item("spikeweed", "blue")
	var shop := MintIntermission.new(run)
	var offers: Array = []
	for quality: String in catalog.items.spikeweed.rarities:
		offers.append({"kind": "item", "id": "spikeweed", "rarity": quality, "price": 24})
	shop.offers.items = offers
	var store = load("res://scenes/shop.tscn").instantiate()
	store.state = shop
	root.add_child(store)
	await create_timer(0.38).timeout
	var ground_art: Texture2D = library.plant_art("spikeweed")
	var emblem: Texture2D = ground_art if before else load("res://assets/portraits_v2/items/item_spikeweed.png")
	for entry: Array in store.market_cards.items:
		if entry[0].portrait.texture != emblem: return _fail("all rarities use the current item emblem")
		if spike_folio and entry[0].surface.texture != MintRarityFrame.texture(entry[0].visual):
			return _fail("the dedicated portrait stays in the shared tier frame in every rarity")
	var bag := store.get_node("Bag/Inventory/Slots").get_child(0) as MintCard
	if bag.portrait.texture != emblem: return _fail("shop bag uses the current item emblem")
	if not await _capture(folder, "shop"): return _fail("shelf screenshot")
	bag.mouse_entered.emit()
	await create_timer(0.22).timeout
	if not store.tip.visible or store.tip.description.text != catalog.description(catalog.items.spikeweed, "blue"):
		return _fail("existing full detail from the bag")
	if not await _capture(folder, "spikeweed-tip"): return _fail("bag tooltip screenshot")
	bag.mouse_exited.emit()
	root.size = Vector2i(800, 480)
	await process_frame
	await process_frame
	var white: MintCard = store.market_cards.items[0][0]
	white.mouse_entered.emit()
	await create_timer(0.20).timeout
	if not store.tip.visible or store.tip.icon.texture != emblem or not await _capture(folder, "spikeweed-white-small"):
		return _fail("white card and tooltip share the emblem at the compact window size")
	root.size = Vector2i(1200, 720)
	root.remove_child(store)
	store.queue_free()
	await process_frame

	var world := MintBattle.new(run)
	world.sun = 360
	world.waves.next_regular_ms = 60000.0
	world.next_sky = 60000.0
	var pea := world.add_plant("peashooter", Vector2i(3, 1))
	var chomp := world.add_plant("chomper", Vector2i(3, 2))
	var cell := Vector2i(3, 3)
	if not MintItems.activate_in_battle(world, "spikeweed|blue", world.lawn.cell_rect(cell).get_center()):
		return _fail("active item can be planted")
	var spike: MintPlant = world.plants[cell]
	var lifetime := 1000.0 * float(catalog.value(catalog.items.spikeweed, "blue"))
	if spike.blocks or spike.health != 300.0 or spike.expiry - world.now != lifetime or run.active_items.has("spikeweed|blue"):
		return _fail("spikeweed placement, duration and use unchanged")
	var prey := world.add_zombie(2, "normal", false)
	prey.x = chomp.bounds.get_center().x + 10.0
	prey.speed = 0.0
	world.advance(0.28)
	if chomp.state != "digesting" or chomp.art != "chomper_full" or prey.life != 0.0:
		return _fail("original real swallow before saving")
	var restored: MintBattle = MintCheckpoint.restore(catalog, MintCheckpoint.pack(world)).battle
	if restored == null: return _fail("checkpoint restored")
	var loaded: MintPlant = restored.plants[chomp.cell]
	if loaded.art != chomp.art or loaded.state != chomp.state or loaded.ready_at != chomp.ready_at:
		return _fail("saved digest art key and timing unchanged")
	var board = load("res://scenes/battle.tscn").instantiate()
	board.state = restored
	root.add_child(board)
	board.set_physics_process(false)
	await process_frame
	await process_frame
	var drawn_pea: MintPlant = restored.plants[pea.cell]
	var drawn_spike: MintPlant = restored.plants[cell]
	var pea_texture: Texture2D = library.plant_art("peashooter_double_split")
	if drawn_pea.art != "peashooter_double_split" or board.cards.peashooter.figure.texture != pea_texture:
		return _fail("double and split passive resolve at the seed bar")
	board._select("peashooter")
	if board.preview.texture != board.art.peeks[drawn_pea.get_instance_id()].sprite.texture:
		return _fail("matching preview and planted split pea")
	board._cancel()
	var digest_texture := MintPlantCombatArt.chomp_pose(2)
	var restored_rig = board.art.peeks[loaded.get_instance_id()].get("double_chomper_rig")
	# The save is from the first tick of the bite. Let the jaw finish
	# closing before checking the cheek bulge on the restored skeleton.
	restored.advance(0.30)
	board.art.update_views(0.30)
	if restored_rig == null or not restored_rig.visible or restored_rig.heads[0].head.scale.y < 1.08:
		return _fail("digest pose used after restoring")
	var fallback: Texture2D = board.art._trimmed("res://assets/portraits_v2/plants/" + loaded.art)
	if (fallback == digest_texture) == before:
		return _fail("digest fallback matches new pose after the migration only")
	if not before and (board.art.peeks[drawn_spike.get_instance_id()].sprite.texture != ground_art or board.preview.texture != pea_texture):
		return _fail("low ground pose in battle and matching pea in preview and seeds")
	if not await _capture(folder, "battle"): return _fail("battle screenshot")
	root.size = Vector2i(800, 480)
	await process_frame
	await process_frame
	if not await _capture(folder, "battle-small"): return _fail("small battle screenshot")

	var front := restored.add_zombie(pea.cell.y, "conehead", false)
	var rear := restored.add_zombie(pea.cell.y, "normal", false)
	front.x = pea.bounds.end.x + 115.0
	rear.x = pea.bounds.position.x - 80.0
	drawn_pea.last_shot = -100000.0
	drawn_pea.last_rear = -100000.0
	MintPlantActions.update(drawn_pea, restored, 0.016)
	var forwards := 0
	var backwards := 0
	for shot: MintProjectile in restored.projectiles:
		if shot.row != pea.cell.y: return _fail("no threepeater spill")
		if shot.heading > 0 and shot.amount == float(world.t.BULLET_DAMAGE): forwards += 1
		if shot.heading < 0 and shot.amount == 80.0: backwards += 1
	if forwards != 2 or backwards != 1: return _fail("two unchanged front shots and one 80 damage rear shot")
	var walker := restored.add_zombie(cell.y, "normal", false)
	walker.x = spike.bounds.position.x
	var hp := walker.life
	restored.now = drawn_spike.ready_at
	MintPlantActions.update(drawn_spike, restored, 0.016)
	if walker.life != hp - 40 or drawn_spike.ready_at != restored.now + 1000.0:
		return _fail("one hit of 40 with 1000ms between ticks")
	restored.now = drawn_spike.expiry
	MintPlantActions.update(drawn_spike, restored, 0.016)
	if drawn_spike.health != 0.0: return _fail("spikeweed expires at original deadline")
	root.remove_child(board)
	board.queue_free()
	root.size = Vector2i(1200, 720)
	await process_frame

	# Neutral viewing ground for the exact public resource also used by the gallery.
	var panel := ColorRect.new()
	panel.color = Color("#373b36")
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(panel)
	var portraits: Array[Texture2D] = [library.plant_art("chomper_full"), ground_art, pea_texture]
	for i in portraits.size():
		var art := TextureRect.new()
		art.position = Vector2(25 + i * 325, 58)
		art.size = Vector2(300, 460)
		art.texture = portraits[i]
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		panel.add_child(art)
	if not await _capture(folder, "portraits"): return _fail("portrait screenshot")
	await preload("res://tests/scene_cleanup.gd").finish(self,panel)
	print("PASS: lowest art, shop and bag, checkpoint digest, spikeweed ticks, and double split shot counts")
	quit()

func _capture(folder: String, name: String) -> bool:
	await RenderingServer.frame_post_draw
	var status := root.get_texture().get_image().save_png(folder.path_join(name + ".png"))
	await process_frame
	return status == OK

func _fail(reason: String) -> void:
	printerr("FAIL: " + reason)
	quit(1)
