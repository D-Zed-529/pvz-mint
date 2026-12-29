extends "res://tests/market_roundtrip.gd"
## Exact touchdown, then two more removals while the cloth should already be loose.
## The last 332ms of a drop are staged, but the board owns every hit and deadline.
var world: MintBattle
var stage
var before: bool
var compact: bool

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	dest = args[0]
	if not _isolated(): return _fail("non-disposable user://")
	before = args.has("before")
	compact = args.has("small")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800,480) if compact else Vector2i(1200,720)
	var run := MintRun.new(MintCatalog.from_baseline(),376)
	run.level = 10
	var giant := args.has("giant")
	run.boss_order.assign(["gargantuar" if giant else "winged","dancer","writer"])
	world = MintBattle.new(run)
	world.next_sky = 45000.0
	world.waves.next_regular_ms = 45000.0
	stage = load("res://scenes/battle.tscn").instantiate()
	stage.state = world
	root.add_child(stage)
	stage.set_physics_process(false)
	if giant: await _throw()
	else: await _chutes()

func _tick() -> void:
	await process_frame
	stage._physics_process(1.0/30.0)
	await RenderingServer.frame_post_draw

func _save(label: String) -> void:
	print("MOTION ",label," frame ",Engine.get_frames_drawn()," at ",world.now)
	if root.get_texture().get_image().save_png(dest.path_join(label+".png")) != OK: _fail("frame capture")

func _chutes() -> void:
	var pilot := world.add_boss("winged",1)
	pilot.x = 890.0
	var mouth := world.add_plant("chomper",Vector2i(4,4))
	var riders: Array[MintZombie] = []
	var cloths: Array[Sprite2D] = []
	var grounds: Array[Vector2] = []
	var pre := world.run.coins
	for i in 4:
		var z := world.add_zombie([0,2,4,3][i],["conehead","imp","normal","buckethead"][i],false)
		z.x = [660.0,574.0,mouth.bounds.end.x+3.0,787.0][i]
		z.airdrop_until = 332.0
		riders.append(z)
	for tick in range(1,62):
		if tick == 10:
			var z := riders[0]
			if world.hit(z,1,"pea"): return _fail("airborne hit")
			world.projectiles.append(MintProjectile.new(z.bounds(world.lawn).get_center(),0,z.max_life*2))
		if tick == 13: world.add_plant("jalapeno",Vector2i(2,2))
		await _tick()
		if tick == 9:
			for z in riders:
				var v: Dictionary = stage.art.peeks[z.get_instance_id()]
				if not v.canopy.visible or z.targetable(): return _fail("deployed cloth")
				cloths.append(v.canopy)
				grounds.append(v.chute_ground)
			_save("deployed")
		if tick == 10:
			if riders[0].lethal_source!="pea" or mouth.state!="digesting" or riders[2].life>0.0 or not riders[1].targetable():
				return _fail("first legal contact")
		if tick == 14:
			if riders[1].lethal_source!="jalapeno" or riders[3].life!=riders[3].max_life: return _fail("fire row")
			_save("break")
			var held := []
			for cloth in cloths: held.append(cloth.global_transform)
			var clock := world.now
			stage.paused = true
			for n in 4: await _tick()
			stage.paused = false
			if world.now!=clock: return _fail("pause")
			for i in 4:
				if cloths[i].global_transform!=held[i]: return _fail("paused cloth")
		if tick == 19:
			var drift := []
			for i in 4:
				var cloth := cloths[i]
				var alive := is_instance_valid(cloth) and cloth.is_visible_in_tree()
				var dx := absf(cloth.global_position.x-grounds[i].x) if alive else INF
				var folded := alive and cloth.texture == MintWingedArt.display_chute(2)
				drift.append([alive,folded,dx,alive and cloth.material!=null])
				if not before and (not folded or dx>1.0 or cloth.material!=null): return _fail("cloth ownership %d %s" % [i,drift])
			print("MOTION landed [visible,folded,dx,tinted] pea/fire/swallow/live ",drift)
			_save("turf")
		if tick == 24:
			var hanging := 0
			for cloth in cloths:
				if is_instance_valid(cloth) and cloth.visible: hanging+=1
			print("MOTION cloth visible after normal lifetime ",hanging," coin delta ",world.run.coins-pre)
			if not before and (hanging or not stage.art.loose_canopies.is_empty() or world.run.coins-pre!=6): return _fail("stale cloth or settlement")
	if not stage.art.retired_enemies.is_empty() or not stage.art.swallowed.is_empty(): return _fail("cleanup")
	if not before:
		for i in 3:
			if is_instance_valid(cloths[i]): return _fail("detached cloth leaked")
	print("PASS: observed exit paths, not an acceptance" if before else "PASS: same-tick pea and swallow, subsequent fire, live rider, paused cloth, original fold and cleanup")
	quit()

func _throw() -> void:
	var line := 0 if compact else 2
	var giant := world.add_boss("gargantuar",line,false)
	giant.x = 780.0
	var thrown: Array[MintZombie] = []
	world.imp_thrown.connect(func(_source: MintZombie, imp: MintZombie) -> void: thrown.append(imp))
	var launch := Vector2.ZERO
	var ground := 0.0
	for tick in range(1,33):
		if tick==7: world.hit(giant,giant.max_life*0.60,"pea")
		await _tick()
		if tick==6: _save("carry")
		if tick<7: continue
		if thrown.size()!=1 or thrown[0].bounty or not thrown[0].targetable(): return _fail("real launch")
		var v: Dictionary = stage.art.peeks[thrown[0].get_instance_id()]
		if tick==7:
			ground = v.node.position.y
			launch = v.node.position + v.sprite.position
			_save("release")
		if tick==13: _save("arc")
		if tick==19:
			if v.has("throw_at"): return _fail("held past landing")
			print("MOTION release center ",launch," above ground ",ground-launch.y,"px; landing ",v.node.position," model x ",thrown[0].x)
			_save("land")
	print("PASS: real giant threshold, live imp at release, no extra bounty or repeat throw")
	quit()
