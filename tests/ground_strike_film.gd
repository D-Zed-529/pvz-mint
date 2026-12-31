extends SceneTree

func _initialize() -> void:
	call_deferred("_film")

func _film() -> void:
	var args := OS.get_cmdline_user_args()
	var folder := args[0]
	var mode := args[1]
	var before := args.has("before")
	var homing := mode == "squash" and args.has("homing")
	var corner := mode == "squash" and args.has("corner")
	var idle_squash := mode == "squash" and args.has("idle")
	root.mode = Window.MODE_WINDOWED
	var compact := (mode in ["cherry", "cherry-pair"] and not args.has("large")) or homing or corner or args.has("small")
	root.size = Vector2i(800, 480) if compact else Vector2i(1200, 720)
	var run := MintRun.new(MintCatalog.from_baseline(), 51)
	if mode == "mine": run.passives = {"high_risk_mine": "purple"}
	if mode == "squash": run.passives = {"big_squash": "purple"}
	if homing: run.passives.homing_squash = "gold"
	if mode == "cherry": run.passives = {"second_blast": "blue"}
	if mode == "echo-mix": run.passives = {"second_blast": "blue"}
	if mode == "nuke": run.passives = {"cherry_nuke": "gold"}
	var world := MintBattle.new(run)
	world.waves.next_regular_ms = 45000.0
	world.next_sky = 45000.0
	var view = load("res://scenes/battle.tscn").instantiate()
	view.state = world
	root.add_child(view)
	if mode == "echo-mix":
		await _mix(folder, view, world)
		return
	if mode == "cherry-pair":
		await _pair(folder, view, world)
		return
	var source: MintPlant
	var idle_mine: MintPlant
	var affected: Array[MintZombie] = []
	var isolated: MintZombie
	var other_corner: MintZombie
	var squash_cell := Vector2i.ZERO
	var strikes := []
	if not before:
		world.connect("plant_impact", func(kind: String, _plant: MintPlant, at: Vector2, areas: Array[Rect2], _duration: float) -> void:
			strikes.append({"kind": kind, "at": at, "mask": areas}))
	match mode:
		"squash":
			var put := Vector2i(1, 4) if corner else (Vector2i(4, 0) if homing else Vector2i(3, 2))
			var hit := Vector2i(0, 4) if corner else (Vector2i(3, 0) if homing else Vector2i(4, 2))
			squash_cell = hit
			source = world.add_plant("squash", put)
			if idle_squash:
				await create_timer(0.34).timeout
				var still: Texture2D = view.art.peeks[source.get_instance_id()].sprite.texture
				var card: Texture2D = view.cards.squash.figure.texture
				view._select("squash")
				if source.state_at >= 0.0 or view.preview.texture != still or (still != card and (not still is AtlasTexture or still.atlas != card)):
					return _fail("squash resting figure matches seed and placement")
				if not before and (not still is AtlasTexture or still.atlas.resource_path.get_file() != "squash_resting.png"):
					return _fail("new separate base portrait")
				view._cancel()
				if not await _capture(folder, "squash-idle"): return _fail("resting portrait screenshot")
			affected = [_zombie(world, hit, -12.0), _zombie(world, hit, 20.0)]
			isolated = _zombie(world, hit + (Vector2i.UP if corner else Vector2i.DOWN))
			if homing or corner:
				for zombie: MintZombie in affected: zombie.speed = 0.0
		"cherry":
			affected = [_zombie(world, Vector2i(1, 0)), _zombie(world, Vector2i(1, 1))]
			isolated = _zombie(world, Vector2i(2, 1), 29.0)
		"nuke":
			affected = [_zombie(world, Vector2i(8, 0), 62.0), _zombie(world, Vector2i(1, 4))]
		"mine":
			source = world.add_plant("potato_mine", Vector2i(4, 2))
			if args.has("stages"): idle_mine = world.add_plant("potato_mine", Vector2i(2, 4))
			affected = [_zombie(world, Vector2i(4, 1)), _zombie(world, Vector2i(5, 2))]
			isolated = _zombie(world, Vector2i(5, 1))
			if args.has("crowd"):
				affected.append(_zombie(world, Vector2i(3, 2)))
				affected.append(_zombie(world, Vector2i(4, 3)))
				other_corner = _zombie(world, Vector2i(3, 1))
				for z: MintZombie in world.zombies: z.speed = 0.0
			world.now = source.ready_at - 560.0
			for z: MintZombie in world.zombies: z.last_bite = world.now
	if mode in ["cherry", "nuke"]:
		await create_timer(0.35).timeout
		source = world.add_plant("cherry_bomb", Vector2i(0, 0) if mode == "cherry" else Vector2i(4, 2))
	if mode == "squash":
		await create_timer(0.095).timeout
		var actor: Sprite2D = view.art.peeks[source.get_instance_id()].sprite
		var pose := actor.texture
		var rig = view.art.peeks[source.get_instance_id()].get("squash_rig")
		if not before and (not rig or not rig.visible): return _fail("motion skeleton missing")
		var brace: Vector2 = Vector2.ZERO if before else rig.joints[0].scale
		if source.state_at < 0.0 or not await _capture(folder, "squash-windup"): return _fail("authentic squash wind-up")
		while world.now < source.state_at + 205.0: await physics_frame
		if not await _capture(folder, "squash-flight") or (not before and (pose != actor.texture or brace == rig.joints[0].scale)):
			return _fail("separate squash wind-up and flight poses")
		if args.has("new_art") and (actor.z_index <= 0 or actor.flip_h or (rig.facing < 0.0) != (homing or corner)
				or not rig.mesh.is_visible_in_tree() or rig.mesh.texture != actor.texture.atlas):
			return _fail("actual in-flight pose clears walkers and faces the target")
		var saved: MintBattle = MintCheckpoint.restore(run.catalog, MintCheckpoint.pack(world)).battle
		if saved.plants[source.cell].state_at != source.state_at or saved.plants[source.cell].attack_x != source.attack_x:
			return _fail("squash wind-up keeps its existing timing and target on save")
	elif mode == "mine":
		await create_timer(0.16).timeout
		if source.art != "potato_mine_buried" or not await _capture(folder, "mine-armed-soon"):
			return _fail("buried mine and original arming gate")
		if idle_mine != null:
			var art: AtlasTexture = view.art.peeks[idle_mine.get_instance_id()].sprite.texture
			var copy: MintBattle = MintCheckpoint.restore(run.catalog, MintCheckpoint.pack(world)).battle
			if not art.atlas.resource_path.ends_with("potato_mine_stages.png") or copy.plants[idle_mine.cell].ready_at != idle_mine.ready_at:
				return _fail("new waiting portrait at the original checkpoint deadline")
	while affected[0].life >= 10000.0: await physics_frame
	await create_timer(0.135).timeout
	if not await _capture(folder, mode + "-impact"): return _fail("save impact frame")
	if idle_mine != null:
		var art: AtlasTexture = view.art.peeks[idle_mine.get_instance_id()].sprite.texture
		var ready: AtlasTexture = view.cards.potato_mine.figure.texture
		if idle_mine.art != "potato_mine" or art != ready or not await _capture(folder, "mine-fully-armed"):
			return _fail("armed uses the new seed portrait while the other mine triggers")
	var damage := float(world.t.ZOMBIE_MAX_HEALTH) * 6.0 * (2.0 if mode == "nuke" else 1.0)
	if not affected.all(func(z: MintZombie) -> bool: return z.life == 10000.0 - damage):
		return _fail("original numerical damage and coverage")
	if isolated != null and isolated.life != 10000.0: return _fail("cells outside the footprint stay unharmed")
	if other_corner != null and other_corner.life != 10000.0: return _fail("the opposite diagonal is also outside the true cross")
	if not before:
		if strikes.size() != 1 or strikes.front().mask.is_empty(): return _fail("visual must receive the actual mask")
		var mask: Array = strikes.front().mask
		if mode == "squash" and (mask.size() != 1 or mask[0] != world.lawn.cell_rect(squash_cell)):
			return _fail("the painted squash footprint shows exactly the original hit cell")
		if mode == "mine" and mask.size() != 2: return _fail("the purple cross must not become a square")
		if mode == "cherry" and (mask.size() != 1 or mask[0] != world.lawn.clipped_area(source.cell, Vector2i.ONE)):
			return _fail("corner cherry mask must stop at the board edge")
		if mode == "nuke" and mask[0].get_area() <= world.lawn.rect.get_area(): return _fail("the nuke still damages outside the grass")
	if mode == "mine" and args.has("crowd"):
		var paint: Dictionary = view.art.plant_strikes.active.front()
		if paint.tiles.size() != 5 or paint.edges.size() != 24 or not await _capture(folder, "mine-crowded-cross"):
			return _fail("the drawn cross must match five actual tiles and their exterior perimeter")
		await create_timer(0.155).timeout
		if not await _capture(folder, "mine-clods-fall"): return _fail("painted clods fall after the impact core")
		await create_timer(0.26).timeout
		if not view.art.plant_strikes.active.is_empty(): return _fail("mine footprint clears on the original visual deadline")
	if mode == "nuke" and args.has("ash"):
		var impact: Dictionary = view.art.plant_strikes.active.front()
		if not impact.all or impact.echo or not await _capture(folder, "nuke-ash-near"):
			return _fail("actual full-yard strike supplies the advancing ash wave")
		await create_timer(0.14).timeout
		if not await _capture(folder, "nuke-ash-far"): return _fail("wide ash front capture")
		await create_timer(0.45).timeout
		if not view.art.plant_strikes.active.is_empty() or not await _capture(folder, "nuke-cleared"):
			return _fail("expired strike clears the visual wave from the board")
	if homing and args.has("new_art"):
		var impact_at := source.ready_at - 500.0
		var actor: Node2D = view.art.peeks[source.get_instance_id()].node
		var sprite: Sprite2D = view.art.peeks[source.get_instance_id()].sprite
		var home_x: float = view.projection.point(source.bounds.get_center()).x
		while world.now < impact_at + 225.0: await physics_frame
		if not await _capture(folder, "squash-returning") or actor.position.x <= view.projection.point(strikes[0].at).x or actor.position.x >= home_x or not sprite.visible or sprite.flip_h:
			return _fail("visible outbound and returning path with opposite facing")
		while world.now < impact_at + 444.0: await physics_frame
		if not await _capture(folder, "squash-home") or not is_equal_approx(actor.position.x, home_x) or sprite.z_index != 0 or source.state_at >= 0.0 or source.ready_at - impact_at != 500.0:
			return _fail("homing squash back at original cell before original next trigger")
	if mode == "cherry":
		var replay: MintBattle = MintCheckpoint.restore(run.catalog, MintCheckpoint.pack(world)).battle
		if source.state != "second_blast" or replay.plants[source.cell].ready_at != source.ready_at:
			return _fail("second blast timer is checkpointed")
		if args.has("new_art"):
			while world.now < source.ready_at - 285.0: await physics_frame
			var fruit: Texture2D = view.art.peeks[source.get_instance_id()].sprite.texture
			var normal: Texture2D = view.cards.cherry_bomb.figure.texture
			var original_cost := world.card_cost("cherry_bomb")
			if fruit != normal or normal.atlas.resource_path.get_file() != "cherry_pair.png" or original_cost != 150:
				return _fail("cherry figure matches battle and seed packet at the original cost")
			if not await _capture(folder, "cherry-portrait"): return _fail("cherry source in battle")
		while world.now < source.ready_at + 90.0: await physics_frame
		if not await _capture(folder, "cherry-echo") or (not before and strikes.size() != 2): return _fail("second blast must reach the art")
		if not affected.all(func(z: MintZombie) -> bool: return z.life == 10000.0 - damage * (1.0 + float(run.passive_value("second_blast")))):
			return _fail("second blast keeps its damage multiplier")
		if not before and isolated.life != 10000.0: return _fail("the echo also leaves the outside zombie unharmed")
	await create_timer(0.35).timeout
	await preload("res://tests/scene_cleanup.gd").finish(self,view)
	print("PASS: %s original hit, timing, footprint and visual route" % mode)
	quit()

func _zombie(world: MintBattle, tile: Vector2i, offset := 0.0) -> MintZombie:
	var z := world.add_zombie(tile.y, "buckethead", false)
	z.x = world.lawn.cell_rect(tile).get_center().x - z.width * 0.5 + offset
	z.life = 10000.0
	z.max_life = 10000.0
	return z

func _mix(folder: String, view, world: MintBattle) -> void:
	var left := Vector2i(2, 2)
	var right := Vector2i(6, 2)
	var first_enemy := _zombie(world, left)
	var second_enemy := _zombie(world, right)
	var outside := _zombie(world, Vector2i(4, 0))
	for zombie: MintZombie in [first_enemy, second_enemy, outside]:
		zombie.speed = 0.0
		zombie.bite = 0.0
	var seen: Array[Dictionary] = []
	world.plant_impact.connect(func(kind: String, plant: MintPlant, _at: Vector2, mask: Array[Rect2], _duration: float) -> void:
		if kind == "cherry": seen.append({"cell": plant.cell, "echo": plant.state == "second_blast", "time": view.state.now, "area": mask[0]}))
	var first := world.add_plant("cherry_bomb", left)
	while first.state != "second_blast": await physics_frame
	var echo_due := first.ready_at
	while world.now < echo_due - 25.0: await physics_frame
	world.now = echo_due - 0.4
	world.add_plant("cherry_bomb", right)
	while seen.size() < 3 and world.now <= echo_due + 320.0: await physics_frame
	var damage := float(world.t.ZOMBIE_MAX_HEALTH * world.t.CHERRY_BOMB_DAMAGE_MULTIPLIER)
	var echo := float(world.run.passive_value("second_blast"))
	if seen.size() != 3 or not seen[1].echo or seen[2].echo or seen[1].cell != left or seen[2].cell != right:
		return _fail("expected one echo and one primary on the same tick; got %s" % [seen])
	if not is_equal_approx(echo_due - seen[0].time, 1000.0) or seen[1].time < echo_due or seen[1].time - echo_due > 17.0 or seen[1].time != seen[2].time or seen[1].area != seen[0].area:
		return _fail("the echo uses the original one second delay and same footprint")
	var first_hit := is_equal_approx(first_enemy.life, 10000.0 - damage * (1.0 + echo))
	var second_hit := is_equal_approx(second_enemy.life, 10000.0 - damage)
	if not first_hit or not second_hit or outside.life != 10000.0:
		return _fail("the two effects still hit their own intended tiles")
	await create_timer(0.12).timeout
	if view.art.plant_strikes.active.size() != 2 or not await _capture(folder, "echo-and-primary"):
		return _fail("record both simultaneous, independent live effects")
	await create_timer(0.19).timeout
	if not await _capture(folder, "echo-embers"): return _fail("record the fading secondary edge")
	print("PASS: simultaneous distinct cherry signals, exact delay, original damage and coverage")
	quit()

func _pair(folder: String, view, world: MintBattle) -> void:
	var targets := [_zombie(world, Vector2i(7, 0)), _zombie(world, Vector2i(8, 1)), _zombie(world, Vector2i(5, 0))]
	for enemy: MintZombie in targets:
		enemy.speed = 0.0
		enemy.bite = 0.0
	var recorded: Array[Rect2] = []
	world.plant_impact.connect(func(kind: String, _plant: MintPlant, _at: Vector2, areas: Array[Rect2], _duration: float) -> void:
		if kind == "cherry": recorded.append(areas[0]))
	await create_timer(0.20).timeout
	var cells := [Vector2i(7, 0), Vector2i(8, 0)]
	for cell: Vector2i in cells: world.add_plant("cherry_bomb", cell)
	while recorded.size() < 2 and world.now < 800.0: await physics_frame
	var damage := float(world.t.ZOMBIE_MAX_HEALTH * world.t.CHERRY_BOMB_DAMAGE_MULTIPLIER)
	if recorded != [world.lawn.clipped_area(cells[0], Vector2i.ONE), world.lawn.clipped_area(cells[1], Vector2i.ONE)]:
		return _fail("two real primary impacts preserve the intersecting clipped masks")
	if targets[0].life != 10000.0 - damage * 2.0 or targets[1].life != targets[0].life or targets[2].life != 10000.0:
		return _fail("overlap retains both damage events without spilling onto the next tile")
	await create_timer(0.135).timeout
	if view.art.plant_strikes.active.size() != 2 or not await _capture(folder, "cherry-double-corner"):
		return _fail("separate primary bursts at the right edge")
	await create_timer(0.17).timeout
	if not await _capture(folder, "cherry-double-ground"): return _fail("recurring cherry bursts leave two fading contact marks")
	print("PASS: two corner cherries preserve real overlap, boundaries, hits and separate visuals")
	quit()

func _capture(folder: String, file: String) -> bool:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().save_png(folder.path_join(file + ".png")) == OK

func _fail(reason: String) -> void:
	printerr("FAIL: " + reason)
	quit(1)
