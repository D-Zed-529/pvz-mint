extends SceneTree

const IDS := ["big_stomach", "cheap_starfruit", "pea_critical", "underground_ambush"]
const ATLAS_PATH := "res://assets/ui/fieldcraft_badges.png"
const RIPEN_IDS := ["dissatisfied", "sun_blessing", "starfruit_can", "piercing_pea"]
const RIPEN_ATLAS := "res://assets/ui/ripen_badges.png"
const MARKET_IDS := ["membership_card", "fast_cherry_card", "skyward_pepper", "fast_corn_card"]
const MARKET_ATLAS := "res://assets/ui/market_rush_badges.png"
const CHOICE_IDS := ["slow_chew", "fast_jalapeno_card", "choice_problem", "sun_savings"]
const CHOICE_ATLAS := "res://assets/ui/choice_badges.png"
const COUNTER_IDS := ["pay_to_plant", "homing_squash", "fast_starfruit_card", "trade_genius"]
const COUNTER_ATLAS := "res://assets/ui/garden_counter_badges.png"
const FLOW_IDS := ["sun_inflation", "star_flow", "imported_cherry", "fast_chomper_card"]
const FLOW_ATLAS := "res://assets/ui/starflow_badges.png"
const RELAY_IDS := ["satellite_orbit", "trinity", "jiangxi_jalapeno", "stingy_shovel"]
const RELAY_ATLAS := "res://assets/ui/threefold_badges.png"
const STOCK_IDS := ["pea_pod", "super_wallnut", "juggler", "tough_nut"]
const STOCK_ATLAS := "res://assets/ui/field_stock_badges.png"
const GROW_IDS := ["calm_jalapeno", "fast_sunflower_card", "charge_shot", "digestive_tablet"]
const GROW_ATLAS := "res://assets/ui/stockroom_badges.png"
const TRIAGE_IDS := ["fire_spread", "emergency_repair", "orderly_garden", "shovel_knight"]
const TRIAGE_ATLAS := "res://assets/ui/triage_badges.png"
const DAWN_IDS := ["strategist", "overtime_refusal"]
const DAWN_ATLAS := "res://assets/ui/dawn_clock_badges.png"
const SUNWARD_IDS := ["morning_light", "princess_knight"]
const SUNWARD_ATLAS := "res://assets/ui/sunward_badges.png"
const LEDGER_IDS := ["master_gardener", "financial_expert", "sharpshooter", "freeze_shatter"]
const LEDGER_ATLAS := "res://assets/ui/seed_ledger_badges.png"
const FOLIO_IDS := ["twin_sunflower", "financial_expert", "mini_cherry", "membership_card"]
const ELEMENT_IDS := ["twin_sunflower", "fire_pea", "ice_pea", "membership_card"]
const BAZAAR_IDS := ["refresh_ticket", "last_stand", "five_flora", "prepared_choice"]
const BAZAAR_ATLAS := "res://assets/ui/bazaar_passes.png"
const AIM_IDS := ["star_light_boost", "gatling_pea"]
const AIM_ART := ["res://assets/ui/star_power_emblem.png", "res://assets/combat/pea_gatling_solo.png"]

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var folder := args[0]
	var before := args.has("before")
	if args.has("status-footprint"):
		await _status_footprint(folder)
		return
	if args.has("edition-review"):
		await _edition_review(folder)
		return
	if args.has("small-emblems"):
		await _small_emblems(folder, before)
		return
	if args.has("folio-series"):
		await _folio_series(folder, before)
		return
	if args.has("individual-editions"):
		await _individual_editions(folder, before)
		return
	if args.has("market-small-art"):
		await _market_small_art(folder, before)
		return
	if args.has("shelf-contrast"):
		await _shelf_contrast(folder, before)
		return
	if args.has("restock-badge"):
		await _restock_badge(folder, before)
		return
	if args.has("fusion"):
		await _fusion(folder, before)
		return
	if args.has("cold-shelf"):
		await _cold_shelf(folder, before)
		return
	if args.has("thermal"):
		await _thermal(folder, before)
		return
	var ids := RIPEN_IDS if args.has("ripen") else IDS
	var atlas_path := RIPEN_ATLAS if args.has("ripen") else ATLAS_PATH
	if args.has("market"):
		ids = MARKET_IDS
		atlas_path = MARKET_ATLAS
	if args.has("choice"):
		ids = CHOICE_IDS
		atlas_path = CHOICE_ATLAS
	if args.has("aim"):
		ids = AIM_IDS
	if args.has("counter"):
		ids = COUNTER_IDS
		atlas_path = COUNTER_ATLAS
	if args.has("flow"):
		ids = FLOW_IDS
		atlas_path = FLOW_ATLAS
	if args.has("relay"):
		ids = RELAY_IDS
		atlas_path = RELAY_ATLAS
	if args.has("stock"):
		ids = STOCK_IDS
		atlas_path = STOCK_ATLAS
	if args.has("grow"):
		ids = GROW_IDS
		atlas_path = GROW_ATLAS
	if args.has("triage"):
		ids = TRIAGE_IDS
		atlas_path = TRIAGE_ATLAS
	if args.has("dawn"):
		ids = DAWN_IDS
		atlas_path = DAWN_ATLAS
	if args.has("sunward"):
		ids = SUNWARD_IDS
		atlas_path = SUNWARD_ATLAS
	if args.has("ledger"):
		ids = LEDGER_IDS
		atlas_path = LEDGER_ATLAS
	var folio := args.has("folio")
	if folio: ids = FOLIO_IDS
	var elements := args.has("elements")
	if elements: ids = ELEMENT_IDS
	var marksman := args.has("marksman")
	if marksman: ids = ["sharpshooter", "twin_sunflower", "membership_card"]
	var packing := args.has("packing")
	if packing: ids = ["prepared_bag", "prepared_choice", "five_flora", "membership_card"]
	var bazaar := args.has("bazaar")
	var stand := args.has("stand")
	var mower := args.has("mower")
	var grounding := args.has("grounding")
	if grounding:
		ids = ["rooted", "big_squash"]
		atlas_path = "res://assets/ui/groundwork_badges.png"
	if mower:
		ids = ["lawn_driver", "supermarket", "free_purchase"]
		atlas_path = "res://assets/ui/standalone_badges_r03.png" if args.has("mower-before") else "res://assets/ui/lawn_driver_mower.png"
	if bazaar:
		ids = BAZAAR_IDS
		atlas_path = BAZAAR_ATLAS
	if args.has("thorn"):
		ids = ["thorn_nut"]
		atlas_path = "res://assets/portraits_v2/plants/wallnut_thorn.png"
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1200, 720)
	var run := MintRun.new(MintCatalog.from_baseline(), 984)
	run.level = 8
	run.coins = 420
	if args.has("triage"):
		if run.can_offer_passive("fire_spread", "gold") or not run.acquire_passive("fire_pea", run.catalog.passives.fire_pea.rarities[0]):
			return _fail("fire spread remains gated by a valid fire source")
	var shop := MintIntermission.new(run)
	var view = load("res://scenes/shop.tscn").instantiate()
	view.state = shop
	root.add_child(view)
	await create_timer(0.32).timeout
	var icons: Array[Texture2D] = []
	for grade: String in run.catalog.rarities:
		var entries: Array = []
		for id: String in ids:
			var definition: Dictionary = run.catalog.passives[id]
			var rarity: String = grade if grade in definition.rarities else definition.rarities[0]
			entries.append({"kind": "passive", "id": id, "rarity": rarity, "price": 42})
		shop.offers.passives = entries
		view.update_market(false)
		await process_frame
		for i in entries.size():
			var card: MintCard = view.market_cards.passives[i][0]
			var art: Texture2D = card.portrait.texture
			if card.id != ids[i] or card.visual != entries[i].rarity or art == null:
				return _fail("correct art for card and edition")
			var expected_path: String = AIM_ART[i] if args.has("aim") else atlas_path
			if ids[i] == "juggler": expected_path = "res://assets/ui/juggler_refill.png"
			if mower and i != 0: expected_path = "res://assets/ui/standalone_badges_r03.png"
			if mower and ids[i] == "free_purchase": expected_path = "res://assets/ui/free_purchase_ticket.png"
			var old_grounding := grounding and args.has("grounding-before")
			if old_grounding and i == 1 and (not art is AtlasTexture or art.atlas.resource_path.get_file() != "impact_badges.png"):
				return _fail("the comparison must use the old squash badge")
			if not before and not folio and not old_grounding and (not art is AtlasTexture or art.atlas.resource_path != expected_path):
				return _fail("new independent crop")
			if card.surface.texture != MintRarityFrame.texture(card.visual):
				return _fail("the edition uses the same frame as every card of this rarity")
			if not card.coin_mark.visible or card.portrait.get_rect().end.y > card.caption.position.y or card.caption.get_rect().end.y > card.footer.position.y:
				return _fail("shop card art, label and price each have space")
			if grade == run.catalog.rarities[0]:
				if art in icons: return _fail("visually distinct emblems")
				icons.append(art)
			elif art != icons[i]:
				return _fail("rarity changes the card frame, not the emblem")
		if not await _capture(folder, "shelf-" + grade): return _fail("shelf capture " + grade)
	var offer: Button = view.market_cards.passives[0][0]
	var lead: String = ids[0]
	offer.mouse_entered.emit()
	await process_frame
	if not view.tip.visible or view.tip.description.text != run.catalog.description(run.catalog.passives[lead], "gold") or view.tip.icon.texture != icons[0]:
		return _fail("same icon and original mechanic in details")
	if not await _capture(folder, "detail"): return _fail("details screenshot")
	if folio:
		var lock_event := InputEventMouseButton.new()
		lock_event.button_index = MOUSE_BUTTON_RIGHT
		lock_event.pressed = true
		offer._gui_input(lock_event)
		if not offer.locked or not offer.seal.visible or not await _capture(folder, "shelf-locked"):
			return _fail("existing lock interaction and seal")
	var price := run.shop_purchase_price(shop.offers.passives[0])
	var wallet := run.coins
	var prior_slots := run.item_slot_count()
	offer.pressed.emit()
	await create_timer(0.24).timeout
	if run.passives.get(lead) != "gold" or run.coins != wallet - price or not shop.offers.passives[0].sold:
		return _fail("purchase of correct existing passive")
	if packing and run.item_slot_count() != prior_slots + 4: return _fail("gold bag adds the original four item slots")
	if mower and MintBattle.new(run).mowers.size() != int(run.passive_value("lawn_driver")):
		return _fail("the new mower portrait leaves the awarded lawn layout unchanged")
	if grounding:
		var yard := MintBattle.new(run)
		var plant := yard.add_plant("sunflower", Vector2i(2, 2))
		if not is_equal_approx(plant.damage(100.0, 0.0, run), 20.0) or not is_equal_approx(plant.damage(100.0, 3100.0, run), 100.0):
			return _fail("rooted still reduces real incoming damage for three seconds")
	root.size = Vector2i(800, 480)
	await process_frame
	await process_frame
	if not await _capture(folder, "shelf-small"): return _fail("small shelf screenshot")
	if bazaar:
		if run.free_refreshes != 4 or run.refresh_cost() != 0: return _fail("gold refresh ticket keeps four free rolls")
		view._refresh()
		await process_frame
		if run.coins != wallet - price or run.free_refreshes != 3: return _fail("a free roll consumes one ticket and no coins")
		if not await _capture(folder, "shelf-free-refresh"): return _fail("capture free market refresh")
	if folio:
		view.tip.hide()
		if not await _capture(folder, "shelf-small-clear"): return _fail("small shelf without overlay")
		root.remove_child(view)
		view.queue_free()
		if not await _reward(folder, run.catalog, elements, marksman, packing): return _fail("same freestanding cards in rewards")
	if stand:
		root.remove_child(view)
		view.queue_free()
		if not await _reward(folder, run.catalog, false, false, false, true): return _fail("same last stand cards in rewards")
	print("PASS: emblems, existing rarity, paper tooltip and item purchase")
	quit()

# A held tool must be hidden on the rails. Isolated windows can start with
# no pointer over the lawn, so explicitly exercise both valid input zones.
func _tool_pointer(field, index: int, texture: Texture2D) -> bool:
	var initial: Vector2 = field.get_local_mouse_position()
	print("MOTION initial mouse ",initial," last input ",field.tool_pointer," held ",field.hud.held.visible)
	if field.hud.bag_slots[index].emblem.texture != texture: return false
	for spot in [Vector2(500,25),Vector2(500,300)]:
		var motion := InputEventMouseMotion.new()
		motion.position = spot
		root.push_input(motion,true)
		await RenderingServer.frame_post_draw
		if field.hud.held.visible != (spot.y > 84.0): return false
	return true

func _small_emblems(folder: String, before: bool) -> void:
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800, 480)
	var run := MintRun.new(MintCatalog.from_baseline(), 462)
	run.level = 8
	run.coins = 100
	run.passives = {"ice_pea": "white", "free_purchase": "white"}
	run.base_item_slots = 3
	run.add_item("watering_can", "white")
	var shop := MintIntermission.new(run)
	shop.offers.passives = [{"kind": "passive", "id": "ice_pea", "rarity": "blue", "price": 40}]
	shop.offers.items = [{"kind": "item", "id": "watering_can", "rarity": "blue", "price": 28},
		{"kind": "item", "id": "sun_battery", "rarity": "white", "price": 35}]
	var view = load("res://scenes/shop.tscn").instantiate()
	view.state = shop
	root.add_child(view)
	await create_timer(0.28).timeout
	var ice_card: MintCard = view.market_cards.passives[0][0]
	var can_card: MintCard = view.market_cards.items[0][0]
	var ice_tile: Button = view.owned[0][0]
	var ice: Texture2D = ice_tile.get_child(0).texture
	var bag: MintCard = view.get_node("Bag/Inventory/Slots").get_child(0)
	var can := bag.portrait.texture
	if ice_card.portrait.texture.resource_path.get_file() != "pea_ice.png" or can_card.portrait.texture.resource_path.get_file() != "item_watering_can.png":
		return _fail("existing full size shop card art is frozen")
	if (ice == ice_card.portrait.texture) != before or (can == can_card.portrait.texture) != before:
		return _fail("only the small icon contexts change")
	if not before and (ice.atlas.resource_path.get_file() != "frozen_pea_compact.png" or can.atlas.resource_path.get_file() != "watering_can_compact.png"):
		return _fail("the displayed miniatures use the appropriate separate artwork")
	if not await _capture(folder, "small-emblems"): return _fail("shelf and small inventory together")
	ice_tile.mouse_entered.emit()
	await create_timer(0.18).timeout
	if not view.tip.visible or view.tip.icon.texture != ice or view.tip.description.text != run.catalog.description(run.catalog.passives.ice_pea, "white"):
		return _fail("earned ice pea tooltip uses the matching art and original slow description")
	if not await _capture(folder, "small-emblems-ice"): return _fail("earned emblem in the real tooltip")
	ice_tile.mouse_exited.emit()
	bag.mouse_entered.emit()
	await create_timer(0.18).timeout
	if not view.tip.visible or view.tip.icon.texture != can or view.tip.description.text != run.catalog.description(run.catalog.items.watering_can, "white"):
		return _fail("small watering can and cooldown text")
	if not await _capture(folder, "small-emblems-can"): return _fail("small watering can tooltip")
	bag.mouse_exited.emit()
	var allowance := run.free_purchases
	var battery: MintCard = view.market_cards.items[1][0]
	if allowance != 2 or battery.footer.text != "0": return _fail("white permits two free goods at zero price")
	battery.pressed.emit()
	await create_timer(0.20).timeout
	can_card.pressed.emit()
	await create_timer(0.20).timeout
	ice_card.pressed.emit()
	if run.coins != 100 or run.free_purchases != 0 or not battery.sold or not can_card.sold or ice_card.sold:
		return _fail("the next purchase is blocked after two free goods")
	if not await _capture(folder, "free-purchase-used"): return _fail("free purchase disabled state")
	shop.offers.passives = []
	for grade: String in run.catalog.rarities:
		shop.offers.passives.append({"kind": "passive", "id": "free_purchase", "rarity": grade, "price": 42})
	view.update_market(false)
	await process_frame
	var card_face: AtlasTexture = view.market_cards.passives[0][0].portrait.texture
	if card_face.atlas.resource_path.get_file() != ("standalone_badges_r03.png" if before else "free_purchase_ticket.png"):
		return _fail("original or revised single ticket")
	for entry: Array in view.market_cards.passives:
		var card: MintCard = entry[0]
		if card.portrait.texture != card_face or card.surface.texture != MintRarityFrame.texture(card.visual):
			return _fail("each free purchase card has the matching mark and appropriate frame")
	if not await _capture(folder, "free-purchase-editions"): return _fail("all four actual card editions")
	root.remove_child(view)
	view.queue_free()
	var yard := MintBattle.new(run)
	yard.waves.next_regular_ms = 30000.0
	yard.next_sky = 30000.0
	var field = load("res://scenes/battle.tscn").instantiate()
	field.state = yard
	root.add_child(field)
	await process_frame
	field._select_item(0)
	await process_frame
	if not await _tool_pointer(field,0,can): return _fail("watering can art or pointer zone")
	if not field.hud.held.visible or field.hud.held.texture != can:
		return _fail("the battle tray and held cursor use the same compact watering can")
	if not await _capture(folder, "small-emblems-held"): return _fail("real battle tray and cursor")
	print("PASS: two compact emblems, frozen cards, all ticket editions and real free allowance")
	quit()

func _market_small_art(folder: String, before: bool) -> void:
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800, 480)
	var run := MintRun.new(MintCatalog.from_baseline(), 612)
	run.level = 8
	run.coins = 320
	run.passives = {"fire_pea": "gold"}
	run.add_item("coin_magnet", "white")
	run.add_item("copy_glove", "blue")
	var shop := MintIntermission.new(run)
	shop.offers.passives = [{"kind": "passive", "id": "supermarket", "rarity": "gold", "price": 54},
		{"kind": "passive", "id": "pay_to_plant", "rarity": "white", "price": 41},
		{"kind": "passive", "id": "supermarket", "rarity": "blue", "price": 29},
		{"kind": "passive", "id": "fire_pea", "rarity": "gold", "price": 81}]
	shop.offers.items = [{"kind": "item", "id": "ice_shroom", "rarity": "gold", "price": 52},
		{"kind": "item", "id": "ice_shroom", "rarity": "blue", "price": 31},
		{"kind": "item", "id": "coin_magnet", "rarity": "blue", "price": 23},
		{"kind": "item", "id": "copy_glove", "rarity": "purple", "price": 36}]
	var view = load("res://scenes/shop.tscn").instantiate()
	view.state = shop
	root.add_child(view)
	await create_timer(0.24).timeout
	var groups := {"passives": [true, true, false, false], "items": [true, false, false, false]}
	for shelf: String in groups:
		for index in groups[shelf].size():
			var card: MintCard = view.market_cards[shelf][index][0]
			if card.surface.texture != MintRarityFrame.texture(card.visual):
				return _fail("both shelves use the shared frame for " + card.visual)
			if card.portrait.get_rect().end.y > card.caption.position.y or card.caption.get_rect().end.y > card.footer.position.y or card.footer.get_rect().end.y > card.size.y:
				return _fail("card figure, label and price remain ordered")
	var list_entry: Button = view.owned[0][0]
	var slots: Container = view.get_node("Bag/Inventory/Slots")
	var icons := [list_entry.get_child(0).texture, slots.get_child(0).portrait.texture, slots.get_child(1).portrait.texture]
	var old := [view.market_cards.passives[3][0].portrait.texture, view.market_cards.items[2][0].portrait.texture,
		view.market_cards.items[3][0].portrait.texture]
	var compact_names := ["fire_pea_compact.png", "coin_magnet_compact.png", "copy_glove_compact.png"]
	for i in icons.size():
		if (icons[i] == old[i]) != before or (not before and icons[i].atlas.resource_path.get_file() != compact_names[i]):
			return _fail("owned miniatures have separate art, shop and reward keep the original")
	if not await _capture(folder, "market"): return _fail("actual shop shelf and bag")
	for i in icons.size():
		var entry: Button = list_entry if i == 0 else slots.get_child(i - 1)
		entry.mouse_entered.emit()
		await create_timer(0.18).timeout
		if not view.tip.visible or view.tip.icon.texture != icons[i] or view.tip.description.text.is_empty():
			return _fail("tooltip preserves ability text and uses the matching miniature")
		if not await _capture(folder, "owned-" + ["fire", "magnet", "glove"][i]): return _fail("owned detail capture")
		entry.mouse_exited.emit()
	var first: MintCard = view.market_cards.passives[0][0]
	var price := run.shop_purchase_price(shop.offers.passives[0])
	first.pressed.emit()
	await create_timer(0.38).timeout
	if run.coins != 320 - price or run.passives.get("supermarket") != "gold" or not first.sold or not first.seal.visible:
		return _fail("original store purchase and sold state")
	if not await _capture(folder, "purchase"): return _fail("actual bought gold card and wallet")
	root.remove_child(view)
	view.queue_free()
	var battle := MintBattle.new(run)
	battle.waves.next_regular_ms = 30000.0
	battle.next_sky = 30000.0
	var field = load("res://scenes/battle.tscn").instantiate()
	field.state = battle
	root.add_child(field)
	await process_frame
	field._select_item(1)
	await process_frame
	if not await _tool_pointer(field,1,icons[2]): return _fail("glove art or pointer zone")
	if not field.hud.held.visible or field.hud.held.texture != icons[2] or run.active_items.size() != 2:
		return _fail("the HUD and held glove match without consuming it")
	if not await _capture(folder, "battle-held"): return _fail("two HUD tools and held glove")
	print("PASS: compact owned icons, unchanged item faces, dedicated grades and exact transaction")
	quit()

func _shelf_contrast(folder: String, before: bool) -> void:
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800, 480)
	var run := MintRun.new(MintCatalog.from_baseline(), 618)
	run.level = 8
	run.coins = 320
	var shop := MintIntermission.new(run)
	var view = load("res://scenes/shop.tscn").instantiate()
	view.state = shop
	root.add_child(view)
	await create_timer(0.25).timeout
	var groups := {
		"gold-a": [["stingy_shovel", "gold"], ["choice_problem", "gold"], ["trinity", "gold"], ["calm_jalapeno", "gold"]],
		"gold-b": [["charge_shot", "gold"], ["homing_squash", "gold"], ["corn_harvest", "gold"], ["plump_corn", "gold"]],
		"paper-a": [["trade_genius", "white"], ["corn_harvest", "white"], ["high_risk_mine", "white"], ["overtime_refusal", "white"]],
		"paper-b": [["corn_harvest", "blue"], ["calm_jalapeno", "blue"], ["trade_genius", "blue"], ["calm_jalapeno", "white"]],
	}
	var passive_art := {}
	for group: String in groups:
		shop.offers.passives = []
		for edition: Array in groups[group]:
			if edition[1] not in run.catalog.passives[edition[0]].rarities: return _fail("valid shop rank " + edition[0])
			shop.offers.passives.append({"kind": "passive", "id": edition[0], "rarity": edition[1], "price": 42})
		shop.offers.items = [{"kind": "item", "id": "watering_can", "rarity": "gold", "price": 45},
			{"kind": "item", "id": "watering_can", "rarity": "blue", "price": 28}]
		view.update_market(false)
		await process_frame
		for i: int in groups[group].size():
			var card: MintCard = view.market_cards.passives[i][0]
			var edition: Array = groups[group][i]
			if card.id != edition[0] or card.visual != edition[1]:
				return _fail("exact shelf edition: " + card.id)
			if card.surface.texture != MintRarityFrame.texture(card.visual): return _fail("shared tier frame: " + card.id + " / " + card.visual)
			if card.portrait.texture == null or passive_art.get(card.id, card.portrait.texture) != card.portrait.texture:
				return _fail("same original emblem across rarities for " + card.id)
			passive_art[card.id] = card.portrait.texture
			var width := card.caption.get_theme_font("font").get_string_size(card.caption.text,
				HORIZONTAL_ALIGNMENT_LEFT, -1, card.caption.get_theme_font_size("font_size")).x
			if width > card.caption.size.x or card.portrait.get_rect().end.y > card.caption.position.y or card.caption.get_rect().end.y > card.footer.position.y:
				return _fail("image, name and price fit for " + card.id)
		if not await _capture(folder, group): return _fail("compact shelf " + group)
		var hovered: MintCard = view.market_cards.passives[0][0]
		hovered.mouse_entered.emit()
		await create_timer(0.22).timeout
		if not view.tip.visible or view.tip.icon.texture != hovered.portrait.texture or view.tip.description.text != run.catalog.description(run.catalog.passives[hovered.id], hovered.visual):
			return _fail("unchanged passive details " + hovered.id)
		if not await _capture(folder, group + "-tip"): return _fail("hover evidence " + group)
		hovered.mouse_exited.emit()
	var can: MintCard = view.market_cards.items[0][0]
	var blue_can: MintCard = view.market_cards.items[1][0]
	if can.surface.texture != MintRarityFrame.texture("gold") or blue_can.surface.texture != MintRarityFrame.texture("blue") or can.portrait.texture != blue_can.portrait.texture:
		return _fail("watering can editions use the shared rank frame and the same portrait")
	can.mouse_entered.emit()
	await create_timer(0.22).timeout
	if not view.tip.visible or view.tip.description.text != run.catalog.description(run.catalog.items.watering_can, "gold"):
		return _fail("complete original watering can tooltip")
	if not await _capture(folder, "watering-tip"): return _fail("watering can hover")
	can.mouse_exited.emit()
	var price := run.shop_purchase_price(shop.offers.items[0])
	can.pressed.emit()
	await create_timer(0.36).timeout
	if run.coins != 320 - price or run.active_items.get("watering_can|gold") != 1 or not can.sold or not can.seal.visible:
		return _fail("same gold watering can, exact price, sold stamp and bag inventory")
	if not await _capture(folder, "watering-sold"): return _fail("watering can stamp and bag")
	root.size = Vector2i(1200, 720)
	await process_frame
	if not await _capture(folder, "paper-b-large"): return _fail("standard window after purchase")
	print("PASS: thirteen exact shop editions, unaffected neighboring grades, tooltip, exact price, stock and inventory")
	quit()

func _individual_editions(folder: String, before: bool) -> void:
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800, 480)
	var run := MintRun.new(MintCatalog.from_baseline(), 612)
	run.level = 8
	run.coins = 300
	var shop := MintIntermission.new(run)
	var view = load("res://scenes/shop.tscn").instantiate()
	view.state = shop
	root.add_child(view)
	await create_timer(0.28).timeout
	var groups := {
		"white": [["calm_jalapeno", "white"], ["stingy_shovel", "white"], ["charge_shot", "white"], ["fast_cherry_card", "blue"]],
		"mixed": [["auto_collect_sun", "blue"], ["potato_chain", "purple"], ["calm_jalapeno", "blue"], ["fast_cherry_card", "purple"]],
	}
	var artwork := {"calm_jalapeno": "stockroom_badges.png", "charge_shot": "stockroom_badges.png",
		"stingy_shovel": "threefold_badges.png", "auto_collect_sun": "garden_chain_badges.png", "potato_chain": "garden_chain_badges.png",
		"fast_cherry_card": "market_rush_badges.png"}
	for group: String in groups:
		shop.offers.passives = []
		for edition: Array in groups[group]:
			if edition[1] not in run.catalog.passives[edition[0]].rarities: return _fail("the displayed edition must exist")
			shop.offers.passives.append({"kind": "passive", "id": edition[0], "rarity": edition[1], "price": 42})
		view.update_market(false)
		await process_frame
		var n: int = 3 if group == "white" else 2
		for i in groups[group].size():
			var card: MintCard = view.market_cards.passives[i][0]
			var edition: Array = groups[group][i]
			if card.id != edition[0] or card.visual != edition[1] or card.surface.texture != MintRarityFrame.texture(card.visual):
				return _fail("individual editions keep their chosen layout")
			var icon := card.portrait.texture as AtlasTexture
			if icon == null or icon.atlas.resource_path.get_file() != artwork[card.id] or card.caption.text != run.catalog.passives[card.id].name:
				return _fail("art and labels stay tied to the original ability")
			if card.portrait.get_rect().end.y > card.caption.position.y or card.caption.get_rect().end.y > card.footer.position.y or card.footer.get_rect().end.y > card.size.y:
				return _fail("art, name and price stay inside the card")
		if not await _capture(folder, group + "-shelf"): return _fail("compact shelf capture")
		for i in n:
			var card: MintCard = view.market_cards.passives[i][0]
			card.mouse_entered.emit()
			await create_timer(0.18).timeout
			if not view.tip.visible or view.tip.description.text != run.catalog.description(run.catalog.passives[card.id], card.visual):
				return _fail("hover shows the complete effect for " + card.id)
			if not await _capture(folder, card.id + "-tip"): return _fail("ability detail capture")
			card.mouse_exited.emit()
	var first: MintCard = view.market_cards.passives[0][0]
	var price := run.shop_purchase_price(shop.offers.passives[0])
	first.pressed.emit()
	await create_timer(0.38).timeout
	if run.coins != 300 - price or run.passives.get("auto_collect_sun") != "blue" or not first.sold or not first.seal.visible:
		return _fail("same original blue purchase and sold state")
	if not await _capture(folder, "sun-sold"): return _fail("purchased state and prices")
	print("PASS: five individual editions, untouched neighbors, tooltip and blue purchase")
	quit()

func _folio_series(folder: String, before: bool) -> void:
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1200, 720) if OS.get_cmdline_user_args().has("wide") else Vector2i(800, 480)
	var catalog := MintCatalog.from_baseline()
	var series := {
		"ranged": ["boss_hunter", "supersonic_pea", "star_light_boost", "cold_star"],
		"garden": ["fast_jalapeno_card", "potato_fertilizer", "imported_cherry", "second_blast"],
	}
	for group: String in series:
		var run := MintRun.new(catalog, 605)
		run.level = 8
		run.coins = 300
		var shop := MintIntermission.new(run)
		var view = load("res://scenes/shop.tscn").instantiate()
		view.state = shop
		root.add_child(view)
		await create_timer(0.25).timeout
		var portraits := {}
		var editions: Array = catalog.rarities.duplicate()
		editions.reverse()
		for grade: String in editions:
			shop.offers.passives = []
			for id: String in series[group]:
				shop.offers.passives.append({"kind": "passive", "id": id, "rarity": grade, "price": 42})
			view.update_market(false)
			await process_frame
			for entry: Array in view.market_cards.passives:
				var card: MintCard = entry[0]
				var id: String = entry[1].id
				var icon := card.portrait.texture
				if grade == "gold": portraits[id] = icon
				if icon == null or icon != portraits[id] or card.visual != grade or card.surface.texture != MintRarityFrame.texture(grade):
					return _fail("edition, unmodified source emblem and scoped appearance: " + id)
				if card.portrait.get_rect().end.y > card.caption.position.y or card.caption.get_rect().end.y > card.footer.position.y or card.footer.get_rect().end.y > card.size.y:
					return _fail("figure, name and price all fit: " + id)
			if not await _capture(folder, group + "-" + grade): return _fail("actual four-card shelf")
		var first: MintCard = view.market_cards.passives[0][0]
		first.mouse_entered.emit()
		await create_timer(0.18).timeout
		if not view.tip.visible or view.tip.icon.texture != first.portrait.texture or view.tip.description.text != catalog.description(catalog.passives[first.id], "white"):
			return _fail("the live tooltip retains its actual effect")
		if not await _capture(folder, group + "-tip"): return _fail("compact tooltip capture")
		first.pressed.emit()
		await create_timer(0.22).timeout
		if run.coins != 258 or run.passives.get(first.id) != "white" or not first.sold or not first.seal.visible:
			return _fail("original white transaction and sold seal")
		if not await _capture(folder, group + "-sold"): return _fail("actual sold state")
		root.remove_child(view)
		view.queue_free()
	print("PASS: two compact shelves, eight card identities in all grades, tooltip and buying")
	quit()

func _restock_badge(folder: String, before: bool) -> void:
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800, 480)
	var run := MintRun.new(MintCatalog.from_baseline(), 194)
	run.level = 8
	run.coins = 300
	var shop := MintIntermission.new(run)
	shop.offers.passives = []
	for grade: String in run.catalog.rarities:
		shop.offers.passives.append({"kind": "passive", "id": "juggler", "rarity": grade, "price": 42})
	var view = load("res://scenes/shop.tscn").instantiate()
	view.state = shop
	root.add_child(view)
	await create_timer(0.27).timeout
	var ordinary: MintCard = view.market_cards.passives[0][0]
	var art: AtlasTexture = ordinary.portrait.texture
	if art.atlas.resource_path.get_file() != ("field_stock_badges.png" if before else "juggler_refill.png"):
		return _fail("the intended juggler icon is in the real shop")
	for entry: Array in view.market_cards.passives:
		var card: MintCard = entry[0]
		if card.portrait.texture != art or card.visual != entry[1].rarity or card.surface.texture != MintRarityFrame.texture(card.visual):
			return _fail("all four card editions use the one refill emblem on their own frame")
		if card.portrait.get_rect().end.y > card.caption.position.y or card.caption.get_rect().end.y > card.footer.position.y:
			return _fail("badge, name and cost have their own space")
	if not await _capture(folder, "juggler-shelf"): return _fail("live shop and all four editions")
	ordinary.mouse_entered.emit()
	await create_timer(0.18).timeout
	if not view.tip.visible or view.tip.icon.texture != art or view.tip.description.text != run.catalog.description(run.catalog.passives.juggler, "white"):
		return _fail("original text clarifies that only one kind is replenished")
	if not await _capture(folder, "juggler-tip"): return _fail("the matching compact tooltip")
	ordinary.pressed.emit()
	await create_timer(0.23).timeout
	var owned: Button = view.owned[0][0]
	if run.coins != 258 or run.passives.get("juggler") != "white" or not ordinary.sold or owned.get_child(0).texture != art:
		return _fail("exact purchase, sold state and shared owned icon")
	if not await _capture(folder, "juggler-owned"): return _fail("owned list after actual purchase")
	var yard := MintBattle.new(run)
	if yard.run.active_items.size() != 1 or int(yard.run.active_items.values()[0]) != 1:
		return _fail("the actual next battle replenishes exactly one item of one kind")
	print("PASS: juggler editions, thumbnail, tooltip, real purchase and next-battle restock")
	quit()

func _fusion(folder: String, before: bool) -> void:
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800, 480)
	var catalog := MintCatalog.from_baseline()
	var run := MintRun.new(catalog, 710)
	run.level = 8
	run.coins = 400
	if run.can_offer_passive("ice_fire", "gold") or not run.acquire_passive("fire_pea", "gold") or not run.can_offer_passive("ice_fire", "gold"):
		return _fail("fusion remains gated by an existing elemental pea")
	var shop := MintIntermission.new(run)
	shop.offers.passives = [{"kind": "passive", "id": "ice_fire", "rarity": "gold", "price": 57}]
	var view = load("res://scenes/shop.tscn").instantiate()
	view.state = shop
	root.add_child(view)
	await create_timer(0.27).timeout
	var card: MintCard = view.market_cards.passives[0][0]
	var badge: Texture2D = card.portrait.texture
	if card.caption.text != catalog.passives.ice_fire.name or card.visual != "gold" or not card.coin_mark.visible or card.surface.texture != MintRarityFrame.texture("gold"):
		return _fail("the compact gold listing keeps its real identity and price")
	if (badge is AtlasTexture) == before or (not before and badge.atlas.resource_path.get_file() != "fused_seed_badge.png"):
		return _fail("shelf, tooltip and owned list must use the intended old or new emblem")
	if not await _capture(folder, "fusion-shelf"): return _fail("compact shop capture")
	card.mouse_entered.emit()
	await create_timer(0.20).timeout
	if not view.tip.visible or view.tip.icon.texture != badge or view.tip.description.text != catalog.description(catalog.passives.ice_fire, "gold"):
		return _fail("the original long effect and same icon survive hover")
	if not await _capture(folder, "fusion-tooltip"): return _fail("fusion tooltip capture")
	card.mouse_exited.emit()
	var balance := run.coins - run.shop_purchase_price(shop.offers.passives[0])
	card.pressed.emit()
	await create_timer(0.24).timeout
	if not card.sold or not card.seal.visible or run.coins != balance or run.passives.get("ice_fire") != "gold" or run.passives.get("ice_pea") != "gold" or run.passives.get("fire_pea") != "gold":
		return _fail("original gold purchase, automatic completion and coexistence")
	if not await _capture(folder, "fusion-owned"): return _fail("ability list after the purchase")
	print("PASS: fusion card, long tooltip, original eligibility and automatic second element")
	quit()

func _cold_shelf(folder: String, before: bool) -> void:
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800, 480)
	var catalog := MintCatalog.from_baseline()
	var run := MintRun.new(catalog, 321)
	run.level = 8
	run.coins = 400
	var shop := MintIntermission.new(run)
	shop.offers.passives = []
	shop.offers.items = []
	for grade: String in catalog.rarities:
		shop.offers.passives.append({"kind": "passive", "id": "supermarket", "rarity": grade, "price": 42})
		shop.offers.items.append({"kind": "item", "id": "ice_shroom", "rarity": grade, "price": 28})
	var view = load("res://scenes/shop.tscn").instantiate()
	view.state = shop
	root.add_child(view)
	await create_timer(0.28).timeout
	for shelf: String in ["passives", "items"]:
		var icon: Texture2D = view.market_cards[shelf][0][0].portrait.texture
		for entry: Array in view.market_cards[shelf]:
			var card: MintCard = entry[0]
			if card.visual != entry[1].rarity or card.portrait.texture != icon or card.surface.texture != MintRarityFrame.texture(card.visual):
				return _fail("current edition, unchanged emblem and shared tier frame")
			if card.portrait.get_rect().end.y > card.caption.position.y or card.caption.get_rect().end.y > card.footer.position.y:
				return _fail("the emblem, name and price retain independent space")
	if not await _capture(folder, "cold-shelf"): return _fail("compact live shelf")
	var passive: MintCard = view.market_cards.passives[0][0]
	var item: MintCard = view.market_cards.items[0][0]
	item.mouse_entered.emit()
	await create_timer(0.20).timeout
	if not view.tip.visible or view.tip.icon.texture != item.portrait.texture or view.tip.description.text != catalog.description(catalog.items.ice_shroom, "white"):
		return _fail("tooltip mirrors original white ice mushroom effect and art")
	if not await _capture(folder, "cold-tooltip"): return _fail("paper tooltip")
	item.mouse_exited.emit()
	var balance := run.coins - run.shop_purchase_price(shop.offers.items[0]) - run.shop_purchase_price(shop.offers.passives[0])
	item.pressed.emit()
	passive.pressed.emit()
	await create_timer(0.24).timeout
	if run.coins != balance or run.passives.get("supermarket") != "white" or run.active_items.get("ice_shroom|white") != 1:
		return _fail("the shop buys the original two offers at their original price")
	if not item.sold or not passive.sold or not item.seal.visible or not passive.seal.visible or not await _capture(folder, "cold-sold"):
		return _fail("the two real sold stamps and bag are visible")
	print("PASS: supermarket and ice mushroom live editions, tooltip, purchase and sold state")
	quit()

func _thermal(folder: String, before: bool) -> void:
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1200, 720)
	var catalog := MintCatalog.from_baseline()
	var run := MintRun.new(catalog, 275)
	run.level = 8
	run.coins = 420
	var shop := MintIntermission.new(run)
	var view = load("res://scenes/shop.tscn").instantiate()
	view.state = shop
	root.add_child(view)
	await create_timer(0.30).timeout
	var ranks: Array = catalog.rarities.duplicate()
	ranks.reverse()
	var pepper: MintCard
	var mint: MintCard
	var icons: Array[Texture2D] = []
	for rank: String in ranks:
		shop.offers.passives = [{"kind": "passive", "id": "pepper_afterheat", "rarity": rank, "price": 42},
			{"kind": "passive", "id": "membership_card", "rarity": rank, "price": 46}]
		shop.offers.items = [{"kind": "item", "id": "mint", "rarity": rank, "price": 28}]
		view.update_market(false)
		await process_frame
		pepper = view.market_cards.passives[0][0]
		mint = view.market_cards.items[0][0]
		var control: MintCard = view.market_cards.passives[1][0]
		if pepper.surface.texture != MintRarityFrame.texture(rank) or mint.surface.texture != pepper.surface.texture or control.surface.texture != pepper.surface.texture:
			return _fail("thermal shelf: pepper, mint editions and control frame")
		if icons.is_empty(): icons.assign([pepper.portrait.texture, mint.portrait.texture])
		if icons[0] == null or icons[1] == null or pepper.portrait.texture != icons[0] or mint.portrait.texture != icons[1]:
			return _fail("the original emblems remain the same across rarity")
		if not await _capture(folder, "thermal-" + rank): return _fail("each rarity at full size")
	root.size = Vector2i(800, 480)
	await process_frame
	await process_frame
	if not await _capture(folder, "thermal-small"): return _fail("compact shop")
	for card: MintCard in [pepper, mint]:
		var name_width := card.caption.get_theme_font("font").get_string_size(card.caption.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			card.caption.get_theme_font_size("font_size")).x
		if name_width > card.caption.size.x or card.portrait.get_rect().end.y > card.caption.position.y or card.caption.get_rect().end.y > card.footer.position.y:
			return _fail("unclipped art, name and price at the smaller window size")
	mint.mouse_entered.emit()
	await create_timer(0.27).timeout
	if not view.tip.visible or view.tip.icon.texture != mint.portrait.texture or view.tip.description.text != catalog.description(catalog.items.mint, "white"):
		return _fail("mint hover uses its original art and description")
	if not await _capture(folder, "thermal-hover"): return _fail("paper tooltip capture")
	mint.mouse_exited.emit()
	var balance := run.coins - run.shop_purchase_price(shop.offers.items[0]) - run.shop_purchase_price(shop.offers.passives[0])
	mint.pressed.emit()
	pepper.pressed.emit()
	await create_timer(0.27).timeout
	if run.coins != balance or run.active_items.get("mint|white") != 1 or run.passives.get("pepper_afterheat") != "white":
		return _fail("same purchase, rank, price and inventory")
	if not mint.seal.visible or not pepper.seal.visible or mint.coin_mark.visible or pepper.coin_mark.visible:
		return _fail("both sold cards have readable stamps in place of the price")
	view.tip.hide()
	if not await _capture(folder, "thermal-sold"): return _fail("capture both sold stamps")
	root.remove_child(view)
	view.queue_free()
	var reward := MintReward.new(MintRun.new(catalog, 522), false)
	reward.offers = [{"id": "pepper_afterheat", "rarity": "white"}, {"id": "pepper_afterheat", "rarity": "purple"},
		{"id": "membership_card", "rarity": "gold"}]
	var rewards = load("res://scenes/reward.tscn").instantiate()
	rewards.state = reward
	root.add_child(rewards)
	await process_frame
	rewards.cards[0].pressed.emit()
	await create_timer(0.27).timeout
	if not rewards.cards[0].selected or not rewards.cards[0].seal.visible or rewards.get_node("Actions/Confirm").disabled:
		return _fail("reward selection and its seal still work")
	if not await _capture(folder, "thermal-reward-small"): return _fail("selected reward at smaller size")
	root.size = Vector2i(1200, 720)
	await process_frame
	if not await _capture(folder, "thermal-reward"): return _fail("selected reward at full size")
	print("PASS: mint and pepper cards, rank scope, compact shelf, hover, purchase, sold and reward")
	quit()

func _reward(folder: String, catalog: MintCatalog, elements: bool, marksman: bool, packing: bool, stand := false) -> bool:
	var reward := MintReward.new(MintRun.new(catalog, 522), false)
	reward.offers = [{"id": "twin_sunflower", "rarity": "gold"}, {"id": "mini_cherry", "rarity": "purple"}, {"id": "financial_expert", "rarity": "blue"}]
	if elements:
		reward.offers[1] = {"id": "fire_pea", "rarity": "gold"}
		reward.offers[2] = {"id": "ice_pea", "rarity": "gold"}
	if marksman: reward.offers[0] = {"id": "sharpshooter", "rarity": "gold"}
	if packing:
		reward.offers = [{"id": "prepared_choice", "rarity": "gold"}, {"id": "five_flora", "rarity": "purple"}, {"id": "prepared_bag", "rarity": "blue"}]
	if stand:
		reward.offers = [{"id": "last_stand", "rarity": "purple"}, {"id": "last_stand", "rarity": "gold"}, {"id": "membership_card", "rarity": "gold"}]
	var view = load("res://scenes/reward.tscn").instantiate()
	view.state = reward
	root.add_child(view)
	await process_frame
	view.cards[0].pressed.emit()
	await create_timer(0.23).timeout
	if not view.cards[0].selected or view.get_node("Actions/Confirm").disabled: return false
	if not await _capture(folder, "reward-small"): return false
	root.size = Vector2i(1200, 720)
	await process_frame
	return await _capture(folder, "reward")

func _edition_review(folder: String) -> void:
	root.mode = Window.MODE_WINDOWED
	var args := OS.get_cmdline_user_args()
	root.size = Vector2i(1200, 720) if args.has("wide") else Vector2i(800, 480)
	root.gui_disable_input = true
	var run := MintRun.new(MintCatalog.from_baseline(), 612)
	run.level = 8
	run.coins = 300
	var shop := MintIntermission.new(run)
	var view = load("res://scenes/shop.tscn").instantiate()
	view.state = shop
	root.add_child(view)
	var pairs := [
		["master_gardener","mint"],
		["regenerative_tissue","melon_meteor"],
		["chlorophyll_armor","first_aid"],
		["thorn_nut","coin_magnet"],
		["freeze_shatter","time_hourglass"],
		["bounty_mark","garlic"],
		["penny_pincher","copy_glove"],
		["alchemist","lucky_coin"],
		["last_stand","shopping_catalog"],
	]
	var checked := 0
	var mixed_editions := args.has("low-folios") or args.has("field-folios") or args.has("tempo-folios") or args.has("finish-folios") or args.has("grain-folios") or args.has("orchard-folios")
	if args.has("low-folios"):
		pairs = [
			["white-petals", [["fast_sunflower_card","white"], ["cheap_starfruit","white"], ["morning_light","white"], ["pea_critical","white"]]],
			["star-and-fire", [["star_flow","white"], ["star_flow","purple"], ["jiangxi_jalapeno","white"], ["star_fire","gold"]]],
			["shop-weights", [["pay_to_plant","gold"], ["coin_expert","purple"], ["threepeater","purple"], ["corn_harvest","purple"]]],
		]
	if args.has("field-folios"):
		pairs = [
			["season", [["sun_inflation","white"], ["sun_inflation","gold"], ["regenerative_tissue","white"], ["regenerative_tissue","blue"]]],
			["pressure", [["charge_shot","blue"], ["charge_shot","purple"], ["high_risk_mine","blue"], ["regenerative_tissue","purple"]]],
			["tools", [["stingy_shovel","blue"], ["stingy_shovel","purple"], ["fast_wallnut_card","white"], ["fast_wallnut_card","gold"]]],
			["healing", [["regenerative_tissue","gold"], ["emergency_repair","white"], ["emergency_repair","blue"], ["emergency_repair","purple"]]],
		]
	if args.has("tempo-folios"):
		pairs = [
			["speed-white", [["fast_pea_card","white"], ["fast_potato_card","white"], ["fast_squash_card","white"], ["fast_cherry_card","white"]]],
			["speed-gold", [["fast_pea_card","gold"], ["fast_potato_card","gold"], ["fast_squash_card","gold"], ["fast_sunflower_card","gold"]]],
			["garden", [["fast_corn_card","white"], ["split_pea","white"], ["fast_chomper_card","white"], ["fast_chomper_card","purple"]]],
			["market", [["trade_genius","gold"], ["overtime_refusal","gold"], ["membership_card","white"], ["pay_to_plant","purple"]]],
			["trinity", [["trinity","blue"], ["trinity","purple"], ["calm_jalapeno","purple"], ["pay_to_plant","blue"]]],
			["stars", [["star_flow","gold"], ["jiangxi_jalapeno","gold"], ["star_flow","purple"], ["jiangxi_jalapeno","white"]]],
		]
	if args.has("finish-folios"):
		pairs = [
			["roots", [["digestive_tablet","white"], ["digestive_tablet","purple"], ["super_wallnut","white"], ["tough_nut","white"]]],
			["sun", [["sun_blessing","white"], ["morning_light","gold"], ["dissatisfied","white"], ["coin_expert","gold"]]],
			["force", [["high_risk_mine","purple"], ["gatling_pea","purple"], ["cherry_nuke","gold"], ["fast_starfruit_card","white"]]],
			["planning", [["starfruit_can","white"], ["strategist","white"], ["double_pea","blue"], ["choice_problem","purple"]]],
		]
	if args.has("grain-folios"):
		pairs = [
			["grain", [["plump_corn","white"], ["plump_corn","blue"], ["pea_pod","white"], ["split_pea","gold"]]],
			["clock", [["fast_wallnut_card","purple"], ["fast_squash_card","purple"], ["fast_pea_card","purple"], ["fast_potato_card","purple"]]],
			["ledger", [["trade_genius","blue"], ["trade_genius","purple"], ["overtime_refusal","blue"], ["overtime_refusal","purple"]]],
			["warm", [["fire_spread","white"], ["princess_knight","white"], ["sun_savings","white"], ["sun_savings","gold"]]],
		]
	if args.has("orchard-folios"):
		pairs = [
			["corn", [["corn_harvest","gold"], ["butter_time","white"], ["butter_time","blue"], ["high_risk_mine","gold"]]],
			["star", [["starfruit_can","blue"], ["starfruit_can","gold"], ["cheap_starfruit","gold"], ["star_flow","blue"]]],
			["pepper", [["jiangxi_jalapeno","blue"], ["jiangxi_jalapeno","purple"], ["underground_ambush","blue"], ["strategist","gold"]]],
			["sun", [["sun_inflation","blue"], ["sun_inflation","purple"], ["tough_nut","gold"], ["sun_blessing","gold"]]],
		]
	if args.has("remaining-folios"):
		# Cover exact still-unseen editions from the last visual review in the actual shop.
		# An item-level row has no rarity: sample its highest available edition, once.
		var sheet := FileAccess.open("res://captures/art-review/r225/coverage.tsv", FileAccess.READ)
		if sheet == null: return _fail("missing coverage fixture")
		sheet.get_line()
		pairs.clear()
		mixed_editions = true
		var page: Array = []
		var sources := PackedStringArray()
		while not sheet.eof_reached():
			var row := sheet.get_csv_line("\t")
			if row.size() < 8 or not row[3].is_empty() or not row[5].is_empty() or not row[6].is_empty(): continue
			var source: String = row[0]
			var parts := source.split(":")
			var explicit := source.begins_with("card:passive:") and parts.size() == 4
			if not explicit and not source.begins_with("passive:"): continue
			var passive: String = parts[2] if explicit else parts[1]
			var definition: Dictionary = run.catalog.passives.get(passive, {})
			if definition.is_empty(): return _fail("unknown passive " + source)
			var rarity: String = parts[3] if explicit else definition.rarities.back()
			if rarity not in definition.rarities: return _fail("unavailable edition " + source)
			page.append([passive, rarity])
			sources.append(source + "=" + rarity)
			if page.size() == 4 or sheet.eof_reached():
				var image := "remaining-%02d" % (pairs.size() + 1)
				pairs.append([image, page])
				print("FOLIO ", image, "\t", "\t".join(sources))
				page = []
				sources = PackedStringArray()
		if not page.is_empty():
			var image := "remaining-%02d" % (pairs.size() + 1)
			pairs.append([image, page])
			print("FOLIO ", image, "\t", "\t".join(sources))
		if pairs.is_empty(): return _fail("no missing passive editions selected")

	for pair: Array in pairs:
		for shelf: String in ["passives", "items"]:
			var upper := shelf == "passives"
			var prices := run.catalog.passive_prices if upper else run.catalog.item_prices
			var editions: Array = []
			for rank in ["white", "blue", "purple", "gold"]:
				if mixed_editions:
					if not upper: editions.append(["sun_battery", rank])
				else: editions.append([pair[0 if upper else 1], rank])
			if upper and mixed_editions: editions = pair[1]
			shop.offers[shelf] = []
			for edition: Array in editions:
				shop.offers[shelf].append({"kind": "passive" if upper else "item", "id": edition[0],
					"rarity": edition[1], "price": run.effective_price(prices[edition[1]][1])})
		view.update_market(false)
		await process_frame
		if not await _capture(folder, pair[0]): return _fail("shelf picture")
		for shelf: String in ["passives", "items"]:
			for entry: Array in view.market_cards[shelf]:
				var card: MintCard = entry[0]
				var offer: Dictionary = entry[1]
				var definition: Dictionary = run.catalog.get(shelf)[offer.id]
				if card.id != offer.id or card.visual != offer.rarity or card.visual not in definition.rarities or card.caption.text != definition.name:
					return _fail("wrong edition: " + offer.id)
				if card.portrait.get_rect().end.y > card.caption.position.y or card.caption.get_rect().end.y > card.footer.position.y or card.footer.get_rect().end.y > card.size.y:
					return _fail("art, label and coin spacing: " + card.id)
				card.mouse_entered.emit()
				await RenderingServer.frame_post_draw
				if not view.tip.visible or view.tip.description.text != run.catalog.description(definition, card.visual) or view.tip.heading.text != definition.name:
					return _fail("hover: " + card.id)
				card.mouse_exited.emit()
				card.secondary_pressed.emit()
				if not card.locked or not card.seal.visible: return _fail("lock: " + card.id)
				card.secondary_pressed.emit()
				if card.locked: return _fail("unlock: " + card.id)
				checked += 1
	print("PASS: %d market editions and matching hover text" % checked)
	quit()

const MarkProbe := preload("res://tests/card_mark_probe.gd")

func _status_footprint(folder: String) -> void:
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1200,720) if OS.get_cmdline_user_args().has("wide") else Vector2i(800,480)
	root.gui_disable_input = true
	var catalog := MintCatalog.from_baseline()
	var run := MintRun.new(catalog,612)
	run.level = 8
	run.coins = 420
	var shop := MintIntermission.new(run)
	var rack = load("res://scenes/shop.tscn").instantiate()
	rack.state = shop
	var choices := [["sun_blessing","blue"],["fast_sunflower_card","purple"],["satellite_orbit","white"],["digestive_tablet","gold"]]
	if OS.get_cmdline_user_args().has("corners"):
		choices = [["membership_card","blue"],["ice_pea","gold"],["orderly_garden","purple"],["slow_chew","white"]]
	var offers: Array = []
	for choice in choices:
		offers.append({"id":choice[0],"rarity":choice[1],"kind":"passive","price":42})
	shop.offers.passives = offers
	root.add_child(rack)
	await create_timer(0.45).timeout
	if not await _capture(folder,"shelf-clear"): return _fail("shelf baseline")
	var locks := []
	var checks := []
	for i in choices.size():
		var card: MintCard = rack.market_cards.passives[i][0]
		card.secondary_pressed.emit()
		await create_timer(0.48).timeout
		if not card.locked or not card.seal.visible or not card.coin_mark.visible: return _fail("lock or price missing")
		locks.append(MarkProbe.solid_overlap(card))
		if i in [0,1] and not await _capture(folder,"locked-%d" % i): return _fail("shelf lock")
		card.secondary_pressed.emit()
		if card.locked or card.seal.visible: return _fail("unlock")
	if run.coins != 420: return _fail("lock changed wallet")
	root.remove_child(rack)
	rack.queue_free()
	var reward := MintReward.new(MintRun.new(catalog,522),false)
	reward.offers = offers
	var view = load("res://scenes/reward.tscn").instantiate()
	view.state = reward
	root.add_child(view)
	await process_frame
	for i in choices.size():
		var card: MintCard = view.cards[i]
		card.pressed.emit()
		await create_timer(0.25).timeout
		if not card.selected or not card.seal.visible or view.get_node("Actions/Confirm").disabled: return _fail("selection missing")
		checks.append(MarkProbe.solid_overlap(card))
		if i in [0,1] and not await _capture(folder,"reward-%d" % i): return _fail("selection image")
		card.pressed.emit()
		if card.selected or card.seal.visible: return _fail("deselection")
	print("MOTION solid overlaps lock ",locks," selection ",checks)
	if locks.min() < 0 or checks.min() < 0: return _fail("could not sample opaque regions")
	if locks.max() != 0 or checks.max() != 0: return _fail("settled card mark overlaps the emblem")
	print("PASS: live lock, unlock, unchanged coins, reward pick and clear across four frame grades")
	quit()

func _capture(folder: String, name: String) -> bool:
	await RenderingServer.frame_post_draw
	var status := root.get_texture().get_image().save_png(folder.path_join(name + ".png"))
	await process_frame
	return status == OK

func _fail(reason: String) -> void:
	printerr("FAIL: " + reason)
	quit(1)
