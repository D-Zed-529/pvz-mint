extends SceneTree
## Plays the first reward/shop cycle with normal seed, sun and combat paths. No grants or skips in battle.

const TICK := 1.0 / 60.0
var folder: String

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty(): quit(2); return
	folder = args[0]
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1200, 720)
	var title = load("res://scenes/title.tscn").instantiate()
	root.add_child(title)
	current_scene = title
	await process_frame
	await process_frame
	var campaign = current_scene
	var slot := campaign.find_child("Yard1",true,false) as Button
	if slot == null: _fail("new campaign did not show an empty first slot"); return
	_click(slot.get_global_rect().get_center())
	await process_frame
	_click(campaign.find_child("NewCampaign",true,false).get_global_rect().get_center())
	await process_frame
	var seeds = campaign.get_node("Stage").get_child(0)
	_click(seeds.get_node("Bottom/Fill").get_global_rect().get_center())
	_click(seeds.get_node("Bottom/Start").get_global_rect().get_center())
	await process_frame
	if campaign.mode != "game": _fail("could not start battle from seed table"); return
	if not await _fight(campaign, true): return
	if campaign.mode != "reward": _fail("first level should issue a reward"); return
	await create_timer(0.23).timeout
	var reward = campaign.get_node("Stage").get_child(0)
	_click(reward.cards[0].get_global_rect().get_center())
	_click(reward.get_node("Actions/Confirm").get_global_rect().get_center())
	await create_timer(0.32).timeout
	await process_frame
	if campaign.mode != "game" or campaign.run.level != 2: _fail("claim should start battle 2"); return
	if not await _fight(campaign, false): return
	if campaign.mode != "shop": _fail("second level should open the shop"); return
	await create_timer(0.23).timeout
	var shop = campaign.shop_view
	var bought := false
	for shelf in ["passives", "items"]:
		for data: Array in shop.market_cards[shelf]:
			var offer: Dictionary = data[1]
			if campaign.run.shop_purchase_block(offer) != "": continue
			_click(data[0].get_global_rect().get_center())
			bought = offer.get("sold", false)
			break
		if bought: break
	if not bought: _fail("could not buy an affordable shop card"); return
	var balance: int = campaign.run.coins
	_key(KEY_ESCAPE)
	await process_frame
	var save := _button(campaign.modal, "保存并退出")
	if save == null: _fail("pause should show save and quit"); return
	_click(save.get_global_rect().get_center())
	await process_frame
	await process_frame
	title = current_scene
	if title == null or title.mode != "yards": _fail("save and quit did not return to title"); return
	await process_frame
	campaign = current_scene
	slot = campaign.find_child("Yard1",true,false) as Button
	if slot == null or slot.disabled: _fail("temporary save can no longer be continued"); return
	_click(slot.get_global_rect().get_center())
	await process_frame
	_click(campaign.find_child("ResumeCampaign",true,false).get_global_rect().get_center())
	await process_frame
	if campaign.mode != "shop" or campaign.run.level != 2 or campaign.run.coins != balance:
		_fail("resume did not restore the purchased shop and its balance")
		return
	_click(campaign.shop_view.get_node("Buttons/Next").get_global_rect().get_center())
	await create_timer(0.24).timeout
	if campaign.mode != "game" or campaign.run.level != 3: _fail("shop next didn't start the third battle"); return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder.path_join("lawn-player-level3.png"))
	print("PASS: 从标题种植、拾取阳光、打过前两关、领奖购买、存档续回商店，并进入第 3 关")
	quit()

func _fight(campaign, test_grid: bool) -> bool:
	var view = campaign.battle_view
	view.set_physics_process(false)
	_refresh(view)
	var world: MintBattle = campaign.battle
	if test_grid:
		var lawn := world.lawn
		var lens: MintLawnProjection = view.projection
		var first := lens.area(lawn.cell_rect(Vector2i.ZERO))
		var last := lens.area(lawn.cell_rect(lawn.shape - Vector2i.ONE))
		var last_left := lens.area(lawn.cell_rect(Vector2i(0, lawn.shape.y - 1)))
		var first_right := lens.area(lawn.cell_rect(Vector2i(lawn.shape.x - 1, 0)))
		if not first.size.is_equal_approx(last.size) or not is_equal_approx(first.position.x, last_left.position.x) or not is_equal_approx(first_right.end.x, last.end.x):
			_fail("the grid has unequal cells or slanted sides")
			return false
		for y in lawn.shape.y:
			for x in lawn.shape.x:
				var cell := Vector2i(x, y)
				var tile := lawn.cell_rect(cell)
				for offset in [Vector2(2, 2), tile.size / 2, tile.size - Vector2(2, 2)]:
					if lawn.cell_at(lens.world_at(lens.point(tile.position + offset))) != cell:
						_fail("projected cell and pointer disagree at " + str(cell))
						return false
		_click(view.cards.sunflower.get_global_rect().get_center())
		for outside in [Vector2(first.position.x * 0.5, 295), Vector2((last.end.x + 1000.0) * 0.5, 295)]:
			_click(outside)
			if world.plants.size() != 0 or world.sun != 100:
				_fail("sidewalk or road accepted a plant")
				return false
		_click(lens.point(lawn.cell_rect(Vector2i(0, 0)).get_center()))
		if not world.plants.has(Vector2i(0, 0)):
			_fail("projected rear corner was not plantable")
			return false
	for tick in 13200:
		if world.done: break
		if tick % 18 == 0: _plant_best(world, view)
		var mouse := Vector2(-500, -500)
		if tick % 6 == 0 and not world.suns.is_empty():
			for sun in world.suns:
				if sun.state == "waiting":
					mouse = view.projection.point(sun.position)
					break
		world.advance(TICK, view.projection.world_at(mouse))
		if tick % 90 == 0:
			_refresh(view)
			await process_frame
	if not world.done or world.intruder != null:
		var positions := world.zombies.map(func(z: MintZombie) -> Vector2: return Vector2(z.x, z.row))
		_fail("lost level %d at %.1fs, planted %s, sun %s, eliminated %s, enemies %s" %
			[campaign.run.level, world.now / 1000.0, world.plants_planted, world.collected_sun, world.zombies_defeated, positions])
		return false
	print("PLAY: 第 %d 关，%.1f 秒完成，种植 %d 株，拾取 %d 阳光，击退 %d 敌人" %
		[campaign.run.level, world.now / 1000, world.plants_planted, world.collected_sun, world.zombies_defeated])
	var deadline := Time.get_ticks_msec() + 3300
	while Time.get_ticks_msec() < deadline:
		if campaign.mode != "game": return true
		await process_frame
	_fail("settlement did not reach the next screen")
	return false

func _refresh(view) -> void:
	view._process(0.016)

func _plant_best(world: MintBattle, view) -> void:
	var threats: Array[MintZombie] = world.zombies.duplicate()
	threats.sort_custom(func(a: MintZombie, b: MintZombie) -> bool: return a.x < b.x)
	for z in threats:
		if not z.targetable(): continue
		var shooters := 0
		for plant in world.plants_in_row(z.row):
			if plant.id in ["peashooter", "corn_thrower", "starfruit"] and plant.bounds.position.x < z.x: shooters += 1
		if z.x < 370 and _try_plant(world, view, "squash", z.row, [clampi(world.lawn.cell_at(z.bounds(world.lawn).get_center()).x - 1, 0, 8), 1, 0]):
			return
		if shooters == 0 and z.x < 875:
			if _try_plant(world, view, "peashooter", z.row, [1, 2, 0, 3]): return
			if _try_plant(world, view, "corn_thrower", z.row, [1, 2, 0, 3]): return
			if z.x < 660 and z.x > 355 and _try_plant(world, view, "potato_mine", z.row, [2, 1, 0]): return
	var flowers := 0
	for plant: MintPlant in world.plants.values():
		if plant.id == "sunflower": flowers += 1
	if flowers < 7 and world.now < 62000:
		for row in [0, 4, 2, 1, 3]:
			if _try_plant(world, view, "sunflower", row, [0]): return
		for row in [0, 4, 2, 1, 3]:
			if _try_plant(world, view, "sunflower", row, [1]): return
	if world.sun < (100 if world.now < 27000 else 55): return
	var counts := [0, 0, 0, 0, 0]
	for plant: MintPlant in world.plants.values():
		if plant.id in ["peashooter", "corn_thrower", "starfruit"]: counts[plant.cell.y] += 1
	var rows := [0, 1, 2, 3, 4]
	rows.sort_custom(func(a: int, b: int) -> bool: return counts[a] < counts[b])
	for row: int in rows:
		if counts[row] < 3:
			if _try_plant(world, view, "peashooter", row, [2, 3, 1, 4]): return
			if _try_plant(world, view, "corn_thrower", row, [2, 3, 1, 4]): return

func _try_plant(world: MintBattle, view, spec: String, row: int, columns: Array) -> bool:
	if not world.can_select(spec): return false
	for x: int in columns:
		var cell := Vector2i(x, row)
		if not world.can_plant(spec, cell): continue
		_click(view.cards[spec].get_global_rect().get_center())
		_click(view.projection.point(world.lawn.cell_rect(cell).get_center()))
		return world.plants.has(cell)
	return false

func _click(at: Vector2) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.position = at
	ev.pressed = true
	root.push_input(ev, true)
	var up := ev.duplicate() as InputEventMouseButton
	up.pressed = false
	root.push_input(up, true)

func _key(key: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = key
	ev.pressed = true
	root.push_input(ev, true)

func _button(node: Node, prefix: String) -> Button:
	if node == null: return null
	if node is Button and node.text.begins_with(prefix): return node
	for child in node.get_children():
		var found := _button(child, prefix)
		if found != null: return found
	return null

func _fail(message: String) -> void:
	printerr("FAIL: " + message)
	quit(1)
