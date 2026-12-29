extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _frames() -> void:
	for i in 5: await process_frame

func _fail(label: String) -> void:
	printerr("FAIL: " + label)
	quit(1)

func _hover(target: Control) -> void:
	var event := InputEventMouseMotion.new()
	event.position = target.get_global_rect().get_center()
	event.relative = Vector2(4, 3)
	root.push_input(event, true)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var folder := args[0].replace("\\", "/").simplify_path()
	if not OS.get_user_data_dir().replace("\\", "/").simplify_path().begins_with(folder + "/"):
		return _fail("unsafe profile")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800, 480) if args.has("small") else Vector2i(1200, 720)
	var scene := load("res://scenes/battle.tscn") as PackedScene
	var catalog: MintCatalog = root.get_node("Library").catalog
	var run := MintRun.new(catalog, 189)
	run.boss_order = ["writer", "dancer", "winged"]
	var expected := {1:10, 8:10, 9:10, 10:0, 11:20, 19:20, 20:0, 21:30, 29:30, 30:0}
	for level: int in expected:
		run.level = level
		var battle: Variant = scene.instantiate()
		battle.state = MintBattle.new(run)
		root.add_child(battle)
		await _frames()
		var hud: Variant = battle.hud
		var forecast := battle.find_child("NextBossForecast", true, false) as Control
		var next: int = expected[level]
		if next == 0:
			if forecast != null or not hud.boss_readout: return _fail("duplicate forecast on boss level %d" % level)
			_hover(hud.stage)
			await create_timer(0.53).timeout
			if not hud.hint.visible or hud.hint.body.text != hud.BOSS_TIPS[run.boss_for_level()]:
				return _fail("existing boss tooltip on %d" % level)
		else:
			if forecast == null: return _fail("no forecast on %d" % level)
			if forecast != hud.forecast or forecast.get_canvas_layer_node() != battle.get_node("Actors").get_canvas_layer_node():
				return _fail("forecast must share the lawn plane with the actors")
			var label := forecast.get_node("NextBossName") as Label
			var kind := run.boss_for_level(next)
			if not label.text.contains(str(next)) or not label.text.contains(hud.BOSS_NAMES[kind]):
				return _fail("forecast does not use this run's boss on %d" % level)
			if hud.notice.get_rect().intersects(forecast.get_rect()) or not Rect2(Vector2.ZERO, hud.size).encloses(forecast.get_rect()):
				return _fail("forecast overlaps center notice or overflows")
			if label.get_minimum_size().x > label.size.x:
				return _fail("long name overflows forecast")
			_hover(forecast)
			await create_timer(0.54).timeout
			if not hud.hint.visible or hud.hint.title.text != label.text or hud.hint.body.text != hud.BOSS_TIPS[kind]:
				return _fail("incorrect reusable boss tooltip on %d" % level)
			if hud.hint.get_rect().intersects(forecast.get_rect()) or not Rect2(Vector2.ZERO, hud.size).encloses(hud.hint.get_rect()):
				return _fail("tooltip overlap or crop")
			if level in [8,11] and DisplayServer.get_name() != "headless":
				await RenderingServer.frame_post_draw
				if root.get_texture().get_image().save_png(folder.path_join("boss-preview-%02d.png" % level)) != OK:
					return _fail("screenshot")
			_hover(hud.cards[run.plant_loadout[0]])
			await _frames()
			if hud.hint.visible: return _fail("boss tooltip did not dismiss")
		battle.queue_free()
		await _frames()
	print("PASS: forecast order 10/20/30, exact boss tips, normal and boss levels, bounds and hover")
	quit()
