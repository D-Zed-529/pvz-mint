extends SceneTree
## Cross the real fear boundary twice, including a six-frame reversal.
## The shot after hiding must come from the rising spout on its first tick.
const Rig := preload("res://scripts/ui/scaredy_rig.gd")
const DT := 1.0 / 60.0
var failure := ""

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok and failure.is_empty(): failure = message

func _run() -> void:
	var world := MintBattle.new(MintRun.new(MintCatalog.from_baseline(),782))
	world.waves.next_regular_ms = 90000.0
	world.next_sky = INF
	var p := world.add_plant("coffee_shroom",Vector2i(4,2))
	p.born = -3000.0
	p.mint_until = 8000.0
	world.evolve_shroom(p)
	var target := world.add_zombie(2,"buckethead",false)
	target.speed = 0.0
	var art = load("res://scripts/ui/battle_art.gd").new()
	root.add_child(art)
	art.connect_model(world,MintLawnProjection.new(world.lawn))
	var original: Texture2D
	var prev := Vector2.ZERO
	var travel := 0.0
	var maximum_step := 0.0
	var fired_on_rise := false
	for tick in 156:
		if tick in [0,72,116]: target.x = 740.0
		if tick in [27,110]: target.x = p.bounds.end.x+6
		world.advance(DT)
		art.update_views(DT)
		var actor: Dictionary = art.peeks[p.get_instance_id()]
		var rig: Rig = actor.stem_rig
		if not original: original = actor.sprite.texture
		check(actor.sprite.texture == original and actor.expression.visible,"swapped artwork or lost eyes")
		check(rig.cap.get_parent() == rig.cheek and rig.tube.get_parent() == rig.cheek,"detached cap or tube")
		check(rig.skin(Vector2(0.65,0.92)) == Vector2(0.65,0.92),"sliding heel")
		for key in ["scaredy_joints","scaredy_axes"]:
			check(actor.sprite.material.get_shader_parameter(key) == actor.mint_rim.material.get_shader_parameter(key),"ward mismatch")
		var pin: Vector2 = rig.skin(Vector2(0.50,0.04))*rig.size*actor.sprite.scale
		if tick > 0: maximum_step = maxf(maximum_step,prev.distance_to(pin))
		prev = pin
		travel = maxf(travel,pin.y)
		if tick == 31:
			var pose := [rig.cap.transform,rig.tube.transform,rig.joints,rig.speed]
			art.update_views(0.2)
			check(pose == [rig.cap.transform,rig.tube.transform,rig.joints,rig.speed],"pose changed on a held clock")
		if tick == 64: check(p.shroom_scared and rig.tucked > 0.99,"failed to tuck")
		if tick == 115: check(rig.tucked > 0.45 and rig.tucked < 0.99,"no intermediate pose")
		if tick == 154: check(not p.shroom_scared and absf(rig.tucked) < 0.005,"failed to settle")
		if p.last_shot == world.now and rig.tucked > 0.5 and not art.plant_launch.muzzles.is_empty():
			var mark: Vector3 = art.plant_launch.muzzles.values()[0]
			var socket := rig.to_local(rig.tube.to_global(Vector2(rig.tube.length,0)))/rig.size
			var skinned := MintPeaMotion.port(socket,rig.bend,rig.split,rig.limb,rig.roll,rig.flex)
			var point: Vector2 = art.plant_launch.to_local(rig.to_global(skinned*rig.size))
			check(point.distance_to(Vector2(mark.x,mark.y)) < 0.005,"spore missed the moving port")
			fired_on_rise = true
	check(fired_on_rise,"no release on wake")
	check(travel > 27.0 and maximum_step < 9.0,"cap stuck or teleported")
	world.evolve_shroom(p)
	art.update_views(0.0)
	var next: Dictionary = art.peeks[p.get_instance_id()]
	check(next.sprite.material.get_shader_parameter("scaredy_joints") == Vector4.ZERO,"stale fold after evolution")
	await preload("res://tests/scene_cleanup.gd").finish(self,art)
	if failure.is_empty(): print("PASS: continuous cap, reversal, held clock, moving release, mint and evolution. Max step ",maximum_step)
	else: printerr("FAIL: ",failure)
	quit(int(not failure.is_empty()))
