extends SceneTree

var errors := 0

func _initialize() -> void:
	call_deferred("_test")

func _expect(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL: ", message)

func _test() -> void:
	var view = load("res://scenes/campaign.tscn").instantiate()
	var temp_root := OS.get_environment("TEMP").path_join("pvz-mint-campaign-" + str(OS.get_process_id()))
	view.storage = MintBackyards.new(temp_root, temp_root.path_join("yards"))
	root.add_child(view)
	current_scene = view
	await process_frame
	_expect(view.mode == "slots", "从选档开始")
	view._pick_slot(2, "new", "empty")
	_expect(view.mode == "seeds", "新档打开种子台")
	var table = view.get_node("Stage").get_child(0)
	table._fill()
	table.accepted.emit(table.choices)
	_expect(view.mode == "game" and view.run.level == 1 and view.run.plant_loadout.size() == 10, "编队跟随战斗")
	view.battle.sun = 0
	view.battle.done = true
	view._battle_ended(true)
	_expect(view.mode == "reward" and not view.reward.gold, "奇数关结算进入普通奖励")
	var offer: Dictionary = view.reward.offers[0]
	view.reward.toggle(0)
	var screen = view.get_node("Stage").get_child(0)
	screen._claim()
	_expect(view.mode == "game" and view.run.level == 2 and view.run.has_passive(offer.id), "确认领取并继续下一关")
	view.battle.sun = 0
	view.battle.done = true
	view._battle_ended(true)
	_expect(view.mode == "shop", "偶数关进商店")
	_expect(view.shop_view.get_node("Build/List/Owned").get_child_count() == view.run.passives.size()
		and view.shop_view.owned.any(func(entry: Array) -> bool: return entry[1] == "passive" and entry[2] == offer.id), "能力列表包含关卡奖励获得的能力")
	view.run.coins = 1000
	var item: Dictionary = view.shop.offers.items[0]
	var cost: int = view.run.shop_purchase_price(item)
	_expect(view.shop.buy(item) and view.run.coins == 1000 - cost and item.sold, "商店购买成交扣金币并售罄")
	var locked: Dictionary = view.shop.offers.passives[0]
	view.run.toggle_shop_lock(locked)
	_expect(view.shop.refresh() and view.run.same_offer(view.shop.offers.passives[0], locked), "右键同一数据路径：刷新保留锁定")
	view._pause()
	_expect(view.modal != null and view.shop_view.suspended, "暂停覆盖商店并冻结货架")
	view._save_and_exit()
	var saved: Dictionary = view.storage.read(2)
	_expect(saved.scene == "shop" and saved.shop.offers.passives[0].id == locked.id, "从暂停菜单保存当前商店")
	await process_frame
	view = load("res://scenes/campaign.tscn").instantiate()
	root.add_child(view)
	current_scene = view
	view._restore(saved)
	_expect(view.mode == "shop" and view.run.level == 2 and view.run.coins == saved.run_state.coins, "从商店档原位继续")
	_expect(view.shop_view.get_node("Build/List/Owned").get_child_count() == view.run.passives.size(), "能力列表随商店档恢复")
	view.run.level = 10
	view._new_battle()
	view.battle.sun = 0
	view._battle_ended(true)
	_expect(view.mode == "reward" and view.reward.gold, "10关先出金色奖励")
	view.get_node("Stage").get_child(0).advanced.emit()
	_expect(view.mode == "shop", "金色奖励之后才进商店")
	view.run.level = 30
	view._new_battle()
	view.battle.sun = 0
	view._battle_ended(true)
	_expect(view.mode == "end", "30关后直接最终胜利")
	var end = view.get_node("Stage").get_child(0)
	var cue: AudioStreamPlayer = end.get_children().filter(func(node: Node) -> bool: return node is AudioStreamPlayer)[0]
	if cue.playing: await cue.finished
	end.back.pressed.emit()
	await create_timer(0.08).timeout
	_expect(current_scene != null and current_scene.scene_file_path == "res://scenes/title.tscn", "胜利结算可以回到标题")
	if errors == 0: print("PASS: 选档、编队、奇偶关、奖励、商店、暂停保存、续档、10/30关转场")
	await preload("res://tests/scene_cleanup.gd").finish(self, current_scene)
	quit(1 if errors else 0)
