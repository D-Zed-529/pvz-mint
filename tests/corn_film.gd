extends SceneTree

func _initialize() -> void:
	call_deferred("_film")

func _film() -> void:
	var args := OS.get_cmdline_user_args()
	var folder := args[0]
	var variant := args[1]
	var before := args.has("before")
	var contrast := variant == "normal" and args.has("contrast")
	var lane := 0 if args.has("top") else 2
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800, 480) if lane == 0 else Vector2i(1200, 720)
	if args.has("spread"):
		await _edge_spread(folder)
		return
	var run := MintRun.new(MintCatalog.from_baseline(), 19)
	if variant == "butter": run.passives = {"butter_time": "gold"}
	if variant == "popcorn": run.passives = {"popcorn_corn": "gold"}
	var world := MintBattle.new(run)
	world.waves.next_regular_ms = 30000.0
	world.next_sky = 30000.0
	var view = load("res://scenes/battle.tscn").instantiate()
	view.state = world
	root.add_child(view)
	var source := world.add_plant("corn_thrower", Vector2i(2, lane))
	if args.has("look"):
		await process_frame
		await process_frame
		var figure: Sprite2D = view.art.peeks[source.get_instance_id()].sprite
		var card: Texture2D = view.cards.corn_thrower.figure.texture
		view._select("corn_thrower")
		if figure.texture != view.preview.texture or (figure.texture != card and figure.texture.atlas != card):
			return _fail("corn card, preview and unit use the same image")
		view._cancel()
		if not await _capture(folder, "corn-idle"): return _fail("corn idle")
	var target := world.add_zombie(lane, "buckethead", false)
	var nearby := world.add_zombie(lane + 1, "buckethead", false)
	var distant := world.add_zombie(4, "buckethead", false)
	var winged := world.add_boss("winged", lane + 1, false)
	target.x = 650.0
	nearby.x = 650.0
	distant.x = 650.0
	winged.x = 665.0
	if variant == "butter" and args.has("crowd"):
		nearby.x = 617.0
		var flank := world.add_zombie(lane, "buckethead", false)
		flank.x = 705.0
		flank.speed = 0.0
	var original := target.life
	var neighbor_life := nearby.life
	var far_life := distant.life
	var pilot_life := winged.life
	if variant == "butter":
		# Pick a deterministic first successful roll, then let the actual plant fire it.
		for seed: int in range(100):
			run.rng.seed = seed
			if run.rng.randf() < float(run.passive_value("butter_time")):
				run.rng.seed = seed
				break
		world.burn(target, 4500.0)
		target.slow_until = 4500.0
		target.slow = 0.10
	await create_timer(0.085).timeout
	var first: MintProjectile = world.projectiles.front() if not world.projectiles.is_empty() else null
	if first == null or first.type != "corn" or first.corn_variant != variant:
		return _fail("actual corn throw must use " + variant)
	if not await _capture(folder, variant + "-release"): return _fail("release shot")
	var finish := source.last_shot + first.flight * 1000.0
	while world.now < finish - first.flight * 480.0: await physics_frame
	if first.position.y >= minf(first.origin.y, first.landing.y) or not await _capture(folder, variant + "-arc"):
		return _fail("the projectile follows its actual arc")
	if not before:
		var air: Dictionary = view.art.peeks[first.get_instance_id()]
		if air.shadow == null or absf(air.sprite.rotation) < 0.2 or air.shadow.position.y - air.node.position.y < 26.0:
			return _fail("the tumbled payload must have a separated ground reference")
		var sprite: Sprite2D = air.sprite
		var sky: Rect2 = sprite.transform * sprite.get_rect()
		if air.node.position.y + sky.position.y < 79.0: return _fail("the arc stays visible below the seed tray")
	var restore: MintBattle = MintCheckpoint.restore(run.catalog, MintCheckpoint.pack(world)).battle
	var saved: MintProjectile = restore.projectiles.front()
	if saved.landing != first.landing or saved.elapsed != first.elapsed or saved.flight != first.flight or saved.corn_variant != variant:
		return _fail("save preserves flight and payload")
	if contrast:
		var glint := first.landing + Vector2(32.0, -14.0)
		world.spawn_sun(glint, glint.y)
	while first in world.projectiles: await physics_frame
	await create_timer(0.065).timeout
	if not await _capture(folder, variant + "-impact"): return _fail("contact frame")
	if not before:
		var layer = view.art.corn_ground_fx if variant == "popcorn" else view.art.projectile_fx
		var burst: Dictionary = layer.corn_bursts.back() if not layer.corn_bursts.is_empty() else {}
		if burst.get("variant") != variant: return _fail("a real landing must produce its matching visual")
	var visual: Dictionary = view.art.peeks[target.get_instance_id()]
	if distant.life != far_life or winged.life != pilot_life: return _fail("distant lane and winged keep their original immunity")
	if variant == "popcorn":
		if original - target.life != 20.0 or neighbor_life - nearby.life != 20.0:
			return _fail("popcorn damage and adjacent lane coverage")
		if not before:
			await create_timer(0.19).timeout
			if not await _capture(folder, "popcorn-bloom"): return _fail("visible popcorn and flakes")
			await create_timer(0.40).timeout
			if not view.art.corn_ground_fx.corn_bursts.is_empty(): return _fail("the popcorn cloud should clear naturally")
	elif variant == "normal":
		if original - target.life != 10.0 or nearby.life != neighbor_life:
			return _fail("kernel damages only its single target")
		if contrast:
			await create_timer(0.085).timeout
			if not await _capture(folder, "normal-chips"): return _fail("compare late chips with the nearby sun")
			await create_timer(0.085).timeout
			if world.suns.size() != 1 or not view.art.projectile_fx.corn_bursts.is_empty() or not await _capture(folder, "normal-clear"):
				return _fail("impact disappears while the original sun stays")
	else:
		if target.butter_until <= world.now or target.freeze_until != target.butter_until or target.burn_until <= world.now:
			return _fail("butter freezes while burn continues")
		if not before:
			var tags: Dictionary = visual.get("statuses", {})
			for key in ["butter", "slow"]:
				if not tags.has(key) or not tags[key].visible: return _fail("missing simultaneous status: " + key)
			if tags.has("frost") and tags.frost.visible: return _fail("butter is not a cold freeze")
			if tags.has("flame") and tags.flame.visible: return _fail("slow takes priority over the flame marker")
			if tags.butter.position.y >= 0.0:
				return _fail("butter must stay on the head")
			var contact: Vector2 = view.art.projectile_fx.corn_bursts.back().at
			if contact.y > visual.shadow.position.y - 48.0 or contact.distance_to(view.art._lob_crown(target, visual.shadow.position)) > 5.0:
				return _fail("butter splash missed the crown")
			var butter_top: float = visual.node.position.y + tags.butter.position.y - tags.butter.texture.get_height() * tags.butter.scale.y * 0.5
			if butter_top < 80.0: return _fail("butter stays below the seed tray on the first lane")
		source.last_shot = world.now + 5000.0
		var deadline := target.butter_until
		while world.now < deadline + 50.0: await physics_frame
		await RenderingServer.frame_post_draw
		if not before and (visual.statuses.butter.visible or (visual.statuses.has("frost") and visual.statuses.frost.visible) or not visual.statuses.slow.visible or target.burn_until <= world.now):
			return _fail("expired butter must leave slow and underlying burn intact")
		target.slow_until = world.now
		await process_frame
		await RenderingServer.frame_post_draw
		if not before and (not visual.statuses.has("flame") or not visual.statuses.flame.visible or visual.statuses.slow.visible):
			return _fail("flame must resume after the cold marker expires")
		if not await _capture(folder, variant + "-thaw"): return _fail("status expiry frame")
	print("PASS: %s authentic launch, arc, saved flight, damage and statuses" % variant)
	await preload("res://tests/scene_cleanup.gd").finish(self, view)
	quit()

func _edge_spread(folder: String) -> void:
	var run := MintRun.new(MintCatalog.from_baseline(), 19)
	run.passives = {"triple_corn": "gold"}
	var world := MintBattle.new(run)
	world.waves.next_regular_ms = 30000.0
	world.next_sky = 30000.0
	var view = load("res://scenes/battle.tscn").instantiate()
	view.state = world
	root.add_child(view)
	var source := world.add_plant("corn_thrower", Vector2i(2, 0))
	var upper := world.add_zombie(0, "buckethead", false)
	var lower := world.add_zombie(1, "buckethead", false)
	var outside := world.add_zombie(2, "buckethead", false)
	for enemy: MintZombie in [upper, lower, outside]:
		enemy.x = 613.0
		enemy.speed = 0.0
	var initial := upper.life
	await create_timer(0.085).timeout
	var shots := world.projectiles.duplicate()
	if shots.size() != 3 or shots.map(func(shot: MintProjectile) -> int: return shot.row) != [0, 0, 1]:
		return _fail("the top volley still folds onto the same two real lanes")
	if not is_equal_approx(shots[1].landing.x - shots[0].landing.x, 16.0): return _fail("the original doubled edge landing points stay 16 units apart")
	while world.now < source.last_shot + 210.0: await physics_frame
	await RenderingServer.frame_post_draw
	var near: Dictionary = view.art.peeks[shots[0].get_instance_id()]
	var regular: Dictionary = view.art.peeks[shots[1].get_instance_id()]
	if near.node.position.distance_to(regular.node.position) < 23.0 or not is_equal_approx(near.shadow.position.x, near.node.position.x):
		return _fail("edge kernels and their shadows: %s, %s, %s" % [near.node.position, regular.node.position, near.shadow.position])
	for shot: MintProjectile in shots:
		var air: Dictionary = view.art.peeks[shot.get_instance_id()]
		var sprite: Sprite2D = air.sprite
		if sprite.texture != MintCornArt.flight("normal") or air.node.position.y + (sprite.transform * sprite.get_rect()).position.y < 80.0:
			return _fail("the cropped kernels all clear the tray")
	if not await _capture(folder, "triple-corn-edge"): return _fail("real three-kernel flight")
	var saved: MintBattle = MintCheckpoint.restore(run.catalog, MintCheckpoint.pack(world)).battle
	for i in shots.size():
		if saved.projectiles[i].landing != shots[i].landing or saved.projectiles[i].flight != shots[i].flight:
			return _fail("saving keeps all three actual endpoints and deadlines")
	while not world.projectiles.is_empty(): await physics_frame
	if initial - upper.life != 20.0 or initial - lower.life != 10.0 or outside.life != initial:
		return _fail("the two edge hits and one adjacent hit retain their original damage and lanes")
	if not await _capture(folder, "triple-corn-landed"): return _fail("three true landings")
	print("PASS: edge triple corn separates visually, actual volley, saved flight and damage unchanged")
	await preload("res://tests/scene_cleanup.gd").finish(self, view)
	quit()

func _capture(folder: String, file: String) -> bool:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().save_png(folder.path_join(file + ".png")) == OK

func _fail(reason: String) -> void:
	printerr("FAIL: " + reason)
	quit(1)
