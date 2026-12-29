extends SceneTree

var folder: String

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	folder = args[0]
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800, 480) if args.has("small") else Vector2i(1200, 720)
	var seeds = load("res://scenes/seed_table.tscn").instantiate()
	root.add_child(seeds)
	await process_frame
	await process_frame
	var corn: Control = seeds.picked.corn_thrower
	_move(corn.get_global_rect().get_center())
	await create_timer(0.62).timeout
	if seeds.get_node("Detail/Name").text != "玉米投手" or not corn.tooltip_text.is_empty():
		return _fail("seed bench displays the information once, in its dossier")
	if not await _capture("seed-dossier"): return _fail("seed dossier")
	_move(seeds.slots[0].get_global_rect().get_center())
	await process_frame
	if not seeds.slot_hint.visible: return _fail("empty slot gives a hint above the tray")
	if not await _capture("seed-empty-hint"): return _fail("empty slot")
	_move(corn.get_global_rect().get_center())
	_click(corn.get_global_rect().get_center())
	if seeds.slot_hint.visible or seeds.choices != ["corn_thrower"]:
		return _fail("hover decoration never steals the selection or flight")
	root.remove_child(seeds)
	seeds.queue_free()

	var run := MintRun.new(MintCatalog.from_baseline(), 619)
	run.level = 10
	run.boss_order.assign(["gargantuar", "dancer", "writer"])
	run.passives = {"gatling_pea": "blue"}
	run.add_item("mint", "gold")
	var model := MintBattle.new(run)
	model.sun = 550
	model.waves.next_regular_ms = 45000.0
	model.next_sky = 45000.0
	var battle = load("res://scenes/battle.tscn").instantiate()
	battle.state = model
	root.add_child(battle)
	await process_frame
	await process_frame
	var hint: MintHoverNote = battle.hud.hint
	var pea: Control = battle.cards.peashooter
	_move(pea.get_global_rect().get_center())
	await create_timer(0.60).timeout
	if not _valid(hint, pea) or not hint.title.text.begins_with("豌豆射手") or hint.body.text != run.catalog.passives.gatling_pea.name:
		return _fail("seed hint shows cost and actual run variant below the seed tray")
	if not await _capture("battle-seed-hint"): return _fail("battle seed hint")
	_click(pea.get_global_rect().get_center())
	if battle.selected != "peashooter" or hint.visible: return _fail("selection closes the non-interactive note")
	var stage: Control = battle.hud.stage
	_move(stage.get_global_rect().get_center())
	await create_timer(0.60).timeout
	if not _valid(hint, stage) or hint.body.get_line_count() < 2:
		return _fail("long Boss hint wraps below the status rail, clear of the corner")
	if not await _capture("battle-boss-hint"): return _fail("battle boss hint")
	var mint: Control = battle.hud.bag_slots[0]
	_move(mint.get_global_rect().get_center())
	await create_timer(0.60).timeout
	if not _valid(hint, mint) or not hint.title.text.contains("薄荷") or hint.body.text != run.catalog.description(run.catalog.items.mint, "gold"):
		return _fail("the bottom rail opens its complete effect upwards")
	if not await _capture("battle-bag-hint"): return _fail("battle bag hint")
	battle.suspended = true
	await process_frame
	await process_frame
	if hint.visible: return _fail("pause clears the note")
	print("PASS: seed dossier, empty slot guidance, edge-safe live paper notes, selection and pause")
	quit()

func _valid(hint: MintHoverNote, anchor: Control) -> bool:
	var box := hint.get_global_rect()
	var safe := Rect2(Vector2.ZERO, hint.get_parent().size)
	return (hint.visible and hint.source == anchor and safe.encloses(box)
		and not box.intersects(anchor.get_global_rect()) and hint.body.get_rect().end.y <= hint.size.y
		and anchor.tooltip_text.is_empty())

func _move(pos: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = pos
	root.push_input(motion, true)

func _click(pos: Vector2) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = pos
	click.pressed = true
	root.push_input(click, true)
	var release := click.duplicate() as InputEventMouseButton
	release.pressed = false
	root.push_input(release, true)

func _capture(id: String) -> bool:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().save_png(folder.path_join(id + ".png")) == OK

func _fail(reason: String) -> void:
	printerr("FAIL: " + reason)
	quit(1)
