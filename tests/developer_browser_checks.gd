extends SceneTree

var errors := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("Expected the screenshot directory")
		quit(2)
		return
	create_timer(28.0).timeout.connect(func() -> void: quit(1))
	var directory := args[0]
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800, 480) if args.size() > 1 and args[1] == "small" else Vector2i(1200, 720)
	var view = load("res://scenes/campaign.tscn").instantiate()
	view.storage = MintBackyards.new(directory.path_join("legacy-fixture"), directory.path_join("yard-fixture"))
	root.add_child(view)
	view._start_campaign(MintCatalog.from_baseline().tuning.DEFAULT_PLANT_LOADOUT)
	await create_timer(0.24).timeout

	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_K
	key.ctrl_pressed = true
	key.shift_pressed = true
	root.push_input(key, true)
	_expect(view.developer_menu_visible, "Ctrl+Shift+K opens the developer menu")
	_expect(view.modal != null, "developer overlay exists")
	if errors: quit(1); return

	await process_frame
	var item_button: Button = _button(view.panel, "打开被动与道具")
	_click(item_button.get_global_rect().get_center())
	await process_frame
	var browser = view.modal.get_node("DeveloperBrowser")
	var expected: Array[Array] = []
	var catalog: MintCatalog = view.run.catalog
	for id: String in catalog.passives:
		# The default deck has shooters, but omits some plant-specific families.
		var required: Array = catalog.passive_plants.get(id, [])
		if not required.all(func(plant: String) -> bool: return plant in view.run.plant_loadout): continue
		for rank: String in catalog.passives[id].rarities: expected.append([id, rank])
	var rendered = browser.shown.map(func(tile) -> Array: return [tile.entry.id, tile.entry.rarity])
	_expect(rendered == expected and expected.size() > 300, "blank search shows all loadout passives in definition order")
	_expect(browser.shown.all(func(tile) -> bool: return tile.art.texture != null and tile.art.texture == tile.entry.art),
		"all passive tiles show their assigned badges")
	_expect(browser.shown[0].ribbon.visible and not browser.shown[1].ribbon.visible, "selection marker belongs only to the picked tile")
	_expect(view.battle_view.suspended, "battle is suspended under product browser")
	var count = browser.shown.size()
	var scrollbar = browser.list.get_v_scroll_bar()
	_expect(scrollbar.max_value > scrollbar.page, "products overflow to a real vertical scrollbar")
	_click(browser.list.get_global_rect().get_center(), false, MOUSE_BUTTON_WHEEL_DOWN)
	await process_frame
	_expect(browser.list.scroll_vertical > 0 and scrollbar.get_theme_stylebox("grabber").get_minimum_size().y == 22.0,
		"wheel scrolls the product list and the thumb stays large enough to grab")
	browser.list.scroll_vertical = 0
	await process_frame
	await _capture(directory.path_join("developer-products.png"))
	if args.has("scroll-trim"):
		var rail := scrollbar.get_theme_stylebox("scroll") as StyleBoxTexture
		var rest := scrollbar.get_theme_stylebox("grabber") as StyleBoxTexture
		var hover := scrollbar.get_theme_stylebox("grabber_highlight") as StyleBoxTexture
		var pressed := scrollbar.get_theme_stylebox("grabber_pressed") as StyleBoxTexture
		_expect(rail != null and rest != null and hover != null and pressed != null and
			rail.texture.resource_path.ends_with("garden_scroll_trim.svg") and rail.texture == rest.texture and
			rail.region_rect != rest.region_rect and hover.modulate_color.r > rest.modulate_color.r and pressed.modulate_color.r < rest.modulate_color.r,
			"recessed wooden rail uses the shared textures with distinct interaction states")
		var bar_box: Rect2 = scrollbar.get_global_rect()
		var point := Vector2(bar_box.get_center().x, bar_box.position.y + 10.0)
		var down := InputEventMouseButton.new()
		down.button_index = MOUSE_BUTTON_LEFT
		down.position = point
		down.pressed = true
		root.push_input(down, true)
		var drag := InputEventMouseMotion.new()
		drag.button_mask = MOUSE_BUTTON_MASK_LEFT
		drag.relative = Vector2(0, 53)
		drag.position = point + drag.relative
		root.push_input(drag, true)
		await process_frame
		_expect(browser.list.scroll_vertical > 0, "thumb can still be dragged at the small window size")
		await _capture(directory.path_join("developer-scroll-drag.png"))
		var up := down.duplicate() as InputEventMouseButton
		up.position = drag.position
		up.pressed = false
		root.push_input(up, true)
		browser.list.scroll_vertical = 0
		await process_frame
	var alternate: Button = browser.shown[1]
	var hit_area := alternate.get_global_rect()
	var motion := InputEventMouseMotion.new()
	motion.position = alternate.get_global_rect().get_center()
	root.push_input(motion, true)
	await create_timer(0.18).timeout
	_expect(alternate.is_hovered() and alternate.get_global_rect() == hit_area
		and is_equal_approx(browser.shown[1].art.scale.x, 1.09), "hover lifts the icon without moving the tile hit area")
	await _capture(directory.path_join("developer-hover.png"))
	_click(browser.categories.get_global_rect().get_center())
	await process_frame
	var dropdown: PopupMenu = browser.categories.get_popup()
	_expect(dropdown.visible and dropdown.item_count == 4, "category dropdown opens with the four product filters")
	await _capture(directory.path_join("developer-filter.png"))
	if args.has("catalog-pin"):
		_expect(dropdown.get_theme_stylebox("panel") is StyleBoxTexture and dropdown.get_theme_icon("radio_checked").resource_path.ends_with("catalog_pin_selected.svg"),
			"the product filter owns its wooden panel and copper selection pin")
		dropdown.set_focused_item(1)
		await process_frame
		_expect(dropdown.get_focused_item() == 1 and dropdown.is_item_checked(0), "highlight and committed category stay distinct")
		await _capture(directory.path_join("developer-filter-focus.png"))
		# Exercise the native popup's index-selection signal and the OptionButton callback.
		dropdown.index_pressed.emit(1)
		dropdown.hide()
		await process_frame
		_expect(browser.categories.selected == 1 and not dropdown.visible and browser.shown.all(func(tile) -> bool: return tile.entry.group == 1),
			"confirm commits the actual plant category")
		_click(browser.categories.get_global_rect().get_center())
		await process_frame
		_expect(dropdown.is_item_checked(1) and not dropdown.is_item_checked(0), "reopened list marks the newly chosen category")
		await _capture(directory.path_join("developer-filter-chosen.png"))
	dropdown.hide()
	if args.has("catalog-pin"): _filter(browser, 0, "")
	await process_frame
	var product = browser.shown[0]
	_click(product.get_global_rect().get_center())
	_expect(browser.description.text == product.entry.details and browser.art.texture != null, "click displays full effects and art")
	_click(product.get_global_rect().get_center(), true)
	_expect(view.run.passives.get(product.entry.id, "") == product.entry.rarity, "double click grants the exact clicked rarity")
	_expect(browser.action.disabled and browser.action.text == "已拥有" and "已领取" in browser.feedback.text,
		"owned entries explain their unavailable action")
	await _capture(directory.path_join("developer-owned.png"))
	_filter(browser, 0, "黄油时间")
	await process_frame
	_expect(browser.shown.size() == 4 and browser.selected.entry.id == "butter_time"
		and browser.description.text == catalog.description(catalog.passives.butter_time, "white")
		and "普通僵尸定身3秒，Boss定身1秒" in browser.description.text
		and browser.art.texture is AtlasTexture and browser.art.texture.atlas.resource_path.ends_with("corn_badges.png"),
		"corn badge, definition ranks and full description")
	await _capture(directory.path_join("developer-corn.png"))

	_filter(browser, 1, "")
	var plant_count = browser.shown.size()
	_expect(plant_count > 0 and browser.shown.all(func(tile) -> bool: return tile.entry.group == 1), "plant filter")
	_filter(browser, 2, "")
	_expect(browser.shown.size() + plant_count == count, "related and general filters partition passives")
	_filter(browser, 3, "薄荷")
	_expect(not browser.shown.is_empty() and browser.shown.all(func(tile) -> bool: return tile.entry.id == "mint"), "Chinese item query")
	_filter(browser, 3, "MINT")
	await process_frame
	_expect(not browser.shown.is_empty(), "case insensitive item ID query")
	_click(browser.action.get_global_rect().get_center())
	_expect(not view.run.active_items.is_empty(), "item grant still works")
	_filter(browser, 3, "完全不存在的商品")
	_expect(browser.shown.is_empty() and browser.empty.visible and browser.empty_hint.visible and browser.action.disabled, "empty result suggests how to search and disables confirmation")
	await _capture(directory.path_join("developer-empty.png"))
	_click(browser.reset_filters.get_global_rect().get_center())
	_expect(browser.search.text == "" and browser.categories.selected == 0 and browser.shown.size() == count
		and not browser.reset_filters.visible and not browser.empty_hint.visible and browser.search.has_focus(), "reset filters restores default browsing and focuses search")
	_click(browser.get_node("Back").get_global_rect().get_center())
	await process_frame

	var seed: int = view.run.rng.state
	_click(_button(view.panel, "布置僵尸").get_global_rect().get_center())
	await process_frame
	browser = view.modal.get_node("DeveloperBrowser")
	_expect(view.run.rng.state == seed, "opening preview does not consume the campaign RNG")
	var roster: Array = catalog.tuning.DEVELOPER_ZOMBIE_CHOICES.map(func(choice: Array) -> String: return choice[0])
	roster.append("backup_dancer")
	_expect(roster.size() >= 18 and "wild_dog" in roster and browser.shown.map(func(tile) -> String: return tile.entry.id) == roster
		and browser.shown.all(func(tile) -> bool: return tile.entry.art != null and tile.art.texture == tile.entry.get("thumbnail", tile.entry.art)),
		"every configured zombie plus the backup dancer has a matching preview in order")
	_filter(browser, 1, "")
	_expect(browser.shown.size() == 3, "ordinary group contains common, cone and bucket")
	var normal: Button = browser.shown[0]
	_click(normal.get_global_rect().get_center())
	var ordinary_portrait := MintWalkerVisual.portrait("normal")
	_expect(browser.selected.entry.id == "normal" and browser.art.texture == ordinary_portrait and normal.entry.art == ordinary_portrait,
		"ordinary zombie shares the new world art between grid and large portrait")
	await _capture(directory.path_join("developer-normal-zombie.png"))
	_filter(browser, 2, "伴舞")
	_expect(browser.shown.size() == 1 and browser.shown[0].entry.id == "backup_dancer", "backup dancer is browsable")
	_filter(browser, 3, "")
	_expect(browser.shown.size() == 1 and browser.shown[0].entry.id == "football", "elite group")
	_filter(browser, 4, "")
	_expect(browser.shown.size() == 5, "five bosses")
	_expect(browser.preview_shadow.visible and browser.details_heading.visible, "boss portrait and details use the active folio layout")
	await _capture(directory.path_join("developer-bosses.png"))
	if args.has("boss-portraits"):
		for tile in browser.shown:
			_click(tile.get_global_rect().get_center())
			await process_frame
			_expect(browser.selected == tile and browser.description.text == tile.entry.details and browser.art.texture == tile.entry.art,
				"each boss portrait matches its existing name and actual statistics: " + tile.entry.id)
			if args.has("boss-inset"):
				_expect(browser.boss_inset.visible and browser.boss_inset.get_global_rect().encloses(browser.art.get_global_rect())
					and not browser.boss_inset.get_global_rect().intersects(browser.item_title.get_global_rect()),
					"painted display sits behind the art and above the live title")
			await _capture(directory.path_join("boss-" + tile.entry.id + ".png"))
		if args.has("boss-inset"):
			_filter(browser, 4, "无此 Boss")
			_expect(not browser.boss_inset.visible and browser.action.disabled, "empty result leaves the original empty folio intact")
	_filter(browser, 0, "铁桶")
	_expect(browser.shown.size() == 2, "zombie search includes equipped worker")
	if args.has("boss-inset"):
		_expect(not browser.boss_inset.visible and browser.art.get_rect() == browser.ZOMBIE_PORTRAIT and browser.art.position.y >= 102, "returning to ordinary entries restores the original layout")
	_filter(browser, 0, "")
	await process_frame
	_click(browser.shown[roster.find("buckethead")].get_global_rect().get_center())
	_expect(browser.selected.entry.id == "buckethead" and "生命  800" in browser.description.text, "zombie detail matches the live level")
	browser.quantity.value = 3
	await _capture(directory.path_join("developer-zombies.png"))
	_click(browser.action.get_global_rect().get_center())
	await process_frame
	var view_battle = view.battle_view
	view_battle.set_physics_process(false)
	var target: Vector2 = view.battle.lawn.cell_rect(Vector2i(6, 2)).get_center()
	_click(view_battle.get_global_transform_with_canvas() * view_battle.projection.point(target))
	var placed: Array[MintZombie] = view.battle.zombies
	_expect(placed.size() == 3 and placed.all(func(z: MintZombie) -> bool: return z.id == "buckethead" and z.row == 2),
		"three enemies of the selected kind are placed on the chosen row")
	_click(Vector2(690, 360), false, MOUSE_BUTTON_RIGHT)
	_expect(view_battle.developer_spawn.is_empty(), "right click ends placement")
	if placed.size() != 3:
		quit(1)
		return
	var world: MintBattle = view.battle
	var tracked := world.add_zombie(1, "normal", false)
	tracked.x = 500
	view_battle.art.update_views(0.016)
	var walker = view_battle.art.peeks[tracked.get_instance_id()].rig
	var resting: Vector2 = walker.to_local(walker.street.puppet.sole_world(0))
	tracked.x -= 10
	view_battle.art.update_views(0.016)
	_expect(walker.to_local(walker.street.puppet.sole_world(0)) != resting, "travel advances the planted stride")
	tracked.attacking = true
	tracked.last_bite = world.now
	view_battle.art.update_views(0.016)
	_expect(walker.pose_index == 3 and tracked.bounds(world.lawn).size == Vector2(46, 72), "attack pose has the historical collision size")
	tracked.attacking = false
	var armored := placed[0]
	var original_body := armored.bounds(world.lawn)
	var puppet: MintWalkerPuppetRig = view_battle.art.peeks[armored.get_instance_id()].rig.street.puppet
	_expect(puppet.bucket_front.is_visible_in_tree() and puppet.bucket_back.is_visible_in_tree(), "placed bucket has a fitted rim")
	armored.life *= 0.2
	view_battle.art.update_views(0.016)
	var helmet = view_battle.art.peeks[armored.get_instance_id()].rig.gear
	_expect(helmet.texture == null and not puppet.bucket_front.is_visible_in_tree() and not puppet.bucket_back.is_visible_in_tree()
		and armored.bounds(world.lawn) == original_body, "bucket breaks without changing collision")
	armored.life = armored.max_life
	for row in [1, 2, 3]:
		placed[row - 1].row = row
		placed[row - 1].x = 659 + row * 46
		var ordinary := world.add_zombie(row, "normal", false)
		ordinary.x = 440 + row * 31
		var cone := world.add_zombie(row, "conehead", false)
		cone.x = 550 + row * 29
	view.battle_view._demo()
	await create_timer(0.18).timeout
	await _capture(directory.path_join("battle-walkers.png"))
	await preload("res://tests/scene_cleanup.gd").finish(self, view)
	if errors == 0: print("PASS: 默认商品、稳定顺序、搜索/分类、双击领取、空/禁用状态、僵尸预览与三只连放、步态与掉装")
	quit(1 if errors else 0)

func _filter(browser, group: int, query: String) -> void:
	browser.categories.select(group)
	browser.search.text = query
	browser.search.text_changed.emit(query)

func _button(box: Node, label: String) -> Button:
	for child: Button in box.find_children("*", "Button", true, false):
		if child.text == label: return child
	return null

func _click(at: Vector2, double := false, kind: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = kind
	event.position = at
	event.pressed = true
	event.double_click = double
	root.push_input(event, true)
	var up := event.duplicate() as InputEventMouseButton
	up.pressed = false
	up.double_click = false
	root.push_input(up, true)

func _capture(path: String) -> void:
	await RenderingServer.frame_post_draw
	_expect(root.get_texture().get_image().save_png(path) == OK, "save " + path)

func _expect(ok: bool, message: String) -> void:
	if ok: return
	errors += 1
	printerr("FAIL: " + message)
