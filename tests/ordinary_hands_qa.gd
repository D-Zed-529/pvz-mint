extends "res://tests/scroll_trim_qa.gd"
## Watch the arm pixels and ordinary damage independently on the live title-to-lawn route.
const Ink := preload("res://scripts/ui/ordinary_cels.gd")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty(): quit(2); return
	folder = args[0].replace("\\", "/").simplify_path()
	if not OS.get_user_data_dir().replace("\\", "/").simplify_path().begins_with(folder + "/"):
		printerr("Use an isolated profile")
		quit(2)
		return
	if args.has("film"):
		await _case(Vector2i(1200,720), 1, true)
	else:
		await _case(Vector2i(800,480), 1, false)
		await _case(Vector2i(1200,720), 2, false)
	if not errors: print("PASS: relaxed walk, real contact, chew, interrupted lowering, final eaten target and freeze/pause")
	quit(int(errors != 0))

func _case(box: Vector2i, yard: int, film: bool) -> void:
	root.mode = Window.MODE_WINDOWED
	root.size = box
	if change_scene_to_file("res://scenes/title.tscn") != OK: _expect(false,"title"); return
	await _frames(35)
	_click(current_scene.get_node("Stack/Continue"))
	await _frames(27)
	for name in ["Yard%d" % yard,"NewCampaign","Fill","Start"]:
		var target := _find(name)
		if target == null: _expect(false, "entry " + name); return
		_click(target)
		await _frames(26)
	var session := current_scene
	if session.mode != "game": _expect(false,"battle entered"); return
	var game = session.battle_view
	var battle: MintBattle = session.battle
	battle.next_sky = 60000.0
	battle.waves.next_regular_ms = 60000.0
	for plan: Array in [["sunflower",0,0],["peashooter",2,1],["sunflower",0,1],["sunflower",0,2],
			["sunflower",1,3],["sunflower",0,4],["wallnut",2,4]]:
		battle.add_plant(plan[0], Vector2i(plan[1],plan[2]))
	var tile := Vector2i(5,2)
	var plant := battle.add_plant("wallnut",tile)
	var hero := battle.add_zombie(2,"normal",false)
	hero.x = plant.bounds.end.x + 34.0
	for fixture: Array in [[0,597.0],[1,753.0],[3,690.0],[4,633.0]]:
		var pos: Vector2 = game.projection.world_at(Vector2(fixture[1],0))
		game.developer_spawn = "normal"
		game._place_developer_group(pos.x,int(fixture[0]))
	game._cancel()
	_mouse(Vector2(34,420),Vector2.ONE)
	await _frames(6)
	var live: Dictionary = game.art.peeks[hero.get_instance_id()]
	var body: Ink = live.rig.street.ordinary
	var first_hp := plant.health
	var prior_hp := first_hp
	var prior_bite := hero.last_bite
	var t0 := battle.now
	var start := Engine.get_process_frames()
	var rise := {}
	var fall := {}
	var steps := {}
	var was := false
	var removed := false
	var shoot := false
	var eatshot := false
	var stopped := false
	var resume_x := NAN
	var contact_at := INF
	var shovel_at := INF
	var bites := 0
	var previous_frame := -1
	while battle.now - t0 < 6140.0:
		var tier := roundi(body.lift_weight * Ink.ELEVATIONS)
		var artwork: Texture2D = Ink.UPPER_ATLAS if body.feeding_frame < 0 else Ink.FEED_ATLAS
		var retreat := body.feeding_state == Ink.FeedingState.RETURN and body.upper.texture == Ink.RETURN_ATLAS
		_expect(body.upper.is_visible_in_tree() and (body.upper.texture == artwork or retreat), "one visibly moving upper pose")
		if not was:
			if not hero.attacking:
				_expect(tier == 0 and not live.rig.street.leaf.visible, "no arm reach or food during walking")
				steps[body.index] = true
			else:
				was = true
				contact_at = battle.now - t0
				_expect(tier <= 1, "physical contact starts from the relaxed pose")
		if hero.attacking and not removed:
			rise[tier] = true
			if not film and not stopped and body.lift_weight > 0.24 and body.lift_weight < 0.77:
				var saved := body.upper_index
				var hold := body.lift_weight
				var now := battle.now
				game.paused = true
				await _frames(7)
				_expect(battle.now == now and body.upper_index == saved and body.lift_weight == hold, "pause holds lifted transition")
				game.paused = false
				hero.freeze_until = battle.now + 180.0
				await _frames(7)
				_expect(body.upper_index == saved and body.lift_weight == hold, "freeze holds the exact arm and shoe cel")
				stopped = true
		if not removed and plant.health < prior_hp:
			_expect(is_equal_approx(prior_hp - plant.health, hero.bite) and hero.last_bite - prior_bite >= hero.bite_interval - 0.1,
				"live bite timing and damage remain under the combat scheduler")
			prior_hp = plant.health
			prior_bite = hero.last_bite
			bites += 1
		if not shoot and not was and battle.now - t0 >= 450.0:
			await _shot("relaxed-walk-%d" % box.x)
			shoot = true
		if not eatshot and tier == Ink.ELEVATIONS and body.curl_weight > 0.85:
			await _shot("actually-biting-%d" % box.x)
			eatshot = true
		if bites >= 2 and not removed and body.jaw_cel == 2 and battle.now - hero.last_bite >= 95.0:
			_click(game.hud.shovel)
			var place: Vector2 = game.projection.point(plant.bounds.get_center())
			_mouse(place,Vector2.ONE)
			_button(place,true)
			_button(place,false)
			_expect(not battle.plants.has(tile), "shovel button removed the real target")
			removed = true
			shovel_at = battle.now - t0
			resume_x = hero.x
			previous_frame = tier
		if removed and not hero.attacking:
			fall[tier] = true
			_expect(tier <= previous_frame + 1 and tier >= previous_frame - 3, "painted release settles from the current pose")
			previous_frame = tier
		await process_frame
	print("FILM first=",start," last=",Engine.get_process_frames()," contact_ms=",contact_at," shovel_ms=",shovel_at," bites=",bites)
	print("ARMS ",box, ": raise=",rise.keys(), " lower=", fall.keys(), " idle walk frames=",steps.size())
	_expect(shoot and eatshot and was and removed and steps.size() > 10 and rise.size() >= 6 and fall.size() >= 4
		and body.lift_weight == 0.0 and hero.x < resume_x-12.0 and prior_hp == first_hp - bites*hero.bite,
		"walk -> lift -> mouth -> shovel -> hands down and walking")
	if film: return
	var weak_tile := Vector2i(5,1)
	var weak := battle.add_plant("sunflower",weak_tile)
	var second := battle.add_zombie(1,"normal",false)
	weak.health = second.bite
	second.x = weak.bounds.end.x + 2.5
	await _frames(16)
	var second_live: Dictionary = game.art.peeks[second.get_instance_id()]
	var eating: Ink = second_live.rig.street.ordinary
	var max_arm := 0.0
	for j in 80:
		max_arm = maxf(max_arm,eating.lift_weight)
		await process_frame
	_expect(not battle.plants.has(weak_tile) and max_arm > 0.15 and eating.lift_weight == 0.0
		and not second.attacking, "finish the last bite on an eaten plant, then lower once")
