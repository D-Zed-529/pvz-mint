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
	var run := MintRun.new(MintCatalog.from_baseline(), 671)
	var model := MintBattle.new(run)
	model.next_sky = 45000.0
	model.waves.next_regular_ms = 45000.0
	var enemies: Array[MintZombie] = []
	var nuts: Array[MintPlant] = []
	for i in 2:
		var row := (0 if small else 1) if i == 0 else 3
		var nut := model.add_plant("wallnut", Vector2i(1, row))
		var enemy := model.add_zombie(row, "worker_buckethead" if i == 0 else "worker_conehead", false)
		enemy.x = model.lawn.origin.x + 65.0
		enemies.append(enemy)
		nuts.append(nut)
	var view = load("res://scenes/battle.tscn").instantiate()
	view.state = model
	root.add_child(view)
	var art = view.art
	if not await _until(func() -> bool: return enemies.all(func(z: MintZombie) -> bool: return z.mining == "emerging")):
		return _fail("both workers approach and surface the old way")
	await create_timer(0.45).timeout
	var rising := {}
	for z: MintZombie in enemies:
		var er: Dictionary=art.peeks[z.get_instance_id()]
		var rig: MintWalkerVisual=er.rig
		if rig==null or rig.street==null or rig.get_parent()!=er.worker_gate or er.sprite.visible:
			return _fail("each fitted helmet emerges as real rig within soil")
		rising[z.id]=rig
	if not await _capture("armor-rise"): return _fail("rise screenshot")
	if not await _until(func() -> bool: return enemies.all(func(z: MintZombie) -> bool: return z.mining == "surface")):
		return _fail("original emergence completes")
	await process_frame
	if not await _capture("armor-stride"): return _fail("stride screenshot")
	var bridge := preload("res://tests/worker_handoff.gd").new()
	var recorded := false
	while enemies.any(func(z: MintZombie) -> bool: return not z.attacking):
		for z: MintZombie in enemies:
			var drawn: Dictionary = art.peeks[z.get_instance_id()]
			var walker: MintWalkerVisual = drawn.rig
			if walker!=rising[z.id] or walker.get_parent()!=drawn.node or drawn.worker_gate.visible:
				return _fail("each original soil rig now walks without a wardrobe swap")
			if not walker.street.has_fitted_crown() or walker.street.visual_crown!=z.id or walker.gear.visible:
				return _fail("a complete head and integrated helmet, never a separate hat")
			bridge.sample(z.id,walker)
		if not recorded:
			if not await _capture("armor-weight-step"): return _fail("supported passing step")
			recorded = true
		if model.now > 10000.0: return _fail("natural approach reaches a plant")
		await process_frame
	if not bridge.passed(2): return _fail("boots, crown and unique tool stay continuous")
	if not await _until(func() -> bool: return _both_poses(art, enemies, "", 1)):
		return _fail("both independent armored poses meet the plants at real bites")
	for i in 2:
		if not is_equal_approx(nuts[i].max_health - nuts[i].health, enemies[i].bite):
			return _fail("same bite damage as the original")
		var walker: MintWalkerVisual = art.peeks[enemies[i].get_instance_id()].rig
		if walker.street.global_transform.x.x >= 0.0 or not walker.street.has_fitted_crown() or walker.gear.visible or walker.hand_item.visible or not walker.street.puppet.pick_sp.is_visible_in_tree():
			return _fail("whole right-facing portrait holds the tool and fits the helmet")
		var cap := walker.gear
		if (cap.global_transform * cap.get_rect()).position.y < 0.0:
			return _fail("armored worker headwear stays in the viewport; rack overlap is allowed")
	if not await _capture("armor-contact"): return _fail("complete helmet during contact")
	if not await _until(func() -> bool: return _both_poses(art, enemies, "", 0)):
		return _fail("both armored actors plant their feet between bites")
	if not await _capture("armor-brace"): return _fail("complete helmet during brace")
	for i in 2:
		var hp_ratio := 0.42 if i == 0 else 0.65
		model.hit(enemies[i], enemies[i].life - enemies[i].max_life * hp_ratio, "pea")
	if not await _until(func() -> bool: return art.helmet_falls.size() == 2 and _both_poses(art, enemies, "_damaged", 0)):
		return _fail("damage switches each fitted brim and releases one genuine chip")
	await create_timer(0.14).timeout
	if not await _capture("armor-worn-chip"): return _fail("worn kit and its airborne fragment")
	for piece: MintHelmetFall in art.helmet_falls:
		if not piece.chipped or piece.away >= 0.0 or piece.landing.x >= piece.source.x:
			return _fail("correct-sized break pieces travel behind the tool and head")
	if not await _until(func() -> bool: return _both_poses(art, enemies, "_damaged", 1)):
		return _fail("each chipped brim has its own actual bite pose")
	if not await _capture("armor-worn-contact"): return _fail("damaged helmet during contact")
	var base_coins := run.coins
	var staying := enemies[0 if small else 1]
	var shedding := enemies[1 if small else 0]
	var kept_view: Dictionary=art.peeks[staying.get_instance_id()]
	var kept: MintWalkerVisual=kept_view.rig
	model.hit(staying, staying.life+1.0,"pea")
	if not await _until(func() -> bool: return kept.street.falling() and kept.street.puppet.fall_pick_released and not kept.street.picking):
		return _fail("defeat stays on the last live skeleton and drops exactly its original tool")
	if kept_view.sprite.visible or kept.scale.x>=0.0 or kept.street.visual_crown!=staying.id+"_damaged" or not await _capture("armor-worn-grounded"):
		return _fail("right-facing damaged crown at rest: sprite=%s x=%s outfit=%s kind=%s" % [kept_view.sprite.visible,kept.scale.x,kept.street.visual_crown,kept_view.defeat_kind])
	if not await _until(func() -> bool: return art.retired_enemies.is_empty() and art.helmet_falls.is_empty()):
		return _fail("old chips and the seated figure clear independently")
	model.hit(shedding, shedding.life - shedding.max_life * 0.15, "pea")
	if not await _until(func() -> bool: return art.helmet_falls.size() == 1 and shedding.portrait() == "zombie"):
		return _fail("a real second threshold removes only the helmet from the living worker")
	var bare: MintWalkerVisual = art.peeks[shedding.get_instance_id()].rig
	if bare.active_item != "pickaxe" or not bare.active_gear.is_empty() or art.helmet_falls[0].chipped:
		return _fail("the last damaged helmet falls intact while the mining tool stays held")
	await create_timer(0.14).timeout
	if not await _capture("armor-shed"): return _fail("helmet departure and uncovered head")
	var bare_view: Dictionary=art.peeks[shedding.get_instance_id()]
	model.hit(shedding,shedding.life+1.0,"pea")
	if not await _until(func() -> bool: return bare.street.falling() and bare.street.puppet.fall_pick_released and not bare.street.picking):
		return _fail("bare defeat uses the real street rig")
	if bare_view.sprite.visible or bare.street.has_fitted_crown():
		return _fail("defeated bare worker never restores a helmet or old sprite")
	var paused_at := model.now
	view.paused = true
	await create_timer(0.18).timeout
	if model.now != paused_at or not await _capture("armor-bare-grounded"):
		return _fail("fixed pose during pause")
	view.paused = false
	if not await _until(func() -> bool: return art.retired_enemies.is_empty() and art.helmet_falls.is_empty()):
		return _fail("both retirements expire")
	if model.zombies_defeated != 2 or run.coins != base_coins + staying.coin + shedding.coin:
		return _fail("both actual kills credit the old rewards exactly once")
	print("PASS: natural armored approaches, unchanged bites, whole and worn integrated cels, clean leftwards chips, last visible outfit at defeat, bare defeat and pause")
	await preload("res://tests/scene_cleanup.gd").finish(self, view)
	quit()

func _both_poses(art, enemies: Array[MintZombie], variant: String, phase: int) -> bool:
	for z: MintZombie in enemies:
		var rig: MintWalkerVisual = art.peeks[z.get_instance_id()].rig
		if not z.attacking or rig.active_gear != z.id + variant: return false
		if rig.street == null or not rig.street.visible or rig.street.visual_crown != rig.active_gear or rig.gear.visible: return false
		var body := rig.street
		var painted := body.puppet
		if painted == null or not painted.pick_sp.is_visible_in_tree() or rig.hand_item.visible: return false
		if painted.crown_key != rig.active_gear or painted.hat_sp.get_parent() != painted.head_bone: return false
		if phase == 1:
			if painted.head_sp.texture != MintWalkerPuppetRig.TEX_HEAD_CLOSED or body.meal.clench < 0.9 or z.visual_bite_count < (1 if variant.is_empty() else 2) or z.visual_bite_at != z.last_bite: return false
		elif body.meal.lift > 0.05 or body.leaf.visible: return false
	return true

func _until(predicate: Callable) -> bool:
	for frame in 560:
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
