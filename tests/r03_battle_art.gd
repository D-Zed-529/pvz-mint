extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var folder := args[0]
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800, 480) if args.has("small") else Vector2i(1200, 720)
	var run := MintRun.new(MintCatalog.from_baseline(), 47)
	run.passives = {"lawn_driver": "white"}
	var world := MintBattle.new(run)
	world.waves.next_regular_ms = 30000
	world.next_sky = 30000
	var view = load("res://scenes/battle.tscn").instantiate()
	view.state = world
	root.add_child(view)
	var mower := world.mowers[0]
	var reader := world.add_zombie((int(mower.row) + 2) % 5, "newspaper", false)
	reader.x = 707.0
	var speed := reader.speed
	var bite := reader.bite_interval
	await create_timer(0.8).timeout
	var walker: MintWalkerVisual = view.art.peeks[reader.get_instance_id()].rig
	var seen := {}
	var anchored := false
	var earlier_texture: Texture2D
	var earlier_position := 0.0
	for sample in 78:
		seen[walker.figure.texture] = true
		if earlier_texture == walker.figure.texture and absf(earlier_position - walker.global_position.x) < 0.02:
			anchored = true
		earlier_texture = walker.figure.texture
		earlier_position = walker.global_position.x
		await process_frame
	if seen.size() != 3:
		return _fail("walking newspaper should advance through three distinct strides")
	if args.has("contact") and not anchored: return _fail("the planted boot holds through a moving half-step")
	if not _fitted(walker, "newspaper") or not await _capture(folder, "newspaper-reading"):
		return _fail("painted newspaper reading pose")
	var break_x := reader.x
	var limit: float = world.t.NEWSPAPER_BREAK_HEALTH_RATIO
	world.hit(reader, reader.max_life * (1.0 - limit * 0.68), "pea")
	await create_timer(0.14).timeout
	if reader.portrait() != "newspaper_surprised" or not is_equal_approx(reader.x, break_x) or not _fitted(walker, "newspaper_surprised"):
		return _fail("paper loss should reveal the dedicated stationary surprise pose")
	if not await _capture(folder, "newspaper-surprised"):
		return _fail("save surprise screenshot")
	await create_timer(float(world.t.NEWSPAPER_SURPRISE_TIME) / 1000.0).timeout
	var rage: float = world.t.NEWSPAPER_RAGE_MULTIPLIER
	if not reader.upgraded or not _fitted(walker, "newspaper_angry") or not is_equal_approx(reader.speed, speed * rage) or reader.bite_interval != floorf(bite / rage):
		return _fail("rage art, speed, or bite cadence drift")
	if not await _capture(folder, "newspaper-rage"):
		return _fail("save rage screenshot")
	if args.has("contact"):
		var rage_frames := {}
		for sample in 36:
			rage_frames[walker.figure.texture] = true
			await process_frame
		if rage_frames.size() != 3: return _fail("the rage gait still shows three strides")
	var mower_sprite: Sprite2D = view.art.track_views[0]
	var mower_shadow: Sprite2D = view.art.track_shadows[0]
	if not mower_sprite.visible or not mower_shadow.visible or mower_sprite.position.x - mower_sprite.texture.get_width() * mower_sprite.scale.x / 2.0 < 0.0 or not await _capture(folder, "mower-idle"):
		return _fail("parked mower and contact shadow")
	var victim := world.add_zombie(mower.row, "normal", false)
	victim.x = world.lawn.origin.x + 7
	var source_x: float = mower.x
	await create_timer(0.22).timeout
	if not mower.used or not mower.active or mower.x <= source_x or victim.life > 0.0 or reader.life <= 0.0 or not mower_shadow.visible:
		return _fail("mower should move and clear only its lane")
	if not await _capture(folder, "mower-crossing"):
		return _fail("save moving mower screenshot")
	await create_timer(float(world.t.MOWER_CROSS_TIME)).timeout
	if mower.active or mower_sprite.visible or mower_shadow.visible:
		return _fail("spent mower and shadow should leave the field")
	print("PASS: newspaper read / drop / rage; lawn mower idle / sweep / exit")
	quit()

func _fitted(walker: MintWalkerVisual, key: String) -> bool:
	return not walker.hand_item.visible and MintFittedWalkerArt.frames(key).any(
		func(pose: Dictionary) -> bool: return pose.texture == walker.figure.texture)

func _capture(folder: String, tag: String) -> bool:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().save_png(folder.path_join(tag + ".png")) == OK

func _fail(reason: String) -> void:
	printerr("FAIL: " + reason)
	quit(1)
