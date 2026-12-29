extends SceneTree

func _initialize() -> void:
	call_deferred("_film")

func _film() -> void:
	var args := OS.get_cmdline_user_args()
	var folder := args[0]
	var before := args.has("before")
	var folds := args.has("folds")
	var air_polish := args.has("air-polish")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800, 480) if args.has("small") else Vector2i(1200, 720)
	var run := MintRun.new(MintCatalog.from_baseline(), 42)
	run.level = 10
	run.boss_order.assign(["winged", "dancer", "writer"])
	var battle := MintBattle.new(run)
	battle.waves.next_regular_ms = 30000
	battle.next_sky = 30000
	var view = load("res://scenes/battle.tscn").instantiate()
	view.state = battle
	root.add_child(view)
	var pilot := battle.add_boss("winged", 2)
	pilot.x = 700.0
	for cell: Vector2i in [Vector2i(1, 1), Vector2i(2, 2), Vector2i(1, 3)]:
		battle.add_plant("wallnut" if cell.x == 2 else "sunflower", cell)
	var full_health := pilot.life
	if battle.hit(pilot, 5, "corn") or not battle.hit(pilot, 5, "pea") or pilot.life != full_health - 5.0:
		return _fail("the aviator still accepts only pea-family damage")
	await create_timer(0.24).timeout
	var body: Sprite2D = view.art.peeks[pilot.get_instance_id()].sprite
	var seen := {}
	var limit := battle.now + 1550.0
	while battle.now < limit:
		seen[body.texture] = true
		await process_frame
	if not before and seen.size() < 3:
		return _fail("the glider must display lift, glide and downstroke")
	if air_polish and (seen.size() != 4 or not seen.has(MintWingedArt.beats()[4].texture)):
		return _fail("a painted transition must play between glide and downstroke in the actual battle")
	if not await _capture(folder, "winged-glide"):
		return _fail("write the flight screenshot")
	# Trigger the same drop loop as a real boss wave, without waiting out its full interval.
	battle.next_airdrop = battle.now + 40.0
	var drop: MintZombie
	for n in 30:
		for z: MintZombie in battle.zombies:
			if z.airdrop_until >= 0.0: drop = z
		if drop != null: break
		await physics_frame
	if drop == null or drop.targetable() or battle.hit(drop, 15, "pea"):
		return _fail("the actual falling enemy is invulnerable before touchdown")
	var due := drop.airdrop_until
	var setup: Dictionary = MintCheckpoint.restore(run.catalog, MintCheckpoint.pack(battle))
	var resumed: MintBattle = setup.battle
	if not resumed.zombies.any(func(enemy: MintZombie) -> bool:
		return enemy.id == drop.id and enemy.x == drop.x and enemy.airdrop_until == due and not enemy.targetable()):
		return _fail("a saved in-air enemy keeps the same fall deadline")
	await create_timer(0.19).timeout
	var visual: Dictionary = view.art.peeks[drop.get_instance_id()]
	if not before and (not visual.has("canopy") or not visual.canopy.visible or not visual.canopy.texture is Texture2D):
		return _fail("the fall timer must render an attached chute")
	if folds and visual.canopy.texture != MintWingedArt.display_chute(0, drop.row == 0):
		return _fail("the falling rider uses the deployed cloth")
	if not before and drop.row == 0:
		var tray_margin: float = visual.node.position.y + visual.canopy.position.y - visual.canopy.texture.get_height() * visual.canopy.scale.y * 0.5
		if tray_margin < 0.0:
			return _fail("the top-lane canopy stays inside the viewport")
	if not await _capture(folder, "winged-drop"):
		return _fail("write the canopy screenshot")
	while battle.now < due + 120.0: await physics_frame
	if not drop.targetable() or not battle.hit(drop, 2, "pea"):
		return _fail("touchdown restores the original targeting time")
	if not await _capture(folder, "winged-touchdown"):
		return _fail("write the landing screenshot")
	if args.has("dust"):
		var landing: Node = view.art.get_node("Impact")
		if landing.get_child_count() != 3 or landing.get_child(2).texture != MintBossStoryArt.miner_soil(0):
			return _fail("touchdown has a low soil ridge between the dust clouds")
	if folds:
		if not visual.canopy.visible or visual.canopy.texture != MintWingedArt.display_chute(1):
			return _fail("on touchdown the sewn cloth droops instead of shrinking the dome")
		while battle.now < due + 275.0: await physics_frame
		if not visual.canopy.visible or visual.canopy.texture != MintWingedArt.display_chute(2) or not await _capture(folder, "winged-cloth-ground"):
			return _fail("settled cloth has its own artwork and remains briefly on the turf")
		var cloth_anchor: Vector2 = visual.chute_ground
		while battle.now < due + 325.0: await physics_frame
		if absf(visual.canopy.global_position.x - cloth_anchor.x) > 4.0:
			return _fail("the dropped cloth stays behind rather than following the walking rider")
		await create_timer(0.18).timeout
	else:
		await create_timer(0.38).timeout
	if not before and visual.canopy.visible:
		return _fail("the collapsed chute should disappear")
	if not before:
		var top := battle.add_zombie(0, "conehead", false)
		top.x = 488.0
		top.airdrop_until = battle.now + float(battle.t.WINGED_AIRDROP_FALL_TIME)
		await create_timer(0.23).timeout
		var first_row: Dictionary = view.art.peeks[top.get_instance_id()]
		var roof: float = first_row.node.position.y + first_row.canopy.position.y - first_row.canopy.texture.get_height() * first_row.canopy.scale.y * 0.5
		if not first_row.canopy.visible or roof < 0.0 or not await _capture(folder, "winged-drop-top"):
			return _fail("an armored top-lane parachute stays inside the viewport")
		if air_polish and (first_row.canopy.texture != MintWingedArt.display_chute(0, true) or first_row.canopy.texture == MintWingedArt.display_chute(0)):
			return _fail("only the tight top lane uses its own readable cloth and cords")
		await create_timer(0.55).timeout
		if args.has("dust"):
			while battle.now < top.airdrop_until: await physics_frame
			await create_timer(0.13).timeout
			if not await _capture(folder, "top-dust"): return _fail("compact touchdown")
			await create_timer(0.45).timeout
			if view.art.has_node("Impact"): return _fail("touchdown cleanup")
	print("PASS: 翼人振翅、真实空投、下落免伤、续档计时和落地判定")
	quit()

func _capture(folder: String, label: String) -> bool:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().save_png(folder.path_join(label + ".png")) == OK

func _fail(reason: String) -> void:
	printerr("FAIL: " + reason)
	quit(1)
