extends SceneTree
## Native GPU motion proof; only isolated save paths and supplied temp outputs.
func _initialize() -> void:
	call_deferred("_run")

func _capture(folder: String, name: String, area := Rect2i()) -> void:
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	if area.has_area(): frame = frame.get_region(area)
	if frame.save_png(folder.path_join(name)) != OK:
		printerr("Output capture failed: ", name)
		quit(1)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var output := args[0]
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1200, 720)
	var run := MintRun.new(MintCatalog.from_baseline(), 7349)
	run.plant_loadout[0] = "watermelon"
	var world := MintBattle.new(run)
	world.waves.next_regular_ms = 25000.0
	world.next_sky = 25000.0
	var view = load("res://scenes/battle.tscn").instantiate()
	view.state = world
	root.add_child(view)
	view.suspended = true
	await process_frame
	world.add_plant("watermelon", Vector2i(2, 2))
	view.art.update_views(1.0 / 60.0)
	await _capture(output, "melon-ready.png")
	await _capture(output, "motion-00.png", Rect2i(221, 207, 490, 271))
	var zombie := world.add_zombie(2, "normal", false)
	zombie.x = 568.0
	zombie.life = 75.0
	zombie.speed = 0.0
	for i in range(1,30):
		world.advance(1.0 / 60.0)
		world.advance(1.0 / 60.0)
		view.art.update_views(1.0 / 30.0)
		if i == 1: await _capture(output, "melon-release.png")
		if i == 12: await _capture(output, "melon-flight.png")
		if i == 26: await _capture(output, "melon-impact.png")
		await _capture(output, "motion-%02d.png" % i, Rect2i(221, 207, 490, 271))
	view.queue_free()
	await process_frame
	var seed_table = load("res://scenes/seed_table.tscn").instantiate()
	root.add_child(seed_table)
	seed_table._detail(seed_table.picked.watermelon)
	await _capture(output, "melon-card.png")
	print("PASS: native renderer completed the 29-frame articulated catapult release and seed card")
	quit(0)

