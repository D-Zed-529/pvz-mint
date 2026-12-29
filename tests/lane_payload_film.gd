extends SceneTree

func _initialize() -> void:
	call_deferred("_film")

func _film() -> void:
	var args := OS.get_cmdline_user_args()
	var folder := args[0]
	var mode := args[1]
	var before := args.has("before")
	var is_fire := mode == "fire"
	var single := is_fire and args.has("single")
	var is_ice := mode == "ice"
	var top_meteor := mode == "meteor" and args.has("top")
	var meteor_rank := "gold" if top_meteor else "white"
	var meteor_key := "melon_meteor|" + meteor_rank
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800, 480) if (is_ice and not args.has("wide")) or args.has("small") else Vector2i(1200, 720)
	var run := MintRun.new(MintCatalog.from_baseline(), 53)
	if args.has("legacy-portrait"):
		var legacy := AtlasTexture.new()
		legacy.atlas = load("res://assets/portraits_v2/plants/jalapeno.png")
		legacy.region = Rect2(legacy.atlas.get_image().get_used_rect())
		legacy.filter_clip = true
		root.get_node("Library").plant_portraits["jalapeno"] = legacy
	if is_fire and not single: run.passives = {"skyward_pepper": "gold", "pepper_afterheat": "white"}
	if is_ice: run.passives = {"skyward_pepper": "gold", "calm_jalapeno": "white"}
	if mode == "meteor": run.add_item("melon_meteor", meteor_rank)
	if mode == "meteor" and args.has("tools"):
		run.passives.prepared_bag = "purple"
		run.add_item("time_hourglass", "blue")
		run.add_item("lucky_coin", "gold")
	var world := MintBattle.new(run)
	world.sun = 250
	world.waves.next_regular_ms = 45000.0
	world.next_sky = 45000.0
	var view = load("res://scenes/battle.tscn").instantiate()
	view.state = world
	root.add_child(view)
	var cues := []
	if not before and (is_fire or is_ice):
		world.connect("pepper_sweep", func(cell: Vector2i, rows: Array[int], cold: bool) -> void:
			cues.append([cell, rows.duplicate(), cold]))
	elif not before:
		world.connect("melon_impact", func(cell: Vector2i, area: Rect2) -> void:
			cues.append([cell, area]))
	var target: Vector2i
	var hit: Array[MintZombie] = []
	var excluded: MintZombie
	var winged: MintZombie
	if is_fire:
		target = Vector2i(3, 2)
		hit = [_zombie(world, Vector2i(3, 1)), _zombie(world, Vector2i(5, 2)), _zombie(world, Vector2i(7, 3))]
		excluded = _zombie(world, Vector2i(6, 4))
		if args.has("crowd"):
			for tile: Vector2i in [Vector2i(1, 2), Vector2i(5, 2), Vector2i(7, 2), Vector2i(6, 3)]:
				world.add_plant("wallnut", tile)
	elif is_ice:
		target = Vector2i(0 if args.has("edge") else 6, 0)
		hit = [_zombie(world, Vector2i(6, 0)), _zombie(world, Vector2i(4, 1))]
		excluded = _zombie(world, Vector2i(6, 2))
		if args.has("crowd"):
			for tile: Vector2i in [Vector2i(7, 0), Vector2i(8, 0), Vector2i(7, 1), Vector2i(8, 1)]:
				world.add_plant("wallnut", tile)
			hit.append(_zombie(world, Vector2i(8, 1)))
	elif top_meteor:
		target = Vector2i(4, 0)
		hit = [_zombie(world, target), _zombie(world, Vector2i(5, 1))]
		excluded = _zombie(world, Vector2i(4, 2))
		winged = _zombie(world, Vector2i(5, 0), "winged")
	else:
		target = Vector2i(8, 4)
		hit = [_zombie(world, Vector2i(8, 4)), _zombie(world, Vector2i(7, 3))]
		excluded = _zombie(world, Vector2i(6, 3))
		winged = _zombie(world, Vector2i(7, 4), "winged")
	await create_timer(0.30).timeout
	if is_fire or is_ice:
		view._select("jalapeno")
		if view.hud.notice.text.is_empty(): return _fail("show the first-plant hint before planting")
		if args.has("look"): view.set_physics_process(false)
		var preview: Texture2D = view.preview.texture
		_click(view, world.lawn.cell_rect(target).get_center())
		if args.has("look"):
			var planted: MintPlant = world.plants[target]
			view.art.update_views(0.0)
			if not await _capture(folder, mode + "-portrait"): return _fail("pepper portrait screenshot")
			var actor: Sprite2D = view.art.peeks[planted.get_instance_id()].sprite
			var seed: Texture2D = view.cards.jalapeno.figure.texture
			if actor.texture != preview or (actor.texture != seed and actor.texture.atlas != seed): return _fail("pepper seed, ghost and battle share the same art")
			view.set_physics_process(true)
		if not before and not view.hud.notice.text.is_empty(): return _fail("clear the first-plant hint after success")
		while world.plants.has(target): await physics_frame
		if world.plants_planted != 1: return _fail("pepper must be planted via the real seed card")
		if is_fire:
			var damage := float(world.t.ZOMBIE_MAX_HEALTH * world.t.JALAPENO_DAMAGE_MULTIPLIER)
			if not hit.all(func(z: MintZombie) -> bool: return is_equal_approx(z.life, 10000.0 - (damage if not single or z.row == target.y else 0.0))) or excluded.life != 10000.0:
				return _fail("original direct damage and three rows only")
			if (single and not world.fire_lanes.is_empty()) or (not single and (world.fire_lanes.keys() != [1, 2, 3] or absf(float(world.fire_lanes[2]) - world.now - 10000.0) > 34.0)):
				return _fail("exact lingering rows and original ten second lifetime")
		else:
			if not hit.all(func(z: MintZombie) -> bool: return z.life == 10000.0 and absf(z.freeze_until - world.now - 3000.0) < 34.0) or excluded.freeze_until != 0.0:
				return _fail("top boundary clips frost to two rows, freeze without damage")
		if not before and (cues.size() != 1 or cues[0][0] != target or cues[0][1] != ([2] if single else ([1, 2, 3] if is_fire else [0, 1])) or cues[0][2] != is_ice):
			return _fail("render cue must carry the actual source and affected rows")
	else:
		if args.has("tools"):
			for index in 3:
				var icon := view.hud.bag_slots[index].emblem.texture as AtlasTexture
				if icon == null or icon.atlas.resource_path.get_file() != "field_tools_badges.png":
					return _fail("each item badge fits the small tactical slot")
			if not await _capture(folder, "meteor-tools"): return _fail("new item icons in the live inventory")
		view._select_item(0)
		_click(view, world.lawn.rect.end + Vector2(25, -35))
		if not run.active_items.has(meteor_key): return _fail("off-lawn click preserves the item")
		_click(view, world.lawn.cell_rect(target).get_center())
		var damage := float(run.catalog.value(run.catalog.items.melon_meteor, meteor_rank))
		if run.active_items.has(meteor_key) or not hit.all(func(z: MintZombie) -> bool: return z.life == 10000.0 - damage) or excluded.life != 10000.0 or winged.life != 10000.0:
			return _fail("original immediate meteor damage, corner coverage, and winged immunity")
		if not before and (cues.size() != 1 or cues[0][0] != target or cues[0][1] != world.lawn.clipped_area(target, Vector2i.ONE)):
			return _fail("effect centers on the actual selected cell and carries clipped damage area")
	if not await _capture(folder, mode + "-start"): return _fail("start screenshot")
	if mode == "meteor" and args.has("split"):
		await create_timer(0.137).timeout
		var payload: MintLanePayloads = view.art.get("lane_payloads")
		if payload.meteors.size() != 1 or payload.impact_layer.z_index >= 110 or not await _capture(folder, "meteor-contact"):
			return _fail("real contact under the Boss art layer")
		await create_timer(0.085).timeout
	else:
		await create_timer(0.22).timeout
	if not await _capture(folder, mode + "-peak"): return _fail("peak screenshot")
	await create_timer(0.38).timeout
	if not await _capture(folder, mode + "-tail"): return _fail("tail screenshot")
	if is_fire and not single:
		var expiry: float = world.fire_lanes[2]
		var restored: MintBattle = MintCheckpoint.restore(run.catalog, MintCheckpoint.pack(world)).battle
		if restored.fire_lanes != world.fire_lanes or hit[0].life >= 8800.0 or excluded.life != 10000.0:
			return _fail("afterheat ticks affect only listed rows and expiry survives save")
		var resumed = load("res://scenes/battle.tscn").instantiate()
		resumed.state = restored
		root.remove_child(view)
		view.queue_free()
		root.add_child(resumed)
		await process_frame
		await process_frame
		if not before and resumed.art.get("lane_payloads").fire_rows.keys() != [1, 2, 3]:
			return _fail("resumed scene shows live afterheat immediately")
		if not await _capture(folder, "fire-restored"): return _fail("restore screenshot")
		if args.has("cooling"):
			restored.now = expiry - 420.0
			await process_frame
			if not await _capture(folder, "fire-cooling"): return _fail("capture the live fading edge before expiry")
		restored.now = expiry - 80.0
		await create_timer(0.20).timeout
		if not restored.fire_lanes.is_empty() or (not before and not resumed.art.get("lane_payloads").fire_rows.is_empty()):
			return _fail("afterheat disappears at its original deadline")
		if not await _capture(folder, "fire-expired"): return _fail("expire screenshot")
	else:
		await create_timer(0.30).timeout
		if is_ice and not before and not view.art.lane_payloads.sweeps.is_empty():
			return _fail("ice sweep and terminal particles leave while the freeze is still active")
		if single and not view.art.lane_payloads.sweeps.is_empty():
			return _fail("plain fire fades without a persistent lane")
	print("PASS: %s coverage, original value and effect route" % mode)
	quit()

func _click(view, point: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = view.get_global_transform_with_canvas() * view.projection.point(point)
	view._unhandled_input(event)

func _zombie(world: MintBattle, cell: Vector2i, id := "buckethead") -> MintZombie:
	var z := world.add_boss(id, cell.y, false) if id == "winged" else world.add_zombie(cell.y, id, false)
	z.x = world.lawn.cell_rect(cell).get_center().x - z.width * 0.5
	z.life = 10000.0
	z.max_life = 10000.0
	return z

func _capture(folder: String, file: String) -> bool:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().save_png(folder.path_join(file + ".png")) == OK

func _fail(reason: String) -> void:
	printerr("FAIL: " + reason)
	quit(1)
