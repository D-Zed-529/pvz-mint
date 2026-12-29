extends SceneTree
## Shop lock leaf purchase and persistence; only enemy victories and funds are staged.
const WISDOM := preload("res://scripts/campaign/wisdom.gd")
const TIER_IDS := ["shop_lock_1", "shop_lock_2", "shop_lock_3"]
var storage := MintBackyards.new()
var folder := ""
var game: Variant

func _initialize() -> void:
	call_deferred("_run")

func _fail(reason: String) -> void:
	printerr("FAIL: ", reason)
	quit(1)

func _frames(count: int = 8) -> void:
	for i in count: await process_frame

func _until(check: Callable) -> bool:
	for i in 200:
		if check.call(): return true
		await process_frame
	return false

func _find(node: String) -> Node:
	return current_scene.find_child(node, true, false)

func _move(at: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = at
	event.relative = Vector2(4, 6)
	root.push_input(event, true)

func _click(button: Control, which := MOUSE_BUTTON_LEFT) -> void:
	var at := button.get_global_rect().get_center()
	_move(at)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = at
		event.pressed = down
		event.button_index = which
		root.push_input(event, true)

func _shot(stem: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(folder.path_join(stem + ".png")) != OK: _fail("capture")

func _case_models(catalog: MintCatalog) -> bool:
	var run := MintRun.new(catalog, 62)
	if run.shop_lock_capacity() != 1: return false
	var a := {"kind": "item", "id": "mint", "rarity": "blue", "base_price": 137, "price": 137}
	var b := {"kind": "passive", "id": "strategist", "rarity": "gold", "base_price": 137, "price": 137}
	if not run.toggle_shop_lock(a) or not run.toggle_shop_lock(b) or run.is_shop_offer_locked(a): return false
	var old := run.to_dict()
	old.erase("locked_shop_offers")
	var legacy := {"version": MintCheckpoint.VERSION, "scene": "shop", "run_state": old, "seed": "62",
		"shop": {"offers": {"items":[a], "passives":[b]}, "kind": "", "key": "", "catalog_selected": false}}
	var restored: Dictionary = MintCheckpoint.restore(catalog, legacy)
	var legacy_run: MintRun = restored.run
	if not legacy_run.is_shop_offer_locked(b) or legacy_run.locked_shop_offers.size() != 1: return false
	if legacy_run.toggle_shop_lock(b) or not legacy_run.locked_shop_offers.is_empty(): return false
	var invested := {"market_1":true, "market_2":true}
	for i in TIER_IDS.size():
		invested[TIER_IDS[i]] = true
		run.apply_wisdom(invested)
		if run.shop_lock_capacity() != i + 2: return false
	run.toggle_shop_lock(b)
	for rank in catalog.rarities:
		var item := a.duplicate()
		item.rarity = rank
		if not run.toggle_shop_lock(item): return false
	var shelf := run.generate_shop()
	if shelf.items.size() != 4 or not shelf.items.all(func(item: Dictionary) -> bool: return run.is_shop_offer_locked(item)): return false
	run.apply_wisdom(invested)
	run.reprice_shop_offers(shelf)
	for i in 4:
		if shelf.items[i].price != 131 or run.locked_shop_offers[i].price != 131: return false
	return true

func _run() -> void:
	folder = OS.get_environment("APPDATA").replace("\\", "/").simplify_path()
	var temp := OS.get_environment("TEMP").replace("\\", "/").simplify_path()
	var actual := ProjectSettings.globalize_path("user://").replace("\\", "/").simplify_path().trim_suffix("/")
	if folder.get_base_dir() != temp or not folder.get_file().begins_with("MintLocks-") or actual != folder.path_join("PVZ Mint Godot"):
		return _fail("isolated APPDATA required")
	if FileAccess.file_exists(storage.yard_path(2)): return _fail("fresh yard required")
	var catalog := MintCatalog.from_baseline()
	if not _case_models(catalog): return _fail("default, FIFO, legacy, capacity and 4+ category inventory/reprice")
	print("PASS model: shared capacity 1→4, default replaces, legacy migration, fourth same-shelf reservation, discounts")
	# Existing developed yard and earned fertilizer; all three new leaves are purchased through the interface.
	var initial := storage.load_yard(2)
	initial.growth.points = 6
	initial.growth.unlocks = {"xin_ya":true, "market_1":true, "market_2":true}
	if storage._persist(2, initial) != OK: return _fail("seed isolated yard")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1200, 720) if not OS.get_cmdline_user_args().has("small") else Vector2i(800, 480)
	change_scene_to_file("res://scenes/title.tscn")
	await _frames()
	current_scene.get_node("Stack/Play").pressed.emit()
	game = current_scene
	_find("Yard2").pressed.emit()
	_find("OpenGrowth").pressed.emit()
	await _frames(28)
	var tree: Variant = _find("TreeWorld").get_parent()
	if game.mode != "growth" or tree.leaf_count != WISDOM.nodes().size() or tree.points != 6: return _fail("tree entry")
	tree._set_camera(170.0)
	var indexes := []
	for id in TIER_IDS:
		var index := WISDOM.nodes().find_custom(func(leaf: Dictionary) -> bool: return leaf.id == id)
		if index < 0 or not tree.leaf_nodes[index].visible or not tree.rims[index].visible or tree.world_edges[index].size()<10:
			return _fail("three real branches and breathing outlines")
		indexes.append(index)
	_move(tree.leaf_nodes[indexes[2]].get_global_rect().get_center())
	await _frames()
	if not tree.tooltip.visible or tree.tip_bonus.text != "+1" or not tree.tip_action.text.contains("2 肥料"): return _fail("leaf tooltip")
	await _shot("wisdom-three-lock-leaves")
	for i in indexes.size():
		var index: int = indexes[i]
		var at: Vector2 = tree._point(index)
		tree._set_camera(clampf(310.0-at.y,0.0,tree.camera_limit))
		var node: Button = tree.leaf_nodes[index]
		_click(node)
		if not tree.unlocked[index] or tree.points != 4 - i * 2: return _fail("purchased via real leaf %d" % i)
		if not await _until(func() -> bool: return not tree.busy): return _fail("growth did not finish after leaf %d" % i)
		if not MintBackyards.wisdom_flags(storage.load_yard(2)).get(TIER_IDS[i], false): return _fail("leaf not persisted")
	if storage.describe(2).points != 0: return _fail("six fertilizer total")
	_find("BackToYard").pressed.emit()
	_find("NewCampaign").pressed.emit()
	_find("Fill").pressed.emit()
	_find("Start").pressed.emit()
	await _frames()
	if game.mode != "game" or game.run.shop_lock_capacity() != 4: return _fail("campaign did not get 4 slots")
	game.battle.sun = 0
	game._battle_ended(true)
	if not await _until(func() -> bool: return game.mode == "reward"): return _fail("first reward")
	var reward: Variant = game.get_node("Stage").get_child(0)
	reward.cards[0].pressed.emit()
	reward.get_node("Actions/Confirm").pressed.emit()
	if not await _until(func() -> bool: return game.mode == "game" and game.run.level == 2): return _fail("second lawn")
	game.run.coins = 2500
	game.battle.sun = 0
	game._battle_ended(true)
	if not await _until(func() -> bool: return game.mode == "shop"): return _fail("shop entry")
	await _frames(32)
	var view: Variant = game.shop_view
	for shelf: String in ["passives", "items"]:
		for i in 2:
			var card: Control = view.market_cards[shelf][i][0]
			_click(card, MOUSE_BUTTON_RIGHT)
			if not card.locked: return _fail("native right click " + shelf)
	_move(Vector2(18, 375))
	await _frames(12)
	if not view.get_node("Hint").text.contains("4/4"): return _fail("full counter")
	await _shot("shop-four-locked")
	var first: Dictionary = game.run.locked_shop_offers[0]
	_click(view.market_cards.items[2][0], MOUSE_BUTTON_RIGHT)
	if game.run.is_shop_offer_locked(first) or not view.get_node("Hint").text.contains("替换最早锁货"): return _fail("visible FIFO feedback")
	var retained: Array = game.run.locked_shop_offers.duplicate(true)
	_find("Refresh").pressed.emit()
	if not _has_all_visible(retained): return _fail("refresh lost a lock")
	game.run.add_item("shopping_catalog", "gold")
	game.shop.pick("item", "shopping_catalog|gold")
	view._catalog()
	if not _has_all_visible(retained): return _fail("catalog replaced a locked item")
	if game.run.active_items.has("shopping_catalog|gold"): return _fail("catalog was not actually used")
	await _frames(32)
	var candidate: Array = view.market_cards.passives[0]
	_click(candidate[0])
	if not candidate[1].get("sold", false) or game.run.is_shop_offer_locked(candidate[1]) or game.run.locked_shop_offers.size() != 3:
		return _fail("buy clears just the selected reservation: " + str([candidate[1], game.run.shop_purchase_block(candidate[1]), game.run.locked_shop_offers.size(), view.get_node("Hint").text]))
	var still_locked: Array = game.run.locked_shop_offers.duplicate(true)
	var store := MintIntermission.new(game.run)
	for offer: Dictionary in still_locked:
		var shelf: Array = store.offers.passives if offer.kind == "passive" else store.offers.items
		if not shelf.any(func(stock: Dictionary) -> bool: return game.run.same_offer(stock, offer)): return _fail("next shop did not carry a lock")
	game._pause()
	await _frames()
	for button in game.modal.find_children("*", "Button", true, false):
		if button.text == "保存并退出":
			button.pressed.emit()
			break
	if not await _until(func() -> bool: return current_scene != null and current_scene.scene_file_path.ends_with("title.tscn")): return _fail("native save and return to title")
	current_scene.get_node("Stack/Continue").pressed.emit()
	game = current_scene
	_find("Yard2").pressed.emit()
	_find("ResumeCampaign").pressed.emit()
	if not await _until(func() -> bool: return game.mode == "shop"): return _fail("continue restores shop")
	await _frames(24)
	if game.run.shop_lock_capacity() != 4 or game.run.locked_shop_offers != still_locked or not _has_all_visible(still_locked):
		return _fail("save/resume did not retain unspent locks and capacity")
	var unlocked_card: Array = game.shop_view.market_cards.items[0]
	_click(unlocked_card[0], MOUSE_BUTTON_RIGHT)
	if game.run.is_shop_offer_locked(unlocked_card[1]) or game.run.locked_shop_offers.size() != 2:
		return _fail("explicit unlock after resume")
	await _shot("shop-after-resume")
	print("PASS title, 3 leaves cost 6, 4 real right-click locks; FIFO feedback, refresh, catalog, one-only buy, later shop, and save/continue")
	quit()

func _has_all_visible(items: Array) -> bool:
	for offer: Dictionary in items:
		var shelf := "passives" if offer.kind == "passive" else "items"
		if not game.shop_view.market_cards[shelf].any(func(slot: Array) -> bool: return slot[0].locked and game.run.same_offer(slot[1], offer)):
			return false
	return true
