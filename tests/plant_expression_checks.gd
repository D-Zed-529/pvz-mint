extends SceneTree
## Live battle presentation. Use real battle events and verify that sampling
## a second time cannot alter the run, RNG or pose, even during a reaction.
var world: MintBattle
var art
var failures := 0
var checks := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, reason: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ",reason)

func actor(p: MintPlant) -> Dictionary:
	return art.peeks[p.get_instance_id()]

func add(kind: String, col: int, row: int) -> MintPlant:
	var plant := world.add_plant(kind,Vector2i(col,row))
	plant.born -= 500.0
	return plant

func read(ms: float) -> void:
	world.now += ms
	var state := world.run.rng.state
	var n := world.plants.size()
	art.update_views(ms*0.001)
	check(world.run.rng.state == state and n == world.plants.size(),"visual changed run")

func _run() -> void:
	var run := MintRun.new(MintCatalog.from_baseline(),8731)
	world = MintBattle.new(run)
	world.next_sky = INF
	world.waves.next_regular_ms = 60000
	art = load("res://scripts/ui/battle_art.gd").new()
	root.add_child(art)
	art.connect_model(world,MintLawnProjection.new(world.lawn))
	var flower := add("sunflower",2,2)
	var pea := add("peashooter",3,2)
	var nut := add("wallnut",4,2)
	var mouth := add("chomper",3,3)
	var far := add("starfruit",0,0)
	read(50)
	check(world.shovel(pea.bounds.get_center()),"shovel")
	read(310)
	check(actor(flower).expression.worry > 0.8 and actor(nut).expression.gaze.x < 0,"look at missing friend")
	check(actor(mouth).double_chomper_rig.mood == "dug" and not actor(far).has("mood"),"only nearby witnesses")
	var frozen := [actor(flower).expression.brows[0].transform,actor(nut).expression.gaze,actor(flower).stem_rig.roll]
	read(0)
	check(frozen == [actor(flower).expression.brows[0].transform,actor(nut).expression.gaze,actor(flower).stem_rig.roll],"paused clock")
	read(1000)
	pea = add("peashooter",3,2)
	pea.born = world.now
	world.plant_placed.emit(pea)
	read(195)
	check(actor(flower).expression.joy > 0.5 and actor(pea).feeling == 0,"neighbor greets first")
	check(actor(mouth).double_chomper_rig.mood == "" and actor(nut).mood == "","one greeting pair")
	read(460)
	check(actor(pea).expression.joy > 0.5,"new plant replies")
	# This flower's scheduled blink overlaps the end of its greeting.
	# Even a paused redraw should leave the eyes open for the reply.
	var phase := 1.61*flower.cell.x + 2.34*flower.cell.y
	var next_blink := 1000.0*(2.0*(4.30 + 0.85*sin(phase))-phase+0.09)
	read(next_blink-world.now)
	check(actor(flower).expression.blink == 0.0,"no double-blink after smiling")
	read(900)
	art.reactions.neighbors(pea.cell,"bloom")
	check(actor(flower).mood == "","no immediate repeat after greeting")
	var walker := world.add_zombie(2,"normal",false)
	walker.x = nut.bounds.end.x
	read(190)
	check(actor(nut).mood == "threat" and actor(pea).mood == "threat","approaching enemy")
	read(850)
	nut.health = 1
	walker.last_bite = -4000.0
	walker.x -= 4
	world.advance(0.01)
	read(260)
	check(not world.plants.has(nut.cell) and actor(pea).mood == "lost","eaten overrides bite")
	world.hammer_contact.emit(walker,nut,true)
	read(270)
	check(actor(pea).mood == "hammer" and actor(pea).expression.startle > 0.5,"hammer")
	read(1300)
	world.hit(walker,9999,"pea",pea)
	world.advance(0.01)
	read(235)
	check(actor(pea).mood == "kill" and actor(mouth).mood == "cheer","owner and available adjacent ally")
	check(actor(pea).expression.eyes[0].visible and actor(pea).expression.brows[0].visible,
		"kill wink and sparkle remain attached")
	check(actor(flower).mood == "","recently startled ally stays out of the cheer")
	var salute: float = actor(pea).mood_at
	world.projectile_victory.emit(pea,walker)
	check(actor(pea).mood_at == salute,"no restart on a second kill")
	read(900)
	var cherry := add("cherry_bomb",4,2)
	var victim := world.add_zombie(2,"normal",false)
	victim.x = cherry.bounds.position.x
	world.advance(0.01)
	read(39)
	check(victim.life <= 0 and actor(pea).mood == "blast","explosive witness")
	check(art.plant_strikes.active.back().fruit.get_child_count() == 2,"two cherry heads")
	add("jalapeno",4,1)
	world.advance(0.01)
	read(65)
	check(art.lane_payloads.sweeps.back().pepper.get_child(0).get_bone_count() == 5,"instant pepper")
	read(1000)
	check(art.plant_strikes.active.is_empty() and art.lane_payloads.sweeps.is_empty(),"burst cleanup")
	for name in ["corn_thrower","watermelon","potato_mine","coffee_shroom","squash","garlic","spikeweed"]:
		var test := add(name,6,0)
		read(20)
		check(actor(test).expression.visible,name)
	var head = actor(pea).expression
	for key in load("res://scripts/ui/plant_face_map.gd").HEADS:
		if not key.begins_with("peashooter"): continue
		pea.art = key
		read(50)
		var count: int = MintPlantLaunch.PEA_PORTS[key].size()
		var slots := ["expression","secondary","third_face","fourth_face"]
		for i in slots.size():
			var face = actor(pea).get(slots[i])
			check((face != null and face.visible) == (i < count),"head count "+key)
		check(head == actor(pea).expression,"surviving head rebound")
	# A plain volley uses the painted eyes, except for an independent
	# blink. A real hit must wake every lid, including the rear pair.
	pea.art = "peashooter_threepeater_gatling_split"
	read(1200)
	pea.last_shot = world.now
	read(45)
	var faces := [head,actor(pea).secondary,actor(pea).third_face,actor(pea).fourth_face]
	check(head.recoil > 0.99 and faces[3].recoil == 0.0,"separate front and rear clocks")
	for face in faces:
		check(not face.brows[0].visible and not face.brows[1].visible,"no empty brow during recoil")
		check(face.eyes[0].visible == (face.blink >= 0.035),"only draw blinking lids during recoil")
	pea.damage(1.0,world.now,run)
	read(45)
	for face in faces:
		check(face.eyes[0].visible and face.eyes[1].visible,"hit restored each pair of lids")
	read(395)
	for face in faces:
		check(face.eyes[1].visible == (face.blink >= 0.035),"no stuck lid after recovery")
	pea.art = "peashooter"
	read(90)
	check(not actor(pea).secondary.visible,"old rear face still visible")
	await preload("res://tests/scene_cleanup.gd").finish(self,art)
	print("Plant expressions ",checks," checks, ",failures," failures")
	quit(int(failures>0))
