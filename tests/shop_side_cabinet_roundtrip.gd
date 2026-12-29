extends SceneTree
# Title -> backyard -> staged settlement -> real shop -> save -> same backyard.
func _initialize() -> void:
	call_deferred("_run")

func _stage(game: Node) -> Node:
	return game.get_node("Stage").get_child(0)
func _run() -> void:
	var temp := OS.get_environment("TEMP").replace("\\","/").simplify_path()
	var base := OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	if base.get_base_dir()!=temp or not base.get_file().begins_with("MintWalk-"):
		return _fail("isolated APPDATA required")
	if ProjectSettings.globalize_path("user://").simplify_path().trim_suffix("/") != base.path_join("PVZ Mint Godot"):
		return _fail("not an isolated user://")
	var storage := MintBackyards.new()
	if FileAccess.file_exists(storage.yard_path(2)): return _fail("not a fresh slot")
	change_scene_to_file("res://scenes/title.tscn")
	await process_frame
	await process_frame
	current_scene.get_node("Stack/Play").pressed.emit()
	var game := current_scene
	if game.mode != "yards": return _fail("yards")
	_stage(game).get_node("Yard2").pressed.emit()
	if game.mode != "yard": return _fail("yard 2 page")
	_stage(game).get_node("NewCampaign").pressed.emit()
	if game.mode != "seeds": return _fail("seed bench")
	_stage(game).get_node("Bottom/Fill").pressed.emit()
	_stage(game).get_node("Bottom/Start").pressed.emit()
	if game.mode != "game": return _fail("first battle")
	game.battle.sun = 0
	game.battle_view.next_requested.emit(true)
	if game.mode != "reward": return _fail("staged level 1 settlement")
	game.run.acquire_passive("supermarket", "gold")
	_stage(game).advanced.emit()
	if game.mode != "game" or game.run.level != 2: return _fail("next battle")
	game.battle.sun = 0
	game.run.coins = 600
	game.battle_view.next_requested.emit(true)
	if game.mode != "shop": return _fail("staged level 2 settlement")
	var shop = game.shop_view
	if shop.market_cards.passives.size() != 7 or shop.market_cards.items.size() != 7: return _fail("expanded shop")
	var passive: Array = shop.market_cards.passives[6]
	passive[0].secondary_pressed.emit()
	var active: Array = shop.market_cards.items[6]
	active[0].pressed.emit()
	if not active[0].sold or not passive[0].locked: return _fail("purchase and lock")
	var before := MintCheckpoint.pack(game.battle, game.shop).duplicate(true)
	shop.pause_requested.emit()
	if not shop.suspended or game.modal == null: return _fail("shop pause")
	game.panel.get_child(1).pressed.emit()
	await process_frame
	await process_frame
	var saved: Dictionary = storage.read(2)
	if saved != before: return _fail("saved expanded shop state")
	current_scene.get_node("Stack/Continue").pressed.emit()
	game = current_scene
	_stage(game).get_node("Yard2").pressed.emit()
	_stage(game).get_node("ResumeCampaign").pressed.emit()
	if game.mode != "shop": return _fail("reopened expanded shop")
	shop = game.shop_view
	if shop.market_cards.items.size() != 7 or shop.market_cards.passives.size() != 7: return _fail("reopened slots")
	if not shop.market_cards.passives[6][0].locked or not shop.market_cards.items[6][0].sold: return _fail("reopened purchase/lock")
	shop.get_node("Buttons/Next").pressed.emit()
	if game.mode != "game" or game.run.level != 3: return _fail("level 3 continuity")
	print("PASS: title/backyard, staged two settlements, expanded shop, buy, lock, isolated save/reload, continue to level 3")
	quit()

func _fail(s: String) -> void:
	printerr("FAIL: ", s)
	quit(1)
