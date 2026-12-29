extends SceneTree

var folder: String

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	folder = args[0]
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800, 480) if args.has("small") else Vector2i(1200, 720)
	var run := MintRun.new(MintCatalog.from_baseline(), 67)
	run.coins = 104
	var model := MintBattle.new(run)
	model.next_sky = 45000.0
	model.waves.next_regular_ms = 45000.0
	model.add_plant("sunflower", Vector2i(1, 2))
	model.add_plant("wallnut", Vector2i(5, 0))
	var view = load("res://scenes/battle.tscn").instantiate()
	view.state = model
	root.add_child(view)
	var wallet: MintCoinReadout = view.hud.wallet
	if not await _capture("coins-open"): return _fail("original balance")
	run.add_item("lucky_coin", "gold")
	if not MintItems.activate_in_battle(model, "lucky_coin|gold", Vector2(703.0, 415.0)):
		return _fail("real item payout")
	var initial_award := run.coins - 104
	if initial_award < 50 or wallet.flights.size() != 1:
		return _fail("lucky coin still starts one flight")
	await create_timer(0.13).timeout
	if run.coins != 104 + initial_award or wallet.total.text != "104" or wallet.delta_fx.get_child_count() > 0:
		return _fail("actual coins are immediately available, visible counter waits for the token")
	if not await _capture("coin-flying"): return _fail("coin arc")
	view.paused = true
	var frozen: Vector2 = wallet.flights[0].icon.position
	await create_timer(0.20).timeout
	if wallet.flights[0].icon.position != frozen or wallet.total.text != "104":
		return _fail("battle pause freezes the pose and presentation")
	view.paused = false
	if not await _until(func() -> bool: return _amounts(wallet).has(initial_award)):
		return _fail("the badge appears exactly when the token arrives")
	if wallet.delta_fx.get_child(0).get_global_rect().intersects(wallet.total.get_global_rect()) or not await _capture("coin-arrival"):
		return _fail("receipt stays separate from the roll")
	var batch := 0
	var marks: Array[int] = []
	model.magnet_until = model.now + 6000.0
	for i in 9:
		var unit := _enemy(model, i % 5, 226.0 + 62.0 * i, "conehead" if i % 3 == 0 else "normal")
		batch += unit.coin * 2
		marks.append(unit.coin * 2)
		model.hit(unit, unit.life + 1.0, "pea")
	if not await _until(func() -> bool: return _amounts(wallet).slice(-marks.size()) == marks):
		return _fail("all regular kills show separate signed amounts")
	if not wallet.flights.is_empty() or run.coins != 104 + initial_award + batch:
		return _fail("exact batched death rewards without flights")
	if not await _capture("coins-burst-arrival"): return _fail("joined receipt")
	if not await _until(func() -> bool: return wallet.total.text == str(run.coins) and wallet.delta_fx.get_child_count() == 0):
		return _fail("rolling total settles; temporary receipt disappears")
	var checkpoint := MintCheckpoint.restore(run.catalog, MintCheckpoint.pack(model))
	if checkpoint.run.coins != run.coins or not await _capture("coins-settled"):
		return _fail("independent saved balance keeps the exact number")
	root.remove_child(view)
	view.queue_free()
	var market := MintIntermission.new(run)
	var shop = load("res://scenes/shop.tscn").instantiate()
	shop.state = market
	root.add_child(shop)
	await process_frame
	var listing: Array = shop.market_cards.passives[0]
	var before := run.coins
	var price := int(listing[1].price)
	shop._buy(listing[1], listing[0])
	if run.coins != before - price or shop.get_node("Wallet/Coins").text == str(run.coins):
		return _fail("shop still takes the correct payment")
	await create_timer(0.40).timeout
	if shop.get_node("Wallet/Coins").text != str(run.coins) or not await _capture("coins-shop"):
		return _fail("original shop wallet still rolls to the paid total")
	print("PASS: lucky coin flight/receipt and pause, quiet batch of regular defeats and magnet rewards, saved balance and shop roll")
	quit()

func _amounts(wallet: MintCoinReadout) -> Array[int]:
	var result: Array[int] = []
	for label in wallet.delta_fx.get_children(): result.append(int(label.get_meta("amount")))
	return result

func _enemy(world: MintBattle, row: int, x: float, id: String) -> MintZombie:
	var z := world.add_zombie(row, id, false)
	z.x = x
	return z

func _until(predicate: Callable) -> bool:
	for i in 160:
		if predicate.call(): return true
		await process_frame
	return false

func _capture(name: String) -> bool:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().save_png(folder.path_join(name + ".png")) == OK

func _fail(reason: String) -> void:
	printerr("FAIL: " + reason)
	quit(1)
