extends SceneTree
## Real pea contacts. Pause the board and suspend it for a campaign overlay,
## the same two switches used by battle_view. Do not stop the whole SceneTree.
var world: MintBattle
var stage
var folder: String
var actors: Array[MintZombie] = []
var views: Array[Dictionary] = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	folder = args[0]
	var baseline := args.has("baseline")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800,480) if args.has("small") else Vector2i(1200,720)
	var run := MintRun.new(MintCatalog.from_baseline(),599)
	world = MintBattle.new(run)
	world.waves.next_regular_ms = 45000.0
	world.next_sky = 45000.0
	stage = load("res://scenes/battle.tscn").instantiate()
	stage.state = world
	root.add_child(stage)
	var balance := run.coins
	for kind in ["football","imp","pole_vault","exploder","buckethead"]:
		var lane := actors.size()
		var z := world.add_zombie(lane,kind,false)
		z.x = 648.0
		if kind=="pole_vault": z.upgraded = true
		if lane<2: balance += run.kill_coin_reward(z.coin)
		actors.append(z)
	await _at(240.0)
	for z in actors: views.append(stage.art.peeks[z.get_instance_id()])
	var idle := get_processed_tweens().size()
	for z in actors: _pea(z)
	await RenderingServer.frame_post_draw
	var moving := get_processed_tweens().size()
	var start := world.now
	var lean := _angles()
	if lean[4]!=0.0: return _fail("street body owns a separate hit pose")
	for i in 5:
		if actors[i].life!=actors[i].max_life-1.0: return _fail("wrong first contact "+actors[i].id)
		if i<4 and (lean[i]<=0.0 or lean[i]>2.501): return _fail("first response "+str(lean))
	_shot("hit")
	stage.paused = true
	await create_timer(0.19).timeout
	await RenderingServer.frame_post_draw
	if world.now!=start: return _fail("paused battle clock")
	_shot("held")
	var held := _angles()
	stage.paused = false
	await _at(start+160.0)
	if _angles()!=[0.0,0.0,0.0,0.0,0.0]: return _fail("did not settle")
	for z in actors: _pea(z)
	await RenderingServer.frame_post_draw
	for lane in [0,1]: world.add_plant("chomper",Vector2i(4,lane))
	for lane in [2,3]: _pea(actors[lane])
	await RenderingServer.frame_post_draw
	if stage.art.swallowed.size()!=2: return _fail("real bite failed")
	for lane in [2,3]:
		if actors[lane].life!=actors[lane].max_life-3.0: return _fail("missing rapid repeat")
	var caught := world.now
	var expected := _pull(views[0])
	var seen := _angles()
	_shot("pull")
	stage.suspended = true
	await create_timer(0.18).timeout
	await RenderingServer.frame_post_draw
	if world.now!=caught: return _fail("suspended battle clock")
	var overlay := _angles()
	_shot("overlay")
	stage.suspended = false
	var worst := 0.0
	var peak := 0.0
	while world.now<caught+105.0:
		for lane in [0,1]:
			worst = maxf(worst,absf(_pull(views[lane])-rad_to_deg(views[lane].node.rotation)))
		for lane in [2,3]:
			peak = maxf(peak,rad_to_deg(views[lane].node.rotation))
		await RenderingServer.frame_post_draw
	await _at(caught+283.0)
	for i in [0,1]:
		if is_instance_valid(views[i].node): return _fail("swallow residue")
	for i in [2,3,4]:
		if views[i].node.rotation!=0.0: return _fail("actor not returned")
	if world.zombies_defeated!=2 or run.coins!=balance or not stage.art.swallowed.is_empty(): return _fail("settlement")
	print("MOTION ",root.get_texture().get_image().get_size()," idle/hit tweens=",idle,"/",moving," hit=",lean," paused=",held)
	print("MOTION swallow expected ",snappedf(expected,0.001)," observed ",seen," suspended ",overlay," pull max error degrees ",snappedf(worst,0.001)," repeat peak ",snappedf(peak,0.001)," coins ",run.coins)
	if not baseline:
		if moving!=idle: return _fail("per-contact tween allocated")
		if absf(expected-seen[0])>0.001 or absf(expected-seen[1])>0.001: return _fail("swallow not sole transform owner")
		if lean!=held or seen!=overlay or worst>0.001: return _fail("second clock or writer")
		if peak<=0.0 or peak>2.501 or seen[2]<=0.0 or seen[3]<=0.0: return _fail("repeat response lost or stacked")
	print("PASS: before observations only" if baseline else "PASS: paused recoil, interrupted pull ownership, repeated impacts, rig exemption, cleanup and rewards")
	quit()

func _angles() -> Array:
	var result := []
	for v in views: result.append(snappedf(rad_to_deg(v.node.rotation),0.001))
	return result

func _pea(z: MintZombie) -> void:
	world.projectiles.append(MintProjectile.new(z.bounds(world.lawn).get_center(),z.row,1.0))

func _pull(v: Dictionary) -> float:
	return rad_to_deg(-0.27*sin(PI*clampf((world.now-v.swallow_at)/177.0,0.0,1.0)))

func _at(ms: float) -> void:
	while world.now<ms: await RenderingServer.frame_post_draw

func _shot(key: String) -> void:
	if root.get_texture().get_image().save_png(folder.path_join(key+".png"))!=OK: _fail(key)

func _fail(why: String) -> void:
	printerr("FAIL: ",why)
	quit(1)
