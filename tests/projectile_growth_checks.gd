extends SceneTree
## Real battle model and Wisdom Tree UI checks, using an isolated profile.
const TREE := preload("res://scripts/campaign/wisdom.gd")
const NURSERY := preload("res://scripts/ui/nursery.gd")
var ok := true

func _initialize() -> void: call_deferred("_run")

func _need(value: bool, message: String) -> void:
	if value: return
	ok = false
	printerr("FAIL: ", message)

func _run() -> void:
	var home := ProjectSettings.globalize_path("user://").replace("\\", "/").simplify_path()
	if not home.get_base_dir().get_file().begins_with("MintProjectile-"):
		printerr("FAIL: no isolated profile: ", home)
		quit(1)
		return
	var cat := MintCatalog.from_baseline()
	var materials: Script = load("res://scripts/ui/materials.gd")
	for ability in ["bloodlust", "eight_way_star"]:
		var art: Texture2D = materials.emblem("passive", ability)
		_need(art != null and art.resource_path.ends_with("/" + ability + ".png") and art.get_size() == Vector2(256, 256), "new badge: " + ability)
	var run := MintRun.new(cat, 351)
	for id in ["peashooter", "corn_thrower", "starfruit", "watermelon"]: _need(cat.is_projectile_plant(id), id)
	for id in ["sunflower", "spikeweed", "potato_mine", "cherry_bomb"]: _need(not cat.is_projectile_plant(id), id)
	run.plant_loadout = ["sunflower", "wallnut"]
	_need(not run.can_offer_passive("bloodlust", "white"), "No projectile plants in the loadout")
	run.plant_loadout.append("starfruit")
	_need(run.can_offer_passive("bloodlust", "white"), "One relevant plant is sufficient")
	for i in cat.rarities.size():
		_need(cat.value(cat.passives.bloodlust, cat.rarities[i]) == float(i + 1) * 0.01, "wrong tier")
		_need(cat.description(cat.passives.bloodlust, cat.rarities[i]).contains(str(i + 1) + "%"), "wrong rendered percent")
	run.apply_wisdom({})
	_need(not run.wisdom_can_draw("eight_way_star", "gold"), "locked wisdom cannot draw Gold")
	run.apply_wisdom({"eight_way_star": true})
	_need(run.wisdom_can_draw("eight_way_star", "gold") and not run.can_offer_passive("eight_way_star", "purple"), "gold unlock and rarity")
	run.passives = {"bloodlust": "gold"}
	var battle := MintBattle.new(run)
	var pea := battle.add_plant("peashooter", Vector2i(0, 2))
	var other := battle.add_plant("peashooter", Vector2i(1, 2))
	var corn := battle.add_plant("corn_thrower", Vector2i(0, 1))
	var z := battle.add_zombie(2, "normal", false)
	z.x = 540.0
	z.life = 35.0
	var shot := MintProjectile.new(z.bounds(battle.lawn).get_center(), 2, 18.0, pea)
	var next := MintProjectile.new(z.bounds(battle.lawn).get_center(), 2, 30.0, other)
	battle.projectiles.assign([shot, next])
	battle._update_projectiles(0.0)
	_need(is_zero_approx(pea.kill_attack_speed) and is_equal_approx(other.kill_attack_speed, .04), "only final shot owner is credited")
	_need(not battle.hit(z, 20000.0, "pea", other) and is_equal_approx(other.kill_attack_speed, .04), "duplicate death credits ignored")
	battle._collect_deaths()
	var fire_victim := battle.add_zombie(2, "normal", false)
	fire_victim.life = 1.0
	battle.burn(fire_victim, 1000.0, pea)
	battle.now = fire_victim.burn_tick
	battle._statuses()
	_need(is_equal_approx(pea.kill_attack_speed, .04), "lethal burn credited")
	battle._statuses()
	_need(is_equal_approx(pea.kill_attack_speed, .04), "lethal burn again not double-counted")
	battle._collect_deaths()
	var a := battle.add_zombie(1, "normal", false)
	var b := battle.add_zombie(2, "normal", false)
	a.x = 510.0
	b.x = a.x
	a.life = 1.0
	b.life = 1.0
	var kernel := MintProjectile.new(corn.bounds.get_center(), 1, 500.0, corn)
	kernel.type = "corn"
	kernel.corn_variant = "popcorn"
	kernel.landing = a.bounds(battle.lawn).get_center()
	battle._corn_impact(kernel, [a,b])
	_need(is_equal_approx(corn.kill_attack_speed, .08), "two popcorn kills credited")
	corn.kill_attack_speed = 4.98
	corn.add_projectile_kill_speed(.04)
	_need(corn.kill_attack_speed == 5.0 and corn.projectile_attack_rate() == 6.0, "bonus +500% cap")
	battle._collect_deaths()
	var save_enemy := battle.add_zombie(2, "normal", false)
	save_enemy.life = 1.0
	battle.burn(save_enemy, 1000.0, pea)
	battle.projectiles.append(MintProjectile.new(Vector2(120,200),1,20.0,corn))
	var saved := MintCheckpoint.pack(battle)
	var resumed: MintBattle = MintCheckpoint.restore(cat, saved).battle
	var saved_pea: MintPlant = resumed.plants[pea.cell]
	_need(is_equal_approx(saved_pea.kill_attack_speed, .04) and resumed.projectiles.back().source_plant == resumed.plants[corn.cell], "save counters and projectile owner")
	_need(resumed.zombies.back().burn_source == saved_pea, "save burn owner")
	saved.battle.plants[0].erase("kill_attack_speed")
	saved.battle.projectiles.back().erase("source_cell")
	saved.battle.zombies.back().erase("burn_source_cell")
	var legacy: MintBattle = MintCheckpoint.restore(cat, saved).battle
	_need(is_zero_approx(legacy.plants[pea.cell].kill_attack_speed) and legacy.projectiles.back().source_plant == null, "old saves still work")
	battle.plants.erase(pea.cell)
	var replacement := battle.add_plant("peashooter", pea.cell)
	var stale_victim := battle.add_zombie(2, "normal", false)
	stale_victim.life = 1.0
	battle.hit(stale_victim, 500.0, "pea", pea)
	_need(is_zero_approx(replacement.kill_attack_speed) and is_equal_approx(pea.kill_attack_speed, .04), "removed plant / new plant on same cell not credited")
	print("PASS: offer eligibility, every rarity, ownership, DOT, splash, cap, checkpoint and legacy")
	var star := battle.add_plant("starfruit", Vector2i(2, 2))
	battle.projectiles.clear()
	MintPlantActions._star(star, battle)
	_need(battle.projectiles.size() == 5, "untalented base has 5 shots")
	run.passives["eight_way_star"] = "gold"
	battle.projectiles.clear()
	battle.now += 5000.0
	MintPlantActions._star(star, battle)
	_need(battle.projectiles.size() == 8, "eight-way base")
	for i in battle.projectiles.size():
		_need(battle.projectiles[i].velocity.normalized().distance_to(Vector2.from_angle(TAU * i / 8.0)) < .0001, "angle")
	for rarity in cat.rarities:
		_need(int(cat.value(cat.passives.satellite_orbit, rarity)) == [12, 16, 20, 24][cat.rarities.find(rarity)], "updated satellite cap")
		run.passives["satellite_orbit"] = rarity
		battle.projectiles.clear()
		battle.now += 5000.0
		MintPlantActions._star(star, battle)
		_need(battle.projectiles.size() == 8, "first eight satellites")
		for i in battle.projectiles.size():
			_need(battle.projectiles[i].orbit_owner == star and absf(battle.projectiles[i].orbit_angle - TAU * i / 8.0) < .0001, "even orbit angles")
		for i in 4:
			battle.now += 5000.0
			MintPlantActions._star(star, battle)
		_need(battle.projectiles.size() == int(run.passive_value("satellite_orbit")), "retained existing orbit cap")
	print("PASS: normal/eight directions, four rings with eight first satellites, existing capacities")
	var reach_world := MintBattle.new(MintRun.new(cat, 405))
	var anchor := reach_world.add_plant("starfruit", Vector2i(3, 2))
	var hub := anchor.bounds.get_center()
	# Hold the ordinary zombie in its actual stopped-and-eating position.
	var biter := reach_world.add_zombie(2, "normal", false)
	biter.x = anchor.bounds.end.x - 1.0
	reach_world.now = 500.0
	MintZombieActions.update(biter, reach_world, 1.0 / 60.0)
	_need(biter.blocked == anchor and biter.attacking, "verified actual ordinary chewing geometry")
	var hp := biter.life
	for i in 2: reach_world.projectiles.append(_orbiter(anchor))
	reach_world._update_projectiles(0.0)
	_need(biter.life == hp - 35.0 and reach_world.projectiles.size() == 1, "bite contact hit but no whole-ring wipe")
	var rim := reach_world.add_zombie(2, "normal", false)
	rim.x = ceilf(hub.x + 76.0)
	var out := reach_world.add_zombie(2, "normal", false)
	out.x = ceilf(hub.x + 80.0)
	biter.life = 0.0
	reach_world._collect_deaths()
	var rim_before := rim.life
	var out_before := out.life
	reach_world._update_projectiles(0.0)
	_need(rim.life == rim_before - 35.0 and out.life == out_before, "short reach outside the art rim")
	rim.life = 0.0
	reach_world._collect_deaths()
	reach_world.projectiles.append(_orbiter(anchor))
	reach_world._update_projectiles(0.0)
	_need(out.life == out_before and reach_world.projectiles.size() == 1, "strict outer boundary")
	out.life = 0.0
	reach_world._collect_deaths()
	var inbound := reach_world.add_zombie(2, "normal", false)
	inbound.x = hub.x + 36.0
	var inbound_hp := inbound.life
	reach_world.projectiles.clear()
	var heading_north := _orbiter(anchor)
	heading_north.orbit_angle = -PI / 2.0
	reach_world.projectiles.append(heading_north)
	reach_world._update_projectiles(0.0)
	_need(inbound.life == inbound_hp and reach_world.projectiles.size() == 1, "only the swept sector, not instant full-disk damage")
	reach_world.projectiles.clear()
	var ray := MintProjectile.new(hub + Vector2(70.0, 0.0),2,35.0,anchor)
	ray.type = "star"
	reach_world.projectiles.append(ray)
	inbound.x = hub.x + 30.0 - inbound.width
	reach_world._update_projectiles(0.0)
	_need(inbound.life == inbound_hp, "regular star collision unchanged")
	print("PASS: real bite contact, edge +8px boundary, angular sweep, no ordinary ray regression")
	var new_leaf := TREE.nodes().find_custom(func(node: Dictionary) -> bool: return node.id == "eight_way_star")
	if new_leaf == -1:
		_need(false, "Eight-way Support Wisdom Tree leaf exists")
		quit(1)
		return
	var view := Control.new()
	view.set_script(NURSERY)
	view.set("points", 4)
	var bought := []
	view.set("persist_leaf", func(i: int) -> int: bought.append(i); return OK)
	var flags := {}
	var parent: int = TREE.nodes()[new_leaf].parent
	while parent >= 0:
		flags[TREE.nodes()[parent].id] = true
		parent = TREE.nodes()[parent].parent
	view.set("profile_flags", flags)
	root.add_child(view)
	await process_frame
	var edges: Array = view.get("world_edges")
	if edges[new_leaf].is_empty():
		_need(false, "leaf has a real tree contour")
	else:
		var center: Vector2 = view.call("_point", new_leaf)
		view.call("_set_camera", clampf(338.0 - center.y, 0.0, view.get("camera_limit")))
		view.call("_refresh")
		view.call("_enter_tip", new_leaf)
		_need(view.get("tooltip").visible and view.get("tip_label").text == cat.passives.eight_way_star.name, "leaf tooltip")
		_need(view.get("rims")[new_leaf].visible and view.get("leaf_nodes")[new_leaf].visible, "clickable, glowing new leaf")
		view.call("_activate", new_leaf)
		_need(bought == [new_leaf] and int(view.get("points")) == 1, "leaf purchase spends three fertilizer")
	await preload("res://tests/scene_cleanup.gd").finish(self, view)
	print("PASS: clickable Wisdom Tree leaf and tooltip")
	quit(0 if ok else 1)
func _orbiter(owner: MintPlant) -> MintProjectile:
	var shot := MintProjectile.new(owner.bounds.get_center() + Vector2(70.0, 0.0), owner.cell.y, 35.0, owner)
	shot.type = "star"
	shot.orbit_owner = owner
	return shot