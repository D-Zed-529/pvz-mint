extends "res://tests/scroll_trim_qa.gd"
## Run with APPDATA=<new temp folder> and -- <same folder> small|large.
## Uses the real entry, real Control bounds and a disposable user:// only.

func _settle() -> void:
	await create_timer(0.42).timeout
	await _frames(2)

func _fits(host: Control, path: String, padding: float) -> void:
	var inner := Rect2(Vector2.ZERO, host.size).grow(-padding)
	var child := host.get_node(path) as Control
	_expect(inner.encloses(child.get_rect()), "%s/%s inside trim: %s in %s" % [host.name, path, child.get_rect(), inner])

func _shop(view: Control, count: int) -> void:
	var build := view.get_node("Build") as Control
	var bag := view.get_node("Bag") as Control
	for path in ["Title", "Count", "List", "Empty"]: _fits(build, path, 24)
	for path in ["Label", "BagCount", "Inventory"]: _fits(bag, path, 16)
	var heading := build.get_node("Title") as Label
	var number := build.get_node("Count") as Label
	_expect(heading.text == "能力列表" and number.text == "%d 项" % count and bag.get_node("Label").text == "背包", "market headers")
	_expect(not heading.get_rect().grow(3).intersects(number.get_rect()), "header/count clearance")
	_expect(number.get_rect().end.x <= build.size.x - 34, "counter is away from upper brass stud")
	_expect((build.get_node("Empty") as Control).visible == (count == 0), "empty ledger state")
	var grid := build.get_node("List/Owned") as GridContainer
	var scroll := build.get_node("List") as ScrollContainer
	_expect(grid.get_child_count() == count and scroll.clip_contents, "owned amount and inner clip")
	for cell: Control in grid.get_children():
		for child: Control in cell.get_children():
			if child is TextureRect: _expect(Rect2(Vector2.ZERO, cell.size).grow(-6).encloses(child.get_rect()), "inset ledger image")
	if count > 14:
		_expect(scroll.get_v_scroll_bar().visible, "overflow ledger scroll")
		_expect(scroll.get_global_rect().encloses((grid.get_child(13) as Control).get_global_rect()), "seven full rows")
		_expect(not scroll.get_global_rect().intersects((grid.get_child(14) as Control).get_global_rect()), "eighth row starts after clip")
	for prefix in ["Upper", "Lower"]:
		var row := view.get_node("Rack/" + prefix) as Control
		var shelf := view.get_node("Furniture/" + prefix + "Shelf") as Control
		var top := shelf.position.y
		_expect(absf(row.get_rect().end.y - top - 9) < 0.5, "contact line for " + prefix)
		_expect(row.position.x > shelf.position.x + 23 and row.get_rect().end.x < shelf.position.x + shelf.size.x * shelf.scale.x - 23, "caps clear")
		for tile: Control in row.get_children():
			_expect(absf(tile.get_rect().end.y - row.size.y) < 0.5, "tile feet on contact line")
		var title := view.get_node("Rack/" + prefix + "Title") as Control
		var nav := view.get_node("Rack/" + prefix + "Nav") as Control
		_expect(title.get_rect().end.y + 6 <= row.position.y and nav.get_rect().end.y + 6 <= row.position.y, "title/pager clear of cards")
	print("MARKET ", count, " headers ", heading.get_rect(), " ", number.get_rect(), " body ", scroll.get_rect(), " bag ", bag.get_node("Label").get_rect())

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
	_click(current_scene.get_node("Stack/Continue"))
	await _settle()
	var campaign = current_scene
	_click(_find("Import"))
	await _settle()
	await _shot("import-choice")
	_key(KEY_ESCAPE)
	await _frames()
	_click(_find("Yard1"))
	await _settle()
	_click(_find("Rename"))
	await _frames()
	var field := _find("YardNameInput") as LineEdit
	field.text = "春风吹绿了满园的豌豆射手"
	_expect(field.text.length() == 12, "maximum yard name")
	_click(_find("SaveYardName"))
	await _settle()
	await _shot("long-yard")
	_click(_find("Back"))
	await _settle()
	await _shot("long-plaque")
	var name_label := _find("Yard1").get_node("Name") as Label
	_expect(name_label.get_rect().end.x <= 265 and name_label.get_rect().position.x >= 27, "long name clear of studs")
	_click(_find("Yard1"))
	await _settle()
	_click(_find("NewCampaign"))
	await _settle()
	_click(_find("Fill"))
	await _settle()
	_click(_find("Start"))
	await _settle()
	_expect(campaign.mode == "game", "entry through loadout")
	var run: MintRun = campaign.run
	var hud = campaign.battle_view.hud
	var seed = hud.cards.peashooter
	_mouse(seed.get_global_rect().get_center(), Vector2.ONE)
	await create_timer(0.27).timeout
	_expect(seed.holder.get_global_rect().position.y >= 11.0, "packet hover inside wood")
	await _shot("packet-hover")
	_mouse(Vector2(10, 110), Vector2.ONE)
	campaign._developer()
	await _settle()
	await _shot("developer-game")
	campaign._developer_catalog()
	await _settle()
	var browser = _find("DeveloperBrowser")
	var index: Rect2 = browser.INDEX_PAGE.grow(-28)
	var page: Rect2 = browser.ENTRY_PAGE.grow(-28)
	for part: Control in [browser.search, browser.list, browser.categories, browser.tally]:
		_expect(index.encloses(part.get_rect()), "catalog " + part.name)
	for part: Control in [browser.art, browser.item_title, browser.kind, browser.information, browser.action.get_parent()]:
		_expect(page.encloses(part.get_rect()), "folio " + part.name)
	for tile in browser.shown:
		_expect(Rect2(Vector2.ZERO, tile.size).grow(-7).encloses(tile.art.get_rect()), "tile art")
		_expect(not tile.title.get_rect().intersects(tile.ribbon.get_rect()), "selection clear of title: " + tile.entry.id)
	_expect(browser.list.get_global_rect().encloses(browser.shown[5].get_global_rect()), "catalog three full rows")
	browser.search.text = "satellite_orbit"
	browser._update()
	await _settle()
	await _shot("developer-long")
	campaign._close_overlay()
	campaign._open_shop()
	await _settle()
	_shop(campaign.shop_view, 0)
	await _shot("shop-empty")
	campaign._developer()
	await _settle()
	await _shot("developer-shop")
	campaign._close_overlay()
	run.passives = {"satellite_orbit": "gold"}
	_expect(run.add_item("first_aid", "blue", 2), "one item")
	campaign.shop_view.update_market(false)
	await _settle()
	_shop(campaign.shop_view, 1)
	await _shot("shop-single")
	_key(KEY_ESCAPE)
	await _settle()
	var row := _find("PausePassives").get_child(0).get_child(0) as Control
	_mouse(row.get_global_rect().get_center(), Vector2.ONE)
	await _settle()
	var note: Control = _find("PausePage").tip
	_expect(note.visible and note.get_global_rect().position.y >= 169 and note.get_global_rect().end.y <= 415, "long note clear of header and bottom frame")
	await _shot("esc-tooltip")
	_mouse(Vector2(10, 110), Vector2.ONE)
	_key(KEY_ESCAPE)
	await _frames()
	for id: String in run.catalog.passives:
		if run.passives.size() >= 29: break
		if not run.passives.has(id): run.passives[id] = run.catalog.passives[id].rarities[0]
	run.base_item_slots = 12
	for id in ["watering_can", "shopping_catalog", "coin_magnet", "lucky_coin", "melon_meteor"]:
		_expect(run.add_item(id, "blue", 2), "bag overflow fixture " + id)
	campaign.shop_view.update_market(false)
	await _settle()
	_shop(campaign.shop_view, 29)
	var ledger := campaign.shop_view.get_node("Build/List") as ScrollContainer
	var bag := campaign.shop_view.get_node("Bag/Inventory") as ScrollContainer
	await _shot("shop-29")
	ledger.scroll_vertical = 69
	bag.scroll_horizontal = 38
	await _frames()
	await _shot("shop-29-mid")
	ledger.scroll_vertical = 9999
	bag.scroll_horizontal = 9999
	await _frames()
	var last := ledger.get_node("Owned").get_child(-1) as Control
	_expect(ledger.get_global_rect().encloses(last.get_global_rect()), "end of ledger clear of wood")
	await _shot("shop-29-tail")
	campaign._open_reward(true)
	await _settle()
	var rewards = campaign.get_node("Stage").get_child(0)
	rewards.state.offers[0] = {"id": "satellite_orbit", "rarity": "gold"}
	rewards._draw_cards(false)
	await _settle()
	await _shot("reward-long")
	if not errors: print("PASS: title-to-game, long name, shop empty, one, 29, clip, contact lines, headers and catalog")
	quit(1 if errors else 0)
