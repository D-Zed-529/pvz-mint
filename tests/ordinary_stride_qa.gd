extends "res://tests/scroll_trim_qa.gd"
## Ordinary walker on the actual, live lawn through the title screen.
## "film" uses the engine's Movie Writer; "legacy" measures the old atlas.
const Ink := preload("res://scripts/ui/ordinary_cels.gd")
var anchors := []

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty(): quit(2); return
	folder = args[0].replace("\\", "/").simplify_path()
	if not OS.get_user_data_dir().replace("\\", "/").simplify_path().begins_with(folder + "/"):
		printerr("Refusing a non-isolated profile")
		quit(2)
		return
	if not args.has("legacy"):
		var layout := FileAccess.get_file_as_string("res://tests/ordinary_walk_plant.json")
		var parsed = JSON.parse_string(layout)
		if not parsed is Array or parsed.size() != Ink.WALK_COUNT: _expect(false, "sole registration"); quit(2); return
		anchors = parsed
	if args.has("film"):
		await _case(Vector2i(1200, 720), 1, true, args.has("legacy"))
	else:
		await _case(Vector2i(800, 480), 1, false, args.has("legacy"))
		await _case(Vector2i(1200, 720), 2, false, args.has("legacy"))
	print("PASS: ordinary stride QA" if errors == 0 else "FAIL: ordinary stride QA")
	quit(int(errors > 0))

func _case(box: Vector2i, yard: int, film: bool, legacy: bool) -> void:
	root.mode = Window.MODE_WINDOWED
	root.size = box
	if change_scene_to_file("res://scenes/title.tscn") != OK: _expect(false, "title"); return
	await _frames(35)
	_click(current_scene.get_node("Stack/Continue"))
	await _frames(27)
	for name in ["Yard%d" % yard, "NewCampaign", "Fill", "Start"]:
		var c := _find(name)
		if c == null: _expect(false, "missing " + name); return
		_click(c)
		await _frames(26)
	var campaign := current_scene
	_expect(campaign.mode == "game", "title to lawn")
	var view = campaign.battle_view
	var battle: MintBattle = campaign.battle
	battle.next_sky = 45000.0
	battle.waves.next_regular_ms = 45000.0
	for p: Array in [["sunflower",0,0],["wallnut",2,0],["sunflower",1,1],["peashooter",3,1],
			["sunflower",0,2],["sunflower",2,2],["wallnut",4,2],["sunflower",0,3],["wallnut",4,3],
			["corn_thrower",1,4],["sunflower",2,4],["potato_mine",4,4]]:
		battle.add_plant(p[0], Vector2i(p[1], p[2]))
	var zombies: Array[MintZombie] = []
	for row in 5:
		view.developer_spawn = "normal"
		var pos: Vector2 = view.projection.world_at(Vector2([637.0, 754.0, 719.0, 648.0, 559.0][row], 0.0))
		view._place_developer_group(pos.x, row)
		zombies.append(battle.zombies.back())
	view._cancel()
	_mouse(Vector2(33, 430), Vector2.ONE)
	await _frames(6)
	var main := zombies[2]
	var actors: Array[Ink] = []
	var scale_ref := Vector2.ZERO
	for row in 5:
		var body: Dictionary = view.art.peeks[zombies[row].get_instance_id()]
		var ink: Ink = body.rig.street.ordinary
		if ink == null or not ink.is_visible_in_tree(): _expect(false, "ordinary visible"); return
		actors.append(ink)
		if row == 0: scale_ref = ink.global_transform.get_scale()
		_expect(ink.global_transform.get_scale().is_equal_approx(scale_ref), "all five rows same scale")
	var cel := actors[2]
	var before := main.bounds(battle.lawn).size
	var start := main.x
	var since := battle.now
	var prev := -1
	var stance_id := -1
	var travel_span := 0.0
	var switches := 0
	var span := Vector2.ZERO
	var y_span := Vector2.ZERO
	var cycles := 0
	var seen := {}
	var all_contacts := PackedFloat32Array()
	var all_y := PackedFloat32Array()
	var atlas := Ink.ATLAS.get_image()
	var pose_check := {}
	var film_first := Engine.get_process_frames()
	var frame_log := PackedStringArray(["tick,cel,rootx,rooty,ground_x,ground_y,stance,sim_x"])
	var shot := false
	# The entire sequence uses the actual unmodified battle speed.
	while battle.now - since < 4700.0:
		var id := cel.index
		_expect(main.bounds(battle.lawn).size == before, "unchanged collision dimensions")
		_expect(cel.global_transform.get_scale().is_equal_approx(scale_ref), "fixed visible register")
		seen[id] = true
		if id == 0 and prev > 0: cycles += 1
		if not legacy and id < anchors.size():
			var plan: Array = anchors[id]
			var support := int(plan[0])
			var registered := Vector2(plan[1], plan[2])
			if not pose_check.has(id):
				pose_check[id] = true
				var q := Vector2i(cel.region_rect.position + registered) + Vector2i(0, -3)
				_expect(atlas.get_pixelv(q).a > 0.6, "registered contact sits on painted boot in cel %d" % id)
			var p := cel.to_global(registered - Ink.SOLE)
			if support != stance_id:
				if stance_id >= 0 and switches > 0:
					all_contacts.append(span.y - span.x)
					all_y.append(y_span.y - y_span.x)
				switches += 1
				stance_id = support
				span = Vector2.ONE * p.x
				y_span = Vector2.ONE * p.y
			else:
				span = Vector2(minf(span.x, p.x), maxf(span.y, p.x))
				y_span = Vector2(minf(y_span.x, p.y), maxf(y_span.y, p.y))
			frame_log.append("%.3f,%d,%.3f,%.3f,%.3f,%.3f,%d,%.3f" % [
				battle.now - since, id, cel.global_position.x, cel.global_position.y, p.x, p.y, support, main.x])
		else:
			frame_log.append("%.3f,%d,%.3f,%.3f,,,,%.3f" % [battle.now - since, id, cel.global_position.x, cel.global_position.y, main.x])
		if not shot and battle.now - since > 1120.0:
			await _shot(("legacy-" if legacy else "new-") + str(box.x))
			shot = true
		prev = id
		await process_frame
	var film_last := Engine.get_process_frames()
	print("FILM first=",film_first, " last=",film_last, " fps=60")
	print("WALK ", box, " roots x=", start, " to ", main.x, " cels=", seen.size(), " cycles=", cycles,
		" contact ranges=", all_contacts, " y ranges=", all_y)
	var path := folder.path_join("ground-%d.csv" % box.x)
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("\n".join(frame_log))
	f.close()
	_expect(main.x < start - 70.0 and cycles >= 1, "live walker traveled at least 70 world units over a full cycle")
	if not legacy:
		var max_slide := 0.0
		var max_lift := 0.0
		for d in all_contacts: max_slide = maxf(d, max_slide)
		for d in all_y: max_lift = maxf(d, max_lift)
		_expect(seen.size() == anchors.size() and all_contacts.size() >= 4 and max_slide <= 1.50 and max_lift <= 0.20,
			"painted loaded foot stays at the same patch of turf for each half-step")
	if film: return
	var pause_x := main.x
	var freeze_index := cel.index
	view.paused = true
	await _frames(8)
	_expect(main.x == pause_x and cel.index == freeze_index, "pause holds body and gait cel")
	view.paused = false
	main.freeze_until = battle.now + 480.0
	await _frames(9)
	_expect(main.x == pause_x and cel.index == freeze_index, "freeze holds gait and position")
	await _frames(35)
	_expect(main.x < pause_x, "continues walking after thaw")
