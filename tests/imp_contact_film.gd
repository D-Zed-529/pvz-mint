extends SceneTree

const Cels := preload("res://scripts/ui/source_cels.gd")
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
	var live: Dictionary = art.peeks[imp.get_instance_id()]
	var poses := {}
	var reaching := false
	while not imp.attacking:
		if world.now > 3800.0 or target.health != target.max_health:
			return _fail("early damage or unexpected pose")
		if live.source_pose.eat:
			if Cels.CLIPS.imp.hands.has(live.source_pose.frame) or live.stride_skin.visible:
				return _fail("approach must release the running mesh before contact")
			reaching = true
			await process_frame
			continue
		if not live.stride_skin.visible or live.stride_skin.pieces.size() < 8 or actor.self_modulate.a > 0.0:
			return _fail("the bound limbs must replace the whole-body reel")
		poses[live.source_pose.frame] = true
		await process_frame
	if not reaching or poses.size() != Cels.CLIPS.imp.steps or not await _capture("imp-approach"): return _fail("incomplete walk cycle")
	if not await _until(func() -> bool: return live.source_pose.eat and target.health < target.max_health and live.get("bite_pose_at",-1.0) == imp.visual_bite_at):
		return _fail("bite cel at real contact")
	if live.stride_skin.visible or actor.self_modulate.a == 0.0: return _fail("walk obscures bite")
	if not Cels.CLIPS.imp.hands.has(live.source_pose.frame) or live.bite_pose_at!=imp.visual_bite_at:
		return _fail("mouth cel out of sync with damage")
	var first: int = live.source_pose.frame
	if not await _capture("imp-chomp"): return _fail("bite screenshot")
	if not is_equal_approx(target.max_health - target.health, imp.bite) or other.health != other.max_health:
		return _fail("same damage and same lane")
	var boot: Vector2 = live.node.global_position
	if not await _until(func() -> bool: return not Cels.CLIPS.imp.hands.has(live.source_pose.frame)):
		return _fail("recovery must leave the contact pose")
	if live.node.global_position.distance_to(boot)>0.01: return _fail("slipped between bites")
	if not await _capture("imp-breath"): return _fail("anticipation screenshot")
	if not await _until(func() -> bool: return target.health <= target.max_health - 2 * imp.bite and live.bite_pose_at == imp.visual_bite_at): return _fail("second bite")
	if live.source_pose.frame==first or not Cels.CLIPS.imp.hands.has(live.source_pose.frame):
		return _fail("missing alternating bite")
	var balance := run.coins
	world.hit(imp, 19.0, "pea")
	if not await _capture("imp-hit"): return _fail("nonlethal feedback")
	if not art.retired_enemies.is_empty() or run.coins != balance: return _fail("hit leaves him in the lane")
	world.hit(imp, imp.life + 1.0, "pea")
	if not await _until(func() -> bool: return actor.texture is AtlasTexture and actor.texture.atlas == Cels.IMP_EXIT and actor.self_modulate.a > 0.0):
		return _fail("hand-painted collapse after the lethal hit")
	if not await _capture("imp-seated"): return _fail("collapse screenshot")
	if world.zombies_defeated != 1 or run.coins != balance + imp.coin or not world.zombies.is_empty():
		return _fail("death and its rewards are still issued exactly once")
	if not await _until(func() -> bool: return art.retired_enemies.is_empty()) or not await _capture("imp-clear"):
		return _fail("fall and shadow are cleared")
	print("PASS: imp stride through 12 source poses, real bite, lane hit, ordinary flash, painted defeat and exact reward")
	await preload("res://tests/scene_cleanup.gd").finish(self, view)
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
