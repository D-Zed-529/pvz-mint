extends "res://tests/scroll_trim_qa.gd"
## Actual title / yard / loadout entry. Run --fixed-fps 60; pass "all" to inspect
## both sizes sequentially without closing the player. Never writes to live APPDATA.
const STOCK := [["garlic","white",1], ["first_aid","blue",9], ["mint","purple",10],
	["copy_glove","gold",99], ["mint","gold",100], ["time_hourglass","gold",888]]

var capture_prefix := ""

func _frame_shot(stem: String) -> void:
	await _shot(capture_prefix + stem)

func _settle() -> void:
	await create_timer(0.55).timeout
	await _frames(2)

func _fit(copy: Label, lane: Rect2) -> void:
	var face := copy.get_theme_font("font")
	var width := face.get_string_size(copy.text, HORIZONTAL_ALIGNMENT_LEFT, -1, copy.get_theme_font_size("font_size")).x
	var ink := width + 2 * copy.get_theme_constant("outline_size")
	var actual := copy.get_global_rect()
	# An unclipped Label centers its outline around the measured glyphs, not
	# the element rectangle. Test the actual ink against the artwork safe area.
	var sized := ink * copy.scale.x
	var occupied := Rect2(actual.get_center().x - sized * 0.5, actual.position.y, sized, actual.size.y)
	_expect(width <= copy.size.x + 0.01 and lane.grow(0.05).encloses(occupied),
		"glyphpad " + copy.text + ": " + str(occupied) + " in " + str(lane))

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty(): quit(2); return
	folder = args[0].replace("\\","/").simplify_path()
	if not OS.get_user_data_dir().replace("\\","/").simplify_path().begins_with(folder + "/"):
		printerr("Isolate APPDATA beneath the capture folder.")
		quit(2)
		return
	create_timer(42.0).timeout.connect(func() -> void:
		printerr("Field QA time limit")
		quit(2))
	root.mode = Window.MODE_WINDOWED
	if args.has("all"):
		await _case(true, 1)
		await _case(false, 2)
	else:
		await _case(args.has("small"), 1)
	if not errors: print("PASS: four corners, pause, coin arcs and conversion, real entry, active writer, counts and receipts")
	quit(1 if errors else 0)

func _case(compact: bool, yard: int) -> void:
	capture_prefix = "small-" if compact else "large-"
	root.size = Vector2i(800,480) if compact else Vector2i(1200,720)
	if change_scene_to_file("res://scenes/title.tscn") != OK: quit(2); return
	await _settle()
	_click(current_scene.get_node("Stack/Continue"))
	await _settle()
	var game = current_scene
	for button in ["Yard%d" % yard,"NewCampaign","Fill","Start"]:
		if _find(button) == null:
			printerr("Missing " + button + " in new-yard flow")
			quit(2)
			return
		_click(_find(button))
		await _settle()
	_expect(game.mode == "game", "normal entry")
	var initial = game.battle_view.hud
	_check_corners(initial)
	var shovel_box: Rect2 = initial.shovel.get_global_rect()
	_expect(initial.bag_slots.size() == 2, "compact tote")
	_mouse(Vector2(440,325), Vector2.ONE)
	await _frames()
	await _frame_shot("opening")
	var run: MintRun = game.run
	run.level = 8
	run.boss_order.assign(["writer", "dancer", "winged"])
	run.passives["prepared_bag"] = "gold"
	for row in STOCK: _expect(run.add_item(row[0], row[1], row[2]), "stack " + row[0])
	run.coins = 1680
	game._new_battle(false)
	var world: MintBattle = game.battle
	var view = game.battle_view
	view.set_physics_process(false)
	var hud = view.hud
	_check_corners(hud)
	_expect(hud.shovel.get_global_rect() == shovel_box, "shovel does not move at six pockets")
	world.now = 57000.0
	world.sun = 450
	for lane in range(1, 4):
		world.add_plant("sunflower", Vector2i(0,lane))
		world.add_plant("peashooter", Vector2i(2,lane))
		world.add_plant("wallnut", Vector2i(5,lane))
		world.add_zombie(lane, ["conehead","buckethead","conehead"][lane-1], false).x = 760 + 19 * lane
	world.cooldowns["wallnut"] = world.now + 12000
	world.cooldowns["cherry_bomb"] = world.now + 8000
	world.advance(0.016)
	await _settle()
	var forecast := _find("NextBossForecast")
	_mouse(forecast.get_global_rect().get_center(), Vector2.ONE)
	await _settle()
	_expect(hud.hint.visible and hud.hint.body.text == "他在写作时会删除植物，请小心！", "writer's actual hover text")
	await _frame_shot("writer-preview")
	_mouse(Vector2(440,325), Vector2.ONE)
	await _frames()
	for i in 6:
		var slot: Control = hud.bag_slots[i]
		_expect(hud.bag_backdrop.get_global_rect().grow(-7.0).encloses(slot.get_global_rect()), "tool inset")
		_expect(not slot.emblem.get_global_rect().intersects(slot.count.get_global_rect()), "quantity and image")
	var well: Rect2 = hud.get_node("Field_rack").get_global_rect()
	var card_area := well.grow_individual(-7.0, -6.0, -7.0, -1.0)
	for card in hud.cards.values():
		_expect(card_area.encloses(card.holder.get_global_rect()), "seed inset %s %s in %s" % [card.id, card.holder.get_global_rect(), card_area])
	for number in [999, 1000, 12345, 555555, 8888888, 987654321, 1408]:
		world.sun = number
		run.coins = number
		world.now += 1000
		hud.update_readout(1.0,"","",false,false)
		await _frames(2)
		_expect(hud.wallet.total.text == str(number) and hud.sun.text == str(number), "exact counters")
		_fit(hud.sun, Rect2(17, 41, 68, 31))
		_fit(hud.wallet.total, Rect2(58, 553, 92, 34))
		if number == 555555: await _frame_shot("developer-six-digits")
	_fit(hud.clock, Rect2(811, 12, 86, 35))
	_fit(hud.stage, Rect2(710, 12, 94, 35))
	# Trace flights from opposite edges, a near-dock drop and a normal kill.
	var prior_coins := run.coins
	var target := world.add_zombie(2, "buckethead", false)
	target.x = 720
	world.hit(target, target.life + 1.0, "pea")
	world.advance(0.016)
	var earned := run.coins - prior_coins
	_expect(earned > 0 and hud.wallet.flights.is_empty(), "normal enemy kill credits without a flight")
	world.sun += 125
	for origin in [Vector2(4, 93), Vector2(992, 118), Vector2(39, 568)]:
		run.coins += 12
		hud.credit("coin", 12, origin)
	world.now += 152
	hud.update_readout(1.0,"","",false,false)
	await _frames(2)
	_expect(hud.wallet.flights.size() == 3 and hud.wallet.total.text == str(prior_coins + earned), "pending: " + str([hud.wallet.flights.size(), hud.wallet.total.text, prior_coins]))
	_check_flights(hud, false)
	await _frame_shot("coin-in-flight")
	world.now += 273
	hud.update_readout(1.0,"","",false,false)
	_check_flights(hud, true)
	world.now += 16
	hud.update_readout(1.0,"","",false,false)
	await _frames()
	var sun_marks: Array[Node] = hud.sun_delta_fx.get_children()
	var coin_marks: Array[Node] = hud.wallet.delta_fx.get_children()
	_expect(sun_marks.any(func(mark: Node) -> bool: return mark.get_meta("amount") == 125),
		"sun uses one signed receipt for the actual model change")
	if coin_marks.size() >= 4:
		var last_marks := coin_marks.slice(-4)
		var amounts := last_marks.map(func(mark: Node) -> int: return int(mark.get_meta("amount")))
		_expect(amounts == [earned, 12, 12, 12], "individual coin figures, no duplicate arrivals")
		_expect(last_marks.back().get_global_rect().end.y < hud.wallet.base.get_global_rect().position.y,
			"coin figure rises above wallet")
	else: _expect(false, "four coin figures")
	_expect(not hud.sun_icon.get_global_rect().intersects(hud.sun.get_global_rect()), "sun pulse clears balance")
	_expect(not hud.wallet.emblem.get_global_rect().intersects(hud.wallet.total.get_global_rect()), "coin pulse clears balance")
	await _frame_shot("both-receipts")
	_click(hud.pause_button)
	await _settle()
	_expect(game.pause_menu_visible and view.suspended, "new top-right click opens the actual pause menu")
	await _frame_shot("pause-from-corner")
	var resume := _find("ResumeButton")
	if resume != null: _click(resume)
	else: _key(KEY_ESCAPE)
	await _settle()
	_expect(not game.pause_menu_visible and not view.suspended, "real resume")
	_key(KEY_2)
	_mouse(Vector2(475,310), Vector2.ONE)
	await _frames()
	_expect(view.item_key == "first_aid|blue" and hud.held.visible, "right-bottom hotkey targets playfield")
	_click(hud.wallet.base)
	await _frames()
	_expect(view.item_key == "first_aid|blue" and not hud.held.visible, "coin plate is not an item target")
	_click(forecast)
	await _frames()
	_expect(view.item_key == "first_aid|blue" and not hud.held.visible, "boss plaque is not an item target")
	var cell := Vector2i(0,1)
	var patient: MintPlant = world.plants[cell]
	patient.health -= 40
	var starts := patient.health
	var p: Vector2 = view.projection.point(patient.bounds.get_center())
	_mouse(p, Vector2.ONE)
	_button(p, true)
	_button(p, false)
	await _frames()
	_expect(run.active_items["first_aid|blue"] == 8 and patient.health > starts and view.item_key.is_empty(), "active item lands normally")
	_click(hud.shovel)
	await _frames()
	_expect(view.digging and not hud.held.visible, "shovel remains a button; art is not printed over the rail")
	_mouse(p, Vector2.ONE)
	_button(p, true)
	_button(p, false)
	await _frames()
	_expect(not world.plants.has(cell) and not view.digging, "shovel still removes the targeted tile")
	run.level = 10
	game._new_battle(false)
	view = game.battle_view
	view.set_physics_process(false)
	world = game.battle
	hud = view.hud
	world.now = 130000.0
	world.sun = 575
	world.add_plant("sunflower", Vector2i(0, 1))
	world.add_plant("peashooter", Vector2i(2, 1))
	var nut := world.add_plant("wallnut", Vector2i(5, 2))
	var writer := world.add_boss("writer", 2, false)
	writer.x = nut.bounds.get_center().x
	world.advance(0.016)
	world.advance(0.73)
	await _settle()
	_expect(world.writer_busy() and hud.notice.text.contains("暂停种植"), "writer lock")
	_expect(not hud.notice.get_global_rect().intersects(hud.bag_backdrop.get_global_rect()), "full bag clears writing")
	_expect(not hud.notice.get_global_rect().intersects(_find("Field_pause").get_global_rect()), "pause clears writing")
	_fit(hud.stage, Rect2(710, 12, 94, 35))
	await _frame_shot("writer-active")
	var rate: int = world.t.SUN_TO_COIN_RATE
	var balance := run.coins
	world.sun = rate * 3 + 1
	var finance: int = run.calculate_level_settlement(world.sun).finance_coins
	world.done = true
	game._battle_ended(true)
	_expect(run.coins == balance and game.settlement.in_flight > 0, "surplus is credited on arrival, not at launch")
	await _settle()
	_expect(run.coins == balance + 3 + finance and world.sun == 1 and not game.settling, "real settlement preserves all values")

func _check_corners(hud) -> void:
	var sun: Rect2 = hud.get_node("Field_sun").get_global_rect()
	var rack: Rect2 = hud.get_node("Field_rack").get_global_rect()
	var time: Rect2 = hud.get_node("Field_boss" if hud.boss_readout else "Field_time").get_global_rect()
	var pause: Rect2 = hud.pause_button.get_global_rect()
	var wallet: Rect2 = hud.wallet.base.get_global_rect()
	var tools: Rect2 = hud.bag_backdrop.get_global_rect()
	var inner := Rect2(8, 1, 984, 598)
	for plate in [sun, rack, time, pause, wallet, tools]:
		_expect(inner.encloses(plate), "plate on screen " + str(plate))
	_expect(sun.position.x < 14 and sun.position.y < 8 and sun.end.x < rack.position.x, "sun on far left")
	_expect(rack.end.x < time.position.x and time.end.x < pause.position.x and pause.end.x > 986
		and pause.position.y < 8, "top row ordered, pause outermost")
	_expect(wallet.position.x < 14 and wallet.end.y > 594 and wallet.end.x < tools.position.x, "coins bottom left, separate")
	_expect(tools.end.x > 986 and tools.end.y > 594 and tools.grow(-7.0).encloses(hud.shovel.get_global_rect()),
		"tools and shovel bottom right")
	if hud.forecast != null:
		var sign: Rect2 = hud.forecast.get_global_rect()
		_expect(sign.position.x >= time.position.x and sign.end.x <= time.end.x and sign.position.y > time.end.y,
			"double-chain plaque still under the clock")

func _check_flights(hud, approaching: bool) -> void:
	for flight: Dictionary in hud.wallet.flights:
		var icon := flight.icon as TextureRect
		var pose := icon.get_global_transform() * Rect2(Vector2.ZERO, icon.size)
		_expect(Rect2(Vector2.ZERO, hud.size).encloses(pose.abs()), "coin stays inside canvas")
		if approaching:
			var center := icon.position + icon.pivot_offset
			_expect(center.distance_to(hud.wallet.emblem.get_global_rect().get_center()) < 25.0,
				"flight heads to the new bottom-left dock (%s)" % center)
