extends SceneTree
## Track actual soles and sockets in the rendered battle. Three different
## approaches, first real bite, removal of the blockers, real ice and thaw.
var world: MintBattle
var stage
var folder: String
var actors: Array[MintZombie] = []
var food: Array[MintPlant] = []
var rigs: Array[MintWalkerVisual] = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	folder = args[0]
	var baseline := args.has("baseline")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800,480) if args.has("small") else Vector2i(1200,720)
	var run := MintRun.new(MintCatalog.from_baseline(),601)
	run.passives = {"calm_jalapeno":"blue","skyward_pepper":"gold"}
	world = MintBattle.new(run)
	world.next_sky = 45000.0
	world.waves.next_regular_ms = 45000.0
	stage = load("res://scenes/battle.tscn").instantiate()
	stage.state = world
	root.add_child(stage)
	for i in 3:
		var plant := world.add_plant("wallnut",Vector2i(4,i+1))
		var z := world.add_zombie(i+1,["normal","conehead","buckethead"][i],false)
		z.x = plant.bounds.end.x + [16.0,20.0,23.0][i]
		actors.append(z)
		food.append(plant)
	await _at(75.0)
	for z in actors: rigs.append(stage.art.peeks[z.get_instance_id()].rig)
	var previous := [[],[],[]]
	var support := [-1,-1,-1]
	var locked := [0.0,0.0,0.0]
	var slide := [0.0,0.0,0.0]
	var planted := [0.0,0.0,0.0]
	var contact_ms := [0.0,0.0,0.0]
	var bite_ms := [0.0,0.0,0.0]
	var breathe := [0.0,0.0,0.0]
	var drifts := [0.0,0.0,0.0]
	var mouth := 0.0
	var gear := 0.0
	var stride_peak := 0.0
	var shot := false
	var removed := false
	while world.now<2790.0:
		for i in 3:
			var z := actors[i]
			var rig := rigs[i]
			var b := rig.street
			var puppet := b.puppet
			var soles := [puppet.sole_world(0), puppet.sole_world(1)]
			if puppet.hat_sp.visible:
				var socket := Vector2(-24, -210) if i==1 else Vector2(-34, -140)
				gear = maxf(gear,puppet.hat_sp.global_position.distance_to(puppet.head_bone.to_global(socket)))
			if not previous[i].is_empty():
				for leg in 2:
					var was: Vector2 = previous[i][leg]
					var foot: Vector2 = soles[leg]
					stride_peak = maxf(stride_peak,was.distance_to(foot))
					if world.now<590.0 and absf(foot.y-b.global_position.y)<0.01 and absf(was.y-b.global_position.y)<0.01:
						planted[i] = maxf(planted[i],absf(foot.x-was.x))
			if z.attacking and support[i]<0:
				contact_ms[i] = snappedf(world.now,0.1)
				# Identify the planted boot on the last free step, not whichever
				# boot happens to be in front after the stop transition.
				var earlier: Array = previous[i]
				support[i] = 0 if earlier[0].y>=earlier[1].y else 1
				locked[i] = earlier[support[i]].x
			if z.attacking:
				slide[i] = maxf(slide[i],absf(soles[support[i]].x-locked[i]))
			if z.last_bite>0 and bite_ms[i]==0:
				bite_ms[i] = snappedf(z.last_bite,0.1)
				if puppet.head_sp.texture != puppet.TEX_HEAD_CLOSED: return _fail("no clench")
				var palm := puppet.wrist_near.to_global(puppet.PALM)
				mouth = maxf(mouth, palm.distance_to(puppet.head_bone.to_global(puppet.LIP)) / b.scale.x)
			if world.now<400.0:
				# Remove the known weight shift from the observed spine tilt.
				breathe[i] = snappedf(b.puppet.spine.rotation+0.045-0.032*sin(TAU*b.stride),0.00001)
			previous[i] = soles
		if not shot and world.now>=1330.0:
			_shot("stance")
			shot = true
		if not removed and world.now>=2200.0:
			for i in 3:
				if food[i].health!=food[i].max_health-actors[i].bite or not world.shovel(food[i].bounds.get_center()): return _fail("bite or removal")
			removed = true
		await RenderingServer.frame_post_draw
	if not removed or bite_ms.min()<=0.0 or mouth>73.0 or gear>0.05: return _fail("chain or timing")
	var chill := world.add_plant("jalapeno",Vector2i(2,2))
	chill.ready_at = world.now
	await RenderingServer.frame_post_draw
	var due := actors[0].freeze_until
	var frozen := []
	for i in 3:
		var b := rigs[i].street
		if actors[i].freeze_until!=due or due<world.now+3900.0: return _fail("real four-second cross-row freeze")
		frozen.append(_pose(b))
	var held := world.now
	stage.paused = true
	await create_timer(0.11).timeout
	stage.paused = false
	if world.now!=held: return _fail("pause")
	while world.now<due:
		for i in 3:
			var b := rigs[i].street
			if frozen[i]!=_pose(b): return _fail("motion under freeze")
		await RenderingServer.frame_post_draw
	for i in 3:
		var b := rigs[i].street
		drifts[i] = snappedf(absf(b.puppet.spine.rotation-frozen[i][0].get_rotation()),0.00001)
	_shot("thaw")
	await _at(due+340.0)
	for i in 3:
		if actors[i].attacking or actors[i].life!=actors[i].max_life or rigs[i].street.stride==frozen[i][4]: return _fail("bad walk after thaw")
	print("MOTION ",root.get_texture().get_image().get_size()," contacts ",contact_ms," bites ",bite_ms," mouths/1000 ",snappedf(mouth,0.01)," gear px ",snappedf(gear,0.0001)," RNG ",run.rng.state)
	print("MOTION support ",support," stop slide px ",slide," walking slip px ",planted," max boot step ",snappedf(stride_peak,0.001))
	print("MOTION breath residual rad ",breathe," thaw tilt jump rad ",drifts," freeze expired ",snappedf(due,0.1))
	if not baseline and (slide.max()>1.25 or planted.max()>0.20 or drifts.max()>0.009 or breathe.max()-breathe.min()<0.002):
		return _fail("support, thaw or synchronized breath")
	print("PASS: baseline observations only" if baseline else "PASS: walk, brake, mouth, armor, release, pause, real ice, thaw and independent breathing")
	await preload("res://tests/scene_cleanup.gd").finish(self, stage)
	quit()

func _pose(b) -> Array:
	var p = b.puppet
	return [p.spine.transform, p.head_bone.transform, p.ankle_back.global_transform, p.ankle_front.global_transform, b.stride]

func _at(ms: float) -> void:
	while world.now<ms: await RenderingServer.frame_post_draw

func _shot(label: String) -> void:
	if root.get_texture().get_image().save_png(folder.path_join(label+".png"))!=OK: _fail(label)

func _fail(why: String) -> void:
	printerr("FAIL: ",why)
	quit(1)
