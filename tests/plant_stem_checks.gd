extends SceneTree
## Exercise the first-tick portrait switch, opposite firing directions,
## barrage cels, shroom evolution and a held simulation clock in real views.
const DT := 1.0 / 60.0
const Stem := preload("res://scripts/ui/plant_stem_rig.gd")

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var run := MintRun.new(MintCatalog.from_baseline(), 367)
	run.passives = {"split_pea":"white", "sunflower_seed_barrage":"gold",
		"twin_sunflower":"blue", "gloom_shroom":"gold", "ice_pea":"blue"}
	var battle := MintBattle.new(run)
	battle.waves.next_regular_ms = 30000.0
	battle.next_sky = 30000.0
	var plants: Array[MintPlant] = []
	for row in 3:
		var plant := battle.add_plant(["peashooter","sunflower","coffee_shroom"][row], Vector2i(3,row))
		plants.append(plant)
		plant.mint_until = 6000.0
	var stage = load("res://scenes/battle.tscn").instantiate()
	stage.state = battle
	root.add_child(stage)
	stage.set_process(false)
	stage.set_physics_process(false)
	await process_frame
	stage._process(0.0)
	var old: Stem = stage.art.peeks[plants[0].get_instance_id()].stem_rig
	var first_shape: Stem = stage.art.peeks[plants[2].get_instance_id()].stem_rig
	var root_error := 0.0
	var muzzle_error := 0.0
	var moving := false
	var forms := {}
	var shots := {}
	var eater: MintZombie
	for tick in 132:
		if tick == 18:
			for row in 3:
				var z := battle.add_zombie(row, "buckethead", false)
				z.x = plants[row].bounds.end.x + 124.0
				z.speed = 0.0
				if row == 2: eater = z
			var behind := battle.add_zombie(0, "buckethead", false)
			behind.x = plants[0].bounds.position.x - 118.0
			behind.speed = 0.0
		if tick in [42,78,103] and not battle.evolve_shroom(plants[2]):
			return _fail("shroom upgrade")
		if tick in [58,103]: eater.x = plants[2].bounds.end.x + 4.0
		if tick == 69: eater.x += 115.0
		battle.advance(DT)
		stage._process(DT)
		for p in plants:
			var view: Dictionary = stage.art.peeks[p.get_instance_id()]
			var rig: Stem = view.stem_rig
			var sprite: Sprite2D = view.sprite
			if not rig.active or rig.head.get_parent() != rig.stem or rig.stem.get_parent() != rig.root_bone:
				return _fail("broken chain")
			if rig == first_shape: forms[p.art] = true
			root_error = maxf(root_error, rig.root_bone.global_position.distance_to(view.node.global_position))
			for pin in [Vector2(0.26,0.9),Vector2(0.82,0.92)]:
				if rig.skin(pin) != pin: return _fail("sliding leaf")
			for field in ["bend","crown_pose","stem_limb","forked"]:
				if sprite.material.get_shader_parameter(field) != view.mint_rim.material.get_shader_parameter(field):
					return _fail("outline lost " + field)
			if p.id == "peashooter":
				if rig != old or rig.rear == null: return _fail("lost branch on first tick")
				moving = moving or (rig.bend.x < -0.06 and rig.bend.y > 0.05)
				# Both ports lie on rigid regions. Compare skinning against real
				# independent bone transforms, not a second call to the UV formula.
				for pin: Vector2 in MintPlantLaunch.PEA_PORTS.peashooter_split:
					var branch := rig.front if pin.x > 0.5 else rig.rear
					var joint := branch.to_global((pin - rig.pivot) * rig.size - branch.rest.origin)
					var painted := rig.to_global(rig.skin(pin) * rig.size)
					muzzle_error = maxf(muzzle_error, joint.distance_to(painted))
			if tick == 20:
				var pose := [rig.head.global_transform, rig.bend, rig.roll, sprite.material.get_shader_parameter("clock_s")]
				stage.paused = true
				stage._process(0.1)
				stage.paused = false
				if pose != [rig.head.global_transform, rig.bend, rig.roll, sprite.material.get_shader_parameter("clock_s")]:
					return _fail("pose or elemental surface moved while paused")
		var launch: MintPlantLaunch = stage.art.plant_launch
		for shot: MintProjectile in battle.projectiles:
			var key := shot.get_instance_id()
			if shots.has(key) or not launch.muzzles.has(key): continue
			var tip: Vector3 = launch.muzzles[key]
			var v: Dictionary = stage.art.peeks[key]
			var shown := launch.to_local(v.sprite.global_position)
			if absf(shown.y - tip.y) > 0.05 or (shown.x - tip.x) * shot.heading < 6.9:
				return _fail("detached launch: " + shot.type)
			shots[key] = shot.type
	if not moving or root_error > 0.01 or muzzle_error > 0.01: return _fail("stationary kick or anchor drift")
	if not forms.has_all(["coffee_shroom","coffee_scaredy","coffee_scaredy_hide","coffee_fume","coffee_gloom"]):
		return _fail("incomplete form coverage " + str(forms))
	for kind in ["pea","sunflower_seed","spore_small","spore_long"]:
		if not shots.values().has(kind): return _fail("missing launch: " + kind)
	print("MOTION root max ",root_error," px, barrel max ",muzzle_error," px, shots ",shots.size())
	await preload("res://tests/scene_cleanup.gd").finish(self, stage)
	print("PASS: fixed root, real sockets, twin barrage, opposite shots, five mushroom poses, pause and mint")
	quit()

func _fail(reason: String) -> void:
	printerr("FAIL: " + reason)
	quit(1)
