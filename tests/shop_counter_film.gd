extends SceneTree

func _initialize() -> void:
	call_deferred("_film")

func _film() -> void:
	var args := OS.get_cmdline_user_args()
	var folder := args[0]
	var buy_stages := args.has("buy-stages")
	var moved_seal := args.has("separate-seal")
	var bag_note := args.has("bag-note")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1200, 720) if args.has("wide") else Vector2i(800, 480)
	root.gui_disable_input = true
	var run := MintRun.new(MintCatalog.from_baseline(), 629)
	run.level = 12
	run.coins = 395
	run.passives = {"supermarket": "purple", "prepared_bag": "purple", "thorn_nut": "purple"}
	run.add_item("mint", "blue")
	run.add_item("shopping_catalog", "purple")
	var shop := MintIntermission.new(run)
	var listing := {"kind": "passive", "id": "satellite_orbit", "rarity": "gold", "price": 110}
	shop.offers.passives[5] = listing
	var view = load("res://scenes/shop.tscn").instantiate()
	view.state = shop
	root.add_child(view)
	if args.has("drift"):
		await create_timer(7.0).timeout
	await create_timer(0.24).timeout
	if not await _capture(folder, "shop-opening"): return _fail("opening screenshot")
	if bag_note and not _note_fit(view, "还有 3 个空位"):
		return _fail("part-filled bag has a non-interactive note beyond its last pocket")
	var first: Button = view.market_cards.passives[0][0]
	view._page("passives", -1)
	await process_frame
	if view.pages.passives != 0: return _fail("upper page left bound")
	if view.market_cards.passives[0][0] != first: return _fail("wheel at the first page must not replay or replace cards")
	var unchanged_lower: MintCard = view.market_cards.items[0][0]
	_click(view.get_node("Rack/UpperNav/Right"))
	if args.has("restock-motion"):
		var flip: MintCard = view.market_cards.passives[0][0]
		if flip.surface.position.x != 0.0 or view.market_cards.items[0][0] != unchanged_lower or not await _capture(folder, "shop-page-turn"):
			return _fail("flipping one shelf leaves the other untouched and does not slide the portraits")
	await create_timer(0.36).timeout
	if view.pages.passives != 1 or view.pages.items != 0:
		return _fail("independent upper pagination %s, pointer %s, target %s" % [view.pages, root.get_mouse_position(), view.get_node("Rack/UpperNav/Right").get_global_rect()])
	var long_card: MintCard = view.market_cards.passives[1][0]
	_click(long_card, MOUSE_BUTTON_RIGHT)
	if buy_stages:
		if moved_seal and (long_card.market_marks.rotation < 0.20 or not is_equal_approx(long_card.surface.scale.x, 1.0)):
			return _fail("lock hooks in without depressing the card")
		await create_timer(0.04).timeout
		if not await _capture(folder, "shop-lock-moving"): return _fail("lock placement screenshot")
	_show_tip(long_card)
	await create_timer(0.22).timeout
	var real_description := run.catalog.description(run.catalog.passives.satellite_orbit, "gold")
	if not run.same_offer(listing, run.locked_shop_offer) or not view.tip.details.text.contains("锁定") or view.tip.description.text != real_description:
		return _fail("lock and full original description")
	if args.has("lock-tab") and (long_card.seal.texture.resource_path.get_file() != "market_lock_tab.svg" or long_card.seal.get_rect().end.x >= long_card.size.x or not long_card.coin_mark.visible):
		return _fail("compact lock tab stays within the card, apart from the original price")
	if not _tip_inside(view, long_card) or not await _capture(folder, "shop-lock-long"): return _fail("long tooltip bounds")
	long_card.mouse_exited.emit()
	if view.tip.visible: return _fail("tooltip hides on mouse leave")
	var item_card: MintCard = view.market_cards.items[0][0]
	var item: Dictionary = view.market_cards.items[0][1]
	var coins := run.coins
	_click(item_card)
	if not item.sold or run.coins != coins - item.price or not run.same_offer(listing, run.locked_shop_offer):
		return _fail("purchase cost, sale state and independent other lock")
	var sold_marks := item_card.market_marks
	if buy_stages:
		await create_timer(0.05).timeout
		if moved_seal and (sold_marks == null or sold_marks.position.y >= -2.0 or sold_marks.rotation >= -0.02):
			return _fail("the sold mark falls independently toward its price plate")
		if not await _capture(folder, "shop-sold-incoming"): return _fail("incoming sold mark screenshot")
		await create_timer(0.06).timeout
		if moved_seal and (sold_marks.position.y > 2.0 or sold_marks.scale.x > 1.12):
			return _fail("the sold mark must hit its paper plate before settling")
		if not await _capture(folder, "shop-sold-contact"): return _fail("sold mark contact screenshot")
	var sold_wallet := run.coins
	_click(view.market_cards.items[0][0])
	if run.coins != sold_wallet: return _fail("sold card cannot charge a second time")
	await create_timer(0.37).timeout
	if moved_seal and (not sold_marks.position.is_zero_approx() or not sold_marks.scale.is_equal_approx(Vector2.ONE) or not is_equal_approx(view.shown_coins, float(run.coins))):
		return _fail("sold paper and wallet settle while keeping the original button placement")
	if not await _capture(folder, "shop-sold"): return _fail("sold screenshot")
	if args.has("ticket-fit") and (item_card.seal.position.x < 12.0 or item_card.seal.get_rect().end.y >= item_card.size.y or item_card.footer.visible):
		return _fail("sold mark is inset and replaces the price")
	_click(view.get_node("Rack/LowerNav/Right"))
	await create_timer(0.35).timeout
	if view.pages.passives != 1 or view.pages.items != 1: return _fail("independent lower pagination")
	if not await _capture(folder, "shop-page-two"): return _fail("second shelf page screenshot")
	var refresh := run.refresh_cost()
	_click(view.get_node("Buttons/Refresh"))
	if run.coins != sold_wallet - refresh or view.pages.passives != 0 or view.pages.items != 0 or not run.same_offer(shop.offers.passives[0], listing):
		return _fail("refresh charges known cost, resets both pages, keeps the locked offer")
	var stock: Array[MintCard] = []
	if args.has("restock-motion"):
		stock.assign([view.market_cards.passives[0][0], view.market_cards.passives[1][0], view.market_cards.items[1][0]])
		if not stock[0].locked or stock[0].surface.position.x != 0.0 or stock[0].modulate.a < 0.99:
			return _fail("the retained lock and portrait stay visible throughout restocking")
		if not is_equal_approx(stock[1].surface.position.x, 13.0) or not is_equal_approx(stock[2].surface.position.x, 13.0):
			return _fail("only newly stocked artwork moves")
	await create_timer(0.07).timeout
	if args.has("restock-motion") and stock[1].surface.position.x >= stock[2].surface.position.x - 2.0:
		return _fail("the upper and lower shelves enter at distinct times")
	if not await _capture(folder, "shop-refresh-in"): return _fail("refresh animation screenshot")
	await create_timer(0.39).timeout
	if args.has("restock-motion") and not stock.all(func(card: MintCard) -> bool:
		return is_zero_approx(card.surface.position.x) and is_equal_approx(card.modulate.a, 1.0)):
		return _fail("all stocked portraits settle on their original hit targets")
	if view.tip.visible: return _fail("refresh removes stale tooltip")
	if not await _capture(folder, "shop-refreshed"): return _fail("refreshed screenshot")
	_click(view.market_cards.passives[0][0], MOUSE_BUTTON_RIGHT)
	if not run.locked_shop_offer.is_empty(): return _fail("right-click unlock")
	run.coins = 0
	view.update_market(false)
	view._show_coins(float(run.coins))
	await process_frame
	_click(view.market_cards.passives[0][0])
	if run.coins != 0 or not view.get_node("Buttons/Refresh").disabled or shop.offers.passives[0].get("sold", false):
		return _fail("insufficient wallet preserves items and disables refresh")
	await create_timer(0.27).timeout
	if not await _capture(folder, "shop-blocked"): return _fail("blocked screenshot")
	var bag: Control = view.get_node("Bag/Inventory/Slots").get_child(0)
	_show_tip(bag)
	if not _tip_inside(view, bag) or not view.tip.details.text.contains("背包 · ×1") or view.tip.description.text.is_empty() or not await _capture(folder, "shop-bag-tip"):
		return _fail("same styled tooltip for bag items")
	bag.mouse_exited.emit()
	var catalog := view.get_node("Bag/Inventory/Slots").get_child(1) as Button
	_click(catalog)
	if not view.get_node("Buttons/Catalog").visible or not shop.catalog_selected: return _fail("catalog entry still reachable")
	if bag_note and (view.bag_note.visible or not view.trade_ticket.visible):
		return _fail("catalog state replaces the bag note")
	_click(view.get_node("Buttons/Catalog"))
	if shop.catalog_selected or run.active_items.has("shopping_catalog|purple"): return _fail("catalog action still works")
	if view.get_node("Buttons/Sell").visible: return _fail("no trade passive means no sale button")
	root.remove_child(view)
	view.queue_free()
	var full := MintRun.new(run.catalog, 113)
	full.level = 12
	full.coins = 395
	full.passives = {"trade_genius": "white", "prepared_bag": "gold"}
	for id: String in run.catalog.passives.keys().slice(0, 26): full.passives[id] = run.catalog.passives[id].rarities[0]
	full.add_item("mint", "blue")
	view = load("res://scenes/shop.tscn").instantiate()
	view.state = MintIntermission.new(full)
	root.add_child(view)
	await create_timer(0.19).timeout
	var list: ScrollContainer = view.get_node("Build/List")
	var grid: GridContainer = list.get_node("Owned")
	if view.get_node("Build/Title").text != "能力列表" or grid.get_child_count() != full.passives.size() or not list.get_v_scroll_bar().visible or not view.get_node("Buttons/Sell").visible:
		return _fail("all run passives present and scrollable, trade action visible")
	var sell := view.get_node("Buttons/Sell") as Button
	if not sell.disabled or sell.text != "选后出售":
		return _fail("sale availability gives a clear selection prompt")
	if not await _capture(folder, "shop-build-many"): return _fail("many passives screenshot")
	var tile := grid.get_child(grid.get_child_count() - 1) as Button
	list.ensure_control_visible(tile)
	await process_frame
	if args.has("compare-full"):
		var listing_card: MintCard = view.market_cards.passives[0][0]
		var old_rect := list.get_rect()
		var old_scroll := list.scroll_vertical
		listing_card.focus_entered.emit()
		await create_timer(0.26).timeout
		if not _tip_inside(view,listing_card) or not await _capture(folder,"shop-compare-full"):
			return _fail("keyboard comparison on a full ledger")
		var shared := list.get_global_rect().intersection(view.tip.get_global_rect())
		print("MOTION ledger/offer intersection ",shared.size," scroll ",old_scroll," -> ",list.scroll_vertical)
		if shared.has_area() and not args.has("baseline"): return _fail("offer details cover owned rows")
		listing_card.focus_exited.emit()
		await process_frame
		if view.tip.visible or list.get_rect() != old_rect or list.scroll_vertical != old_scroll or not tile.get_global_rect().intersects(list.get_global_rect()):
			return _fail("leaving a listing should restore list and retain scroll")
	_show_tip(tile)
	if list.scroll_vertical <= 0 or not _tip_inside(view, tile) or not view.tip.details.text.contains("已生效") or not await _capture(folder, "shop-owned-tip"):
		return _fail("last owned passive reachable with detail")
	_click(tile)
	if sell.disabled or sell.text != "出售": return _fail("selecting an eligible entry enables the sale")
	var selected: String = view.state.selected_key
	var before_coins := full.coins
	_click(view.get_node("Buttons/Sell"))
	if full.passives.has(selected) or full.coins <= before_coins or view.get_node("Buttons/Sell").visible:
		return _fail("one genuine sale, consumed action hides")
	await create_timer(0.36).timeout
	if not await _capture(folder, "shop-sale-used"): return _fail("after sale screenshot")
	root.remove_child(view)
	view.queue_free()
	var fresh := MintRun.new(run.catalog, 114)
	view = load("res://scenes/shop.tscn").instantiate()
	view.state = MintIntermission.new(fresh)
	root.add_child(view)
	await create_timer(0.12).timeout
	if not view.get_node("Build/Empty").visible or view.get_node("Buttons/Sell").visible or not await _capture(folder, "shop-build-empty"):
		return _fail("empty build state and hidden sell")
	if bag_note:
		if not _note_fit(view, "背包还空着"): return _fail("empty bag shows where purchases go")
		fresh.coins = 1000
		for i in 2:
			var offer: Dictionary = view.market_cards.items[i][1]
			if not fresh.add_item(offer.id, offer.rarity): return _fail("setup full bag")
		view.update_market(false)
		await process_frame
		if not _note_fit(view, "道具位已满") or not await _capture(folder, "shop-bag-full"): return _fail("full bag still explains stacking")
		var same: Dictionary = view.market_cards.items[0][1]
		var same_key: String = fresh.item_key(same.id, same.rarity)
		var cost: int = fresh.coins
		_click(view.market_cards.items[0][0])
		if fresh.active_items[same_key] != 2 or fresh.coins != cost - same.price or not _note_fit(view, "道具位已满"):
			return _fail("existing item stacks with unchanged price in a full bag")
		_click(view.get_node("Bag/Inventory/Slots").get_child(0))
		_click(view.get_node("Buttons/Discard"))
		await process_frame
		if fresh.active_items.has(same_key) or not _note_fit(view, "还有 1 个空位") or not await _capture(folder, "shop-bag-after-discard"):
			return _fail("pocket status follows the real discard")
		fresh.base_item_slots = 12
		view.update_market(false)
		await process_frame
		if view.bag_note.visible or not view.get_node("Bag/Inventory").get_h_scroll_bar().visible:
			return _fail("no note may cover a dense scrollable bag")
	if args.has("empty-art"):
		var ledger: TextureRect = view.get_node("Build/Empty/Ledger")
		var caption: Label = view.get_node("Build/Empty")
		var caption_space := caption.get_global_rect().end.y - ledger.get_global_rect().end.y
		if not ledger.is_visible_in_tree() or ledger.texture.resource_path.get_file() != "shop_empty_ledger.png" or caption_space < 21.0:
			return _fail("the compact field journal leaves room for the empty caption")
		fresh.coins = 999
		_click(view.market_cards.passives[0][0])
		await process_frame
		if fresh.passives.is_empty() or ledger.is_visible_in_tree():
			return _fail("the journal leaves immediately when the first ability appears")
		await create_timer(0.28).timeout
		if not await _capture(folder, "shop-build-first"): return _fail("the first actual acquired ability replaces the empty state")
	print("PASS: 800×480 shop tooltip bounds, full run grid, bag, sale, scroll, lock, buy, catalog and refresh")
	quit()

func _note_fit(view, title: String) -> bool:
	var note: Control = view.bag_note
	var slots: HBoxContainer = view.get_node("Bag/Inventory/Slots")
	if not note.visible or note.mouse_filter != Control.MOUSE_FILTER_IGNORE or view.bag_note_title.text != title:
		return false
	if note.get_global_rect().intersects(slots.get_global_rect()) or not view.get_node("Bag").get_global_rect().encloses(note.get_global_rect()):
		return false
	for label: Label in [view.bag_note_title, view.bag_note_detail]:
		if label.mouse_filter != Control.MOUSE_FILTER_IGNORE or not note.get_global_rect().encloses(label.get_global_rect()):
			return false
		var span := label.get_theme_font("font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size"))
		if span.x > label.size.x: return false
	return true

func _show_tip(button: Control) -> void:
	button.mouse_entered.emit()

func _tip_inside(view, anchor: Control) -> bool:
	var area: Rect2 = view.tip.get_global_rect()
	return view.tip.visible and Rect2(Vector2.ZERO, view.size).encloses(area) and not area.intersects(anchor.get_global_rect())

func _click(control: Button, button := MOUSE_BUTTON_LEFT) -> void:
	if button == MOUSE_BUTTON_RIGHT:
		var event := InputEventMouseButton.new()
		event.button_index = button
		event.pressed = true
		control._gui_input(event)
	elif not control.disabled:
		control.pressed.emit()

func _capture(folder: String, file: String) -> bool:
	await RenderingServer.frame_post_draw
	var saved := root.get_texture().get_image().save_png(folder.path_join(file + ".png"))
	await process_frame
	return saved == OK

func _fail(reason: String) -> void:
	printerr("FAIL: " + reason)
	quit(1)
