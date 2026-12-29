extends SceneTree
## Captures the actual title -> backyard -> seed -> elite battle/reward route.
func _initialize() -> void:
	root.mode = Window.MODE_WINDOWED
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	root.position = Vector2i(-16000, -16000)
	call_deferred("_run")

func _run() -> void:
	var app := OS.get_environment("APPDATA").replace("\\", "/").simplify_path()
	if not app.get_file().begins_with("MintWalk-") or FileAccess.file_exists(MintBackyards.new().yard_path(2)):
		printerr("Requires a new isolated APPDATA folder")
		quit(1)
		return
	var folder := ProjectSettings.globalize_path("res://captures/art-review/elite-campaign")
	DirAccess.make_dir_recursive_absolute(folder)
	change_scene_to_file("res://scenes/title.tscn")
	await _frames(3)
	current_scene.get_node("Stack/Play").pressed.emit()
	var game := current_scene
	game.get_node("Stage").get_child(0).get_node("Yard2").pressed.emit()
	game.get_node("Stage").get_child(0).get_node("NewCampaign").pressed.emit()
	game.get_node("Stage").get_child(0).get_node("Bottom/Fill").pressed.emit()
	game.get_node("Stage").get_child(0).get_node("Bottom/Start").pressed.emit()
	for width in [800, 1200]:
		root.size = Vector2i(width, width * 3 / 5)
		await _frames(8)
		for offset in range(1, 100):
			game.run.rng.seed = offset
			if game.run.elite_for_level(5) == "chaos": break
		game.run.coins = 128
		game.run.level = 5
		game.run.elite_intro_seen = false
		game._new_battle(false)
		await create_timer(0.35).timeout
		await _record(folder, width, "intro")
		var dialog: Control = game.modal.get_node("EliteIntro")
		dialog.get_node("Condition").mouse_entered.emit()
		await create_timer(0.52).timeout
		await _record(folder, width, "intro-hover")
		dialog.get_node("Confirm").pressed.emit()
		for stage in [5, 15, 25]:
			if stage != 5:
				game.run.level = stage
				game._new_battle(false)
			game.battle.done = true
			game.battle.sun = 0
			game.battle_view.next_requested.emit(true)
			await create_timer(0.28).timeout
			await _record(folder, width, "coins-%02d" % stage)
			var coin_piles: Array[Node] = game.get_node("Stage/EliteCoins/Pile").get_children()
			coin_piles[0].mouse_entered.emit()
			await create_timer(0.27).timeout
			if stage == 25: await _record(folder, width, "coins-flight")
			await create_timer(0.26).timeout
			if stage == 25: await _record(folder, width, "coins-plus")
			for index in range(1, coin_piles.size()):
				coin_piles[index].mouse_entered.emit()
			await create_timer(1.98).timeout
			if stage == 5: await _record(folder, width, "purple")
	print("ELITE CAMPAIGN CAPTURES ", folder)
	quit()

func _record(folder: String, width: int, stem: String) -> void:
	await RenderingServer.frame_post_draw
	var bitmap := root.get_texture().get_image()
	var status := bitmap.save_png(folder.path_join("%d-%s.png" % [width, stem]))
	print("capture ", width, " ", stem, ": ", bitmap.get_size(), " status=", status)

func _frames(n: int) -> void:
	for i in n: await process_frame
