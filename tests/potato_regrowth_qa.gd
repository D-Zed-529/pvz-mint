extends SceneTree

var failures := 0
const CELL := Vector2i(4, 2)
const PASSIVE := "potato_regrowth"

func _initialize() -> void:
	call_deferred("_run")

func _expect(ok: bool, label: String) -> void:
	if ok: return
	failures += 1
	printerr("FAIL: ", label)

func _battle(c: MintCatalog, passives: Dictionary) -> MintBattle:
	var run := MintRun.new(c, 518)
	run.plant_loadout = ["potato_mine", "peashooter"]
	run.passives = passives.duplicate()
	var b := MintBattle.new(run)
	b.sun = 500
	b.waves.next_regular_ms = 100000.0
	b.next_sky = 100000.0
	return b

func _put_zombie(b: MintBattle, p: MintPlant, life: float = 10000.0) -> MintZombie:
	var z := b.add_zombie(p.cell.y, "normal", false)
	z.x = p.bounds.end.x - 1.0
	z.life = life
	z.max_life = life
	z.last_bite = 100000.0
	z.speed = 0.0
	return z

func _count_mine_hits(b: MintBattle) -> Array:
	var hits := []
	b.plant_impact.connect(func(kind: String, p: MintPlant, _at: Vector2, areas: Array[Rect2], _duration: float) -> void:
		if kind == "mine": hits.append({"cell":p.cell,"areas":areas}))
	return hits

func _damage(b: MintBattle) -> float:
	return float(b.t.ZOMBIE_MAX_HEALTH * b.t.POTATO_MINE_DAMAGE_MULTIPLIER)

func _maturity(b: MintBattle, p: MintPlant) -> void:
	b.now = maxf(b.now, p.ready_at - 1.0)
	b.advance(0.001)

func _run() -> void:
	var c := MintCatalog.from_baseline()
	_expect(c.passives[PASSIVE].rarities == ["purple"], "purple-only rarity")
	var eligibility := _battle(c, {}).run
	_expect(eligibility.can_offer_passive(PASSIVE, "purple"), "natural purple offer, no prior passive")
	_expect(not eligibility.can_offer_passive(PASSIVE, "gold"), "not gold")
	eligibility.plant_loadout = ["peashooter"]
	_expect(not eligibility.can_offer_passive(PASSIVE, "purple"), "restricted to potato mine loadout")
	# Baseline without new ability: ordinary mine detonates only once and disappears.
	var ordinary := _battle(c, {})
	var normal_mine := ordinary.add_plant("potato_mine", CELL)
	var ordinary_enemy := _put_zombie(ordinary, normal_mine)
	var ordinary_hits := _count_mine_hits(ordinary)
	_maturity(ordinary, normal_mine)
	_expect(not ordinary.plants.has(CELL) and ordinary_hits.size() == 1, "base mine consumed")
	_expect(is_equal_approx(ordinary_enemy.life, 10000.0 - _damage(ordinary)), "base mine damage")
	# A regrowing mine must be the same paid-for instance, with original biological
	# age, damage state, shield and damaged HP, without planting bookkeeping.
	var b := _battle(c, {PASSIVE:"purple"})
	var placements := []
	b.plant_placed.connect(func(p: MintPlant) -> void: placements.append(p))
	_expect(b.plant_seed("potato_mine", CELL), "plant from actual seed rack path")
	var p: MintPlant = b.plants[CELL]
	p.health = 200.0
	p.shield = 21.0
	p.shield_max = 21.0
	p.damage_multiplier = 1.25
	var paid := p.paid_sun
	var old_cd: float = b.cooldowns["potato_mine"]
	var old_born := p.born
	var old_sun := b.sun
	var z := _put_zombie(b, p)
	var hits := _count_mine_hits(b)
	_maturity(b, p)
	_expect(hits.size() == 1 and b.plants.get(CELL) == p, "first explosion retains instance")
	_expect(p.health == 200.0 and p.shield == 21.0 and p.born == old_born and p.paid_sun == paid and p.damage_multiplier == 1.25, "no healing or plant state reset")
	_expect(b.sun == old_sun and b.cooldowns["potato_mine"] == old_cd and b.plants_planted == 1 and placements.size() == 1, "single purchase, no replayed planting event or CD")
	_expect(p.art == "potato_mine_buried" and p.blocks and p.ready_at == b.now + 8000.0, "restart base underground phase")
	_expect(is_equal_approx(z.life, 10000.0 - _damage(b)*1.25), "surviving foe takes original scaled damage")
	# Surviving zombie can bite and damage the same newly buried plant.
	p.shield = 0.0
	z.last_bite = b.now - z.bite_interval
	b.advance(0.001)
	_expect(p.health < 200.0 and p.health > 0.0 and z.visual_bite_count == 1 and hits.size() == 1, "surviving foe bites during regrowth without retrigger")
	var wounded_hp := p.health
	z.last_bite = 100000.0
	# Checkpoint roundtrip must retain the exact original clock (not restart or
	# silently arm early), and never re-trigger the explosion on restore.
	var copy: MintBattle = MintCheckpoint.restore(c, MintCheckpoint.pack(b)).battle
	var restored: MintPlant = copy.plants[CELL]
	var restore_hits := _count_mine_hits(copy)
	_expect(restored.ready_at == p.ready_at and restored.state_at == p.state_at and restored.art == p.art and restored.health == p.health and restored.blocks == p.blocks, "checkpoint preserves regrowth")
	copy.advance(0.001)
	_expect(restore_hits.is_empty() and restored.art == "potato_mine_buried", "no duplicate explosion on load")
	_maturity(copy, restored)
	_expect(restore_hits.size() == 1 and copy.plants.get(CELL) == restored, "restored mine detonates when mature")
	_maturity(b, p)
	_expect(hits.size() == 2 and p.health == wounded_hp, "same wounded plant detonates a second time")
	_expect(is_equal_approx(z.life, 10000.0 - _damage(b)*2.5), "second explosion exact damage")
	z.last_bite = b.now-z.bite_interval
	p.health = 1.0
	b.advance(0.001)
	_expect(not b.plants.has(CELL) and hits.size() == 2, "enemy can destroy regrowing mine with no death detonation")
	# Four fertilizer tiers, including instantaneous Gold: the original explosion
	# visual must complete even if its maturation clock is otherwise zero.
	for rarity in ["white","blue","purple","gold"]:
		var w := _battle(c, {PASSIVE:"purple","potato_fertilizer":rarity})
		var m := w.add_plant("potato_mine", CELL)
		var enemy := _put_zombie(w, m)
		var effects := _count_mine_hits(w)
		var first_delay := maxf(0.0, 8000.0-float(w.run.passive_value("potato_fertilizer"))*1000.0)
		_expect(m.ready_at == w.now + first_delay, "unchanged planting maturity "+rarity)
		_maturity(w,m)
		var expected_delay := maxf(first_delay,float(w.t.POTATO_EXPLOSION_DURATION))
		_expect(effects.size() == 1 and m.ready_at == w.now + expected_delay, "same fertilizer maturity on regrowth "+rarity)
		w.advance(0.001)
		_expect(effects.size() == 1 and m.art == "potato_mine_buried", "no same-frame/animation overlap "+rarity)
		_maturity(w,m)
		_expect(effects.size() == 2 and is_equal_approx(enemy.life, 10000.0-2.0*_damage(w)), "exact second blast "+rarity)
		_expect(w.shovel(m.bounds.get_center()) and not w.plants.has(CELL) and effects.size()==2, "shovel removes without detonating "+rarity)
	# Underground ambush: the armed mine does not block, yet it must detonate.
	for enabled in [false,true]:
		var passives := {"underground_ambush":"blue"}
		if enabled: passives[PASSIVE] = "purple"
		var w := _battle(c, passives)
		var m := w.add_plant("potato_mine", CELL)
		_maturity(w,m)
		_expect(not m.blocks and m.art == "potato_mine", "armed hidden mine is nonblocking")
		var enemy := _put_zombie(w,m)
		var effects := _count_mine_hits(w)
		w.advance(0.001)
		_expect(effects.size()==1 and enemy.life < 10000.0, "nonblocking hidden mine explodes")
		_expect(w.plants.has(CELL)==enabled, "hidden mine lifetime depends on regrowth")
		if enabled: _expect(m.blocks and m.art=="potato_mine_buried", "immature hidden mine can be eaten again")
	# Gold high-risk range still spans 3x3. Chain triggers a fresh neighbor, but
	# that neighbor must not re-arm the just-exploded mine in the same frame.
	var cw := _battle(c,{PASSIVE:"purple","potato_chain":"purple","high_risk_mine":"gold"})
	var first := cw.add_plant("potato_mine", CELL)
	var second := cw.add_plant("potato_mine", CELL+Vector2i.RIGHT)
	first.ready_at = cw.now
	var enemy := _put_zombie(cw,first)
	var effects := _count_mine_hits(cw)
	cw.advance(0.001)
	_expect(effects.size() == 2 and is_equal_approx(enemy.life,10000.0-2.0*_damage(cw)), "one blast per chain mine, exact damage")
	_expect(first.ready_at == cw.now+8000.0 and second.ready_at == cw.now+8000.0, "no reverse rearming on same-frame chain")
	if effects.size() == 2:
		_expect(effects[0].areas == [cw.lawn.clipped_area(first.cell, Vector2i.ONE)] and effects[1].areas == [cw.lawn.clipped_area(second.cell, Vector2i.ONE)], "original 3x3 high-risk area preserved")
	cw.advance(0.001)
	_expect(effects.size()==2, "no repeated chain explosion next tick")
	# Actual battle scene uses the same buried texture/cached original art and
	# mine blast effect; no duplicate plant node or permanent armed portrait.
	var visual_world := _battle(c, {PASSIVE:"purple"})
	var vm := visual_world.add_plant("potato_mine", CELL)
	var view = load("res://scenes/battle.tscn").instantiate()
	view.state = visual_world
	view.paused = true
	root.add_child(view)
	view.art.update_views(0.016)
	var peeks: Dictionary = view.art.peeks
	var key := vm.get_instance_id()
	var buried: Texture2D = peeks[key].sprite.texture
	var node: Node2D = peeks[key].node
	_maturity(visual_world, vm)
	view.art.update_views(0.016)
	var armed: Texture2D = peeks[key].sprite.texture
	_expect(armed != buried, "actual mature portrait different from buried")
	var zv := _put_zombie(visual_world,vm,100.0)
	visual_world.advance(0.001)
	view.art.update_views(0.016)
	_expect(view.art.plant_strikes.active.size()==1 and view.art.plant_strikes.active[0].style==2, "real scene original mine strike")
	_expect(peeks[key].node == node and peeks[key].sprite.texture == buried, "actual same sprite returns to buried art")
	visual_world.advance(0.51)
	view.art.update_views(0.016)
	_expect(view.art.plant_strikes.active.is_empty() and peeks[key].sprite.texture==buried, "effect expires with buried art intact")
	visual_world.now = vm.ready_at-300.0
	view.art.update_views(0.016)
	_expect(peeks[key].has("button"), "original emerging-button animation reused")
	visual_world.advance(0.301)
	view.art.update_views(0.016)
	_expect(peeks[key].sprite.texture==armed and peeks[key].node==node, "actual mine resurfaces with original art")
	view.queue_free()
	await process_frame
	await preload("res://tests/scene_cleanup.gd").finish(self)
	if failures == 0:
		print("PASS potato_regrowth: base vs passive, 4 fertilizer tiers, 2 hidden-mine modes, chain/high-risk, bite/shovel, checkpoint, actual art lifecycle")
	quit(failures)
