extends SceneTree
## Actual launches first, then a chomper on the lawn. Never assign a projectile
## to the victim: the original landing lane and actual later collision win.
var folder: String
var world: MintBattle
var stage
var landed := {}
var swallowed := []
var bite_times := []
var launches := {}
var pre_gap := {}
var last_draw := {}
var paths := {}

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	folder = args[0]
	var baseline := args.has("baseline")
	var pop := args.has("pop")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800,480) if args.has("small") else Vector2i(1200,720)
	var run := MintRun.new(MintCatalog.from_baseline(),598)
	run.passives = {"popcorn_corn":"gold"} if pop else {"butter_time":"gold"}
	world = MintBattle.new(run)
	world.waves.next_regular_ms = 45000.0
	world.next_sky = 45000.0
	stage = load("res://scenes/battle.tscn").instantiate()
	stage.state = world
	root.add_child(stage)
	var victims: Array[MintZombie] = []
	var balance := run.coins
	for lane in 5:
		var z := world.add_zombie(lane,"buckethead" if lane==1 else "normal",false)
		z.x = 641.0
		victims.append(z)
		balance += run.kill_coin_reward(z.coin)
	for lane in [1,2,3,4,0]:
		world.add_plant("peashooter" if lane==0 else "corn_thrower",Vector2i(2,lane))
	# A real N/B/N/B roll with fixed source order. No projectile or result edits.
	if not pop:
		var chance := float(run.passive_value("butter_time"))
		for candidate in 2000:
			run.rng.seed = candidate
			if run.rng.randf()>=chance and run.rng.randf()<chance and run.rng.randf()>=chance and run.rng.randf()<chance:
				run.rng.seed = candidate
				break
	world.chomper_bite.connect(func(_p: MintPlant, z: MintZombie) -> void:
		swallowed.append(z)
		bite_times.append(world.now))
	world.corn_landed.connect(func(kind: String, at: Vector2, row: int, z: MintZombie) -> void:
		landed[row] = [kind,at,z,world.now])
	await _at(180)
	for p: MintProjectile in world.projectiles: launches[p.row] = p
	if launches.size()!=5 or launches[0].type!="pea": return _fail("first volley "+str(launches.keys()))
	for lane in [1,2,3,4]:
		var p: MintProjectile = launches[lane]
		var expected := "popcorn" if pop else ("normal" if lane%2 else "butter")
		if p.type!="corn" or p.corn_variant!=expected: return _fail("wrong release "+str(lane))
	for lane in [1,2,3,4]:
		paths[lane] = stage.art.peeks[launches[lane].get_instance_id()].lob
	var pea_y: float = launches[0].position.y
	world.hit(victims[1],victims[1].life*0.5,"pea")
	world.burn(victims[1],1800.0)
	await _at(418)
	if stage.art.helmet_falls.size()!=1: return _fail("flying helmet fragment")
	var fragment: MintHelmetFall = stage.art.helmet_falls[0]
	var mark: Sprite2D = stage.art.peeks[victims[1].get_instance_id()].statuses.flame
	_shot("launched")
	for lane in [0,1,2,3]:
		world.add_plant("chomper",Vector2i(4,lane))
	await _at(495)
	if swallowed.size()!=4 or mark.visible or not is_instance_valid(fragment) or stage.art.helmet_falls.size()!=1: return _fail("bite vs attached state vs loose gear")
	for p: MintProjectile in launches.values():
		if p not in world.projectiles or not stage.art.peeks.has(p.get_instance_id()): return _fail("shot was swallowed")
	var follow := world.add_zombie(0,"conehead",false)
	follow.x = 760.0
	var replacement := world.add_zombie(3,"buckethead",false)
	replacement.x = 633.0
	_shot("taken")
	var brief: MintProjectile = launches[1]
	var hold := world.now
	var loc: Vector2 = stage.art.peeks[brief.get_instance_id()].node.position
	var loose := fragment.piece.position
	stage.paused = true
	await create_timer(0.12).timeout
	await RenderingServer.frame_post_draw
	if world.now!=hold or stage.art.peeks[brief.get_instance_id()].node.position!=loc or fragment.piece.position!=loose: return _fail("pause")
	stage.paused = false
	var finish := world.now+(brief.flight-brief.elapsed)*1000.0
	await _at(finish-100)
	world.add_plant("chomper",Vector2i(4,4))
	while landed.size()<4 and world.now<finish+150:
		for lane in [1,2,3,4]:
			var p: MintProjectile = launches[lane]
			var v: Dictionary = stage.art.peeks.get(p.get_instance_id(),{})
			if not v.is_empty():
				var actor: Node2D = v.node
				var sprite: Sprite2D = v.sprite
				var bottom := (sprite.transform*sprite.get_rect()).end.y
				pre_gap[lane] = snappedf(v.shadow.position.y-actor.position.y-bottom,0.1)
				last_draw[lane] = actor.position
				if v.lob != paths[lane] or actor.position.distance_to(paths[lane].point(p.elapsed / p.flight)) > 0.1:
					return _fail("flight changed after bite")
		await RenderingServer.frame_post_draw
	if landed.size()!=4 or swallowed.size()!=5: return _fail("real throws and bite timings")
	if launches[0].position.y!=pea_y or launches[0] not in world.projectiles: return _fail("straight pea must not drop")
	for lane in [1,2,3,4]:
		var p: MintProjectile = launches[lane]
		var strike: Array = landed[lane]
		if strike[1]!=p.landing or strike[0]!=p.corn_variant or strike[2]!=(replacement if lane==3 and not pop else null):
			return _fail("wrong collision or retarget")
	var layer: MintProjectileEffects = stage.art.corn_ground_fx if pop else stage.art.projectile_fx
	if layer.corn_bursts.size()!=4: return _fail("missing real event")
	var drops := 0
	var head_hits := 0
	for cue in layer.corn_bursts:
		if cue.hit:
			var head: Vector2 = stage.art.peeks[replacement.get_instance_id()].node.position
			if pop or cue.variant!="normal" or cue.get("drop_ms",0.0)!=0.0: return _fail("false hit")
			if absf(cue.at.x-head.x)>40.0 or head.y-cue.at.y<65.0: return _fail("not a head contact")
			head_hits+=1
			continue
		var cell: Vector2i = world.lawn.cell_at(stage.projection.world_at(cue.at))
		var expected: Vector2 = stage.projection.point(Vector2(launches[cell.y].landing.x,world.lawn.cell_rect(Vector2i(0,cell.y)).end.y-9.0))
		if absf(expected.y-cue.at.y)>0.1: return _fail("drop is not on lawn")
		if pop and not cue.at.is_equal_approx(expected): return _fail("popcorn drifted from ground target")
		if cue.get("drop_ms",0.0)>0.0:
			drops+=1
			var arc = paths[cell.y]
			if pop or cue.miss != arc or last_draw[cell.y].distance_to(arc.finish)>18.0:
				return _fail("handoff at the wrong point")
			var touchdown: Vector2 = arc.point(1.0 + cue.drop_ms / arc.duration_ms)
			if touchdown.distance_to(cue.at - Vector2(0, cue.span * 0.35))>0.1 or cue.at.y<=arc.finish.y:
				return _fail("miss must continue to grass on the launch curve")
	if not baseline:
		if drops!=(0 if pop else 3): return _fail("only unreceived kernels and butter may fall")
		if head_hits!=(0 if pop else 1): return _fail("only direct shots can hit the replacement")
		if pop:
			for lane in [1,2,3,4]:
				if pre_gap[lane]>8.0: return _fail("missed popcorn not meeting its ground burst")
		if bite_times.back()>=landed[4][3] or landed[4][3]-bite_times.back()>100: return _fail("not a last-moment bite")
	if args.has("hold"):
		hold = world.now
		stage.paused = true
		await create_timer(0.14).timeout
		await RenderingServer.frame_post_draw
		if world.now!=hold or layer.now!=hold or layer.corn_bursts.size()!=4: return _fail("residual motion advanced during pause")
		stage.paused = false
	_shot("impact")
	print("MOTION ",root.get_texture().get_image().get_size()," mode=",("popcorn" if pop else "mixed")," last sprite bounds to turf ",pre_gap,"; residual flights=",drops,"; model arrival=",snappedf(landed[1][3],0.1)," late swallow ",snappedf(bite_times.back(),0.1))
	await _at(finish+118.0)
	_shot("grass")
	await _at(finish+740.0)
	if layer.corn_bursts.size()!=0 or not stage.art.swallowed.is_empty() or not stage.art.helmet_falls.is_empty(): return _fail("residue")
	# Row 0 is also inside the neighboring popcorn burst.
	var adjacent: float = launches[1].amount if pop else 0.0
	if not is_equal_approx(follow.life,follow.max_life-launches[0].amount-adjacent): return _fail("straight shot or adjacent effect: "+str(follow.max_life-follow.life))
	# Three adjacent popcorn landings can legitimately reach the new lane-3 target.
	var damage: float = launches[3].amount*(3 if pop else 1)
	if replacement.life!=replacement.max_life-damage or replacement.butter_until>0.0 or follow.burn_until>0.0 or replacement.burn_until>0.0:
		return _fail("unexpected later hit "+str(replacement.max_life-replacement.life))
	if world.zombies_defeated!=5 or world.zombies.size()!=2 or run.coins!=balance: return _fail("reward duplicated")
	print("MOTION straight damage ",follow.max_life-follow.life-adjacent," adjacent ",adjacent," legal later damage ",damage,"; swallowed 5; coins ",run.coins)
	print("PASS: baseline observations only" if baseline else "PASS: no mid-air removal, unchanged valid collisions and rewards, detached armor, flight pause and cleanup")
	await preload("res://tests/scene_cleanup.gd").finish(self, stage)
	quit()

func _at(ms: float) -> void:
	while world.now<ms: await RenderingServer.frame_post_draw

func _shot(label: String) -> void:
	if root.get_texture().get_image().save_png(folder.path_join(label+".png"))!=OK: _fail(label)

func _fail(why: String) -> void:
	printerr("FAIL: ",why)
	quit(1)
