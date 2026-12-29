extends "res://tests/market_roundtrip.gd"
## Layer the legal three-row freeze with/without pepper afterheat. No injected hit,
## changed HP, disabled reaction or direct edit of a character's action/gear.
func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty(): return _fail("temporary directory")
	dest = args[0]
	if not _isolated(): return _fail("refuse live profile")
	var heat := not args.has("cold_only")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800,480) if args.has("small") else Vector2i(1200,720)
	var run := MintRun.new(MintCatalog.from_baseline(),610)
	run.level = 11
	if not run.acquire_passive("skyward_pepper","gold") or not run.acquire_passive("calm_jalapeno","blue"): return _fail("pepper")
	if heat and not run.acquire_passive("pepper_afterheat","white"): return _fail("afterheat")
	var world := MintBattle.new(run)
	world.next_sky = 60000.0
	world.waves.next_regular_ms = 60000.0
	var cast := Vector2i(0,2)
	var actors: Array[MintZombie] = []
	for slot in [["newspaper",5,2],["conehead",7,2],["buckethead",4,1],["imp",7,1],["imp",4,3],["pole_vault",7,3],["conehead",7,0],["buckethead",7,4]]:
		var z := world.add_zombie(slot[2],slot[0],false)
		z.x = world.lawn.cell_rect(Vector2i(slot[1],slot[2])).get_center().x-z.width*0.5
		actors.append(z)
	var paper := actors[0]
	var speed := paper.speed
	var bite := paper.bite_interval
	var coins := run.coins
	var sun := world.sun
	var stage = load("res://scenes/battle.tscn").instantiate()
	stage.state = world
	root.add_child(stage)
	stage.set_process(false)
	stage.set_physics_process(false)
	await process_frame
	var art = stage.art
	var hits := []
	var breaks := []
	world.pepper_sweep.connect(func(cell,rows,frost): hits.append([cell,rows.duplicate(),frost,world.now]))
	world.effect.connect(func(id,_pt,_size,_time):
		if id=="newspaper_shard": breaks.append(world.now))
	var t0 := 0.0
	var frozen_x := 0.0
	var previous := ""
	var held := []
	var falls := {}
	var stock := []
	var cues := []
	var rage := 0.0
	var mark := -1
	for step in range(-7,270):
		if step==0:
			stage._select("jalapeno")
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.pressed = true
			click.position = stage.get_global_transform_with_canvas()*stage.projection.point(world.lawn.cell_rect(cast).get_center())
			stage._unhandled_input(click)
			if not world.plants.has(cast) or world.sun!=sun-50: return _fail("payment")
		var before := world.now
		stage.paused = step in [82,83,84,85]
		stage._physics_process(1.0/30)
		stage._process(1.0/30)
		var view: Dictionary = art.peeks[paper.get_instance_id()]
		var walker: MintWalkerVisual = view.rig
		if view.sprite.visible or view.sprite.texture!=null: return _fail("duplicate reader portrait")
		var key := paper.portrait()
		var tag := ""
		if step==0:
			t0 = world.now
			frozen_x = paper.x
			if hits!=[[cast,[1,2,3],true,t0]] or world.plants.has(cast): return _fail("cast")
			if paper.freeze_until!=t0+4000.0 or paper.life!=paper.max_life: return _fail("ice onset")
			if world.fire_lanes.size()!=(3 if heat else 0): return _fail("afterheat rows")
		if key!=previous:
			var tex := walker.figure.texture as AtlasTexture
			if tex==null or not walker.figure.is_visible_in_tree(): return _fail("no visible newspaper")
			cues.append([key,step,roundi(world.now-t0),tex.atlas.resource_path,tex.region])
			previous = key
			tag = key
			if key=="newspaper_surprised":
				mark = step
				if breaks!=[world.now] or art.paper_debris.size()!=1 or art.paper_debris[0].pieces.size()!=4 or art.landing_clips.size()!=1: return _fail("paper release")
				if not is_equal_approx(paper.life/paper.max_life,0.75): return _fail("break hp")
			if key=="newspaper_angry":
				rage = world.now-breaks[0]
				if rage<500.0 or rage>=534.0 or paper.speed!=2*speed or paper.bite_interval!=floorf(bite/2.0): return _fail("rage clock")
		if walker.active_item!=("paper" if key=="newspaper" else ""): return _fail("stale hand")
		for drop: MintHelmetFall in art.helmet_falls:
			if not falls.has(drop.get_instance_id()): falls[drop.get_instance_id()] = [step,roundi(world.now-t0),drop.chipped]
		if step>=0:
			if stage.paused and world.now!=before: return _fail("clock")
			if paper.freeze_until>world.now and paper.x!=frozen_x: return _fail("moving on ice")
			if (world.now-t0<850.0)!=(art.lane_payloads.sweeps.size()==1): return _fail("ice expiry")
			for z in actors:
				var active := z.row in [1,2,3]
				var frost := active and world.now<t0+4000.0
				var flame := active and heat and step>0
				var tags: Dictionary = art.peeks[z.get_instance_id()].get("statuses",{})
				if (tags.has("frost") and tags.frost.is_visible_in_tree())!=frost or (tags.has("flame") and tags.flame.is_visible_in_tree())!=flame: return _fail("marks %s %d"%[z.id,step])
				if frost!=(z.freeze_until>world.now) or flame!=(z.burn_until>world.now): return _fail("effect crossed lanes")
				if not flame and z.life!=z.max_life: return _fail("unexpected burn")
			if heat and step>=81 and step<=86:
				if art.paper_debris.size()!=1 or art.helmet_falls.size()!=1 or art.landing_clips.size()!=1: return _fail("fragments missing")
				var pose := [art.paper_debris[0].pieces[0].position,art.helmet_falls[0].piece.position,art.landing_clips[0].current_animation_position]
				if step==81: held = pose
				elif (held==pose)!=stage.paused: return _fail("paused fragments")
		if step in [5,81,125,233,269]: tag = str(step)
		await RenderingServer.frame_post_draw
		if not tag.is_empty():
			if root.get_texture().get_image().save_png(dest.path_join(tag+".png"))!=OK: return _fail("capture")
			print("MOTION frame ",Engine.get_frames_drawn()," step ",step," ",tag," hp ",paper.life," gear ",actors[1].portrait(),"/",actors[2].portrait())
	for path: String in art.textures:
		if path.begins_with(art.ZOMBIES): stock.append(path.get_file())
	if not stock.is_empty(): return _fail("hidden portraits: "+str(stock))
	if paper.x>=frozen_x or not art.helmet_falls.is_empty() or not art.paper_debris.is_empty() or not art.landing_clips.is_empty(): return _fail("thaw or cleanup")
	if hits.size()!=1 or run.coins!=coins or world.plants_planted!=1: return _fail("settlement")
	if heat:
		if breaks.size()!=1 or mark<75 or rage<500 or falls.size()!=4 or not paper.upgraded: return _fail("single rage / armor")
		for z in [actors[1],actors[2]]:
			if not art.peeks[z.get_instance_id()].rig.active_gear.is_empty(): return _fail("orphan helmet")
		if not is_equal_approx(paper.life/paper.max_life,0.15): return _fail("17 ticks")
	elif not breaks.is_empty() or not falls.is_empty() or paper.upgraded: return _fail("cold-only side effect")
	print("MOTION ",root.size," afterheat ",heat," cues ",cues," armor ",falls.values()," pause 4 frames; delay ",rage," RNG ",run.rng.state," stock loads ",stock)
	stage.queue_free()
	await _frames(2)
	if is_instance_valid(art): return _fail("exit")
	print("PASS: three lanes, eight targets, independent heat/ice, gear and paper transitions, hold/thaw and cleanup")
	quit()
