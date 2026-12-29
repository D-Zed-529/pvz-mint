extends "res://tests/scroll_trim_qa.gd"
## Watches the pose/soles across whole loops. ordinary_bite_clock_qa tests the exact presentation frame.
const Ink := preload("res://scripts/ui/ordinary_cels.gd")
const Timed := preload("res://scripts/ui/ordinary_bite_cels.gd")
const Modes := Ink.FeedingState
const Box := [Vector2i(800, 480), Vector2i(1200, 720)]
const SHOW := [0, 12, 32, 44]

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty(): quit(2); return
	folder = args[0].replace("\\", "/").simplify_path()
	if not OS.get_user_data_dir().replace("\\", "/").simplify_path().begins_with(folder + "/"):
		printerr("Use an isolated game profile")
		quit(2)
		return
	var film := args.has("film")
	if not film: await _case(Box[0], 1, false)
	await _case(Box[1], 1 if film else 2, film)
	if errors == 0: print("PASS: real game counter-motion, timing, ground, stops and original damage")
	quit(int(errors > 0))

func _case(box: Vector2i, yard: int, film: bool) -> void:
	root.mode = Window.MODE_WINDOWED
	root.size = box
	if change_scene_to_file("res://scenes/title.tscn") != OK: _expect(false, "title"); return
	await _frames(35)
	_click(current_scene.get_node("Stack/Continue"))
	await _frames(27)
	for name in ["Yard%d" % yard, "NewCampaign", "Fill", "Start"]:
		var button := _find(name)
		if button == null: _expect(false, "entry " + name); return
		_click(button)
		await _frames(26)
	var session := current_scene
	var game = session.battle_view
	var battle: MintBattle = session.battle
	_expect(session.mode == "game", "title -> yard -> deck -> live battle")
	battle.next_sky = 60000.0
	battle.waves.next_regular_ms = 60000.0
	for cue: Array in [["sunflower",0,0],["sunflower",0,1],["peashooter",1,1],["sunflower",0,3],["wallnut",1,4],["sunflower",0,4]]:
		battle.add_plant(cue[0], Vector2i(cue[1],cue[2]))
	var tile := Vector2i(5,2)
	var at: Vector2 = game.projection.point(battle.lawn.cell_rect(tile).get_center())
	_click(game.hud.cards["wallnut"])
	_mouse(at, Vector2.ONE)
	_button(at, true)
	_button(at, false)
	await _frames(4)
	var food: MintPlant = battle.plants.get(tile)
	if food == null:
		_expect(false, "wallnut was planted through the real HUD")
		return
	var hero := battle.add_zombie(2, "normal", false)
	hero.x = food.bounds.end.x + 106.0
	_mouse(Vector2(10,517), Vector2.ONE)
	await _frames(3)
	var actor: Dictionary = game.art.peeks[hero.get_instance_id()]
	var live: Timed = actor.rig.street.ordinary
	var leaf: Sprite2D = actor.rig.street.leaf
	var size := hero.bounds(battle.lawn).size
	var scale_ref := live.scale
	var begin := battle.now
	var first := Engine.get_process_frames()
	var anchor_y: float = game.projection.point(Vector2(0, hero.bounds(battle.lawn).end.y)).y
	var prev_hp := food.health
	var strikes := PackedFloat64Array()
	var hp_after := PackedFloat64Array()
	var trace := PackedStringArray(["frame,ms,x,hostile_leg_cel,body_y,shadow_x,shadow_y,commit,wall_hp,state,phase,left_x,left_y,right_x,right_y,mouth,food"])
	var contact := INF
	var last_cycle := INF
	var intro := INF
	var leg_hold := -1
	var strobes := {}
	var pose_seen := {}
	var photos := {}
	var first_hits := [false,false]
	var was_phase := -1
	var palms := Vector4.ZERO
	var overlaps := [0,0]
	var total_loops := 0
	var clear_palm := INF
	var stops := PackedFloat64Array()
	var world_start := hero.x
	var world_end := NAN
	while battle.now - begin < 14600.0:
		var elapsed := battle.now - begin
		var frame := Engine.get_process_frames()
		var idx := live.index
		var phase := live.feeding_frame
		var moving := live.feeding_state == Modes.CYCLE
		var pins := Vector4.ZERO
		if not is_finite(contact):
			if hero.attacking:
				contact = elapsed
				leg_hold = idx
				world_end = hero.x
			else:
				strobes[idx] = true
				if live.feeding_state == Modes.REACH:
					_expect(actor.rig.pre_bite <= 780.0 and live.upper.texture == Timed.TICK_INK,
						"first reach begins close enough to anticipate the original immediate strike")
				else:
					_expect(live.feeding_state == Modes.REST and not leaf.visible and live.upper.texture == Ink.UPPER_ATLAS,
						"arms hang in the original walk away from the plant")
		if hero.attacking:
			_expect(leg_hold == idx and live.upper.is_visible_in_tree(), "both feet and shadows stay rooted throughout contact")
		if moving:
			_expect(hero.attacking and live.upper.texture == Timed.TICK_INK and live.upper_index == phase and phase >= 0,
				"both wrist points are from the single visible two-hand cel")
			pins = live.sampled_palms()
			pose_seen[phase] = live.upper.region_rect
			clear_palm = minf(clear_palm, Vector2(pins.x-pins.z,pins.y-pins.w).length())
			if not is_finite(last_cycle):
				last_cycle = elapsed
				intro = elapsed - contact
			if phase < was_phase:
				total_loops += 1
				stops.append(elapsed - last_cycle)
				last_cycle = elapsed
			if was_phase != phase and was_phase >= 0:
				var ly := pins.y - palms.y
				var ry := pins.w - palms.w
				if ly > 0.45 and ry < -0.45: overlaps[0] += 1
				if ly < -0.45 and ry > 0.45: overlaps[1] += 1
			was_phase = phase
			palms = pins
			if live.jaw_cel == 2:
				if phase < Timed.HALF_CELS:
					first_hits[0] = true
					_expect(pins.y < 126 and pins.w > 159, "left at lip, right reaching plant as the jaw closes")
				else:
					first_hits[1] = true
					_expect(pins.w < 126 and pins.y > 159, "right at lip, left reaching plant as the jaw closes")
				_expect(not leaf.visible or live.bite_hand >= 0, "a handful reaches the mouth only on a real strike")
		if food.health < prev_hp:
			_expect(is_equal_approx(prev_hp - food.health, hero.bite) and is_equal_approx(hero.last_bite,battle.now),
				"the original model tick and damage amount control the real bite")
			hp_after.append(food.health)
			strikes.append(elapsed)
			prev_hp = food.health
		_expect(live.scale == scale_ref and hero.bounds(battle.lawn).size == size and is_equal_approx(live.global_position.y,anchor_y),
			"no change to hit box, stride zoom or turf anchor")
		for leg in live.ground_marks.size():
			var shoe := live.sole_sample(leg)
			_expect(live.ground_marks[leg].visible and live.ground_marks[leg].position.is_equal_approx(Vector2(shoe.x,shoe.y)),
				"foot shadows remain aligned to both painted shoes")
		trace.append("%d,%.3f,%.5f,%d,%.3f,%.3f,%.3f,%d,%.1f,%d,%d,%.3f,%.3f,%.3f,%.3f,%d,%d" % [
			frame,elapsed,hero.x,idx,live.global_position.y,actor.shadow.position.x,actor.shadow.position.y,
			int(hero.attacking),food.health,live.feeding_state,phase,pins.x,pins.y,pins.z,pins.w,live.jaw_cel,int(leaf.visible)])
		if moving and phase in SHOW and not photos.has(phase):
			photos[phase] = frame
			await _shot("counter-%02d-%d" % [phase, box.x])
		await process_frame
	var file := FileAccess.open(folder.path_join("trace-%d.csv" % box.x), FileAccess.WRITE)
	file.store_string("\n".join(trace))
	print("OVERLAP ",box, " first_frame=", first, " contact=", contact," entry_ms=", intro," hold_cel=", leg_hold,
		" painted_loop_cels=", pose_seen.size(), " wraps=",total_loops," periods=",stops,
		" opposing_pose_transitions=",overlaps," min_palm_clearance_atlas_px=",clear_palm, " photos=",photos,
		" world_walk=",world_start,"->",world_end," bite_interval=",hero.bite_interval," strikes=",strikes," hp=",hp_after)
	_expect(strobes.size() == Ink.WALK_COUNT and is_finite(contact), "real natural approach with all original gait artwork")
	_expect(total_loops >= 2 and pose_seen.size() == Timed.LOOP_CELS and photos.size() == SHOW.size()
		and first_hits[0] and first_hits[1] and overlaps[0] >= 24 and overlaps[1] >= 24 and clear_palm > 20.0,
		"visibly separated trajectories in BOTH directions across more than two full cycles")
	for duration in stops:
		_expect(absf(duration - 2.0 * hero.bite_interval) <= 33.6, "actual complete hand period")
	_expect(strikes.size() >= 3 and is_equal_approx(strikes[0],contact), "first damage is still on contact")
	for i in range(1,strikes.size()):
		_expect(strikes[i]-strikes[i-1] >= hero.bite_interval-0.1 and strikes[i]-strikes[i-1] <= hero.bite_interval+16.8,
			"real damage rate stays at the original combat clock")
	# Stop at a degree of opposing motion, not at a conveniently motionless boundary.
	for i in 110:
		if live.feeding_state == Modes.CYCLE and live.feeding_frame in [6,7,8]: break
		await process_frame
	if not film:
		var old_ink := live.upper_index
		var old_jaw := live.jaw_cel
		var old_step := live.feeding_ms
		var old_shoe := live.index
		var old_food := leaf.visible
		var old_clock := battle.now
		game.paused = true
		await _frames(7)
		_expect(battle.now == old_clock and live.feeding_ms == old_step and live.upper_index == old_ink,
			"pause holds the active pair of arms")
		game.paused = false
		hero.freeze_until = battle.now + 180.0
		await _frames(7)
		_expect(live.upper_index == old_ink and live.jaw_cel == old_jaw and live.index == old_shoe and live.feeding_ms == old_step
			and leaf.visible == old_food, "freeze holds both hands, the jaw and the sole pose")
		await _frames(16)
	var remove := Engine.get_process_frames()
	var before := hero.x
	var removed_at: float = battle.now
	_click(game.hud.shovel)
	_mouse(at, Vector2.ONE)
	_button(at,true)
	_button(at,false)
	var returned := false
	var scaled_release := false
	for i in 42:
		await process_frame
		if battle.now > removed_at + 0.2:
			_expect(live.feeding_state in [Modes.RETURN,Modes.REST] and not leaf.visible,
				"shovel interrupts both active hands without showing a new handful")
		if live.upper.texture == Timed.TICK_RETURN:
			scaled_release = true
		if live.feeding_state == Modes.REST:
			returned = true
	_expect(returned and scaled_release and hero.x < before-7.0 and not battle.plants.has(tile)
		and live.upper.scale == Vector2.ONE and live.upper.texture == Ink.UPPER_ATLAS,
		"actual removal selects the matching painted retreat and returns to the old gait")
	print("CUT shovel_frame=",remove," last_frame=",Engine.get_process_frames())
