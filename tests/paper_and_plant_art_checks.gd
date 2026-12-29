extends SceneTree

var folder: String

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	folder = args[0]
	var before := args.has("before")
	var paper_only := args.has("paper-only")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800, 480) if args.has("small") else Vector2i(1200, 720)
	var catalog := MintCatalog.from_baseline()
	var run := MintRun.new(catalog, 127)
	var world := MintBattle.new(run)
	world.waves.next_regular_ms = 60000.0
	world.next_sky = 60000.0
	var board = load("res://scenes/battle.tscn").instantiate()
	board.state = world
	root.add_child(board)
	var reader := world.add_zombie(2, "newspaper", false)
	reader.x = 499.0
	if args.has("crowd"):
		var second := world.add_zombie(2, "newspaper", false)
		second.x = 552.0
	var advance := reader.speed
	var bite := reader.bite_interval
	await create_timer(0.37).timeout
	if not await _capture("reading"): return _fail("reading screenshot")
	var at := reader.x
	world.hit(reader, reader.max_life * (1.0 - float(world.t.NEWSPAPER_BREAK_HEALTH_RATIO) * 0.68), "pea")
	if paper_only:
		await create_timer(0.03).timeout
		if not await _capture("tear"): return _fail("early tear screenshot")
		await create_timer(0.05).timeout
	else: await create_timer(0.10).timeout
	if reader.portrait() != "newspaper_surprised" or not is_equal_approx(reader.x, at):
		return _fail("paper loss retains original surprise and stop")
	if not before:
		if board.art.paper_debris.size() != 1 or board.art.paper_debris[0].get_child_count() != 4:
			return _fail("one hit creates four fragments")
		var piece: Sprite2D = board.art.paper_debris[0].get_child(0)
		# Sample the flight from the actual release, after the render sync.
		var released: float = board.art.paper_debris[0].born
		while world.now - released < 100.0: await RenderingServer.frame_post_draw
		if args.has("forward-tear") and (piece.position.x * reader.direction() < 18.0 or board.art.paper_debris[0].get_child(1).position.y < piece.position.y):
			return _fail("the leading scrap moves forward while the lower scrap stays below the face")
		var flying := piece.position
		board.suspended = true
		await create_timer(0.12).timeout
		if piece.position != flying: return _fail("paper freezes with battle")
		board.suspended = false
	if not await _capture("burst"): return _fail("paper burst screenshot")
	await create_timer(0.24).timeout
	if not await _capture("flutter"): return _fail("paper flutter screenshot")
	await create_timer(0.29).timeout
	if not await _capture("settle"): return _fail("paper settling screenshot")
	await create_timer(0.55).timeout
	if not reader.upgraded or not is_equal_approx(reader.speed, advance * float(world.t.NEWSPAPER_RAGE_MULTIPLIER)) or reader.bite_interval != floorf(bite / float(world.t.NEWSPAPER_RAGE_MULTIPLIER)):
		return _fail("old pace and bite after paper breaks")
	if not before and not board.art.paper_debris.is_empty(): return _fail("paper debris is temporary")
	if paper_only:
		print("PASS: real tear, frozen fragments during pause, original rage and clean expiry")
		quit()
		return
	root.remove_child(board)
	board.queue_free()

	var lib := root.get_node("Library")
	for mode: String in ["split", "double", "calm"]:
		run = MintRun.new(catalog, 127)
		var effect := "split_pea" if mode == "split" else ("double_pea" if mode == "double" else "calm_jalapeno")
		run.passives = {effect: "blue"}
		world = MintBattle.new(run)
		world.waves.next_regular_ms = 60000.0
		world.next_sky = 60000.0
		board = load("res://scenes/battle.tscn").instantiate()
		board.state = world
		root.add_child(board)
		board.set_physics_process(false)
		var id := "jalapeno" if mode == "calm" else "peashooter"
		var key := "%s_%s" % [id, mode]
		var plant := world.add_plant(id, Vector2i(3, 2))
		if mode != "calm": world.advance(0.30)
		await process_frame
		await process_frame
		board._select(id)
		var card: Texture2D = board.cards[id].figure.texture
		if card != lib.plant_art(key): return _fail("resolved appearance key " + key)
		if not before and board.preview.texture != card: return _fail("same card and preview " + key)
		if not before and board.art.peeks[plant.get_instance_id()].sprite.texture != card:
			return _fail("same card and battle plant " + key)
		if mode == "calm":
			var front := world.add_zombie(2, "normal", false)
			front.x = 750.0
			var hp := front.life
			MintPlantActions.update(plant, world, 0.016)
			if front.life != hp or front.freeze_until != world.now + 1000.0 * float(run.passive_value(effect)):
				return _fail("calm pepper freezes without damage")
		board._cancel()
		if not await _capture(mode): return _fail("capture " + mode)
		root.remove_child(board)
		board.queue_free()
		await process_frame
	print("PASS: newspaper animation, surprise and rage, and plant look checks")
	quit()

func _capture(stem: String) -> bool:
	await RenderingServer.frame_post_draw
	var status := root.get_texture().get_image().save_png(folder.path_join(stem + ".png"))
	await process_frame
	return status == OK

func _fail(reason: String) -> void:
	printerr("FAIL: " + reason)
	quit(1)
