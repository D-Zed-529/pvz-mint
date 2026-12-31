extends SceneTree

const Elite := preload("res://scripts/battle/elite_rules.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_test")

func _check(ok: bool, reason: String) -> void:
	if ok: return
	failures += 1
	printerr("FAIL: ", reason)

func _setup(catalog: MintCatalog, level: int, variant: String, seed: int = 119) -> MintBattle:
	var run := MintRun.new(catalog, seed)
	run.level = level
	return MintBattle.new(run, variant)

func _test() -> void:
	var catalog := MintCatalog.from_baseline()
	_price_rules(catalog)
	_sun_rules(catalog)
	_dog_rules(catalog)
	_check(_setup(catalog, 10, Elite.OVERCAST).elite_id == "", "boss is not an elite")
	_check(_setup(catalog, 7, Elite.CHAOS).elite_id == "", "ordinary round is not an elite")
	if failures == 0: print("PASS: elite Chaos prices, Overcast natural and planted sun, Dog Pack replacements and bites, per-sun signed signals")
	quit(1 if failures else 0)

func _price_rules(catalog: MintCatalog) -> void:
	var expected := {5: [0, 25, 50, 75], 15: [25, 50, 75, 100], 25: [50, 75, 100, 125]}
	for level: int in expected:
		var observed := {}
		var b := _setup(catalog, level, Elite.CHAOS, 19)
		b.no_cooldown = true
		b.sun = 10000
		var lane := Vector2i(3, 2)
		_check(b.card_cost("sunflower") == 50 and b.elite_costs.is_empty(),
			"floor %d first displayed price is normal" % level)
		var rng_before := b.run.rng.state
		_check(not b.plant_seed("sunflower", Vector2i(-1, 2)) and b.run.rng.state == rng_before,
			"floor %d invalid purchase does not generate a new price" % level)
		for i in 100:
			var price := b.card_cost("sunflower")
			var before := b.sun
			var planted := b.plant_seed("sunflower", lane)
			_check(planted and before - b.sun == price, "floor %d price paid is advertised price" % level)
			_check(b.plants[lane].paid_sun == price and not b.elite_costs.has("wallnut"),
				"floor %d other plant has no roll and placed instance remembers payment" % level)
			b.plants.erase(lane)
			observed[b.card_cost("sunflower")] = true
		var actual := observed.keys()
		actual.sort()
		_check(actual == expected[level], "floor %d rolls all and only appropriate prices, got %s" % [level, actual])
	var discounted := _setup(catalog, 5, Elite.CHAOS)
	discounted.run.passives = {"cheap_starfruit": "gold", "mini_cherry": "purple", "stingy_shovel": "gold"}
	_check(discounted.card_cost("starfruit") == 50, "starfruit starts at discounted price")
	discounted.no_cooldown = true
	discounted.sun = 10000
	var lane := Vector2i.ZERO
	var observed := {}
	for i in 60:
		_check(discounted.plant_seed("starfruit", lane), "discounted plant can be placed")
		observed[discounted.card_cost("starfruit")] = true
		discounted.plants.erase(lane)
	_check(observed.size() == 4 and observed.has(0) and observed.has(25) and observed.has(50) and observed.has(75),
		"floor 5 gold starfruit discount trims upper bound to 75")
	_check(discounted.card_cost("cherry_bomb") == 75 and Elite.chaos_band(5, 25) == Vector2i(0, 1),
		"discounted Cherry Bomb and a 25-sun plant follow the same formula")
	discounted.elite_costs.starfruit = 0
	_check(discounted.plant_seed("starfruit", lane), "zero-sun plant succeeds")
	discounted.elite_costs.starfruit = 100
	_check(discounted.shovel(discounted.lawn.cell_rect(lane).get_center()) and discounted.suns.is_empty(),
		"shovel doesn't award money based on next random price")
	_check(Elite.chaos_band(25, 0) == Vector2i(50, 0), "an inverted range collapses to its minimum")
	_check(Elite.chaos_band(5, 12) == Vector2i(0, 0), "cheap costs neither underflow nor generate partial steps")
	_check(Elite.chaos_band(15, 37) == Vector2i(25, 1), "non-step upper cap never exceeded")

func _sun_rules(catalog: MintCatalog) -> void:
	var previous_min = catalog.tuning.SKY_SUN_MIN_INTERVAL
	var previous_max = catalog.tuning.SKY_SUN_MAX_INTERVAL
	catalog.tuning.SKY_SUN_MIN_INTERVAL = 10000
	catalog.tuning.SKY_SUN_MAX_INTERVAL = 10000
	var expected_rate := {5: 1.0, 15: 1.0, 25: 0.5}
	for level: int in expected_rate:
		var b := _setup(catalog, level, Elite.OVERCAST)
		_check(is_equal_approx(b.natural_sun_rate(10000.0), 0.5 if level == 5 else 0.0), "base sky rate L%d" % level)
		if level == 5: _check(is_equal_approx(b.next_sky, 20000.0), "first sky drop at half rate")
		b.next_sky = 0.0
		b.advance(0.017)
		_check(b.suns.size() == (1 if level == 5 else 0), "sky weather gate L%d" % level)
		if level == 5: _check(is_equal_approx(b.next_sky - b.now, 20000.0), "repeat sky drop at half rate")
		b.suns.clear()
		b.next_sky = 90000.0
		var p := b.add_plant("sunflower", Vector2i(3, 2))
		var expected_first := float(b.t.SUNFLOWER_FIRST_PRODUCE_DELAY) / float(expected_rate[level])
		var expected_interval := float(b.t.SUNFLOWER_PRODUCE_INTERVAL) / float(expected_rate[level])
		_check(is_equal_approx(p.ready_at - b.now, expected_first), "first sunflower rate L%d" % level)
		b.now = p.ready_at - 30.0
		b.advance(0.01)
		_check(b.suns.is_empty(), "sunflower is not early L%d" % level)
		b.advance(0.03)
		_check(b.suns.size() == 1 and is_equal_approx(p.ready_at - p.born, expected_first + expected_interval), "repeat sunflower rate L%d" % level)
		if level == 25:
			b.run.passives["sun_blessing"] = "gold"
			var due := p.ready_at
			b.now = due
			MintPlantActions.update(p, b, 0.0)
			var cloudy_interval := p.ready_at - due
			_check(is_equal_approx(cloudy_interval, 16000.0), "fixed 2s reduction precedes half-rate overcast")
			due = p.ready_at
			b.now = due
			p.fertilizer_until = b.now + 50000.0
			MintPlantActions.update(p, b, 0.0)
			_check(is_equal_approx(p.ready_at - due, cloudy_interval / 2.0), "fertilizer halves the active production interval")
		for rarity: String in catalog.rarities:
			var r := MintRun.new(catalog, 777)
			r.level = level
			r.passives["morning_light"] = rarity
			var boost := 10000.0 / (10000.0 - float(r.passive_value("morning_light")) * 1000.0) - 1.0
			var enhanced := MintBattle.new(r, Elite.OVERCAST)
			var combined := (0.5 if level == 5 else 0.0) + boost
			_check(is_equal_approx(enhanced.natural_sun_rate(10000.0), combined), "additive sky %s L%d" % [rarity,level])
			_check(is_equal_approx(enhanced.next_sky, 10000.0 / combined), "first sky uses boost %s L%d" % [rarity,level])
			enhanced.next_sky = 0.0
			enhanced.advance(0.017)
			_check(enhanced.suns.size() == 1 and is_equal_approx(enhanced.next_sky-enhanced.now, 10000.0 / combined), "boost restores repeat sky %s L%d" % [rarity,level])
	catalog.tuning.SKY_SUN_MIN_INTERVAL = previous_min
	catalog.tuning.SKY_SUN_MAX_INTERVAL = previous_max
	var b := _setup(catalog, 5, "")
	b.next_sky = 0
	b.advance(0.017)
	_check(b.suns.size() == 1, "normal sky unchanged")
	b.suns.clear()
	b.next_sky = 60000
	var changes: Array[int] = []
	b.sun_changed.connect(func(amount: int) -> void: changes.append(amount))
	_check(b.plant_seed("sunflower", Vector2i.ZERO), "fund seed before signed signals test")
	var dock := Vector2(b.t.SUN_COUNTER_POSITION[0], b.t.SUN_COUNTER_POSITION[1])
	for amount in [25, 30]:
		var s := b.spawn_sun(dock, dock.y, amount)
		s.state = "collecting"
	b.advance(0.017)
	_check(changes == [-50, 25, 30] and b.collected_sun == 55, "seed and each same-frame pickup emit separately")

func _dog_rules(catalog: MintCatalog) -> void:
	var sources := {5: "normal", 15: "conehead", 25: "buckethead"}
	for level: int in sources:
		var b := _setup(catalog, level, Elite.DOG_PACK)
		var base := MintZombie.new(sources[level], 2, b.run)
		var ordinary_speed := MintZombie.new("normal", 2, b.run).speed
		# The scheduler uses the production signal handler for both regular and final waves.
		b.waves._schedule(2, sources[level])
		b.waves._schedule(4, "football")
		var dog := b.zombies[0]
		_check(dog.id == Elite.DOG and dog.portrait() == Elite.DOG and b.zombies[1].id == "football",
			"only matching type is substituted at floor %d" % level)
		_check(is_equal_approx(dog.life, base.life / 2.0) and is_equal_approx(dog.speed, ordinary_speed * 2.0)
			and is_equal_approx(dog.bite_interval, base.bite_interval / 2.0) and dog.bite == base.bite and dog.coin == base.coin,
			"floor %d dog stats derive from the corresponding real enemy" % level)
		var blocker := b.add_plant("wallnut", Vector2i(3, 2))
		dog.x = blocker.bounds.end.x - 1
		dog.last_bite = 0.0
		var hp := blocker.health
		for frame in 121: b.advance(1.0 / 60.0)
		_check(dog.attacking and dog.visual_bite_count == 2 and is_equal_approx(blocker.health, hp - dog.bite * 2.0),
			"floor %d in-world contact triggers two bites at its new cadence" % level)
		var ordinary := _setup(catalog, level, "")
		ordinary.waves._schedule(0, sources[level])
		_check(ordinary.zombies[0].id == sources[level], "no substitution without dog modifier")

	# A low quadruped still meets a normal pea's swept collision in the first lane.
	var target_test := _setup(catalog, 5, Elite.DOG_PACK)
	target_test.waves._schedule(0, "normal")
	var target := target_test.zombies[0]
	target.x = target_test.lawn.cell_rect(Vector2i(5, 0)).position.x
	var before := target.life
	target_test.add_plant("peashooter", Vector2i(2, 0))
	for frame in 75: target_test.advance(1.0 / 60.0)
	_check(target.life < before, "a low dog still takes normal straight pea damage")
