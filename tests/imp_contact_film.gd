extends SceneTree

var folder: String

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	folder = args[0]
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800, 480) if args.has("small") else Vector2i(1200, 720)
	var run := MintRun.new(MintCatalog.from_baseline(), 534)
	var world := MintBattle.new(run)
	world.next_sky = 45000.0
	world.waves.next_regular_ms = 45000.0
	var row := 0 if args.has("small") else 1
	var target := world.add_plant("wallnut", Vector2i(4, row))
	var other := world.add_plant("wallnut", Vector2i(4, row + 1))
	var imp := world.add_zombie(row, "imp", false)
	imp.x = target.bounds.end.x + 126.0
	var view = load("res://scenes/battle.tscn").instantiate()
	view.state = world
	root.add_child(view)
	await create_timer(0.16).timeout
	var art = view.art
	var actor: Sprite2D = art.peeks[imp.get_instance_id()].sprite
	var live := MintZombieVisuals.imp_steps().map(func(step): return step.texture)
	var poses := {}
	var approach := false
	while not imp.attacking:
		if actor.texture == MintZombieVisuals.imp_contact_pose(1):
			if target.health != target.max_health: return _fail("early damage")
			if art.peeks[imp.get_instance_id()].meal.reach > 0.65: approach = true
			await process_frame
			continue
		if not live.has(actor.texture) or world.now > 3800.0: return _fail("unexpected cel before contact")
		poses[actor.texture] = true
		await process_frame
	if not approach or poses.size() != 4 or not await _capture("imp-approach"): return _fail("four grounded walk cels")
	var bite_texture := MintZombieVisuals.imp_contact_pose(1)
	if not await _until(func() -> bool: return actor.texture == bite_texture and target.health < target.max_health): return _fail("bite cel at real contact")
	if not await _capture("imp-chomp"): return _fail("bite screenshot")
	if not is_equal_approx(target.max_health - target.health, imp.bite) or other.health != other.max_health:
		return _fail("same damage and same lane")
	var meal = art.peeks[imp.get_instance_id()].meal
	if not meal.visible or meal.wrist.distance_to(meal.lips) > 50: return _fail("hands under lip at contact")
	var boot := actor.global_position
	if not await _until(func() -> bool: return meal.reach > 0.95 and meal.wrist.distance_to(meal.lips) > 120 and actor.global_position == boot):
		return _fail("recovery exposes the cheek before the next bite")
	if not await _capture("imp-breath"): return _fail("anticipation screenshot")
	if not await _until(func() -> bool: return meal.carry > 0.42 and meal.carry < 0.68): return _fail("bent elbow between poses")
	if not await _until(func() -> bool: return target.health <= target.max_health - 2 * imp.bite): return _fail("second bite")
	if meal.wrist.distance_to(meal.lips) > 50: return _fail("wrist missed second bite")
	var balance := run.coins
	world.hit(imp, 19.0, "pea")
	if not await _capture("imp-hit"): return _fail("nonlethal feedback")
	if not art.retired_enemies.is_empty() or run.coins != balance: return _fail("hit leaves him in the lane")
	world.hit(imp, imp.life + 1.0, "pea")
	if not await _until(func() -> bool: return actor.texture == MintZombieVisuals.imp_contact_pose(2)):
		return _fail("hand-painted collapse after the lethal hit")
	if not await _capture("imp-seated"): return _fail("collapse screenshot")
	if world.zombies_defeated != 1 or run.coins != balance + imp.coin or not world.zombies.is_empty():
		return _fail("death and its rewards are still issued exactly once")
	if not await _until(func() -> bool: return art.retired_enemies.is_empty()) or not await _capture("imp-clear"):
		return _fail("fall and shadow are cleared")
	print("PASS: imp has the same gait, real bite, lane hit, ordinary flash, painted defeat and exact reward")
	quit()

func _until(predicate: Callable) -> bool:
	for i in 180:
		if predicate.call(): return true
		await process_frame
	return false

func _capture(name: String) -> bool:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().save_png(folder.path_join(name + ".png")) == OK

func _fail(reason: String) -> void:
	printerr("FAIL: " + reason)
	quit(1)
