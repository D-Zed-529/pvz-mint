extends SceneTree

var camp
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ", message)

func press_simulate() -> void:
	for button: Button in camp.panel.find_children("*", "Button", true, false):
		if button.text != "逐帧加速模拟 10 秒": continue
		for down in [true, false]:
			var event := InputEventMouseButton.new()
			event.position = button.get_global_rect().get_center()
			event.button_index = MOUSE_BUTTON_LEFT
			event.pressed = down
			root.push_input(event, true)
		return
	check(false, "missing simulation button")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var base := args[0].replace("\\", "/").simplify_path() if not args.is_empty() else ""
	if base.is_empty() or not OS.get_user_data_dir().replace("\\", "/").simplify_path().begins_with(base + "/"):
		printerr("Run with isolated APPDATA and pass its directory after --")
		quit(2)
		return
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800, 480)
	camp = load("res://scenes/campaign.tscn").instantiate()
	root.add_child(camp)
	current_scene = camp
	var catalog := MintCatalog.from_baseline()
	camp._start_campaign(catalog.tuning.DEFAULT_PLANT_LOADOUT)
	for i in 5: await process_frame
	camp._developer()
	for i in 4: await process_frame
	var world: MintBattle = camp.battle
	world.waves.next_regular_ms = 14000
	var walker := world.add_zombie(0, "normal", false)
	walker.x = 960
	var nut := world.add_plant("wallnut", Vector2i(4, 2))
	var eater := world.add_zombie(2, "normal", false)
	eater.x = nut.bounds.end.x - 1
	world.add_plant("peashooter", Vector2i(1, 3))
	world.add_zombie(3, "normal", false).x = 880
	var reference: MintBattle = MintCheckpoint.restore(catalog, MintCheckpoint.pack(world)).battle
	var hz := Engine.physics_ticks_per_second
	for i in 2:
		var before := world.now
		var start := Time.get_ticks_msec()
		press_simulate()
		var elapsed := Time.get_ticks_msec() - start
		for tick in range(hz * 10): reference.advance(1.0 / hz)
		for frame in 3: await process_frame
		print("click=", i + 1, " elapsed_ms=", elapsed, " simulated_ms=", world.now - before,
			" distance=", 960 - walker.x, " bites=", nut.bite_hits, " enemies=", world.zombies.size())
		check(camp.developer_menu_visible and camp.battle_view.suspended, "menu stays paused between clicks")
		check(absf(world.now - before - 10000.0) < 0.001, "exact ten second interval")
		check(is_equal_approx(walker.x, reference.zombies[0].x) and walker.x < 800, "walking")
		check(nut.bite_hits > 1 and nut.bite_hits == reference.plants[nut.cell].bite_hits, "bite cycles")
		check(world.zombies.size() == reference.zombies.size() and world.projectiles.size() == reference.projectiles.size(), "shots and spawns")
		if i == 0 and DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(base.path_join("simulate.png"))
	camp._close_overlay()
	for win in [true, false]:
		camp._new_battle(false)
		camp._developer()
		for i in 4: await process_frame
		world = camp.battle
		var outcomes := []
		world.battle_finished.connect(func(won: bool) -> void: outcomes.append(won))
		if win:
			world.sun = int(world.t.SUN_TO_COIN_RATE)
			world.waves.finished = true
		else:
			world.add_zombie(0, "normal", false).x = world.lawn.origin.x
		var before := world.now
		press_simulate()
		check(outcomes == [win] and camp.modal == null, "single outcome and closed menu")
		check(is_equal_approx(world.now - before, 1000.0 / hz), "stop on deciding tick")
		if win:
			for i in 120:
				if camp.mode == "reward": break
				await process_frame
			check(camp.mode == "reward", "settlement reaches reward")
		else:
			check(camp.battle_view.breach_scene != null, "breach plays")
	print("developer simulation failures=", failures)
	quit(1 if failures else 0)
