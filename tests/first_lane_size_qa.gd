extends "res://tests/zombie_scale_qa.gd"

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty(): quit(2); return
	folder = args[0].replace("\\", "/").simplify_path()
	if not OS.get_user_data_dir().replace("\\", "/").simplify_path().begins_with(folder + "/"):
		printerr("Refusing a non-isolated save profile")
		quit(2)
		return
	scale_to_window = 0.8 if args.has("small") else 1.2
	root.size = Vector2i(800, 480) if args.has("small") else Vector2i(1200, 720)
	if change_scene_to_file("res://scenes/title.tscn") != OK: quit(2); return
	await _frames(10)
	_click(current_scene.get_node("Stack/Continue"))
	await _frames(10)
	var campaign = current_scene
	_click(_find("Yard1"))
	await _frames(10)
	_click(_find("NewCampaign"))
	await _frames(10)
	_click(_find("Fill"))
	await _frames()
	_click(_find("Start"))
	await _frames(10)
	_expect(campaign.mode == "game", "real title/save/seed selection reaches the lawn")
	var game = campaign.battle_view
	var battle: MintBattle = campaign.battle
	game.paused = true
	battle.next_sky = 45000.0
	battle.waves.next_regular_ms = 45000.0

	var bands := [
		["normal","conehead","buckethead","football"],
		["worker_normal","worker_conehead","worker_buckethead","pole_vault"],
		["gargantuar","winged","writer","imp"],
		["miner","dancer","backup_dancer","newspaper","exploder"]]
	for k in bands.size():
		battle.zombies.clear()
		var pairs := []
		for j in bands[k].size():
			var pair := []
			for row in [0,1]:
				var unit := battle.add_zombie(row, bands[k][j], false)
				unit.x = 130.0 + j * (150.0 if bands[k].size() == 5 else 185.0)
				if unit.worker or unit.id == "miner": unit.mining = "surface"
				pair.append(unit)
			pairs.append(pair)
		game.art.update_views(0.0)
		for pair in pairs:
			var a: Dictionary = game.art.peeks[pair[0].get_instance_id()]
			var b: Dictionary = game.art.peeks[pair[1].get_instance_id()]
			_expect(is_equal_approx(a.visual_height,b.visual_height), pair[0].id+" same lane height")
			if pair[0].id != "winged": _expect(a.sprite.scale.is_equal_approx(b.sprite.scale), pair[0].id+" same sprite scale")
		await _frames()
		await _shot("equal-lanes-%d" % k)
		print("LANES 1/2: ",bands[k])
	for id in ["normal","buckethead","pole_vault"]:
		battle.zombies.clear()
		var pair := []
		for row in [0,1]:
			var z := battle.add_zombie(row,id,false)
			z.x = 620.0
			pair.append(z)
		var amount := [0.20,0.45,0.65]
		for ratio in amount:
			for z in pair:
				if id == "pole_vault":
					z.action_at = battle.now + 500.0
					z.jump_origin = 620.0
					z.jump_target = 500.0
					z.x = lerpf(620.0,500.0,ratio)
				else:
					z.airdrop_until = battle.now + float(battle.t.WINGED_AIRDROP_FALL_TIME)*ratio
			game.art.update_views(0.0)
			var a: Dictionary = game.art.peeks[pair[0].get_instance_id()]
			var b: Dictionary = game.art.peeks[pair[1].get_instance_id()]
			_expect(is_equal_approx(a.visual_height,b.visual_height),id+" action scale agrees across rows")
			if id == "pole_vault":
				_expect(a.sprite.scale.is_equal_approx(b.sprite.scale),id+" planted / free pose uses same pixel scale")
			else:
				_expect(a.rig.street.scale.is_equal_approx(b.rig.street.scale),id+" air drop body never shrinks")
		print("ACTION SCALE same lanes: ",id," ",amount)
	if errors == 0: print("PASS: all 17 first/second lane standing scales and 9 paired action stages")
	quit(int(errors > 0))
