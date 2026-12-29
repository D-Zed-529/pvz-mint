extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var run := MintRun.new(MintCatalog.from_baseline(), 51)
	run.passives = {"explosive_wallnut": "gold", "tall_wallnut": "gold", "thorn_nut": "gold"}
	var world := MintBattle.new(run)
	world.waves.next_regular_ms = 45000.0
	world.next_sky = 45000.0
	var view = load("res://scenes/battle.tscn").instantiate()
	view.state = world
	view.paused = true
	root.add_child(view)
	var cell := Vector2i(4,2)
	var nut := world.add_plant("wallnut", cell)
	view.art.update_views(0.016)
	if not view.art.peeks.has(nut.get_instance_id()):
		return _fail("real plant visual missing")
	nut.destroy_by_enemy(world.now)
	world.advance(0.001)
	var strikes = view.art.plant_strikes
	if strikes.active.size() != 1 or not strikes.active[0].nut or strikes.active[0].tiles.size() != 1:
		return _fail("real battle UI did not receive the single-tile nut effect")
	for i in 15:
		world.advance(0.016)
		view.art.update_views(0.016)
		await process_frame
	if strikes.active.size() != 1:
		return _fail("effect ended prematurely")
	for i in 20:
		world.advance(0.016)
		view.art.update_views(0.016)
		await process_frame
	if not strikes.active.is_empty():
		return _fail("effect failed to expire")
	var icon := Image.new()
	var err := icon.load_svg_from_string(FileAccess.get_file_as_string("res://assets/ui/passive_badges/explosive_wallnut.svg"))
	if err != OK or icon.get_width() != 256 or icon.get_height() != 256 or icon.get_used_rect().size.x < 180:
		return _fail("bad SVG import source")
	print("PASS explosive wallnut battle scene visual route, lifecycle, source SVG")
	view.queue_free()
	await process_frame
	quit()

func _fail(message: String) -> void:
	printerr("FAIL: ", message)
	quit(1)