extends "res://tests/scroll_trim_qa.gd"
## Enter through the real game UI. Developer fixtures only select the lineup and
## trigger stock model damage; travel, attacks, emergence and cleanup run normally.
const Ink := preload("res://scripts/ui/ordinary_cels.gd")
const Style := preload("res://scripts/ui/street_family_art.gd")
const KINDS := ["conehead","buckethead","worker_normal","worker_conehead","worker_buckethead"]
const ARMORED := [0,1,3,4]
const WORKERS := [2,3,4]
var collection: Dictionary
var game
var battle: MintBattle
var people: Array[MintZombie] = []
var plants: Array[MintPlant] = []

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty(): quit(2); return
	folder = args[0].replace("\\","/").simplify_path()
	if not OS.get_user_data_dir().replace("\\","/").simplify_path().begins_with(folder + "/"):
		printerr("Use the isolated profile")
		quit(2)
		return
	var showcase := args.has("showcase")
	var box := Vector2i(800,480) if args.has("small") else Vector2i(1200,720)
	root.mode = Window.MODE_WINDOWED
	root.size = box
	if change_scene_to_file("res://scenes/title.tscn") != OK: quit(2); return
	await _frames(35)
	_click(current_scene.get_node("Stack/Continue"))
	await _frames(27)
	for name in ["Yard1","NewCampaign","Fill","Start"]:
		var widget := _find(name)
		if widget == null: _expect(false,"game entry "+name); quit(2); return
		_click(widget)
		await _frames(26)
	game = current_scene.battle_view
	battle = current_scene.battle
	battle.next_sky = 60000.0
	battle.waves.next_regular_ms = 60000.0
	var tile := Vector2i(4,0)
	var at: Vector2 = game.projection.point(battle.lawn.cell_rect(tile).get_center())
	_click(game.hud.cards["wallnut"])
	_mouse(at,Vector2.ONE)
	_button(at,true)
	_button(at,false)
	await _frames(4)
	_expect(battle.plants.has(tile), "real HUD planting")
	if not battle.plants.has(tile): quit(2); return
	for row in 5:
		var columns := [4,6,2,4,3]
		var plant: MintPlant = battle.plants[tile] if row == 0 else battle.add_plant("wallnut", Vector2i(columns[row],row))
		var z := battle.add_zombie(row,KINDS[row],false)
		z.x = plant.bounds.end.x + 112.0 - row * 12.0 if row < 2 else battle.lawn.origin.x + 49.0 + row * 7.0
		if showcase and z.worker:
			z.mining = "surface"
			z.x = plant.bounds.position.x - z.width - 68.0
		elif showcase:
			z.x = plant.bounds.end.x + 70.0
		plants.append(plant)
		people.append(z)
	_mouse(Vector2(25,426),Vector2.ONE)
	var rear := {}
	var id := {}
	var steps := [{},{},{},{},{}]
	var cycles := [{},{},{},{},{}]
	var mouths := [{},{},{},{},{}]
	var emerged := {}
	var on_ground := {}
	var count := 0
	var time := battle.now
	var who := {}
	var movement := {}
	var walkshot := false
	var emerges_shot := false
	var contactshot := false
	var last_hp := plants.map(func(p: MintPlant): return p.health)
	var hit_totals := [0,0,0,0,0]
	var hit_clock := [0.0,0.0,0.0,0.0,0.0]
	var first_n := Engine.get_process_frames()
	while battle.now - time < 22800.0:
		collection = game.art.peeks
		for i in people.size():
			var z := people[i]
			if not collection.has(z.get_instance_id()): continue
			var drawn: Dictionary = collection[z.get_instance_id()]
			var walker: MintWalkerVisual = drawn.rig
			if walker == null or walker.street == null: continue
			var family := walker.street.family
			if family == null:
				_expect(false,"missing new family art: " + KINDS[i]); quit(3); return
			_expect(family.whole.is_visible_in_tree() and not family.upper.visible and family.self_modulate.a == 0.0
				and not walker.figure.is_visible_in_tree()
				and not walker.street.spine.is_visible_in_tree() and family.cap_key == walker.active_gear,
				"never falls back to the old figure or cut-up shoulders: " + KINDS[i])
			_expect(not walker.gear.visible and (family.cap_key.is_empty() or Style.same_crown(walker.gear.texture)),
				"wearing a single registered cap leaves the old gear sprite invisible")
			if ARMORED.has(i):
				_expect(not family.cap_key.is_empty() and family.atlas_index == Style.outfit_index(z.worker,z.id), "real intact crown")
				if i == 0:
					var top := walker.gear.global_transform * walker.gear.get_rect()
					_expect(top.position.y >= 0.0,"standing headwear stays inside the viewport; rack overlap is allowed")
			if i in WORKERS:
				if z.mining == "emerging":
					emerged[i] = true
					rear[i] = walker
					_expect(walker.get_parent() == drawn.worker_gate, "same painted rig rises behind the dirt clip")
				if z.mining == "surface" and walker.get_parent() == drawn.node:
					on_ground[i] = true
					if not showcase:
						_expect(rear.has(i) and rear[i] == walker, "actual soil-to-lawn handoff keeps the same rig")
				_expect(family.carries_pick and not walker.hand_item.is_visible_in_tree()
					and family.atlas_index == Style.outfit_index(true, walker.active_gear)
					and family.whole.texture.resource_path.begins_with(Style.ROOT),
					"no separate pick is visible; grip and pick are inked in the whole cel")
				if on_ground.has(i):
					_expect(walker.scale.x < 0.0 and z.direction() > 0, "whole worker faces the real opposite direction on the lawn")
			id[i] = walker
			movement[i] = z.x
			if not z.attacking and (not z.worker or z.mining == "surface"):
				steps[i][family.index] = true
				who[i] = true
			if z.attacking:
				if family.feeding_state == Ink.FeedingState.CYCLE:
					cycles[i][family.upper_index] = true
					mouths[i][family.jaw_cel] = true
					_expect(family.atlas_band.begins_with("feed") and family.whole_index == family.upper_index,
						"the real contact clock selects a complete painted cel")
			var health := plants[i].health
			if health < last_hp[i]:
				_expect(is_equal_approx(last_hp[i]-health,z.bite) and is_equal_approx(z.last_bite,battle.now), "unchanged plant damage")
				if hit_totals[i] > 0: _expect(z.last_bite - float(hit_clock[i]) >= z.bite_interval - 1.0, "normal bite cadence")
				hit_clock[i] = z.last_bite
				hit_totals[i] += 1
				last_hp[i] = health
		if not emerges_shot and emerged.size() == 3 and on_ground.is_empty():
			emerges_shot = true
			await _shot("soil-%d" % box.x)
		if not walkshot and who.size() == 5 and people.all(func(z: MintZombie): return not z.attacking) and battle.now-time > (660.0 if showcase else 3300.0):
			walkshot = true
			print("STREET walk_frame=",Engine.get_process_frames())
			await _shot("walk-%d" % box.x)
		if not contactshot and cycles.all(func(c: Dictionary) -> bool: return c.size() >= 4):
			contactshot = true
			print("STREET touch_frame=",Engine.get_process_frames())
			await _shot("contact-%d" % box.x)
		count += 1
		if hit_totals.min() >= 2 and cycles.all(func(c: Dictionary) -> bool: return c.size() == Ink.CYCLE_CELS): break
		await process_frame
	_expect(who.size() == 5 and (showcase or emerged.size() == 3) and on_ground.size() == 3 and walkshot and contactshot,
		"all five approach and three original workers were watched from the dirt")
	_expect(hit_totals.min() >= 2 and steps.all(func(c: Dictionary) -> bool: return c.size() >= 16)
		and mouths.all(func(c: Dictionary) -> bool: return c.size() >= 3), "walk, brace, real contact and bite cels for every actor")
	print("STREET five actor qualification ",box," first_frame=",first_n,
		" walk_cels=",steps.map(func(c: Dictionary): return c.size()),
		" chew_cels=",cycles.map(func(c: Dictionary): return c.size())," strikes=",hit_totals)
	var ids := id.duplicate()
	var standing_spans := {}
	for i in ARMORED:
		standing_spans[i] = (ids[i] as MintWalkerVisual).street.scale
	var state := battle.now
	var old_p := (ids[4] as MintWalkerVisual).street.family
	var keep_phase := old_p.feeding_ms
	var keep_tool := old_p.grip_pixel()
	var paused_cel := old_p.whole.region_rect
	game.paused = true
	await _frames(7)
	_expect(battle.now == state and old_p.feeding_ms == keep_phase and old_p.grip_pixel() == keep_tool and old_p.whole.region_rect == paused_cel,"pause holds face, arms and pick")
	game.paused = false
	people[4].freeze_until = battle.now + 175.0
	await _frames(7)
	_expect(old_p.feeding_ms == keep_phase and old_p.grip_pixel() == keep_tool and old_p.whole.region_rect == paused_cel,"ice does not move the fitted hand or cap")
	await _frames(13)
	if args.has("retract"):
		var worker: MintZombie = people[3]
		var planted: MintPlant = worker.blocked
		var t: Vector2 = game.projection.point(battle.lawn.cell_rect(Vector2i(4,3)).get_center())
		var stance: float = worker.x
		var ink := (ids[3] as MintWalkerVisual).street.family
		_expect(planted != null and ink.tool_orientation() > 1.7, "worker holds tool back from the plant before removing it")
		_click(game.hud.shovel)
		_mouse(t,Vector2.ONE)
		_button(t,true)
		_button(t,false)
		var seen := {}
		var back := false
		for j in 39:
			await process_frame
			if ink.atlas_band.begins_with("ease"):
				seen[ink.whole_index % Ink.RETURN_CELS] = true
				_expect(not (ids[3] as MintWalkerVisual).hand_item.visible and ink.carries_pick,
					"all retract frames contain one visible painted grip")
			elif ink.atlas_band == "walk":
				back = true
		_expect(seen.size() == Ink.RETURN_CELS and back and worker.x > stance + 6.0 and not battle.plants.has(Vector2i(4,3))
			and ink.tool_orientation() < 0.4, "real shovel removal retracts whole grip and resumes the same gait")
		print("STREET retract cels=",seen.keys()," normal walk resumed=",back)
		quit(int(errors != 0))
		return

	# Actual damage sets the original wear portrait. Never force a visual key.
	for i in ARMORED:
		var z := people[i]
		var hp := 0.65 if z.id == "conehead" else 0.42
		battle.hit(z, z.life - z.max_life*hp,"pea")
	await _frames(4)
	_expect(game.art.helmet_falls.size() == 4,"one chip per first real armor threshold")
	for chip: MintHelmetFall in game.art.helmet_falls:
		_expect(chip.chipped and chip.piece.texture is ImageTexture and chip.art_width <= 16.0,
			"worn stages shed a real small fragment painted from their own outline")
		_expect(signf(chip.landing.x - chip.source.x) == chip.away, "chip exits behind its actor in both directions")
	for i in ARMORED:
		var w: MintWalkerVisual = ids[i]
		_expect(w.active_gear == people[i].id + "_damaged" and w.street.family.cap_key == w.active_gear
			and w.street.family.atlas_index == Style.outfit_index(people[i].worker, w.active_gear), "worn brim still sits on the same head")
	print("STREET worn_frame=",Engine.get_process_frames())
	await _shot("worn-%d" % box.x)
	await _frames(55)
	_expect(game.art.helmet_falls.is_empty(), "both types of chips clear")
	for i in ARMORED:
		var z := people[i]
		battle.hit(z,z.life - z.max_life*0.15,"pea")
	await _frames(6)
	_expect(game.art.helmet_falls.size() == 4,"one worn full helmet leaves each surviving host")
	for cap: MintHelmetFall in game.art.helmet_falls:
		_expect(not cap.chipped and Style.same_crown(cap.piece.texture) and (cap.away < 0) == cap.piece.flip_h,
			"same damaged headwear model leaves at its matching size and direction")
	for i in ARMORED:
		var w: MintWalkerVisual = ids[i]
		_expect(w == game.art.peeks[people[i].get_instance_id()].rig and w.street.family.cap_key.is_empty() and w.active_gear.is_empty()
			and w.street.family.whole.is_visible_in_tree() and not w.figure.visible and people[i].life > 0
			and w.street.scale.is_equal_approx(standing_spans[i]),
			"bare face after shed uses an unchanged visible running body")
		if i in WORKERS: _expect(w.street.family.carries_pick and not w.hand_item.visible and w.street.family.atlas_index == Style.outfit_index(true, ""), "worker still has the actual pick after shedding")
	print("STREET shed_frame=",Engine.get_process_frames())
	await _shot("shed-%d" % box.x)
	await _frames(26)
	await _shot("gear-ground-%d" % box.x)
	# Real removal, death and cleanup retain the same ink, not the old face/arms.
	var before := battle.run.coins
	var reward := 0
	for z in people:
		reward += z.coin
		battle.hit(z,z.life+1.0,"pea")
	await _frames(9)
	for i in people.size():
		var w: MintWalkerVisual = ids[i]
		_expect(w.street.family.started_fall and w.street.family.whole.is_visible_in_tree() and not w.figure.visible,
			"actual defeat remains in the new costume")
		if i in WORKERS:
			_expect(w.hand_item.get_parent() == w.street and w.hand_item.visible and w.hand_item.texture == Style.PICK and not w.street.family.carries_pick and not w.street.picking, "pick leaves the fist once")
	await _shot("fall-%d" % box.x)
	await _frames(35)
	_expect(battle.zombies_defeated == 5 and battle.run.coins == before + reward and game.art.retired_enemies.is_empty(),
		"all five clean up and credit the original rewards once")
	print("STREET finish_frame=",Engine.get_process_frames())
	if errors == 0:
		print("PASS: all 5 actual painted street variants, emergence, contact, closed grip, both shed thresholds, freeze, pause and retire")
	quit(int(errors != 0))
