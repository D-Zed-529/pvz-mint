extends SceneTree

func _initialize() -> void:
	root.hide()
	call_deferred("_run")

func _run() -> void:
	root.hide()
	var panel := SubViewport.new()
	panel.size = Vector2i(1000,600)
	panel.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(panel)
	var run := MintRun.new(MintCatalog.from_baseline(),51)
	run.passives = {"sunflower_seed_barrage":"gold"}
	var world := MintBattle.new(run)
	world.waves.next_regular_ms = 45000.0
	world.next_sky = 45000.0
	world.events = null
	var view = load("res://scenes/battle.tscn").instantiate()
	view.state = world
	view.paused = true
	panel.add_child(view)
	world.add_plant("peashooter",Vector2i(1,1))
	world.add_plant("sunflower",Vector2i(1,2))
	for row in [1,2]:
		var zombie := world.add_zombie(row,"normal",false)
		zombie.x = world.lawn.cell_rect(Vector2i(7,row)).get_center().x - zombie.width * 0.5
		zombie.speed = 0
	for frame in 58:
		world.advance(1.0/60.0)
		view.art.update_views(1.0/60.0)
	await process_frame
	RenderingServer.force_draw(false)
	var img := panel.get_texture().get_image()
	if img == null or img.is_empty() or img.get_width() != 1000:
		printerr("FAIL: no offscreen battle frame")
		quit(1)
		return
	var route := OS.get_cmdline_user_args()[0]
	var status := img.save_png(route)
	print("capture: ",status," seed count: ",world.projectiles.filter(func(p:MintProjectile)->bool:return p.type=="sunflower_seed").size())
	quit(0 if status == OK else 1)
