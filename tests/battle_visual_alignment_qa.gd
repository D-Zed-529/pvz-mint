extends SceneTree
## Front-column mine placement and live visual alignment in the shipped scene.
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func require(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", detail)

func _run() -> void:
	var profile := OS.get_environment("APPDATA").replace("\\", "/").simplify_path()
	var temp := OS.get_environment("TEMP").replace("\\", "/").simplify_path()
	if profile.get_base_dir() != temp or not profile.get_file().begins_with("Mint-MineAlign-"):
		printerr("Use isolated APPDATA.")
		quit(1)
		return
	if DisplayServer.get_name() != "headless":
		root.mode = Window.MODE_WINDOWED
		root.set_flag(Window.FLAG_NO_FOCUS, true)
		root.position = Vector2i(-16000, -16000)
		root.size = Vector2i(1200, 720)
	change_scene_to_file("res://scenes/title.tscn")
	await process_frame
	await process_frame
	current_scene.get_node("Stack/Play").pressed.emit()
	var game = current_scene
	game.get_node("Stage").get_child(0).get_node("Yard2").pressed.emit()
	game.get_node("Stage").get_child(0).get_node("NewCampaign").pressed.emit()
	game.get_node("Stage").get_child(0).get_node("Bottom/Fill").pressed.emit()
	game.get_node("Stage").get_child(0).get_node("Bottom/Start").pressed.emit()
	require(game.mode == "game", "real title to lawn")
	var world: MintBattle = game.battle
	var view = game.battle_view
	view.suspended = true
	world.next_sky = 100000.0
	world.waves.next_regular_ms = 100000.0
	for lane in range(4):
		var back_col := lane % 2
		world.add_plant("wallnut", Vector2i(back_col, lane))
		world.add_plant("sunflower", Vector2i(5, lane))
		var kind: String = ["miner", "miner", "worker_normal", "worker_conehead"][lane]
		var back: MintPlant = world.plants[Vector2i(back_col, lane)]
		var actor := world.add_zombie(lane, kind)
		actor.x = back.bounds.position.x - actor.width - 6.0
		actor.mining = "emerging"
		actor.mining_until = 720.0
	var empty := world.add_zombie(4, "worker_buckethead")
	empty.x = world.lawn.origin.x + 6.0 - floorf(empty.width * 0.5)
	empty.mining = "emerging"
	empty.mining_until = 720.0

	world.now = 575.0
	view.art.update_views(0.0)
	for lane in range(4):
		var back: MintPlant = world.plants[Vector2i(lane % 2, lane)]
		var z: MintZombie = world.zombies[lane]
		var data: Dictionary = view.art.peeks[z.get_instance_id()]
		var footprint_x: float = view.projection.point(Vector2(z.bounds(world.lawn).get_center().x, 0.0)).x
		var crop_x: float = view.projection.point(back.bounds.position).x
		require(is_equal_approx(data.dirt_anchor.x, footprint_x) and data.dirt_anchor.x < crop_x,
			"col %d %s emerges behind the actual tile, not the decorative mouth" % [lane % 2, z.id])
		if z.worker:
			require(is_zero_approx(data.rig.position.x + data.worker_gate.position.x), "rising rig anchored to body")
		else:
			require(is_zero_approx(data.miner_exit_inset), "rising miner anchored to body")
	var last: Dictionary = view.art.peeks[empty.get_instance_id()]
	require(is_equal_approx(last.dirt_anchor.x, 100.0), "preserve the old scenic entry on an empty lane")

	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var args := OS.get_cmdline_user_args()
		if not args.is_empty(): root.get_texture().get_image().save_png(args[0].path_join("mine-left-of-rear-plants.png"))

	var blocker := world.add_plant("wallnut", Vector2i(0, 1))
	var late: MintZombie = world.zombies[1]
	MintZombieActions.update(late, world, 0.0)
	require(late.mining == "emerging" and is_equal_approx(late.x + late.width + 6.0, blocker.bounds.position.x),
		"planting a new back wall while a miner rises updates the exit immediately")
	view.art.update_views(0.0)
	world.now = 721.0
	for lane in range(4):
		var z: MintZombie = world.zombies[lane]
		MintZombieActions.update(z, world, 0.0)
	view.art.update_views(0.0)
	for lane in range(4):
		var z: MintZombie = world.zombies[lane]
		var data: Dictionary = view.art.peeks[z.get_instance_id()]
		if z.worker: require(is_zero_approx(data.worker_mouth - data.worker_exit_x), "worker exits without snapping right")
		else: require(is_zero_approx(data.miner_inset), "miner exits without snapping right")
	if failures == 0: print("PASS: title entry, miners/workers in cols 0/1 visibly emerge to left; no snap and empty lane unchanged")
	quit(failures)

