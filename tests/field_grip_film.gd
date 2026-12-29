extends SceneTree

var battle: MintBattle

func _initialize() -> void:
	call_deferred("_film")

func _film() -> void:
	var folder := OS.get_cmdline_user_args()[0]
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800, 480) if OS.get_cmdline_user_args().has("small") else Vector2i(1200, 720)
	battle = MintBattle.new(MintRun.new(MintCatalog.from_baseline(), 916))
	battle.waves.next_regular_ms = 45000
	battle.next_sky = 45000
	if OS.get_cmdline_user_args().has("grip-edges"):
		await _edges(folder)
		return
	var actors: Array[MintZombie] = []
	var plants: Array[MintPlant] = []
	for row in 5:
		var plant := battle.add_plant(["wallnut","potato_mine","sunflower","wallnut","wallnut"][row], Vector2i(3 + row%2*3,row))
		plant.ready_at = 30000
		var z := battle.add_zombie(row,["football","imp","pole_vault","football","exploder"][row],false)
		if z.id == "pole_vault": z.upgraded = true
		z.x = plant.bounds.end.x - 1 if row < 4 else 907.0
		actors.append(z)
		plants.append(plant)
	var stage = load("res://scenes/battle.tscn").instantiate()
	stage.state = battle
	root.add_child(stage)
	await _at(1070.0)
	var views: Array[Dictionary] = []
	for z in actors: views.append(stage.art.peeks[z.get_instance_id()])
	for i in 4:
		if views[i].meal.reach < 0.8 or plants[i].health != plants[i].max_health:
			return _fail("wind-up without damage")
	var palm: Vector2 = views[1].meal.to_global(views[1].meal.wrist)
	var ground: float = views[1].node.global_position.y
	if ground - palm.y > 29.0 or ground < palm.y or views[1].meal.wrist.y < 267.0:
		return _fail("low plant requires a stoop: hand %s, turf %s, rig %s" % [palm,ground,views[1].meal.wrist])
	var wrist: Vector2 = views[3].meal.wrist
	actors[3].freeze_until = 1800.0
	var ensemble := OS.get_cmdline_user_args().has("ice-ensemble")
	var hands: Array[Vector2] = []
	var missed := [0, 0, 0, 0]
	var worst := [0.0, 0.0, 0.0, 0.0]
	var probe := func() -> void:
		for i in 4:
			var arm: Node2D = views[i].meal
			if not arm.is_visible_in_tree() or not views[i].sprite.visible:
				missed[i] += 1
				continue
			var at := arm.to_global(views[i].meal.wrist)
			worst[i] = maxf(worst[i], at.distance_to(hands[i]))
			hands[i] = at
	if ensemble:
		for i in 4:
			actors[i].freeze_until = 1800.0
			hands.append(views[i].meal.to_global(views[i].meal.wrist))
		RenderingServer.frame_post_draw.connect(probe)
	await _at(1580)
	if ensemble and root.get_texture().get_image().save_png(folder.path_join("cold.png")) != OK: return _fail("frozen actors")
	if views[3].meal.wrist != wrist: return _fail("frozen hand moved")
	stage.paused = true
	var phase: Vector2 = views[0].meal.wrist
	await create_timer(0.14).timeout
	if views[0].meal.wrist != phase: return _fail("pause drift")
	stage.paused = false
	await _at(2040)
	if ensemble:
		RenderingServer.frame_post_draw.disconnect(probe)
		print("COLD grip hidden frames: ", missed, "; world wrist peaks: ", worst)
		if missed.max() != 0: return _fail("frozen grip replaced with a walk cel")
		if worst.max() > 14.0: return _fail("wrist snapped on thaw at 60 Hz")
	for i in 4:
		if views[i].meal.wrist.distance_to(views[i].meal.lips) > 43.0 or plants[i].health != plants[i].max_health - actors[i].bite:
			return _fail("contact phase or damage")
	if root.get_texture().get_image().save_png(folder.path_join("contact.png")) != OK: return _fail("capture")
	await _at(2830)
	for i in 5: battle.hit(actors[i],actors[i].max_life*2,["pea","cherry_bomb","star","popcorn","pea"][i])
	await _at(3150)
	for i in [0,2,4]:
		if views[i].node.rotation < 1.4: return _fail("ordinary fall")
	for i in [1,3]:
		if views[i].meal.material != views[i].ash.charred: return _fail("partial silhouette")
	await _at(4320)
	if not stage.art.retired_enemies.is_empty() or battle.zombies_defeated != 5: return _fail("retirement or accounting")
	print("PASS: high and low reach, ice, pause, bite, blast, projectile falls and cleanup")
	quit()

# Run the same pre-contact / repeated freeze in the actual battle clock, not an isolated rig.
func _edges(folder: String) -> void:
	var actors: Array[MintZombie] = []
	var targets: Array[MintPlant] = []
	for row in 5:
		var z := battle.add_zombie(row, ["football","imp","pole_vault","football","imp"][row], false)
		if z.id == "pole_vault": z.upgraded = true
		var plant := battle.add_plant("wallnut", Vector2i(4, row))
		var gap := minf(17.0, z.speed * 0.32) if row < 3 else (0.0 if row == 3 else 64.0)
		z.x = plant.bounds.end.x - 1.0 + gap
		z.last_bite = 250.0 - z.bite_interval
		actors.append(z)
		targets.append(plant)
	var stage = load("res://scenes/battle.tscn").instantiate()
	stage.state = battle
	root.add_child(stage)
	await _at(70.0)
	var views: Array[Dictionary] = []
	var feet: Array[float] = []
	for i in 5:
		var view: Dictionary = stage.art.peeks[actors[i].get_instance_id()]
		views.append(view)
		feet.append(view.node.global_position.x)
		if i < 4 and (not view.has("meal") or not view.meal.is_visible_in_tree()):
			return _fail("expected wind-up before freeze at lane %d" % i)
		if actors[i].attacking != (i == 3): return _fail("unexpected live collision")
		actors[i].freeze_until = 300.0
	await _at(160.0)
	var drift := []
	for i in 5:
		if actors[i].attacking or targets[i].health != targets[i].max_health: return _fail("bite while frozen")
		if i < 4 and not views[i].meal.is_visible_in_tree(): return _fail("early release")
		if i == 4 and views[i].has("meal") and views[i].meal.visible: return _fail("distant grip")
		drift.append(absf(views[i].node.global_position.x - feet[i]))
	if not battle.shovel(targets[3].bounds.get_center()): return _fail("shovel missed")
	await _at(360.0)
	if views[3].meal.visible or views[3].sprite.self_modulate.a < 0.99 or actors[3].attacking:
		return _fail("grip survived canceled target")
	if not battle.plant_seed("wallnut", Vector2i(4,3)): return _fail("replant failed")
	var replacement: MintPlant = battle.plants[Vector2i(4,3)]
	for i in 3:
		feet[i] = views[i].node.global_position.x
		actors[i].freeze_until = 550.0
	await _at(480.0)
	var second := []
	for i in 3:
		if not views[i].meal.is_visible_in_tree(): return _fail("grip lost on refreeze")
		second.append(absf(views[i].node.global_position.x - feet[i]))
	print("COLD edge displacement first ", drift, " second ", second)
	if drift.max() > 0.05 or second.max() > 0.05: return _fail("braced foot moved when frozen")
	if root.get_texture().get_image().save_png(folder.path_join("refreeze.png")) != OK: return _fail("refreeze shot")
	await _at(1140.0)
	for i in 3:
		if views[i].has("reach_gap"): return _fail("predicted stance survived real contact")
		if targets[i].health != targets[i].max_health - actors[i].bite:
			return _fail("wrong damage after thaw: lane %d" % i)
	if replacement.health != replacement.max_health: return _fail("stale bite hit replacement")
	print("PASS: approach freeze, refreeze, no early bite, canceled target, live replant")
	quit()

func _at(time: float) -> void:
	while battle.now < time: await physics_frame
	await RenderingServer.frame_post_draw

func _fail(reason: String) -> void:
	printerr("FAIL: " + reason)
	quit(1)
