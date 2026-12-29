extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var folder := args[0]
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1200, 720)
	var run := MintRun.new(MintCatalog.from_baseline(), 54)
	var world := MintBattle.new(run)
	world.waves.next_regular_ms = 30000.0
	world.next_sky = 30000.0
	var wall := world.add_plant("wallnut", Vector2i(4, 2))
	var body := world.add_zombie(2, "normal", false)
	body.x = wall.bounds.end.x + 65.0
	var bucket := world.add_zombie(3, "buckethead", false)
	bucket.x = body.x + 50.0
	var upper := world.add_zombie(0, "normal", false)
	upper.x = body.x + 110.0
	var view = load("res://scenes/battle.tscn").instantiate()
	view.state = world
	root.add_child(view)
	await process_frame
	await process_frame
	var rig: MintWalkerVisual = view.art.peeks[body.get_instance_id()].rig
	var fitted: MintWalkerVisual = view.art.peeks[bucket.get_instance_id()].rig
	var reference := MintWalkerVisual.portrait("normal") as AtlasTexture
	var library := root.get_node("Library")
	if reference == null or library.zombie_art("zombie") != reference or reference.atlas != MintWalkerVisual.StreetRig.OrdinaryCels.ATLAS:
		return _fail("ordinary zombie catalog uses the new walking portrait")
	if fitted.street == null or not fitted.street.has_fitted_crown() or fitted.street.visual_crown != "buckethead" or not fitted.street.face_art.is_visible_in_tree():
		return _fail("shared rig requires the correct bucket")
	var frames := {}
	var initial_health := wall.health
	var size := body.bounds(world.lawn).size
	while not body.attacking and world.now < 7500.0:
		if rig.street == null or not rig.street.is_visible_in_tree(): return _fail("missing street skeleton")
		if rig.street.ordinary == null or not rig.street.ordinary.is_visible_in_tree(): return _fail("missing complete walker cel")
		var cel := rig.street.ordinary.index
		if cel < rig.street.ordinary.WALK_COUNT and not frames.has(cel):
			frames[cel] = true
			if not await _capture(folder, "ordinary-step-" + str(cel)): return _fail("walk screenshot")
		await process_frame
	if frames.size() != rig.street.ordinary.WALK_COUNT or not body.attacking: return _fail("the full slow stepping sequence before real contact")
	while wall.health == initial_health and world.now < 9800.0: await process_frame
	# The model can land its first bite at the instant of contact. The
	# renderer must begin the raise from rest at the next visual tick.
	await process_frame
	await process_frame
	if not await _capture(folder, "ordinary-bite"): return _fail("bite screenshot")
	if not is_equal_approx(initial_health - wall.health, body.bite) or rig.street.ordinary.meal_index < 0 or body.bounds(world.lawn).size != size:
		return _fail("bite damage %s vs %s, pose %s, size %s vs %s" % [initial_health - wall.health, body.bite, rig.street.ordinary.meal_index, body.bounds(world.lawn).size, size])
	var upper_view: Dictionary = view.art.peeks[upper.get_instance_id()]
	var upper_rig: MintWalkerVisual = upper_view.rig
	var ink := upper_rig.street.ordinary
	if not ink.global_transform.get_scale().is_equal_approx(rig.street.ordinary.global_transform.get_scale()):
		return _fail("upper lane uses the same ordinary cel scale")
	body.freeze_until = world.now + 480.0
	var frozen_x := body.x
	await create_timer(0.15).timeout
	if body.x != frozen_x or body.attacking or rig.modulate != Color("#b2cdef"):
		return _fail("existing freeze behavior and tint")
	root.size = Vector2i(800, 480)
	await process_frame
	await process_frame
	if not await _capture(folder, "ordinary-small"): return _fail("small screenshot")
	print("PASS: ordinary walker poses, bite, freeze, shared preview, top lane and bucket mount")
	quit()

func _capture(folder: String, name: String) -> bool:
	if DisplayServer.get_name() == "headless": return true
	await RenderingServer.frame_post_draw
	var saved := root.get_texture().get_image().save_png(folder.path_join(name + ".png"))
	await process_frame
	return saved == OK

func _fail(reason: String) -> void:
	printerr("FAIL: " + reason)
	quit(1)
