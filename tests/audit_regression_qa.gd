extends SceneTree

const STEP := 1.0 / 60.0
const CELL := Vector2i(4, 2)
const WALKERS := ["normal", "conehead", "buckethead"]
const CHERRY_TARGETS := [
	"normal", "conehead", "buckethead", "worker_normal", "worker_conehead",
	"worker_buckethead", "newspaper", "football", "pole_vault", "gargantuar", "dancer"
]

var catalog: MintCatalog
var failures := 0

func _initialize() -> void:
	call_deferred("_test")

func _expect(condition: bool, description: String) -> void:
	if condition: return
	failures += 1
	printerr("FAIL: ", description)

func _test() -> void:
	catalog = MintCatalog.from_baseline()
	for check: Callable in [_imp_throw, _vault, _shovel, _repair, _waves, _reward, _ice_fire, _slots, _shop]:
		# A script error aborts a callable before its completion marker.
		_expect(check.call() == true, "%s did not complete" % check.get_method())
	var scene: PackedScene = load("res://scenes/battle.tscn")
	for kind: String in ["cherry_bomb", "jalapeno", "potato_mine", "pea", "imp"]:
		# Load after autoloads are ready. Drive both simulation and art on a fixed clock.
		var view = scene.instantiate()
		view.state = MintBattle.new(MintRun.new(catalog, 47))
		view.process_mode = Node.PROCESS_MODE_DISABLED
		root.add_child(view)
		await process_frame
		_expect(view.art.model == view.state, "Battle view is bound to the test battle")
		if kind == "imp":
			_unseen_imps(view)
		elif kind == "pea":
			_expect(_pea(view) == true, "Pea test completed")
		else:
			_expect(_blast(view, kind) == true, "%s test completed" % kind)
		view.queue_free()
		await process_frame
	if failures == 0:
		print("PASS: audit_regression_qa")
	else:
		printerr("FAIL: %d checks" % failures)
	await preload("res://tests/scene_cleanup.gd").finish(self)
	quit(0 if failures == 0 else 1)

func _blast(view, kind: String) -> bool:
	var b: MintBattle = view.state
	var ids := WALKERS
	if kind == "cherry_bomb":
		b.run.passives["cherry_nuke"] = "gold"
		ids = CHERRY_TARGETS
	elif kind == "jalapeno":
		ids = WALKERS + WALKERS
	var plant := b.add_plant(kind, CELL)
	if kind == "potato_mine": plant.ready_at = b.now
	var victims: Array[MintZombie] = []
	var actors := {}
	for i in ids.size():
		var id: String = ids[i]
		var row := CELL.y + (i % 3 - 1 if kind == "cherry_bomb" else 0)
		var z := b.add_zombie(row, id)
		if id.begins_with("worker_"):
			_expect(z.worker, id + " worker initialized")
			z.mining = "surface"
		if id == "gargantuar": z.upgraded = true
		# Test lethal visuals, independent of armor and boss HP balance.
		z.life = 100.0
		z.x = plant.bounds.get_center().x - z.width * 0.5
		if kind == "jalapeno": z.x += (i - 2.5) * 76.0
		if kind == "cherry_bomb": z.x += (floorf(i / 3.0) - 1.5) * 48.0
		victims.append(z)
	view.art.update_views(STEP)
	for z in victims:
		var live: Dictionary = view.art.peeks[z.get_instance_id()]
		actors[live.node] = z
		if z.id in ["gargantuar", "dancer"]:
			_expect(live.has("boss_hp_frame") and live.boss_hp_frame.visible, z.id + " live HP frame")
	for tick in 120:
		b.advance(STEP)
		view.art.update_views(STEP)
		if view.art.retired_enemies.size() == victims.size(): break
	for z in victims:
		_expect(z.life <= 0 and z.lethal_source == kind, "%s killed %s (%s)" % [kind, z.id, z.lethal_source])
	for retired: Dictionary in view.art.retired_enemies:
		_expect(actors.has(retired.node), kind + " retired a distinct target")
		if not actors.has(retired.node): continue
		var z: MintZombie = actors[retired.node]
		actors.erase(retired.node)
		var label := "%s / %s" % [kind, z.id]
		if z.id in ["gargantuar", "dancer"]:
			_expect(retired.has("boss_hp_frame") and not retired.boss_hp_frame.visible, label + " hidden HP frame")
		_expect(retired.has("ash"), label + " ash")
		if not retired.has("ash"): continue
		if z.id == "football":
			var mesh: Polygon2D = retired.football_skin.mesh
			_expect(mesh.is_visible_in_tree() and not retired.sprite.visible, "Keep live helmet and stride")
			_expect(mesh.material == retired.ash.charred, "Carbonize the deformed football mesh")
			continue
		var visible_parts := 0
		for sp: Sprite2D in retired.node.find_children("*", "Sprite2D", true, false):
			if not sp.is_visible_in_tree(): continue
			visible_parts += 1
			_expect(not sp.use_parent_material and sp.material == retired.ash.charred, "%s charred %s" % [label, sp.get_path()])
		_expect(visible_parts > 0, label + " visible body")
	_expect(actors.is_empty(), "%s missing %d retired enemies" % [kind, actors.size()])
	return true

func _pea(view) -> bool:
	var b: MintBattle = view.state
	var z := b.add_zombie(2, "normal")
	z.x = 450.0
	b.hit(z, 20.0, "pea")
	view.art.update_views(STEP)
	var live: Dictionary = view.art.peeks[z.get_instance_id()]
	var street = live.rig.street
	_expect(street.is_visible_in_tree() and street.material != null and z.hit_until > b.now, "Puppet flashing before lethal pea")
	b.hit(z, z.life, "pea")
	b.advance(STEP)
	view.art.update_views(STEP)
	_expect(z.lethal_source == "pea" and z.hit_until > b.now and view.art.retired_enemies.has(live), "Pea retires flashing puppet")
	_expect(not live.has("ash") and street.material == null, "Puppet flash cleared on ordinary death")
	return true

func _imp_throw() -> bool:
	var b := MintBattle.new(MintRun.new(catalog, 47))
	var results: Array[bool] = []
	b.battle_finished.connect(func(won: bool): results.append(won))
	b.mowers.clear()
	var giant := b.add_boss("gargantuar", 2)
	giant.x = b.lawn.origin.x + 20.0
	giant.life = 1.0
	b.advance(STEP)
	b.advance(STEP)
	_expect(b.done and b.intruder != null and b.intruder.id == "imp" and b.intruder.x <= b.lawn.origin.x, "Imp crossed lawn boundary")
	_expect(results == [false], "Exactly one loss: %s" % [results])
	return true

func _vault() -> bool:
	var b := MintBattle.new(MintRun.new(catalog, 47))
	var plant := b.add_plant("sunflower", CELL)
	var z := b.add_zombie(CELL.y, "pole_vault")
	z.x = plant.bounds.end.x + 5.0
	var span := float(b.t.POLE_VAULT_JUMP_TIME) / 1000.0
	b.advance(STEP)
	b.advance(span * 0.4)
	var mid := z.x
	var target := z.jump_target
	_expect(not z.jump_barred and mid < z.jump_origin and mid > target, "Normal jump in progress")
	z.freeze_until = b.now + 2000.0
	b.advance(0.0)
	b.advance(1.99)
	_expect(is_equal_approx(z.x, mid), "Vaulter motion paused")
	b.advance(0.01)
	_expect(is_equal_approx(z.x, mid) and not z.upgraded, "No teleport on thaw")
	b.advance(span * 0.2)
	_expect(is_equal_approx(z.x, lerpf(z.jump_origin, target, 0.6)), "Jump resumes at original speed")
	b.advance(span * 0.41)
	_expect(z.upgraded and is_equal_approx(z.x, target), "Jump lands after remaining time")
	return true

func _shovel() -> bool:
	var b := MintBattle.new(MintRun.new(catalog, 47))
	b.run.passives["shovel_knight"] = "gold"
	var z := b.add_boss("winged", 2)
	z.x = 450.0
	var hp := z.life
	var before := b.shovel_until
	_expect(z in b.targets() and b.now >= before, "Winged in target list with shovel ready")
	_expect(not b.shovel(z.bounds(b.lawn).get_center()), "Winged click rejected")
	_expect(z.life == hp and b.shovel_until == before, "Winged takes no damage or cooldown")
	var walker := b.add_zombie(1, "normal")
	walker.x = 450.0
	_expect(b.shovel(walker.bounds(b.lawn).get_center()) and b.shovel_until > b.now, "Shovel still usable")
	return true

func _repair() -> bool:
	var b := MintBattle.new(MintRun.new(catalog, 47))
	b.run.passives["emergency_repair"] = "blue"
	var p := b.add_plant("sunflower", CELL)
	var threshold := p.max_health * 0.3
	var damage := p.health - threshold
	_expect(p.health - damage == threshold and not p.emergency_used, "Exact 30% damage boundary")
	p.damage(damage, b.now, b.run)
	_expect(p.emergency_used and p.health > threshold, "Emergency repair heals at 30%")
	return true

func _waves() -> bool:
	for level in range(16, 20):
		var run := MintRun.new(catalog, 47)
		run.level = level
		var waves := MintWaves.new(run)
		var config := waves.wave_settings(1)
		var spawned: Array[String] = []
		waves.wave_started.connect(func(_n: int): spawned.clear())
		waves.zombie_queued.connect(func(_row: int, kind: String): spawned.append(kind))
		waves.advance(config.start_seconds * 1000 + config.burst_duration)
		_expect(waves.wave_cones == 4 and waves.wave_buckets == 1, "Level %d guaranteed armor counts" % level)
		_expect(spawned.size() == config.burst_count and spawned.count("conehead") >= 4 and spawned.count("buckethead") >= 1, "Level %d queued burst" % level)
	return true

func _reward() -> bool:
	var run := MintRun.new(catalog, 47)
	run.passives["choice_problem"] = "purple"
	var reward := MintReward.new(run, false, false, [{"id": "alloy_watermelon"}, {"id": "splash_watermelon"}])
	_expect(reward.limit == 2, "Choice problem allows both slots")
	for index in [0, 1, 0]:
		reward.toggle(index)
		_expect(reward.chosen == [index], "Conflicting watermelon replaced by choice %d" % index)
	return true

func _ice_fire() -> bool:
	var run := MintRun.new(catalog, 47)
	run.passives = {"ice_pea": "blue", "fire_pea": "blue", "ice_fire": "gold", "trade_genius": "blue"}
	run.enter_shop()
	_expect(run.shop_sale_available and not run.can_remove_passive("ice_pea").is_empty(), "Ice fire blocks ice pea removal")
	_expect(run.sell_owned("passive", "ice_pea") == 0 and run.has_passive("ice_pea") and run.shop_sale_available, "Ice pea sale blocked")
	return true

func _slots() -> bool:
	var dir := "user://audit_qa_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var slots := MintSaveSlots.new(dir)
	var run := MintRun.new(catalog, 47)
	for scene in ["game", "shop"]:
		var payload := "battle" if scene == "game" else "shop"
		var data := {"version": MintCheckpoint.VERSION, "run_state": run.to_dict(), "scene": scene}
		_expect(slots.write(1, data) == OK and slots.summary(1).status == "unreadable", "Missing " + payload)
		data[payload] = {}
		_expect(slots.write(2, data) == OK and slots.summary(2).status == "ready", "Present " + payload)
		for slot in [1, 2]:
			var path := slots.path(slot)
			for file in [path, path + ".tmp"]:
				if FileAccess.file_exists(file):
					_expect(DirAccess.remove_absolute(file) == OK, "Remove scratch file")
	_expect(DirAccess.remove_absolute(dir) == OK, "Remove scratch directory")
	return true

func _shop() -> bool:
	var run := MintRun.new(catalog, 47)
	run.coins = 1000
	run.passives = {"membership_card": "blue", "trade_genius": "blue"}
	run.enter_shop()
	run.add_item("shopping_catalog", "white")
	var market := {"kind": "passive", "id": "supermarket", "rarity": "white", "base_price": 100, "price": run.wisdom_offer_price(100)}
	var item := {"kind": "item", "id": "mint", "rarity": "blue", "base_price": 200, "price": run.wisdom_offer_price(200)}
	var shop := MintIntermission.new(run, {"passives": [market], "items": [item]})
	_expect(shop.selected_key.is_empty() and shop.can_use_item("shopping_catalog|white"), "Catalog usable before selection")
	var price := int(item.price)
	_expect(shop.buy(market) and run.has_passive("supermarket"), "Buy supermarket")
	_expect(item.price > price and item.price == run.wisdom_offer_price(item.base_price), "Reprice after supermarket purchase")
	price = item.price
	shop.pick("passive", "membership_card")
	_expect(shop.sell() > 0 and not run.has_passive("membership_card"), "Sell membership card")
	_expect(item.price > price and item.price == run.wisdom_offer_price(item.base_price), "Reprice after membership sale")
	return true

func _unseen_imps(view: Node) -> void:
	var b: MintBattle = view.state
	var ashes: Array[WeakRef] = []
	for row in 5:
		var imp := b.add_zombie(row, "imp")
		imp.x = 420.0
		b.event_imp_thrown(imp, Vector2(820, 280))
		for tick in 110: b.advance(STEP)
		b.hit(imp, 1500, "cherry_bomb")
		b.advance(STEP)
		var entry: Dictionary = view.art.peeks[imp.get_instance_id()]
		_expect(imp.life <= 0 and entry.has("defeat_kind"), "Unseen imp actually died")
		if entry.has("ash"): ashes.append(weakref(entry.ash))
	view.art.update_views(STEP)
	for ash: WeakRef in ashes:
		_expect(not is_instance_valid(ash.get_ref()), "Unparented effect on a never-drawn imp")
