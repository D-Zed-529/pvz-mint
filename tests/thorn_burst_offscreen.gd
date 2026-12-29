extends SceneTree

var panel: SubViewport
var folder:String
const ID:="thorn_burst"

func _initialize()->void:
	root.hide()
	call_deferred("_run")

func _run()->void:
	folder=OS.get_cmdline_user_args()[0]
	panel=SubViewport.new()
	panel.size=Vector2i(1200,720)
	panel.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(panel)
	var library:=root.get_node("Library")
	var run:=MintRun.new(library.catalog,218)
	run.passives={ID:"gold","thorn_nut":"gold"}
	var world:=MintBattle.new(run)
	world.next_sky=100000.0
	world.waves.next_regular_ms=100000.0
	var view=load("res://scenes/battle.tscn").instantiate()
	view.state=world
	view.paused=true
	panel.add_child(view)
	var nut:=world.add_plant("wallnut",Vector2i(4,2))
	world.advance(.08)
	view.art.update_views(.016)
	if not await _capture("before.png"):return _fail("source frame")
	nut.damage(nut.max_health*.5+1.0,world.now,world.run)
	if world.projectiles.size()!=8:return _fail("real damage did not launch eight")
	for frame in 31:
		world.advance(1.0/60.0)
		view.art.update_views(1.0/60.0)
		if frame in [6,17,28]:
			if world.projectiles.size()!=8:return _fail("a ray disappeared without target")
			for shot in world.projectiles:
				var sprite:Sprite2D=view.art.peeks[shot.get_instance_id()].sprite
				if not is_equal_approx(sprite.rotation,shot.velocity.angle()):return _fail("wrong actual texture rotation")
			if not await _capture("burst-%02d.png" % frame):return _fail("frame %d"%frame)
	print("PASS actual flight draw from real half-HP damage: eight independent direction sprites and three timed rendered samples")
	quit()

func _capture(file:String)->bool:
	await process_frame
	await process_frame
	RenderingServer.force_draw(false)
	var image:=panel.get_texture().get_image()
	return image!=null and not image.is_empty() and image.get_width()==1200 and image.save_png(folder.path_join(file))==OK

func _fail(label:String)->void:
	printerr("FAIL: ",label)
	quit(1)
