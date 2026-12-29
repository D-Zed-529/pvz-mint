extends SceneTree

var folder: String

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	folder = args[0]
	var before := args.has("before")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800, 480) if args.has("small") else Vector2i(1200, 720)
	var run := MintRun.new(MintCatalog.from_baseline(), 412)
	run.level = 8
	run.add_item("pumpkin", "gold")
	var world := MintBattle.new(run)
	world.waves.next_regular_ms = 60000.0
	world.next_sky = 60000.0
	var view = load("res://scenes/battle.tscn").instantiate()
	view.state = world
	root.add_child(view)
	var guard := world.add_plant("peashooter", Vector2i(3, 1))
	if not MintItems.activate_in_battle(world, "pumpkin|gold", guard.bounds.get_center()) or guard.shield_max != 1200.0:
		return _fail("existing gold shield")
	var runner := world.add_zombie(3, "exploder", false)
	runner.x = 646.0
	await create_timer(0.27).timeout
	var overlay: Sprite2D = view.art.peeks[guard.get_instance_id()].overlay
	var actor: Sprite2D = view.art.peeks[runner.get_instance_id()].sprite
	var intact := overlay.texture
	if not await _capture("runner-shell-intact"): return _fail("intact shell and walking pose")
	var seen := {}
	var contacts := {}
	var lean := Vector2.ZERO
	var end := world.now + 830.0
	while world.now < end:
		seen[actor.texture] = true
		lean.x = minf(lean.x, actor.rotation)
		lean.y = maxf(lean.y, actor.rotation)
		var runner_view: Dictionary = view.art.peeks[runner.get_instance_id()]
		contacts[roundi(runner_view.shadow.position.x - runner_view.node.position.x)] = true
		await process_frame
	if not before and seen.size() != 3: return _fail("all three anchored running poses")
	if args.has("swing") and (lean.x > -0.02 or lean.y < 0.02): return _fail("both shoulder swings")
	if args.has("soot") and contacts.size() < 2: return _fail("ground contact follows the loaded boot instead of sliding with the torso")
	var registry = load("res://scripts/ui/developer_entries.gd")
	var developer: Dictionary = registry.zombies(run).filter(func(z: Dictionary) -> bool: return z.id == "exploder")[0]
	if developer.name != "自爆僵尸" or developer.art not in seen.keys():
		return _fail("developer preview uses a real pose")
	var hp := guard.health
	guard.damage(480.0, world.now, run)
	await create_timer(0.18).timeout
	var chipped := overlay.texture
	if guard.shield != 720.0 or guard.health != hp or chipped == intact or not await _capture("shell-crack"):
		return _fail("existing mid-wear threshold and shield absorption")
	guard.damage(400.0, world.now, run)
	await create_timer(0.18).timeout
	if guard.shield != 320.0 or guard.health != hp or overlay.texture == chipped or not await _capture("shell-critical"):
		return _fail("existing critical threshold and shield absorption")
	var restored: MintBattle = MintCheckpoint.restore(run.catalog, MintCheckpoint.pack(world)).battle
	if restored.plants[guard.cell].shield != 320.0 or restored.plants[guard.cell].shield_max != 1200.0:
		return _fail("shield state keeps original save fields")
	guard.damage(360.0, world.now, run)
	await create_timer(0.32).timeout
	if guard.shield != 0.0 or guard.health != hp - 40.0 or overlay.visible:
		return _fail("shield break consumes only exact excess health")

	var barrier := world.add_plant("wallnut", Vector2i(3, 3))
	var neighbor := world.add_plant("wallnut", Vector2i(3, 4))
	var adjacent_hp := neighbor.health
	runner.x = barrier.bounds.end.x - 5.0
	await create_timer(0.18).timeout
	var fuse := runner.action_at
	var caught := world.add_zombie(3, "normal", false)
	caught.x = barrier.bounds.get_center().x - caught.width * 0.5
	if not is_zero_approx(actor.rotation): return _fail("steady stance at contact")
	if fuse < 0.0 or runner.action_col != barrier.cell.x or runner.life <= 0.0 or not await _capture("runner-fuse"):
		return _fail("contact lights the original fuse")
	while world.now - fuse < float(world.t.EXPLODER_FUSE_TIME) - 35.0: await physics_frame
	if runner.life <= 0.0 or barrier.health <= 0.0: return _fail("no damage before the existing deadline")
	while runner.life > 0.0: await physics_frame
	if barrier.health > 0.0 or neighbor.health != adjacent_hp or not await _capture("runner-blast"):
		return _fail("filmed blast destroys only the original tile")
	if args.has("soot"):
		if caught.lethal_source != "friendly_explosion" or runner.lethal_source != "runner_soot":
			return _fail("the detonator and the bystander have distinct exits")
		if not view.art.retired_enemies.any(func(v): return v.has("ash") and v.defeat_kind == "normal"):
			return _fail("burned bystander must not fall")
		var burst: Node2D = view.art.get_node_or_null("RunnerBurst")
		if burst == null or burst.get_node("Flash").texture.atlas.resource_path.get_file() != "runner_soot_pop.png":
			return _fail("the real detonation renders its own flash instead of cherry fruit")
		await create_timer(0.29).timeout
		if burst.get_node("Smoke").modulate.a < 0.5 or burst.get_node("Flash").modulate.a > 0.13 or not await _capture("runner-smoke"):
			return _fail("the short gold flash yields to the drifting smoke")
		await create_timer(0.34).timeout
		if is_instance_valid(burst) or not await _capture("runner-blast-cleared"):
			return _fail("the smoke dissolves and frees its node")
	print("PASS: walker phases, original blast and target, three shield states and checkpoint")
	quit()

func _capture(stem: String) -> bool:
	await RenderingServer.frame_post_draw
	var result := root.get_texture().get_image().save_png(folder.path_join(stem + ".png"))
	await process_frame
	return result == OK

func _fail(reason: String) -> void:
	printerr("FAIL: " + reason)
	quit(1)
