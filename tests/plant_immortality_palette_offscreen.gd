extends SceneTree

var folder: String
var panel: SubViewport

func _initialize() -> void:
	root.hide()
	call_deferred("_run")

func _run() -> void:
	folder = OS.get_cmdline_user_args()[0]
	panel = SubViewport.new()
	panel.size = Vector2i(1200,720)
	panel.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(panel)
	var library := root.get_node("Library")
	var run := MintRun.new(library.catalog, 518)
	run.passives = {"plant_immortality":"purple","cold_star":"gold","hot_watermelon":"gold","tall_wallnut":"gold","thorn_nut":"gold"}
	var world := MintBattle.new(run)
	world.next_sky = 100000.0
	world.waves.next_regular_ms = 100000.0
	var battle = load("res://scenes/battle.tscn").instantiate()
	battle.state=world
	battle.paused=true
	panel.add_child(battle)
	var upper: Array[MintPlant] = []
	var lower: Array[MintPlant] = []
	for i in 6:
		var id: String = ["peashooter","peashooter","peashooter","starfruit","watermelon","wallnut"][i]
		var col: int = [1,2,3,5,6,7][i]
		var ordinary := world.add_plant(id,Vector2i(col,0))
		var revived := world.add_plant(id,Vector2i(col,2))
		if i < 3:
			var elemental: String = ["fire_pea","ice_pea","ice_fire"][i]
			ordinary.bonus_passives.append(elemental)
			revived.bonus_passives.append(elemental)
		upper.append(ordinary)
		lower.append(revived)
	world.advance(0.10)
	battle.art.update_views(0.016)
	for plant in lower: plant.destroy_by_enemy(world.now)
	world.advance(0.001)
	battle.art.update_views(0.016)
	world.advance(0.81)
	battle.art.update_views(0.016)
	await process_frame
	await process_frame
	RenderingServer.force_draw(false)
	var painted := panel.get_texture().get_image()
	if painted == null or painted.is_empty() or painted.save_png(folder.path_join("elemental-plant-immortality.png")) != OK:
		return _fail("actual battle screenshot failed")
	# Independently render the exact runtime sprite texture and material in a
	# transparent subviewport. This measures pixels of the body AND every trim
	# produced by its shader (not an illustration or channel guess).
	for i in 3:
		var normal: Sprite2D = battle.art.peeks[upper[i].get_instance_id()].sprite
		var gray: Sprite2D = battle.art.peeks[lower[i].get_instance_id()].sprite
		var name: String = ["fire","ice","fusion"][i]
		var clear_image := await _sample_sprite(normal)
		var gray_image := await _sample_sprite(gray)
		if clear_image == null or gray_image == null: return _fail("render failed "+name)
		var normal_stats := _stats(clear_image)
		var gray_stats := _stats(gray_image)
		print("PIXEL ",name," normal visible=",normal_stats.visible," chromatic=",normal_stats.chromatic,
			" revived visible=",gray_stats.visible," chromatic=",gray_stats.chromatic," max_delta=",gray_stats.max_delta)
		if normal_stats.visible < 100 or normal_stats.chromatic < 60 or gray_stats.visible < 100 or gray_stats.chromatic > 2:
			return _fail("desaturation pixel threshold "+name)
	for plant in [upper[0],lower[0]]:
		plant.shield=100.0
		plant.shield_max=100.0
		plant.mint_until=world.now+10000.0
	battle.art.update_views(0.016)
	var normal_view: Dictionary = battle.art.peeks[upper[0].get_instance_id()]
	var gray_view: Dictionary = battle.art.peeks[lower[0].get_instance_id()]
	for key in ["mint_rim","mint_shell_rim","overlay"]:
		var ns: Sprite2D = normal_view[key]
		var gs: Sprite2D = gray_view[key]
		var ni := await _sample_sprite(ns)
		var gi := await _sample_sprite(gs)
		if ni == null or gi == null: return _fail("attached sprite missing "+key)
		var nstats := _stats(ni)
		var gstats := _stats(gi)
		print("PIXEL attached ",key," normal visible=",nstats.visible," chromatic=",nstats.chromatic,
			" revived visible=",gstats.visible," chromatic=",gstats.chromatic," max_delta=",gstats.max_delta)
		if nstats.visible<10 or nstats.chromatic<5 or gstats.visible<10 or gstats.chromatic>2:
			return _fail("rendered attached layer "+key)
	print("PASS real scene and actual painted elemental trim neutral RGB pixels (fire / ice / fusion)")
	quit()

func _sample_sprite(source: Sprite2D) -> Image:
	var isolated := SubViewport.new()
	isolated.size = Vector2i(220,220)
	isolated.transparent_bg=true
	isolated.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(isolated)
	var sprite := Sprite2D.new()
	sprite.texture=source.texture
	sprite.material=source.material
	sprite.scale=source.scale*1.45
	if source.scale.x>0.5: sprite.scale=Vector2.ONE*minf(125.0/source.texture.get_width(),125.0/source.texture.get_height())
	sprite.position=Vector2(110,110)
	sprite.offset=source.offset
	isolated.add_child(sprite)
	await process_frame
	await process_frame
	RenderingServer.force_draw(false)
	var image:=isolated.get_texture().get_image()
	isolated.queue_free()
	await process_frame
	return image

func _stats(img:Image) -> Dictionary:
	var visible:=0
	var chromatic:=0
	var max_delta:=0.0
	for y in img.get_height():
		for x in img.get_width():
			var c:=img.get_pixel(x,y)
			if c.a<0.07: continue
			visible+=1
			var delta:=maxf(c.r,maxf(c.g,c.b))-minf(c.r,minf(c.g,c.b))
			max_delta=maxf(max_delta,delta)
			if delta>0.025: chromatic+=1
	return {"visible":visible,"chromatic":chromatic,"max_delta":max_delta}

func _fail(reason:String)->void:
	printerr("FAIL: ",reason)
	quit(1)
