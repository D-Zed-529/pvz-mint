extends SceneTree
## Fixed-seed battle. "probe" compares same-clock GPU frames with/without only
## the loose parts, preserving shadows and occluders. Do not record that pass.
var world: MintBattle
var stage
var folder: String
var group: Array[MintZombie] = []
var probe := false
var baseline := false
var issues := 0
var peak := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	folder = args[0]
	probe = args.has("probe")
	baseline = args.has("baseline")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800,480) if args.has("small") else Vector2i(1200,720)
	var run := MintRun.new(MintCatalog.from_baseline(),597)
	world = MintBattle.new(run)
	world.waves.next_regular_ms = 60000.0
	world.next_sky = 60000.0
	var dense := args.has("dense")
	if dense:
		for i in 45:
			_spawn(i%5,["conehead","buckethead","football"][i%3],190+79*floori(i/5.0))
	else:
		# Start underground and let the actual emergence reverse its direction.
		var worker := _spawn(3,"worker_conehead",world.lawn.origin.x+35.0)
		for tick in 420:
			if worker.mining=="surface" and worker.x>=113.0: break
			world.advance(1.0/60.0)
		if worker.direction()!=1 or worker.mining!="surface": return _fail("worker not surfaced")
		_spawn(0,"conehead",487)
		_spawn(2,"buckethead",677)
		_spawn(4,"football",486)
		_spawn(1,"football",838)
		_spawn(4,"football",858)
		if args.has("arrival"): _spawn(0,"football",world.t.ZOMBIE_SPAWN_X)
	stage = load("res://scenes/battle.tscn").instantiate()
	stage.state = world
	root.add_child(stage)
	var art = stage.art
	await _at(world.now+100.0)
	var coins := run.coins
	var ids := []
	for z in group:
		if not world.hit(z,z.max_life*(0.25 if z.id=="conehead" else 0.50)-1.0,"pea"):
			return _fail("first hit")
		ids.append([z.speed,z.bite,z.bite_interval,z.bounds(world.lawn).size])
	await _at(world.now+150.0)
	if not art.helmet_falls.is_empty() or not art.football_chips.is_empty(): return _fail("early damage")
	var idle := get_node_count()
	if not dense: _shot("whole")
	for pass_id in 2:
		for z in group:
			if pass_id and z.id=="football": continue
			world.hit(z,1.0 if not pass_id else z.life-0.15*z.max_life,"pea")
		await _at(world.now+22.0)
		var parts := _parts()
		var expected := (30 if dense else 3) if pass_id else group.size()
		if parts.size()!=expected: return _fail("wrong debris count "+str(parts.size()))
		var flying: Array[WeakRef] = []
		var stamp := "hat" if pass_id else "chip"
		for part in parts:
			for piece in [part.sprite,part.shadow]: flying.append(weakref(piece))
		for i in group.size():
			var z := group[i]
			var look := "football_damaged" if z.id=="football" else ("zombie" if pass_id else z.id+"_damaged")
			if z.portrait()!=look or ids[i]!=[z.speed,z.bite,z.bite_interval,z.bounds(world.lawn).size]:
				return _fail("threshold or mechanics")
		var born := float(parts[0].at)
		peak = maxi(peak,get_node_count()-idle)
		await _at(born+162.0)
		var hold := world.now
		var pos: Transform2D = parts[0].sprite.transform
		stage.paused = true
		await create_timer(0.115).timeout
		await RenderingServer.frame_post_draw
		if hold!=world.now or parts[0].sprite.transform!=pos: return _fail("paused debris")
		stage.paused = false
		if args.has("arrival") and probe and pass_id==0:
			while world.now<born+329.0: await RenderingServer.frame_post_draw
			var entering: Array[Dictionary] = []
			for part in parts:
				if part.key=="football" and part.plane<200.0: entering.append(part)
			if entering.size()!=1: return _fail("missing first-row contact")
			print("MOTION first touch ",snappedf(world.now-born,0.1)," ms")
			_shot("touch")
			await _probe("touch",entering)
		await _at(born+535.0)
		if not dense:
			_shot(stamp)
			if probe: await _probe(stamp,parts)
		await _at(born+942.0)
		for item in flying:
			if item.get_ref()!=null: return _fail("piece/shadow survived")
		if not art.helmet_falls.is_empty() or not art.football_chips.is_empty(): return _fail("unreleased debris")
		print("MOTION ",stamp," actors=",group.size()," pieces=",parts.size()," freed sprites=",flying.size()," nodes over idle=",get_node_count()-idle)
	if world.zombies_defeated!=0 or run.coins!=coins or world.zombies.size()!=group.size(): return _fail("settlement")
	if not dense and stage.art.peeks[group[0].get_instance_id()].rig.active_item!="pickaxe": return _fail("worker lost tool")
	print("MOTION peak extra live nodes=",peak,"; contact failures=",issues)
	if issues and not baseline: return _fail("part landed off turf or away from its shadow")
	print("PASS: baseline observations only" if baseline else "PASS: real fracture thresholds, worn armor, detachments, pause, cleanup and unchanged rewards")
	quit()

func _parts() -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	for d: MintHelmetFall in stage.art.helmet_falls:
		parts.append({"sprite":d.piece,"shadow":d.shadow,"at":d.started,"plane":d.landing.y,
			"key":"worker" if d.away<0 else "street"})
	for d: Dictionary in stage.art.football_chips:
		parts.append({"sprite":d.chip,"shadow":d.shadow,"at":d.started,"plane":d.ground,"key":"football"})
	return parts

func _probe(stamp: String, parts: Array[Dictionary]) -> void:
	stage.paused = true
	await RenderingServer.frame_post_draw
	var painted := root.get_texture().get_image()
	for item in parts: item.sprite.hide()
	await RenderingServer.frame_post_draw
	var bare := root.get_texture().get_image()
	for item in parts: item.sprite.show()
	stage.paused = false
	var scale := painted.get_width()/1000.0
	var paved := 0
	for item in parts:
		var center: Vector2 = item.sprite.global_position*scale
		var low := -1
		var ink := 0
		var stone := 0
		for y in range(maxi(0,int(center.y-32*scale)),mini(painted.get_height(),ceili(center.y+32*scale))):
			for x in range(maxi(0,int(center.x-32*scale)),mini(painted.get_width(),ceili(center.x+32*scale))):
				var floor_pixel := bare.get_pixel(x,y)
				var delta := painted.get_pixel(x,y)-floor_pixel
				if maxf(absf(delta.r),maxf(absf(delta.g),absf(delta.b)))<0.12: continue
				ink+=1
				low = maxi(low,y)
				# Pale stone to the right of the grass has more red than green;
				# include gray pavement, not any green fringe beyond the logical edge.
				if x>=860*scale and floor_pixel.g<=floor_pixel.r+0.025: stone+=1
		var gap := (low+0.5)/scale-float(item.plane)
		paved += stone
		if ink<15 or stone>0 or absf(gap)>2.5: issues+=1
		print("MOTION ",stamp," ",item.key," center=",center.round()," visible=",ink," onStone=",stone," baseDelta=",snappedf(gap,0.01))
	print("MOTION ",stamp," pixels on pavement=",paved," at ",painted.get_size())

func _spawn(row: int, kind: String, x: float) -> MintZombie:
	var z := world.add_zombie(row,kind,false)
	z.x = x
	group.append(z)
	return z

func _at(ms: float) -> void:
	while world.now<ms:
		if world.done: return _fail("premature breach")
		await physics_frame
	await RenderingServer.frame_post_draw

func _shot(stamp: String) -> void:
	if root.get_texture().get_image().save_png(folder.path_join(stamp+".png"))!=OK: _fail(stamp)

func _fail(why: String) -> void:
	printerr("FAIL: ",why)
	quit(1)
