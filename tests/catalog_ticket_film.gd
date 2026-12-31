extends SceneTree

var folder: String

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	folder = args[0]
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800, 480) if args.has("small") else Vector2i(1200, 720)
	var run := MintRun.new(MintCatalog.from_baseline(), 867)
	run.coins = 115
	run.passives = {"prepared_bag": "gold"}
	run.add_item("shopping_catalog", "purple", 2)
	for item: String in ["mint", "garlic", "first_aid", "coin_magnet", "copy_glove"]:
		run.add_item(item, "blue")
	var market := MintIntermission.new(run)
	var locked: Dictionary = market.offers.passives[0]
	var sold: Dictionary = market.offers.items[0]
	run.toggle_shop_lock(locked)
	sold.sold = true
	var view = load("res://scenes/shop.tscn").instantiate()
	view.state = market
	root.add_child(view)
	await process_frame
	await process_frame
	var button: Button = view.get_node("Buttons/Catalog")
	var refresh: Button = view.get_node("Buttons/Refresh")
	var pockets: HBoxContainer = view.get_node("Bag/Inventory/Slots")
	if button.visible or view.trade_ticket.visible or pockets.get_child_count() != 6:
		return _fail("no extra button or ticket in the standard shop with a full bag")
	if not await _capture("catalog-idle"): return _fail("ordinary full bag screenshot")
	_click(pockets.get_child(0))
	await process_frame
	# Current shop opens an action menu. The item must not be spent
	# before the user actually presses Use.
	if not is_instance_valid(view.owned_actions) or market.catalog_selected:
		return _fail("bag opens the use menu without spending a copy")
	var use: Button = view.owned_actions.get_child(0)
	if use.disabled or use.text != "使用" or run.active_items["shopping_catalog|purple"] != 2:
		return _fail("available catalog in a full bag")
	_move(Vector2(668, 555))
	await create_timer(0.19).timeout
	if not await _capture("catalog-ready"): return _fail("actual selected action screenshot")
	var before_balance := run.coins
	var before := {"passives": market.offers.passives.duplicate(), "items": market.offers.items.duplicate()}
	_click(use)
	await process_frame
	if market.catalog_selected or run.active_items.get("shopping_catalog|purple") != 1 or run.coins != before_balance:
		return _fail("using the catalog spends one copy and never charges the wallet")
	if not run.same_offer(locked, market.offers.passives[0]) or market.offers.items[0] != sold:
		return _fail("locked and sold offers stay as they were")
	var marked := 0
	for shelf: String in before:
		for i in market.offers[shelf].size():
			var changed: bool = before[shelf][i] != market.offers[shelf][i]
			if i >= view.market_cards[shelf].size(): continue
			var card: MintCard = view.market_cards[shelf][i][0]
			if (card.surface.get_node_or_null("CatalogFresh") != null) != changed:
				return _fail("only a changed shelf card gets a new-stock ribbon")
			if changed: marked += 1
			elif not is_zero_approx(card.surface.position.x):
				return _fail("unchanged cards do not replay the arrival animation")
	if marked != 3 or marked != view.catalog_count or view.ticket_title.text != "已更换 %d 件" % marked:
		return _fail("receipt and the marked goods match")
	var paper: Rect2 = view.trade_ticket.get_global_rect()
	if not view.trade_ticket.visible or paper.intersects(pockets.get_child(5).get_global_rect()) \
			or not paper.encloses(view.ticket_title.get_global_rect()) or not paper.encloses(view.ticket_detail.get_global_rect()):
		return _fail("the receipt stays clear of six slots and contains both labels")
	await create_timer(0.23).timeout
	if not await _capture("catalog-used"): return _fail("actual replaced stock and receipt screenshot")
	for entry: Array in view.market_cards.passives:
		var card: MintCard = entry[0]
		var fresh := card.surface.get_node_or_null("CatalogFresh")
		if fresh == null: continue
		_mouse_at(card.get_global_rect().get_center(), MOUSE_BUTTON_RIGHT)
		await process_frame
		if not card.locked or fresh.visible: return _fail("the lock replaces the new stock ribbon")
		if not await _capture("catalog-relocked"): return _fail("lock after replacement")
		break
	await create_timer(2.14).timeout
	if view.trade_ticket.visible or not view.catalog_tags.is_empty(): return _fail("receipt and fresh badges clear cleanly")
	for shelf: String in market.offers:
		for offer: Dictionary in market.offers[shelf]: offer.sold = true
	view.update_market(false)
	await process_frame
	_click(pockets.get_child(0))
	await process_frame
	if not view.owned_actions.get_child(0).disabled:
		return _fail("no unsold listings but Use is active")
	# Older shop checkpoints can resume with the ticket already armed.
	market.pick("item", "shopping_catalog|purple")
	view.update_market(false)
	await process_frame
	if not button.visible or not button.disabled or not refresh.disabled or view.ticket_detail.text != "当前无可换商品":
		return _fail("when no offers qualify, both use controls explain the disabled state")
	_click(button)
	if run.active_items.get("shopping_catalog|purple") != 1 or not await _capture("catalog-empty"):
		return _fail("unavailable use leaves the final copy untouched")
	_mouse_at(Vector2(618, 65), MOUSE_BUTTON_RIGHT)
	await process_frame
	if market.catalog_selected or button.visible or view.trade_ticket.visible:
		return _fail("right-click cancellation restores the ordinary shop")
	print("PASS: full bag and selected ticket, price-free use, exact changed cards, retained locked/sold stock, disabled state and cancellation")
	await preload("res://tests/scene_cleanup.gd").finish(self, view)
	quit()

func _click(target: Control) -> void:
	_mouse_at(target.get_global_rect().get_center(), MOUSE_BUTTON_LEFT)

func _mouse_at(point: Vector2, button: MouseButton) -> void:
	var event := InputEventMouseButton.new()
	event.position = point
	event.button_index = button
	event.pressed = true
	root.push_input(event, true)
	var release := event.duplicate() as InputEventMouseButton
	release.pressed = false
	root.push_input(release, true)

func _move(point: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = point
	root.push_input(event, true)

func _capture(name: String) -> bool:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().save_png(folder.path_join(name + ".png")) == OK

func _fail(reason: String) -> void:
	printerr("FAIL: " + reason)
	quit(1)
