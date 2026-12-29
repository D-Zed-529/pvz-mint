extends SceneTree

var folder: String
var world: MintBattle
var walkers: Array[MintZombie] = []
var walls: Array[MintPlant] = []
var rigs: Array[MintWalkerVisual] = []

func _initialize() -> void:
	call_deferred("_film")

func _film() -> void:
	var args := OS.get_cmdline_user_args()
	folder = args[0]
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800, 480) if args.has("small") else Vector2i(1200, 720)
	var run := MintRun.new(MintCatalog.from_baseline(), 375)
	world = MintBattle.new(run)
	world.next_sky = 45000.0
	world.waves.next_regular_ms = 45000.0
	for key: String in ["conehead", "normal", "buckethead", "conehead", "buckethead"]:
		var row := walkers.size()
		var plant := "wallnut"
		if args.has("harvest"): plant = ["sunflower", "potato_mine", "wallnut", "peashooter", "corn_thrower"][row]
		var wall := world.add_plant(plant, Vector2i(3 if row % 2 == 0 else 6, row))
		var z := world.add_zombie(row, key, false)
		z.x = wall.bounds.end.x + (66.0 if args.has("distance") else 22.0)
		if args.has("harvest"):
			wall.health = z.bite
			wall.last_shot = 5000.0
		walls.append(wall)
		walkers.append(z)
	var hp := walls[0].health
	var stage = load("res://scenes/battle.tscn").instantiate()
	stage.state = world
	root.add_child(stage)
	await _at(360)
	for z in walkers: rigs.append(stage.art.peeks[z.get_instance_id()].rig)
	var interval := walkers[1].bite_interval
	if args.has("distance"):
		await _at(2810)
		if walkers[1].attacking or walls[1].health != hp or not rigs[1].street.leaf.visible:
			return _fail("anticipation cannot cause early damage")
		while walls[1].health == hp and world.now < 3500:
			await _frame_sync()
			if not _at_lips(rigs[1]): return _fail("hand dropped before first bite at %s" % world.now)
		await _frame_sync()
		if not _check_bites(hp, 1) or not _shot("late"): return _fail("first collision after cooldown")
		await _at(3450)
		print("PASS: first bite at actual contact after long approach")
		quit()
		return
	if args.has("harvest"):
		await _harvest(stage.art, interval)
		return
	if not _shot("stride"): return _fail("first stride")
	for z in walkers: world.hit(z, 20.0, "pea")
	await _at(415)
	if rigs[1].street.bend <= -0.12 or not rigs[2].street.has_fitted_crown() or rigs[2].gear.visible \
			or rigs[2].street.face_art.material == null:
		return _fail("bare recoil and integrated crown flash")
	if not _shot("glint"): return _fail("first hit")
	await _at(interval - 480)
	var body_rig := rigs[1].street
	var pickup := body_rig.grip
	var ankle := body_rig.boots[1].global_position
	if pickup.distance_to(body_rig.mouth) < 130 or not _shot("pluck"): return _fail("pluck %s mouth %s" % [pickup, body_rig.mouth])
	await _at(interval - 315)
	if body_rig.grip.distance_to(pickup) < 49 or body_rig.grip.distance_to(body_rig.mouth) < 74:
		return _fail("intermediate hand trajectory")
	await _at(interval - 135)
	for rig in rigs:
		if not _at_lips(rig) or not rig.street.leaf.visible: return _fail("hands to mouth")
	if body_rig.boots[1].global_position.distance_to(ankle) > 0.25 or body_rig.mouth_closed:
		return _fail("planted boot and open jaw")
	if not _shot("reach"): return _fail("wind-up")
	await _at(interval + 20)
	if not body_rig.mouth_closed: return _fail("clench at damage tick")
	await _at(interval + 90)
	if not _check_bites(hp, 1) or not _shot("bite"): return _fail("real first bite")
	await _at(interval + 375)
	if not _shot("swallow"): return _fail("recovery")
	for i in [2, 3, 4]:
		var z := walkers[i]
		world.hit(z, z.life - z.max_life * (0.4 if z.id == "buckethead" else 0.62), "pea")
	await _at(interval + 490)
	if stage.art.helmet_falls.size() != 3 or not _shot("chip"): return _fail("single chip")
	await _at(2 * interval + 80)
	if not _check_bites(hp, 2) or not _shot("worn"): return _fail("real second bite")
	if rigs[2].active_gear != "buckethead_damaged" or rigs[3].active_gear != "conehead_damaged":
		return _fail("worn portrait")
	for i in [2, 3]:
		var z := walkers[i]
		world.hit(z, z.life - z.max_life * 0.16, "pea")
	await _at(2 * interval + 260)
	if stage.art.helmet_falls.size() != 2 or not _shot("shed"): return _fail("two shed hats")
	await _at(2 * interval + 1150)
	for i in [2, 3]:
		if not rigs[i].active_gear.is_empty() or not rigs[i].street.is_visible_in_tree() or rigs[i].gear.visible:
			return _fail("exposed stance")
	if not _shot("bare"): return _fail("bare")
	await _at(3 * interval + 70)
	if not _check_bites(hp, 3) or not _shot("bare-bite"): return _fail("exposed and protected bites")
	var balance := run.coins
	for z in walkers:
		balance += run.kill_coin_reward(z.coin)
		world.hit(z, z.life, "pea")
	var start := world.now
	await _at(start + 115)
	if run.coins != balance or world.zombies_defeated != 5 or stage.art.helmet_falls.size() != 2:
		return _fail("only the remaining two hats release on lethal damage")
	for hat: MintHelmetFall in stage.art.helmet_falls:
		if hat.z_index >= stage.art.actors.z_index: return _fail("lethal release clears the face")
	if not _shot("brace"): return _fail("brace")
	stage.paused = true
	var paused := world.now
	var old_pos: Vector2 = stage.art.helmet_falls[0].piece.position
	await create_timer(0.15).timeout
	if world.now != paused or stage.art.helmet_falls[0].piece.position != old_pos: return _fail("pause")
	stage.paused = false
	await _at(start + 270)
	for body: Dictionary in stage.art.retired_enemies:
		if body.meter.visible or not body.rig.visible or body.rig.gear.visible or body.rig.street.spine.position.y < -120.0:
			return _fail("grounded skeleton and released helmet")
		if absf(body.rig.street.boots[1].global_position.y - body.defeat_origin.y) > 1.0:
			return _fail("ground contact")
	if not _shot("ground"): return _fail("landing")
	await _at(start + 1080)
	if not stage.art.retired_enemies.is_empty() or not stage.art.helmet_falls.is_empty() or not _shot("clear"):
		return _fail("empty turf")
	print("PASS: 3 timed bites in five lanes, glint, chip, shed, exposed bite, lethal release, pause, rewards and cleanup")
	quit()

func _harvest(art, interval: float) -> void:
	await _at(interval - 520)
	var lowest := -INF
	var highest := INF
	for i in rigs.size():
		var street := rigs[i].street
		var plant: Sprite2D = art.peeks[walls[i].get_instance_id()].sprite
		var bounds := plant.global_transform * plant.get_rect()
		var grab := street.to_global(street.grip)
		if not bounds.grow(6.0).has_point(grab) or not street.leaf.visible:
			return _fail("grip missed " + walls[i].id + " " + str(grab) + " " + str(bounds))
		lowest = maxf(lowest, grab.y - street.global_position.y)
		highest = minf(highest, grab.y - street.global_position.y)
	if lowest - highest < 14.0 or not _shot("pickup"): return _fail("different plant heights")
	await _at(interval + 70.0)
	if not world.plants.is_empty(): return _fail("last bite leaves targets")
	for rig in rigs:
		if not _at_lips(rig) or rig.street.leaf.visible: return _fail("premature release")
	if not _shot("last"): return _fail("last bite")
	var x := walkers[1].x
	await _at(interval + 540.0)
	if walkers[1].x >= x or not _shot("away"): return _fail("travel after meal")
	for rig in rigs:
		if rig.street.contact > 0.0: return _fail("stale grip")
	print("PASS: five crop heights, hands at lips after removal, step away")
	quit()

func _at_lips(rig: MintWalkerVisual) -> bool:
	var body := rig.street
	for hand in body.hands:
		var tip := body.to_local(hand.to_global(body.FINGERS))
		if tip.distance_to(body.mouth) > 73.0: return false
	return body.is_visible_in_tree()

func _check_bites(hp: float, count: int) -> bool:
	for i in walkers.size():
		if not _at_lips(rigs[i]) or rigs[i].street.leaf.visible: return false
		if walls[i].health != hp - count * walkers[i].bite: return false
	return true

func _at(time: float) -> void:
	while world.now < time: await physics_frame
	await _frame_sync()

func _frame_sync() -> void:
	if DisplayServer.get_name() == "headless": await process_frame
	else: await RenderingServer.frame_post_draw

func _shot(key: String) -> bool:
	if DisplayServer.get_name() == "headless": return true
	return root.get_texture().get_image().save_png(folder.path_join(key + ".png")) == OK

func _fail(what: String) -> void:
	printerr("FAIL: " + what)
	quit(1)
