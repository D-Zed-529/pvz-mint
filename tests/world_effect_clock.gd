extends SceneTree
## Four real producers: floor lights and runner smoke, plus the two ordinary
## impact clips (newspaper and shovel). No hand-created effect nodes or saves.
var world: MintBattle
var stage
var folder: String
var born := {}
var timers := {}
var active := {}
var fuse_at := 0.0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	folder = args[0]
	var baseline := args.has("baseline")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800,480) if args.has("small") else Vector2i(1200,720)
	_board()
	var wall := world.add_plant("wallnut",Vector2i(2,3))
	var neighbor := world.add_plant("wallnut",Vector2i(2,4))
	var runner := world.add_zombie(3,"exploder",false)
	runner.x = wall.bounds.end.x-3.0
	var news := world.add_zombie(0,"newspaper",false)
	news.x = 357.0
	var guard := world.add_zombie(4,"buckethead",false)
	guard.x = 731.0
	var balance := world.run.coins + world.run.kill_coin_reward(runner.coin)
	await _at(115)
	if runner.action_at<0.0: return _fail("runner fuse")
	fuse_at = runner.action_at + float(world.t.EXPLODER_FUSE_TIME)
	await _at(fuse_at-100.0)
	var lead := world.add_boss("dancer",2,false)
	if lead.followers.size()!=4: return _fail("missing crew")
	if not world.hit(news,news.max_life*0.65,"pea"): return _fail("paper damage")
	await _at(fuse_at+16.0)
	if runner.lethal_source!="runner_soot" or wall.health>0.0 or neighbor.health!=neighbor.max_health: return _fail("wrong blast")
	if not world.shovel(guard.bounds(world.lawn).get_center()) or guard.life!=guard.max_life-100.0: return _fail("shovel")
	await _at(fuse_at+110.0)
	var lamps := _lamps()
	var smoke: Node2D = stage.art.get_node_or_null("RunnerBurst")
	if lamps.size()!=5 or smoke==null or smoke.z_index!=95 or not born.has("newspaper_shard"): return _fail("missing world cue "+str(born))
	active = {"floor":lamps[0],"runner_soot":smoke}
	# Match the actual clip by duration, not insertion order or generated name.
	for child in stage.art.get_children():
		var anim := child.get_node_or_null("AnimationPlayer") as AnimationPlayer
		if anim==null or anim.current_animation!="impact": continue
		if is_equal_approx(anim.speed_scale,2.0): active.newspaper_shard = child
		if is_equal_approx(anim.speed_scale,1.0/0.36): active.shovel = child
	if active.size()!=4 or lamps[0].z_index!=5: return _fail("clip pairing or layer "+str(active.keys()))
	# Durations of AnimationPlayer clips refer to the first display of pose zero.
	var first := born.duplicate()
	if not baseline:
		for key in ["newspaper_shard","shovel"]:
			first[key] = active[key].get_node("AnimationPlayer").get_meta("landed_at")
			if first[key]<born[key] or first[key]-born[key]>34.0: return _fail("impact start lag")
	var sample := _snapshot()
	if sample[0]<=0.0 or sample[0]>=1.0 or sample[1]<=0.0: return _fail("outside active interval "+str(sample))
	var hold := world.now
	var rng := world.run.rng.state
	_shot("live")
	stage.paused = true
	await _delay(0.16)
	_shot("paused")
	var paused_sample := _snapshot()
	if hold!=world.now or rng!=world.run.rng.state: return _fail("paused simulation")
	stage.paused = false
	await _at(hold+31.0)
	var resumed := _snapshot()
	if resumed==sample: return _fail("resume did not animate")
	hold = world.now
	rng = world.run.rng.state
	stage.suspended = true
	_shot("resumed")
	await _delay(0.76)
	_shot("overlay")
	if hold!=world.now or rng!=world.run.rng.state: return _fail("suspended simulation")
	var overlay := _snapshot()
	print("MOTION ",root.get_texture().get_image().get_size()," phase/smoke alpha/paper scale/shovel scale ",sample," paused ",paused_sample," resumed ",resumed," suspended ",overlay)
	if not baseline and (sample!=paused_sample or resumed!=overlay): return _fail("world effect escaped clock")
	stage.suspended = false
	while world.now<hold+680.0:
		for key in active:
			if not is_instance_valid(active[key]) and not timers.has(key):
				timers[key] = snappedf(world.now-first[key],0.1)
		await RenderingServer.frame_post_draw
	if timers.size()!=4 or _lamps().size()!=0 or world.zombies_defeated!=1 or world.run.coins!=balance:
		return _fail("lifetime or rewards "+str(timers))
	if not baseline:
		if not stage.art.board_tweens.is_empty() or not stage.art.landing_clips.is_empty(): return _fail("stale tracks")
		var lengths := {"floor":660.0,"runner_soot":600.0,"newspaper_shard":500.0,"shovel":360.0}
		for key in lengths:
			if absf(timers[key]-lengths[key])>35.0: return _fail("duration "+str(timers))
	print("MOTION expiries ms ",timers," fuse error ms ",snappedf(born.runner_soot-fuse_at,0.1)," reward ",balance," RNG ",world.run.rng.state," now ",snappedf(world.now,0.1))
	_shot("clear")
	# Leave a second board with a live burst and lights. A fresh scene must not
	# inherit their children, paused tweens or callbacks.
	stage.queue_free()
	await RenderingServer.frame_post_draw
	_board()
	var target := world.add_plant("wallnut",Vector2i(3,3))
	var extra := world.add_zombie(3,"exploder",false)
	extra.x = target.bounds.end.x-2.0
	await _at(60.0)
	await _at(extra.action_at+float(world.t.EXPLODER_FUSE_TIME)+30.0)
	world.add_boss("dancer",2,false)
	await _at(world.now+80.0)
	var old := _lamps()
	var burst: Node2D = stage.art.get_node_or_null("RunnerBurst")
	if burst==null or old.size()!=5: return _fail("in-flight teardown setup")
	old.append(burst)
	var previous: Node = stage
	stage.suspended = true
	stage.queue_free()
	await RenderingServer.frame_post_draw
	_board()
	await _at(150.0)
	for node in old:
		if is_instance_valid(node): return _fail("old cue survived")
	if is_instance_valid(previous) or not _lamps().is_empty() or stage.art.has_node("RunnerBurst") or not born.is_empty() or get_processed_tweens().size()!=0:
		return _fail("new board inherited effects")
	print("PASS: observation only" if baseline else "PASS: real dancers, runner, shattered paper and shovel, pause, overlay, resume, expiry, exit while active, fresh board")
	quit()

func _board() -> void:
	var run := MintRun.new(MintCatalog.from_baseline(),600)
	run.level = 10
	run.boss_order.assign(["dancer","gargantuar","writer"])
	run.passives = {"shovel_knight":"white"}
	world = MintBattle.new(run)
	world.waves.next_regular_ms = 45000.0
	world.next_sky = 45000.0
	world.t = world.t.duplicate()
	world.t.ZOMBIE_SPAWN_X = 755.0
	stage = load("res://scenes/battle.tscn").instantiate()
	stage.state = world
	root.add_child(stage)
	born.clear()
	world.dance_summon.connect(func(_lead: MintZombie,_crew: Array[MintZombie]) -> void: born.floor = world.now)
	world.effect.connect(func(kind: String,_at_pos: Vector2,_size: Vector2,_seconds: float) -> void: born[kind] = world.now)

func _lamps() -> Array[Node]:
	return stage.art.get_children().filter(func(node: Node) -> bool:
		return node is Sprite2D and node.material is ShaderMaterial and node.material.shader.resource_path.ends_with("dance_floor.gdshader"))

func _snapshot() -> Array:
	var values := []
	for key in ["floor","runner_soot","newspaper_shard","shovel"]:
		if not is_instance_valid(active[key]):
			values.append(-1.0)
			continue
		var node: Node2D = active[key]
		if key=="floor": values.append(snappedf(node.material.get_shader_parameter("phase"),0.0001))
		elif key=="runner_soot": values.append(snappedf(node.get_node("Smoke").modulate.a,0.0001))
		else: values.append(snappedf(node.scale.x,0.0001))
	return values

func _delay(seconds: float) -> void:
	await create_timer(seconds).timeout
	await RenderingServer.frame_post_draw

func _at(ms: float) -> void:
	while world.now<ms: await RenderingServer.frame_post_draw

func _shot(label: String) -> void:
	if root.get_texture().get_image().save_png(folder.path_join(label+".png"))!=OK: _fail(label)

func _fail(why: String) -> void:
	printerr("FAIL: ",why)
	quit(1)
