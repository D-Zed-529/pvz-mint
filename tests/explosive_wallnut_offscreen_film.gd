extends SceneTree

var folder: String
var panel: SubViewport

func _initialize() -> void:
	root.hide()
	call_deferred("_run")

func _run() -> void:
	root.hide()
	folder = OS.get_cmdline_user_args()[0]
	var library := root.get_node("Library")
	var materials = load("res://scripts/ui/materials.gd")
	var badge: Texture2D = materials.emblem("passive", "explosive_wallnut")
	if badge == null or not badge.resource_path.ends_with("explosive_wallnut.png"):
		return _fail("did not load actual imported badge")
	if badge.get_image().save_png(folder.path_join("explosive_wallnut_icon.png")) != OK:
		return _fail("badge PNG write failed")
	panel = SubViewport.new()
	panel.size = Vector2i(1000,600)
	panel.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(panel)
	var run := MintRun.new(library.catalog, 51)
	run.passives = {"explosive_wallnut": "gold"}
	var world := MintBattle.new(run)
	world.waves.next_regular_ms = 45000.0
	world.next_sky = 45000.0
	var view = load("res://scenes/battle.tscn").instantiate()
	view.state = world
	view.paused = true
	panel.add_child(view)
	var cell := Vector2i(4,2)
	var nut := world.add_plant("wallnut", cell)
	nut.health *= 0.25
	for target: Vector2i in [cell + Vector2i.RIGHT, cell + Vector2i.UP, cell + Vector2i.DOWN]:
		var zombie := world.add_zombie(target.y, "normal", false)
		zombie.x = world.lawn.cell_rect(target).get_center().x - zombie.width * 0.5
		zombie.speed = 0.0
		zombie.life = 10000.0
		zombie.max_life = 10000.0
	view.art.update_views(0.016)
	if not await _capture(0): return _fail("frame zero unavailable")
	nut.destroy_by_enemy(world.now)
	world.advance(0.001)
	for frame in range(1, 14):
		world.advance(0.04)
		view.art.update_views(0.016)
		if not await _capture(frame): return _fail("frame incomplete %d" % frame)
	print("PASS offscreen actual battle animation and imported badge")
	quit()

func _capture(index: int) -> bool:
	await process_frame
	RenderingServer.force_draw(false)
	var frame := panel.get_texture().get_image()
	if frame == null or frame.is_empty() or frame.get_width() != 1000: return false
	return frame.save_png(folder.path_join("frame_%02d.png" % index)) == OK

func _fail(message: String) -> void:
	printerr("FAIL: ", message)
	quit(1)