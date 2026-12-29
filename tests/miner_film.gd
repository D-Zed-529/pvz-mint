extends SceneTree

func _initialize() -> void:
	call_deferred("_film")

func _film() -> void:
	var args := OS.get_cmdline_user_args()
	var folder := args[0]
	var old_art := args.has("before")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800, 480) if args.has("small") else Vector2i(1200, 720)
	var run := MintRun.new(MintCatalog.from_baseline(), 97)
	run.level = 10
	run.boss_order.assign(["miner", "dancer", "writer"])
	var world := MintBattle.new(run)
	world.waves.next_regular_ms = 30000.0
	world.next_sky = 30000.0
	var view = load("res://scenes/battle.tscn").instantiate()
	view.state = world
	root.add_child(view)
	var boss := world.add_boss("miner", 0 if args.has("top") else 2, false)
	boss.x = 420.0
	await create_timer(0.28).timeout
	var peek: Dictionary = view.art.peeks[boss.get_instance_id()]
	var sprite: Sprite2D = peek.sprite
	var mound := sprite.texture
	if boss.mining != "burrowing" or boss.targetable() or world.hit(boss, 20.0, "pea"):
		return _fail("underground targeting contract")
	if not await _capture(folder, "miner-tunnel"): return _fail("tunnel frame")
	if args.has("ridge"):
		var tracks := {}
		var check_until := world.now + 420.0
		while world.now < check_until and boss.mining == "burrowing":
			var phase := sprite.texture as AtlasTexture
			if phase == null or not phase.atlas.resource_path.ends_with("miner_burrow_ridges.png"):
				return _fail("burrowing uses the dedicated ridge")
			tracks[phase] = true
			await physics_frame
		if tracks.size() != 3: return _fail("three distinct burrow silhouettes")
	while boss.mining == "burrowing": await physics_frame
	var emerges := boss.mining_until
	var duration := float(world.t.MINER_EMERGE_TIME)
	while world.now < emerges - duration * 0.65: await physics_frame
	if not await _capture(folder, "miner-lamp"): return _fail("early emergence frame")
	if not old_art and (not peek.has("miner_mound") or not peek.miner_mound.visible or sprite.texture == mound):
		return _fail("lamp and face should appear behind the foreground mound")
	if not old_art:
		var soil: Sprite2D = peek.miner_mound
		var left: float = peek.node.position.x + soil.position.x - soil.texture.get_width() * soil.scale.x * 0.5
		var grass: float = view.art.projection.point(Vector2(world.lawn.origin.x, 0)).x
		if left < grass: return _fail("the mound belongs on grass, off the pavement")
		if args.has("new-soil"):
			var airborne := 0
			for chip: Sprite2D in peek.miner_chips:
				if not chip.visible: continue
				if chip.position.x + peek.node.position.x < grass + 6.0:
					return _fail("soil flecks never drift onto paving")
				if chip.position.y < soil.position.y - 5.0: airborne += 1
			if airborne < 2 or soil.texture.atlas.resource_path.get_file() != "miner_soil_break.png":
				return _fail("actual rising miner has a painted ledge and separate flying clods")
	var early_rect := sprite.texture.get_size()
	var copy: MintBattle = MintCheckpoint.restore(run.catalog, MintCheckpoint.pack(world)).battle
	var loaded: MintZombie = copy.zombies.front()
	if loaded.mining_until != emerges or loaded.mining != "emerging" or loaded.targetable():
		return _fail("checkpoint preserves the active emergence deadline")
	while world.now < emerges - duration * 0.15: await physics_frame
	if not await _capture(folder, "miner-rise"): return _fail("late emergence frame")
	if boss.targetable() or (not old_art and sprite.texture.get_height() <= early_rect.y):
		return _fail("more art is uncovered without exposing the hitbox early")
	var x := boss.x
	while boss.mining != "surface": await physics_frame
	if boss.direction() != 1 or not boss.targetable() or not world.hit(boss, 20, "pea"):
		return _fail("surface direction and damage match the old simulation")
	if not old_art and not args.has("old-stride"):
		await create_timer(0.044).timeout
		if sprite.texture != MintBossStoryArt.miner_rest(0).texture or not await _capture(folder, "miner-recoil"):
			return _fail("surface recoil")
		await create_timer(0.13).timeout
	var gait := {}
	var walk_until := world.now + 1030.0
	while world.now < walk_until:
		if sprite.texture not in gait:
			gait[sprite.texture] = true
			if args.has("stride") and not await _capture(folder, "miner-step-%d" % gait.size()):
				return _fail("record each surface silhouette")
		await physics_frame
	if boss.x <= x or (not old_art and (gait.size() < 2 or peek.miner_mound.visible)):
		return _fail("rightward walk uses different steps; the settled mound clears")
	if args.has("stride") and not args.has("old-stride") and gait.size() != 4:
		return _fail("low pick, lift, high pick and recovery all play on the lawn")
	if args.has("new-soil") and peek.miner_chips.any(func(chip: Sprite2D) -> bool: return chip.visible):
		return _fail("soil does not follow the walking miner")
	if not await _capture(folder, "miner-surface"): return _fail("surface frame")
	if not old_art:
		var wall := world.add_plant("wallnut", Vector2i(4, boss.row))
		boss.x = wall.bounds.position.x - boss.width + 3.0
		var original := wall.health
		while not boss.attacking: await physics_frame
		await RenderingServer.frame_post_draw
		var windup := sprite.texture
		while original == wall.health: await physics_frame
		if not await _capture(folder, "miner-hit") or sprite.texture == windup:
			return _fail("wind-up and true pickaxe contact use separate poses")
	if args.has("rest"):
		await create_timer(0.16).timeout
		var amount := run.coins + run.kill_coin_reward(boss.coin)
		world.hit(boss, boss.life, "pea")
		await create_timer(0.15).timeout
		if sprite.texture != MintBossStoryArt.miner_rest(1).texture or peek.meter.visible or not await _capture(folder, "miner-kneel"):
			return _fail("kneel and dim lamp")
		view.paused = true
		var frame := sprite.global_transform
		await create_timer(0.14).timeout
		if frame != sprite.global_transform: return _fail("pause holds kneel")
		view.paused = false
		await create_timer(0.14).timeout
		if sprite.texture != MintBossStoryArt.miner_rest(2).texture or not await _capture(folder, "miner-rest"):
			return _fail("lamp goes dark")
		await create_timer(0.34).timeout
		if run.coins != amount or world.zombies_defeated != 1 or not view.art.retired_enemies.is_empty():
			return _fail("defeat, reward and clear")
		print("PASS: miner emergence, checkpoint, recoil, stride, strike, kneel, pause, reward and cleanup")
		await preload("res://tests/scene_cleanup.gd").finish(self, view)
		quit()
		return
	boss.x = float(world.t.WINDOW_WIDTH) + 77.0
	while boss.mining == "surface": await physics_frame
	var returns := boss.mining_until
	var used_lane := boss.row
	await RenderingServer.frame_post_draw
	if boss.mining != "returning" or boss.targetable() or peek.node.visible or world.done:
		return _fail("right exit starts a hidden return and leaves the battle active")
	while world.now < returns + 35.0: await physics_frame
	if boss.mining != "burrowing" or boss.row == used_lane or boss.targetable():
		return _fail("returned miner resumes tunneling on a different lane")
	if not await _capture(folder, "miner-return"): return _fail("return frame")
	print("PASS: underground, emergence timing and checkpoint, rightward movement and next tunnel")
	await preload("res://tests/scene_cleanup.gd").finish(self, view)
	quit()

func _capture(folder: String, name: String) -> bool:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().save_png(folder.path_join(name + ".png")) == OK

func _fail(reason: String) -> void:
	printerr("FAIL: " + reason)
	quit(1)
