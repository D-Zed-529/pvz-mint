extends SceneTree
## Same live listings before/after a layout change. "baseline" records occlusion without certifying it.
const SAMPLES := [
	["shovel_knight:white","membership_card:blue","butter_time:purple","triple_corn:gold"],
	["slow_chew:white","fast_starfruit_card:blue","fast_starfruit_card:purple","fast_starfruit_card:gold"],
	["satellite_orbit:white","satellite_orbit:blue","satellite_orbit:purple","satellite_orbit:gold"],
	["sun_blessing:purple","starfruit_can:purple","dissatisfied:purple","piercing_pea:purple"],
	["digestive_tablet:blue","morning_light:blue","princess_knight:purple","digestive_tablet:gold"],
	["orderly_garden:purple","fast_squash_card:blue","pea_pod:blue","pea_pod:gold"]
]

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1200,720) if args.has("wide") else Vector2i(800,480)
	root.gui_disable_input = true
	var catalog := MintCatalog.from_baseline()
	var run := MintRun.new(catalog,612)
	run.level = 8
	run.coins = 420
	var shop := MintIntermission.new(run)
	var rack = load("res://scenes/shop.tscn").instantiate()
	rack.state = shop
	root.add_child(rack)
	await process_frame
	if args.has("sweep"):
		await _sweep(rack, args.has("baseline"))
		return
	# Optional explicit editions allow one audited group to be shot at both sizes.
	var requested := PackedStringArray()
	for arg: String in args.slice(1):
		if arg.contains(":"): requested.append(arg)
	if requested.size() > 16: return _fail("supply at most sixteen editions")
	var groups: Array = []
	var samples: Array = SAMPLES
	if not requested.is_empty():
		samples = []
		for offset in range(0, requested.size(), 4): samples.append(requested.slice(offset,offset + 4))
	var total := 0
	for group in samples:
		var offers: Array = []
		for code: String in group:
			var pair := code.split(":")
			if pair.size() != 2 or not catalog.passives.has(pair[0]) or pair[1] not in catalog.passives[pair[0]].rarities:
				return _fail("invalid edition " + code)
			total += 1
			offers.append({"id":pair[0],"rarity":pair[1],"kind":"passive","price":42})
		groups.append(offers)
	for g in groups.size():
		shop.offers.passives = groups[g]
		rack.update_market(false)
		await process_frame
		for i in groups[g].size():
			var card: MintCard = rack.market_cards.passives[i][0]
			card.mouse_entered.emit()
			card.secondary_pressed.emit()
			await create_timer(0.33).timeout
			if rack.get_node("Build/Empty").visible or not card.locked or not card.seal.visible or not card.coin_mark.visible or rack.tip.source != card:
				return _fail("hover/lock/price " + card.id)
			if not await _capture(args[0], "shop-%d-%d" % [g,i]): return _fail("lock capture")
			card.secondary_pressed.emit()
			card.mouse_exited.emit()
			if card.locked or rack.tip.visible or not rack.get_node("Build/Empty").visible or run.coins != 420: return _fail("unlock/leave " + card.id)
	root.remove_child(rack)
	rack.queue_free()
	for g in groups.size():
		var reward := MintReward.new(MintRun.new(catalog,522),false)
		reward.offers = groups[g]
		var view = load("res://scenes/reward.tscn").instantiate()
		view.state = reward
		root.add_child(view)
		await process_frame
		for i in groups[g].size():
			var card: MintCard = view.cards[i]
			card.mouse_entered.emit()
			card.pressed.emit()
			await create_timer(0.26).timeout
			var body: Label = view.get_node("Description")
			if not card.selected or not card.seal.visible or view.get_node("Actions/Confirm").disabled:
				return _fail("selection " + card.id)
			if body.text != catalog.description(catalog.passives[card.id],card.visual) or body.get_line_count() > body.get_visible_line_count():
				return _fail("reward description " + card.id + " " + card.visual)
			if not await _capture(args[0], "reward-%d-%d" % [g,i]): return _fail("selection image")
			card.pressed.emit()
			card.mouse_exited.emit()
			if card.selected or card.seal.visible: return _fail("deselect " + card.id)
		root.remove_child(view)
		view.queue_free()
	print("PASS: %d live editions, hover/lock/leave and hover/select/clear with real description" % total)
	quit()

func _sweep(rack, baseline: bool) -> void:
	var shop: MintIntermission = rack.state
	var touched := 0
	var obscured_prices := 0
	var max_height := 0.0
	var total := 0
	var sizes := [0,0,0,0]
	for shelf: String in ["passives","items"]:
		var def: Dictionary = shop.run.catalog.get(shelf)
		var listings: Array = []
		for id: String in def:
			for grade: String in def[id].rarities:
				listings.append({"kind":"passive" if shelf == "passives" else "item","id":id,"rarity":grade,"price":999})
		for first in range(0,listings.size(),4):
			shop.offers[shelf] = listings.slice(first,first+4)
			rack.update_market(false)
			await process_frame
			for i in rack.market_cards[shelf].size():
				var card: MintCard = rack.market_cards[shelf][i][0]
				card.mouse_entered.emit()
				card.secondary_pressed.emit()
				var tip: Control = rack.tip
				var area := tip.get_global_rect()
				if not tip.visible or tip.source != card or tip.description.text != shop.run.catalog.description(def[card.id],card.visual):
					return _fail("wrong description " + card.id)
				if not rack.get_global_rect().encloses(area) or area.intersects(card.get_global_rect()) or not area.encloses(tip.description.get_global_rect()):
					return _fail("outside shop or hides source " + card.id)
				if not baseline:
					for label: Label in [tip.heading,tip.details,tip.description]:
						if not area.encloses(label.get_global_rect()) or label.get_visible_line_count() < label.get_line_count():
							return _fail("listing text clipped " + card.id + " " + label.text)
					for zone: String in ["Rack/Upper","Rack/Lower","Build/Title","Build/Count","Bag","Buttons"]:
						if area.intersects(rack.get_node(zone).get_global_rect()): return _fail("blocked " + zone + " " + card.id)
				max_height = maxf(max_height,area.size.y)
				var blocked := false
				for entry: Array in rack.market_cards[shelf]:
					var other: MintCard = entry[0]
					if area.intersects(other.footer.get_global_rect()): obscured_prices += 1
					if area.intersects(other.get_global_rect()): blocked = true
				if blocked:
					touched += 1
					sizes[i] += 1
				card.secondary_pressed.emit()
				card.mouse_exited.emit()
				total += 1
	print("MOTION %d editions, same-shelf overlaps=%d by column %s, intersected price cells=%d, max height=%.1f" % [total,touched,sizes,obscured_prices,max_height])
	if not baseline and touched > 0: return _fail("listing tooltip blocks comparisons")
	print("PASS: source and bounds only (baseline)" if baseline else "PASS: no shelf overlaps on locked, blocked offers")
	quit()

func _capture(folder: String, file: String) -> bool:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().save_png(folder.path_join(file + ".png")) == OK

func _fail(detail: String) -> void:
	printerr("FAIL: " + detail)
	quit(1)
