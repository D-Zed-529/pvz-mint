extends SceneTree

func _initialize() -> void:
	call_deferred("_film")

func _film() -> void:
	var args := OS.get_cmdline_user_args()
	var folder := args[0]
	var before := args.has("before")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1200, 720)
	var run := MintRun.new(MintCatalog.from_baseline(), 49)
	var battle := MintBattle.new(run)
	battle.waves.next_regular_ms = 30000.0
	battle.next_sky = 30000.0
	var view = load("res://scenes/battle.tscn").instantiate()
	view.state = battle
	root.add_child(view)
	var wall := battle.add_plant("wallnut", Vector2i(4, 2))
	var athlete := battle.add_zombie(2, "football", false)
	athlete.x = 723.0
	var peak := athlete.max_life
	var pace := athlete.speed
	var bite := athlete.bite
	var period := athlete.bite_interval
	var body_bounds := athlete.bounds(battle.lawn).size
	await process_frame
	await process_frame
	var visuals: Dictionary = view.art.peeks[athlete.get_instance_id()]
	var sprite: Sprite2D = visuals.sprite
	var running := {}
	while battle.now < 740.0:
		if sprite.texture not in running:
			running[sprite.texture] = true
			if args.has("stride") and not await _capture(folder, "football-step-%d" % running.size()):
				return _fail("record each charge silhouette")
		await physics_frame
	if (not before and running.size() < (4 if args.has("stride") else 3)) or not await _capture(folder, "football-run"):
		return _fail("the elite uses its passing and follow-through poses")
	if not battle.hit(athlete, peak * 0.49, "pea") or athlete.portrait() != "football":
		return _fail("the costume must remain intact above half life")
	await create_timer(0.14).timeout
	if not battle.hit(athlete, peak * 0.01, "pea") or athlete.portrait() != "football_damaged":
		return _fail("existing half-life damage threshold changed")
	await process_frame
	if not await _capture(folder, "football-crack"): return _fail("save the damage transition")
	var fragment: Sprite2D = visuals.get("helmet_chip")
	if not before and not is_instance_valid(fragment): return _fail("a worn helmet should shed a small chip")
	var chip: Dictionary
	if args.has("chip"):
		if view.art.football_chips.size() != 1: return _fail("one helmet fracture")
		chip = view.art.football_chips.front()
		if fragment != chip.chip or fragment.position.distance_to(chip.from) > 18.0:
			return _fail("chip visibly leaves the painted fracture")
	if not battle.hit(athlete, 1.0, "pea"): return _fail("damage still reaches the same enemy")
	await create_timer(0.14).timeout
	if not before and visuals.get("helmet_chip") != fragment: return _fail("the helmet sheds the chip only once")
	if not chip.is_empty():
		while battle.now < float(chip.started) + 340.0: await physics_frame
		if not await _capture(folder, "football-chip-contact"): return _fail("inspect chip contact")
		var contact: Sprite2D = chip.shadow
		if not contact.visible or absf(contact.position.y - float(chip.ground)) > 2.0 or contact.modulate.a < 0.55:
			return _fail("landing chip has a defined contact shadow")
		while battle.now < float(chip.started) + 424.0: await physics_frame
		if not await _capture(folder, "football-chip-bounce"): return _fail("inspect chip rebound")
		var still := fragment.position
		view.paused = true
		await create_timer(0.13).timeout
		if fragment.position != still or view.art.football_chips.size() != 1: return _fail("active chip pauses with battle")
		view.paused = false
		while battle.now < float(chip.started) + 890.0: await physics_frame
		await process_frame
		await process_frame
		if is_instance_valid(fragment) or is_instance_valid(contact): return _fail("loose chip and shadow leave together")
	if athlete.speed != pace or athlete.bite != bite or athlete.bite_interval != period or athlete.bounds(battle.lawn).size != body_bounds:
		return _fail("breaking the shell is visual and does not change the model")
	var copy: MintBattle = MintCheckpoint.restore(run.catalog, MintCheckpoint.pack(battle)).battle
	if not copy.zombies.any(func(z: MintZombie) -> bool: return z.id == athlete.id and z.x == athlete.x and z.life == athlete.life and z.portrait() == athlete.portrait()):
		return _fail("the same damage look follows existing save data")
	var initial_health := wall.health
	var chewing := {}
	var captured_bite := false
	var captured_ready := false
	var ready: Vector2
	athlete.x = wall.bounds.end.x + 10.0
	# Observe one entire chew cycle, even if the prop check waited past its first bite slot.
	athlete.last_bite = battle.now
	var stop := athlete.last_bite + period + 380.0
	while battle.now < stop:
		if athlete.attacking and visuals.has("meal"): chewing[roundi(visuals.meal.carry * 10)] = true
		var until_bite := athlete.last_bite + period - battle.now
		if args.has("stride") and not captured_ready and athlete.attacking and until_bite > 0.0 and until_bite < 355.0:
			captured_ready = await _capture(folder, "football-ready")
			if not captured_ready: return _fail("record anticipation behind the wall")
			ready = visuals.meal.wrist
		if not captured_bite and wall.health < initial_health:
			captured_bite = await _capture(folder, "football-bite")
			if not captured_bite: return _fail("save the damaged bite")
			if args.has("stride") and not before:
				if visuals.meal.wrist.distance_to(visuals.meal.lips) > 50 or visuals.meal.wrist == ready or sprite.texture.atlas != MintZombieVisuals.FIELD_MEAL or wall.health != initial_health - bite:
					return _fail("gloves travel from the brace to the lips at the original hit")
		await physics_frame
	if not captured_bite or not athlete.attacking or (not before and (chewing.size() < 6 or not chewing.has(0) or not chewing.has(10))):
		return _fail("the original bite needs intermediate arm movement from brace to contact")
	if args.has("stride") and not captured_ready: return _fail("anticipation must be visible before actual damage")
	if not before:
		if not await _capture(folder, "football-brace"): return _fail("save the grounded brace")
		var view_copy = load("res://scenes/battle.tscn").instantiate()
		view_copy.state = copy
		root.add_child(view_copy)
		var loaded: MintZombie = copy.zombies.front()
		await process_frame
		await process_frame
		var loaded_peek: Dictionary = view_copy.art.peeks[loaded.get_instance_id()]
		if loaded_peek.has("helmet_chip"):
			return _fail("a saved worn helmet must not shed another chip at load")
		view_copy.queue_free()
		var top := battle.add_zombie(0, "football", false)
		top.x = 409.0
		await create_timer(0.16).timeout
		var top_peek: Dictionary = view.art.peeks[top.get_instance_id()]
		var figure: Sprite2D = top_peek.sprite
		var roof: float = top_peek.node.position.y + figure.position.y - figure.texture.get_height() * figure.scale.y * 0.5
		if roof < 79.0 or not await _capture(folder, "football-top"):
			return _fail("first lane must stay clear of the HUD")
		var actor: Node2D = visuals.node
		battle.hit(athlete, peak * 2.0, "pea")
		await create_timer(0.55).timeout
		if athlete in battle.zombies or is_instance_valid(actor): return _fail("dead elite uses the existing cleanup path")
	print("PASS: elite charge, half-life costume, hit, bite cadence, checkpoint and cleanup")
	quit()

func _capture(folder: String, name: String) -> bool:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().save_png(folder.path_join(name + ".png")) == OK

func _fail(reason: String) -> void:
	printerr("FAIL: " + reason)
	quit(1)
