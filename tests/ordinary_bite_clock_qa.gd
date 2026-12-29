extends "res://tests/scroll_trim_qa.gd"
## No live profile writes. Run --fixed-fps 60 --script ... -- <isolated path> [small].
const Ink := preload("res://scripts/ui/ordinary_cels.gd")
const FRAME := 17.0
class SampleClock extends Node:
	signal composed
	func _process(_delta: float) -> void:
		composed.emit()

var sampler := SampleClock.new()
var game
var battle: MintBattle

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty(): quit(2); return
	folder = args[0].replace("\\", "/").simplify_path()
	if not OS.get_user_data_dir().replace("\\", "/").simplify_path().begins_with(folder + "/"):
		printerr("Refusing a non-isolated profile")
		quit(2)
		return
	sampler.process_priority = 100
	root.add_child(sampler)
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800,480) if args.has("small") else Vector2i(1200,720)
	if change_scene_to_file("res://scenes/title.tscn") != OK: quit(2); return
	await _frames(40)
	_click(current_scene.get_node("Stack/Continue"))
	await _frames(40)
	for name in ["Yard1", "NewCampaign", "Fill", "Start"]:
		var control := _find(name)
		if control == null: _expect(false, "entry control " + name); quit(2); return
		_click(control)
		await _frames(40)
	var campaign := current_scene
	if campaign.mode != "game": _expect(false, "title to lawn"); quit(2); return
	game = campaign.battle_view
	battle = campaign.battle
	battle.next_sky = INF
	battle.waves.next_regular_ms = 60000
	if args.has("switch"):
		await _switch_targets()
		if errors == 0: print("PASS: lethal real mouthful finishes, walker then takes the next plant without a fabricated bite")
		quit(int(errors != 0))
		return
	await _natural()
	await _overlap()
	if errors == 0: print("PASS: real HUD, immediate natural bite, four alternating 100 HP hits, delayed overlap, pause, freeze and shovel")
	quit(int(errors != 0))

func _press(at: Vector2) -> void:
	_button(at, true)
	_button(at, false)

func _plant(cell: Vector2i, plant_id := "wallnut") -> MintPlant:
	_click(game.cards[plant_id])
	_expect(game.selected == plant_id, "real card selected")
	_press(game.projection.point(battle.lawn.cell_rect(cell).get_center()))
	return battle.plants.get(cell)

func _live(z: MintZombie):
	return game.art.peeks.get(z.get_instance_id(), {}).get("rig").street.ordinary

func _spawn(row: int, x: float) -> MintZombie:
	game.developer_spawn = "normal"
	game._place_developer_group(x, row)
	game._cancel()
	return battle.zombies.back()

func _state(live) -> Array:
	return [live.index, live.feeding_frame, live.jaw_cel, live.bite_cue_at, live.sampled_palms()]

func _cue(live, z: MintZombie, health_loss: float, plant: MintPlant) -> void:
	var palms: Vector4 = live.sampled_palms()
	var hand: int = live.bite_hand
	var palm := Vector2(palms.x,palms.y) if hand == 0 else Vector2(palms.z,palms.w)
	_expect(health_loss == 100.0, "exactly 100 HP per bite")
	_expect(is_equal_approx(float(z.get("visual_bite_at")), battle.now), "true-model bite timestamp equals injury tick")
	_expect(is_equal_approx(float(live.bite_cue_at), battle.now), "flash/cue equals injury tick")
	_expect(live.jaw_cel == 2 and hand in [0,1] and palm.is_finite(), "actual mouth cel and one valid hand")
	_expect(palm.distance_to(Vector2(128,120)) <= 17.0 and (palms.w if hand == 0 else palms.y) >= 155,
		"correct hand at mouth and the other stays down")
	_expect(is_equal_approx(plant.hit_until, battle.now + float(battle.t.HIT_FLASH_DURATION)), "same-tick real plant hit flash")
	var painted: Sprite2D = game.art.peeks[plant.get_instance_id()].sprite
	var material := painted.material as ShaderMaterial
	_expect(material != null and float(material.get_shader_parameter("flash")) > 0.0, "same-tick live rendered plant flash material")
	print("HIT ", battle.now, " lost=", health_loss, " hand=", hand, " palm=", palm, " pose=", live.feeding_frame, " jaw=", live.jaw_cel, " frame=", Engine.get_process_frames())

# The entry signal runs before BattleView._process. Sample the composed frame,
# not the gap between the physics hit and that frame's render update.
func _sample_frame() -> void:
	await sampler.composed

func _natural() -> void:
	var cell := Vector2i(4,2)
	var wall := _plant(cell)
	if wall == null: _expect(false, "first wallnut placed through HUD"); return
	var z := _spawn(cell.y, wall.bounds.end.x + 67.0)
	var t0 := battle.now
	var old := wall.health
	var contact := -1.0
	var hits: Array[float] = []
	var hands: Array[int] = []
	while battle.now - t0 < 14500.0 and hits.size() < 4:
		await _sample_frame()
		if z.blocked == wall and contact < 0.0: contact = battle.now
		var live = _live(z)
		if wall.health < old:
			_cue(live, z, old - wall.health, wall)
			hits.append(battle.now)
			hands.append(live.bite_hand)
			old = wall.health
		else:
			_expect(not is_equal_approx(float(live.bite_cue_at), battle.now), "no fresh cue between damage ticks")
	_expect(hits.size() == 4, "four true bites")
	if hits.size() == 4:
		print("NATURAL contact=", contact, " strikes=", hits, " hands=", hands)
		_expect(contact >= t0 and absf(hits[0] - contact) < 0.01, "first strike on first actual contact, no delay")
		for i in range(1,4):
			_expect(absf(hits[i] - hits[i-1] - 2000.0) <= FRAME, "two-second per-mouth interval")
			_expect(hands[i] != hands[i-1], "alternating hands")
		_expect(absf(hits[2] - hits[0] - 4000.0) <= FRAME * 2.0, "full two-mouth loop is four seconds")
	var body = _live(z)
	game.paused = true
	var pinned := _state(body)
	var paused_at := battle.now
	await _frames(12)
	_expect(battle.now == paused_at and pinned == _state(body), "pause holds rendered pose, mouth and hand")
	game.paused = false
	z.freeze_until = battle.now + 450.0
	await _frames(13)
	_expect(pinned == _state(body), "freeze holds rendered pose, mouth and hand")
	await _frames(20)
	var x := z.x
	_click(game.hud.shovel)
	_press(game.projection.point(wall.bounds.get_center()))
	await _frames(38)
	_expect(not battle.plants.has(cell) and z.x < x and not z.attacking and body.index < Ink.WALK_COUNT
		and body.feeding_frame < 0, "real shovel clears target and resumes walk")

func _overlap() -> void:
	var cell := Vector2i(4,1)
	var center := battle.lawn.cell_rect(cell).get_center().x
	var z := _spawn(cell.y, center)
	var placed_at := battle.now
	var wall := _plant(cell, "sunflower")
	if wall == null: _expect(false, "overlap sunflower placed through HUD"); return
	_expect(z.bounds(battle.lawn).intersects(wall.bounds), "plant placed inside ordinary collision box")
	var full := wall.health
	var hit_at := -1.0
	while battle.now - placed_at < 2300.0:
		await _sample_frame()
		var live = _live(z)
		if wall.health < full:
			hit_at = battle.now
			_cue(live, z, full - wall.health, wall)
			break
		_expect(not is_finite(float(z.get("visual_bite_at"))) or float(z.get("visual_bite_at")) < placed_at,
			"planting does not write a damage event")
		_expect(not is_equal_approx(float(live.bite_cue_at), battle.now), "no artificial flash when planting overlaps")
	print("OVERLAP planted=", placed_at, " first_strike=", hit_at)
	_expect(hit_at >= placed_at + 2000.0 - 0.01 and hit_at <= placed_at + 2000.0 + FRAME,
		"planting onto walker delays first actual injury until its real two-second clock")

func _switch_targets() -> void:
	var first_cell := Vector2i(4,2)
	var second_cell := Vector2i(3,2)
	var first := _plant(first_cell)
	var second := _plant(second_cell, "sunflower")
	if first == null or second == null:
		_expect(false, "two plants were placed from HUD")
		return
	first.health = 100.0
	var start_hp := second.health
	var z := _spawn(first_cell.y, first.bounds.end.x + 67.0)
	var began := battle.now
	var eaten_at := -1.0
	var reached_next := -1.0
	var restarted := false
	var x1 := INF
	while battle.now - began < 14000.0:
		await _sample_frame()
		var live = _live(z)
		if first.health <= 0.0 and eaten_at < 0.0:
			eaten_at = battle.now
			x1 = z.x
			_expect(not battle.plants.has(first_cell) and is_equal_approx(z.visual_bite_at,battle.now)
				and is_equal_approx(float(live.bite_cue_at),battle.now) and live.jaw_cel == 2,
				"lethal bite still reaches the mouth and removes the plant in the same frame")
		if eaten_at >= 0.0 and z.x < x1 - 5.0 and live.feeding_state == Ink.FeedingState.REST:
			restarted = true
		if second.health < start_hp:
			reached_next = battle.now
			_cue(live,z,start_hp-second.health,second)
			break
		if eaten_at >= 0.0 and battle.now > eaten_at + 0.1:
			_expect(not is_equal_approx(float(live.bite_cue_at),battle.now), "no fabricated bite between the two plants")
	print("SWITCH first_eaten=",eaten_at, " second_hit=",reached_next," returned_to_walk=",restarted)
	_expect(restarted and reached_next >= eaten_at + 2000.0 and z.blocked == second, "same ordinary walker transitions to genuine bite against the next plant")

