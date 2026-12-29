extends SceneTree
## Native renderer; the only use of this preset is verifying the in-engine art.
func _initialize() -> void:
	call_deferred("_run")

func _cap(folder: String, name: String, rect := Rect2i()) -> void:
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	if rect.has_area(): frame = frame.get_region(rect)
	if frame.save_png(folder.path_join(name)) != OK:
		printerr("Failed capture ", name)
		quit(1)

func _run() -> void:
	var folder := OS.get_cmdline_user_args()[0]
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1200,720)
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
	var melon := world.add_plant("watermelon", Vector2i(2, 2))
	var corn := world.add_plant("corn_thrower", Vector2i(3, 2))
	melon.born = -1000.0
	corn.born = -1000.0
	view.art.update_views(1.0 / 60.0)
	await _cap(folder, "corn-and-melon-1200.png")
	await _cap(folder, "motion-00.png", Rect2i(234, 221, 546, 234))
	var z := world.add_zombie(2, "normal", false)
	z.x = 587.0
	z.life = 75.0
	z.speed = 0.0
	var seen_hidden := false
	var seen_release := false
	var fixed := true
	var pose_seen := {}
	var leaf: Vector2 = view.art.peeks[melon.get_instance_id()].sprite.position
	for i in range(1,69):
		world.advance(1.0 / 60.0)
		view.art.update_views(1.0 / 60.0)
		var plant_view: Dictionary = view.art.peeks[melon.get_instance_id()]
		fixed = fixed and (leaf == plant_view.sprite.position)
		var atlas: AtlasTexture = plant_view.sprite.texture
		pose_seen[atlas.region.position] = true
		for p: MintProjectile in world.projectiles:
			if p.type != "watermelon": continue
			var proj: Dictionary = view.art.peeks[p.get_instance_id()]
			if p.elapsed < 0.060: seen_hidden = seen_hidden or not proj.sprite.visible
			if 0.087 <= p.elapsed and p.elapsed < 0.16: seen_release = seen_release or proj.sprite.visible
		if i == 9: await _cap(folder, "melon-release-1200.png")
		if i == 21: await _cap(folder, "melon-flight-1200.png")
		if i == 63: await _cap(folder, "melon-impact-1200.png")
		if i % 2 == 0: await _cap(folder, "motion-%02d.png" % (i / 2), Rect2i(234, 221, 546, 234))
	melon.last_shot = -10000.0
	corn.last_shot = -10000.0
	root.size = Vector2i(800,480)
	await process_frame
	await process_frame
	view.art.update_views(1.0 / 60.0)
	await _cap(folder, "corn-and-melon-800.png")
	view.queue_free()
	await process_frame
	root.size = Vector2i(1200,720)
	var seed_table = load("res://scenes/seed_table.tscn").instantiate()
	root.add_child(seed_table)
	await process_frame
	await process_frame
	seed_table._detail(seed_table.picked.watermelon)
	await _cap(folder, "melon-card-1200.png")
	print("Native root fixed=",fixed,", shoot-ahead hidden=",seen_hidden,", snap visible=",seen_release,", unique poses=",pose_seen.size())
	if not fixed or not seen_hidden or not seen_release or pose_seen.size() < 17:
		quit(1)
		return
	print("PASS: painted watermelon stable footing, one fruit release; captures at 1200x720 and 800x480")
	await preload("res://tests/scene_cleanup.gd").finish(self, seed_table)
	quit(0)

