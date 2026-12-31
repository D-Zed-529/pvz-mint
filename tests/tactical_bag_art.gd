extends SceneTree

var out: String

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800, 480) if args.has("small") else Vector2i(1200, 720)
	var run := MintRun.new(MintCatalog.from_baseline(), 217)
	var model := MintBattle.new(run)
	model.waves.next_regular_ms = 45000.0
	model.next_sky = 45000.0
	var view = load("res://scenes/battle.tscn").instantiate()
	view.state = model
	root.add_child(view)
	model.add_plant("wallnut", Vector2i(4, 2))
	model.add_plant("starfruit", Vector2i(0, 4))
	var hud = view.hud
	await process_frame
	var empty: Button = hud.bag_slots[0]
	_click(empty.get_global_rect().get_center())
	if hud.bag_slots.size() != 2 or not empty.disabled or not view.item_key.is_empty() or not await _capture("bag-empty"):
		return _fail("empty inset starts disabled and cannot select")
	_move(Vector2(590, 340))
	run.passives = {"prepared_bag": "gold"}
	run.add_item("mint", "gold", 12)
	run.add_item("watering_can", "purple")
	run.add_item("garlic", "white")
	run.add_item("first_aid", "blue")
	run.add_item("coin_magnet", "blue")
	run.add_item("copy_glove", "gold")
	await process_frame
	await process_frame
	var mint = hud.bag_slots[0]
	var bag_box: Rect2 = hud.bag_scroll.get_global_rect()
	if hud.bag_slots.size() != 6 or not hud.bag_backdrop.get_global_rect().encloses(bag_box):
		return _fail("all six pockets fit the wood rail")
	for i in 6:
		var slot = hud.bag_slots[i]
		if not bag_box.encloses(slot.get_global_rect()) or slot.disabled:
			return _fail("each pocket stays entirely visible")
		_press((KEY_1 + i) as Key)
		if view.item_key != run.active_items.keys()[i]: return _fail("wrong tool for key %d" % (i + 1))
		_click(Vector2(410, 300), MOUSE_BUTTON_RIGHT)
		if not view.item_key.is_empty(): return _fail("could not cancel tool %d" % (i + 1))
	if mint.count.text != "12" or not await _capture("bag-full"):
		return _fail("full bag shows a two-digit stack")
	var spot: Vector2 = mint.get_global_rect().get_center()
	_move(spot)
	await create_timer(0.58).timeout
	if not hud.hint.visible or hud.hint.source != mint or not hud.hint.title.text.contains("×12") or not await _capture("bag-hover"):
		return _fail("hover shows full quantity and description above the wood")
	_button(spot, true)
	await process_frame
	if not mint.is_pressed() or not await _capture("bag-down"):
		return _fail("down feedback follows the real button state")
	_button(spot, false)
	await process_frame
	await process_frame
	var rim := mint.selection.get_theme_stylebox("panel") as StyleBoxFlat
	if view.item_key != "mint|gold" or not mint.selection.visible or rim.border_color != Color("#e1ed9e") or hud.held.visible or hud.hint.visible:
		return _fail("selected frame over bag: %s, %s, held=%s, note=%s" % [view.item_key, rim.border_color, hud.held.visible, hud.hint.visible])
	_move(Vector2(970, 25))
	await process_frame
	await process_frame
	if hud.held.visible or not await _capture("bag-selected-readout"):
		return _fail("held item stays off the status rail")
	_move(Vector2(980, 89))
	await process_frame
	await process_frame
	if not hud.held.visible or hud.held.get_rect().position.y < 84 or hud.held.get_rect().end.x > 1000 or not await _capture("bag-held"):
		return _fail("play strip mouse=%s, visible=%s, icon=%s, canvas=%s" % [view.tool_pointer, hud.held.visible, hud.held.get_rect(), view.size])
	_click(Vector2(520, 290))
	await process_frame
	await process_frame
	if run.active_items["mint|gold"] != 11 or mint.count.text != "11" or hud.bag_slots[0] != mint or model.mint_until <= model.now:
		return _fail("real use updates the same slot, preserves focus geometry and applies mint")
	_ready_items(model)
	await process_frame
	_press(KEY_2)
	var before := model.now + 12000.0
	model.cooldowns["peashooter"] = before
	_click(hud.cards.peashooter.get_global_rect().get_center())
	await process_frame
	if model.cooldowns["peashooter"] >= before or run.active_items.has("watering_can|purple") or not view.item_key.is_empty():
		return _fail("keyboard choice still lets watering can target a seed card")
	_ready_items(model)
	await process_frame
	_press(KEY_5)
	_click(hud.bag_slots[0].get_global_rect().get_center())
	await process_frame
	if run.active_items["mint|gold"] != 12 or run.active_items.has("copy_glove|gold"):
		return _fail("copy glove still targets another pocket directly")
	_ready_items(model)
	await process_frame
	_press(KEY_1)
	_click(Vector2(410, 300), MOUSE_BUTTON_RIGHT)
	if not view.item_key.is_empty(): return _fail("right click cancels without using an item")
	view.suspended = true
	await process_frame
	await process_frame
	if not hud.bag_slots[0].disabled or hud.held.visible or hud.hint.visible or not await _capture("bag-disabled"):
		return _fail("pause dims and locks occupied pockets and clears notes")
	print("PASS: two and six slots, independent keys and stacks, hover, press, selection, pointer safe zones, mint, seed target, glove and pause")
	quit()

func _ready_items(model: MintBattle) -> void:
	model.now = maxf(model.now, model.active_item_until)

func _move(point: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = point
	root.push_input(event, true)

func _button(point: Vector2, down: bool, mouse := MOUSE_BUTTON_LEFT) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = mouse
	event.position = point
	event.pressed = down
	root.push_input(event, true)

func _click(point: Vector2, mouse := MOUSE_BUTTON_LEFT) -> void:
	_button(point, true, mouse)
	_button(point, false, mouse)

func _press(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	root.push_input(event, true)

func _capture(name: String) -> bool:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().save_png(out.path_join(name + ".png")) == OK

func _fail(reason: String) -> void:
	printerr("FAIL: " + reason)
	quit(1)
