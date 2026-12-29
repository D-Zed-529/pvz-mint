extends SceneTree
## Record the two effects at their real battle-clock speed, using ordinary triggers.

func _initialize() -> void:
	call_deferred("_film")

func _film() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or args[0] not in ["row", "single", "edge", "response", "replant"]:
		quit(2)
		return
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800, 480) if args[0] == "edge" or args.has("small") else Vector2i(1200, 720)
	var run := MintRun.new(MintCatalog.from_baseline(), 531)
	run.level = 10
	run.boss_order.assign(["writer", "dancer", "winged"])
	var world := MintBattle.new(run)
	world.waves.next_regular_ms = 50000
	world.next_sky = 50000
	var view = load("res://scenes/battle.tscn").instantiate()
	view.state = world
	root.add_child(view)
	if args[0] == "replant":
		await _replant(view, world, args[1])
		return
	if args[0] == "response":
		await _response(view, world, args[1], 0 if args.has("small") else 2)
		return
	var lane := (0 if args.has("small") else 2) if args[0] == "row" else 1
	var reverse := args.has("reverse")
	if args[0] == "row":
		for index in 5:
			world.add_plant(["sunflower", "wallnut", "starfruit", "peashooter", "corn_thrower"][index], Vector2i(1 + index, lane))
		world.add_plant("chomper", Vector2i(4, 3))
	elif args[0] == "edge":
		world.add_plant("wallnut", Vector2i(8, 0))
	else:
		for col: int in ([5, 6, 8] if reverse else [4, 6, 7]):
			world.add_plant("wallnut", Vector2i(col, 4 if reverse else 3))
	await create_timer(0.45).timeout
	var writer := world.add_boss("writer", lane, false)
	if args[0] == "row":
		writer.x = world.plants[Vector2i(5, lane)].bounds.get_center().x
	else:
		writer.next_write_col = 5
		writer.x = world.lawn.cell_rect(Vector2i(5, lane)).get_center().x - writer.width * 0.5 - 3.0
	await create_timer(0.16).timeout
	if not world.writer_busy():
		printerr("Writer did not start its natural attack")
		quit(1)
		return
	var started := writer.action_at
	var chosen := Vector2i(writer.action_col, writer.action_row)
	var starting_count := world.plants.size()
	if args[0] != "row" and (not world.plants.has(chosen) or (reverse and chosen.x < 5)):
		printerr("Writer did not mark an actual single target in the requested part of the board")
		quit(1)
		return
	if args[0] == "edge":
		var restored: MintBattle = MintCheckpoint.restore(run.catalog, MintCheckpoint.pack(world)).battle
		var marked: MintZombie = restored.zombies.front()
		var box: Rect2 = view.art.writer_effects._target_box(writer)
		if writer.action_col != 8 or writer.action_row != 0 or marked.action_col != 8 or marked.action_row != 0 or not MintLawnProjection.SCREEN_RECT.encloses(box):
			printerr("The edge warning must follow exactly one marked tile, including after a save")
			quit(1)
			return
	if args.size() > 1:
		var actor: Sprite2D = view.art.peeks[writer.get_instance_id()].sprite
		var first := actor.texture
		var format := args[1].path_join("writer-%s-%%s.png" % args[0])
		await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png(format % "warning") != OK:
			quit(1)
			return
		while world.now < started + float(world.t.WRITER_WRITE_TIME) + 65.0: await physics_frame
		await RenderingServer.frame_post_draw
		if actor.texture == first or root.get_texture().get_image().save_png(format % "ink") != OK:
			printerr("Writer's pen should move onto the book as the brush effect starts")
			quit(1)
			return
		var commit := started + float(world.t.WRITER_WRITE_TIME + world.t.WRITER_INK_TIME)
		var ink := float(world.t.WRITER_INK_TIME)
		var removed := 5 if args[0] == "row" else 1
		for shot in [["middle", commit - ink * 0.50], ["end", commit - 72.0], ["crumble", commit + 110.0]]:
			while world.now < float(shot[1]): await physics_frame
			await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_png(format % shot[0]) != OK:
				quit(1)
				return
			var committed: bool = shot[0] == "crumble"
			if world.plants.size() != starting_count - (removed if committed else 0) or (args[0] != "row" and world.plants.has(chosen) == committed):
				printerr("Original commit boundary or chosen target changed.")
				quit(1)
				return
	while world.now < started + float(world.t.WRITER_WRITE_TIME + world.t.WRITER_INK_TIME + world.t.WRITER_CRUMBLE_TIME) + 240.0:
		await physics_frame
	var survivors := 1 if args[0] == "row" else (0 if args[0] == "edge" else 2)
	if world.plants.size() != survivors or world.writer_busy():
		printerr("Unexpected surviving plants after writer's attack: ", world.plants.size())
		quit(1)
		return
	print("PASS: 作家 %s 在实际速度完成演出" % args[0])
	await preload("res://tests/scene_cleanup.gd").finish(self, view)
	quit()

func _replant(view, world: MintBattle, folder: String) -> void:
	var cell := Vector2i(5, 2)
	var at := world.lawn.cell_rect(cell).get_center()
	var writer := world.add_boss("writer", cell.y, false)
	writer.x = at.x - writer.width * 0.5 + 2.0
	writer.next_write_col = cell.x
	world.add_plant("sunflower", cell)
	await create_timer(0.2).timeout
	if not writer.row_edited or not world.writer_busy(): return _fail("first row edit")
	while world.writer_busy(): await physics_frame
	view._select("wallnut")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = view.get_global_transform_with_canvas() * view.projection.point(at)
	view._unhandled_input(click)
	var nut: MintPlant = world.plants.get(cell)
	if nut == null or nut.id != "wallnut" or not await _capture(folder.path_join("placed.png")):
		return _fail("wallnut placed under writer")
	await create_timer(0.23).timeout
	if writer.targetable() or writer.action_col != cell.x or writer.attacking or not await _capture(folder.path_join("writing.png")):
		return _fail("single edit with no bite")
	await create_timer(1.7).timeout
	if nut.bite_hits or world.plants.has(cell) or not await _capture(folder.path_join("cut.png")):
		return _fail("committed exactly one cut")
	await create_timer(1.37).timeout
	if world.writer_busy() or not writer.targetable() or writer.center_x() >= at.x - 8 or not await _capture(folder.path_join("passed.png")):
		return _fail("resumed walking")
	print("PASS: first row, late wallnut click, midpoint edit and walk past")
	await preload("res://tests/scene_cleanup.gd").finish(self, view)
	quit()

func _response(view, world: MintBattle, folder: String, lane: int) -> void:
	var writer := world.add_boss("writer", lane, false)
	writer.x = 643.0
	writer.next_write_col = -1
	var hp := writer.life
	var path := folder.path_join("writer-%s.png")
	await create_timer(0.65).timeout
	var painter: Dictionary = view.art.peeks[writer.get_instance_id()]
	var actor: Sprite2D = painter.sprite
	if writer.x >= 643.0 or not await _capture(path % "walk"): return _fail("walk")
	world.hit(writer, 20.0, "pea")
	await create_timer(0.045).timeout
	if actor.rotation <= 0 or not await _capture(path % "light"): return _fail("light recoil")
	await create_timer(0.29).timeout
	world.hit(writer, 120.0, "corn")
	await create_timer(0.038).timeout
	if actor.texture != MintBossStoryArt.writer_reaction(1).texture or writer.life != hp - 140.0 or not await _capture(path % "braced"):
		return _fail("heavy recoil holds the book to the chest")
	await create_timer(0.24).timeout
	var balance := world.run.coins
	var reward := world.run.kill_coin_reward(writer.coin)
	world.hit(writer, hp, "pea")
	await create_timer(0.10).timeout
	if painter.meter.visible or world.run.coins != balance + reward or world.zombies_defeated != 1 or not await _capture(path % "fall"):
		return _fail("one defeat, one reward, no floating meter")
	view.paused = true
	var paused := world.now
	var pose := actor.global_transform
	await create_timer(0.17).timeout
	if world.now != paused or actor.global_transform != pose: return _fail("pause holds the falling body")
	view.paused = false
	await create_timer(0.15).timeout
	if actor.texture != MintBossStoryArt.writer_reaction(2).texture or not await _capture(path % "seated"):
		return _fail("the seated pose keeps the book")
	await create_timer(0.35).timeout
	if not view.art.retired_enemies.is_empty() or not await _capture(path % "clear"): return _fail("clean exit")
	print("PASS: writer stride, light and heavy response, planted fall, pause, exact reward and removal")
	await preload("res://tests/scene_cleanup.gd").finish(self, view)
	quit()

func _capture(path: String) -> bool:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().save_png(path) == OK

func _fail(reason: String) -> void:
	printerr("FAIL: " + reason)
	quit(1)
