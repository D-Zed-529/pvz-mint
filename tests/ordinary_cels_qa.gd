extends "res://tests/scroll_trim_qa.gd"
## Enter a real disposable campaign and observe the visible sheet, not the
## old skeleton's virtual grip and canopy sockets. No gameplay timers are set.
const Ink := preload("res://scripts/ui/ordinary_cels.gd")
const ORDINARY := "res://assets/combat/ordinary_ink.png"

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty(): quit(2); return
	folder = args[0].replace("\\", "/").simplify_path()
	if not OS.get_user_data_dir().replace("\\", "/").simplify_path().begins_with(folder + "/"):
		printerr("Refusing a non-isolated profile")
		quit(2)
		return
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800, 480) if args.has("small") else Vector2i(1200, 720)
	if change_scene_to_file("res://scenes/title.tscn") != OK: quit(2); return
	await _frames(40)
	_click(current_scene.get_node("Stack/Continue"))
	await _frames(40)
	for button in ["Yard1", "NewCampaign", "Fill", "Start"]:
		if _find(button) == null:
			printerr("Missing control: ", button)
			quit(2)
			return
		_click(_find(button))
		await _frames(40)
	var campaign = current_scene
	_expect(campaign.mode == "game", "title / yard / seed tray / lawn")
	var game = campaign.battle_view
	var battle: MintBattle = campaign.battle
	battle.next_sky = 60000.0
	battle.waves.next_regular_ms = 60000.0
	for plant: Array in [["sunflower", 0, 0], ["peashooter", 2, 0], ["sunflower", 1, 1],
			["wallnut", 3, 1], ["sunflower", 0, 2], ["sunflower", 1, 2],
			["sunflower", 0, 3], ["peashooter", 1, 3], ["sunflower", 2, 4],
			["corn_thrower", 1, 4], ["potato_mine", 4, 4]]:
		battle.add_plant(plant[0], Vector2i(plant[1], plant[2]))
	var wall := battle.add_plant("wallnut", Vector2i(4, 3))
	var full := wall.health
	var walkers: Array[MintZombie] = []
	for row in 5:
		game.developer_spawn = "normal"
		var ground: Vector2 = game.projection.world_at(Vector2([624,531,779,576,639][row], 0))
		game._place_developer_group(ground.x, row)
		walkers.append(battle.zombies.back())
	walkers[3].x = wall.bounds.end.x + 16.0
	game._cancel()
	await _frames(3)
	var bodies := []
	for actor in walkers:
		var rig: MintWalkerVisual = game.art.peeks[actor.get_instance_id()].rig
		var ink := rig.street.ordinary
		if ink == null or not ink.is_visible_in_tree():
			printerr("Ordinary cel not visible")
			quit(3)
			return
		_expect(ink.texture.resource_path == ORDINARY and not rig.street.spine.is_visible_in_tree()
			and not rig.figure.visible, "one new complete body, not a second copy")
		bodies.append(ink)
	var icon := MintZombieVisuals.preview("normal", "zombie") as AtlasTexture
	_expect(icon != null and icon.atlas == Ink.ATLAS and icon == root.get_node("Library").zombie_art("zombie"), "matching catalog art")
	var hero := walkers[2]
	var walker: Ink = bodies[2]
	var span := hero.bounds(battle.lawn).size
	var step_scale := walker.scale
	var steps := {}
	var meals := {}
	var t0 := battle.now
	var shown := {}
	while battle.now - t0 < 3400:
		var i := walker.index
		var food: Ink = bodies[3]
		if i < Ink.WALK_COUNT:
			steps[i] = walker.region_rect
		if walkers[3].attacking and food.feeding_frame >= 0:
			meals[food.jaw_cel] = food.upper.region_rect
			_expect(food.upper.texture == Ink.FEED_ATLAS,
				"ordinary mouth changes the visible art")
		if walker.scale != step_scale or walker.scale.x != walker.scale.y or hero.bounds(battle.lawn).size != span:
			_expect(false, "no body stretch or hitbox change")
			break
		if not shown.has(i) and i < Ink.WALK_COUNT:
			shown[i] = true
			if i in [0,2,4,6,8,10,12,14] or args.has("all"):
				await _shot("walk-%02d" % i)
				print("SHOT ", i, " ALL ", bodies.map(func(c): return c.index), " AT ", battle.now)
		if food.jaw_cel == 2 and not shown.has(Ink.EAT + 6):
			shown[Ink.EAT + 6] = true
			await _shot("bite")
		await process_frame
	_expect(steps.size() == Ink.WALK_COUNT, "all distinct walk regions were active")
	_expect(meals.size() == 3 and shown.has(Ink.EAT + 6), "open, narrow and closed are real mouth cels")
	_expect(wall.health < full and walkers[3].attacking, "ordinary zombie bite damage")
	var tick := battle.now
	var at := hero.x
	var pose := walker.index
	game.paused = true
	await _frames(8)
	_expect(battle.now == tick and hero.x == at and walker.index == pose, "pause stops walking")
	game.paused = false
	hero.freeze_until = battle.now + 560.0
	await _frames(9)
	_expect(hero.x == at and walker.index == pose, "freeze holds this cel")
	await _shot("freeze")
	await _frames(38)
	_expect(hero.x < at, "walk after thaw")
	battle.hit(hero, hero.life, "thorn")
	await _frames(2)
	var deaths := {}
	for j in 26:
		if is_instance_valid(walker) and walker.index >= Ink.FALL and walker.index < Ink.FALL + 8:
			deaths[walker.index] = true
			if walker.index == Ink.FALL + 7 and not shown.has(Ink.FALL + 7):
				shown[Ink.FALL + 7] = true
				await _shot("fall")
		await process_frame
	_expect(deaths.size() == 8, "fall stays on new atlas through all eight poses")
	await _frames(10)
	_expect(not is_instance_valid(walker), "cleanup after fall")
	print("WALK ", steps.keys(), " EAT ", meals.keys(), " FALL ", deaths.keys(), " ERRORS ", errors)
	if errors == 0: print("PASS: title to live lawn, stride, bite, freeze, pause, defeat")
	quit(int(errors > 0))
