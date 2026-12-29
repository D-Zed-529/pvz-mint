extends SceneTree

var folder: String

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	folder = args[0]
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800, 480) if args.has("small") else Vector2i(1200, 720)
	var run := MintRun.new(MintCatalog.from_baseline(), 69)
	run.coins = 982
	if args.has("inflate"): run.passives = {"sun_inflation": "blue"}
	var world := MintBattle.new(run)
	world.next_sky = 50000.0
	world.waves.next_regular_ms = 50000.0
	world.sun = 975
	world.add_plant("sunflower", Vector2i(1, 3))
	world.add_plant("wallnut", Vector2i(7, 0))
	for id: String in ["peashooter", "cherry_bomb", "wallnut"]:
		world.cooldowns[id] = world.card_cooldown(id)
	var scene = load("res://scenes/battle.tscn").instantiate()
	scene.state = world
	root.add_child(scene)
	var hud = scene.hud
	var point := world.lawn.cell_rect(Vector2i(1, 3)).get_center()
	var first := world.spawn_sun(point, point.y)
	var second := world.spawn_sun(point + Vector2(10, 0), point.y)
	var gain := first.value + second.value
	await process_frame
	await process_frame
	var enemy := world.add_zombie(2, "buckethead", false)
	enemy.x = 632
	world.hit(enemy, enemy.life + 1.0, "pea")
	await create_timer(0.17).timeout
	if not await _capture("readout"): return _fail("opening counter")
	world.advance(0, point)
	await create_timer(0.055).timeout
	if first.state != "collecting" or hud.sun_delta_fx.get_child_count() > 0 or world.sun != 975 or not await _capture("in-flight"):
		return _fail("hover starts the flight before any credit")
	var flight: Node2D = scene.art.peeks[first.get_instance_id()].node
	var frozen := flight.position
	scene.paused = true
	await create_timer(0.15).timeout
	if flight.position != frozen or hud.sun_delta_fx.get_child_count() > 0: return _fail("flight pauses without a receipt")
	scene.paused = false
	for i in 35:
		await process_frame
		if world.suns.is_empty() and hud.wallet.delta_fx.get_child_count() > 0: break
	if world.sun != 975 + gain or world.collected_sun != gain or _amounts(hud.sun_delta_fx) != [first.value, second.value]:
		return _fail("adjacent pickups accumulate exactly once")
	if hud.sun_delta_fx.get_child_count() != 2 or hud.wallet.delta_fx.get_child_count() != 1 or hud.sun_delta_fx.get_child(0).get_global_rect().intersects(hud.wallet.delta_fx.get_child(0).get_global_rect()):
		return _fail("two simultaneous receipts stay independent")
	if not await _capture("credited"): return _fail("arrival")
	await create_timer(0.31).timeout
	if not await _capture("settle"): return _fail("stable balance")
	await create_timer(0.57).timeout
	if hud.sun_delta_fx.get_child_count() > 0 or hud.wallet.delta_fx.get_child_count() > 0 or hud.sun.text != str(world.sun) or hud.wallet.total.text != str(run.coins):
		return _fail("both tabs clear and totals settle")
	if not await _capture("clear"): return _fail("cleared tabs")
	print("PASS: pointer pickup, original values, pause, simultaneous sun and coin receipts, final balance")
	await preload("res://tests/scene_cleanup.gd").finish(self, scene)
	quit()

func _amounts(layer: Control) -> Array[int]:
	var result: Array[int] = []
	for label in layer.get_children(): result.append(int(label.get_meta("amount")))
	return result

func _capture(stem: String) -> bool:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().save_png(folder.path_join(stem + ".png")) == OK

func _fail(reason: String) -> void:
	printerr("FAIL: " + reason)
	quit(1)
