extends SceneTree
const Rules := preload("res://scripts/battle/elite_rules.gd")
const Levels := preload("res://scripts/campaign/elite_levels.gd")
var faults := 0

func _initialize() -> void:
	call_deferred("_test")

func check(valid: bool, description: String) -> void:
	if valid: return
	faults += 1
	printerr("FAIL migration: ", description)

func scene(level: int, modifier: String, seed_value := 37) -> MintBattle:
	var run := MintRun.new(MintCatalog.from_baseline(), seed_value)
	run.level = level
	var battle := MintBattle.new(run, modifier)
	battle.waves.next_regular_ms = 90000.0
	battle.next_sky = 90000.0
	return battle

func _test() -> void:
	var fixtures := {}
	for seed_value in 150:
		var run := MintRun.new(MintCatalog.from_baseline(), seed_value)
		var old_rng := run.rng.state
		var chosen: Array[String] = []
		for level in Levels.LEVELS:
			var id := run.elite_for_level(level)
			check(id not in chosen, "modifier appears once")
			chosen.append(id)
			if id == Rules.MIGRATION: fixtures[level] = seed_value
		check(run.rng.state == old_rng, "drawing elites never advances battle rng")
		var legacy := run.to_dict()
		legacy.erase("migration_in_pool")
		run.load_dict(legacy)
		check(Levels.order(seed_value,true,false).size() == 4 and not run.migration_in_pool, "legacy pool unchanged")
	check(fixtures.size() == 3, "migration appears in all elite slots")
	check(scene(7, Rules.MIGRATION).elite_id.is_empty(), "not allowed outside elite levels")
	for level in Levels.LEVELS:
		var battle := scene(level, Rules.MIGRATION)
		var actor := battle.add_zombie(0, "normal", false)
		actor.x = 670.0
		var expected: Array = {5: [0.5], 15: [0.75, 0.5], 25: [0.75, 0.5, 0.25]}[level]
		check(Rules.MIGRATION_THRESHOLDS[level] == expected, "exact remaining-life cutoffs L%d" % level)
		var original_x := actor.x
		battle.hit(actor, actor.max_life * (1.0 - float(expected[0])) - 1.0, "pea")
		battle.advance(1.0 / 60.0)
		check(actor.row == 0 and actor.migration_to_row == -1, "no shift before threshold")
		battle.hit(actor, 1.0, "pea")
		battle.advance(1.0 / 60.0)
		check(actor.migration_to_row == 1 and actor.migration_from_row == 0, "edge lane goes inward")
		check(actor.ground_lane() > 0.0 and actor.ground_lane() < 0.1 and actor.x < original_x, "continuous diagonal start")
		for i in 25: battle.advance(1.0 / 60.0)
		var lane := actor.ground_lane()
		var x := actor.x
		actor.freeze_until = battle.now + 700.0
		actor.butter_until = actor.freeze_until
		for i in 35: battle.advance(1.0 / 60.0)
		check(actor.ground_lane() == lane and actor.x == x, "butter immobilizes both axes")
		var restored: Dictionary = MintCheckpoint.restore(battle.run.catalog, MintCheckpoint.pack(battle))
		var resume: MintBattle = restored.battle
		var restored_actor: MintZombie = resume.zombies[0]
		check(restored_actor.ground_lane() == lane and restored_actor.migration_to_row == 1, "mid-migration checkpoint")
		for i in 100:
			battle.advance(1.0 / 60.0)
			resume.advance(1.0 / 60.0)
		check(actor.row == 1 and actor.migration_to_row == -1, "arrives at neighbor")
		check(restored_actor.row == actor.row and absf(restored_actor.x - actor.x) < 0.005 and restored_actor.migration_threshold_cursor == 1, "continued physics equal to checkpoint")
		for i in 120: battle.advance(1.0 / 60.0)
		check(actor.row == 1 and actor.migration_to_row == -1, "one crossing does not re-trigger")
		for index in range(1, expected.size()):
			var before := actor.row
			var damage := actor.life - actor.max_life * float(expected[index])
			battle.hit(actor, damage - 1.0, "pea")
			battle.advance(1.0 / 60.0)
			check(actor.row == before and actor.migration_to_row == -1 and actor.migration_threshold_cursor == index, "no early shift L%d index%d" % [level,index])
			battle.hit(actor, 1.0, "pea")
			battle.advance(1.0 / 60.0)
			check(actor.migration_from_row == before and actor.migration_threshold_cursor == index + 1, "subsequent exact health threshold L%d index%d" % [level,index])
			for i in 100: battle.advance(1.0 / 60.0)
			check(absi(actor.row - before) == 1 and actor.migration_to_row == -1, "arrive at next threshold neighbor")
		var final_row := actor.row
		battle.hit(actor, actor.life - 1.0, "pea")
		for i in 120: battle.advance(1.0 / 60.0)
		check(actor.row == final_row and actor.migration_to_row == -1 and actor.migration_threshold_cursor == expected.size(), "no extra migration after final threshold L%d" % level)
		var lethals := scene(level, Rules.MIGRATION)
		var doomed := lethals.add_zombie(2, "normal", false)
		lethals.hit(doomed, doomed.max_life, "pea")
		lethals.advance(1.0 / 60.0)
		check(doomed.migration_to_row == -1, "lethal does not migrate")
	var merged := scene(25, Rules.MIGRATION)
	var large_hit := merged.add_zombie(0, "normal", false)
	large_hit.x = 670.0
	merged.hit(large_hit, large_hit.max_life * 0.8, "pea")
	merged.advance(1.0 / 60.0)
	check(large_hit.migration_threshold_cursor == 3 and large_hit.migration_from_row == 0, "one large hit consumes all crossed thresholds")
	for i in 180: merged.advance(1.0 / 60.0)
	check(large_hit.row == 1 and large_hit.migration_to_row == -1 and not large_hit.migration_pending, "large hit still yields one migration")
	var normal := scene(5, "")
	var untouched := normal.add_zombie(2, "normal", false)
	normal.hit(untouched, untouched.max_life * 0.75, "pea")
	for i in 100: normal.advance(1.0 / 60.0)
	check(untouched.row == 2 and untouched.migration_to_row == -1, "non-migration rounds unchanged")
	var guarded := scene(5, Rules.MIGRATION)
	var a := guarded.add_zombie(0, "normal", false)
	var nut := guarded.add_plant("wallnut", Vector2i(4,1))
	a.x = nut.bounds.end.x + 5.0
	guarded.hit(a, a.max_life * 0.5, "pea")
	for i in 140: guarded.advance(1.0 / 60.0)
	check(a.row == 1 and a.x >= nut.bounds.end.x - 1.0 and a.attacking, "adjacent nut stops incoming migration")
	var vault := scene(15, Rules.MIGRATION)
	var athlete := vault.add_zombie(0, "pole_vault", false)
	athlete.x = vault.lawn.cell_rect(Vector2i(5,0)).position.x
	athlete.action_at = vault.now
	athlete.jump_origin = athlete.x
	athlete.jump_target = athlete.x-100.0
	vault.hit(athlete, athlete.max_life * 0.38, "pea")
	vault.advance(1.0/60.0)
	check(athlete.action_at >= 0 and athlete.migration_to_row < 0, "no interruption of vault")
	for i in 200: vault.advance(1.0/60.0)
	check(athlete.row == 1 and athlete.upgraded, "deferred migration after landing")
	if faults == 0: print("PASS: migration all milestones, pool, threshold, edge, freeze, checkpoint, lethal, blocker and pole vault")
	quit(1 if faults else 0)