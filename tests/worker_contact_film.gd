extends SceneTree

var folder: String

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if DisplayServer.get_name()=="headless":
		Engine.max_fps = 72
		Engine.time_scale = 1.5
	var args := OS.get_cmdline_user_args()
	folder = args[0] if not args.is_empty() else "user://"
	var small := args.has("small")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800, 480) if small else Vector2i(1200, 720)
	var run := MintRun.new(MintCatalog.from_baseline(), 541)
	var model := MintBattle.new(run)
	model.next_sky = 45000.0
	model.waves.next_regular_ms = 45000.0
	var row := 0 if small else 1
	var walnut := model.add_plant("wallnut", Vector2i(2, row))
	var neighbor := model.add_plant("wallnut", Vector2i(2, row + 1))
	var worker := model.add_zombie(row, "worker_normal", false)
	worker.x = model.lawn.origin.x + (235.0 if args.has("ridge") else 72.0)
	var view = load("res://scenes/battle.tscn").instantiate()
	view.state = model
	root.add_child(view)
	var art = view.art
	if args.has("ridge"):
		var ridges := {}
		while worker.mining == "burrowing":
			if DisplayServer.get_name()=="headless": await process_frame
			else: await RenderingServer.frame_post_draw
			if worker.mining != "burrowing": break
			var soil: Sprite2D = art.peeks[worker.get_instance_id()].sprite
			if worker.targetable() or not soil.texture is AtlasTexture or soil.texture.atlas != MintBossStoryArt.MINER_RIDGES:
				return _fail("buried worker stays untargetable below the moving soil")
			ridges[soil.texture] = true
		if ridges.size() < 2: return _fail("moving soil changes profile before emergence")
	if not await _until(func() -> bool: return worker.mining == "emerging"):
		return _fail("worker emerges as usual")
	await create_timer(0.50).timeout
	var emerging: Dictionary = art.peeks[worker.get_instance_id()]
	var rising: MintWalkerVisual = emerging.rig
	if rising==null or rising.street==null or rising.get_parent()!=emerging.worker_gate or emerging.sprite.visible:
		return _fail("same rig and tool rise inside the soil clip, without painted hand")
	if not await _capture("worker-rise"): return _fail("worker rise screenshot")
	if not await _until(func() -> bool: return worker.mining == "surface"):
		return _fail("natural emergence completes")
	await process_frame
	var display: Dictionary = art.peeks[worker.get_instance_id()]
	var walker: MintWalkerVisual = display.rig
	if walker!=rising or walker.get_parent()!=display.node or display.worker_gate.visible:
		return _fail("emergence hands the identical skeleton onto the lane")
	var bridge := preload("res://tests/worker_handoff.gd").new()
	var stride_shot := false
	while not worker.attacking:
		if model.now > 12000.0: return _fail("natural approach reaches a plant")
		bridge.sample(worker.id,walker)
		if not stride_shot and walker.street.puppet.pick_sp.is_visible_in_tree():
			if not await _capture("worker-before-contact"): return _fail("approach screenshot")
			stride_shot = true
		await process_frame
	if not bridge.passed(1) or not stride_shot or worker.direction()!=1 or walker.active_item!="pickaxe":
		return _fail("right-facing continuous feet, face, and unique fitted tool")
	if not await _until(func() -> bool: return walker.street.puppet.head_sp.texture == MintWalkerPuppetRig.TEX_HEAD_CLOSED and walker.street.meal.clench > 0.9 and walnut.health < walnut.max_health):
		return _fail("both feet brace on the actual bite tick")
	if not is_equal_approx(walnut.max_health - walnut.health, worker.bite) or neighbor.health != neighbor.max_health:
		return _fail("first bite changes the expected plant and damage only")
	if not await _capture("worker-contact"): return _fail("contact screenshot")
	if not await _until(func() -> bool: return walker.street.meal.lift < 0.05 and walker.street.puppet.pick_sp.is_visible_in_tree() and not walker.hand_item.is_visible_in_tree()):
		return _fail("worker straightens into the planted rest pose between bites")
	if not await _capture("worker-brace"): return _fail("brace screenshot")
	var coins := run.coins
	model.hit(worker, 15.0, "pea")
	if not await _capture("worker-hit") or run.coins != coins or not art.retired_enemies.is_empty():
		return _fail("nonlethal feedback leaves the worker alive")
	model.hit(worker, worker.life + 1.0, "pea")
	if not await _until(func() -> bool: return walker.street.falling() and not walker.street.picking and walker.street.puppet.pick_sp.get_parent()==walker.street.puppet.rig_root):
		return _fail("same right-facing rig releases its original tool at defeat")
	if display.sprite.visible or walker.scale.x>=0.0 or not await _capture("worker-grounded"):
		return _fail("old grounded portrait never replaces the live skeleton")
	var paused_time := model.now
	var contact_shadow: Vector2 = display.shadow.position
	view.paused = true
	await create_timer(0.14).timeout
	if model.now != paused_time or display.shadow.position != contact_shadow:
		return _fail("pause keeps the grounded shadow fixed")
	view.paused = false
	if not await _until(func() -> bool: return art.retired_enemies.is_empty()) or run.coins != coins + worker.coin or model.zombies_defeated != 1:
		return _fail("collapse clears and awards the unchanged bounty exactly once")
	print("PASS: real emergence and walk; same bite and neighboring lane; planted tool poses, hit, mirrored fade, pause and reward")
	await preload("res://tests/scene_cleanup.gd").finish(self, view)
	quit()

func _until(predicate: Callable) -> bool:
	for frame in 740:
		if predicate.call(): return true
		await process_frame
	return false

func _capture(name: String) -> bool:
	if DisplayServer.get_name()=="headless": return true
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().save_png(folder.path_join(name + ".png")) == OK

func _fail(reason: String) -> void:
	printerr("FAIL: " + reason)
	quit(1)
