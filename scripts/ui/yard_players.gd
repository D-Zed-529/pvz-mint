extends Node2D
## A disposable rehearsal. No campaign, audio, checkpoint, or input handlers.
## The idle clock drives poses only. A sketch runs the real targeting, rig and projectile code.
const PARTS := ["sunflower", "chomper", "peashooter", "corn_thrower", "watermelon", "sunflower"]
const TRAITS := [{"sunflower_seed_barrage":"gold"}, {"double_chomper":"purple"},
	{"split_pea":"white"}, {"butter_time":"gold"}, {"bounce_watermelon":"purple"}, {"twin_sunflower":"blue"}]
var clock := 0.0
var delay := 0.0
var playing := -1
var last := -1
var rng := RandomNumberGenerator.new()
var model: MintBattle
var cast: MintBattleArt
var finale := ""

func _ready() -> void:
	rng.randomize()
	_idle()

func _idle() -> void:
	delay = rng.randf_range(12.0, 25.0)
	_set_cast(-1)

func _set_cast(index: int) -> void:
	if cast:
		if cast.modulate.a > 0.01:
			var old := cast
			var fade := old.create_tween()
			fade.tween_property(old,"modulate:a",0.0,0.20)
			fade.tween_callback(old.queue_free)
		else:
			cast.queue_free()
	clock = 0.0
	playing = index
	var rehearsal := MintRun.new(Library.catalog, 789)
	if index >= 0: rehearsal.passives = TRAITS[index].duplicate()
	model = MintBattle.new(rehearsal)
	model.mowers.clear()
	model.next_sky = 90000
	model.waves.next_regular_ms = 90000
	if finale == "loss":
		var intruder := model.add_zombie(2, "normal", false)
		intruder.x = 580
	elif index == -1:
		for i in 3:
			var p := model.add_plant(["sunflower","wallnut","peashooter"][i], Vector2i(2+i,2))
			p.born = -2000 - 370 * i
			if p.id == "sunflower": p.ready_at = INF # No production ticks during idle.
	elif index >= 0:
		last = index
		var plant := model.add_plant(PARTS[index], Vector2i(4 if index == 2 else 3, 2))
		plant.born = -2000
		if index == 5:
			plant.ready_at = 1250
		else:
			var visitor := model.add_zombie(2, "imp" if index == 1 else "normal", false)
			# Stay in the open patch between the tree and the steps at both zooms.
			visitor.x = [526,0,298,525,506][index]
			if index == 1:
				visitor.x = plant.bounds.get_center().x + model.t.CHOMPER_ATTACK_RANGE - visitor.width * 0.5 + visitor.speed * 1.15
			if index == 3:
				# Direct the first prop, keeping the normal trajectory and contact event.
				model.plant_fired.connect(func(_p: MintPlant) -> void:
					for shot in model.projectiles:
						if shot.type == "corn": shot.corn_variant = "butter")
		MintPlantActions.update(plant, model, 0.0)
	cast = MintBattleArt.new()
	if index == 1: cast.position.x = -38
	if index == 2: cast.position.x = 48
	add_child(cast)
	cast.connect_model(model, MintLawnProjection.new(model.lawn))
	cast.update_views(0.0)
	if index == -1 and last >= 0:
		cast.modulate.a = 0.0
		cast.create_tween().tween_property(cast,"modulate:a",1.0,0.24)

func cancel() -> void:
	if playing >= 0: _idle()
	else: clock = 0.0

func _process(delta: float) -> void:
	clock += delta
	if playing < 0:
		model.now += delta * 1000.0
		if finale == "loss":
			var z := model.zombies[0]
			z.x -= z.speed * minf(delta, maxf(0.0, 2.0 - clock))
		elif finale.is_empty() and clock >= delay:
			var pick := rng.randi_range(0, PARTS.size() - (1 if last == -1 else 2))
			_set_cast(pick + 1 if pick >= last and last != -1 else pick)
	elif clock < 5.2:
		model.advance(delta)
	else:
		_idle()
	cast.update_views(delta)
	if playing >= 0:
		for visitor in model.zombies:
			var view: Dictionary = cast.peeks.get(visitor.get_instance_id(),{})
			if view.has("meter"): view.meter.hide()
		cast.modulate.a = smoothstep(0.0, 0.28, clock) * (1.0 - smoothstep(4.8, 5.2, clock))
	elif finale == "win":
		for p: MintPlant in model.plants.values():
			var actor: Dictionary = cast.peeks[p.get_instance_id()]
			actor.node.position.y -= 21.0 * pow(maxf(0.0,sin(clock * 5.8 - p.cell.x * 0.88)),2.0)
