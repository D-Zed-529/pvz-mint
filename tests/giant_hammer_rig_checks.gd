extends SceneTree
## Sample the rendered bone chain at 60 Hz, including cancellation and a
## restored walking pose. Damage is driven by the real combat clock.
const Rig := preload("res://scripts/ui/stride_skin.gd")
const DT := 1.0/60.0
var failures := {}
var max_step := 0.0
var max_error := 0.0
var total := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, message: String) -> void:
	total += 1
	if not ok and not failures.has(message):
		failures[message] = true
		printerr("FAIL ",message)

func _run() -> void:
	for lane in [0,2]: await _exercise(lane,false)
	await _exercise(3,true)
	print("Giant swing ",total," checks, max tool step ",max_step," px, grip drift ",max_error," px, ",failures.size()," failures")
	quit(int(not failures.is_empty()))

func _exercise(row: int, cancel: bool) -> void:
	var world := MintBattle.new(MintRun.new(MintCatalog.from_baseline(),4391))
	world.next_sky = INF
	world.waves.next_regular_ms = 60000
	var target := world.add_plant("wallnut",Vector2i(4,row))
	var z := world.add_zombie(row,"gargantuar",false)
	z.x = target.bounds.end.x-1
	var art = load("res://scripts/ui/battle_art.gd").new()
	root.add_child(art)
	art.connect_model(world,MintLawnProjection.new(world.lawn))
	var events := []
	world.hammer_contact.connect(func(_z: MintZombie, plant: MintPlant, destroyed: bool) -> void:
		events.append([plant.cell,destroyed]))
	var last_tip := Vector2.INF
	var distinct := {}
	var initial: Rig
	var locked := []
	var clearance := INF
	var raised := INF
	var low := -INF
	for tick in 257:
		if cancel and tick == 130: check(world.shovel(target.bounds.get_center()),"remove target mid-raise")
		world.advance(DT)
		art.update_views(DT)
		var actor: Dictionary = art.peeks[z.get_instance_id()]
		var rig: Rig = actor.stride_skin
		if not initial: initial = rig
		check(rig == initial and rig.visible and rig.body.self_modulate.a == 0,"no whole-figure switch")
		var tool := rig.hammer.bone
		var tip := rig.hammer.ground_world()
		var far := rig.joints[10].to_global(Vector2(-11,65))
		var near := rig.joints[13].to_global(Vector2(-11,65))
		var drift := far.distance_to(tool.global_position)
		if rig.hammer.last_pose.grip >= 1.0: drift = maxf(drift,near.distance_to(tool.to_global(Vector2(23,75))))
		max_error = maxf(max_error,drift)
		check(drift < 0.05,"both gripping hands on the handle")
		if last_tip.is_finite():
			max_step = maxf(max_step,last_tip.distance_to(tip))
			check(last_tip.distance_to(tip) < 25.0,"continuous iron trajectory")
		last_tip = tip
		if tick > 40 and tick < 180 and not cancel:
			if locked.is_empty(): locked = [rig.sole_world(0),rig.sole_world(1)]
			for i in 2:
				check(locked[i].distance_to(rig.sole_world(i)) < 0.03,"both feet planted during strike")
				check(absf(rig.sole_world(i).y-actor.node.global_position.y)<0.02,"no floating foot")
		if tick >= 152 and tick < 180:
			distinct[tip.round()] = true
			check(events.is_empty() and art.plant_strikes.hammer_marks.is_empty(),"no effects before contact")
		if row == 0:
			# The steel rim and brow both have to fit below the rack.
			for rim in [Vector2(146,9),Vector2(182,51),Vector2(194,121),Vector2(157,162)]:
				clearance = minf(clearance,tool.to_global(rim - Rig.Mallet.GRIP).y)
			clearance = minf(clearance,rig.joints[2].to_global(Vector2(-30,-50)).y)
			if tick < 180:
				raised = minf(raised,tip.y)
				low = maxf(low,tip.y)
		if tick == 172:
			var previous := tool.global_transform
			art.update_views(0.0)
			check(previous.is_equal_approx(tool.global_transform),"redraw cannot advance weapon")
		var cue: Dictionary = art.hammer_cues.get(z.get_instance_id(),{})
		if not cue.is_empty() and world.now-cue.at < 100.0:
			check(tip.distance_to(cue.ground)<0.05,"steel matches dust")
			check(absf(tool.to_global(Vector2(-136,-126)).y - tool.to_global(Vector2(-111,-48)).y)<1.0,"flat contact face")
	if row == 0:
		print("First lane, closest to HUD ",clearance," px, arc rise ",low-raised," px")
		check(clearance >= 76.0 and low-raised > 42.0,"readable upper-lane strike")
	if cancel:
		check(events.is_empty() and art.plant_strikes.hammer_marks.is_empty(),"no phantom impact")
	else:
		check(distinct.size() >= 26,"continuous downswing across the last half-second")
		check(events == [[target.cell,true]],"single impact on the actual target")
	check(art.hammer_cues.is_empty() and initial.hammer.last_pose.weight == 0.0,"gait resumes")
	await preload("res://tests/scene_cleanup.gd").finish(self,art)
