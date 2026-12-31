extends Node2D
const Face := preload("res://scripts/ui/yard_face.gd")
## A looping two-lane encounter for the gate. This is never the player's run.
## Only the encounter director supplies enemies, buffs and timing. The battle
## model still owns shots, lane targeting, bites, elemental hits and deaths.
const LANES := [2,3]
const BUFFS := [
	{"double_pea":"blue","fire_pea":"gold","butter_time":"gold"},
	{"gatling_pea":"purple","ice_pea":"blue","plump_corn":"purple"},
	{"double_pea":"blue","sunflower_seed_barrage":"gold","popcorn_corn":"gold"},
	{"gatling_pea":"purple","fire_pea":"gold","butter_time":"gold"},
	{"double_pea":"blue","ice_pea":"purple","sunflower_seed_barrage":"gold"}
]
var model: MintBattle
var cast: MintBattleArt
var rng := RandomNumberGenerator.new()
var active_buff := -1
var next_buff := 0.0
var next_wave := [0.0,0.0]
var planted: Dictionary = {}
var seeded := false
var upgrade_time := -INF

func _ready() -> void:
	rng.randomize()
	model = MintBattle.new(MintRun.new(Library.catalog,rng.randi()))
	model.events = null
	model.mowers.clear()
	model.waves.finished = true
	model.next_sky = INF
	cast = MintBattleArt.new()
	add_child(cast)
	cast.connect_model(model,MintLawnProjection.new(model.lawn))
	_change_buff()
	# Stagger both ranks. Leave a full tile of air for the pea's muzzle
	# and its first projectile before the forward shell.
	var top := rng.randi_range(0,1)
	for i in 2:
		var lane: int = LANES[i]
		var back := 1-i
		_sow("sunflower",Vector2i(back,lane))
		_sow("peashooter" if i == top else "corn_thrower",Vector2i(back+2,lane))
		_sow("wallnut",Vector2i(back+4,lane))
		_recruit(i,rng.randf_range(644,726) if i == 0 else rng.randf_range(572,642))
		_recruit(i,rng.randf_range(848,931))
		next_wave[i] = rng.randf_range(1800,2800)
	seeded = true
	# The first rendered frame already contains live projectiles.
	for step in 12: model.advance(1.0/30.0)
	_sync(0.0)

func _sow(kind: String, cell: Vector2i) -> void:
	var p := model.add_plant(kind,cell)
	planted[cell] = kind
	p.born = model.now if seeded else rng.randf_range(-4700,-1600)
	if kind == "sunflower": p.ready_at = model.now + rng.randf_range(3100,5800)
	if kind == "corn_thrower": p.last_shot = model.now - 2400

func _recruit(index: int, at: float) -> void:
	var z := model.add_zombie(LANES[index],"normal",false)
	z.x = at
	z.speed = rng.randf_range(53,77)
	# Keep a short encounter readable. These local actors are discarded at exit.
	z.life = rng.randf_range(74,129)
	z.max_life = z.life

func _change_buff() -> void:
	var choice := rng.randi_range(0,BUFFS.size() - (2 if active_buff >= 0 else 1))
	if active_buff >= 0 and choice >= active_buff: choice += 1
	active_buff = choice
	model.run.passives = BUFFS[choice].duplicate()
	upgrade_time = model.now
	next_buff = model.now + rng.randf_range(6900,10800)
	for p: MintPlant in model.plants.values():
		if p.id == "peashooter" or p.id == "corn_thrower":
			p.mint_until = model.now + 1550
		elif p.id == "sunflower":
			p.ready_at = minf(p.ready_at,model.now + rng.randf_range(440,1700))

func _direct() -> void:
	if model.now >= next_buff: _change_buff()
	for cell in planted:
		if not model.plants.has(cell): _sow(planted[cell],cell)
		elif planted[cell] == "wallnut":
			var p: MintPlant = model.plants[cell]
			if p.health < 0.76 * p.max_health: p.health = p.max_health
	for i in 2:
		var count := 0
		var farthest := 0.0
		for z in model.zombies:
			if z.row == LANES[i]:
				count += 1
				farthest = maxf(farthest,z.x)
		if count == 0 or (model.now >= next_wave[i] and count < 3 and farthest < 884):
			_recruit(i,1084.0)
			next_wave[i] = model.now + rng.randf_range(1650,2950)
	# No HUD to fly to. Let the two glints linger briefly over their plants.
	for drop in model.suns.duplicate():
		if drop.state == "waiting" and model.now - drop.wait_since >= 860: model.suns.erase(drop)
	if model.done and model.intruder == null: model.done = false

func _draw() -> void:
	var t := (model.now - upgrade_time) / 980.0
	if t >= 1: return
	for p: MintPlant in model.plants.values():
		if p.id == "wallnut": continue
		var center := cast.projection.point(p.bounds.get_center())
		for i in 9:
			var angle := TAU*i/9.0 + 1.8*t
			var at := center+Vector2.from_angle(angle)*(32+28*t)-Vector2(0,33*t)
			var length := sin(PI*t)*(3.0+2.2*(i%3))
			var tint := Color("#ffea7e") if i % 2 == 0 else Color("#c6ff96")
			draw_line(at-Vector2(length,0),at+Vector2(length,0),tint,2.1,true)
			draw_line(at-Vector2(0,length*1.38),at+Vector2(0,length*1.38),tint,2.1,true)

func _process(delta: float) -> void:
	# Split long frames so fast volleys still use normal swept contacts.
	var remaining := minf(0.12,delta * 1.46)
	while remaining > 0.00001:
		_direct()
		var step := minf(remaining,1.0/40.0)
		model.advance(step)
		remaining -= step
	_sync(delta)

func _sync(delta: float) -> void:
	cast.update_views(delta)
	Face.sync(cast)
	if model.now - upgrade_time < 1100.0: queue_redraw()
	for shot in model.projectiles:
		if shot.type not in ["corn","watermelon"] and cast.peeks.has(shot.get_instance_id()):
			cast.peeks[shot.get_instance_id()].node.z_index = -1
	for actor in cast.peeks.values():
		if is_instance_valid(actor.get("meter")): actor.meter.hide()
