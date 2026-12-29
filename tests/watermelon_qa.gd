extends SceneTree
## Exercises the live seed price, travel, center + 3x3 splash, and winged immunity.
var errors := 0

func _initialize() -> void:
	call_deferred("_run")

func _expect(result: bool, label: String) -> void:
	if not result:
		errors += 1
		printerr("FAIL: ", label)

func _add(w: MintBattle, at: Vector2i, id := "normal") -> MintZombie:
	var z := w.add_zombie(at.y, id, false)
	z.x = w.lawn.cell_rect(at).get_center().x - floorf(z.width * 0.5)
	z.speed = 0.0
	z.life = 200.0
	z.max_life = 200.0
	return z

func _capture(path: String, filename: String) -> void:
	await RenderingServer.frame_post_draw
	_expect(root.get_texture().get_image().save_png(path.path_join(filename)) == OK, "capture " + filename)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var capture := args[0] if not args.is_empty() else ""
	var run := MintRun.new(MintCatalog.from_baseline(), 7349)
	run.plant_loadout[0] = "watermelon"
	var w := MintBattle.new(run)
	w.waves.next_regular_ms = 25000.0
	w.next_sky = 25000.0
	var cell := Vector2i(1, 2)
	_expect(w.card_cost("watermelon") == 300 and w.card_cooldown("watermelon") == w.card_cooldown("peashooter"), "300 sun and pea cooldown")
	w.sun = 600
	var view = null
	if not capture.is_empty():
		root.mode = Window.MODE_WINDOWED
		root.size = Vector2i(1200,720)
		view = load("res://scenes/battle.tscn").instantiate()
		view.state = w
		root.add_child(view)
		view.suspended = true
		await process_frame
	_expect(w.plant_seed("watermelon", cell) and w.sun == 300, "legal seed placement")
	if not w.plants.has(cell):
		quit(1)
		return
	var source: MintPlant = w.plants[cell]
	var target := _add(w, Vector2i(5, 2))
	var same_tile := _add(w, Vector2i(5, 2))
	same_tile.x += 10.0
	var neighbors: Array[MintZombie] = [_add(w, Vector2i(4, 1)), _add(w, Vector2i(6, 3)), _add(w, Vector2i(6, 2))]
	var miss_row := _add(w, Vector2i(5, 4))
	var miss_col := _add(w, Vector2i(7, 2))
	var winged := _add(w, Vector2i(6, 1), "winged")
	var vulnerable := _add(w, Vector2i(4, 3))
	vulnerable.life = 20.0
	w.advance(1.0 / 60.0)
	_expect(w.projectiles.size() == 1 and w.projectiles[0].type == "watermelon", "first real projectile")
	if w.projectiles.is_empty():
		quit(1)
		return
	var shot := w.projectiles[0]
	_expect(shot.amount == 80.0 and shot.source_plant == source, "base direct damage and source")
	if view != null:
		view.art.update_views(1.0/60.0)
		_expect(view.cards.has("watermelon") and view.cards.watermelon.figure.texture != null, "seed texture in HUD")
		await _capture(capture, "watermelon-armed.png")
	while shot.elapsed < shot.flight * 0.52 and shot in w.projectiles:
		w.advance(1.0 / 60.0)
	_expect(shot.position.y < minf(shot.origin.y, shot.landing.y), "flight is parabolic")
	if view != null:
		view.art.update_views(1.0/60.0)
		await _capture(capture, "watermelon-flight.png")
	source.last_shot = w.now + 25000.0
	while shot in w.projectiles: w.advance(1.0 / 60.0)
	_expect(target.life == 120.0 and same_tile.life == 180.0, "80 direct without double splash; nearby same cell 20")
	for z in neighbors: _expect(z.life == 180.0, "diagonal, adjacent row and column splash exactly 20")
	_expect(miss_row.life == 200.0 and miss_col.life == 200.0 and winged.life == 200.0, "outside rows/columns and winged untouched")
	_expect(vulnerable.lethal_source == "watermelon" and vulnerable.life <= 0, "splash lethal cause is a projectile")
	if view != null:
		view.art.update_views(1.0/60.0)
		_expect(not view.art.watermelon_impact.events.is_empty(), "uses painted crack cue on real impact")
		await _capture(capture, "watermelon-impact.png")
		for i in 12: w.advance(1.0 / 60.0)
		view.art.update_views(1.0/60.0)
		await _capture(capture, "watermelon-head-drop.png")
		view.queue_free()
		await process_frame
		var seed_page = load("res://scenes/seed_table.tscn").instantiate()
		root.add_child(seed_page)
		_expect(seed_page.picked.has("watermelon"), "watermelon accessible from seed page 2")
		if seed_page.picked.has("watermelon"): seed_page._detail(seed_page.picked.watermelon)
		await _capture(capture, "watermelon-card.png")
	var launch := MintBattle.new(MintRun.new(run.catalog, 8049))
	var top := _add(launch, Vector2i(0, 0))
	var adjacent := _add(launch, Vector2i(1, 1))
	var beyond := _add(launch, Vector2i(0, 2))
	var edge_shot := MintProjectile.new(Vector2.ZERO, 0, 80)
	edge_shot.landing = launch.lawn.cell_rect(Vector2i(0, 0)).get_center()
	launch._watermelon_impact(edge_shot, launch.targets())
	_expect(top.life == 120.0 and adjacent.life == 180.0 and beyond.life == 200.0, "3x3 clipped at lawn edge")
	if errors == 0: print("PASS: watermelon price, cooldown, projectile flight, source, 80+20 splash, no double hit, no winged splash, clipped board edge")
	quit(errors)

