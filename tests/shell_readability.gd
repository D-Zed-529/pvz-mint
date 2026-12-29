extends "res://tests/market_roundtrip.gd"
## Real field sprites after chips have cleared, with a matching undamaged
## control and a critical control. Only the test fixture seeds starting health.
func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty(): return _fail("temporary output")
	dest = args[0]
	if not _isolated(): return _fail("live profile")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800,480) if "small" in args else Vector2i(1200,720)
	var run := MintRun.new(MintCatalog.from_baseline(),314)
	if not run.acquire_passive("thorn_nut","gold"): return _fail("loadout")
	run.add_item("first_aid","blue")
	var world := MintBattle.new(run)
	world.waves.next_regular_ms = 60000
	world.next_sky = 60000
	var plants: Array[MintPlant] = []
	for column in [2,3,4,5,6]:
		plants.append(world.add_plant("wallnut",Vector2i(column,2)))
	world.now = 2000.0
	for i in [1,3,4]:
		var p: MintPlant = plants[i]
		p.damage(p.max_health*(0.75 if i==4 else 0.45),500.0,run)
	var stage = load("res://scenes/battle.tscn").instantiate()
	stage.state=world
	root.add_child(stage)
	stage.set_process(false)
	stage.set_physics_process(false)
	await process_frame
	var peak := 0
	var expected := []
	var poses := []
	var panel = stage.art
	for step in 42:
		if step==5: plants[2].damage(plants[2].max_health*0.45,world.now,run)
		if step==24:
			if not MintItems.activate_in_battle(world,"first_aid|blue",plants[2].bounds.get_center()): return _fail("heal")
		if step==27: plants[3].damage(plants[3].max_health*0.30,world.now,run)
		stage.paused = step in [10,11,12]
		stage._physics_process(1.0/30.0)
		stage._process(1.0/30.0)
		expected=[0,1,(1 if step>=5 and step<24 else 0),(2 if step>=27 else 1),2]
		var sample := []
		for i in plants.size():
			var p: MintPlant = plants[i]
			var v: Dictionary = panel.peeks[p.get_instance_id()]
			var actor: Sprite2D = v.sprite
			if actor.texture!=MintPlantCombatArt.guard_pose(1,expected[i]): return _fail("wrong wear "+str(step))
			var foot := actor.to_global(Vector2(0,actor.texture.get_height()*0.5))
			if foot.distance_to(v.node.global_position)>0.05: return _fail("root shift")
			if not "baseline" in args:
				if world.now >= p.hit_until:
					if actor.material != null: return _fail("old notch distortion leaked into aligned portrait")
				elif actor.material == null or float(actor.material.get_shader_parameter("flash")) <= 0.0:
					return _fail("normal hit flash lost on large thorn")
			sample.append([p.health,v.shell_wear,actor.global_transform])
		if step==9: poses=sample
		elif step in [10,11,12] and poses!=sample: return _fail("pause")
		var chips: int = panel.plant_strikes.shell_chips.size()
		peak = maxi(peak,chips)
		if step in [2,21,25,41]:
			if chips!=0: return _fail("stale chip")
			print("MOTION step ",step," size ",root.size," wear ",expected," center ",plants[2].health," chips ",chips)
			await _shot(str(step))
		else: await RenderingServer.frame_post_draw
	if peak!=1 or plants[2].health!=1500.0 or plants[3].health!=500.0: return _fail("health or peak")
	print("PASS: settled full/middle/critical, two actual damage transitions, hold, blue first-aid, rooted and clean")
	quit()
