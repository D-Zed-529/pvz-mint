extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var folder := args[0]
	var before := args.has("before")
	var small := args.has("small")
	var clippings := args.has("clippings")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800, 480) if small else Vector2i(1200, 720)
	var run := MintRun.new(MintCatalog.from_baseline(), 42)
	run.passives = {"lawn_driver": "white"}
	var world := MintBattle.new(run)
	world.waves.next_regular_ms = 30000.0
	world.next_sky = 30000.0
	var view = load("res://scenes/battle.tscn").instantiate()
	view.state = world
	root.add_child(view)
	await create_timer(0.25).timeout
	var data := world.mowers[0]
	var sprite: Sprite2D = view.art.track_views[0]
	var shadow: Sprite2D = view.art.track_shadows[0]
	if not sprite.visible or not shadow.visible or sprite.material != null or not await _capture(folder, "mower-parked"):
		return _fail("parked mower still uses the untouched artwork and contact shadow")
	if clippings and not view.art.mower_trails.is_empty(): return _fail("parked machines never scatter grass")
	var lane: int = data.row
	var victim := world.add_zombie(lane, "normal", false)
	victim.x = world.lawn.origin.x + 7
	var survivor := world.add_zombie((lane + 1) % 5, "conehead", false)
	survivor.x = world.lawn.origin.x + 520
	var start: float = data.x
	while data.x < start + 150.0:
		if world.now > 2300.0: return _fail("mower did not activate")
		await process_frame
	if not data.used or not data.active or victim.life > 0.0 or survivor.life <= 0.0 or not shadow.visible:
		return _fail("mower advances and clears only its own lane")
	if clippings and (view.art.mower_trails.size() != 1 or view.art.mower_clippings.z_index >= sprite.z_index):
		return _fail("only the actual rolling mower leaves clippings, behind its body")
	if not await _capture(folder, "mower-sweep-a"): return _fail("first wheel frame")
	var material := sprite.material as ShaderMaterial
	if not before and material == null: return _fail("only the active mower has the rolling wheel surface")
	var angle := 0.0 if before else float(material.get_shader_parameter("wheel_angle"))
	var pause_at: float = data.x
	var trail_mark: Vector3 = view.art.mower_trails[0] if clippings else Vector3.ZERO
	view.paused = true
	await create_timer(0.13).timeout
	if data.x != pause_at or (not before and material.get_shader_parameter("wheel_angle") != angle):
		return _fail("pausing freezes both position and wheel angle")
	if clippings and view.art.mower_trails[0] != trail_mark:
		return _fail("the grass wake freezes at the same position as the wheels")
	view.paused = false
	while data.x < pause_at + 77.0: await process_frame
	if not before and material.get_shader_parameter("wheel_angle") <= angle:
		return _fail("the wheel rotates with distance travelled")
	if not await _capture(folder, "mower-sweep-b"): return _fail("second wheel frame")
	while data.active: await process_frame
	await process_frame
	if sprite.visible or shadow.visible: return _fail("both mower and shadow leave the field")
	if clippings and not view.art.mower_trails.is_empty(): return _fail("the wake clears when the mower leaves")
	if not await _capture(folder, "mower-exited"): return _fail("exit frame")
	print("PASS: actual mower triggers, rolls, freezes on pause and exits; adjacent lane survives")
	quit()

func _capture(folder: String, name: String) -> bool:
	await RenderingServer.frame_post_draw
	var saved := root.get_texture().get_image().save_png(folder.path_join(name + ".png"))
	await process_frame
	return saved == OK

func _fail(reason: String) -> void:
	printerr("FAIL: " + reason)
	quit(1)
