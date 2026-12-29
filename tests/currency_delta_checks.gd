extends SceneTree
## Real title/battle/shop nodes; use isolated APPDATA to avoid changing personal slots.

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var profile := OS.get_environment("APPDATA").replace("\\", "/").simplify_path()
	if not profile.get_file().begins_with("MintEliteHUD-"):
		return _fail("isolated APPDATA required")
	root.size = Vector2i(800, 480) if OS.get_cmdline_user_args().has("small") else Vector2i(1200, 720)
	change_scene_to_file("res://scenes/title.tscn")
	await process_frame
	await process_frame
	current_scene.get_node("Stack/Play").pressed.emit()
	var game = current_scene
	var stage: Node = game.get_node("Stage")
	stage.get_child(0).get_node("Yard2").pressed.emit()
	stage.get_child(0).get_node("NewCampaign").pressed.emit()
	stage.get_child(0).get_node("Bottom/Fill").pressed.emit()
	stage.get_child(0).get_node("Bottom/Start").pressed.emit()
	if game.mode != "game": return _fail("title to actual battle")
	var view = game.battle_view
	var state: MintBattle = view.state
	var hud = view.hud
	var wallet: MintCoinReadout = hud.wallet
	var run_state: MintRun = state.run
	state.next_sky = 90000.0
	state.waves.next_regular_ms = 90000.0
	if not _amounts(hud.sun_delta_fx).is_empty() or not _amounts(wallet.delta_fx).is_empty():
		return _fail("opening balances do not animate as earnings")
	var tile := Vector2i(1, 2)
	var cost := state.card_cost("sunflower")
	if not state.plant_seed("sunflower", tile) or state.plant_seed("sunflower", tile):
		return _fail("actual purchase and invalid repeat")
	if _amounts(hud.sun_delta_fx) != [-cost]:
		return _fail("exact sun spending once despite blocked attempt")
	for value in [25, 50]:
		var token := state.spawn_sun(Vector2(300, 290), 290.0, value)
		token.state = "collecting"
	state._update_suns(100.0, Vector2.ZERO)
	if _amounts(hud.sun_delta_fx) != [-cost, 25, 50] or state.collected_sun != 75:
		return _fail("two solar arrivals on one tick do not merge")
	state.sun += 25
	state.sun -= 25
	if _amounts(hud.sun_delta_fx) != [-cost, 25, 50, 25, -25]:
		return _fail("same-frame net zero is still two actual changes")
	var wanted: Array[int] = [-2, 2]
	run_state.coins -= 2
	run_state.coins += 2
	view._process(0.0)
	if _amounts(wallet.delta_fx) != wanted:
		return _fail("two simultaneous direct coin changes both emit")
	for i in 9:
		var z := state.add_zombie(i % 5, "normal" if i % 2 == 0 else "conehead", false)
		z.x = 610.0 + i * 20.0
		wanted.append(run_state.kill_coin_reward(z.coin))
		state.hit(z, z.life + 1.0, "pea")
	state._collect_deaths()
	view._process(0.0)
	if wallet.flights.size() != MintCoinReadout.BUNDLE_LIMIT or _amounts(wallet.delta_fx).size() != 2:
		return _fail("pending coin arcs do not announce premature arrivals")
	state.now += MintCoinReadout.FLIGHT_MS + 1.0
	view._process(0.0)
	if not wallet.flights.is_empty() or _amounts(wallet.delta_fx) != wanted:
		return _fail("all nine defeat earnings remain independent when their art is bundled")
	# A zero-value item gives only its existing zero acknowledgement.
	wallet.acknowledge_empty_roll(state.now)
	view._process(0.0)
	if not wallet.panel.visible or _amounts(wallet.delta_fx) != wanted:
		return _fail("zero payout has no signed event")
	# See a label in the right place with a positive alpha, then all labels expire.
	for i in 10: await process_frame
	var sun_line: Label = hud.sun_delta_fx.get_child(0)
	var first_coin_line: Label = wallet.delta_fx.get_child(0)
	if sun_line.modulate.a <= 0.0 or first_coin_line.modulate.a <= 0.0:
		return _fail("visible effect, not just a recorded event")
	if sun_line.get_global_rect().end.y > hud.sun.get_global_rect().position.y + 1.0:
		return _fail("first sunlight delta must fit above the sunlight balance")
	if first_coin_line.get_global_rect().end.y > wallet.total.get_global_rect().position.y:
		return _fail("first coin delta must fit above the gold balance")
	for i in 180: await process_frame
	if not _amounts(hud.sun_delta_fx).is_empty() or not _amounts(wallet.delta_fx).is_empty():
		return _fail("transient numerals expire")
	run_state.coins = 350
	game._open_shop()
	var shop = game.shop_view
	if not _amounts(shop.coin_delta_fx).is_empty():
		return _fail("shop opening balance does not play a delta")
	var first: Array = shop.market_cards.passives[0]
	var price := run_state.shop_purchase_price(first[1])
	shop._buy(first[1], first[0])
	shop._buy(first[1], first[0])
	if run_state.coins != 350 - price or _amounts(shop.coin_delta_fx) != [-price]:
		return _fail("shop purchase posts one exact delta, sold stock never posts")
	var refresh := run_state.refresh_cost()
	shop._refresh()
	if _amounts(shop.coin_delta_fx) != [-price, -refresh]:
		return _fail("paid refresh posts exact delta")
	run_state.free_refreshes = 1
	shop._refresh()
	if _amounts(shop.coin_delta_fx) != [-price, -refresh]:
		return _fail("free refresh posts no delta")
	# No victory simulation needed for checking the nonmodal 15/25 badge and visual tint.
	run_state.level = 15
	for fixture in 100:
		run_state.rng.seed = fixture
		if run_state.elite_for_level() == "overcast": break
	game._new_battle(false)
	view = game.battle_view
	if view.state.elite_id != "overcast" or view.hud.elite_badge == null or game.modal != null:
		return _fail("later elite shows a hover badge without popup")
	if view.art.modulate == Color.WHITE or view.hud.modulate != Color.WHITE:
		return _fail("overcast affects field, not unrelated controls")
	if view.hud.elite_badge.get_global_rect().intersects(view.hud.forecast.get_global_rect()):
		return _fail("elite sign and boss forecast must be separate")
	view.hud.elite_badge.mouse_entered.emit()
	for i in 35: await process_frame
	if not view.hud.hint.visible or not view.hud.hint.body.text.contains("5%"):
		return _fail("the hover badge explains the current modifier")
	print("PASS: live title, paid/blocked spend, same-frame drops, nine independent coin credits, conditionally null results, shop roll, stage-15 hover and tint")
	quit()

func _amounts(layer: Control) -> Array[int]:
	var out: Array[int] = []
	for marker: Node in layer.get_children():
		out.append(int(marker.get_meta("amount", 0)))
	return out

func _fail(reason: String) -> void:
	printerr("FAIL: " + reason)
	quit(1)
