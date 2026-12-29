extends SceneTree
## Entrypoint verification for the garden dialog skin. Uses only disposable profiles.
var folder: String
var errors: Array[String] = []

func _initialize() -> void: call_deferred("_run")

func _ready_frames() -> void:
	await create_timer(0.20).timeout
	for i in 4: await process_frame

func _find(name: String) -> Control:
	return current_scene.find_child(name, true, false) as Control

func _click(target: Control) -> void:
	if target == null:
		errors.append("missing click target")
		return
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = target.get_global_rect().get_center()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event, true)

func _esc() -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_ESCAPE
	event.pressed = true
	root.push_input(event)

func _expect(value: bool, message: String) -> void:
	if not value: errors.append(message)

func _check_stack(case: String) -> void:
	var frame := _find("GardenDialogFrame")
	var layout := _find("GardenDialogContents")
	var title := _find("GardenDialogTitle")
	if frame == null or layout == null or title == null:
		errors.append("missing dialog: " + case)
		return
	var safe := frame.get_global_rect().grow(-28)
	_expect(safe.encloses(layout.get_global_rect()), case + ": content touches wood")
	var bottom := layout.get_global_rect().position.y
	for child: Control in layout.get_children():
		var c := child.get_global_rect()
		_expect(safe.encloses(c), case + ": " + str(child.name) + " in " + str(c))
		_expect(c.position.y >= bottom - 0.1, case + ": content rows overlap")
		bottom = c.end.y
	_expect(title.get_global_rect().end.y + 12.0 <= layout.get_global_rect().position.y, case + ": header overlaps content")
	await _capture(case)

func _capture(id: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	_expect(root.get_texture().get_image().save_png(folder.path_join(id + ".png")) == OK, id + ": screenshot")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	folder = args[0].replace("\\", "/").simplify_path()
	if not OS.get_user_data_dir().replace("\\", "/").simplify_path().begins_with(folder + "/"):
		printerr("REFUSED unsafe save profile")
		quit(2)
		return
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800, 480) if args.has("small") else (Vector2i(1280, 720) if args.has("wide") else Vector2i(1200, 720))
	if change_scene_to_file("res://scenes/title.tscn") != OK:
		quit(2)
		return
	await _ready_frames()
	_click(current_scene.get_node("Stack/Continue"))
	await _ready_frames()
	var campaign: Variant = current_scene
	_click(_find("Import"))
	await _ready_frames()
	await _check_stack("import-destination")
	_esc()
	await _ready_frames()
	_click(_find("Yard1"))
	await _ready_frames()
	_click(_find("Rename"))
	await _ready_frames()
	await _check_stack("rename-yard")
	_esc()
	await _ready_frames()
	_click(_find("NewCampaign"))
	await _ready_frames()
	_click(_find("Fill"))
	await _ready_frames()
	_click(_find("Start"))
	await _ready_frames()
	_expect(campaign.mode == "game", "title to battle")
	campaign._developer()
	await _ready_frames()
	await _check_stack("developer-battle")
	_esc()
	await _ready_frames()
	campaign._open_shop()
	await _ready_frames()
	campaign._developer()
	await _ready_frames()
	await _check_stack("developer-shop")
	campaign._close_overlay()
	campaign._ask_abandon()
	await _ready_frames()
	var shell := _find("Confirmation")
	var copy := _find("ConfirmationCopy")
	var row := _find("ConfirmationActions")
	if shell == null or copy == null or row == null:
		errors.append("missing confirmation structure")
	else:
		var safe := shell.get_global_rect().grow(-34)
		_expect(safe.encloses(copy.get_global_rect()) and safe.encloses(row.get_global_rect()), "confirmation controls inset")
		_expect(copy.get_global_rect().end.y + 8.0 <= row.get_global_rect().position.y, "confirmation copy and actions separate")
		await _capture("confirmation")
	if errors.is_empty(): print("PASS: import, rename, both developer sheets, and confirmation frames/copy")
	else:
		for error in errors: printerr("FAIL: " + error)
	quit(0 if errors.is_empty() else 1)
