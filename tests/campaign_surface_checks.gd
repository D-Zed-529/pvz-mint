extends SceneTree

var folder: String

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	folder = args[0]
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800, 480) if args.has("small") else Vector2i(1200, 720)
	var dir := OS.get_environment("TEMP").path_join("pvz-confirm-" + str(OS.get_process_id()))
	var storage := MintBackyards.new(dir,dir.path_join("backyards"))
	var saved_run := MintRun.new(MintCatalog.from_baseline(), 63)
	saved_run.level = 8
	saved_run.coins = 137
	if storage.write(1, MintCheckpoint.pack(MintBattle.new(saved_run))) != OK:
		return _fail("isolated fixture save")
	var damaged := FileAccess.open(storage.yard_path(3), FileAccess.WRITE)
	if damaged == null: return _fail("unreadable isolated slot")
	damaged.store_string("{}")
	damaged.close()
	var original := storage.read(1)
	var campaign = load("res://scenes/campaign.tscn").instantiate()
	campaign.storage = storage
	root.add_child(campaign)
	await create_timer(0.26).timeout
	var stage: Control = campaign.get_node("Stage")
	if _button(stage, "档位 2").disabled or _button(stage, "档位 3").disabled:
		return _fail("new battle can choose empty or unreadable slot")
	if not await _capture("slots-new"): return _fail("new slots")
	var empty: MintSaveCard = _button(stage, "档位 2")
	_move(empty.get_global_rect().get_center())
	await process_frame
	if not empty.is_hovered() or empty.finish.border_color.a == 0.0:
		return _fail("interactive slot has a visible hover")
	if not await _capture("slots-hover"): return _fail("hover slots")
	_mouse_button(empty.get_global_rect().get_center(), true)
	if not empty.held or empty.shell.modulate == Color.WHITE:
		return _fail("interactive slot has a distinct pressed state")
	if not await _capture("slots-pressed"): return _fail("pressed slot")
	_move(Vector2(20, 20))
	_mouse_button(Vector2(20, 20), false)
	if campaign.mode != "slots" or empty.held: return _fail("release outside the hitbox does not choose a slot")
	campaign._show_slots("continue")
	await create_timer(0.28).timeout
	if _button(stage, "档位 1").disabled or not _button(stage, "档位 2").disabled or not _button(stage, "档位 3").disabled:
		return _fail("only a valid slot can be continued")
	_click(_button(stage, "档位 2"))
	if campaign.modal != null or campaign.mode != "slots": return _fail("disabled slot ignores a real click")
	if not await _capture("slots-continue"): return _fail("continue slots")
	if args.has("slots-only"):
		print("PASS: new and continue slots, ready/empty/unreadable, hover, press and disabled states")
		quit()
		return
	campaign._show_slots("new")
	await create_timer(0.28).timeout
	var slot := _button(stage, "档位 1")
	_click(slot)
	await create_timer(0.21).timeout
	var plate: Control = campaign.modal.get_node("Confirmation")
	var cancel := _button(plate, "取消")
	if not cancel.has_focus() or _button(plate, "开始新战役").size.x >= plate.size.x * 0.5:
		return _fail("distinct short action buttons, safe initial keyboard focus")
	if not await _capture("overwrite-dialog"): return _fail("overwrite dialogue")
	_click(cancel)
	if campaign.modal != null or campaign.mode != "slots" or storage.read(1) != original:
		return _fail("cancel returns to the same slot without changing it")
	_click(slot)
	await create_timer(0.21).timeout
	_click(_button(campaign.modal, "开始新战役"))
	if campaign.mode != "seeds" or campaign.modal != null or storage.read(1) != original:
		return _fail("confirm starts setup without writing the slot")
	if campaign.dissolve.visible: return _fail("a just-dismissed confirmation never becomes transition art")
	await create_timer(0.32).timeout
	var seeds: Control = stage.get_child(0)
	_click(seeds.get_node("Bottom/Fill"))
	await create_timer(0.28).timeout
	if not await _capture("transition-source"): return _fail("complete outgoing seed bench")
	var glass: TextureRect = campaign.dissolve
	_click(seeds.get_node("Bottom/Start"))
	if campaign.mode != "game" or not glass.visible or glass.texture == null or glass.mouse_filter != Control.MOUSE_FILTER_IGNORE:
		return _fail("new gameplay appears immediately under a non-interactive outgoing frame")
	if not await _capture("transition-game-early"): return _fail("first transition frame")
	await create_timer(0.08).timeout
	var reveal: float = glass.material.get_shader_parameter("reveal")
	if not glass.visible or reveal >= 0.93 or reveal <= 0.08:
		return _fail("outgoing page is in its actual reveal")
	if not await _capture("transition-game-mid"): return _fail("middle transition frame")
	await create_timer(0.22).timeout
	if glass.visible or glass.texture != null or campaign.battle.now <= 0.0:
		return _fail("dissolve clears its image and never delays the battle")
	if not await _capture("transition-game-done"): return _fail("finished transition")
	campaign._pause()
	await create_timer(0.32).timeout
	_click(_button(campaign.modal, "不保存，返回标题"))
	await create_timer(0.21).timeout
	if not await _capture("quit-dialog"): return _fail("shared quit dialogue")
	_click(_button(campaign.modal, "取消"))
	if campaign.mode != "game" or campaign.modal != null or campaign.battle_view.suspended or storage.read(1) != original:
		return _fail("shared confirmation still returns and resumes without saving")
	await _capture("transition-reward-source")
	campaign.battle.sun = 0
	campaign.battle.waves.finished = true
	for frame: int in 20:
		if campaign.mode == "reward": break
		await process_frame
	if campaign.mode != "reward" or not glass.visible:
		return _fail("natural win opens the reward while preserving the outgoing frame")
	if not await _capture("transition-reward-early"): return _fail("first reward transition frame")
	await create_timer(0.09).timeout
	if not await _capture("transition-reward-mid"): return _fail("middle reward frame")
	await create_timer(0.32).timeout
	if glass.visible or not await _capture("transition-reward-done"): return _fail("settled reward page")
	await preload("res://tests/scene_cleanup.gd").finish(self,campaign)
	print("PASS: mixed new/continue slots, both confirmations, existing save preserved, seed/battle/reward reveals")
	quit()

func _button(parent: Node, caption: String) -> Button:
	for child: Button in parent.find_children("*", "Button", true, false):
		if child.text.begins_with(caption): return child
	return null

func _click(button: Button) -> void:
	var point := button.get_global_rect().get_center()
	_mouse_button(point, true)
	_mouse_button(point, false)

func _mouse_button(point: Vector2, is_down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = point
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = is_down
	root.push_input(event, true)

func _move(point: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = point
	root.push_input(event, true)

func _capture(id: String) -> bool:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().save_png(folder.path_join(id + ".png")) == OK

func _fail(reason: String) -> void:
	printerr("FAIL: " + reason)
	quit(1)
