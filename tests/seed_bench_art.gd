extends SceneTree

const BADGE_GROUPS := [
	["double_pea", "split_pea", "fast_potato_card", "fast_squash_card"],
	["fast_wallnut_card", "fast_pea_card"],
]
var folder: String

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	folder = args[0]
	var before := args.has("before")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800, 480) if args.has("compact") else Vector2i(1200, 720)
	var view = load("res://scenes/seed_table.tscn").instantiate()
	root.add_child(view)
	var catalog: MintCatalog = root.get_node("Library").catalog
	var accepted := []
	var returned := []
	view.accepted.connect(func(ids: Array) -> void: accepted.append(ids))
	view.back_requested.connect(func() -> void: returned.append(true))
	await process_frame
	await process_frame
	var start: Button = view.get_node("Bottom/Start")
	if not start.disabled or (not before and view.focused != "peashooter") or not await _capture("seeds-empty"):
		return _fail("empty crew disables entry and displays a starting specimen")
	if not before and (start.text != "还需选 10 株" or start.get_theme_stylebox("disabled").texture.resource_path.get_file() != "engraved_inactive.svg"):
		return _fail("the face stays legible and states the requirement at zero")
	_click(start)
	if not accepted.is_empty(): return _fail("disabled entry must not start")
	var corn: Button = view.picked.corn_thrower
	if args.has("gesture"):
		_mouse(view.picked.wallnut)
		await create_timer(0.24).timeout
		if not await _capture("seeds-hover-first"): return _fail("first hover")
	_mouse(corn)
	await process_frame
	if args.has("gesture"):
		await create_timer(0.25).timeout
		if view.focused != "corn_thrower" or view.picked.wallnut.surface.position.y != 0 or not await _capture("seeds-hover"):
			return _fail("hover transfers and the old packet settles")
	_click(corn)
	if args.has("gesture"):
		await create_timer(0.12).timeout
		if not await _capture("seeds-transfer"): return _fail("in-flight view")
	await create_timer(0.38).timeout
	if view.choices != ["corn_thrower"] or view.focused != "corn_thrower" or not await _capture("seeds-corn"):
		return _fail("mouse adds exactly one plant and shows its detail")
	_click(view.get_node("Bottom/Fill"))
	await process_frame
	if start.disabled or view.choices != catalog.tuning.DEFAULT_PLANT_LOADOUT:
		return _fail("fill restores the same valid default roster")
	if not before and start.text != "进入草坪": return _fail("the enabled control returns to its original command")
	var source: Button = view.slots[9]
	var start_drag := source.get_global_rect().get_center()
	var stop_drag: Vector2 = view.slots[0].get_global_rect().get_center()
	_move_mouse(start_drag)
	_button_at(start_drag, true)
	_move_mouse(start_drag + Vector2(-25, 0), MOUSE_BUTTON_MASK_LEFT, Vector2(-25, 0))
	_move_mouse(stop_drag, MOUSE_BUTTON_MASK_LEFT, stop_drag - start_drag + Vector2(25, 0))
	await process_frame
	if not root.gui_is_dragging(): return _fail("drag preview started from a real mouse press")
	if args.has("gesture"):
		await create_timer(0.17).timeout
		if not await _capture("seeds-target") or not view.slots[0].drop_preview.visible or view.slots[0].incoming.texture != source.portrait.texture:
			return _fail("the receiving slot is marked before release")
	_button_at(stop_drag, false)
	await create_timer(0.36).timeout
	if view.choices[0] != "corn_thrower" or not await _capture("seeds-full"):
		return _fail("roster reorder and full capture")
	if args.has("gesture") and (view.slots[0].drop_preview.visible or not view.slots[0].portrait.visible or not view.slots[0].stamp.visible):
		return _fail("release restores the new occupant and its order number")
	root.size = Vector2i(800, 480)
	await process_frame
	await process_frame
	var mine: Button = view.picked.potato_mine
	mine.grab_focus()
	await process_frame
	if view.focused != "potato_mine" or not await _capture("seeds-small"):
		return _fail("keyboard focus updates detail at small size")
	_click(view.slots[0])
	await process_frame
	if not start.disabled or "corn_thrower" in view.choices:
		return _fail("slot click removes the same plant and disables entry")
	if not before and start.text != "还需选 1 株": return _fail("the requirement is live after removing a card")
	if not await _capture("seeds-one-missing"): return _fail("one missing seed screenshot")
	_click(corn)
	_click(start)
	if accepted != [view.choices.duplicate()] or accepted[0].size() != 10:
		return _fail("the emitted roster preserves order")
	_click(view.get_node("Bottom/Back"))
	if returned.size() != 1: return _fail("back action")
	if args.has("seed-only"):
		print("PASS: legible disabled action, exact requirement, unchanged roster and navigation")
		quit()
		return
	root.remove_child(view)
	view.queue_free()
	root.size = Vector2i(800, 480) if args.has("compact") else Vector2i(1200, 720)
	await process_frame

	var run := MintRun.new(catalog, 131)
	run.coins = 210
	var shop := MintIntermission.new(run)
	var store = load("res://scenes/shop.tscn").instantiate()
	store.state = shop
	root.add_child(store)
	await create_timer(0.32).timeout
	for group in BADGE_GROUPS.size():
		var ids: Array = BADGE_GROUPS[group]
		for rarity: String in catalog.rarities:
			var offers: Array = []
			for id: String in ids:
				var rarities: Array = catalog.passives[id].rarities
				offers.append({"kind": "passive", "id": id, "rarity": rarity if rarity in rarities else rarities[0], "price": 36})
			shop.offers.passives = offers
			store.update_market(false)
			for i in ids.size():
				var card: MintCard = store.market_cards.passives[i][0]
				var icon: Texture2D = card.portrait.texture
				if icon == null or card.id != ids[i]: return _fail("emblem and offer match")
				if not before and String(ids[i]).begins_with("fast_") and (not icon is AtlasTexture or not icon.atlas.resource_path.ends_with("seed_rush_badges.png")):
					return _fail("independent cooldown illustration")
			if not await _capture("badges-%d-%s" % [group, rarity]): return _fail("badge comparison")

	var item: Button = store.market_cards.passives[0][0]
	item.grab_focus()
	await process_frame
	if not store.tip.visible or store.tip.description.text != catalog.description(catalog.passives.fast_wallnut_card, "gold"):
		return _fail("effect unchanged in tooltip")
	if not await _capture("badges-tooltip"): return _fail("tooltip")
	print("PASS: seed bench input, original roster order, and six emblem render routes")
	quit()

func _capture(stem: String) -> bool:
	await RenderingServer.frame_post_draw
	var status := root.get_texture().get_image().save_png(folder.path_join(stem + ".png"))
	await process_frame
	return status == OK

func _mouse(control: Control) -> void:
	_move_mouse(control.get_global_rect().get_center())

func _move_mouse(point: Vector2, buttons: int = 0, movement := Vector2.ZERO) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.button_mask = buttons
	motion.relative = movement
	root.push_input(motion, true)

func _click(control: Control) -> void:
	var point := control.get_global_rect().get_center()
	_button_at(point, true)
	_button_at(point, false)

func _button_at(point: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = point
	event.pressed = pressed
	root.push_input(event, true)

func _fail(reason: String) -> void:
	printerr("FAIL: " + reason)
	quit(1)
