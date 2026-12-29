extends SceneTree
## Capture legitimate routes that the dedicated scenario tests do not visit.

var folder: String

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		quit(2)
		return
	folder = args[0]
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800, 480) if args.has("small") else Vector2i(1200, 720)
	var campaign = load("res://scenes/campaign.tscn").instantiate()
	campaign.storage = MintSaveSlots.new(OS.get_environment("TEMP").path_join("pvz-art-routes-" + str(OS.get_process_id())))
	root.add_child(campaign)
	await _see("new-slots")
	campaign._show_slots("continue")
	await _see("continue-slots")
	campaign._pick_slot(1, "new", "ready")
	await _see("slot-overwrite")
	campaign._close_overlay()
	campaign._pick_import_slot()
	await _see("import-slot")
	campaign.panel.get_child(1).pressed.emit()
	await create_timer(0.18).timeout
	var file: FileDialog
	for child in campaign.get_children():
		if child is FileDialog: file = child
	if not is_instance_valid(file) or file.file_mode != FileDialog.FILE_MODE_OPEN_FILE or not file.filters[0].begins_with("*.json"):
		printerr("FAIL: slot opens a JSON picker")
		quit(1)
		return
	else:
		# A Window owns its own render target when native windows are enabled.
		await RenderingServer.frame_post_draw
		file.get_texture().get_image().save_png(folder.path_join("import-picker.png"))
		file.current_dir = ProjectSettings.globalize_path("res://data")
		await create_timer(0.15).timeout
		var listing: ItemList = file.get_vbox().find_children("*", "ItemList", true, false).filter(
			func(list: ItemList) -> bool: return list.item_count > 0 and list.get_item_text(0) == "baseline.json")[0]
		var click := InputEventMouseButton.new()
		click.position = listing.get_global_transform() * listing.get_item_rect(0).get_center()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		file.push_input(click.duplicate(), true)
		click.pressed = false
		file.push_input(click, true)
		await create_timer(0.12).timeout
		if file.get_ok_button().disabled or file.get_ok_button().text != "打开":
			printerr("FAIL: picker selection ", listing.get_selected_items(), " disabled=", file.get_ok_button().disabled, " text=", file.get_ok_button().text, " at ", click.position)
			await RenderingServer.frame_post_draw
			file.get_texture().get_image().save_png(folder.path_join("selection-failure.png"))
			quit(1)
			return
		await RenderingServer.frame_post_draw
		file.get_texture().get_image().save_png(folder.path_join("import-selected.png"))
		file.get_cancel_button().pressed.emit()
		await process_frame
		await process_frame
		if is_instance_valid(file) or campaign.storage.summary(1).status != "empty":
			printerr("FAIL: picker cancel should leave the test slot empty")
			quit(1)
			return
	campaign._close_overlay()
	if args.has("picker"):
		print("PASS: slot, JSON filter, actual list click, enabled action and cancel")
		quit()
		return
	campaign._start_campaign(MintCatalog.from_baseline().tuning.DEFAULT_PLANT_LOADOUT)
	campaign._developer()
	await _see("dev-menu")
	var spin: SpinBox = campaign.panel.find_children("*", "SpinBox", true, false)[0]
	spin.value = 8
	_button(campaign.panel, "跳到指定关卡").pressed.emit()
	await process_frame
	if campaign.run.level != 8 or campaign.modal != null:
		printerr("FAIL: jump selection")
		quit(1)
		return
	campaign._developer()
	campaign._close_overlay()
	campaign._pause()
	_button(campaign.panel, "不保存，返回标题").pressed.emit()
	await _see("quit-confirm")
	campaign._close_overlay()
	campaign.run.add_item("shopping_catalog", "blue")
	campaign._open_shop()
	await process_frame
	var shop = campaign.shop_view
	for box in shop.get_node("Bag").find_children("*", "Button", true, false):
		if box.id == "shopping_catalog":
			box.pressed.emit()
			break
	await _see("shop-catalog")
	if args.has("menus"):
		campaign._developer()
		await _see("dev-shop")
		campaign._close_overlay()
		print("PASS: import, developer and shop overlays")
		quit()
		return
	campaign._pause()
	await _see("pause-shop")
	campaign._close_overlay()
	campaign.run.level = 20
	campaign._open_reward(true)
	await _see("reward-boss")
	campaign.run.level = 30
	campaign._new_battle()
	campaign.battle.waves.finished = true
	campaign.battle.zombies.clear()
	campaign.battle.sun = 0
	campaign.battle.now = 238000
	campaign.battle.zombies_defeated = 48
	campaign.battle.plants_planted = 26
	campaign.battle.collected_sun = 2100
	campaign.run.coins = 114
	campaign.run.passives = {"prepared_bag": "blue", "thorn_nut": "purple", "trade_genius": "white", "supermarket": "gold"}
	for frame in 90:
		if campaign.mode == "end": break
		await physics_frame
	if campaign.mode != "end":
		printerr("Final wave did not reach the victory report")
		quit(1)
		return
	await _see("victory", 0.55)
	var page = campaign.get_node("Stage").get_child(0)
	_button(page, "再开一轮").grab_focus()
	await _see("button-focus")
	quit()

func _button(node: Node, label: String) -> Button:
	for child in node.find_children("*", "Button", true, false):
		if child.text == label: return child
	return null

func _see(id: String, settle := 0.25) -> void:
	await create_timer(settle).timeout
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(folder.path_join(id + ".png")) != OK:
		printerr("Unable to capture " + id)
		quit(1)
