extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("_test")

func _expect(ok: bool, label: String) -> void:
	if ok: return
	failures += 1
	printerr("FAIL: ", label)

func _zombie(b: MintBattle, cell: Vector2i) -> MintZombie:
	var z := b.add_zombie(cell.y, "normal", false)
	z.x = b.lawn.cell_rect(cell).get_center().x - z.width * 0.5
	z.life = 10000.0
	z.max_life = 10000.0
	z.speed = 0.0
	return z

func _test() -> void:
	var c := MintCatalog.from_baseline()
	var tiers := ["white", "blue", "purple", "gold"]
	var expected := {"fast_wallnut_card": [1,2,3,4], "fast_potato_card": [1,2,3,4], "fast_cherry_card": [2,4,6,8], "fast_squash_card": [1.5,3,4.5,6], "fast_jalapeno_card": [1.5,3,4.5,6]}
	for id: String in expected:
		_expect(c.passives[id].values == expected[id], "corrected values " + id)
	for i in tiers.size():
		var run := MintRun.new(c, 47)
		run.passives = {"explosive_wallnut": tiers[i]}
		var b := MintBattle.new(run)
		var cell := Vector2i(3, 2)
		var p := b.add_plant("wallnut", cell)
		_expect(p.health == 1000.0, "half hp " + tiers[i])
		_expect(b.card_cooldown("wallnut") == 20000.0 - 1000.0 * (i+1), "CD " + tiers[i])
		var hits := [_zombie(b, cell), _zombie(b, cell)]
		var neighbors: Array[MintZombie] = []
		for offset: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT, Vector2i(-1,-1), Vector2i(1,-1), Vector2i(-1,1), Vector2i(1,1)]:
			neighbors.append(_zombie(b, cell + offset))
		# Tall art in the next lane must not spill damage into the nut lane.
		neighbors[1].height = int(b.lawn.tile_size.y * 2.0)
		var effects := []
		b.plant_impact.connect(func(kind: String, _plant: MintPlant, _ground: Vector2, _areas: Array[Rect2], _duration: float) -> void: effects.append({"kind": kind, "areas": _areas}))
		var eater := _zombie(b, cell)
		eater.x = p.bounds.end.x - 1.0
		eater.last_bite = b.now - eater.bite_interval
		p.health = 1.0
		hits.append(eater)
		b.advance(0.001)
		_expect(not b.plants.has(cell) and eater.visual_bite_count == 1, "natural bite destroyed nut " + tiers[i])
		var damage := float(b.t.ZOMBIE_MAX_HEALTH * b.t.CHERRY_BOMB_DAMAGE_MULTIPLIER) * float(i+1) * 0.25
		for z: MintZombie in hits:
			_expect(is_equal_approx(z.life, 10000.0-damage), "hit same tile " + tiers[i])
		for neighbor: MintZombie in neighbors:
			_expect(neighbor.life == 10000.0, "neighbor outside single tile " + tiers[i])
		_expect(effects == [{"kind":"nut_blast","areas":[b.lawn.cell_rect(cell)]}], "one distinct single tile visual")
		b.advance(0.001)
		_expect(effects.size() == 1, "no repeat")
		var shovel_cell := Vector2i(0,4)
		var dug := b.add_plant("wallnut", shovel_cell)
		_expect(b.shovel(dug.bounds.get_center()), "shovel remove")
		_expect(effects.size() == 1, "shovel does not explode")
	var run := MintRun.new(c, 48)
	run.passives = {"explosive_wallnut": "gold", "fast_wallnut_card": "gold", "tall_wallnut": "gold", "super_wallnut": "gold", "orderly_garden": "purple"}
	var b := MintBattle.new(run)
	_expect(b.card_cooldown("wallnut") == 12000.0, "additive two max rank cooldowns")
	for row in b.lawn.shape.y:
		var p := b.add_plant("wallnut", Vector2i(0,row))
		_expect(p.health == 6000.0, "fixed health then additive percentage")
	_expect(b.card_cooldown("wallnut") == 11000.0, "orderly column extra second")
	if failures == 0: print("PASS explosive wallnut")
	quit(failures)