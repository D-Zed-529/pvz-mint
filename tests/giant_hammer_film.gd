extends SceneTree

const Rig := preload("res://scripts/ui/stride_skin.gd")
var folder: String

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	folder = args[0]
	var compact := args.has("small")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800, 480) if compact else Vector2i(1200, 720)
	var run := MintRun.new(MintCatalog.from_baseline(), 376)
	run.level = 10
	run.boss_order.assign(["gargantuar", "dancer", "writer"])
	var world := MintBattle.new(run)
	world.next_sky = 45000.0
	world.waves.next_regular_ms = 45000.0
	var row := 0 if compact else 2
	var target := world.add_plant("wallnut", Vector2i(5, row))
	var neighbor := world.add_plant("sunflower", Vector2i(5, row + 1))
	var boss := world.add_boss("gargantuar", row, false)
	boss.x = target.bounds.end.x + (64.0 if args.has("stride") else 35.0)
	var view = load("res://scenes/battle.tscn").instantiate()
	view.state = world
	root.add_child(view)
	await create_timer(0.22).timeout
	if not await _capture("hammer-carry"): return _fail("original walking art")
	var skeleton: Rig = view.art.peeks[boss.get_instance_id()].stride_skin
	if not skeleton.visible or skeleton.hammer == null: return _fail("live weapon on walking rig")
	var club := skeleton.hammer.bone
	if args.has("stride"):
		var walking: Sprite2D = view.art.peeks[boss.get_instance_id()].sprite
		for step in [2, 0, 1]:
			if not await _wait_for(func() -> bool: return walking.texture == MintZombieVisuals.giant_step(step)):
				return _fail("missing weight transfer")
			# The hammer head can pass behind the rack. The face, not the crop top,
			# is the clearance contract now that the body is sized independently.
			if boss.attacking or skeleton.joints[2].to_global(Vector2(-30,-50)).y < 73.0:
				return _fail("giant face must read below the seed rack before contact")
			if not await _capture("carry-%d" % step): return _fail("walking cel")
		var held := club.global_transform
		view.paused = true
		await create_timer(0.12).timeout
		if club.global_transform != held: return _fail("pause freezes the stride")
		view.paused = false
	var events := []
	world.hammer_contact.connect(func(giant: MintZombie, hit: MintPlant, destroyed: bool) -> void:
		events.append([giant.get_instance_id(), hit.cell, destroyed]))
	if not await _wait_for(func() -> bool: return boss.action_at >= 0.0): return _fail("natural plant contact")
	var started := boss.action_at
	var delay := float(world.t.GARGANTUAR_HAMMER_TIME)
	await create_timer(0.34).timeout
	if not skeleton.visible or skeleton.body.self_modulate.a != 0 or not await _capture("hammer-brace"):
		return _fail("same skeleton through the windup")
	if compact and skeleton.joints[2].to_global(Vector2(-30,-50)).y < 73.0:
		return _fail("the compact charge clears the seed rack")
	var loaded: MintBattle = MintCheckpoint.restore(run.catalog, MintCheckpoint.pack(world)).battle
	if loaded.zombies[0].action_at != started or loaded.plants.get(target.cell) == null:
		return _fail("existing clock and target survive save/load")
	if not await _wait_for(func() -> bool: return world.now >= started + delay - 470.0):
		return _fail("raised hammer before contact")
	var height := skeleton.hammer.ground_world().y
	if not await _capture("hammer-overhead"): return _fail("overhead pose")
	if not await _wait_for(func() -> bool: return world.now >= started + delay - 138.0):
		return _fail("the downswing precedes contact")
	# The short sideways windup in the top lane has less vertical travel.
	# Test the fraction of this actor's own arc by the last 138 ms.
	var turf: float = view.art.peeks[boss.get_instance_id()].node.global_position.y
	if skeleton.hammer.ground_world().y < lerpf(height,turf,0.28): return _fail("tool actually travels down")
	if target.health <= 0.0 or not events.is_empty() or not view.art.plant_strikes.hammer_marks.is_empty():
		return _fail("swing does not release early effects or damage")
	if not await _capture("hammer-swing"): return _fail("downswing frame")
	if not await _wait_for(func() -> bool: return events.size() == 1): return _fail("actual hammer release")
	if not await _capture("hammer-impact"): return _fail("contact frame")
	var cue: Dictionary = view.art.hammer_cues[boss.get_instance_id()]
	if target.health > 0.0 or neighbor.health != neighbor.max_health or float(cue.at) - started < delay:
		return _fail("only the actual target is crushed, at the original deadline")
	if events[0] != [boss.get_instance_id(), target.cell, true] or not skeleton.visible:
		return _fail("real contact with the original rig")
	if view.art.to_local(skeleton.hammer.ground_world()).distance_to(cue.ground) > 0.05:
		return _fail("actual iron lands on the grass where the dust starts")
	var stamps: Array = view.art.plant_strikes.hammer_marks
	if stamps.size() != 1 or stamps[0].ground != cue.ground: return _fail("dust follows the single real target")
	await create_timer(0.070).timeout
	if not await _capture("hammer-weight"): return _fail("contact and dust with feet down")
	var prior := world.now
	var prior_pose := club.global_transform
	view.paused = true
	await create_timer(0.15).timeout
	if world.now != prior or club.global_transform != prior_pose: return _fail("the strike freezes while gameplay is paused")
	view.paused = false
	if not await _wait_for(func() -> bool: return view.art.to_local(skeleton.hammer.ground_world()).y < cue.ground.y-40.0):
		return _fail("lift the weapon off the lawn after contact")
	if not await _capture("hammer-return"): return _fail("follow-through frame")
	if not await _wait_for(func() -> bool: return view.art.hammer_cues.is_empty() and stamps.is_empty()):
		return _fail("both strike layers clear")
	if not await _capture("hammer-walk-again"): return _fail("original gait resumes")
	if not compact:
		var guarded := world.add_plant("wallnut", Vector2i(3, row + 1))
		world.apply_mint(8)
		var second := world.add_boss("gargantuar", row + 1, false)
		second.x = guarded.bounds.end.x + 12.0
		if not await _wait_for(func() -> bool: return events.size() == 2):
			return _fail("protected contact occurs separately")
		if events[1] != [second.get_instance_id(), guarded.cell, false] or guarded.health != guarded.max_health:
			return _fail("Mint immunity keeps its existing behavior")
		if not await _capture("hammer-protected"): return _fail("protected contact frame")
	print("PASS: natural windup, real impact, short dust, planted recovery, pause, saved windup and unchanged hit rules")
	await preload("res://tests/scene_cleanup.gd").finish(self, view)
	quit()

func _wait_for(predicate: Callable) -> bool:
	for i in 520:
		if predicate.call(): return true
		await physics_frame
	return false

func _capture(name: String) -> bool:
	await RenderingServer.frame_post_draw
	var status := root.get_texture().get_image().save_png(folder.path_join(name + ".png"))
	await process_frame
	return status == OK

func _fail(reason: String) -> void:
	printerr("FAIL: " + reason)
	quit(1)
