extends SceneTree
## QA suite for v0.3.70: Row 0 Boss avoidance, unified blue shield bar state,
## Coffee Shroom 4-stage stacking evolution, 6 passives, checkpoint & achievement.

var catalog: MintCatalog
var failures := 0

func _initialize() -> void:
	catalog = MintCatalog.from_baseline()
	_test_row0_boss_avoidance()
	_test_catalog_and_stacking_evolution()
	_test_stage_behaviors_and_winged_immunity()
	_test_passives_dense_fog_shield_spread_ripen()
	_test_shield_bar_and_checkpoint_roundtrip()
	_test_achievement_catalog()
	_test_v0371_bug_fixes()
	_test_v0371_new_passives()
	if failures == 0:
		print("PASS coffee_shroom_qa (all checks passed)")
	quit(1 if failures > 0 else 0)

func ck(ok: bool, msg: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", msg)

func _make_run(seed := 7001) -> MintRun:
	var r := MintRun.new(catalog, seed)
	r.plant_loadout = ["peashooter", "sunflower", "wallnut", "squash", "cherry_bomb",
		"potato_mine", "chomper", "jalapeno", "starfruit", "coffee_shroom"]
	r.initial_loadout = r.plant_loadout.duplicate()
	return r

func _test_row0_boss_avoidance() -> void:
	var run := _make_run(101)
	run.level = 10
	var b := MintBattle.new(run)
	for i in 40:
		var g := b.add_boss("gargantuar", -1, false)
		ck(g.row >= 1, "default gargantuar avoids row 0 (got %d)" % g.row)
		var w := b.add_boss("winged", -1, false)
		ck(w.row >= 1, "default winged avoids row 0 (got %d)" % w.row)
	var explicit_g := b.add_boss("gargantuar", 0, false)
	ck(explicit_g.row == 0, "explicit row 0 gargantuar honored for tests/dev tool")
	var explicit_w := b.add_boss("winged", 0, false)
	ck(explicit_w.row == 0, "explicit row 0 winged honored for tests/dev tool")

func _test_catalog_and_stacking_evolution() -> void:
	ck(catalog.plants.has("coffee_shroom"), "coffee_shroom registered in baseline")
	var def: Dictionary = catalog.plants["coffee_shroom"]
	ck(def.name == "咖啡菇" and int(def.cost) == 25 and int(def.cooldown) == 5000 and int(def.health) == 300,
		"coffee_shroom stats match 25 sun / 5s CD / 300 HP")
	var run := _make_run(202)
	ck(run.is_projectile_plant("coffee_shroom"), "coffee_shroom counts as projectile plant")
	var b := MintBattle.new(run)
	b.sun = 500
	b.no_cooldown = true
	var cell := Vector2i(2, 2)
	ck(b.plant_seed("coffee_shroom", cell), "stage 1 planted")
	var p: MintPlant = b.plants[cell]
	ck(p.shroom_stage == 1 and p.art == "coffee_shroom" and p.paid_sun == 25 and b.sun == 475, "stage 1 state")
	ck(not b.can_plant("peashooter", cell), "other plants cannot overwrite coffee_shroom")
	ck(b.can_plant("coffee_shroom", cell), "coffee_shroom can stack onto stage 1")
	p.health = 120.0
	ck(b.plant_seed("coffee_shroom", cell), "stage 2 evolution succeeds")
	ck(p.shroom_stage == 2 and p.art == "coffee_scaredy" and p.health == p.max_health and p.paid_sun == 50 and b.sun == 450,
		"stage 2 state & HP refill")
	ck(b.plant_seed("coffee_shroom", cell), "stage 3 evolution succeeds")
	ck(p.shroom_stage == 3 and p.art == "coffee_fume" and p.paid_sun == 75 and b.sun == 425, "stage 3 state")
	ck(not b.can_plant("coffee_shroom", cell), "stage 3 cannot evolve without gloom_shroom passive")
	run.passives["gloom_shroom"] = "gold"
	ck(b.can_plant("coffee_shroom", cell), "gloom_shroom unlocks stage 4 stacking")
	ck(b.plant_seed("coffee_shroom", cell), "stage 4 evolution succeeds")
	ck(p.shroom_stage == 4 and p.art == "coffee_gloom" and p.paid_sun == 100 and b.sun == 400, "stage 4 state")
	ck(not b.can_plant("coffee_shroom", cell), "stage 4 is max stage")

func _test_stage_behaviors_and_winged_immunity() -> void:
	# Stage 1 short range & max_distance
	var run := _make_run(303)
	var b := MintBattle.new(run)
	b.sun = 500
	b.no_cooldown = true
	var p := b.add_plant("coffee_shroom", Vector2i(1, 2))
	var far_z := b.add_zombie(2, "normal", false)
	far_z.x = b.lawn.cell_rect(Vector2i(7, 2)).position.x
	b.advance(0.05)
	ck(b.projectiles.is_empty(), "stage 1 puff ignores zombie beyond 3.2 tiles")
	var near_z := b.add_zombie(2, "normal", false)
	near_z.x = b.lawn.cell_rect(Vector2i(3, 2)).position.x
	b.advance(0.05)
	ck(b.projectiles.size() == 1 and b.projectiles[0].type == "spore_small", "stage 1 fires spore_small within range")
	var hp_before := near_z.life
	for i in 25: b.advance(0.04)
	ck(near_z.life < hp_before, "stage 1 spore hits ground zombie")

	# Stage 2 snipe, hide, and 50% DR
	var b2 := MintBattle.new(_make_run(304))
	var sc := b2.add_plant("coffee_shroom", Vector2i(1, 2))
	b2.evolve_shroom(sc)
	var sniper_target := b2.add_zombie(2, "normal", false)
	sniper_target.x = b2.lawn.cell_rect(Vector2i(7, 2)).position.x
	b2.advance(0.05)
	ck(not sc.shroom_scared and b2.projectiles.size() == 1 and b2.projectiles[0].type == "spore_long",
		"stage 2 snipes across full lane")
	var close_z := b2.add_zombie(2, "normal", false)
	close_z.x = b2.lawn.cell_rect(Vector2i(2, 2)).position.x
	b2.projectiles.clear()
	b2.advance(1.5)
	ck(sc.shroom_scared and sc.art == "coffee_scaredy_hide" and b2.projectiles.is_empty(),
		"stage 2 hides and stops firing when zombie is close")
	var hp0 := sc.health
	sc.damage(100.0, b2.now, b2.run)
	ck(is_equal_approx(hp0 - sc.health, 50.0), "hidden stage 2 takes 50% reduced bite damage")

	# Stage 3 piercing fume & Winged immunity
	var b3 := MintBattle.new(_make_run(305))
	var fm := b3.add_plant("coffee_shroom", Vector2i(1, 2))
	b3.evolve_shroom(fm)
	b3.evolve_shroom(fm)
	var z1 := b3.add_zombie(2, "conehead", false)
	var z2 := b3.add_zombie(2, "conehead", false)
	var wg := b3.add_boss("winged", 2, false)
	z1.x = b3.lawn.cell_rect(Vector2i(2, 2)).position.x
	z2.x = b3.lawn.cell_rect(Vector2i(4, 2)).position.x
	wg.x = b3.lawn.cell_rect(Vector2i(3, 2)).position.x
	var wg_hp := wg.life
	var z1_hp := z1.life
	var z2_hp := z2.life
	b3.advance(0.05)
	ck(z1.life < z1_hp and z2.life < z2_hp, "stage 3 fume pierces multiple ground zombies")
	ck(wg.life == wg_hp, "stage 3 fume respects Winged Boss immunity")

	# Stage 4 3x3 omnidirectional gloom (including behind & adjacent rows)
	var run4 := _make_run(306)
	run4.passives["gloom_shroom"] = "gold"
	var b4 := MintBattle.new(run4)
	var gl := b4.add_plant("coffee_shroom", Vector2i(3, 2))
	b4.evolve_shroom(gl)
	b4.evolve_shroom(gl)
	b4.evolve_shroom(gl)
	var behind := b4.add_zombie(2, "conehead", false)
	var above := b4.add_zombie(1, "conehead", false)
	var below := b4.add_zombie(3, "conehead", false)
	behind.x = b4.lawn.cell_rect(Vector2i(2, 2)).position.x
	above.x = b4.lawn.cell_rect(Vector2i(3, 1)).position.x
	below.x = b4.lawn.cell_rect(Vector2i(4, 3)).position.x
	var bh0 := behind.life
	var ab0 := above.life
	var bl0 := below.life
	b4.advance(0.05)
	ck(behind.life < bh0 and above.life < ab0 and below.life < bl0, "stage 4 gloom hits 3x3 including rear & adjacent rows")

func _test_passives_dense_fog_shield_spread_ripen() -> void:
	# fast_shroom_card
	var r1 := _make_run(401)
	r1.passives["fast_shroom_card"] = "gold"
	var b1 := MintBattle.new(r1)
	ck(is_equal_approx(b1.card_cooldown("coffee_shroom"), 2500.0), "gold fast_shroom_card reduces CD 5s -> 2.5s")

	# dense_fog: pierce for Stage 2 + 100% range for Stage 3
	var r2 := _make_run(402)
	r2.passives["dense_fog"] = "gold"
	var b2 := MintBattle.new(r2)
	var sc := b2.add_plant("coffee_shroom", Vector2i(0, 2))
	b2.evolve_shroom(sc)
	var targets_row: Array[MintZombie] = []
	for i in 4:
		var zz := b2.add_zombie(2, "conehead", false)
		zz.x = b2.lawn.cell_rect(Vector2i(4 + i, 2)).position.x
		targets_row.append(zz)
	b2.advance(0.05)
	ck(b2.projectiles.size() == 1 and b2.projectiles[0].pierce == 4, "gold dense_fog gives +4 pierce to stage 2")
	for i in 60: b2.advance(0.04)
	var hit_count := 0
	for zz in targets_row:
		if zz.life < zz.max_life: hit_count += 1
	ck(hit_count >= 4, "stage 2 spore pierces all 4 targets with dense_fog (hit %d)" % hit_count)

	var b2f := MintBattle.new(r2)
	var fm := b2f.add_plant("coffee_shroom", Vector2i(0, 2))
	b2f.evolve_shroom(fm)
	b2f.evolve_shroom(fm)
	var far_fume := b2f.add_zombie(2, "conehead", false)
	far_fume.x = b2f.lawn.cell_rect(Vector2i(7, 2)).position.x
	var ff0 := far_fume.life
	b2f.advance(0.05)
	ck(far_fume.life < ff0, "gold dense_fog doubles stage 3 fume range (+100%) to reach col 7")

	# shroom_shield: blue shield (no pumpkin) + knockback non-Boss only
	var r3 := _make_run(403)
	r3.passives["shroom_shield"] = "blue"
	var b3 := MintBattle.new(r3)
	var sh := b3.add_plant("coffee_shroom", Vector2i(2, 2))
	var z_norm := b3.add_zombie(2, "normal", false)
	z_norm.x = b3.lawn.cell_rect(Vector2i(3, 2)).position.x
	var z_boss := b3.add_boss("gargantuar", 2, false)
	z_boss.x = b3.lawn.cell_rect(Vector2i(3, 2)).position.x + 22.0
	var xn0 := z_norm.x
	var xb0 := z_boss.x
	b3.evolve_shroom(sh)
	ck(is_equal_approx(sh.shield, 300.0) and is_equal_approx(sh.shield_max, 300.0) and not sh.has_pumpkin_shell,
		"shroom_shield grants blue shield without pumpkin shell")
	ck(z_norm.x > xn0 + 30.0, "shroom_shield knocks back nearby front non-Boss zombie")
	ck(is_equal_approx(z_boss.x, xb0), "shroom_shield does not knock back Boss")

	# spore_spread + auto_ripen
	var r4 := _make_run(404)
	r4.passives["spore_spread"] = "gold"
	r4.passives["auto_ripen"] = "gold"
	r4.passives["gloom_shroom"] = "gold"
	var b4 := MintBattle.new(r4)
	var sp := b4.add_plant("coffee_shroom", Vector2i(2, 2))
	b4.evolve_shroom(sp)
	b4.evolve_shroom(sp) # Stage 3 fume
	for i in 8:
		var imp := b4.add_zombie(2, "imp", false)
		imp.life = 10.0
		imp.x = b4.lawn.cell_rect(Vector2i(3, 2)).position.x + float(i) * 4.0
	b4.advance(0.05)
	ck(b4.plants.size() > 1, "spore_spread sprouts free Stage 1 coffee_shroom on kills")
	b4.advance(0.05)
	ck(sp.shroom_stage == 4, "auto_ripen evolves stage 3 -> 4 after >=6 kills when gloom_shroom owned")

	# Time-based auto_ripen capped at 3 without gloom_shroom
	var r5 := _make_run(405)
	r5.passives["auto_ripen"] = "gold"
	var b5 := MintBattle.new(r5)
	var ap := b5.add_plant("coffee_shroom", Vector2i(1, 1))
	for i in 400: b5.advance(0.05) # 20s
	ck(ap.shroom_stage == 2, "auto_ripen advances stage 1 -> 2 after 18s alive")
	for i in 800: b5.advance(0.05) # +40s
	ck(ap.shroom_stage == 3, "auto_ripen caps at stage 3 without gloom_shroom")

func _test_shield_bar_and_checkpoint_roundtrip() -> void:
	var r := _make_run(501)
	r.passives["shroom_shield"] = "purple"
	r.add_item("pumpkin", "blue", 1)
	var b := MintBattle.new(r)
	var pea := b.add_plant("peashooter", Vector2i(1, 1))
	var sh := b.add_plant("coffee_shroom", Vector2i(2, 2))
	b.evolve_shroom(sh)
	ck(MintItems.activate_in_battle(b, "pumpkin|blue", pea.bounds.get_center()), "pumpkin item activates")
	ck(pea.has_pumpkin_shell and is_equal_approx(pea.shield, 600.0), "pumpkin sets has_pumpkin_shell + shield")
	ck(not sh.has_pumpkin_shell and is_equal_approx(sh.shield, 500.0), "shroom_shield keeps has_pumpkin_shell=false")
	var packed := MintCheckpoint.pack(b)
	# Also verify backward-compat for legacy save lacking has_pumpkin_shell
	for st: Dictionary in packed.battle.plants:
		if st.id == "peashooter":
			st.erase("has_pumpkin_shell")
	var restored: MintBattle = MintCheckpoint.restore(catalog, packed).battle
	var r_pea: MintPlant = restored.plants[Vector2i(1, 1)]
	var r_sh: MintPlant = restored.plants[Vector2i(2, 2)]
	ck(r_pea.has_pumpkin_shell and is_equal_approx(r_pea.shield, 600.0), "legacy shielded save defaults to pumpkin shell")
	ck(not r_sh.has_pumpkin_shell and r_sh.shroom_stage == 2 and is_equal_approx(r_sh.shield, 500.0),
		"coffee_shroom stage & non-pumpkin shield survive checkpoint round-trip")
	r_pea.damage(650.0, restored.now, restored.run)
	ck(r_pea.shield <= 0.0 and not r_pea.has_pumpkin_shell, "breaking shield clears has_pumpkin_shell")

func _test_achievement_catalog() -> void:
	var all := MintAchievements.catalog()
	ck(all.size() == 28, "achievement catalog expanded to 28 entries (got %d)" % all.size())
	var spec := MintAchievements.by_id("unused_coffee_shroom")
	ck(not spec.is_empty() and spec.title == "早睡早起", "unused_coffee_shroom registered as 早睡早起")
	var r := _make_run(601)
	r.level = int(catalog.tuning.CAMPAIGN_LEVELS)
	var b := MintBattle.new(r)
	var earned := MintAchievements.evaluate(r, b, true, {})
	ck("unused_coffee_shroom" in earned, "unused_coffee_shroom unlocks on campaign win without planting coffee_shroom")

func _test_v0371_bug_fixes() -> void:
	# 1. seed_used fires on manual plant + stacking evolution, NOT on spore_spread free sprout
	var r1 := _make_run(7101)
	r1.passives["spore_spread"] = "gold"
	var b1 := MintBattle.new(r1)
	b1.sun = 500
	b1.no_cooldown = true
	var seed_events: Array[String] = []
	b1.seed_used.connect(func(id: String) -> void: seed_events.append(id))
	ck(b1.plant_seed("coffee_shroom", Vector2i(2, 2)), "manual plant stage 1")
	ck(b1.plant_seed("coffee_shroom", Vector2i(2, 2)), "manual stack stage 2")
	ck(b1.plant_seed("coffee_shroom", Vector2i(2, 2)), "manual stack stage 3")
	ck(seed_events.size() == 3, "seed_used emitted 3 times for plant + 2 stack evolutions (got %d)" % seed_events.size())
	for i in 8:
		var imp := b1.add_zombie(2, "imp", false)
		imp.life = 10.0
		imp.x = b1.lawn.cell_rect(Vector2i(3, 2)).position.x + float(i) * 3.0
	b1.advance(0.05)
	ck(b1.plants.size() > 1 and seed_events.size() == 3, "spore_spread free sprout does NOT emit seed_used")

	# 2. shroom_shield knockback respects right-edge zombies, surfacing workers, and mid-vault pole_vaulters
	var r2 := _make_run(7102)
	r2.passives["shroom_shield"] = "gold"
	var b2 := MintBattle.new(r2)
	var sh := b2.add_plant("coffee_shroom", Vector2i(7, 2))
	var z_edge := b2.add_zombie(2, "normal", false)
	z_edge.x = 930.0
	var z_vaulter := b2.add_zombie(2, "pole_vault", false)
	z_vaulter.x = b2.lawn.cell_rect(Vector2i(8, 2)).position.x
	z_vaulter.action_at = b2.now
	z_vaulter.action_end = b2.now + 500.0
	var xv0 := z_vaulter.x
	var z_worker := b2.add_zombie(2, "worker_normal", false)
	z_worker.x = b2.lawn.cell_rect(Vector2i(7, 2)).position.x + 25.0
	z_worker.mining = "surface"
	var xw0 := z_worker.x
	b2.evolve_shroom(sh)
	ck(z_edge.x >= 930.0, "right-edge zombie is never pulled leftward by shroom_shield (x=%.1f)" % z_edge.x)
	ck(is_equal_approx(z_vaulter.x, xv0), "mid-vault pole_vaulter is not snapped by shroom_shield")
	ck(is_equal_approx(z_worker.x, xw0), "surfacing worker is not displaced by shroom_shield")

	# 3. Pumpkin + shroom_shield stack additively and cap cleanly at pumpkin_max + sv
	var r3 := _make_run(7103)
	r3.passives["shroom_shield"] = "blue" # +300
	r3.passives["gloom_shroom"] = "gold"
	r3.add_item("pumpkin", "gold", 1) # +1200
	var b3 := MintBattle.new(r3)
	var sp := b3.add_plant("coffee_shroom", Vector2i(2, 2))
	ck(MintItems.activate_in_battle(b3, "pumpkin|gold", sp.bounds.get_center()), "gold pumpkin on coffee_shroom")
	ck(is_equal_approx(sp.shield, 1200.0) and is_equal_approx(sp.pumpkin_max, 1200.0), "pumpkin sets pumpkin_max=1200")
	b3.evolve_shroom(sp)
	ck(is_equal_approx(sp.shield, 1500.0) and is_equal_approx(sp.shield_max, 1500.0), "evolution adds +300 onto gold pumpkin (1500)")
	b3.evolve_shroom(sp)
	b3.evolve_shroom(sp)
	ck(is_equal_approx(sp.shield, 1500.0), "repeated evolutions cap at pumpkin_max + sv (1500), never 2100+")

	# Reverse order: shroom_shield first, then pumpkin adds cleanly
	var r3b := _make_run(7104)
	r3b.passives["shroom_shield"] = "gold" # +800
	r3b.add_item("pumpkin", "white", 1) # +300
	var b3b := MintBattle.new(r3b)
	var sp2 := b3b.add_plant("coffee_shroom", Vector2i(2, 2))
	b3b.evolve_shroom(sp2)
	ck(is_equal_approx(sp2.shield, 800.0), "gold shroom_shield grants 800")
	ck(MintItems.activate_in_battle(b3b, "pumpkin|white", sp2.bounds.get_center()), "white pumpkin onto 800 shroom_shield")
	ck(is_equal_approx(sp2.shield, 1100.0) and sp2.has_pumpkin_shell, "white pumpkin adds +300 instead of overwriting 800 -> 300")

	# 4. spore_spread sprouting under a walking zombie resets z.last_bite (no instant 50ms bite)
	var r4 := _make_run(7105)
	r4.passives["spore_spread"] = "gold"
	var b4 := MintBattle.new(r4)
	b4.advance(2.0) # advance clock so z.last_bite == 0 would otherwise trigger immediately
	var killer := b4.add_plant("coffee_shroom", Vector2i(1, 2))
	b4.evolve_shroom(killer)
	b4.evolve_shroom(killer)
	var walker := b4.add_zombie(2, "buckethead", false)
	walker.x = b4.lawn.cell_rect(Vector2i(2, 2)).position.x + 12.0
	walker.last_bite = 0.0
	for col in [0, 1, 3, 4, 5, 6, 7, 8]:
		for row in 5:
			if not b4.plants.has(Vector2i(col, row)):
				b4.add_plant("sunflower", Vector2i(col, row))
	for row in [0, 1, 3, 4]:
		b4.add_plant("sunflower", Vector2i(2, row))
	# Only Vector2i(2, 2) is empty! Spawn weak imps to guarantee spore_spread picks (2, 2)
	for i in 12:
		var imp := b4.add_zombie(2, "imp", false)
		imp.life = 10.0
		imp.x = b4.lawn.cell_rect(Vector2i(3, 2)).position.x
	b4.advance(0.05)
	ck(b4.plants.has(Vector2i(2, 2)), "spore_spread sprouted on exact target cell (2,2)")
	var sprouted: MintPlant = b4.plants[Vector2i(2, 2)]
	ck(sprouted.health == sprouted.max_health, "sprouted shroom was not bitten instantly on spawn frame")
	b4.advance(0.05)
	ck(sprouted.health == sprouted.max_health, "sprouted shroom still unbitten 50ms after sprouting")

	# 5. dense_fog Gloom vertical range: white (+20%) hits 3 rows only, gold (+100%) reaches all 5 rows
	var r5w := _make_run(7106)
	r5w.passives["gloom_shroom"] = "gold"
	r5w.passives["dense_fog"] = "white"
	var b5w := MintBattle.new(r5w)
	var gl_w := b5w.add_plant("coffee_shroom", Vector2i(4, 2))
	b5w.evolve_shroom(gl_w); b5w.evolve_shroom(gl_w); b5w.evolve_shroom(gl_w)
	var z_row0 := b5w.add_zombie(0, "conehead", false)
	var z_row1 := b5w.add_zombie(1, "conehead", false)
	var z_row4 := b5w.add_zombie(4, "conehead", false)
	for zz in [z_row0, z_row1, z_row4]: zz.x = b5w.lawn.cell_rect(Vector2i(4, zz.row)).position.x
	b5w.advance(0.05)
	ck(z_row1.life < z_row1.max_life, "white dense_fog gloom hits adjacent row 1")
	ck(z_row0.life == z_row0.max_life and z_row4.life == z_row4.max_life,
		"white dense_fog gloom does NOT leak into distant rows 0 and 4")

	var r5g := _make_run(7107)
	r5g.passives["gloom_shroom"] = "gold"
	r5g.passives["dense_fog"] = "gold"
	var b5g := MintBattle.new(r5g)
	var gl_g := b5g.add_plant("coffee_shroom", Vector2i(4, 2))
	b5g.evolve_shroom(gl_g); b5g.evolve_shroom(gl_g); b5g.evolve_shroom(gl_g)
	var z_g0 := b5g.add_zombie(0, "conehead", false)
	var z_g4 := b5g.add_zombie(4, "conehead", false)
	z_g0.x = b5g.lawn.cell_rect(Vector2i(4, 0)).position.x
	z_g4.x = b5g.lawn.cell_rect(Vector2i(4, 4)).position.x
	b5g.advance(0.05)
	ck(z_g0.life < z_g0.max_life and z_g4.life < z_g4.max_life, "gold dense_fog (+100%) gloom reaches rows 0 and 4")

func _test_v0371_new_passives() -> void:
	# 1. double_espresso speeds up ALL 4 stages
	for stage in [1, 2, 3, 4]:
		var r_base := _make_run(7200 + stage)
		r_base.passives["gloom_shroom"] = "gold"
		var b_base := MintBattle.new(r_base)
		var p_base := b_base.add_plant("coffee_shroom", Vector2i(1, 2))
		for _s in (stage - 1): b_base.evolve_shroom(p_base)
		var z_base := b_base.add_zombie(2, "football", false)
		z_base.life = 99999.0; z_base.max_life = 99999.0
		z_base.x = b_base.lawn.cell_rect(Vector2i(2 if stage != 2 else 6, 2)).position.x
		var r_fast := _make_run(7210 + stage)
		r_fast.passives["gloom_shroom"] = "gold"
		r_fast.passives["double_espresso"] = "gold"
		var b_fast := MintBattle.new(r_fast)
		var p_fast := b_fast.add_plant("coffee_shroom", Vector2i(1, 2))
		for _s in (stage - 1): b_fast.evolve_shroom(p_fast)
		var z_fast := b_fast.add_zombie(2, "football", false)
		z_fast.life = 99999.0; z_fast.max_life = 99999.0
		z_fast.x = b_fast.lawn.cell_rect(Vector2i(2 if stage != 2 else 6, 2)).position.x
		for _t in 640:
			z_base.x = b_base.lawn.cell_rect(Vector2i(2 if stage != 2 else 6, 2)).position.x
			z_fast.x = b_fast.lawn.cell_rect(Vector2i(2 if stage != 2 else 6, 2)).position.x
			b_base.advance(0.025)
			b_fast.advance(0.025)
		var dmg_base := 99999.0 - z_base.life
		var dmg_fast := 99999.0 - z_fast.life
		ck(dmg_fast > dmg_base * 1.65,
			"double_espresso speeds up stage %d (base=%.0f vs fast=%.0f)" % [stage, dmg_base, dmg_fast])

	# 2. spore_corrosion: +50% vuln for 3s, NO HP-drain DoT, expires cleanly
	var rc := _make_run(7220)
	rc.passives["spore_corrosion"] = "gold" # +50%
	var bc := MintBattle.new(rc)
	var fm := bc.add_plant("coffee_shroom", Vector2i(1, 2))
	bc.evolve_shroom(fm); bc.evolve_shroom(fm)
	var zc := bc.add_zombie(2, "buckethead", false)
	zc.x = bc.lawn.cell_rect(Vector2i(3, 2)).position.x
	bc.advance(0.05)
	ck(bc.now < zc.corrosion_until and is_equal_approx(zc.corrosion_bonus, 0.5),
		"fume hit applies gold spore_corrosion (+50%) for 3s")
	bc.plants.erase(fm.cell) # stop further attacks
	var hp_after_fume := zc.life
	for _t in 40: # 2.0s elapsed — must NOT lose HP to DoT
		zc.x = bc.lawn.cell_rect(Vector2i(5, 2)).position.x
		bc.advance(0.05)
	ck(is_equal_approx(zc.life, hp_after_fume), "spore_corrosion deals ZERO HP-drain DoT")
	var hp_pre_pea := zc.life
	bc.hit(zc, 20.0, "pea")
	var dealt := hp_pre_pea - zc.life
	ck(is_equal_approx(dealt, 30.0), "corroded zombie takes +50%% damage from other plants (20 -> 30, got %.1f)" % dealt)
	for _t in 25: # +1.25s -> total 3.25s > 3.0s
		zc.x = bc.lawn.cell_rect(Vector2i(5, 2)).position.x
		bc.advance(0.05)
	ck(bc.now >= zc.corrosion_until, "spore_corrosion expires after 3s")
	var hp_pre_pea2 := zc.life
	bc.hit(zc, 20.0, "pea")
	var dealt_after := hp_pre_pea2 - zc.life
	ck(is_equal_approx(dealt_after, 20.0), "damage returns to normal after corrosion expires (got %.1f)" % dealt_after)

	# 3. hypno_shroom: pure-gold Wisdom leaf, 1 HP, non-Boss hypnotized, friendly immunity, Boss immune, checkpoint
	ck(catalog.passives["hypno_shroom"].rarities == ["gold"], "hypno_shroom is pure gold")
	var rh := _make_run(7230)
	rh.passives["hypno_shroom"] = "gold"
	rh.add_item("ice_shroom", "gold", 1)
	var bh := MintBattle.new(rh)
	var hyp := bh.add_plant("coffee_shroom", Vector2i(4, 2))
	ck(is_equal_approx(hyp.max_health, 1.0) and is_equal_approx(hyp.health, 1.0), "hypno_shroom sets coffee_shroom HP to 1")
	var ally := bh.add_zombie(2, "buckethead", false)
	ally.x = hyp.bounds.end.x + 1.0
	var hyp_signals := [0]
	bh.zombie_hypnotized.connect(func(_z: MintZombie) -> void: hyp_signals[0] += 1)
	for _t in 50: bh.advance(0.05)
	ck(ally.hypnotized and ally.direction() == 1 and not ally.targetable() and hyp_signals[0] == 1,
		"non-Boss eating hypno coffee_shroom turns into friendly right-walking ally")
	ck(not bh.plants.has(Vector2i(4, 2)), "1-HP hypno coffee_shroom consumed on bite")
	# Friendly ally is ignored by player plants, projectiles, and active items
	var _pea := bh.add_plant("peashooter", Vector2i(0, 2))
	ally.x = bh.lawn.cell_rect(Vector2i(3, 2)).position.x
	var ally_hp := ally.life
	bh.advance(0.1)
	ck(bh.projectiles.is_empty(), "peashooter does NOT shoot hypnotized ally")
	MintItems.activate_in_battle(bh, "ice_shroom|gold", Vector2.ZERO)
	ck(ally.freeze_until <= bh.now and ally.slow_until <= bh.now and is_equal_approx(ally.life, ally_hp),
		"ice_shroom active item does NOT freeze or damage hypnotized ally")
	# Hypnotized ally fights enemy zombies!
	var foe := bh.add_zombie(2, "normal", false)
	foe.x = ally.x + 30.0
	var foe_hp0 := foe.life
	for _t in 55: bh.advance(0.05)
	ck(foe.life < foe_hp0 or not bh.zombies.has(foe), "hypnotized ally bites enemy zombie")
	# Victory ignores surviving hypnotized ally
	bh.zombies.erase(foe)
	bh.waves.finished = true
	bh.advance(0.05)
	ck(bh.done and bh.intruder == null, "battle wins even with surviving hypnotized ally on lawn")
	# Boss immunity
	var bh_boss := MintBattle.new(rh)
	var hyp_b := bh_boss.add_plant("coffee_shroom", Vector2i(4, 2))
	var boss := bh_boss.add_boss("dancer", 2, false)
	boss.x = hyp_b.bounds.end.x + 1.0
	for _t in 55: bh_boss.advance(0.05)
	ck(not boss.hypnotized, "Boss zombies are immune to hypno_shroom")
	# Checkpoint round-trip preserves hypnotized, corrosion, pumpkin_max, anti_air
	var r_cp := _make_run(7235)
	r_cp.passives["hypno_shroom"] = "gold"
	r_cp.passives["spore_corrosion"] = "purple"
	r_cp.passives["brave_shroom"] = "purple"
	var b_cp := MintBattle.new(r_cp)
	var cp_ally := b_cp.add_zombie(1, "conehead", false)
	b_cp.hypnotize_zombie(cp_ally)
	var cp_foe := b_cp.add_zombie(2, "buckethead", false)
	cp_foe.corrosion_until = b_cp.now + 3000.0
	cp_foe.corrosion_bonus = 0.3
	var cp_sh := b_cp.add_plant("coffee_shroom", Vector2i(1, 2))
	b_cp.evolve_shroom(cp_sh)
	var cp_wing := b_cp.add_boss("winged", 2, false)
	cp_wing.x = b_cp.lawn.cell_rect(Vector2i(7, 2)).position.x
	b_cp.advance(0.05)
	var packed := MintCheckpoint.pack(b_cp)
	var restored: MintBattle = MintCheckpoint.restore(catalog, packed).battle
	var found_hyp := restored.zombies.any(func(z: MintZombie) -> bool: return z.hypnotized)
	var found_cor := restored.zombies.any(func(z: MintZombie) -> bool: return restored.now < z.corrosion_until and is_equal_approx(z.corrosion_bonus, 0.3))
	var found_aa := restored.projectiles.any(func(p: MintProjectile) -> bool: return p.anti_air)
	ck(found_hyp and found_cor and found_aa, "checkpoint preserves hypnotized, corrosion, and anti_air")

	# 4. brave_shroom: no hide, keeps 50% DR, anti-air vs Winged Boss, backline auto_ripen hold
	var rb := _make_run(7240)
	rb.passives["brave_shroom"] = "purple"
	rb.passives["auto_ripen"] = "gold"
	var bb := MintBattle.new(rb)
	var sc_back := bb.add_plant("coffee_shroom", Vector2i(1, 2)) # col 1 backline
	var sc_front := bb.add_plant("coffee_shroom", Vector2i(3, 1)) # col 3 frontline
	bb.evolve_shroom(sc_back)
	bb.evolve_shroom(sc_front)
	var close_z := bb.add_zombie(2, "conehead", false)
	close_z.x = bb.lawn.cell_rect(Vector2i(2, 2)).position.x
	var wg := bb.add_boss("winged", 2, false)
	wg.x = bb.lawn.cell_rect(Vector2i(6, 2)).position.x
	var wg_hp0 := wg.life
	bb.advance(0.05)
	ck(not sc_back.shroom_scared and sc_back.art == "coffee_scaredy", "brave_shroom prevents Stage 2 from hiding")
	var hp_dr0 := sc_back.health
	sc_back.damage(100.0, bb.now, bb.run)
	ck(is_equal_approx(hp_dr0 - sc_back.health, 50.0), "brave_shroom Stage 2 retains 50% DR while standing")
	bb.zombies.erase(close_z)
	for _t in 50: bb.advance(0.05)
	ck(wg.life < wg_hp0, "brave_shroom Stage 2 spore_long hits Winged Boss (anti-air)")
	bb.zombies.clear()
	for _t in 1000: bb.advance(0.05) # +50s
	ck(sc_back.shroom_stage == 2, "brave_shroom holds backline col 0..1 Stage 2 from auto_ripen")
	ck(sc_front.shroom_stage == 3, "frontline col 2+ still auto_ripens to Stage 3")
	bb.sun = 200; bb.no_cooldown = true
	ck(bb.plant_seed("coffee_shroom", Vector2i(1, 2)) and sc_back.shroom_stage == 3,
		"manual stacking still upgrades backline Stage 2 -> Stage 3")

	# 5. mycelium_network: +4%/stage up to +100% cap
	var rm := _make_run(7250)
	rm.passives["mycelium_network"] = "gold" # +4% per total stage
	rm.passives["gloom_shroom"] = "gold"
	var bm := MintBattle.new(rm)
	var shooter := bm.add_plant("coffee_shroom", Vector2i(1, 2))
	bm.evolve_shroom(shooter); bm.evolve_shroom(shooter) # stage 3 (3)
	var extra1 := bm.add_plant("coffee_shroom", Vector2i(0, 0))
	bm.evolve_shroom(extra1); bm.evolve_shroom(extra1) # stage 3 (6)
	var extra2 := bm.add_plant("coffee_shroom", Vector2i(0, 1))
	bm.evolve_shroom(extra2); bm.evolve_shroom(extra2); bm.evolve_shroom(extra2) # stage 4 (10 -> +40%)
	var zm := bm.add_zombie(2, "football", false)
	zm.x = bm.lawn.cell_rect(Vector2i(3, 2)).position.x
	var hp_m0 := zm.life
	bm.advance(0.05)
	var dmg_10 := hp_m0 - zm.life # Stage 3 base 26 * 1.40 = 36.4
	ck(is_equal_approx(dmg_10, 26.0 * 1.4), "mycelium_network 10 stages grants +40%% dmg (expected 36.4, got %.2f)" % dmg_10)
	# Add enough stages to exceed 25 stages (+100% cap)
	for row in 5:
		for col in [5, 6]:
			var ex := bm.add_plant("coffee_shroom", Vector2i(col, row))
			bm.evolve_shroom(ex); bm.evolve_shroom(ex) # +30 stages -> total 40 -> capped at +100%
	var zm2 := bm.add_zombie(2, "football", false)
	zm2.x = bm.lawn.cell_rect(Vector2i(3, 2)).position.x
	var hp_m1 := zm2.life
	bm.advance(1.5) # wait for next Stage 3 fume shot (1.35s)
	var dmg_cap := hp_m1 - zm2.life # Stage 3 base 26 * 2.0 = 52.0
	ck(is_equal_approx(dmg_cap, 52.0), "mycelium_network caps at +100%% (expected 52.0, got %.2f)" % dmg_cap)
