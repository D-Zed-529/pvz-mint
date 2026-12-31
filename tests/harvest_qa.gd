extends SceneTree

const WISDOM:=preload("res://scripts/campaign/wisdom.gd")
var folder: String
var storage:=MintBackyards.new()

func _initialize() -> void: call_deferred("_run")

func _frames() -> void:
	for i in 8: await process_frame

func _fail(where: String) -> void:
	printerr("FAIL "+where)
	quit(1)

func find(id: String) -> Control:
	return current_scene.find_child(id,true,false) as Control

func click(c: Control) -> void:
	var center:=c.get_global_rect().get_center()
	for down in [true,false]:
		var e:=InputEventMouseButton.new()
		e.position=center
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=down
		root.push_input(e,true)

func _key(code: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	root.push_input(e)

func hover(c: Control) -> void:
	var e:=InputEventMouseMotion.new()
	e.position=c.get_global_rect().get_center()
	e.relative=Vector2(4,3)
	root.push_input(e,true)

func _tray_bounds(frame: Control) -> Rect2:
	return frame.get_global_transform() * Rect2(Vector2.ZERO, frame.size)

func _empty_tray(frame_name: String, label_name: String, copy: String, list_name: String) -> bool:
	var frame := find(frame_name) as NinePatchRect
	var label := find(label_name) as Label
	if frame == null or label == null or find(list_name) != null: return false
	var bounds := _tray_bounds(frame)
	if label.text != copy or label.horizontal_alignment != HORIZONTAL_ALIGNMENT_CENTER or not bounds.is_equal_approx(label.get_global_rect()):
		return false
	for child: Node in frame.get_parent().get_children():
		if child == frame or child == label or not (child is Control) or not child.is_visible_in_tree(): continue
		if bounds.encloses(_tray_bounds(child)): return false
	return true

func _match_trays() -> bool:
	var passive := _tray_bounds(find("PausePassiveFrame"))
	var active := _tray_bounds(find("PauseItemFrame"))
	return (is_equal_approx(passive.position.y, active.position.y) and
		is_equal_approx(passive.size.x, active.size.x) and passive.end.x + 16.0 <= active.position.x)

func shot(name: String) -> void:
	if DisplayServer.get_name()=="headless": return
	await create_timer(.53).timeout
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(folder.path_join(name+".png"))!=OK: _fail("image save")

func _report_fixture(campaign: Variant, count: int) -> void:
	campaign.battle.now = 147000
	campaign.battle.collected_sun = 1825
	campaign.run.coins = 286
	var choices := {"prepared_bag":"blue", "thorn_nut":"purple", "trade_genius":"white", "supermarket":"gold",
		"boss_hunter":"gold", "supersonic_pea":"purple", "auto_collect_sun":"blue", "potato_chain":"purple"}
	for id: String in choices:
		if campaign.run.passives.size() == count: break
		campaign.run.passives[id] = choices[id]

func _enter_battle(campaign: Variant) -> void:
	campaign._new_battle()
	await _frames()
	if campaign.boss_intro_active:
		click(campaign.modal.get_node("BossIntro/Confirm"))
		await _frames()

func _run() -> void:
	var args:=OS.get_cmdline_user_args()
	folder=args[0].replace("\\","/").simplify_path()
	if not OS.get_user_data_dir().replace("\\","/").simplify_path().begins_with(folder+"/"): return _fail("unsafe test profile")
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(800,480) if args.has("small") else Vector2i(1200,720)
	if change_scene_to_file("res://scenes/title.tscn")!=OK: return _fail("title")
	await _frames()
	click(current_scene.get_node("Stack/Continue"))
	await _frames()
	click(find("Yard1"))
	await _frames()
	var campaign: Variant=current_scene
	click(find("OpenGrowth"))
	await _frames()
	hover(find("GrowthNode1"))
	await _frames()
	if find("DetailEffect").text!="+1%" or not find("DetailAction").text.contains("需要 1 肥料"): return _fail("empty wallet tooltip")
	click(find("GrowthNode1"))
	if MintBackyards.first_leaf_is_unlocked(storage.load_yard(1)): return _fail("free unlock")
	campaign._show_yard(1)
	var catalog: MintCatalog=root.get_node("Library").catalog
	for loss in [10,20,30,13,0]:
		campaign._start_campaign(catalog.tuning.DEFAULT_PLANT_LOADOUT)
		campaign.run.rng.seed = -8253019 - loss
		var start_points: int = storage.describe(1).points
		var token: String = campaign.run.harvest_token()
		var earned := 0
		for level in [10,20,30]:
			if loss > 0 and loss <= level: break
			campaign.run.level = level
			await _enter_battle(campaign)
			campaign.battle.sun = 0
			campaign.battle.done = true
			campaign.battle.zombies_defeated = 81 + int(level)
			campaign.battle.plants_planted = 23 + int(level)
			if level == 30:
				_report_fixture(campaign, 8)
				for id: String in catalog.passives:
					if campaign.run.passives.size() >= 13: break
					if not campaign.run.passives.has(id): campaign.run.passives[id] = catalog.passives[id].rarities[0]
			campaign._battle_ended(true)
			await _frames()
			earned += 1
			if level < 30:
				if campaign.mode != "reward" or find("HarvestGain") != null or storage.describe(1).points != start_points: return _fail("midrun %s" % level)
				campaign._restore(storage.read(1))
				await _frames()
				if campaign.mode != "reward" or campaign.run.boss_victories.size() != earned or storage.describe(1).points != start_points: return _fail("resume before gold")
				campaign._open_shop()
				campaign._restore(storage.read(1))
				await _frames()
				if campaign.mode != "shop" or campaign.run.boss_victories.size() != earned: return _fail("resume from shop")
		if loss > 0:
			campaign.run.level = loss
			await _enter_battle(campaign)
			campaign.battle.zombies_defeated = 67 + int(loss)
			campaign.battle.plants_planted = 19 + int(loss)
			if loss == 20:
				_report_fixture(campaign, 8)
				var before: Array = campaign.run.passives.keys()
				var expected := ["supermarket", "boss_hunter", "thorn_nut", "supersonic_pea", "potato_chain", "prepared_bag", "auto_collect_sun", "trade_genius"]
				_key(KEY_ESCAPE)
				await _frames()
				var pause := find("PausePassives") as ScrollContainer
				if pause == null: return _fail("Esc passive list not found")
				var frame := find("PausePassiveFrame") as NinePatchRect
				var inner := frame.get_global_transform() * Rect2(Vector2(37, 37), frame.size - Vector2(74, 74))
				if not inner.grow(-7.0).encloses(pause.get_global_rect()): return _fail("passive rows touch frame trim")
				if not _match_trays() or not _empty_tray("PauseItemFrame", "PauseItemsEmpty", "暂无道具", "PauseItems"):
					return _fail("empty active tray needs its own wood frame and centered text only")
				var ids: Array = []
				for row in pause.get_child(0).get_children(): ids.append(row.get_meta("stock_id"))
				if ids != expected or before != campaign.run.passives.keys(): return _fail("Esc rarity order or mutated inventory")
				var tones := {"white": Color("#f7f5ef"), "blue": Color("#9ddaff"), "purple": Color("#dfb1ff"), "gold": Color("#ffda75")}
				for row: Button in pause.get_child(0).get_children():
					var tone: Color = tones[campaign.run.passives[row.get_meta("stock_id")]]
					for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
						if row.get_theme_color(state) != tone: return _fail("quality name ink or interaction tint")
				var full: Dictionary = campaign.run.passives.duplicate()
				_key(KEY_ESCAPE)
				await _frames()
				for id: String in catalog.passives:
					if campaign.run.passives.size() >= 19: break
					if not campaign.run.passives.has(id):
						campaign.run.passives[id] = catalog.passives[id].rarities[0]
				_key(KEY_ESCAPE)
				await _frames()
				pause = find("PausePassives")
				var scrolling := pause.get_v_scroll_bar()
				if scrolling.max_value <= scrolling.page: return _fail("long passive list does not scroll")
				await shot("pause-many")
				pause.scroll_vertical = 9999
				await _frames()
				var last := pause.get_child(0).get_child(-1) as Button
				if not pause.get_global_rect().grow(1).encloses(last.get_global_rect()): return _fail("last passive is cut off")
				await shot("pause-last")
				_key(KEY_ESCAPE)
				await _frames()
				campaign.run.passives = {"trade_genius":"white", "prepared_bag":"blue", "thorn_nut":"purple", "boss_hunter":"gold"}
				_key(KEY_ESCAPE)
				await _frames()
				if not _match_trays(): return _fail("passive tray shifted when no active items")
				await shot("pause-four-rarities")
				var focus_row := find("PausePassives").get_child(0).get_child(0) as Button
				hover(focus_row)
				await _frames()
				if not find("PausePage").tip.visible: return _fail("missing passive tooltip")
				await shot("pause-hover")
				_key(KEY_ESCAPE)
				await _frames()
				var item_key: String = str(catalog.items.keys()[0]) + "|white"
				campaign.run.active_items[item_key] = 1
				_key(KEY_ESCAPE)
				await _frames()
				var stocked := find("PauseItems") as ScrollContainer
				if stocked == null or stocked.get_child(0).get_child_count() != 1 or find("PauseItemsEmpty") != null:
					return _fail("stocked active item not displayed")
				if not _match_trays(): return _fail("stocked trays not aligned")
				await shot("pause-stocked")
				hover(stocked.get_child(0).get_child(0))
				await _frames()
				if not find("PausePage").tip.visible or find("PausePage").tip.heading.text != catalog.items[item_key.get_slice("|", 0)].name:
					return _fail("active item hover tooltip")
				await shot("pause-active-hover")
				_key(KEY_ESCAPE)
				await _frames()
				campaign.run.passives.clear()
				_key(KEY_ESCAPE)
				await _frames()
				var vacant := find("PausePassiveFrame") as NinePatchRect
				var single := find("PauseItemFrame") as NinePatchRect
				if not _match_trays() or not _empty_tray("PausePassiveFrame", "PausePassivesEmpty", "暂无被动能力", "PausePassives"):
					return _fail("empty passive tray needs its own wood frame and centered text only")
				if not is_equal_approx(_tray_bounds(vacant).size.y, _tray_bounds(single).size.y):
					return _fail("empty and single-entry trays have different rows")
				await shot("pause-items-only")
				_key(KEY_ESCAPE)
				await _frames()
				campaign.run.passives = full.duplicate()
				campaign.run.passives.prepared_bag = "gold"
				for key: String in ["shopping_catalog", "first_aid", "coin_magnet", "lucky_coin", "melon_meteor"]:
					if not campaign.run.add_item(key, "blue", 12): return _fail("stocked item fixture")
				_key(KEY_ESCAPE)
				await _frames()
				var column := find("PauseItems") as ScrollContainer
				pause = find("PausePassives")
				if column.get_child(0).get_child_count() != 6: return _fail("full bag count")
				var second := column.get_child(0).get_child(1) as Button
				if second.get_child(0).text != "×12" or second.get_child(0).get_rect().end.x > second.size.x:
					return _fail("stack count bounds")
				await shot("pause-both-lists")
				column.scroll_vertical = 9999
				await _frames()
				if column.scroll_vertical == 0 or pause.scroll_vertical > 0:
					return _fail("independent item scrolling")
				await shot("pause-last-items")
				_key(KEY_ESCAPE)
				await _frames()
				campaign.run.passives.clear()
				campaign.run.active_items.clear()
				_key(KEY_ESCAPE)
				await _frames()
				if (not _match_trays() or
						not _empty_tray("PauseItemFrame", "PauseItemsEmpty", "暂无道具", "PauseItems") or
						not _empty_tray("PausePassiveFrame", "PausePassivesEmpty", "暂无被动能力", "PausePassives")):
					return _fail("both empty trays should match with no blockers")
				await shot("pause-empty")
				campaign.run.passives = full
				_key(KEY_ESCAPE)
				await _frames()
				if find("PausePassives") != null: return _fail("Esc did not return to battle")
			if loss == 13:
				for key: String in catalog.passives:
					campaign.run.passives[key] = "gold"
					if campaign.run.passives.size() == 18: break
			campaign._battle_ended(false)
			await _frames()
		# The simulated clear uses none of the ten starting plants, items,
		# shovel, mowers or refreshes. Each new achievement also pays one bag.
		if loss == 0:
			if storage.achievements(1).size() != 14: return _fail("clean clear achievements")
			earned += 14
		if campaign.mode != "end" or find("HarvestGain").text != "+%d 袋肥料" % earned: return _fail("terminal receipt %s" % loss)
		if storage.describe(1).points != start_points + earned or storage.describe(1).active: return _fail("terminal bank %s" % loss)
		var garden := "garden_after_loss.png" if loss > 0 else "garden_at_dawn.png"
		if find("HarvestContinue") != null or find("GardenBackdrop").texture.resource_path.get_file() != garden: return _fail("wrong garden for outcome")
		var report = campaign.get_node("Stage").get_child(0)
		if loss > 0 and not report.kicker_label.text.ends_with("倒在第 %d 关" % loss): return _fail("loss level")
		if report.unlocked_achievements.is_empty() and is_instance_valid(report.ach_panel): return _fail("empty achievement panel")
		if find("HarvestBalance") != null or report.save_error.visible: return _fail("unexpected settlement note")
		if loss == 0 and not report.boss_label.text.ends_with("10 / 20 / 30"): return _fail("campaign victories")
		if find("Report").get_rect().end.y > 580 or find("Retry").get_global_rect().end.y > 586 or find("Back").get_global_rect().end.x > 980:
			return _fail("report bounds")
		if loss == 20:
			var visible_ids: Array = []
			for card in find("Badges").get_child(0).get_children(): visible_ids.append(card.get_meta("passive_id"))
			if visible_ids != ["supermarket", "boss_hunter", "thorn_nut", "supersonic_pea", "potato_chain", "prepared_bag", "auto_collect_sun", "trade_genius"]:
				return _fail("end report rarity order")
		if loss == 13:
			var strip := find("Badges") as ScrollContainer
			var prev := find("BadgePrevious") as Button
			var next := find("BadgeNext") as Button
			if strip == null or prev == null or next == null or not prev.disabled or next.disabled: return _fail("badge paging start")
			var rack := strip.get_child(0) as HBoxContainer
			if rack.get_child_count() != 18: return _fail("stress badge count")
			if prev.icon == null or next.icon == null or prev.icon == next.icon or not next.text.is_empty() or not prev.text.is_empty():
				return _fail("wood pager art")
			if prev.size.x < 48 or next.size.x < 48: return _fail("wood arrow hit box")
			await shot("report-wood-arrows")
			for page in range(5):
				if next.disabled: break
				click(next)
				await _frames()
				var visible := 0
				for card: Control in rack.get_children():
					var bounds := card.get_global_rect()
					if strip.get_global_rect().intersects(bounds):
						if not strip.get_global_rect().grow(1).encloses(bounds): return _fail("sliver of badge after paging")
						visible += 1
				if visible != 6: return _fail("full six-card opening")
				if page == 0: await shot("report-middle")
			if not next.disabled or prev.disabled or strip.scroll_horizontal <= 0: return _fail("badge paging end")
			var final_icon := rack.get_child(17) as Control
			if final_icon.get_global_rect().end.x > strip.get_global_rect().end.x + 1: return _fail("last badge clipped")
			await shot("run-last-badges")
			for page in range(5):
				if prev.disabled: break
				click(prev)
				await _frames()
			if not prev.disabled or next.disabled or strip.scroll_horizontal != 0: return _fail("badge paging returns")
		if loss == 20 and find("BadgeNext") != null: return _fail("badge paging shown with no overflow")
		if loss == 0:
			var forward := find("BadgeNext") as Button
			var back := find("BadgePrevious") as Button
			if forward == null or back == null or not back.disabled or forward.disabled: return _fail("clear pager start")
			await shot("report-clear-first")
			for i in 4:
				if forward.disabled: break
				click(forward)
				await _frames()
			var area := find("Badges") as ScrollContainer
			if not forward.disabled or not area.get_global_rect().grow(1).encloses(area.get_child(0).get_child(-1).get_global_rect()):
				return _fail("clear pager last card")
			await shot("report-clear-last")
			for i in 4:
				if back.disabled: break
				click(back)
				await _frames()
			if not back.disabled or area.scroll_horizontal != 0: return _fail("clear pager return")
		if loss == 10:
			await shot("run-empty")
			var failed: Variant = campaign.get_node("Stage").get_child(0)
			failed.record_error = true
			failed.refresh_harvest()
			await _frames()
			if not failed.retry.disabled or not failed.back.disabled or not failed.record_button.visible or not failed.save_error.visible:
				return _fail("failed write permits exit or has no retry")
			if failed.record_button.get_global_rect().end.x > 982: return _fail("save retry outside frame")
			click(failed.record_button)
			await _frames()
			if failed.record_error or failed.record_button.visible or failed.retry.disabled or failed.back.disabled or failed.save_error.visible:
				return _fail("successful write did not restore actions")
			if storage.describe(1).points != start_points + earned: return _fail("repeat payout after retry")
		if loss in [0,20]: await shot("run-clear" if loss == 0 else "run-defeat-20")
		if storage.settle_run(1, token, campaign.run.level, loss == 0, campaign.run.boss_victories) != OK or storage.describe(1).points != start_points + earned: return _fail("duplicate terminal receipt")
		if campaign.mode != "end" or campaign.get_node("Stage").get_child(0).won != (loss == 0): return _fail("terminal report")
		if loss == 20:
			click(find("Retry"))
			await _frames()
			if campaign.mode != "yard" or find("HarvestContinue") != null: return _fail("extra page after one click")
	if storage.describe(1).clears != 1 or storage.describe(2).points != 0: return _fail("history and slot scope")
	campaign._start_campaign(catalog.tuning.DEFAULT_PLANT_LOADOUT)
	campaign.run.level = 10
	await _enter_battle(campaign)
	var legacy := storage.load_yard(1)
	var old_token: String = campaign.run.harvest_token()
	legacy.growth.boss_yields[old_token] = [10]
	legacy.campaign = MintCheckpoint.pack(campaign.battle, null, {"harvest_pending": true})
	legacy.campaign.run_state.erase("boss_victories")
	if storage._persist(1,legacy) != OK: return _fail("legacy fixture")
	var old_points: int = legacy.growth.points
	campaign._restore(storage.read(1))
	await _frames()
	if campaign.mode != "reward" or storage.describe(1).points != old_points: return _fail("legacy no intermediate receipt")
	campaign.run.level = 20
	await _enter_battle(campaign)
	campaign._battle_ended(false)
	await _frames()
	if storage.describe(1).points != old_points or find("HarvestGain").text != "+1 袋肥料": return _fail("legacy no double pay")
	var bank := storage.load_yard(1)
	bank.growth.points = 3
	if storage._persist(1,bank) != OK: return _fail("tree QA wallet")
	campaign._show_yard(1)
	await _frames()
	click(find("OpenGrowth"))
	await _frames()
	hover(find("GrowthNode1"))
	await _frames()
	await shot("first-leaf")
	click(find("GrowthNode1"))
	await create_timer(1.61).timeout
	if storage.describe(1).points!=2 or not MintBackyards.first_leaf_is_unlocked(storage.load_yard(1)) or not find("GrowthNode2").visible:
		return _fail("debit and branching")
	hover(find("GrowthNode4"))
	await _frames()
	if find("DetailEffect").text != "+25" or not find("DetailAction").text.contains("3 "):
		return _fail("boss leaf must show 3 fertilizer and +25")
	click(find("GrowthNode4"))
	if storage.describe(1).points != 2: return _fail("sun leaf bought with only two fertilizer")
	hover(find("GrowthNode3"))
	await _frames()
	await shot("gold-leaf")
	click(find("GrowthNode3"))
	await create_timer(1.06).timeout
	if storage.describe(1).points!=0: return _fail("gold unlock costs 2")
	if storage.nourish_leaf(1,13)!=ERR_UNAUTHORIZED or storage.nourish_leaf(1,2)!=ERR_ALREADY_EXISTS: return _fail("locked or duplicate mutation")
	var yard:=storage.load_yard(1)
	yard.growth.points=46
	if storage._persist(1,yard)!=OK: return _fail("seed full-tree QA wallet")
	var total:=0
	for i in WISDOM.nodes().size():
		var node: Dictionary=WISDOM.nodes()[i]
		total+=int(node.cost)
		if i==0 or i==2: continue
		if storage.nourish_leaf(1,i)!=OK: return _fail("node %d" % i)
	if total!=48 or storage.describe(1).points!=1: return _fail("tree cost")
	var run:=MintRun.new(catalog,8)
	run.plant_loadout=["peashooter","starfruit","corn_thrower","jalapeno","sunflower","wallnut"]
	run.apply_wisdom({})
	if run.wisdom_can_draw("fire_pea","gold") or run.wisdom_can_draw("homing_squash","gold") or not run.wisdom_can_draw("cold_star","gold") or run.wisdom_can_draw("ice_fire","gold"):
		return _fail("rank-specific unlock gate")
	var single_gold := []
	for id: String in catalog.passives:
		if catalog.passives[id].rarities == ["gold"]: single_gold.append(id)
	if single_gold.size() != 10: return _fail("fixture: ten single-tier gold passives")
	for id: String in single_gold:
		if run.wisdom_can_draw(id, "gold"): return _fail("unlocked by default: " + id)
	run.apply_wisdom({"xin_ya": true, "fire_pea": true})
	if not run.wisdom_can_draw("fire_pea", "gold") or run.wisdom_can_draw("ice_fire", "gold"):
		return _fail("ice-fire must use its own leaf, not the fire shooter leaf")
	for leaf: Dictionary in WISDOM.nodes():
		if leaf.kind == "sun" and leaf.cost != 3: return _fail("sun leaf cost")
		if leaf.kind == "ability" and (leaf.cost != 2 or leaf.ability not in single_gold):
			return _fail("gold leaf cost or rarity")
	run.apply_wisdom(MintBackyards.wisdom_flags(storage.load_yard(1)))
	for id: String in single_gold:
		if not run.wisdom_can_draw(id, "gold"): return _fail("still blocked: " + id)
	if not run.wisdom_can_draw("gatling_pea", "purple"): return _fail("purple was gated")
	run.level=11
	if run.passive_rarity_weights()!=PackedFloat32Array([50,28,16,6]) or not run.wisdom_can_draw("homing_squash","gold") or not run.wisdom_can_draw("ice_fire","gold"):
		return _fail("stacked odd table")
	if run.shop_lock_capacity() != 4 or run.wisdom_offer_price(137)!=123 or run.effective_price(137)!=137:
		return _fail("one rounded discount / base preserved")
	for kind in ["item","passive"]:
		for attempt in 40:
			var offer:=run.roll_shop_offer(kind)
			if offer.is_empty() or int(offer.price)!=floori(int(offer.base_price)*0.9): return _fail("all shelf prices")
	run.level=10
	if MintBattle.new(run).sun!=175 or not run.wisdom_can_draw("fire_pea","gold") or run.passive_rarity_weights()!=PackedFloat32Array([55,28,13,4]):
		return _fail("boss sun or even odds")
	run.level=11
	if MintBattle.new(run).sun!=100: return _fail("regular sun")
	campaign._show_growth()
	await _frames()
	var tree:=find("TreeWorld").get_parent()
	if tree.growth_count!=24 or tree.cel.texture.atlas.resource_path.get_file()!="connected_broadleaf.png" or tree.camera_limit<=0:
		return _fail("mature save reload")
	await shot("full-tree-roots")
	tree._pan(tree.camera_limit,.22)
	await create_timer(.28).timeout
	await shot("full-tree-crown")
	for i in WISDOM.nodes().size():
		var at: Vector2=tree._point(i)
		tree._set_camera(clampf(300.0-at.y,0.0,tree.camera_limit))
		var button:=find("GrowthNode%d" % (i+1))
		if not button.visible or not button._has_point(button.size*.5): return _fail("leaf %d inaccessible" % i)
		if i >= 15:
			hover(button)
			await _frames()
			if not tree.tooltip.visible or tree.tip_label.text != WISDOM.nodes()[i].title:
				return _fail("new gold leaf hover %d" % i)
			if i in [15, 19]: await shot("gold-branch-%d" % (i + 1))
	print("PASS: matching Esc trays in all four stock states, text-only empty, separate item quantities, hover and scroll; four Esc name colors + stable gold/purple/blue/white in Esc and report; 18 badges / end to end paging; final-only harvest (0/1/2/3 plus achievements); intermediate gold and resume; legacy idempotence; 24 leaves / 48 fertilizer; four shop locks; 10% shop; 50/28/16/6 odd; +75 boss sun; rank gates")
	quit()
