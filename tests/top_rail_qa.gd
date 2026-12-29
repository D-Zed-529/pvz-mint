extends "res://tests/scroll_trim_qa.gd"
## Real entry, HUD and lawn at both window sizes in one isolated player.
const Ink := preload("res://scripts/ui/ordinary_cels.gd")
const SCREEN := Rect2(0, 0, 1000, 600)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty(): quit(2); return
	folder = args[0].replace("\\", "/").simplify_path()
	if not OS.get_user_data_dir().replace("\\", "/").simplify_path().begins_with(folder + "/"):
		printerr("Refusing a non-isolated profile")
		quit(2)
		return
	await _case(Vector2i(800, 480), 1)
	await _case(Vector2i(1200, 720), 2)
	if errors == 0: print("PASS: five identical walking scales, trim overlap, card integrity and real planting at both sizes")
	quit(int(errors != 0))

func _case(box: Vector2i, yard: int) -> void:
	root.mode = Window.MODE_WINDOWED
	root.size = box
	if change_scene_to_file("res://scenes/title.tscn") != OK:
		_expect(false, "title scene")
		return
	await _frames(40)
	_click(current_scene.get_node("Stack/Continue"))
	await _frames(40)
	for button in ["Yard%d" % yard, "NewCampaign", "Fill", "Start"]:
		var control := _find(button)
		if control == null:
			_expect(false, "entry button " + button)
			return
		_click(control)
		await _frames(40)
	var campaign := current_scene
	if campaign.mode != "game":
		_expect(false, "real title / yard / seed tray / lawn")
		return
	var game = campaign.battle_view
	var battle: MintBattle = game.state
	battle.next_sky = 60000.0
	battle.waves.next_regular_ms = 60000.0
	for plant: Array in [["sunflower", 0, 0], ["wallnut", 2, 0], ["sunflower", 1, 1],
			["wallnut", 3, 1], ["sunflower", 0, 2], ["peashooter", 2, 2],
			["sunflower", 0, 3], ["wallnut", 4, 3], ["sunflower", 2, 4],
			["corn_thrower", 1, 4], ["potato_mine", 4, 4]]:
		battle.add_plant(plant[0], Vector2i(plant[1], plant[2]))
	var walkers: Array[MintZombie] = []
	var span_before: Array[Vector2] = []
	# The gait seed includes the row. Place the second walker one phase
	# offset to the left, so the first two naturally pass the same cel.
	var match_x: float = game.projection.world_at(Vector2(648, 0)).x
	var centers := [match_x, match_x - 77.0 * 0.37,
			game.projection.world_at(Vector2(783, 0)).x, game.projection.world_at(Vector2(602, 0)).x,
			game.projection.world_at(Vector2(517, 0)).x]
	for row in 5:
		game.developer_spawn = "normal"
		game._place_developer_group(centers[row], row)
		var z: MintZombie = battle.zombies.back()
		walkers.append(z)
		span_before.append(z.bounds(battle.lawn).size)
	game._cancel()
	_mouse(Vector2(34, 443), Vector2.ONE)
	await _frames(3)
	var bodies: Array[Ink] = []
	var visual_reference := -1.0
	var scales := PackedFloat32Array()
	for row in 5:
		var z := walkers[row]
		var live: Dictionary = game.art.peeks[z.get_instance_id()]
		var ink: Ink = live.rig.street.ordinary
		if ink == null or not ink.is_visible_in_tree():
			_expect(false, "grounded walker has active sprite")
			return
		bodies.append(ink)
		var sx := ink.global_transform.get_scale()
		scales.append(sx.y)
		if row == 0: visual_reference = live.visual_height
		_expect(is_equal_approx(live.visual_height, visual_reference) and sx.is_equal_approx(bodies[0].global_transform.get_scale()),
			"identical walking scale on lane %d" % (row + 1))
		var sole: float = game.projection.point(Vector2(0, z.bounds(battle.lawn).end.y)).y
		_expect(is_equal_approx(ink.global_position.y, sole) and z.bounds(battle.lawn).size == span_before[row],
			"lane %d keeps its turf anchor and simulation bounds" % (row + 1))
	var front := game.hud.get_node("Field_rack") as TextureRect
	var lip := game.get_node("SeedRackLip/Field_rack_lip") as TextureRect
	var front_box := front.get_global_rect()
	var lip_box := lip.get_global_rect()
	_expect(SCREEN.encloses(front_box.merge(lip_box)) and is_equal_approx(front_box.end.y, lip_box.position.y)
		and lip.mouse_filter == Control.MOUSE_FILTER_IGNORE, "continuous rack inside the screen, decorative lip ignores input")
	for card: MintBattleSeed in game.hud.cards.values():
		_expect(front_box.grow_individual(-7.0, -6.0, -7.0, -1.0).encloses(card.get_global_rect())
			and front_box.encloses(card.figure.get_global_rect()) and front_box.encloses(card.price.get_global_rect()),
			"card art, cost and hit area behind the protected front: " + card.id)
	var atlas := Ink.ATLAS.get_image()
	var crown := Rect2()
	for i in 180:
		crown = _ink_bounds(bodies[0], atlas)
		if bodies[0].index == bodies[1].index and bodies[0].index < Ink.WALK_COUNT and crown.intersection(lip_box).size.y > 3.7:
			break
		await process_frame
	var second := _ink_bounds(bodies[1], atlas)
	_expect(bodies[0].index == bodies[1].index and crown.size.is_equal_approx(second.size)
		and SCREEN.encloses(crown), "exactly the same visible cel size in lanes one and two")
	_expect(crown.intersection(lip_box).size.y > 3.7 and crown.position.y >= front_box.end.y - 5.0,
		"crown can pass in front of the bevel without burying its face or covering packets")
	var stem := "r332-battle-%d" % box.x
	# Capture the real viewport, then inspect the composite once with the top cel hidden.
	# World and HUD processing are held for the pair; the saved frame contains all live actors.
	if DisplayServer.get_name() != "headless":
		game.set_process(false)
		game.set_physics_process(false)
		await RenderingServer.frame_post_draw
		var on := root.get_texture().get_image()
		_expect(on.get_size() == box and on.save_png(folder.path_join(stem + ".png")) == OK, "capture " + stem)
		bodies[0].hide()
		await RenderingServer.frame_post_draw
		var off := root.get_texture().get_image()
		bodies[0].show()
		var pixel_scale := Vector2(box) / SCREEN.size
		var lip_changes := _paint_delta(on, off, crown.intersection(lip_box), pixel_scale)
		var front_changes := _paint_delta(on, off, crown.intersection(front_box), pixel_scale)
		_expect(lip_changes >= 4 and front_changes == 0, "actual painted overlap is on the lip alone: %d, %d" % [lip_changes, front_changes])
		print(stem, " composited pixels changed lip=", lip_changes, " protected=", front_changes)
		game.set_process(true)
		game.set_physics_process(true)
	print(stem, " visible scales=", scales, " same walk cel=", bodies[0].index,
		" sprite dimensions=", crown.size, " top y=", crown.position.y, " rack lip=", lip_box)
	var corn: MintBattleSeed = game.hud.cards["corn_thrower"]
	var card_cost := battle.card_cost(corn.id)
	var balance := battle.sun
	_mouse(corn.price.get_global_rect().get_center(), Vector2.ONE)
	await _frames(14)
	_expect(corn.hot and corn.holder.position.y < -3.5 and front_box.encloses(corn.figure.get_global_rect())
		and front_box.encloses(corn.price.get_global_rect()), "hover raises the plant art and price safely inside the well")
	_click(corn.price)
	await _frames(3)
	_expect(game.selected == corn.id, "clicking the raised card price selects the actual packet")
	var square := Vector2i(2, 1)
	var target: Vector2 = game.projection.point(battle.lawn.cell_rect(square).get_center())
	_mouse(target, Vector2.ONE)
	await _frames()
	# Off-screen automation dispatches mouse clicks without moving the desktop pointer.
	_button(target, true)
	_button(target, false)
	await _frames()
	_expect(battle.plants.has(square) and battle.plants[square].id == corn.id
		and battle.sun == balance - card_cost and game.selected.is_empty(), "packet plants normally, charges its true cost")
	_expect(battle.remaining_cooldown(corn.id) > 0.0 and corn.wait.visible, "actual cooldown still visible")

func _ink_bounds(cel: Ink, atlas: Image) -> Rect2:
	var shape := _visible_ink(cel, atlas)
	if cel.upper.visible: shape = shape.merge(_visible_ink(cel.upper, Ink.UPPER_ATLAS.get_image()))
	return shape

func _visible_ink(cel: Sprite2D, atlas: Image) -> Rect2:
	var opaque := atlas.get_region(Rect2i(cel.region_rect)).get_used_rect()
	return cel.global_transform * Rect2(cel.get_rect().position + Vector2(opaque.position), Vector2(opaque.size))

func _paint_delta(on: Image, off: Image, logical: Rect2, pixel_scale: Vector2) -> int:
	if not logical.has_area(): return 0
	var p := (logical.position * pixel_scale).ceil()
	var end := (logical.end * pixel_scale).floor()
	var count := 0
	for y in range(int(p.y), int(end.y)):
		for x in range(int(p.x), int(end.x)):
			var a := on.get_pixel(x, y)
			var b := off.get_pixel(x, y)
			if absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) > 0.20: count += 1
	return count
