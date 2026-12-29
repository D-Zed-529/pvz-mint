extends "res://tests/scroll_trim_qa.gd"
const Exit := preload("res://scripts/ui/ordinary_exit.gd")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty(): quit(2); return
	folder = args[0].replace("\\", "/").simplify_path()
	if not OS.get_user_data_dir().replace("\\", "/").simplify_path().begins_with(folder + "/"):
		printerr("Refusing a non-isolated profile"); quit(2); return
	if args.has("film"):
		await _case(Vector2i(1200, 720),1,true)
	else:
		await _case(Vector2i(800,480),1,false)
		await _case(Vector2i(1200,720),2,false)
	if errors == 0: print("PASS: both ordinary defeat causes through real battle, preserved rewards, pause, survivors and fallback")
	quit(int(errors > 0))

func _case(box: Vector2i, yard: int, film: bool) -> void:
	root.mode = Window.MODE_WINDOWED
	root.size = box
	if change_scene_to_file("res://scenes/title.tscn") != OK: _expect(false, "title"); return
	await _frames(35)
	_click(current_scene.get_node("Stack/Continue"))
	await _frames(27)
	for name in ["Yard%d" % yard,"NewCampaign","Fill","Start"]:
		var control := _find(name)
		if control == null: _expect(false, "entry " + name); return
		_click(control)
		await _frames(26)
	var campaign := current_scene
	if campaign.mode != "game": _expect(false,"normal campaign entry"); return
	var view = campaign.battle_view
	var battle: MintBattle = campaign.battle
	battle.next_sky = 60000.0
	battle.waves.next_regular_ms = 60000.0
	for plan: Array in [["sunflower",0,0],["wallnut",2,0],["sunflower",0,2],["sunflower",0,3],
			["corn_thrower",1,4],["sunflower",2,4]]:
		battle.add_plant(plan[0],Vector2i(plan[1],plan[2]))
	var nut := battle.add_plant("wallnut",Vector2i(3,2))
	var munch := battle.add_zombie(2,"normal",false)
	munch.x = nut.bounds.end.x + 16.0
	var victim := battle.add_zombie(1,"normal",false)
	victim.x = battle.lawn.cell_rect(Vector2i(6,1)).get_center().x
	victim.life = 7.0
	var charcoal := battle.add_zombie(3,"normal",false)
	charcoal.x = battle.lawn.cell_rect(Vector2i(6,3)).get_center().x + 9.0
	charcoal.life = 55.0
	var survivor := battle.add_zombie(4,"normal",false)
	survivor.x = battle.lawn.cell_rect(Vector2i(6,4)).get_center().x + 11.0
	survivor.life = 9000.0
	var balance := battle.run.coins
	var credited := battle.run.kill_coin_reward(charcoal.coin) + battle.run.kill_coin_reward(victim.coin)
	await _frames(6)
	var shot_view: Dictionary = view.art.peeks[victim.get_instance_id()]
	var ash_view: Dictionary = view.art.peeks[charcoal.get_instance_id()]
	if not film: victim.freeze_until = battle.now + 2700.0
	var before := Engine.get_process_frames()
	var t0 := battle.now
	var head_contact := false
	var head_once := false
	var head_pause := false
	var ash_pause := false
	var ash_seen := {}
	var head_seen := {}
	var hstart := -1.0
	var astart := -1.0
	var shoot := false
	var planted := false
	_mouse(Vector2(40,425),Vector2.ONE)
	while battle.now - t0 < 6310.0:
		var since := battle.now - t0
		if not shoot and since >= 200.0:
			battle.add_plant("peashooter",Vector2i(2,1))
			shoot = true
		if not planted and since >= 2310.0:
			battle.sun = 350
			var button: Control = view.hud.cards["cherry_bomb"]
			_click(button)
			var target: Vector2 = view.projection.point(battle.lawn.cell_rect(Vector2i(6,3)).get_center())
			_button(target,true)
			_button(target,false)
			_expect(battle.plants.has(Vector2i(6,3)), "real cherry bomb placed with its seed packet")
			_mouse(Vector2(42,430),Vector2.ONE)
			planted = true

		if shot_view.has("ordinary_head") and is_instance_valid(shot_view.node) and is_instance_valid(shot_view.ordinary_head.head):
			var death: Exit.HeadDrop = shot_view.ordinary_head
			if hstart < 0.0:
				hstart = float(shot_view.defeat_at) - t0
				_expect(victim.lethal_source == "pea" and not battle.zombies.has(victim) and not shot_view.has("ash"), "real projectile decrements and retires immediately")
				if not film: _expect(death.head.modulate.b > death.head.modulate.r, "shot still shows the frozen tint")
			head_seen[death.body_cel] = true
			if not head_once and death.elapsed >= 385.0:
				head_once = true
				await _shot("head-fall-%d" % box.x)
			if death.grounded:
				head_contact = true
				_expect(absf(death.head.position.y-death.ground) < 0.05 and death.head.position.x < -50.0,
					"separated head reached lane height and finished bouncing")
			if not film and not head_pause and death.elapsed > 112.0:
				var p := death.head.position
				var frame := death.body_cel
				var now := battle.now
				view.paused = true
				await _frames(8)
				_expect(death.head.position == p and frame == death.body_cel and battle.now == now,"pause suspends independent head and body")
				view.paused = false
				head_pause = true
		if ash_view.has("ash") and is_instance_valid(ash_view.node) and is_instance_valid(ash_view.ash.dust):
			var death: Exit.Coal = ash_view.ash
			if astart < 0.0:
				astart = float(ash_view.defeat_at) - t0
				_expect(charcoal.lethal_source == "cherry_bomb" and not battle.zombies.has(charcoal)
					and not ash_view.has("ordinary_head"), "physical blast retires only the lethal victim")
			var first_ash := not ash_seen.has(death.dust_cel)
			ash_seen[death.dust_cel] = true
			if first_ash and death.dust_cel == 12:
				await _shot("ash-drift-%d" % box.x)
			if not film and not ash_pause and death.elapsed > 461.0:
				var frame := death.dust_cel
				var before_pause := battle.now
				view.paused = true
				await _frames(8)
				_expect(death.dust_cel == frame and battle.now == before_pause, "pause freezes the char and ash timeline")
				view.paused = false
				ash_pause = true
		await process_frame

	print("CLIP first=",before," last=",Engine.get_process_frames()," head_ms=",hstart," ash_ms=",astart,
		" head_x=",shot_view.get("defeat_origin",Vector2.ZERO)," ash_x=",ash_view.get("defeat_origin",Vector2.ZERO))
	_expect(hstart >= 0.0 and astart >= 0.0 and head_contact and head_seen.size() == 8 and ash_seen.size() == 22,
		"eight headless body poses, visible head landing, full twenty-two ash cels")
	_expect(is_instance_valid(survivor) and survivor.life < 9000 and survivor.lethal_source.is_empty()
		and not view.art.peeks[survivor.get_instance_id()].has("ash") and not view.art.peeks[survivor.get_instance_id()].has("ordinary_head"),
		"nonlethal blast damage does not disintegrate or drop the head")
	_expect(battle.run.coins == balance + credited and battle.zombies_defeated == 2 and view.art.retired_enemies.is_empty(),
		"original rewards at kill, no duplicate death and no residual visuals")
	_expect(nut.bite_hits > 0, "ordinary chewing remains active in adjacent lane")
	if film: return
	await _check_other(view, battle, "pea_fire", "fall")
	await _check_other(view, battle, "thorn", "fall")
	await _check_other(view, battle, "squash", "instant")
	await _check_other(view, battle, "corn", "head")
	await _check_other(view, battle, "popcorn", "ash")
	await _check_other(view, battle, "pea", "fall", "buckethead")

func _check_other(view, battle: MintBattle, cause: String, expect_route: String, id := "normal") -> void:
	var unit := battle.add_zombie(0,id,false)
	unit.x = battle.lawn.cell_rect(Vector2i(8,0)).get_center().x - 15.0
	await _frames(3)
	var entry: Dictionary = view.art.peeks[unit.get_instance_id()]
	_expect(battle.hit(unit,unit.life+1.0,cause), "lethal fixture " + cause)
	await _frames(3)
	var route := ("head" if entry.has("ordinary_head") else ("ash" if entry.has("ash") else (
		"instant" if entry.has("instant_exit") else "fall")))
	_expect(route == expect_route, cause + " -> " + route + ", expected " + expect_route)
