extends SceneTree
## Exercise the actual UI against real combat and shop snapshots.

const Run = preload("res://scripts/campaign/run_state.gd")
const Battle = preload("res://scripts/battle/battle_state.gd")
const Checkpoint = preload("res://scripts/campaign/checkpoint.gd")
const Catalog = preload("res://scripts/data/catalog.gd")
const Shop = preload("res://scripts/campaign/intermission.gd")
const Briefing := preload("res://scripts/campaign/boss_briefing.gd")
const GOLD_DESCRIPTION := "替换全部未锁定的在售商品，不增加刷新次数。"

var failures := 0
var assertions := 0
var catalog := Catalog.from_baseline()
var campaign


func _initialize() -> void:
	_test.call_deferred()


func check(ok: bool, reason: String) -> void:
	assertions += 1
	if not ok:
		failures += 1
		push_error(reason)


func _test() -> void:
	campaign = load("res://scenes/campaign.tscn").instantiate()
	campaign.entry_mode = "yards"
	root.add_child(campaign)
	current_scene = campaign
	await process_frame
	await _test_hud()
	await _test_reward()
	await _test_briefings(Briefing.BOSS_HINTS)
	await _test_catalog()
	await preload("res://tests/scene_cleanup.gd").finish(self, campaign)
	print("Presentation: %d checks, %d failures" % [assertions, failures])
	quit(1 if failures else 0)


func _test_hud() -> void:
	var battle := Battle.new(Run.new(catalog, 6))
	battle.plant_seed("sunflower", Vector2i(0, 4))
	battle.now = 144200.0
	battle.waves.finished = true
	battle.waves.elapsed_ms = battle.now
	for i in 3:
		var enemy = battle.add_zombie(0 if i < 2 else 3, "normal")
		enemy.x = 218 + i
	battle.spawn_sun(Vector2(87, 245), 245)
	battle.suns[0].state = "waiting"
	battle.suns[0].wait_since = battle.now
	campaign._restore(Checkpoint.pack(battle))
	var view = campaign.battle_view
	view.set_physics_process(false)
	for frame in 5:
		await process_frame
	var hud = view.hud
	var overlay = hud.get_node("CrowdReadout")
	check(overlay.mouse_filter == Control.MOUSE_FILTER_IGNORE, "Overlay intercepts clicks")
	check(hud.clock.text == "剩 3 只", "Overtime clock did not count enemies")
	check(overlay.sizes == [2], "Two overlapping zombies should have one count")
	var wallet: Rect2 = hud.wallet.get_child(0).get_global_rect()
	var lawn: Rect2 = view.projection.area(view.state.lawn.rect)
	check(not wallet.intersects(lawn), "Wallet covers playable lawn")
	check(not wallet.intersects(hud.bag_backdrop.get_global_rect()), "Wallet covers bag")
	# Check the signed label itself. The wallet moved to the road with the drawer.
	hud.wallet._burst(125)
	var income: Label = hud.wallet.delta_fx.get_child(-1)
	check(not income.get_global_rect().intersects(hud.bag_backdrop.get_global_rect()), "Income label overlaps tools")
	var sun = view.state.suns[0]
	var drop = view.art.peeks[sun.get_instance_id()]
	check(drop.node.z_index > view.art.actors.z_index, "Sun is hidden under a plant")
	view.state.zombies[1].hypnotized = true
	view.state.zombies[2].life = 0
	view.state.now += 100
	await create_timer(0.15).timeout
	check(hud.clock.text == "剩 1 只" and not overlay.sizes, "Count includes an ally or corpse")
	view.state.run.passives.last_stand = "gold"
	view.state.waves.started_waves.append(1)
	view._select("peashooter")
	await process_frame
	await process_frame
	var strip: Label = hud.last_stand_note
	check(strip.visible and "+200%" in strip.text and view.selected.is_empty(), "Missing seed lock feedback")
	check(strip.get_global_rect().end.y <= lawn.position.y and not strip.get_global_rect().intersects(hud.forecast.get_global_rect()), "Seed lock covers lawn or forecast")
	view.state.now += 1300.0
	await process_frame
	await process_frame
	check(not strip.visible, "Seed lock did not dismiss")


func _test_reward() -> void:
	campaign._open_reward(false)
	var reward = campaign.get_node("Stage/Reward")
	var label: Label = reward.get_node("Description")
	for id in ["sunflower_seed_barrage", "double_pea", "sunflower_seed_barrage"]:
		reward._description({"id": id, "rarity": catalog.passives[id].rarities[0]})
		for frame in 2:
			await process_frame
		check(label.get_line_count() <= 2, "Reward overflow on " + id)
		check(label.get_theme_font_size("font_size") == 16,
				"Incorrect label size on " + id)


func _test_briefings(hints: Dictionary) -> void:
	for kind in hints:
		var run := Run.new(catalog, 45)
		run.level = 10
		run.boss_order[0] = kind
		campaign._restore(Checkpoint.pack(Battle.new(run)))
		campaign.battle_view.set_physics_process(false)
		for frame in 3:
			await process_frame
		var intro = campaign.modal.get_node("BossIntro")
		var matches := 0
		for label in intro.get_children():
			if label is Label and label.text.begins_with(hints[kind]):
				matches += 1
				check(label.get_line_count() == 1, "Wrapped boss hint " + kind)
		check(matches == 1 and intro.has_node("Condition"), "Missing boss hint or detail " + kind)
		campaign._accept_boss_intro()
		await process_frame


func _test_catalog() -> void:
	var run := Run.new(catalog, 21)
	run.enter_shop()
	run.add_item("shopping_catalog", "gold", 2)
	var shop := Shop.new(run)
	var offer: Dictionary = shop.offers.items[0]
	offer.id = "shopping_catalog"
	offer.rarity = "gold"
	campaign._restore(Checkpoint.pack(Battle.new(run), shop))
	for frame in 4:
		await process_frame
	var view = campaign.shop_view
	view._show_listing(view.state.offers.items[0], view.market_cards.items[0][0])
	for frame in 3:
		await process_frame
	check(view.tip.description.text == GOLD_DESCRIPTION, "Wrong shelf description")
	view.state.pick("item", "shopping_catalog|gold")
	view.update_market(false)
	for receipt in [false, true]:
		if receipt:
			view._catalog()
		for frame in 3:
			await process_frame
		var ticket: Rect2 = view.trade_ticket.get_global_rect()
		var title: Rect2 = view.ticket_title.get_global_rect()
		var detail: Rect2 = view.ticket_detail.get_global_rect()
		check(ticket.encloses(title) and ticket.encloses(detail), "Clipped trade ticket")
		check(not title.intersects(detail), "Trade ticket text overlaps")
		check(view.ticket_title.text == ("已更换 6 件" if receipt else "购物目录"),
				"Unexpected catalog receipt")
	campaign._pause()
	for frame in 4:
		await process_frame
	var page = campaign.modal.get_node("PausePage")
	for button in page.find_children("*", "BaseButton", true, false):
		if "购物目录" in button.text:
			button.mouse_entered.emit()
			break
	for frame in 3:
		await process_frame
	check(page.tip.visible and page.tip.description.text == GOLD_DESCRIPTION,
			"Wrong description in pause menu")
	campaign._open_almanac()
	for frame in 3:
		await process_frame
	var book = campaign.modal.get_node("AlmanacOverlay")
	book._select_tab("items")
	for frame in 3:
		await process_frame
	check(not page.tip.visible, "Old tooltip overlaps almanac")
	var texts: Array = []
	for label in book.content_box.find_children("*", "Label", true, false):
		texts.append(label.text)
	check(GOLD_DESCRIPTION in texts,
			"Almanac has obsolete gold catalog description")
	check("档位（白/蓝/紫/金）：1 / 2 / 3 / 全部" in texts, "Wrong almanac rarity table")
