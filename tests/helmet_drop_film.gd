extends SceneTree

var folder: String

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	folder = args[0]
	var compact := args.has("small")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800, 480) if compact else Vector2i(1200, 720)
	var run := MintRun.new(MintCatalog.from_baseline(), 47)
	var world := MintBattle.new(run)
	world.next_sky = 45000.0
	world.waves.next_regular_ms = 45000.0
	var row := 0 if compact else 1
	var actors: Array[MintZombie] = []
	for key: String in ["conehead", "buckethead"]:
		var protector := world.add_plant("wallnut", Vector2i(4, row + actors.size()))
		var z := world.add_zombie(row + actors.size(), key, false)
		z.x = protector.bounds.end.x + 20.0
		actors.append(z)
	var worker := world.add_zombie(4, "worker_conehead", false)
	worker.x = world.lawn.origin.x + 35.0
	var view = load("res://scenes/battle.tscn").instantiate()
	view.state = world
	root.add_child(view)
	var art = view.art
	if not await _until(func() -> bool: return actors[0].attacking and actors[1].attacking and worker.mining == "surface"):
		return _fail("real contact and worker surfaced")
	await create_timer(0.23).timeout
	if not await _capture("gear-whole"): return _fail("whole fitted armor")
	world.hit(actors[0], actors[0].max_life * 0.35, "pea")
	world.hit(actors[1], actors[1].max_life * 0.60, "pea")
	world.hit(worker, worker.max_life * 0.36, "pea")
	if not await _until(func() -> bool: return art.helmet_falls.size() == 3):
		return _fail("one first-stage fragment per actual damage threshold")
	await create_timer(0.12).timeout
	if not await _capture("gear-chip-flight"): return _fail("color and location of chips")
	var pieces: Array = art.helmet_falls.duplicate()
	for fragment: MintHelmetFall in pieces:
		if not fragment.chipped or not fragment.piece.texture is ImageTexture or fragment.art_width > 16.0:
			return _fail("chipped protection sheds a bead-shaped piece, not a duplicate full hat")
		if signf(fragment.landing.x - fragment.source.x) != fragment.away:
			return _fail("all fragments travel away from the front of the respective actor")
	var forward_count := pieces.filter(func(fragment: MintHelmetFall) -> bool: return fragment.away < 0.0).size()
	if forward_count != 1 or worker.direction() != 1:
		return _fail("right-walking worker throws armor behind to the left")
	var before_pause := world.now
	var where: Vector2 = pieces[0].piece.position
	view.paused = true
	await create_timer(0.15).timeout
	if world.now != before_pause or pieces[0].piece.position != where: return _fail("armor does not move on pause")
	view.paused = false
	await create_timer(0.25).timeout
	if not await _capture("gear-chip-ground"): return _fail("fragment landing")
	for fragment: MintHelmetFall in pieces:
		if fragment.z_index != 7 or fragment.shadow.modulate.a < 0.6:
			return _fail("resting gear has a visible ground shadow behind the figures")
	if not await _until(func() -> bool: return art.helmet_falls.is_empty()): return _fail("small fragments clean up")
	for z: MintZombie in [actors[0], actors[1], worker]: world.hit(z, z.life - z.max_life * 0.15, "pea")
	if not await _until(func() -> bool: return art.helmet_falls.size() == 3): return _fail("remaining helmets fall once")
	var worker_rig: MintWalkerVisual = art.peeks[worker.get_instance_id()].rig
	var paint := worker_rig.street.family
	if args.has("settle"):
		if paint == null or paint.cap.visible or not paint.upper.is_visible_in_tree() or not await _capture("worker-plant-step"):
			return _fail("the now-bare worker keeps the same body while the helmet falls")
	for item: MintHelmetFall in art.helmet_falls:
		var tex := item.piece.texture as AtlasTexture
		if item.chipped or tex == null or tex.atlas.resource_path.get_file() != "loose_crowns.png":
			return _fail("cleared protection drops the existing damaged hat")
	await create_timer(0.14).timeout
	if not await _capture("gear-hat-flight"): return _fail("remaining helmet flight")
	await create_timer(0.38).timeout
	if args.has("settle") and worker_rig.street.family != paint:
		return _fail("one running body before and after shedding")
	if not await _capture("gear-hat-ground"): return _fail("both hats on the lawn")
	if actors.any(func(z: MintZombie) -> bool: return z.portrait() != "zombie" or z.life <= 0.0):
		return _fail("armor thresholds leave the original living walkers")
	if art.peeks[worker.get_instance_id()].rig.active_item != "pickaxe":
		return _fail("worker keeps the pickaxe")
	if not await _until(func() -> bool: return art.helmet_falls.is_empty()): return _fail("all debris clears")
	print("PASS: actual thresholds, discrete chips and damaged hats, reverse worker, grounded shadows, pause and cleanup")
	quit()

func _until(predicate: Callable) -> bool:
	for i in 420:
		if predicate.call(): return true
		await process_frame
	return false

func _capture(name: String) -> bool:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().save_png(folder.path_join(name + ".png")) == OK

func _fail(reason: String) -> void:
	printerr("FAIL: " + reason)
	quit(1)
