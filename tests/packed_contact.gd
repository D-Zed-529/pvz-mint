extends "res://tests/market_roundtrip.gd"
## Same board at two sizes. Stage a nearly armed mine and already worn thorns.
## The engine owns every attack, reflection, launch, collision, drop and expiry.
func _enemy(world: MintBattle, kind: String, x: int, y: int) -> MintZombie:
	var z := world.add_zombie(y,kind,false)
	z.x = world.lawn.cell_rect(Vector2i(x,y)).get_center().x-z.width*0.5
	z.last_bite = world.now
	return z

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty(): return _fail("temporary folder")
	dest = args[0]
	if not _isolated(): return _fail("refuse live profile")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800,480) if args.has("small") else Vector2i(1200,720)
	var run := MintRun.new(MintCatalog.from_baseline(),19)
	run.level = 11
	for pair in [["high_risk_mine","purple"],["butter_time","gold"],["thorn_nut","gold"]]:
		if not run.acquire_passive(pair[0],pair[1]): return _fail("loadout "+pair[0])
	var world := MintBattle.new(run)
	world.next_sky = 60000.0
	world.waves.next_regular_ms = 60000.0
	var mine := world.add_plant("potato_mine",Vector2i(4,2))
	world.add_plant("corn_thrower",Vector2i(3,0))
	var mid := world.add_plant("wallnut",Vector2i(2,4))
	var low := world.add_plant("wallnut",Vector2i(6,4))
	world.now = mine.ready_at-570.0
	var start := world.now
	var coins := run.coins
	var target := _enemy(world,"buckethead",5,0)
	var witnesses := [_enemy(world,"buckethead",6,0),_enemy(world,"buckethead",3,1),_enemy(world,"buckethead",5,1)]
	var hit := [_enemy(world,"buckethead",4,2),_enemy(world,"normal",4,2),_enemy(world,"buckethead",4,1),
		_enemy(world,"normal",3,2),_enemy(world,"buckethead",5,2),_enemy(world,"conehead",4,3)]
	var chewers := [_enemy(world,"normal",3,4),_enemy(world,"buckethead",7,4)]
	var hp := []
	for i in 2:
		var p: MintPlant = [mid,low][i]
		var z: MintZombie = chewers[i]
		p.damage(p.max_health*(i+1)/3.0-z.bite/2.0,start-1500.0,run)
		hp.append(p.health)
		z.x = p.bounds.end.x-3.0
		z.last_bite = start-z.bite_interval+460.0
	var chance := float(run.passive_value("butter_time"))
	for roll in 100:
		run.rng.seed = roll
		if run.rng.randf()<chance and run.rng.randf()>=chance:
			run.rng.seed = roll
			break
	var fired := []
	var landed := []
	var exploded := []
	world.plant_fired.connect(func(_p): fired.append(roundi(world.now-start)))
	world.corn_landed.connect(func(kind,_at,_row,victim): landed.append([kind,roundi(world.now-start),victim==target]))
	world.plant_impact.connect(func(kind,_p,_foot,mask,duration):
		if kind=="mine": exploded.append([roundi(world.now-start),mask.size(),duration]))
	var stage = load("res://scenes/battle.tscn").instantiate()
	stage.state = world
	root.add_child(stage)
	stage.set_process(false)
	stage.set_physics_process(false)
	await process_frame
	var art = stage.art
	var fx = art.plant_strikes
	var peak := 0
	var contacted := 0
	var opaque := 0
	var centers := Rect2()
	var lowest := INF
	var snap := []
	var wear := []
	var last := []
	var hold := []
	var masks := []
	for step in 66:
		stage.paused = step in [23,24,25,26]
		var before := world.now
		stage._physics_process(1.0/30)
		stage._process(1.0/30)
		var now := world.now
		var states := []
		for p in [mid,low]:
			var v: Dictionary = art.peeks[p.get_instance_id()]
			states.append(v.shell_wear)
			if v.sprite.texture!=MintPlantCombatArt.guard_pose(1,v.shell_wear): return _fail("thorn cel")
		if states!=last:
			wear.append([roundi(now-start),states])
			last = states
		var breaking_now: bool = wear.size()==2 and roundi(now-start)-wear[1][0]<355
		if not args.has("baseline"):
			if fx.shell_chips.size()!=(2 if breaking_now else 0): return _fail("chips on entry/hold/expiry")
			if breaking_now and (fx.shell_chips[0].stage!=1 or fx.shell_chips[1].stage!=2): return _fail("chip grade")
		peak = maxi(peak,fx.shell_chips.size())
		if not fx.active.is_empty():
			var impact: Dictionary = fx.active.front()
			if impact.tiles.size()!=5 or impact.edges.size()!=24 or fx.active.size()!=1: return _fail("cross geometry")
			if masks.is_empty():
				if args.has("mine-reach"):
					var tips: Array[Vector4] = impact.mine_tips
					var directions: Array[Vector2] = []
					for tip: Vector4 in tips:
						var point := Vector2(tip.x, tip.y)
						var inward := Vector2(tip.z, tip.w)
						if not impact.tiles.any(func(tile: Rect2) -> bool: return tile.grow(-2.0).has_point(point)): return _fail("cue outside hit tiles")
						if inward in directions: return _fail("duplicate cue direction")
						directions.append(inward)
					if directions.size() != 4: return _fail("missing cue at a cross tip")
					print("RANGE ", tips)
				for rect: Rect2 in impact.tiles: masks.append(rect.get_center().round())
				if hit[0].bounds(world.lawn).get_center().distance_to(hit[1].bounds(world.lawn).get_center())>1.0: return _fail("not stacked")
		if not exploded.is_empty() and (fx.active.is_empty()!=(roundi(now-start)-exploded[0][0]>=500)): return _fail("mine lifetime")
		var view: Dictionary = art.peeks[target.get_instance_id()]
		var tags: Dictionary = view.get("statuses",{})
		if (tags.has("butter") and tags.butter.visible)!=(target.butter_until>now): return _fail("stale mark")
		if target.butter_until>now:
			var cap: Sprite2D = view.rig.gear
			var mark: Sprite2D = tags.butter
			var local := cap.to_local(mark.global_position)
			centers = Rect2(local,Vector2.ZERO) if contacted==0 else centers.expand(local)
			contacted += 1
			if cap.is_pixel_opaque(local): opaque += 1
			lowest = minf(lowest,(mark.global_transform*mark.get_rect()).position.y)
			if view.rig.active_gear!="buckethead" or not tags.frost.visible: return _fail("thick helmet")
		if step>=22 and step<=27:
			var pose := [fx.clock,fx.active.size(),view.rig.gear.global_transform,art.peeks[mid.get_instance_id()].sprite.global_transform]
			if step==22: hold = pose
			elif (before==now)!=stage.paused or (hold==pose)!=stage.paused: return _fail("hold")
		await RenderingServer.frame_post_draw
		if step in [11,16,17,19,22,34,54]:
			snap.append([step,roundi(now-start),fx.shell_chips.size()])
			if root.get_texture().get_image().save_png(dest.path_join(str(step)+".png"))!=OK: return _fail("capture")
	if exploded.size()!=1 or exploded[0][1]!=2 or masks.size()!=5: return _fail("single cross")
	for z: MintZombie in hit:
		if not is_equal_approx(z.max_life-z.life,1200.0): return _fail("mine damage "+str([z.max_life,z.life]))
	for z: MintZombie in witnesses:
		if z.life!=z.max_life or z.butter_until>world.now: return _fail("diagonal or neighbor hit")
	for i in 2:
		var z: MintZombie = chewers[i]
		var p: MintPlant = [mid,low][i]
		if not is_equal_approx(hp[i]-p.health,z.bite) or not is_equal_approx(z.max_life-z.life,z.bite*0.5): return _fail("thorn reflection")
	print("MOTION ",root.size," wear ",wear," chip peak ",peak," fire ",fired," corn ",landed," blast ",exploded," centers ",masks)
	print("MOTION crown-local ",centers," opaque ",opaque,"/",contacted," mark top ",lowest," shots ",snap," kills ",world.zombies_defeated," coins ",run.coins-coins," RNG ",run.rng.state)
	if world.zombies_defeated!=3 or run.coins-coins!=5: return _fail("rewards")
	if wear.size()!=2 or last!=[1,2] or landed.size()!=2 or landed[0][0]!="butter" or not landed[0][2] or landed[1][0]!="normal": return _fail("stages or butter")
	if contacted<30 or contacted!=opaque or centers.size.length()>0.1 or lowest<79.0 or target.butter_until>world.now or not fx.shell_chips.is_empty() or not fx.active.is_empty(): return _fail("cleanup or HUD")
	stage.queue_free()
	await _frames(2)
	if is_instance_valid(fx): return _fail("retained effects")
	print("PASS: six in a mine cross (two stacked), spared diagonals, worn thorns reflect, butter on live bucket, pause and cleanup")
	quit()
