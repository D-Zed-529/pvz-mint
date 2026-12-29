extends SceneTree
## Same battle: two interrupted meals, natural swallow, knockdown, ash and squash.
## "baseline" observes old artifacts, it never certifies the fixture.
var world: MintBattle
var view
var folder: String
var bitten: Array[MintZombie] = []
var prey: Array[MintZombie] = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	folder = args[0]
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800,480) if args.has("small") else Vector2i(1200,720)
	var run := MintRun.new(MintCatalog.from_baseline(),596)
	run.level = 3
	world = MintBattle.new(run)
	world.waves.next_regular_ms = 45000.0
	world.next_sky = 45000.0
	world.sun = 900
	world.chomper_bite.connect(func(_p: MintPlant, z: MintZombie) -> void: bitten.append(z))
	view = load("res://scenes/battle.tscn").instantiate()
	view.state = world
	root.add_child(view)
	var coins := run.coins
	for id in ["normal","buckethead","conehead","football","conehead"]:
		var lane := prey.size()
		var nut := world.add_plant("wallnut",Vector2i(5 if lane%2 else 2,lane))
		var z := world.add_zombie(lane,id,false)
		z.x = nut.bounds.end.x-2.0
		z.last_bite = 935.0-z.bite_interval
		prey.append(z)
		coins += run.kill_coin_reward(z.coin)
	var neighbor := world.add_zombie(0,"buckethead",false)
	neighbor.x = world.lawn.cell_rect(Vector2i(8,0)).position.x
	await _at(250.0)
	var crush := world.add_plant("squash",Vector2i(3,4))
	await _at(530.0)
	var art = view.art
	var actors: Array[Dictionary] = []
	for z in prey:
		if not z.attacking: return _fail("expected ongoing bite "+z.id)
		actors.append(art.peeks[z.get_instance_id()])
	for i in [0,1,2,4]:
		var rig: MintWalkerVisual = actors[i].rig
		if rig.street == null or not rig.street.visible or rig.street.meal.reach <= 0.0 or rig.gear.visible != (i != 0):
			return _fail("street pose or equipment "+prey[i].id)
	if not actors[3].has("meal") or not actors[3].meal.visible: return _fail("athletic grip")
	_shot("grasp")
	# Trigger the actual contact, status and helmet paths before the interruption.
	for z: MintZombie in prey+[neighbor]:
		for family in ["ice","fire"]:
			var shot := MintProjectile.new(z.bounds(world.lawn).get_center(),z.row,1.0)
			shot.element = family
			shot.slow = 0.2
			world.projectiles.append(shot)
		var butter := MintProjectile.new(Vector2.ZERO,z.row,1.0)
		butter.corn_variant = "butter"
		butter.landing = z.bounds(world.lawn).get_center()
		world._corn_impact(butter,[z])
	await _at(world.now+25.0)
	var witness: Dictionary = art.peeks[neighbor.get_instance_id()]
	var count := 0
	for actor: Dictionary in actors+[witness]:
		count += _tags(actor)
	if count != 30 or not actors[3].meal.visible or not actors[1].rig.gear.visible:
		return _fail("frozen grasp and combined tags count="+str(count))
	_shot("marked")
	var cost := world.card_cost("chomper")
	if not world.plant_seed("chomper",Vector2i(6,1)): return _fail("legal mid-bite planting")
	# Second chomper is a fixture placement; the real plant step claims both victims.
	world.add_plant("chomper",Vector2i(6,3))
	var pepper := world.add_plant("jalapeno",Vector2i(1,2))
	pepper.ready_at = world.now
	var final_shot := MintProjectile.new(prey[0].bounds(world.lawn).get_center(),0,prey[0].life)
	world.projectiles.append(final_shot)
	await _at(world.now+22.0)
	if bitten.size()!=2 or not bitten.has(prey[1]) or not bitten.has(prey[3]) or art.swallowed.size()!=2 or art.retired_enemies.size()!=2:
		return _fail("two swallows, knockdown and ash")
	if prey[0].lethal_source!="pea" or prey[2].lethal_source!="jalapeno" or not actors[2].has("ash") or actors[0].has("ash"):
		return _fail("ordinary vs charred")
	if _tags(actors[0])+_tags(actors[2]) or _tags(witness)!=5: return _fail("other branch or active neighbor")
	var start := float(actors[1].swallow_at)
	var stale := [_tags(actors[1]),_tags(actors[3])]
	var before: Transform2D = actors[3].node.transform
	if not actors[1].rig.gear.is_visible_in_tree() or not actors[3].meal.is_visible_in_tree() or actors[1].meter.visible or actors[3].meter.visible:
		return _fail("detached body or lingering meter")
	var live_fx: int = art.projectile_fx.bursts.size()
	var credit = art.scatter_batches.credit
	if live_fx == 0 or not credit.visible: return _fail("valid impact or coin effect clipped")
	_shot("taken")
	view.paused = true
	var frozen := world.now
	await create_timer(0.17).timeout
	await RenderingServer.frame_post_draw
	if world.now!=frozen or art.projectile_fx.bursts.size()!=live_fx or not credit.visible: return _fail("paused simulation/FX")
	var drift := absf(before.get_rotation()-actors[3].node.rotation)
	_shot("paused")
	view.paused = false
	await _at(start+87.0)
	_shot("pull")
	if not args.has("baseline") and _tags(actors[1])+_tags(actors[3])!=0: return _fail("tags reappeared during pull")
	if not actors[1].rig.gear.is_visible_in_tree() or not actors[3].meal.is_visible_in_tree() or art.swallowed.size()!=2 or _tags(witness)!=5:
		return _fail("victim or active neighbor dropped early")
	if prey[4].lethal_source!="squash": return _fail("crush "+str(crush.state_at))
	await _at(start+249.0)
	for i in [1,3,4]:
		if is_instance_valid(actors[i].node) or is_instance_valid(actors[i].shadow): return _fail("victim residue "+str(i))
	if not art.swallowed.is_empty() or not art.helmet_falls.is_empty() or not credit.visible: return _fail("late swallow, false helmet or early credit loss")
	_shot("cleared")
	await _at(start+693.0)
	if art.retired_enemies.size()!=1 or not art.retired_enemies[0].has("ash") or credit.visible or not art.projectile_fx.bursts.is_empty():
		return _fail("knockdown/ash/particles clocks")
	await _at(start+1460.0)
	if not art.retired_enemies.is_empty() or not art.projectile_fx.corn_bursts.is_empty() or credit.multimesh.visible_instance_count!=0:
		return _fail("residue after exit")
	if world.zombies_defeated!=5 or run.coins!=coins or world.sun!=900-cost or world.zombies.size()!=1 or world.zombies[0]!=neighbor:
		return _fail("unexpected gameplay or settlement")
	_shot("clean")
	print("MOTION ",root.get_texture().get_image().get_size()," live tags ",count,"; retired tags [bucket, football] ",stale,"; held rotation drift rad ",snappedf(drift,0.0001),"; contacts held ",live_fx,"; elapsed to pause ",snappedf(frozen-start,0.1)," ms; kills 5 coins ",coins)
	if not args.has("baseline") and (stale!=[0,0] or drift>0.0001): return _fail("discarded overlays or impact tween survived")
	print("PASS: baseline observations only" if args.has("baseline") else "PASS: frozen grip, interrupted street/field swallowing, knockdown, ash, crush, live witness, pause, FX and exact settlement")
	quit()

func _tags(actor: Dictionary) -> int:
	var n := 0
	for tag: Sprite2D in actor.get("statuses",{}).values():
		if tag.is_visible_in_tree(): n += 1
	return n

func _at(ms: float) -> void:
	while world.now<ms: await physics_frame
	await RenderingServer.frame_post_draw

func _shot(label: String) -> void:
	if root.get_texture().get_image().save_png(folder.path_join(label+".png"))!=OK: _fail(label)

func _fail(reason: String) -> void:
	printerr("FAIL: ",reason)
	quit(1)
