extends SceneTree

var folder: String

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	folder = args[0]
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800, 480) if args.has("small") else Vector2i(1200, 720)
	var run := MintRun.new(MintCatalog.from_baseline(), 568)
	run.level = 10
	run.boss_order.assign(["gargantuar", "dancer", "winged"])
	var world := MintBattle.new(run)
	world.next_sky = 45000.0
	world.waves.next_regular_ms = 45000.0
	if args.has("transfer"):
		await _transfer(world, args.has("small"))
		return
	var simple := world.add_zombie(0, "normal", false)
	var cone := world.add_zombie(1, "conehead", false)
	var giant := world.add_boss("gargantuar", 2, false)
	var air := world.add_boss("winged", 4, false)
	var safe := world.add_zombie(3, "normal", false)
	var actors: Array[MintZombie] = [simple, cone, giant, air]
	for index in actors.size():
		actors[index].x = 558.0 + 17.0 * index
	safe.x = 744.0
	var view = load("res://scenes/battle.tscn").instantiate()
	view.state = world
	root.add_child(view)
	await create_timer(0.20).timeout
	if not await _capture("defeat-ready"): return _fail("live subjects")
	for z in actors:
		if not world.hit(z, z.max_life * 0.16, "pea"): return _fail("existing damage event")
	if not await _capture("defeat-hit"): return _fail("brief nonlethal feedback")
	if world.zombies_defeated != 0 or not view.art.retired_enemies.is_empty():
		return _fail("nonlethal feedback never starts an exit")
	await create_timer(0.19).timeout
	var balance := run.coins
	for z in actors:
		balance += int(run.kill_coin_reward(z.coin) * z.reward_multiplier)
		world.hit(z, z.life + 1.0, "thorn" if z == simple else "pea")
	await process_frame
	await process_frame
	if world.zombies != [safe] or world.zombies_defeated != 4 or run.coins != balance:
		return _fail("gameplay removes enemies and credits the original rewards before the film")
	if view.art.retired_enemies.size() != 4:
		return _fail("only the four defeated actors start their exit")
	if not await _capture("defeat-start"): return _fail("start of fall")
	await create_timer(0.091).timeout
	if not await _capture("defeat-brace"): return _fail("buckle before ground")
	var bodies := {}
	for retiring: Dictionary in view.art.retired_enemies:
		bodies[retiring.defeat_kind] = retiring
	var street: MintWalkerVisual.StreetRig = bodies.normal.rig.street
	if not street.is_visible_in_tree() or street.spine.rotation < 0.1 or street.spine.position.y <= street.fall_spine.origin.y:
		return _fail("hip drops as the torso recoils")
	var elapsed := world.now
	var pose := street.spine.transform
	view.paused = true
	await create_timer(0.15).timeout
	if elapsed != world.now or street.spine.transform != pose: return _fail("aftermath honors the pause")
	view.paused = false
	await create_timer(0.11).timeout
	if not await _capture("defeat-contact"): return _fail("ground contact")
	if (street.spine.position.y < -135.0 or street.boots[0].global_position.y > bodies.normal.defeat_origin.y + 1.0
		or bodies.gargantuar.sprite.texture != MintZombieVisuals.defeat_pose("gargantuar", true)
		or bodies.winged.sprite.texture != MintWingedArt.grounded(false).texture):
		return _fail("separate ground poses for walker, giant and aviator")
	for kind: String in bodies:
		var entry: Dictionary = bodies[kind]
		if absf(entry.shadow.position.y - entry.defeat_origin.y - 2.0) >= 0.1:
			return _fail("the contact shadow remains on the actual lane")
	await create_timer(0.11).timeout
	if bodies.winged.sprite.texture != MintWingedArt.grounded(true).texture:
		return _fail("folded wings settle on the ground")
	if not await _capture("defeat-fade"): return _fail("settled fade")
	await create_timer(0.32).timeout
	if not view.art.retired_enemies.is_empty() or not view.art.peeks.has(safe.get_instance_id()):
		return _fail("only the defeated visuals clear")
	if not await _capture("defeat-clear"): return _fail("clean field")
	print("PASS: nonlethal feedback, distinct defeat poses, ground anchors, pause and original rewards")
	quit()

func _transfer(world: MintBattle, compact: bool) -> void:
	var pilot := world.add_boss("winged", 0 if compact else 3, false)
	pilot.x = 705.0
	var angry := world.add_zombie(2, "newspaper", false)
	var paper := world.add_zombie(4 if compact else 0, "newspaper", false)
	var nut := world.add_plant("wallnut", Vector2i(3, 2))
	angry.x = nut.bounds.end.x - 1.0
	paper.x = 390.0
	var view = load("res://scenes/battle.tscn").instantiate()
	view.state = world
	root.add_child(view)
	await create_timer(0.36).timeout
	if not angry.attacking or not await _capture("reading"): return _fail("reading at the wall")
	world.hit(angry, angry.max_life * (1.0 - float(world.t.NEWSPAPER_BREAK_HEALTH_RATIO) * 0.68), "pea")
	await create_timer(0.12).timeout
	if view.art.paper_debris.size() != 1 or not await _capture("startle"): return _fail("tear")
	while not angry.upgraded or nut.bite_hits == 0 or not view.art.paper_debris.is_empty(): await process_frame
	var flight: Dictionary = view.art.peeks[pilot.get_instance_id()]
	while flight.sprite.texture != MintWingedArt.beats()[4].texture: await RenderingServer.frame_post_draw
	var height: float = flight.sprite.scale.x * MintWingedArt.TRANSFER_POSE[2]
	if root.get_texture().get_image().save_png(folder.path_join("transfer.png")) != OK: return _fail("wing transfer")
	for victim: MintZombie in [pilot, paper, angry]: world.hit(victim, victim.life + 1.0, "pea")
	while not flight.has("defeat_at"): await RenderingServer.frame_post_draw
	var start: float = flight.defeat_at
	for ms: int in [100, 210, 310]:
		while world.now < start + ms: await RenderingServer.frame_post_draw
		if view.art.retired_enemies.size() != 3 or view.art.paper_debris.size() != 1:
			return _fail("expected three exits and one paper, got %d and %d" % [view.art.retired_enemies.size(), view.art.paper_debris.size()])
		var stage := 0 if ms == 100 else (1 if ms == 210 else 2)
		var pose := MintWingedArt.doorstep()[1] if stage == 0 else MintWingedArt.grounded(stage == 2)
		if flight.sprite.texture != pose.texture or not is_equal_approx(flight.sprite.scale.x * pose.span, height):
			return _fail("transfer at %f ms: cel %s, span %f expected %f" % [world.now - start, flight.sprite.texture == pose.texture, flight.sprite.scale.x * pose.span, height])
		for item in view.art.retired_enemies:
			if item.defeat_kind == "newspaper" and item.sprite.texture != MintFittedWalkerArt.frames("reader_rest")[stage].texture:
				return _fail("reader loses balance, kneels and drops spectacles")
		if root.get_texture().get_image().save_png(folder.path_join("landing-%d.png" % ms)) != OK: return _fail("landing screenshot")
	await create_timer(0.83).timeout
	if not view.art.retired_enemies.is_empty() or not view.art.paper_debris.is_empty() or world.zombies_defeated != 3:
		return _fail("reward count and cleanup")
	print("PASS: moving wings, planted bite, intact and torn papers, three landing beats and cleanup")
	quit()

func _capture(name: String) -> bool:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().save_png(folder.path_join(name + ".png")) == OK

func _fail(reason: String) -> void:
	printerr("FAIL: " + reason)
	quit(1)
