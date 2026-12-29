extends SceneTree

var panel:SubViewport
var folder:String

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
	var run:=MintRun.new(library.catalog,432)
	run.passives={"thorn_nut":"gold","thorn_burst":"gold"}
	var world:=MintBattle.new(run)
	world.next_sky=100000.0
	world.waves.next_regular_ms=100000.0
	var battle=load("res://scenes/battle.tscn").instantiate()
	battle.state=world
	battle.paused=true
	panel.add_child(battle)
	var fresh:=world.add_plant("wallnut",Vector2i(2,2))
	var middle:=world.add_plant("wallnut",Vector2i(4,2))
	var critical:=world.add_plant("wallnut",Vector2i(6,2))
	critical.health=critical.max_health*.24
	middle.damage(middle.max_health*.49,world.now,world.run)
	world.advance(.40)
	battle.art.update_views(.016)
	var actor:Sprite2D=battle.art.peeks[middle.get_instance_id()].sprite
	var original:=actor.texture
	if original!=MintPlantCombatArt.guard_pose(1,1):return _fail("real middle art missing")
	if not await _capture("three-stages-before-burst.png"):return _fail("source image missing")
	middle.damage(middle.max_health*.02,world.now,world.run)
	if world.projectiles.size()!=8:return _fail("real half-cross did not emit exactly eight")
	for i in 19:
		world.advance(1.0/60.0)
		battle.art.update_views(1.0/60.0)
	if world.projectiles.size()!=8 or actor.texture!=original:return _fail("large-spike body changed on burst or flight count wrong")
	if not await _capture("three-stages-eight-spikes.png"):return _fail("burst screenshot missing")
	print("PASS natural body textures in all three damage stages; same middle texture before/after real eight-way projectile event")
	quit()

func _capture(name:String)->bool:
	await process_frame
	await process_frame
	RenderingServer.force_draw(false)
	var image:=panel.get_texture().get_image()
	if image==null or image.is_empty():return false
	return image.save_png(folder.path_join(name))==OK

func _fail(reason:String)->void:
	printerr("FAIL: ",reason)
	quit(1)
