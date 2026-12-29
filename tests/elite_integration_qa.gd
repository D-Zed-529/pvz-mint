extends SceneTree
## Independent headless smoke: real title, profile, stages, hover handlers and reload.
## Victory events are staged deliberately; this is not a natural combat playthrough.

const COIN_BASE := 41
const ELITES := [5, 15, 25]
const BOOT := "res://scenes/title.tscn"
var failure := ""
var catalog_backup: Dictionary

func _initialize() -> void:
	call_deferred("_run")

func _must(condition: bool, reason: String) -> bool:
	if not condition:
		failure = reason
		printerr("FAIL: ", reason)
		quit(1)
	return condition

func _stage(game: Node) -> Node:
	return game.get_node("Stage").get_child(0)

func _wait_for(check: Callable, frames := 260) -> bool:
	for i in frames:
		if check.call(): return true
		await process_frame
	return false

func _enter(index: int, resume: bool) -> Node:
	var title := current_scene
	var entry := "Stack/Continue" if resume else "Stack/Play"
	title.get_node(entry).pressed.emit()
	var game := current_scene
	_stage(game).get_node("Yard%d" % index).pressed.emit()
	if resume:
		_stage(game).get_node("ResumeCampaign").pressed.emit()
	else:
		_stage(game).get_node("NewCampaign").pressed.emit()
		_stage(game).get_node("Bottom/Fill").pressed.emit()
		_stage(game).get_node("Bottom/Start").pressed.emit()
	return game

func _reopen(game: Node, index: int) -> Node:
	game._go_title()
	await process_frame
	await process_frame
	return _enter(index, true)

func _hover(game: Node, indices: Array) -> bool:
	var pile := _stage(game).get_node_or_null("Pile")
	if not _must(pile != null, "missing coin pile"): return false
	for index in indices:
		var coin := pile.get_node_or_null("Coins%d" % index)
		if not _must(coin is BaseButton, "missing hoverable coin %s" % index): return false
		if "--native-hover" in OS.get_cmdline_user_args():
			_move(Vector2(10, 3))
			_move(coin.get_global_rect().get_center())
		else:
			coin.mouse_entered.emit()
	return true

func _move(point: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = point
	root.push_input(event, true)

func _piles(game: Node) -> int:
	var pile := _stage(game).get_node_or_null("Pile")
	if pile == null: return -1
	var count := 0
	for child in pile.get_children():
		if child is BaseButton and str(child.name).begins_with("Coins"):
			count += 1
	return count

func _known_ids(game: Node) -> Array:
	var offers := []
	for card: Dictionary in game.reward.offers:
		offers.append(card.id)
	return offers

func _narrow_purple_pool(run: MintRun, keep: Array) -> void:
	var book := catalog_backup.duplicate(true)
	for id: String in book:
		var item: Dictionary = book[id]
		var index: int = item.rarities.find("purple")
		if index < 0 or id in keep: continue
		item.rarities.remove_at(index)
		item.values.remove_at(index)
	run.catalog.passives = book

func _win(game: Node) -> void:
	game.battle.sun = 0
	game.battle.done = true
	game.battle_view.next_requested.emit(true)

func _confirm(game: Node, floor: int) -> bool:
	if not _must(bool(game.get("elite_intro_active")), "expected intro missing at %d" % floor): return false
	if not _must(game.battle_view.hud.get_node_or_null("ActiveEliteBadge") == null, "duplicated HUD elite plaque"): return false
	var before: float = game.battle.now
	await process_frame
	await process_frame
	if not _must(game.battle.now == before, "battle advanced before intro confirm"): return false
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	game._input(esc)
	if not _must(bool(game.get("elite_intro_active")), "Escape bypassed intro confirmation"): return false
	var button := game.modal.get_node_or_null("EliteIntro/Confirm") as Button
	if not _must(button != null, "missing intro confirmation button"): return false
	button.pressed.emit()
	return _must(not game.get("elite_intro_active") and not game.battle_view.suspended, "battle stayed blocked after confirm")

func _currency(view: Node) -> bool:
	var run: MintRun = view.state.run
	var sun_fx := view.find_child("BattleSunDeltas", true, false)
	var coin_fx := view.find_child("BattleCoinDeltas", true, false)
	if not _must(sun_fx != null and coin_fx != null, "resource effects not mounted"): return false
	var sun_events: Array[int] = []
	var coin_events: Array[int] = []
	view.state.sun_changed.connect(func(amount: int): sun_events.append(amount))
	run.coins_changed.connect(func(amount: int): coin_events.append(amount))
	view.state.sun += 25
	view.state.sun -= 15
	view.state.sun += 5
	view.state.sun += 0
	run.coins += 23
	run.coins -= 19
	run.coins += 7
	run.coins -= 0
	if not _must(sun_events == [25, -15, 5] and coin_events == [23, -19, 7], "same-frame deltas lost, coalesced or zero leaked: %s / %s" % [sun_events, coin_events]):
		return false
	await process_frame
	await process_frame
	var sun_labels: Array = []
	var coin_labels: Array = []
	for node in sun_fx.get_children():
		if node.has_meta("amount"): sun_labels.append(node.get_meta("amount"))
	for node in coin_fx.get_children():
		if node.has_meta("amount"): coin_labels.append(node.get_meta("amount"))
	for amount in sun_events:
		if not _must(amount in sun_labels, "sun HUD missed event %d; labels=%s" % [amount, sun_labels]): return false
	for amount in coin_events:
		if not _must(amount in coin_labels, "coin HUD missed event %d; labels=%s" % [amount, coin_labels]): return false
	print("PASS: signed nonzero same-frame sun and coins each produced their own HUD burst")
	return true

func _walk_to(game: Node, target: int) -> bool:
	for floor in range(game.run.level, target):
		if not _must(game.mode == "game", "campaign failed to advance to floor %d" % floor): return false
		if not _must(game.battle.get("elite_id") == "", "non-elite floor %d has rules" % floor): return false
		if floor % 10 == 0:
			if not _must(game.boss_intro_active, "boss intro missing at %d" % floor): return false
			game.modal.get_node("BossIntro/Confirm").pressed.emit()
		_win(game)
		if floor % 10 == 0:
			if not _must(game.mode == "reward" and game.reward.gold and not game.reward.get("elite"), "boss reward altered"): return false
			for card: Dictionary in game.reward.offers:
				if not _must(card.rarity == "gold", "boss offered non-gold"): return false
			_stage(game).get_node("Actions/Skip").pressed.emit()
		elif floor % 2 == 1:
			if game.mode == "mystery":
				var merchant := _stage(game)
				if not _must(floor > 10 and not merchant.state.rows.is_empty() and merchant.state.chosen.is_empty(), "invalid optional mystery encounter"): return false
				merchant.confirm.pressed.emit()
			else:
				if not _must(game.mode == "reward" and not game.reward.gold and not game.reward.get("elite"), "ordinary odd reward altered"): return false
				_stage(game).get_node("Actions/Skip").pressed.emit()
		if floor % 2 == 0:
			if not _must(game.mode == "shop", "even shop altered at %d" % floor): return false
			_stage(game).get_node("Buttons/Next").pressed.emit()
	return _must(game.mode == "game" and game.run.level == target, "wrong target floor %d" % target)

func _check_offers(game: Node, count: int) -> bool:
	if not _must(game.mode == "reward" and game.reward.get("elite"), "expected purple picker; actual mode " + str(game.mode)): return false
	if not _must(game.reward.offers.size() == count, "expected %d purple offers, found %d" % [count, game.reward.offers.size()]): return false
	var seen := {}
	for offer: Dictionary in game.reward.offers:
		if not _must(offer.rarity == "purple" and not seen.has(offer.id), "non-purple or duplicate elite offer"): return false
		if not _must(game.run.can_offer_passive(offer.id, "purple"), "ineligible elite offer %s" % offer.id): return false
		seen[offer.id] = true
	if not _must(_stage(game).cards.size() == count, "visible card count differs from eligible offers"): return false
	return true

func _coin_wait(game: Node, at_least: int) -> bool:
	return await _wait_for(func() -> bool: return game.run.coins >= at_least)

func _run() -> void:
	var base := OS.get_environment("APPDATA").replace("\\", "/").simplify_path()
	var parent := OS.get_environment("TEMP").replace("\\", "/").simplify_path()
	if not _must(base.get_base_dir() == parent and base.get_file().begins_with("MintWalk-elite-qa-"), "fresh isolated APPDATA required"): return
	var user := ProjectSettings.globalize_path("user://").simplify_path().trim_suffix("/")
	if not _must(user == base.path_join("PVZ Mint Godot"), "wrong user:// path"): return
	var storage := MintBackyards.new()
	if not _must(not FileAccess.file_exists(storage.yard_path(2)), "test slot is not fresh"): return
	Engine.time_scale = 3.0
	change_scene_to_file(BOOT)
	await process_frame
	await process_frame
	var game := _enter(2, false)
	if not _must(game.mode == "game" and game.run.level == 1, "cannot start through title and backyard"): return
	catalog_backup = game.run.catalog.passives.duplicate(true)
	if not await _currency(game.battle_view): return
	if not _must(game.run.acquire_passive("prepared_choice", "gold"), "test could not add candidate-count bonus"): return
	if not await _walk_to(game, 5): return
	var drawn: Array = []
	for floor: int in ELITES:
		if not _must(game.run.level == floor, "expected elite floor %d" % floor): return
		var id: Variant = game.battle.get("elite_id")
		if not _must(id in ["chaos", "dog_pack", "overcast", "fate", "migration"] and id not in drawn, "duplicated/unknown elite at floor %d: %s" % [floor, id]): return
		drawn.append(id)
		game = await _reopen(game, 2)
		if not _must(game.battle.get("elite_id") == id, "elite selection changed before intro confirmation"): return
		if not await _confirm(game, floor): return
		game = await _reopen(game, 2)
		if not _must(game.battle.get("elite_id") == id and not game.get("elite_intro_active"), "confirmed intro repeated after reload"): return
		var n := int((floor + 5) / 10.0)
		var coin_count := 5 * n
		if floor == 15:
			_narrow_purple_pool(game.run, ["super_wallnut", "digestive_tablet"])
			game.run.passives["super_wallnut"] = "white"
			game.run.passives.erase("digestive_tablet")
		elif floor == 25:
			_narrow_purple_pool(game.run, [])
		game.run.coins = COIN_BASE
		_win(game)
		if not _must(game.mode == "elite_coins" and _piles(game) == coin_count, "elite %d expected %d coins before picker" % [floor, coin_count]): return
		if not _must(game.run.coins == COIN_BASE, "elite coins granted before pickup at %d" % floor): return
		if floor == 5:
			if not _hover(game, [1, 1, 2]): return
			if not _must(await _coin_wait(game, COIN_BASE + 40), "two rapid same-frame hovers didn't credit"): return
			if not _must(game.run.coins == COIN_BASE + 40, "duplicate enter awarded twice"): return
			var snapshot: Dictionary = storage.read(2)
			if not _must(int(snapshot.get("settlement", {}).get("elite_coins_left", -1)) == 3, "save did not retain partial pile"): return
			game = await _reopen(game, 2)
			if not _must(game.mode == "elite_coins" and game.run.coins == COIN_BASE + 40 and _piles(game) == 3, "partial reload lost pile or credited twice"): return
			if not _must(game.battle.get("elite_id") == id, "elite selection changed on partial reload"): return
			coin_count = 3
		var all_indices := range(1, coin_count+1)
		if not _hover(game, all_indices): return
		if not _must(await _coin_wait(game, COIN_BASE + 100 * n), "remaining coin payout failed"): return
		if not _must(game.run.coins == COIN_BASE + 100 * n, "elite %d wrong final payout" % floor): return
		if not _must(await _wait_for(func() -> bool: return game.mode != "elite_coins"), "elite coin scene didn't advance"): return
		if floor == 25:
			if not _must(game.mode == "game" and game.run.level == 26, "exhausted purple pool didn't skip picker"): return
		else:
			if not _check_offers(game, 7 if floor == 5 else 2): return
			if floor == 5:
				var seen := _known_ids(game)
				game = await _reopen(game, 2)
				if not _must(game.run.coins == COIN_BASE + 100 and _check_offers(game, 7), "full payout reload reissued coins or lost offers"): return
				if not _must(_known_ids(game) == seen, "full payout reload rerolled offers"): return
			else:
				if not _must(_known_ids(game).has("super_wallnut") and _known_ids(game).has("digestive_tablet"), "purple upgrades/eligibility are wrong"): return
			_stage(game).get_node("Actions/Skip").pressed.emit()
		print("PASS: elite floor=", floor, ", decl=", id, ", +", 100*n, ", purple candidates=", [7,2,0][n-1])
		game.run.catalog.passives = catalog_backup.duplicate(true)
		if not await _walk_to(game, floor + 10 if floor < 25 else 30): return
	if not _must(game.run.boss_victories == [10, 20], "normal boss milestones changed"): return
	if not _must(game.boss_intro_active, "final boss intro missing"): return
	game.modal.get_node("BossIntro/Confirm").pressed.emit()
	_win(game)
	if not _must(game.mode == "end" and game.run.boss_victories == [10, 20, 30], "stage 30 final regression"): return
	for yard: int in [1, 3]:
		game._go_title()
		await process_frame
		await process_frame
		game = _enter(yard, false)
		if not await _walk_to(game, 5) or not await _confirm(game, 5): return
		if yard == 3:
			_narrow_purple_pool(game.run, ["sun_blessing"])
		game.run.coins = COIN_BASE
		if yard == 1:
			game.battle.sun = 50
			game.battle.done = true
			game.battle_view.next_requested.emit(true)
			if not _must(await _wait_for(func() -> bool: return game.mode == "elite_coins"), "normal settlement didn't reach elite coins"): return
			if not _must(game.run.coins == COIN_BASE + 2, "normal sun-to-coins payout lost on elite floor"): return
		else:
			_win(game)
		if not _hover(game, [1,2,3,4,5]): return
		if not _must(await _wait_for(func() -> bool: return game.mode != "elite_coins"), "alternative elite reward never opened"): return
		if not _must(game.run.coins == COIN_BASE + 100 + (2 if yard == 1 else 0), "elite payout did not stack on normal settlement"): return
		if not _check_offers(game, 3 if yard == 1 else 1): return
		if yard == 3:
			var first: BaseButton = _stage(game).cards.front()
			first.pressed.emit()
			_stage(game).get_node("Actions/Confirm").pressed.emit()
			if not _must(game.run.passives.get("sun_blessing") == "purple" and game.run.level == 6, "claim didn't apply purple and progress"): return
		game.run.catalog.passives = catalog_backup.duplicate(true)
		print("PASS: alternative purple offers=", 3 if yard == 1 else 1)
	print("PASS: staged 1-30 run, native coin hover handlers, reload, no duplicate grants, 0/1/2/3/7 purple candidates, ordinary and boss flow intact")
	quit()
