extends SceneTree

func _initialize() -> void:
	call_deferred("_film")

func _film() -> void:
	var args := OS.get_cmdline_user_args()
	var folder := args[0]
	var mode := args[1]
	var before := args.has("before")
	var reverse := mode == "eaten" and args.has("reverse")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800, 480) if (mode == "dug" and not args.has("wide")) or reverse or args.has("small") else Vector2i(1200, 720)
	var run := MintRun.new(MintCatalog.from_baseline(), 55)
	if mode == "dug": run.passives = {"stingy_shovel": "white"}
	var world := MintBattle.new(run)
	world.sun = 250
	world.waves.next_regular_ms = 60000.0
	world.next_sky = 60000.0
	var view = load("res://scenes/battle.tscn").instantiate()
	view.state = world
	root.add_child(view)
	if mode == "volley":
		await _volley(folder, world, view)
		return
	var cues := []
	if not before:
		world.connect("plant_placed", func(plant: MintPlant) -> void: cues.append(["placed", plant.cell]))
		world.connect("plant_dug", func(plant: MintPlant) -> void: cues.append(["dug", plant.cell]))
		world.connect("plant_eaten", func(plant: MintPlant, eater: MintZombie) -> void: cues.append(["eaten", plant.cell, -eater.direction()]))
	var cell := Vector2i(8, 0) if mode == "planting" else Vector2i(3, 2)
	var center := world.lawn.cell_rect(cell).get_center()
	var first: MintPlant
	if mode != "planting": first = world.add_plant("peashooter", cell)
	if mode == "dug":
		run.add_item("pumpkin", "white")
		if not MintItems.activate_in_battle(world, "pumpkin|white", center): return _fail("fit the real pumpkin before digging")
	await create_timer(0.26).timeout
	if mode == "planting":
		view._select("sunflower")
		_click(view, world.lawn.rect.end + Vector2(35, -27))
		if not world.plants.is_empty() or not cues.is_empty(): return _fail("off board plant is rejected without any effect")
		_click(view, center)
		if not world.plants.has(cell) or world.sun != 200 or world.plants_planted != 1 or world.remaining_cooldown("sunflower") <= 0.0:
			return _fail("placement charges the card and takes effect on the click")
		if not before and cues != [["placed", cell]]: return _fail("one seed placement event")
		await create_timer(0.13).timeout
		if not await _capture(folder, "planting-contact"): return _fail("edge placement screenshot")
		view._select("peashooter")
		_click(view, center)
		if world.plants_planted != 1 or (not before and cues.size() != 1): return _fail("occupied tile rejects another plant")
		run.add_item("garlic", "white")
		var garlic := Vector2i(5, 2)
		if not MintItems.activate_in_battle(world, "garlic|white", world.lawn.cell_rect(garlic).get_center()) or world.plants_planted != 1:
			return _fail("active items keep their old planting counter")
		if not before and cues.back() != ["placed", garlic]: return _fail("field item shares grounded feedback")
		await create_timer(0.16).timeout
		if not await _capture(folder, "planting-item"): return _fail("active-item planting screenshot")
		if args.has("soil"):
			var small_plot := Vector2i(8, 4)
			run.add_item("spikeweed", "white")
			if not MintItems.activate_in_battle(world, "spikeweed|white", world.lawn.cell_rect(small_plot).get_center()) or world.plants_planted != 1:
				return _fail("spikeweed consumes its item without adding to the seed count")
			var effect: Dictionary = view.art.plant_lifecycle.active[small_plot]
			if effect.kind != "placed" or not effect.compact or effect.plot != view.projection.area(world.lawn.cell_rect(small_plot)):
				return _fail("a small soil burst is anchored to the actual edge tile")
			await create_timer(0.14).timeout
			if not await _capture(folder, "planting-spikeweed"): return _fail("spikeweed in the corner during simultaneous nearby planting feedback")
	elif mode == "dug":
		view.hud.shovel.set_pressed_no_signal(true)
		view._toggle_shovel()
		if args.has("tool") and (not view.digging or not await _capture(folder, "dug-tool")):
			return _fail("armed toolbar and shovel artwork")
		_click(view, center)
		if world.plants.has(cell) or world.sun != 250 or world.suns.size() != 2 or view.digging:
			return _fail("immediate shovel removal, original Sun drops and tool reset")
		var refund := 0
		for drop: MintSun in world.suns: refund += drop.value
		if refund != 40 or (not before and cues != [["dug", cell]]): return _fail("exact 40 sun and one dig cue")
		await create_timer(0.14).timeout
		if not await _capture(folder, "dug-lift"): return _fail("lift screenshot")
		await create_timer(0.23).timeout
		if not await _capture(folder, "dug-hole"): return _fail("hole screenshot")
		view._select("sunflower")
		_click(view, center)
		if not world.plants.has(cell) or world.plants[cell] == first: return _fail("replant during cosmetic hole")
		await create_timer(0.15).timeout
		if not before and view.art.plant_lifecycle.active[cell].kind != "placed": return _fail("replant clears the old dirt mark")
		if not await _capture(folder, "dug-replant"): return _fail("replant screenshot")
		world.run.passives.shovel_knight = "white"
		var z := _touch(world, first)
		var hp := z.life
		var prior := cues.size()
		if not world.shovel(z.bounds(world.lawn).get_center()) or z.life != hp - 100.0 or world.shovel_until != world.now + 15000.0:
			return _fail("shovel knight keeps its separate enemy hit and cooldown")
		if cues.size() != prior or not world.plants.has(cell): return _fail("enemy hit must not show uprooting")
	else:
		first.mint_until = world.now + 240.0
		var z := _touch(world, first)
		if reverse:
			z = world.add_zombie(cell.y, "worker_normal", false)
			z.mining = "surface"
			z.x = first.bounds.position.x - z.width + 8.0
			z.speed = 0.0
		z.bite = first.max_health + 15.0
		z.bite_interval = 260.0
		z.last_bite = world.now - z.bite_interval
		await create_timer(0.13).timeout
		if first.health != first.max_health or not cues.is_empty() or not await _capture(folder, "bite-protected"):
			return _fail("mint prevents defeat and its visual cue")
		while world.plants.has(cell): await physics_frame
		if world.suns.size() != 0 or world.sun != 250 or (not before and cues != [["eaten", cell, -1 if reverse else 1]]):
			return _fail("bite removes once toward the actual biter without a refund")
		await create_timer(0.09).timeout
		if not await _capture(folder, "bite-pull"): return _fail("bite pull screenshot")
		if not before and view.art.peeks[z.get_instance_id()].rig.pose_index != 3:
			return _fail("last bite stays visible after removal releases the attacker")
		if args.has("settle"):
			await create_timer(0.125).timeout
			var endings: Array = view.art.retired_plants
			if endings.size() != 1 or endings[0].node.modulate.a < 0.35:
				return _fail("the collapsed body stays visible before the leaf fade")
			# pea_stem.gdshaderinc bends the crown at y=.40 while pinning the root at .88.
			var stem: Sprite2D = endings[0].sprite
			var bend: Vector4 = stem.material.get_shader_parameter("bend")
			var size := stem.get_rect().size * stem.scale
			var lean := atan2(bend.w * size.x, (0.48 - bend.z) * size.y)
			if lean * (-1.0 if reverse else 1.0) < 0.30 or bend.z < 0.12:
				return _fail("the rooted stem must droop toward the actual biter: " + str(bend))
			if not await _capture(folder, "bite-settle"): return _fail("settled stem before fading")
			await create_timer(0.10).timeout
		else:
			await create_timer(0.21).timeout
		if not await _capture(folder, "bite-remains"): return _fail("ragged leaf screenshot")
	await create_timer(0.36).timeout
	if not before and (not view.art.plant_lifecycle.active.is_empty() or not view.art.retired_plants.is_empty()):
		return _fail("transient effects clean up")
	print("PASS: %s original gameplay and distinct feedback" % mode)
	quit()

func _volley(folder: String, world: MintBattle, view) -> void:
	var mouth := world.add_plant("chomper", Vector2i(3, 1))
	var star := world.add_plant("starfruit", Vector2i(3, 2))
	var corn := world.add_plant("corn_thrower", Vector2i(3, 3))
	await create_timer(0.42).timeout
	if not await _capture(folder, "idle"): return _fail("three idle poses")
	var prey := world.add_zombie(1, "normal", false)
	prey.x = mouth.bounds.get_center().x + 49.0
	for p in [star, corn]:
		var far := world.add_zombie(p.cell.y, "buckethead", false)
		far.x = p.bounds.end.x + 280.0
		p.last_shot = -5000.0
	await process_frame
	await RenderingServer.frame_post_draw
	var kernels := 0
	for shot in world.projectiles:
		if shot.type != "corn": continue
		kernels += 1
		var cup: Sprite2D = view.art.peeks[corn.get_instance_id()].sprite
		var lip := cup.to_global(cup.texture.get_size() * Vector2(-0.31, -0.36))
		if lip.distance_to(view.art.peeks[shot.get_instance_id()].node.global_position) > 21.0:
			return _fail("initial kernel should separate from the cup")
	if kernels != 1 or view.art.plant_launch.star_tips.size() != 5:
		return _fail("one kernel and five directional star tips")
	await create_timer(0.085).timeout
	if mouth.art != "chomper_full" or star.last_shot <= 0 or corn.last_shot <= 0:
		return _fail("real swallow and releases")
	if not await _capture(folder, "volley"): return _fail("swallow and releases")
	await create_timer(0.88).timeout
	if not view.art.plant_launch.star_tips.is_empty(): return _fail("star tips clear after release")
	for p in [mouth, star, corn]:
		var eater := _touch(world, p)
		eater.bite = p.max_health + 1
		eater.last_bite = world.now - eater.bite_interval
	await create_timer(0.16).timeout
	if not world.plants.is_empty() or view.art.retired_plants.size() != 3 or not await _capture(folder, "fall"):
		return _fail("three distinct plant exits")
	await create_timer(0.65).timeout
	if not view.art.retired_plants.is_empty(): return _fail("plant exit cleanup")
	print("PASS: mouth, star and corn idle, attack, eaten and clear")
	quit()

func _touch(world: MintBattle, plant: MintPlant) -> MintZombie:
	var z := world.add_zombie(plant.cell.y, "buckethead", false)
	z.x = plant.bounds.end.x - 7.0
	z.speed = 0.0
	return z

func _click(view, point: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = view.get_global_transform_with_canvas() * view.projection.point(point)
	view._unhandled_input(event)

func _capture(folder: String, file: String) -> bool:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().save_png(folder.path_join(file + ".png")) == OK

func _fail(reason: String) -> void:
	printerr("FAIL: " + reason)
	quit(1)
