extends SceneTree
var failed := false
func check(ok: bool, reason: String) -> void:
	if not ok:
		push_error(reason)
		failed = true
func _initialize() -> void:
	call_deferred("_exercise")
func _exercise() -> void:
	var app := OS.get_environment("APPDATA").replace("\\", "/").simplify_path()
	var temp := OS.get_environment("TEMP").replace("\\", "/").simplify_path()
	if app.get_base_dir() != temp or not app.get_file().begins_with("Mint-ShopFeedback-"):
		check(false, "requires a fresh isolated APPDATA")
		quit(1)
		return
	change_scene_to_file("res://scenes/title.tscn")
	await process_frame
	await process_frame
	current_scene.get_node("Stack/Play").pressed.emit()
	var stage = current_scene
	stage.get_node("Stage").get_child(0).get_node("Yard2").pressed.emit()
	stage.get_node("Stage").get_child(0).get_node("NewCampaign").pressed.emit()
	stage.get_node("Stage").get_child(0).get_node("Bottom/Fill").pressed.emit()
	stage.get_node("Stage").get_child(0).get_node("Bottom/Start").pressed.emit()
	var campaign: MintRun = stage.run
	check(campaign != null and stage.mode == "game", "title to campaign entry")
	var world: MintBattle = stage.battle
	var p := world.add_plant("sunflower", Vector2i(1, 1))
	var neighbor := world.add_plant("sunflower", Vector2i(2, 1))
	campaign.add_item("fertilizer", "white")
	check(MintItems.activate_in_battle(world, "fertilizer|white", p.bounds.get_center()), "fertilizer valid target")
	check(p.fertilizer_until > world.now and neighbor.fertilizer_until <= world.now, "fertilizer strengthens only the target")
	world.active_item_until = world.now
	campaign.add_item("sun_battery", "white")
	var sun_before := world.sun
	var drops_before := world.suns.size()
	check(MintItems.activate_in_battle(world, "sun_battery|white", p.bounds.get_center()), "sun battery used")
	check(world.sun == sun_before and world.suns.size() == drops_before + 2, "sun battery waits for collection")
	campaign.rng.seed = 54129
	check(campaign.acquire_passive("trinity", "gold"), "grant trinity through model")
	await process_frame
	await process_frame
	check(is_instance_valid(stage.modal), "trinity modal visible")
	if is_instance_valid(stage.modal):
		var receipt = stage.modal.get_node("TrinityReceipt")
		# This is the same catalog reward card, not a row of generic buttons.
		check(receipt.cards.size() == 3, "three approved reward cards")
		check(receipt.get_node("EliteFrame").texture.resource_path.ends_with("elite_notice_frame.svg"), "uses approved campaign frame")
		check(not receipt.tip.visible and not receipt.has_node("RewardParchment") and not receipt.has_node("InspectHint"), "no inline explanation or visible float by default")
		var index := 0
		for card: MintCard in receipt.cards:
			card.mouse_entered.emit()
			var rank := String(campaign.passives[card.id])
			var ability: Dictionary = campaign.catalog.passives[card.id]
			check(card.reward_listing and card.surface.texture == MintCard.frame_texture(rank) and card.visual == rank, "card uses actual earned rarity and frame")
			check(receipt.tip.visible and receipt.tip.description.text == campaign.catalog.description(ability, rank)
				and receipt.tip.heading.text == card.caption.text, "hover shows actual earned ability")
			for adjacent_card: MintCard in receipt.cards:
				check(not receipt.tip.get_global_rect().intersects(adjacent_card.get_global_rect()), "floating parchment never overlaps cards")
			check(root.get_visible_rect().encloses(receipt.tip.get_global_rect()), "floating parchment stays in viewport")
			if index > 0: receipt.cards[index - 1].mouse_exited.emit()
			check(receipt.tip.visible and receipt.tip.source == card, "stale leave does not hide next card")
			index += 1
		_export_trinity(receipt, OS.get_cmdline_user_args())
		receipt.cards.back().mouse_exited.emit()
		check(not receipt.tip.visible, "leave hides hover")
		receipt.cards[0].grab_focus()
		await process_frame
		check(receipt.tip.visible, "keyboard focus also shows details")
		check(receipt.button.text == "确定", "literal Confirm action")
		var point: Vector2 = receipt.button.get_global_rect().get_center()
		for down: bool in [true, false]:
			var event := InputEventMouseButton.new()
			event.button_index = MOUSE_BUTTON_LEFT
			event.position = point
			event.pressed = down
			root.push_input(event, true)
		check(stage.modal == null and not stage.battle_view.suspended, "Continue resumes battle via Control input")
	var no_grants: Array[Dictionary] = []
	stage._show_trinity_result(no_grants)
	check(stage.modal.get_node("TrinityReceipt").cards.is_empty(), "empty receipt has no ghost cards")
	stage._close_overlay()
	await _check_simultaneous_intro(stage, campaign)
	campaign.passives.clear()
	campaign.passives = {"sharpshooter": "white", "trinity": "gold"}
	campaign.coins = 100
	campaign.base_item_slots = 4
	campaign.add_item("lucky_coin", "gold", 2)
	campaign.add_item("shopping_catalog", "blue")
	campaign.add_item("fertilizer", "white")
	stage._open_shop()
	await process_frame
	await process_frame
	var view = stage.shop_view
	var trade_offer := {"kind": "passive", "id": "trade_genius", "rarity": "blue", "price": 10}
	view.state.offers.passives[0] = trade_offer
	view.update_market(false)
	check(not campaign.shop_sale_available, "no sale before trade genius")
	view.market_cards.passives[0][0].pressed.emit()
	check(trade_offer.sold and campaign.shop_sale_available, "buying trade genius unlocks sale immediately in same shop")
	check(view.owned[0][2] == "trinity" and view.owned[1][2] == "trade_genius", "passive ledger sorted")
	var owned_by_key := {}
	for row in view.owned: owned_by_key[row[2]] = row[0]
	owned_by_key["lucky_coin|gold"].pressed.emit()
	check(view.owned_actions.get_child_count() == 3, "use/discard plus optional trade")
	var coins_before := campaign.coins
	view.owned_actions.get_child(0).pressed.emit()
	check(campaign.coins - coins_before in range(50, 201), "coin gains existing gold range")
	check(campaign.active_items["lucky_coin|gold"] == 1, "use consumes only one")
	for row in view.owned: owned_by_key[row[2]] = row[0]
	owned_by_key["fertilizer|white"].pressed.emit()
	check(view.owned_actions.get_child(0).disabled, "fertilizer not used in shop")
	owned_by_key["shopping_catalog|blue"].pressed.emit()
	check(not view.state.catalog_selected, "catalog not armed before use")
	view.owned_actions.get_child(0).pressed.emit()
	check(not campaign.active_items.has("shopping_catalog|blue") and view.catalog_count > 0, "catalog replaces offers via use")
	for row in view.owned: owned_by_key[row[2]] = row[0]
	owned_by_key["sharpshooter"].pressed.emit()
	check(view.owned_actions.get_child_count() == 1, "passive offers only sell")
	view.owned_actions.get_child(0).pressed.emit()
	check(not campaign.passives.has("sharpshooter"), "passive sold")
	check(not campaign.shop_sale_available, "sale used")
	var trade_upgrade := {"kind": "passive", "id": "trade_genius", "rarity": "purple", "price": 10}
	view.state.offers.passives[0] = trade_upgrade
	view.update_market(false)
	view.market_cards.passives[0][0].pressed.emit()
	check(trade_upgrade.sold and not campaign.shop_sale_available, "upgrading does not grant a second sale in the same shop")
	for row in view.owned: owned_by_key[row[2]] = row[0]
	owned_by_key["trinity"].pressed.emit()
	check(not is_instance_valid(view.owned_actions), "no second sale action in same shop")
	print("SHOP/TRINITY RESULT:", " FAIL" if failed else " PASS")
	quit(int(failed))



func _preview_box(control: Control) -> Array:
	var box := control.get_global_rect()
	return [box.position.x, box.position.y, box.size.x, box.size.y]

func _export_trinity(receipt, args: PackedStringArray) -> void:
	if args.is_empty(): return
	var folder := args[0]
	if not folder.begins_with(OS.get_environment("APPDATA")): return
	var frame: NinePatchRect = receipt.get_node("EliteFrame")
	frame.texture.get_image().save_png(folder.path_join("trinity-frame.png"))
	var paper_atlas := receipt.tip.paper.texture as AtlasTexture
	paper_atlas.atlas.get_image().get_region(Rect2i(paper_atlas.region)).save_png(folder.path_join("trinity-paper.png"))
	var hover_art: Image = receipt.tip.icon.texture.get_image()
	if hover_art != null: hover_art.save_png(folder.path_join("trinity-hover-icon.png"))
	var art := (receipt.button.get_theme_stylebox("normal") as StyleBoxTexture).texture
	art.get_image().save_png(folder.path_join("trinity-action.png"))
	var scene := []
	for index in receipt.cards.size():
		var card: MintCard = receipt.cards[index]
		card.surface.texture.get_image().save_png(folder.path_join("trinity-card-%d.png" % index))
		var emblem: Image = card.portrait.texture.get_image()
		if emblem != null: emblem.save_png(folder.path_join("trinity-emblem-%d.png" % index))
		scene.append({"name":card.caption.text, "rarity":card.footer.text, "x":card.position.x+card.get_parent().position.x, "y":card.position.y+card.get_parent().position.y,
			"w":card.size.x,"h":card.size.y,"name_y":card.caption.position.y,"rank_y":card.footer.position.y,
			"badge_y":card.portrait.position.y,"badge_size":card.portrait.size.y,"font_size":card.caption.get_theme_font_size("font_size")})
	var heading: Label = receipt.get_node("ReceiptTitle")
	var layout := {"cards":scene,"title":heading.text,"title_box":_preview_box(heading),"frame_box":_preview_box(frame),
		"action":receipt.button.text, "action_box":_preview_box(receipt.button), "hover_box":_preview_box(receipt.tip), "hover_icon":_preview_box(receipt.tip.icon),
		"hover_title":receipt.tip.heading.text,"title_tip_box":_preview_box(receipt.tip.heading), "hover_rank":receipt.tip.details.text,"rank_box":_preview_box(receipt.tip.details),
		"hover_effect":receipt.tip.description.text,"effect_box":_preview_box(receipt.tip.description),
		"hover_color":receipt.tip.details.get_theme_color("font_color").to_html(),
		"hover_px":receipt.tip.description.get_theme_font_size("font_size")}
	var manifest := FileAccess.open(folder.path_join("trinity-layout.json"),FileAccess.WRITE)
	manifest.store_string(JSON.stringify(layout))

func _check_simultaneous_intro(stage, campaign: MintRun) -> void:
	campaign.level = 9
	stage._open_reward(false)
	stage.reward.offers = [{"id": "trinity", "rarity": "gold"}]
	stage.reward.limit = 1
	var reward_view = stage.get_node("Stage").get_child(0)
	reward_view._draw_cards(false)
	reward_view.cards[0].pressed.emit()
	reward_view.get_node("Actions/Confirm").pressed.emit()
	await process_frame
	await process_frame
	check(campaign.level == 10 and stage.boss_intro_active and stage.modal.has_node("BossIntro")
		and not stage.modal.has_node("TrinityReceipt") and stage.battle_view.suspended, "boss warning survives adjacent reward grant")
	stage.modal.get_node("BossIntro/Confirm").pressed.emit()
	check(not stage.boss_intro_active and 10 in campaign.boss_intros_seen and stage.modal.has_node("TrinityReceipt"),
		"confirming boss reveals the queued receipt instead of losing it")
	stage.modal.get_node("TrinityReceipt/Confirm").pressed.emit()
	check(stage.modal == null and not stage.battle_view.suspended, "closing receipt releases the confirmed boss fight")

	campaign.level = 14
	campaign.coins = 100
	stage._open_shop()
	var shop_view = stage.shop_view
	var trinity_offer := {"kind": "passive", "id": "trinity", "rarity": "purple", "price": 10}
	shop_view.state.offers.passives[0] = trinity_offer
	shop_view.update_market(false)
	shop_view.market_cards.passives[0][0].pressed.emit()
	shop_view.get_node("Buttons/Next").pressed.emit()
	await process_frame
	await process_frame
	check(trinity_offer.sold and campaign.level == 15 and stage.elite_intro_active and stage.modal.has_node("EliteIntro")
		and not stage.modal.has_node("TrinityReceipt") and stage.battle_view.suspended, "elite warning survives adjacent shop grant")
	stage.modal.get_node("EliteIntro/Confirm").pressed.emit()
	check(not stage.elite_intro_active and 15 in campaign.elite_levels_seen and stage.modal.has_node("TrinityReceipt"),
		"confirming elite reveals the queued receipt")
	stage.modal.get_node("TrinityReceipt/Confirm").pressed.emit()
	check(stage.modal == null and not stage.battle_view.suspended and stage.pending_trinity_result == null,
		"receipt does not replay and starts the confirmed elite battle")
	campaign.level = 1
	stage._new_battle(false)
