extends SceneTree

func _initialize() -> void:
	call_deferred("_film")

func _film() -> void:
	var args := OS.get_cmdline_user_args()
	var folder := args[0]
	var before := args.size() > 1 and args[1] == "before"
	var inbetweens := args.has("inbetweens")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800, 480) if args.has("small") else Vector2i(1200, 720)
	var run := MintRun.new(MintCatalog.from_baseline(), 42)
	var battle := MintBattle.new(run)
	battle.waves.next_regular_ms = 30000
	battle.next_sky = 30000
	var view = load("res://scenes/battle.tscn").instantiate()
	view.state = battle
	root.add_child(view)
	view.set_physics_process(false)
	var row := 0 if args.has("small") else 2
	var wall := battle.add_plant("wallnut", Vector2i(5, row))
	var next_wall := battle.add_plant("wallnut", Vector2i(2, row))
	var vaulter := battle.add_zombie(row, "pole_vault", false)
	var original_health := wall.health
	vaulter.x = wall.bounds.end.x + 54.0
	await _ticks(battle, 6)
	var visual: Dictionary = view.art.peeks[vaulter.get_instance_id()]
	var runner: Sprite2D = visual.sprite
	var headroom := [INF, INF, INF]
	var probe := func() -> void:
		if vaulter.action_at < 0.0: return
		# Crown landmarks from each real crop, transformed after shaft rotation.
		# Checking the midair bounds alone misses the raised-knee cel under the tray.
		var steps := [0.12, 0.22, 0.45]
		var crowns := [Vector2(220,22), Vector2(435,7), Vector2(211,19)]
		for i in 3:
			if runner.texture == MintVaulterArt.vault(steps[i]).texture:
				var point: Vector2 = crowns[i] - runner.texture.get_size() * 0.5
				headroom[i] = minf(headroom[i], runner.to_global(point).y)
	RenderingServer.frame_post_draw.connect(probe)
	var running_frame := runner.texture
	if not await _capture(folder, "vaulter-run"): return _fail("save held-pole frame")
	while vaulter.action_at < 0.0 and not vaulter.upgraded and battle.now < 3000.0: await _ticks(battle)
	if vaulter.action_at < 0.0: return _fail("the first wall must trigger a vault")
	var began := vaulter.action_at
	var length: float = battle.t.POLE_VAULT_JUMP_TIME
	while battle.now < began + length * 0.12: await _ticks(battle)
	if not await _capture(folder, "vaulter-plant"): return _fail("save planted pole frame")
	var takeoff_frame := runner.texture
	var planted_tip := runner.to_global(Vector2(21,541) - runner.texture.get_size()*0.5)
	while battle.now < began + length * 0.20: await _ticks(battle)
	if not await _capture(folder, "vaulter-rise"): return _fail("save rising frame")
	var rise_frame := runner.texture
	var rise_tip := runner.to_global(Vector2(22,782) - runner.texture.get_size()*0.5)
	if planted_tip.distance_to(rise_tip) > 1.5 or absf(rise_tip.y - visual.node.global_position.y) > 6.0:
		return _fail("takeoff anchor drift %s to %s" % [planted_tip,rise_tip])
	while battle.now < began + length * 0.45: await _ticks(battle)
	if not await _capture(folder, "vaulter-midair"): return _fail("save airborne frame")
	var midair_frame := runner.texture
	var resumed: MintBattle = MintCheckpoint.restore(run.catalog, MintCheckpoint.pack(battle)).battle
	if not resumed.zombies.any(func(z: MintZombie) -> bool:
			return z.id == vaulter.id and z.x == vaulter.x and z.action_at == began and z.jump_target == vaulter.jump_target and not z.upgraded):
		return _fail("checkpoint preserves active vault progress")
	while battle.now < began + length * 0.67: await _ticks(battle)
	if not await _capture(folder, "vaulter-turn"): return _fail("save first free-arm frame")
	RenderingServer.frame_post_draw.disconnect(probe)
	print("MOTION three vault crown y ",headroom)
	if not before and row == 0 and (not is_finite(headroom.max()) or headroom.min() < 0.0):
		return _fail("crown leaves viewport during a planted cel")
	var turn_frame := runner.texture
	while battle.now < began + length * 0.83: await _ticks(battle)
	if not await _capture(folder, "vaulter-release"): return _fail("save release frame")
	if not before:
		var distinct := {}
		for frame in [running_frame, takeoff_frame, midair_frame, runner.texture]: distinct[frame] = true
		if distinct.size() != 4 or not is_instance_valid(visual.get("released_pole")):
			return _fail("run, plant, airborne and release each use a separate pose, with a falling pole")
		if inbetweens:
			for frame in [rise_frame, turn_frame]:
				if frame in distinct or not frame is AtlasTexture or frame.atlas.resource_path.get_file() != "vaulter_vault_transitions.png":
					return _fail("transition drawings appear in the authentic vault path")
				distinct[frame] = true
	if args.has("ground"):
		var drop: Dictionary = view.art.pole_drops[0]
		var pole: Sprite2D = drop.sprite
		var shadow: Sprite2D = drop.shadow
		while battle.now < float(drop.started) + 320.0: await _ticks(battle)
		if not await _capture(folder, "pole-touch"): return _fail("pole tip contact")
		var ground := float(drop.ground_y)
		var span := float(drop.half_length)
		var contact_tip := pole.position.y + absf(sin(pole.rotation - 0.82)) * span
		if not shadow.visible or absf(shadow.position.y - ground) > 3.0 or ground - contact_tip > 14.0:
			return _fail("shadow and pole tip make contact on the same ground")
		while battle.now < float(drop.started) + 405.0: await _ticks(battle)
		if not await _capture(folder, "pole-bounce"): return _fail("save the rebound")
		var bounce_tip := pole.position.y + absf(sin(pole.rotation - 0.82)) * span
		if bounce_tip >= contact_tip - 4.0:
			return _fail("the pole tip rebounds from %s to %s before settling at %s" % [contact_tip, bounce_tip, ground])
		var held := pole.position
		view.paused = true
		view.set_physics_process(true)
		await create_timer(0.16).timeout
		if pole.position != held: return _fail("pole motion follows the paused battle clock")
		view.set_physics_process(false)
		view.paused = false
		while battle.now < float(drop.started) + 585.0: await _ticks(battle)
		if not await _capture(folder, "pole-flat") or not is_equal_approx(pole.rotation, 0.82):
			return _fail("pole settles level before fading")
		while battle.now < float(drop.started) + 930.0: await _ticks(battle)
		await RenderingServer.frame_post_draw
		await process_frame
		if is_instance_valid(pole) or is_instance_valid(shadow): return _fail("pole and its shadow retire together")
	while battle.now < began + length + 210.0: await _ticks(battle)
	if not vaulter.upgraded or vaulter.x + vaulter.width >= wall.bounds.position.x or wall.health != original_health:
		return _fail("first vault still clears its wall without damaging it")
	if not await _capture(folder, "vaulter-land"): return _fail("save landing frame")
	vaulter.x = next_wall.bounds.end.x - 5.0
	if args.has("contact"):
		while next_wall.health == original_health and battle.now < 3500.0: await _ticks(battle)
		await _ticks(battle, 1)
		if runner.texture != MintVaulterArt.contact(true).texture or not await _capture(folder, "vaulter-contact"):
			return _fail("the first bite uses the crouched contact pose")
		await _ticks(battle, 9)
	else:
		await _ticks(battle, 15)
	if vaulter.action_at >= 0.0 or next_wall.health == original_health or not vaulter.attacking:
		return _fail("the runner eats the second wall instead of vaulting again")
	if not await _capture(folder, "vaulter-bite"): return _fail("save bite frame")
	if args.has("contact"):
		var planted := runner.position
		while battle.now - vaulter.last_bite < vaulter.bite_interval * 0.56: await _ticks(battle)
		if runner.position != planted or visual.meal.reach < 0.9 or visual.meal.wrist.distance_to(visual.meal.lips) < 120:
			return _fail("feet planted between bites")
		var last := vaulter.last_bite
		var hp := next_wall.health
		while battle.now < last + vaulter.bite_interval + 40.0: await _ticks(battle)
		if runner.texture != MintVaulterArt.contact(true).texture or next_wall.health != hp - vaulter.bite or visual.meal.wrist.distance_to(visual.meal.lips) > 50:
			return _fail("next bite matches damage and interval")
		if not await _capture(folder, "vaulter-second"): return _fail("second contact")
	if args.has("exit"):
		battle.hit(vaulter, 1.0, "pea")
		await _ticks(battle, 2)
		if vaulter.hit_until <= battle.now or not await _capture(folder, "hit"): return _fail("visible hit after vault")
		battle.hit(vaulter, vaulter.life + 1.0, "pea")
		await _ticks(battle, 6)
		if view.art.retired_enemies.is_empty() or not await _capture(folder, "fall"): return _fail("defeat after vault")
		await _ticks(battle, 29)
		if not view.art.retired_enemies.is_empty(): return _fail("retired runner cleanup")
	if not before:
		var top_wall := battle.add_plant("wallnut", Vector2i(7, 0))
		var top := battle.add_zombie(0, "pole_vault", false)
		top.x = top_wall.bounds.end.x + 12.0
		var top_limit := battle.now + 1000.0
		while top.action_at < 0.0 and battle.now < top_limit: await _ticks(battle)
		if top.action_at < 0.0: return _fail("top-row wall triggers its vault")
		while battle.now < top.action_at + length * 0.44: await _ticks(battle)
		await process_frame
		var highest: Dictionary = view.art.peeks[top.get_instance_id()]
		var body: Sprite2D = highest.sprite
		var roof: float = highest.node.position.y + body.position.y - body.texture.get_height() * body.scale.y * 0.5
		# Hold the former fit limit relative to the newly unified standing size.
		var ruler = load("res://scripts/ui/zombie_proportions.gd")
		var size_floor: float = 0.15 * ruler.VAULT_INK_RATIO
		if roof < 79.0 or body.scale.y < size_floor or not await _capture(folder, "vaulter-top-lane"):
			return _fail("top-lane vault crown y %.1f and scale %.3f (minimum %.3f)" % [roof, body.scale.y, size_floor])
	print("PASS: original one-time vault, midair checkpoint, landing and second-wall bite")
	await preload("res://tests/scene_cleanup.gd").finish(self, view)
	quit()

func _ticks(battle: MintBattle, count := 1) -> void:
	for tick in count:
		await process_frame
		battle.advance(1.0 / 30.0)

func _capture(folder: String, label: String) -> bool:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().save_png(folder.path_join(label + ".png")) == OK

func _fail(reason: String) -> void:
	printerr("FAIL: " + reason)
	quit(1)
