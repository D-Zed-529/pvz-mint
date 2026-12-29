extends SceneTree
## Exercises the animated campaign payout, not just the standalone formula.

func _initialize() -> void:
	call_deferred("_run")

func _stage(game: Node) -> Node:
	return game.get_node("Stage").get_child(0)

func _run() -> void:
	var temp := OS.get_environment("TEMP").replace("\\", "/").simplify_path()
	var base := OS.get_environment("APPDATA").replace("\\", "/").simplify_path()
	if base.get_base_dir() != temp or not base.get_file().begins_with("MintWalk-"):
		return _fail("isolated APPDATA required")
	if ProjectSettings.globalize_path("user://").simplify_path().trim_suffix("/") != base.path_join("PVZ Mint Godot"):
		return _fail("not an isolated user://")
	var storage := MintBackyards.new()
	if FileAccess.file_exists(storage.yard_path(2)):
		return _fail("test slot is not fresh")
	Engine.time_scale = 4.0
	change_scene_to_file("res://scenes/title.tscn")
	await process_frame
	await process_frame
	current_scene.get_node("Stack/Play").pressed.emit()
	var game := current_scene
	_stage(game).get_node("Yard2").pressed.emit()
	_stage(game).get_node("NewCampaign").pressed.emit()
	_stage(game).get_node("Bottom/Fill").pressed.emit()
	_stage(game).get_node("Bottom/Start").pressed.emit()
	if game.mode != "game":
		return _fail("title to live battle")
	for example: Array in [
		["", 5000, 50],
		["white", 5000, 75],
		["blue", 5000, 100],
		["purple", 5000, 125],
		["gold", 5000, 150],
		["gold", 3000, 120],
		["gold", 126, 5],
		["gold", 24, 0],
		["gold", 0, 0],
	]:
		game.run.passives.clear()
		if example[0] != "" and not game.run.acquire_passive("sun_savings", example[0]):
			return _fail("unable to obtain " + example[0])
		game.run.level = 2
		game._new_battle(false)
		game.run.coins = 17
		game.battle.sun = example[1]
		game.battle.done = true
		game.battle_view.next_requested.emit(true)
		if not await _await_shop(game):
			return _fail("campaign did not enter the shop")
		var delta: int = game.run.coins - 17
		print("settlement ", example, ": actual=", delta)
		if delta != example[2]:
			return _fail("wrong animated payout for " + str(example))
		if int(game.battle.sun) != int(example[1]) % 25:
			return _fail("sun remainder changed")
	game.run.level = 2
	game._new_battle(false)
	game.run.coins = 17
	game.battle.sun = 5000
	game.battle.done = true
	game.battle_view.next_requested.emit(true)
	for i in range(500):
		if game.run.coins > 67 and int(game.settlement.get("in_flight", 0)) > 0:
			break
		await process_frame
	if game.run.coins <= 67 or int(game.settlement.get("in_flight", 0)) <= 0:
		return _fail("did not reach partially credited settlement")
	game.battle_view.pause_requested.emit()
	if game.modal == null:
		return _fail("cannot pause settlement")
	game.panel.get_child(1).pressed.emit()
	await process_frame
	await process_frame
	if int(storage.read(2).get("settlement", {}).get("credited", 0)) <= 50:
		return _fail("partial credit missing from saved checkpoint")
	current_scene.get_node("Stack/Continue").pressed.emit()
	game = current_scene
	_stage(game).get_node("Yard2").pressed.emit()
	_stage(game).get_node("ResumeCampaign").pressed.emit()
	if not await _await_shop(game) or game.run.coins != 167:
		return _fail("restored settlement double-credited or lost coins")
	print("PASS: all sun tiers, limited sun, isolated mid-animation save/resume")
	quit()

func _await_shop(game: Node) -> bool:
	for i in range(500):
		if game.mode == "shop":
			return true
		await process_frame
	return false

func _fail(reason: String) -> void:
	printerr("FAIL: ", reason)
	quit(1)
