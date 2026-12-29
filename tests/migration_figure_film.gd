extends SceneTree
const Rules := preload("res://scripts/battle/elite_rules.gd")
func _initialize() -> void:
	root.mode = Window.MODE_WINDOWED
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	root.position = Vector2i(-16000, -16000)
	root.size = Vector2i(1000,600)
	call_deferred("_run")
func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var folder := args[0]
	root.position = Vector2i(-16000,-16000)
	var run := MintRun.new(MintCatalog.from_baseline(), 71)
	run.level = 15
	var world := MintBattle.new(run, Rules.MIGRATION)
	world.waves.next_regular_ms = 90000
	world.next_sky = 90000
	world.add_plant("peashooter", Vector2i(1,0))
	world.add_plant("sunflower", Vector2i(1,2))
	world.add_plant("wallnut",Vector2i(3,3))
	var actor := world.add_zombie(0,"normal",false)
	actor.x = 640
	var other := world.add_zombie(4,"buckethead",false)
	other.x = 730
	var view = load("res://scenes/battle.tscn").instantiate()
	view.state = world
	view.suspended = true
	root.add_child(view)
	await process_frame
	await process_frame
	var old_y := actor.bounds(world.lawn).end.y
	var last_visual_y := -INF
	for frame in 144:
		if frame == 18:
			world.hit(actor, actor.max_life / 3.0, "pea")
			world.hit(other, other.max_life / 3.0, "pea")
		world.advance(1.0/60.0)
		view.art.update_views(1.0/60.0)
		await process_frame
		var node: Node2D = view.art.peeks[actor.get_instance_id()].node
		if frame > 18 and frame < 98 and node.position.y+0.01 < last_visual_y:
			printerr("FAIL: visual migration traveled backward")
			quit(1)
			return
		last_visual_y = node.position.y
		if frame % 6 == 0:
			await RenderingServer.frame_post_draw
			var status := root.get_texture().get_image().save_png(folder.path_join("frame-%03d.png" % frame))
			if status != OK: 
				printerr("FAIL: frame save ", status)
				quit(1)
				return
	if actor.row != 1 or other.row != 3 or actor.bounds(world.lawn).end.y <= old_y:
		printerr("FAIL: end lane mismatch")
		quit(1)
		return
	print("PASS: rendered 24 actual battle frames with ordinary and buckethead opposite directions")
	quit()