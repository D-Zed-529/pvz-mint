extends SceneTree

func _initialize() -> void:
	var source := OS.get_cmdline_user_args()[0]
	var original := MintSaveSlots.read_path(source)
	var catalog := MintCatalog.from_baseline()
	var packed := MintLegacyImport.convert(catalog, original)
	if packed.is_empty():
		printerr("FAIL: 原版v4副本无法转换")
		quit(1)
		return
	var resumed := MintCheckpoint.restore(catalog, packed)
	var run: MintRun = resumed.run
	var exact: bool = run.level == original.run_state.level and run.coins == original.run_state.coins
	if packed.scene == "shop":
		exact = exact and resumed.shop.offers == original.shop_offers
	else:
		var battle: MintBattle = resumed.battle
		exact = exact and battle.sun == original.sun and battle.now == original.elapsed_time
		exact = exact and battle.plants.size() == original.plants.size() and battle.zombies.size() == original.zombies.size()
		if exact:
			battle.advance(1.0 / 60.0)
	if not exact:
		printerr("FAIL: 副本转换后的关卡、资源、实体或货单不符")
	else:
		print("PASS: Pygame v4 实际副本；关卡、金币及当前场景状态一致")
	quit(0 if exact else 1)

