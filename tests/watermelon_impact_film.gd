extends SceneTree
## The title, yard, seed table and battle are the normal entry route.
## Deterministic actors and isolated AppData keep the user's career untouched.
var isolated_errors := 0

func _initialize() -> void:
	call_deferred("_run")

func _expect(ok: bool, label: String) -> void:
	if ok: return
	isolated_errors += 1
	printerr("FAIL: ", label)

func _capture(folder: String, name: String, crop := Rect2i()) -> void:
	await RenderingServer.frame_post_draw
	var art := root.get_texture().get_image()
	if crop.has_area(): art = art.get_region(crop)
	_expect(art.save_png(folder.path_join(name)) == OK, "save " + name)

func _at(w: MintBattle, cell: Vector2i) -> MintZombie:
	var z := w.add_zombie(cell.y, "normal", false)
	z.x = w.lawn.cell_rect(cell).get_center().x - floorf(z.width * 0.5)
	z.life = 160.0
	z.max_life = 160.0
	z.speed = 0.0
	return z

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var folder := args[0]
	var actual := ProjectSettings.globalize_path("user://").replace("\\", "/")
	var temp := OS.get_environment("TEMP").replace("\\", "/")
	if not actual.begins_with(temp.path_join("MintWatermelonImpact")):
		printerr("FAIL: AppData is not isolated")
		quit(1)
		return
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1200,720)
	change_scene_to_file("res://scenes/title.tscn")
	await process_frame
	await process_frame
	current_scene.get_node("Stack/Play").pressed.emit()
	var game = current_scene
	game.get_node("Stage").get_child(0).get_node("Yard2").pressed.emit()
	game.get_node("Stage").get_child(0).get_node("NewCampaign").pressed.emit()
	var seeds = game.get_node("Stage").get_child(0)
	seeds.get_node("Bottom/Fill").pressed.emit()
	seeds.choices[0] = seeds.picked.watermelon.id
	seeds._update_tray()
	seeds.get_node("Bottom/Start").pressed.emit()
	await process_frame
	var view = game.battle_view
	var w: MintBattle = game.battle
	view.suspended = true
	w.sun = 450
	w.next_sky = 90000.0
	w.waves.next_regular_ms = 90000.0
	_expect(w.plant_seed("watermelon",Vector2i(2,2)), "place from the actual selected deck")
	var melon: MintPlant = w.plants[Vector2i(2,2)]
	melon.born = -3000.0
	var corn := w.add_plant("corn_thrower",Vector2i(3,2))
	corn.born = -3000.0
	corn.last_shot = 90000.0
	view.art.update_views(1.0/60.0)
	var m: Sprite2D = view.art.peeks[melon.get_instance_id()].sprite
	var extent: Vector2 = view.art.plant_extent("watermelon", "watermelon")
	_expect(is_equal_approx(m.scale.x, 1.24 * minf(extent.x / m.texture.get_width(),extent.y / m.texture.get_height())),
		"instance art is 24% larger without changing its tile")
	await _capture(folder, "west-melon-corn-1200.png")
	await _capture(folder, "impact-00.png", Rect2i(242,190,765,436))
	var main := _at(w, Vector2i(6,2))
	var along := _at(w, Vector2i(7,2))
	var across := _at(w, Vector2i(6,1))
	var diagonal := _at(w, Vector2i(5,3))
	var beyond := _at(w, Vector2i(8,2))
	var other_row := _at(w, Vector2i(6,4))
	var cue := []
	w.watermelon_landed.connect(func(_position: Vector2, cell: Vector2i) -> void:
		cue.append([cell,w.now,main.life,along.life,across.life,diagonal.life,beyond.life,other_row.life]), CONNECT_ONE_SHOT)
	var frame := 0
	var seen_scaled := false
	var seen_release_match := false
	var before_window := false
	for i in range(1,92):
		w.advance(1.0/60.0)
		view.art.update_views(1.0/60.0)
		for shot: MintProjectile in w.projectiles:
			if shot.type != "watermelon": continue
			var shot_view: Dictionary = view.art.peeks[shot.get_instance_id()]
			var bullet: Sprite2D = shot_view.sprite
			if shot.elapsed > 0.21:
				seen_scaled = seen_scaled or is_equal_approx(maxf(bullet.texture.get_width(),bullet.texture.get_height())*bullet.scale.x, 46.8)
			if shot.elapsed < 0.065: before_window = before_window or not bullet.visible
			if bullet.visible and shot.elapsed < 0.105:
				var held := m.texture.get_width() * m.scale.x * 0.31
				seen_release_match = seen_release_match or absf(bullet.scale.x * maxi(bullet.texture.get_width(), bullet.texture.get_height()) - held) < 4.0
		if cue.size() == 1 and frame == 0:
			frame = i
			# No auto-fired second shot while the first crack is being inspected.
			melon.last_shot = w.now + 45000.0
			_expect(not view.art.watermelon_impact.events.is_empty(), "visual event fires on the same update as damage")
			_expect(is_equal_approx(float(view.art.watermelon_impact.events[0].at),w.now), "visual clock equals damage clock")
			var event: Dictionary = view.art.watermelon_impact.events.front()
			var feet: Vector2 = view.art.peeks[main.get_instance_id()].shadow.position
			_expect(event.contact.y < feet.y - 48.0 and event.contact.distance_to(view.art._lob_crown(main, feet)) < 6.0 and event.ground.distance_to(feet) < 1.0, "fruit splits on the head, fragments settle at the foot")
			await _capture(folder, "crack-contact-1200.png")
		if frame > 0 and i == frame + 7:
			await _capture(folder, "crack-fragments-1200.png")
		if i % 2 == 0:
			await _capture(folder, "impact-%02d.png" % (i / 2), Rect2i(242,190,765,436))
	_expect(before_window and seen_release_match and seen_scaled, "hidden, held-size release, then +20% full flight")
	_expect(cue.size() == 1 and cue[0][0] == Vector2i(6,2), "single damage event at correct grid cell")
	if cue.size() == 1:
		_expect(cue[0].slice(2) == [80.0,140.0,140.0,140.0,160.0,160.0], "80 center; adjacent + diagonal 20; beyond 3x3 unaffected")
	_expect([main.life,along.life,across.life,diagonal.life,beyond.life,other_row.life] == [80.0,140.0,140.0,140.0,160.0,160.0], "visible fragments do not repeat damage")
	root.size = Vector2i(800,480)
	await process_frame
	await process_frame
	view.art.update_views(0.0)
	await _capture(folder, "west-melon-corn-800.png")
	if isolated_errors == 0: print("PASS title/yard/normal seed/battle, +24% body, same-size release, +20% flight, same-tick painted crack, cardinal and diagonal 80/20, outside and debris safe")
	await preload("res://tests/scene_cleanup.gd").finish(self, game)
	quit(isolated_errors)

