extends SceneTree
## Fixtures open the real campaign scene and exercise its battle/menu entry points.
var failures := 0
const ELITE := preload("res://scripts/battle/elite_rules.gd")

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, label: String) -> void:
	if condition: return
	failures += 1
	printerr("FAIL: ", label)

func make_run(level: int = 1, boss := "miner") -> MintRun:
	var r := MintRun.new(MintCatalog.from_baseline(), 871553)
	r.level = level
	r.boss_order.assign([boss, boss, boss])
	return r

func pea_shoots(sun_cell: Vector2i, dead := false) -> bool:
	var r := make_run()
	r.passives["princess_knight"] = "gold"
	var w := MintBattle.new(r)
	var p := w.add_plant("peashooter", Vector2i(4, 2))
	var flower := w.add_plant("sunflower", sun_cell)
	if dead: flower.health = 0.0
	w.add_zombie(2, "normal")
	w.now = 900.0
	p.last_shot = 0.0
	MintPlantActions.update(p, w, 0.0)
	return not w.projectiles.is_empty()

func orbit_hits(dx: float, row_delta: int) -> bool:
	var w := MintBattle.new(make_run())
	var p := w.add_plant("starfruit", Vector2i(4, 2))
	var hub := p.bounds.get_center()
	var z := w.add_zombie(p.cell.y + row_delta, "normal")
	z.x = hub.x + dx - (z.width if dx < 0 else 0.0)
	var reach := hub.direction_to(hub.clamp(z.bounds(w.lawn).position, z.bounds(w.lawn).end))
	var shot := MintProjectile.new(hub, p.cell.y, 5.0, p)
	shot.type = "star"
	shot.orbit_owner = p
	shot.orbit_angle = reach.angle()
	shot.position = hub + reach * shot.orbit_radius
	w.projectiles.append(shot)
	w._update_projectiles(0.0)
	return z.life < z.max_life

func mining() -> void:
	for level: int in [10, 20, 30]:
		var w := MintBattle.new(make_run(level))
		var period: int = {10:10000,20:8000,30:5000}[level]
		w.waves.advance(9999.0)
		check(w.zombies.is_empty(), "no helper before ten seconds")
		w.waves.advance(10000.0)
		check(w.zombies.size() == 1 and w.zombies[0].worker, "first ten-second extra")
		w.waves.advance(10000.0 + period - 1.0)
		check(w.waves.miner_extra_count == 1, "extra not early")
		w.waves.advance(10000.0 + period)
		check(w.waves.miner_extra_count == 2, "level-specific period")
		var copy: MintBattle = MintCheckpoint.restore(w.run.catalog, MintCheckpoint.pack(w)).battle
		copy.waves.advance(10000.0 + period)
		check(copy.waves.miner_extra_count == 2, "checkpoint does not spawn duplicate extra")
		copy.waves.advance(10000.0 + period * 2.0)
		check(copy.waves.miner_extra_count == 3, "checkpoint maintains cadence")
		var n := w.zombies.size()
		w.waves._schedule(2, "normal")
		w.waves._schedule(2, "conehead")
		w.waves._schedule(2, "buckethead")
		w.waves._schedule(2, "pole_vault")
		check(w.zombies.size() == n + 4 and w.zombies[n].worker and w.zombies[n + 1].worker
			and w.zombies[n + 2].worker and not w.zombies[n + 3].worker, "base types convert, specialists don't")
		print("MINING CADENCE level=",level," first=10000 interval=",period)
	var shaft := MintBattle.new(make_run(10))
	var back := shaft.add_plant("wallnut", Vector2i(4, 2))
	shaft.add_plant("sunflower", Vector2i(7, 2))
	for id: String in ["miner", "worker_normal", "worker_conehead", "worker_buckethead"]:
		var z := shaft.add_zombie(2, id)
		for i in range(600):
			shaft.now += 1000.0 / 60.0
			MintZombieActions.update(z, shaft, 1.0 / 60.0)
			if z.mining == "surface": break
		check(z.mining == "surface" and z.direction() == 1 and is_equal_approx(z.x + z.width + 6.0, back.bounds.position.x),
			id + " emerges immediately behind rearmost plant")
		for i in range(60):
			shaft.now += 1000.0 / 60.0
			MintZombieActions.update(z, shaft, 1.0 / 60.0)
			if z.blocked != null: break
		check(z.blocked == back, id + " bites from the left")
	for level: int in [1, 5, 15, 25]:
		var r := make_run(level)
		var dog := MintZombie.new(ELITE.DOG, 0, r)
		var normal := MintZombie.new("normal", 0, r)
		check(is_equal_approx(dog.speed, normal.speed * 2.0), "dog moves twice baseline at level " + str(level))
		check(load("res://scripts/ui/developer_entries.gd").zombies(r).any(func(entry: Dictionary) -> bool: return entry.id == ELITE.DOG and entry.art != null),
			"developer list has preview dog")

func _run() -> void:
	check(pea_shoots(Vector2i(3,2)), "only directly behind sunlight accelerates")
	for cell: Vector2i in [Vector2i(3,1), Vector2i(5,2), Vector2i(2,2), Vector2i(4,1)]:
		check(not pea_shoots(cell), "unqualified sunflower " + str(cell))
	check(not pea_shoots(Vector2i(3,2), true), "dead sunflower provides no bonus")
	check(orbit_hits(-76.0, 0) and orbit_hits(76.0, 0), "real shots hit equal front and rear reach")
	check(not orbit_hits(-80.0, 0) and not orbit_hits(80.0, 0), "real shots cannot exceed equal side limit")
	check(orbit_hits(20.0, -1) and not orbit_hits(41.0, -1) and not orbit_hits(0.0, -2), "only a small cap above")
	mining()
	var scene: Control = load("res://scenes/campaign.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	var r := make_run()
	r.passives = {"last_stand":"white", "princess_knight":"gold"}
	scene.run = r
	scene._new_battle(false)
	await process_frame
	var w: MintBattle = scene.battle
	w.waves.started_waves.assign([1])
	var cell := Vector2i(4, 2)
	w.add_plant("wallnut", cell)
	var v = scene.battle_view
	v.set_process(false)
	v.hud.update_readout(0.0, "", "", false, false)
	check(not w.can_select("wallnut") and not v.hud.shovel.disabled, "final wave blocks planting, but the shovel remains enabled")
	v.hud.shovel.set_pressed_no_signal(true)
	v.hud.shovel_chosen.emit()
	var center: Vector2 = v.projection.point(w.lawn.cell_rect(cell).get_center())
	var click := InputEventMouseButton.new()
	click.position = v.get_global_transform_with_canvas() * center
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	v._unhandled_input(click)
	check(not w.plants.has(cell), "real shovel workflow digs during Last Stand")
	scene._developer_remove_passives()
	await process_frame
	var remove: Button
	for button: Button in scene.modal.find_children("*", "Button", true, false):
		if button.get_meta("passive_id", "") == "princess_knight": remove = button
	check(remove != null, "menu shows individually deletable owned passives")
	if remove != null: remove.pressed.emit()
	check(not r.has_passive("princess_knight") and r.has_passive("last_stand"), "exactly one selected buff removed")
	scene._developer_zombies()
	await process_frame
	var browser: Node = scene.modal.get_node("DeveloperBrowser")
	for entry: Dictionary in browser.entries:
		if entry.id == ELITE.DOG: browser.action_requested.emit(entry, 2)
	check(v.developer_spawn == ELITE.DOG and v.developer_spawn_count == 2, "dog selectable in developer UI")
	v._unhandled_input(click)
	check(w.zombies.size() == 2 and w.zombies[0].id == ELITE.DOG and w.zombies[1].id == ELITE.DOG,
		"battle spawn mode places the requested dogs")
	print("BATTLE MECHANICS QA failures=", failures)
	await preload("res://tests/scene_cleanup.gd").finish(self,scene)
	quit(0 if failures == 0 else 1)
