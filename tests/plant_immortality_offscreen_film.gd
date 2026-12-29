extends SceneTree

var panel: SubViewport
var folder: String

func _initialize() -> void:
	root.hide()
	call_deferred("_run")

func _run() -> void:
	root.hide()
	folder = OS.get_cmdline_user_args()[0]
	panel = SubViewport.new()
	panel.size = Vector2i(1200,720)
	panel.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(panel)
	var library := root.get_node("Library")
	var run := MintRun.new(library.catalog, 518)
	run.passives = {"plant_immortality":"purple"}
	var world := MintBattle.new(run)
	world.next_sky = 100000.0
	world.waves.next_regular_ms = 100000.0
	var view = load("res://scenes/battle.tscn").instantiate()
	view.state = world
	view.paused = true
	panel.add_child(view)
	var old: Array[MintPlant] = []
	var fresh: Array[MintPlant] = []
	for i in 6:
		var id: String = ["peashooter","sunflower","wallnut","starfruit","corn_thrower","watermelon"][i]
		fresh.append(world.add_plant(id,Vector2i(i+1,0)))
		old.append(world.add_plant(id,Vector2i(i+1,2)))
	world.advance(0.1)
	view.art.update_views(0.016)
	if not await _sample("before.png"): return _fail("no rendered source image")
	for p in old: p.destroy_by_enemy(world.now)
	world.advance(0.001)
	view.art.update_views(0.016)
	world.advance(0.23)
	view.art.update_views(0.016)
	if not await _sample("revival-light.png"): return _fail("no rendered light image")
	world.advance(0.80)
	view.art.update_views(0.016)
	if not await _sample("revived-gray.png"): return _fail("no rendered permanent gray image")
	# Material and frame state must come from actual plants, not a mockup.
	for p in old:
		var material: ShaderMaterial = view.art.peeks[p.get_instance_id()].sprite.material
		if not p.immortality_used or material == null or material.get_shader_parameter("immortal_gray") != 1.0:
			return _fail("missing real gray material "+p.id)
	print("PASS true rendered battle: before, revival light, gray survivors")
	quit()

func _sample(file: String) -> bool:
	await process_frame
	await process_frame
	RenderingServer.force_draw(false)
	var image := panel.get_texture().get_image()
	if image == null or image.is_empty() or image.get_width()!=1200: return false
	return image.save_png(folder.path_join(file)) == OK

func _fail(message: String) -> void:
	printerr("FAIL: ",message)
	quit(1)
