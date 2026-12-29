extends SceneTree
# Generated offers and live UI for every real supermarket tier.
func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var folder := args[0]
	root.mode = Window.MODE_WINDOWED
	root.position = Vector2i(-16000, -16000)
	root.size = Vector2i(800, 480) if args.has("small") else Vector2i(1200, 720)
	var k := 0
	for tier: String in ["", "white", "blue", "purple", "gold"]:
		var run := MintRun.new(MintCatalog.from_baseline(), 629)
		run.level = 12
		run.coins = 1800
		if tier != "": run.passives["supermarket"] = tier
		run.add_item("mint","blue")
		var state := MintIntermission.new(run)
		var view = load("res://scenes/shop.tscn").instantiate()
		view.state = state
		root.add_child(view)
		await process_frame
		await process_frame
		for kind: String in ["passives", "items"]:
			if state.offers[kind].size() != 3 + k or view.market_cards[kind].size() != 3 + k: return _fail("tier count " + str([tier, kind, state.offers[kind].size()]))
			var last_x := [0.0, 0.0]
			var both := [false, false]
			for pair: Array in view.market_cards[kind]:
				var card: MintCard = pair[0]
				var box := card.get_global_rect()
				var row := 0 if box.position.y < 250 else 1
				both[row] = true
				if box.position.x < last_x[row] or box.end.x > (505 if kind == "passives" else 967): return _fail("card bounds " + str(box))
				if box.position.x < (39 if kind=="passives" else 550) or pair[1].kind != ("passive" if kind=="passives" else "item"): return _fail("wrong cabinet")
				if not box.has_point(card.footer.get_global_rect().get_center()) or not card.coin_mark.visible: return _fail("missing price")
				last_x[row] = box.end.x
			if not both[0] or (k == 0 and both[1]) or (k >= 1 and not both[1]): return _fail("lower tier opens only when needed")
			var row_expected := 4 if k == 4 else 3
			for pair: Array in view.market_cards[kind]:
				var c: MintCard = pair[0]
				var expected := Vector2(117, 126) if k <= 1 else Vector2(94, 113)
				if c.size != expected: return _fail("actual stock size " + str(c.size))
			var top: Control = view.get_node("Rack/Upper" if kind == "passives" else "Rack/Lower")
			var bottom: Control = view.get_node("Rack/PassiveBottom" if kind == "passives" else "Rack/ItemBottom")
			if top.get_child_count() != row_expected or bottom.get_child_count() != 3 + k - row_expected:
				return _fail("row count and no placeholder")
		if k in [0, 1, 4]:
			await RenderingServer.frame_post_draw
			var shot := root.get_texture().get_image()
			if shot.get_size() != root.size or shot.save_png(folder.path_join("shop-%d.png" % (3 + k))) != OK: return _fail("screenshot")
		var p: Array = view.market_cards.passives[-1]
		p[0].secondary_pressed.emit()
		if not run.same_offer(run.locked_shop_offer,p[1]) or not p[0].locked or not view.tip.visible: return _fail("lock and tip")
		p[0].mouse_exited.emit()
		var i: Array = view.market_cards.items[-1]
		var prior := run.coins
		i[0].pressed.emit()
		if not i[0].sold or prior - run.coins != i[1].price: return _fail("buy right")
		view.get_node("Buttons/Refresh").pressed.emit()
		if not run.same_offer(state.offers.passives[0], p[1]) or view.market_cards.items.size() != k + 3: return _fail("restock lock/count")
		root.remove_child(view)
		view.queue_free()
		k += 1
	if not await _full_ledger(folder): return
	print("PASS: actual supermarket tiers 3 through 7 of each; 29 owned + 3 active items at max stock; left/right boundaries; coin prices; lock on last passive; purchase on last item; refresh keeps lock and capacity")
	quit()

func _full_ledger(folder: String) -> bool:
	var run := MintRun.new(MintCatalog.from_baseline(), 629)
	run.level = 12
	run.coins = 1800
	run.passives = {"supermarket": "gold", "prepared_bag": "gold"}
	for id: String in run.catalog.passives:
		if id in run.passives: continue
		run.passives[id] = run.catalog.passives[id].rarities[0]
		if run.passives.size() == 29: break
	run.add_item("mint", "blue")
	run.add_item("shopping_catalog", "purple")
	run.add_item("fertilizer", "white")
	var stage := MintIntermission.new(run)
	var view = load("res://scenes/shop.tscn").instantiate()
	view.state = stage
	root.add_child(view)
	await process_frame
	await process_frame
	if view.market_cards.passives.size() != 7 or view.market_cards.items.size() != 7 or run.active_items.size() != 3:
		_fail("max stock/owned case")
		return false
	var bag: Control = view.get_node("Bag")
	var build: Control = view.get_node("Build")
	var list: ScrollContainer = build.get_node("List")
	var grid: GridContainer = list.get_node("Owned")
	var visible_rows := {}
	for tile: Control in grid.get_children():
		if list.get_global_rect().encloses(tile.get_global_rect()):
			visible_rows[tile.position.y] = true
	if bag.get_rect().get_area() >= build.get_rect().get_area() or grid.get_child_count() != 29 or visible_rows.size() < 2 or not list.get_v_scroll_bar().visible:
		_fail("required room and at least two full rows")
		return false
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(folder.path_join("shop-7-and-29.png")) != OK:
		_fail("max stock + 29 screenshot")
		return false
	list.scroll_vertical = int(list.get_v_scroll_bar().max_value)
	await process_frame
	var last: Button = grid.get_child(28)
	if list.scroll_vertical <= 0 or not list.get_global_rect().intersects(last.get_global_rect()):
		_fail("last of 29 entries accessible")
		return false
	last.pressed.emit()
	if stage.selected_kind != "passive":
		_fail("scrolling keeps selectable owned entries")
		return false
	var catalog_card: Button = bag.get_node("Inventory/Slots").get_child(1)
	catalog_card.pressed.emit()
	if not stage.catalog_selected or not view.trade_ticket.visible or not bag.get_rect().has_point(bag.position + view.trade_ticket.position):
		_fail("bag catalog ticket after resized tray")
		return false
	view.get_node("Buttons/Catalog").pressed.emit()
	if stage.catalog_selected or run.active_items.has("shopping_catalog|purple"):
		_fail("catalog refresh remains functional")
		return false
	return true

func _fail(s: String) -> void:
	printerr("FAIL: ", s)
	quit(1)
