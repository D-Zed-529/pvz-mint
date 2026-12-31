extends SceneTree
## Native title / backyard / battle entry, quiet deaths and unaffected item payouts.
var failed := false
func _initialize() -> void:
	call_deferred("_run")

func _ok(value: bool, message: String) -> bool:
	if not value:
		failed = true
		printerr("FAIL: ", message)
		quit(1)
	return value

func _frames(count: int) -> void:
	for i in count: await process_frame

func _stage(game: Node) -> Node:
	return game.get_node("Stage").get_child(0)

func _run() -> void:
	var app := OS.get_environment("APPDATA").replace("\\", "/").simplify_path()
	var temp := OS.get_environment("TEMP").replace("\\", "/").simplify_path()
	var actual := ProjectSettings.globalize_path("user://").replace("\\", "/").simplify_path().trim_suffix("/")
	if not _ok(app.get_base_dir() == temp and app.get_file().begins_with("MintQuietCoin-") and actual == app.path_join("PVZ Mint Godot"), "use isolated APPDATA"): return
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1200, 720)
	change_scene_to_file("res://scenes/title.tscn")
	await _frames(6)
	current_scene.get_node("Stack/Play").pressed.emit()
	var game: Variant = current_scene
	_stage(game).get_node("Yard2").pressed.emit()
	_stage(game).get_node("NewCampaign").pressed.emit()
	_stage(game).get_node("Bottom/Fill").pressed.emit()
	_stage(game).get_node("Bottom/Start").pressed.emit()
	await _frames(5)
	if not _ok(game.mode == "game" and game.run.level == 1, "campaign entry"): return
	var b: MintBattle = game.battle
	b.next_sky = 40000.0
	b.waves.next_regular_ms = 40000.0
	var v: Variant = game.battle_view
	v.set_physics_process(false)
	var wallet: Variant = v.hud.wallet
	var coins := b.run.coins
	b.add_plant("peashooter", Vector2i(3, 2))
	var z := b.add_zombie(2, "normal", false)
	z.x = 625.0
	await _frames(3)
	if not _ok(v.art.peeks.has(z.get_instance_id()), "ready death visual"): return
	b.hit(z, z.life + 1.0, "pea")
	b._collect_deaths()
	if not _ok(b.run.coins == coins + 1 and b.zombies_defeated == 1, "exact +1 economy"): return
	if not _ok(v.art.peeks[z.get_instance_id()].get("puppet_head_pop", false), "pea still uses head fall"): return
	b.now += 120.0
	await _frames(8)
	if not _ok(wallet.flights.is_empty() and not v.art.scatter_batches.has("credit"), "death emitted field coin feedback"): return
	if not _ok(wallet.delta_fx.get_child_count() == 1 and wallet.delta_fx.get_child(0).text == "+1", "one quiet +1 at wallet"): return
	if not _ok(wallet.emblem.scale == Vector2.ONE and wallet.emblem.modulate == Color.WHITE, "wallet flashed on routine kill"): return
	var label: Label = wallet.delta_fx.get_child(0)
	if not _ok(label.modulate.a > 0.0 and label.modulate.a <= 0.64 and label.get_global_rect().end.y <= wallet.base.get_global_rect().position.y, "quiet amount alpha/geometry"): return
	if OS.get_cmdline_user_args().has("capture"):
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		if not _ok(image.save_png(app.path_join("quiet-kill-coins.png")) == OK, "screen capture"): return
		image.get_region(Rect2i(1006, 580, 194, 140)).save_png(app.path_join("quiet-kill-coins-wallet.png"))
	b.run.passives["coin_expert"] = "purple"
	b.magnet_until = b.now + 5000.0
	var second := b.add_zombie(0, "conehead", false)
	second.x = 575.0
	second.reward_multiplier = 1.5
	var expected := int((second.coin + 1) * 1.5) * 2
	await _frames(2)
	b.hit(second, second.life + 1.0, "pea")
	b._collect_deaths()
	b.run.passives.erase("coin_expert")
	b.magnet_until = b.now
	var zero := b.add_zombie(4, "normal", false)
	zero.coin = 0
	b.hit(zero, zero.life + 1.0, "pea")
	b._collect_deaths()
	await _frames(3)
	if not _ok(b.run.coins == coins + 1 + expected and wallet.flights.is_empty() and not v.art.scatter_batches.has("credit"), "reward multipliers/zero bypass altered"): return
	if not _ok(wallet.delta_fx.get_children().any(func(node: Node) -> bool: return node.get_meta("amount") == expected), "modified gain did not reach wallet"): return
	if not _ok(not wallet.delta_fx.get_children().any(func(node: Node) -> bool: return node.get_meta("amount") == 0), "zero reward showed a delta"): return
	b.run.add_item("lucky_coin", "gold")
	var before := b.run.coins
	if not _ok(MintItems.activate_in_battle(b, "lucky_coin|gold", Vector2(500.0, 440.0)), "legitimate item payout unavailable"): return
	if not _ok(b.run.coins - before >= 50 and wallet.flights.size() == 1 and v.art.scatter_batches.has("credit"), "legitimate item presentation was removed"): return
	await preload("res://tests/scene_cleanup.gd").finish(self,game)
	print("PASS title/yard battle; quiet +1 HUD only; head-drop unchanged; +", expected, " with passive/multiplier/magnet; zero skipped; item flight intact")
	quit()
