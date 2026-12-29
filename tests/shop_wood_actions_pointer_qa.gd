extends SceneTree
## Exercise actual Control hit-testing without an OS window or cursor.

func _initialize() -> void:
	call_deferred("_go")

func click(control: Control) -> void:
	var at := control.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = at
	root.push_input(motion, true)
	for down in [true,false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.position = at
		ev.pressed = down
		root.push_input(ev, true)
	await process_frame
	await process_frame

func owned(view, key: String):
	for row in view.owned:
		if row[2] == key: return row[0]
	return null

func ok(value: bool, label: String) -> bool:
	print(("PASS: " if value else "FAIL: ")+label)
	if not value: quit(1)
	return value

func _go() -> void:
	var tmp := OS.get_environment("TEMP").replace("\\","/").simplify_path()
	var app := OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	if not ok(app.get_base_dir() == tmp and app.get_file().begins_with("MintShopPointer-"),"isolated profile"): return

	root.size = Vector2i(1280,720)
	change_scene_to_file("res://scenes/title.tscn")
	await process_frame
	await process_frame
	current_scene.get_node("Stack/Play").pressed.emit()
	var game := current_scene
	var stage := game.get_node("Stage")
	stage.get_child(0).get_node("Yard2").pressed.emit()
	stage.get_child(0).get_node("NewCampaign").pressed.emit()
	stage.get_child(0).get_node("Bottom/Fill").pressed.emit()
	stage.get_child(0).get_node("Bottom/Start").pressed.emit()
	game.run.coins = 100
	game.run.passives = {"sharpshooter":"white"}
	game.run.base_item_slots=4
	game.run.add_item("lucky_coin","gold",2)
	game.run.add_item("shopping_catalog","blue")
	game.run.add_item("fertilizer","white")
	game._open_shop()
	await create_timer(1.0).timeout
	var view = game.shop_view
	view.state.offers.passives[0] = {"kind":"passive","id":"trade_genius","rarity":"blue","price":10}
	view.update_market(false)
	await process_frame
	await process_frame
	await click(view.market_cards.passives[0][0])
	if not ok(game.run.shop_sale_available,"same-shop market purchase enables selling"): return
	await click(owned(view,"sharpshooter"))
	if not ok(is_instance_valid(view.owned_actions) and view.owned_actions.get_child_count()==1,"passive ledger click shows sale plaque"): return
	await click(view.owned_actions.get_child(0))
	if not ok(not game.run.passives.has("sharpshooter"),"native sale plaque completes sale"): return
	await click(owned(view,"lucky_coin|gold"))
	if not ok(is_instance_valid(view.owned_actions) and view.owned_actions.get_child_count()==2,"bag item shows use and discard plaques"): return
	var coins_before: int = game.run.coins
	await click(view.owned_actions.get_child(0))
	if not ok(game.run.coins > coins_before and game.run.active_items["lucky_coin|gold"]==1,"native use awards coins and consumes one"): return
	await click(owned(view,"fertilizer|white"))
	if not ok(view.owned_actions.get_child(0).disabled,"fertilizer remains combat only"): return
	await click(view.owned_actions.get_child(1))
	if not ok(not game.run.active_items.has("fertilizer|white"),"discard plaque removes active item"): return
	await click(owned(view,"shopping_catalog|blue"))
	await click(view.owned_actions.get_child(0))
	if not ok(not game.run.active_items.has("shopping_catalog|blue") and view.catalog_count>0,"native catalog use replaces stock"): return
	quit(0)

