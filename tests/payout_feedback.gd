extends "res://tests/current_cooldown.gd"
## Nullable coin earnings are valid. Check the zero-result cue without changing the roll.
const ZERO_KEY := "lucky_coin|white"
const GOLD_KEY := "lucky_coin|gold"
const SUN_KEY := "sun_battery|gold"

func _test() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	var folder := out.replace("\\", "/").simplify_path()
	var user := ProjectSettings.globalize_path("user://").simplify_path().trim_suffix("/")
	if not folder.get_file().begins_with("MintWalk-") or user != folder.path_join("PVZ Mint Godot"):
		return _fail("unisolated profile")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800, 480) if args.has("small") else Vector2i(1200, 720)
	var run := MintRun.new(MintCatalog.from_baseline(), 91)
	run.level = 3
	run.coins = 140
	run.passives.prepared_bag = "gold"
	for key in [ZERO_KEY, GOLD_KEY, SUN_KEY]:
		if not run.add_item(key.get_slice("|", 0), key.get_slice("|", 1)): return _fail("initial inventory")
	world = MintBattle.new(run)
	world.waves.next_regular_ms = 45000.0
	world.next_sky = 45000.0
	await _open_field()
	var wallet: MintCoinReadout = stage.hud.wallet
	var zero_roll := RandomNumberGenerator.new()
	var zero_seed := -1
	for seed in 256:
		zero_roll.seed = seed
		if zero_roll.randi_range(0, 50) == 0:
			zero_seed = seed
			break
	if zero_seed < 0: return _fail("zero fixture")
	if not await _picture("idle"): return _fail("idle frame")
	run.rng.seed = zero_seed
	if not _item(ZERO_KEY, _point(Vector2i(5, 2))) or run.coins != 140 or run.active_items.has(ZERO_KEY):
		return _fail("zero payout and consumption")
	if not wallet.flights.is_empty() or wallet.total.text != "140": return _fail("no phantom coin or change to balance")
	stage._process(0.0)
	if not await _picture("zero"): return _fail("zero frame")
	if args.has("before"):
		if wallet.panel.visible: return _fail("baseline unexpectedly gives a zero result")
		print("PASS: zero roll consumed the item and was not acknowledged on-screen")
		await preload("res://tests/scene_cleanup.gd").finish(self, stage)
		quit()
		return
	if wallet.receipt.text != "0 金币" or not wallet.panel.visible: return _fail("zero result is not readable")
	for i in 8:
		stage.paused = true
		_step()
	if not wallet.panel.visible or world.now != 0.0: return _fail("paused receipt")
	stage.paused = false
	for i in 48: _step()
	if wallet.panel.visible: return _fail("zero result did not expire")
	_wait_for_item()
	var clone := RandomNumberGenerator.new()
	clone.state = run.rng.state
	var positive := clone.randi_range(50, 200)
	if not _item(GOLD_KEY, _point(Vector2i(6, 2))) or run.coins != 140 + positive or clone.state != run.rng.state:
		return _fail("positive payout changed or consumed extra RNG")
	if wallet.flights.size() != 1 or wallet.flights[0].amount != positive: return _fail("actual positive flight")
	for i in 5: _step()
	if not await _picture("gold-flight"): return _fail("flight frame")
	for i in 12: _step()
	var mark := wallet.delta_fx.get_child(0) as Label if wallet.delta_fx.get_child_count() > 0 else null
	if mark == null or mark.text != "+%d" % positive or not wallet.flights.is_empty():
		return _fail("positive receipt")
	await process_frame
	await process_frame
	if not await _picture("gold-receipt"): return _fail("receipt frame")
	_wait_for_item()
	var sun := world.sun
	if not _item(SUN_KEY, _point(Vector2i(4, 3))) or world.suns.size() != 8 or world.sun != sun or not run.active_items.is_empty():
		return _fail("battery activation")
	_step()
	if not await _picture("battery"): return _fail("battery frame")
	print("PASS: zero result, unchanged funds; positive flight and receipt; eight visible sunlight drops")
	await preload("res://tests/scene_cleanup.gd").finish(self, stage)
	quit()

func _wait_for_item() -> void:
	for tick in ceili(MintItems.ACTIVE_COOLDOWN_MS * 0.03) + 1:
		if MintItems.remaining_cooldown(world) <= 0.0: break
		_step()

func _step() -> void:
	stage._physics_process(1.0 / 30.0)
	stage._process(1.0 / 30.0)

func _picture(name: String) -> bool:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().save_png(out.path_join(name + ".png")) == OK
