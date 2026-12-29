extends SceneTree

var folder: String
var errors := 0

func _initialize() -> void:
	call_deferred("_run")

func _frames(count := 5) -> void:
	for i in count: await process_frame

func _expect(condition: bool, label: String) -> void:
	if not condition:
		errors += 1
		printerr("FAIL: " + label)

func _check_bar(bar: ScrollBar, label: String) -> bool:
	if bar == null or not bar.is_visible_in_tree() or bar.max_value <= bar.page:
		_expect(false, label + " expected a visible overflowing bar")
		return false
	var track := bar.get_theme_stylebox("scroll") as StyleBoxTexture
	var thumb := bar.get_theme_stylebox("grabber") as StyleBoxTexture
	var hover := bar.get_theme_stylebox("grabber_highlight") as StyleBoxTexture
	var down := bar.get_theme_stylebox("grabber_pressed") as StyleBoxTexture
	if track == null or thumb == null or hover == null or down == null:
		_expect(false, label + " falls back to a flat bar")
		return false
	var cross := bar.size.x if bar is VScrollBar else bar.size.y
	var minimum := thumb.get_minimum_size().y if bar is VScrollBar else thumb.get_minimum_size().x
	_expect(track.texture.resource_path.ends_with("garden_scroll_trim.svg") and track.texture == thumb.texture and
		track.region_rect != thumb.region_rect and hover.modulate_color.r > thumb.modulate_color.r and
		down.modulate_color.r < thumb.modulate_color.r, label + " art and input states")
	_expect(cross >= (14.0 if bar is VScrollBar else 12.0) and minimum >= 22.0, label + " hit area")
	return true

func _button(at: Vector2, pressed: bool, which := MOUSE_BUTTON_LEFT, into: Viewport = root) -> void:
	var input := InputEventMouseButton.new()
	input.position = at
	input.pressed = pressed
	input.button_index = which
	into.push_input(input, true)

func _mouse(at: Vector2, delta: Vector2, held := false, into: Viewport = root) -> void:
	var input := InputEventMouseMotion.new()
	input.position = at
	input.relative = delta
	if held: input.button_mask = MOUSE_BUTTON_MASK_LEFT
	into.push_input(input, true)

func _click(control: Control) -> void:
	var p := control.get_global_rect().get_center()
	_button(p, true)
	_button(p, false)

func _key(code: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	root.push_input(e, true)

func _shot(stem: String, viewport: Viewport = root) -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	_expect(viewport.get_texture().get_image().save_png(folder.path_join(stem + ".png")) == OK, "capture " + stem)

func _drag(bar: ScrollBar, shot: String = "", viewport: Viewport = root) -> void:
	bar.value = 0
	await _frames()
	var rect := bar.get_global_rect()
	var axis := Vector2.DOWN if bar is VScrollBar else Vector2.RIGHT
	var edge := (rect.position.x + 1.5 if bar is VScrollBar else rect.position.y + 1.5)
	var at := Vector2(edge, rect.position.y + 10) if bar is VScrollBar else Vector2(rect.position.x + 10, edge)
	var travel := axis * (rect.size.dot(axis) - 14)
	_mouse(at, Vector2.ONE, false, viewport)
	await _frames()
	_button(at, true, MOUSE_BUTTON_LEFT, viewport)
	_expect(is_zero_approx(bar.value), "%s grabs the thumb without jumping" % shot)
	_mouse(at + travel, travel, true, viewport)
	await _frames()
	_expect(bar.value > 0 and is_equal_approx(bar.value, bar.max_value - bar.page), "%s drags fully to the end" % shot)
	if not shot.is_empty(): await _shot(shot, viewport)
	_button(at + travel, false, MOUSE_BUTTON_LEFT, viewport)
	await _frames()

func _find(name: String) -> Control:
	return current_scene.find_child(name, true, false) as Control

func _window_bars(node: Node) -> Array[ScrollBar]:
	var bars: Array[ScrollBar] = []
	for child in node.get_children(true):
		if child is ScrollBar: bars.append(child)
		bars.append_array(_window_bars(child))
	return bars

func _run() -> void:
	create_timer(32.0).timeout.connect(func() -> void:
		printerr("Scroll test timed out")
		quit(1))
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
	await _frames()
	_click(current_scene.get_node("Stack/Continue"))
	await _frames()
	_click(_find("Yard1"))
	await _frames()
	var campaign = current_scene
	var catalog: MintCatalog = root.get_node("Library").catalog
	campaign._start_campaign(catalog.tuning.DEFAULT_PLANT_LOADOUT)
	await create_timer(0.42).timeout
	for bar in _window_bars(campaign.battle_view.hud):
		_expect(not bar.is_visible_in_tree(), "battle HUD has no exposed native scrollbars")
	var run: MintRun = campaign.run
	run.passives = {
		"boss_hunter": "gold", "prepared_bag": "gold", "trade_genius": "white",
		"thorn_nut": "purple", "digestive_tablet": "white", "supermarket": "gold",
		"supersonic_pea": "purple", "auto_collect_sun": "blue"
	}
	for id: String in ["watering_can", "first_aid", "shopping_catalog", "coin_magnet", "lucky_coin", "melon_meteor"]:
		_expect(run.add_item(id, "blue", 2), "legitimate six-slot bag fixture")
	_key(KEY_ESCAPE)
	await _frames()
	var passives := _find("PausePassives") as ScrollContainer
	var items := _find("PauseItems") as ScrollContainer
	if passives == null or items == null: quit(1); return
	var left := passives.get_v_scroll_bar()
	var right := items.get_v_scroll_bar()
	if _check_bar(left, "Esc passives") and _check_bar(right, "Esc items"):
		await _shot("esc-wooden-scroll")
		_mouse(left.get_global_rect().position + Vector2(7, 10), Vector2.ONE)
		await _frames()
		await _shot("esc-passive-hover")
		var p := passives.get_global_rect().get_center()
		_mouse(p, Vector2.ONE)
		_button(p, true, MOUSE_BUTTON_WHEEL_DOWN)
		_button(p, false, MOUSE_BUTTON_WHEEL_DOWN)
		await _frames()
		_expect(passives.scroll_vertical > 0 and items.scroll_vertical == 0, "mouse wheel scrolls only the hovered tray")
		await _drag(left, "esc-passive-drag")
		_expect(items.scroll_vertical == 0, "passive thumb drag does not touch the items")
		var last := passives.get_child(0).get_child(-1) as Control
		_expect(passives.get_global_rect().grow(1).encloses(last.get_global_rect()), "passive tail fits viewport")
		await _drag(right, "esc-item-drag")
		var final_item := items.get_child(0).get_child(-1) as Control
		_expect(items.get_global_rect().grow(1).encloses(final_item.get_global_rect()), "item tail fits viewport")
	_key(KEY_ESCAPE)
	await _frames()
	_expect(_find("PausePage") == null, "Esc resumes play after interaction")

	campaign._developer_catalog()
	await _frames(10)
	var browser = _find("DeveloperBrowser")
	if _check_bar(browser.list.get_v_scroll_bar(), "developer catalog"):
		await _shot("developer-catalog")
		await _drag(browser.list.get_v_scroll_bar(), "developer-catalog-drag")
	campaign._developer_zombies()
	await _frames(10)
	browser = _find("DeveloperBrowser")
	if _check_bar(browser.list.get_v_scroll_bar(), "developer bestiary"):
		await _shot("developer-bestiary")
		await _drag(browser.list.get_v_scroll_bar(), "developer-bestiary-drag")
	for tile in browser.shown:
		if tile.entry.id == "backup_dancer":
			browser._pick(tile)
			await _frames()
			break
	var details: VScrollBar = browser.information.get_v_scroll_bar()
	if details.is_visible_in_tree() and details.max_value > details.page and _check_bar(details, "developer detail"):
		await _drag(details, "developer-detail-drag")
	else:
		_expect(false, "long bestiary detail fixture must show a draggable scrollbar")
	campaign._close_overlay()

	for id: String in catalog.passives:
		if run.passives.size() >= 29: break
		if not run.passives.has(id): run.passives[id] = catalog.passives[id].rarities[0]
	# Extra slots are supported by the developer grant tool; trigger the otherwise hidden horizontal track.
	run.base_item_slots = 12
	run.level = 12
	campaign._open_shop()
	await _frames(12)
	var shop: Control = campaign.shop_view
	var ledger := shop.get_node("Build/List") as ScrollContainer
	var bag := shop.get_node("Bag/Inventory") as ScrollContainer
	var column := ledger.get_v_scroll_bar()
	var strip := bag.get_h_scroll_bar()
	if _check_bar(column, "shop ledger") and _check_bar(strip, "shop bag"):
		await _shot("shop-scrolls")
		await _drag(column, "shop-ledger-drag")
		await _drag(strip, "shop-bag-drag")
		var slots := bag.get_node("Slots") as HBoxContainer
		_expect(bag.get_global_rect().grow(1).encloses((slots.get_child(-1) as Control).get_global_rect()), "bag rail does not cut the final pocket")
		_expect(ledger.scroll_vertical > 0, "horizontal drag does not move shop ledger")

	campaign._show_yard(1)
	await _frames()
	var fake_files := folder.path_join("fake-import-files")
	_expect(DirAccess.make_dir_recursive_absolute(fake_files) == OK, "isolated file fixture")
	for i in 40:
		var entry := FileAccess.open(fake_files.path_join("sample_%02d.json" % i), FileAccess.WRITE)
		if entry == null: quit(2); return
		entry.store_string("{}")
		entry.close()
	# Exercise the campaign's authentic import dialog without listing or importing a real save.
	campaign._open_import_dialog(1)
	var picker: FileDialog
	for child in campaign.get_children():
		if child is FileDialog: picker = child; break
	if picker == null: quit(1); return
	picker.current_dir = fake_files
	picker.invalidate()
	await _frames(10)
	var imported := 0
	for bar in _window_bars(picker):
		if bar is VScrollBar and bar.is_visible_in_tree() and bar.max_value > bar.page:
			imported += 1
			if _check_bar(bar, "file picker"):
				await _shot("import-scroll", picker)
				await _drag(bar, "import-scroll-drag", picker)
			break
	_expect(imported == 1, "import file list can overflow with the inherited theme")
	picker.canceled.emit()
	await _frames()
	if errors == 0:
		print("PASS: wooden scroll viewport, wheel, edge drag and end bounds in Esc, developer catalog/bestiary, shop V/H, and isolated import list.")
	quit(0 if errors == 0 else 1)
