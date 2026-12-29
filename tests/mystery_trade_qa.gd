extends SceneTree
## Isolated native entry-point regression: title -> yard -> battle -> reward.
## Forced victory and RNG are fixtures, not a natural campaign playthrough.
const BOOT := "res://scenes/title.tscn"

func _initialize() -> void:
	call_deferred("_run")

func _must(value: bool, reason: String) -> bool:
	if not value:
		printerr("FAIL: ", reason)
		quit(1)
	return value

func _stage(game: Node) -> Node:
	return game.get_node("Stage").get_child(0)

func _enter(resume: bool) -> Node:
	current_scene.get_node("Stack/Continue" if resume else "Stack/Play").pressed.emit()
	var game := current_scene
	_stage(game).get_node("Yard2").pressed.emit()
	if resume:
		_stage(game).get_node("ResumeCampaign").pressed.emit()
	else:
		_stage(game).get_node("NewCampaign").pressed.emit()
		_stage(game).get_node("Bottom/Fill").pressed.emit()
		_stage(game).get_node("Bottom/Start").pressed.emit()
	return game

func _reopen(game: Node) -> Node:
	game._go_title()
	await process_frame
	await process_frame
	return _enter(true)

func _force_roll(game: Node, success: bool) -> void:
	var picker := RandomNumberGenerator.new()
	for seed in range(10000):
		picker.seed = seed
		var before := picker.state
		if (picker.randf() < MintMysteryTrade.chance(game.run.level, game.run.mystery_trade_anchor)) == success:
			game.run.rng.state = before
			return

func _win(game: Node) -> void:
	game.battle.sun = 0
	game.battle.done = true
	game.battle_view.next_requested.emit(true)

func _wait_mode(game: Node, expected: String) -> bool:
	for frame in 100:
		if game.mode == expected: return true
		await process_frame
	return false

func _catalog_invariants(catalog: MintCatalog) -> bool:
	var valid_stages := {11:0.02, 13:0.04, 17:0.08, 19:0.10, 21:0.12, 23:0.14, 27:0.18, 29:0.20}
	for stage in range(1,31):
		if not _must(is_equal_approx(MintMysteryTrade.chance(stage), valid_stages.get(stage, 0.0)), "probability schedule stage %d" % stage): return false
	# Verify that once Mystery Trade appears (e.g. at L17), the next eligible stage (L19) resets to 2%.
	if not _must(is_equal_approx(MintMysteryTrade.chance(19, MintMysteryTrade.next_eligible_stage(17)), 0.02), "reset to 2% after trigger"): return false
	if not _must(is_equal_approx(MintMysteryTrade.chance(21, MintMysteryTrade.next_eligible_stage(17)), 0.04), "climb from 2% after trigger"): return false
	for seed in range(20):
		var run := MintRun.new(catalog, seed)
		run.level = 17
		run.passives = {"coin_expert":"white", "sun_collector":"blue", "fast_pea_card":"purple", "prepared_choice":"gold"}
		run.coins = 0
		var trade := MintMysteryTrade.new(run)
		if not _must(trade.rows.size() == 3, "could not produce three rows on seed %d" % seed): return false
		if not _must(trade._all_subsets_valid(trade.rows), "uncertified subset seed %d" % seed): return false
		var unique := {}
		for row in trade.rows:
			var a: String = row.left.id
			var b: String = row.right.id
			if not _must(not unique.has(a) and not unique.has(b), "pair repeats another row's source/target"): return false
			unique[a] = true
			unique[b] = true
		for mask in range(8):
			var copy := MintRun.new(catalog, seed)
			copy.load_dict(run.to_dict())
			copy.rng.state = run.rng.state
			var restored := MintMysteryTrade.new(copy, trade.to_dict())
			for index in range(3):
				if mask & (1 << index): restored.toggle(index)
			if not _must(restored.claim() and not restored.claim(), "subset or duplicate confirm seed=%d mask=%d" % [seed, mask]): return false
			for index in range(3):
				var row: Dictionary = trade.rows[index]
				if mask & (1 << index):
					if not _must(copy.has_passive(row.right.id), "target absent"): return false
				elif not _must(copy.passives.get(row.left.id, "") == row.left.rarity, "unselected ability changed"): return false
	# A dependency and an unapproved gold talent must not be silently spent.
	var gated := MintRun.new(catalog, 17)
	gated.passives = {"butter_time":"purple", "zombie_cooking":"gold"}
	var bad := MintMysteryTrade.new(gated, {"rows":[{"left":{"id":"butter_time","rarity":"purple"},"right":{"id":"coin_expert","rarity":"purple"}}]})
	bad.toggle(0)
	if not _must(not bad.claim() and gated.has_passive("butter_time"), "dependent cooking loss allowed"): return false
	gated.apply_wisdom({})
	gated.passives = {"coin_expert":"purple"}
	var locked := MintMysteryTrade.new(gated, {"rows":[{"left":{"id":"coin_expert","rarity":"purple"},"right":{"id":"alloy_watermelon","rarity":"gold"}}]})
	locked.toggle(0)
	if not _must(not locked.claim() and gated.has_passive("coin_expert"), "wisdom bypass"): return false
	var alloy := MintRun.new(catalog, 18)
	alloy.passives = {"splash_watermelon":"purple"}
	alloy.plant_loadout = ["watermelon"]
	var alloy_offer := MintMysteryTrade.new(alloy, {"rows":[{"left":{"id":"splash_watermelon","rarity":"purple"},"right":{"id":"alloy_watermelon","rarity":"gold"}}]})
	alloy_offer.toggle(0)
	if not _must(alloy_offer.claim() and alloy.has_passive("alloy_watermelon") and alloy.alloy_splash_retired and not alloy.has_passive("splash_watermelon"), "native alloy retirement omitted"): return false
	return true

func _run() -> void:
	var base := OS.get_environment("APPDATA").replace("\\", "/").simplify_path()
	var parent := OS.get_environment("TEMP").replace("\\", "/").simplify_path()
	if not _must(base.get_base_dir() == parent and base.get_file().begins_with("MintWalk-mystery-qa-"), "isolated APPDATA required"): return
	var user := ProjectSettings.globalize_path("user://").simplify_path().trim_suffix("/")
	if not _must(user == base.path_join("PVZ Mint Godot"), "wrong user directory"): return
	Engine.time_scale = 3.0
	change_scene_to_file(BOOT)
	await process_frame
	await process_frame
	var game := _enter(false)
	if not _must(game.mode == "game", "title/yard entry failed"): return
	if not _catalog_invariants(game.run.catalog): return
	game.run.passives = {"coin_expert":"white", "sun_collector":"blue", "fast_pea_card":"purple"}
	game.run.level = 11
	game._new_battle(false)
	_force_roll(game, true)
	_win(game)
	if not _must(await _wait_mode(game, "mystery"), "forced odd-level mystery did not replace reward"): return
	var view: Node = _stage(game)
	if not _must(view.state.rows.size() == 3 and view.row_buttons.size() == 3, "three visible rows missing"): return
	var painted := view.find_child("CollectorPainting", true, false) as TextureRect
	if not _must(painted != null and painted.texture.resource_path == "res://assets/ui/mystery_collector.png" and painted.texture.get_size() == Vector2(768,512), "actual imported collector picture missing"): return
	var source := view.row_buttons[0][0] as Button
	source.mouse_entered.emit()
	if not _must(view.tip.visible and view.tip.source == source and not view.tip.description.text.is_empty(), "reused hover tooltip not displayed"): return
	source.mouse_exited.emit()
	if not _must(not view.tip.visible, "hover tooltip not hidden"): return
	view.switches[0].pressed.emit()
	view.switches[2].pressed.emit()
	var remembered: Dictionary = view.state.to_dict()
	var coins: int = game.run.coins
	var old_passives: Dictionary = game.run.passives.duplicate()
	var old_rng: int = game.run.rng.state
	game = await _reopen(game)
	if not _must(game.mode == "mystery", "yard restore rerolled encounter"): return
	view = _stage(game)
	if not _must(view.state.to_dict() == remembered and game.run.rng.state == old_rng, "save did not preserve rows/choices/RNG"): return
	view.switches[0].pressed.emit()
	view.switches[2].pressed.emit()
	view.confirm.pressed.emit()
	if not _must(game.mode == "game" and game.run.level == 12 and game.run.passives == old_passives and game.run.coins == coins, "zero-selection confirmation lost currency or passives"): return
	game.run.level = 13
	game._new_battle(false)
	_force_roll(game, true)
	_win(game)
	if not _must(await _wait_mode(game, "mystery"), "second forced encounter missing"): return
	view = _stage(game)
	view.switches[0].pressed.emit()
	view.switches[2].pressed.emit()
	var selected := [view.state.rows[0], view.state.rows[2]]
	view.confirm.pressed.emit()
	if not _must(game.mode == "game" and game.run.level == 14, "multi-exchange did not advance"): return
	for row: Dictionary in selected:
		if not _must(game.run.has_passive(row.right.id), "selected exchange not applied"): return
	game.run.level = 17
	game._new_battle(false)
	_force_roll(game, false)
	_win(game)
	if not _must(await _wait_mode(game, "reward"), "miss did not preserve ordinary reward"): return
	var normal: Node = _stage(game)
	if not _must(not normal.state.offers.is_empty(), "ordinary reward missing offers"): return
	normal.cards.front().pressed.emit()
	var ordinary: Dictionary = normal.state.to_dict()
	game = await _reopen(game)
	if not _must(game.mode == "reward" and game.reward.to_dict() == ordinary, "ordinary reward chance/candidates/selection were rerolled"): return
	# The shared import includes both newly introduced passive badge assets.
	if not _must(load("res://scripts/ui/materials.gd").emblem("passive","butter_splash") != null and load("res://scripts/ui/materials.gd").emblem("passive","explosive_wallnut") != null, "new passive art unresolved"): return
	print("MYSTERY TRADE OK: exact probabilities, 160 subset transactions, wisdom/dependency/alloy, native title/yard reward, hover, optional exchange, deterministic resume, ordinary reward fallback.")
	quit(0)

