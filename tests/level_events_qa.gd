extends SceneTree
## Verifies level events roll at most ONE event per eligible stage, zero on
## non-event stages, and never double-roll or stack on save/resume roundtrips.

func _initialize() -> void:
	call_deferred("_run")

func _must(cond: bool, msg: String) -> bool:
	if not cond:
		printerr("FAIL: ", msg)
		quit(1)
	return cond

func _run() -> void:
	var catalog := MintCatalog.from_baseline()
	# 1. Verify active vs non-active levels.
	for lvl in range(1, 31):
		var run := MintRun.new(catalog, 100 + lvl)
		run.level = lvl
		var b := MintBattle.new(run, run.elite_for_level())
		var expected := MintLevelEvents.is_event_level(lvl)
		if expected:
			if not _must(b.events != null and not b.events.event_id.is_empty(), "event missing on level %d" % lvl): return
		else:
			if not _must(b.events != null and b.events.event_id.is_empty(), "unexpected event on level %d: %s" % [lvl, b.events.event_id]): return

	# 2. Verify save/resume roundtrip NEVER rolls a second event or stacks wild_plants/tombstones/free_seeds/early_zombie.
	var test_events := ["wild_plants", "tombstones", "early_zombie", "free_seeds", "sun_rain", "bonus_pea", "bonus_corn", "imp_toss"]
	for ev in test_events:
		var run := MintRun.new(catalog, 4242)
		run.level = 3
		run.plant_loadout = catalog.tuning.DEFAULT_PLANT_LOADOUT.duplicate()
		var b := MintBattle.new(run, "", true)
		b.events = MintLevelEvents.new(b, ev, false)
		if ev == "bonus_pea":
			b.sun = 500
			b.plant_seed("peashooter", Vector2i(1, 1))
		elif ev == "bonus_corn":
			b.sun = 500
			b.plant_seed("corn_thrower", Vector2i(1, 2))

		var plants_before := b.plants.size()
		var tombs_before := b.tombstones.duplicate()
		var free_before := b.free_seed_ids.duplicate()
		var next_z_before := b.waves.next_regular_ms
		var rain_before := b.events.sun_rain_left
		var sched_before := b.events.schedule.size()
		var bonus_before: Array = []
		if ev == "bonus_pea": bonus_before = b.plants[Vector2i(1, 1)].bonus_passives.duplicate()
		elif ev == "bonus_corn": bonus_before = b.plants[Vector2i(1, 2)].bonus_passives.duplicate()

		# Roundtrip through JSON twice to simulate multiple save & resume cycles.
		var packed := MintCheckpoint.pack(b)
		var json_text := JSON.stringify(packed)
		var restored1 := MintCheckpoint.restore(catalog, JSON.parse_string(json_text))
		var b1: MintBattle = restored1.battle
		var packed2 := MintCheckpoint.pack(b1)
		var restored2 := MintCheckpoint.restore(catalog, JSON.parse_string(JSON.stringify(packed2)))
		var b2: MintBattle = restored2.battle

		if not _must(b2.events.event_id == ev, "event_id mutated across reload: %s -> %s" % [ev, b2.events.event_id]): return
		if not _must(b2.plants.size() == plants_before, "plants stacked on reload for %s: %d -> %d" % [ev, plants_before, b2.plants.size()]): return
		if not _must(b2.tombstones == tombs_before, "tombstones mismatched on reload for %s" % ev): return
		if not _must(b2.free_seed_ids == free_before, "free_seed_ids mismatched on reload for %s" % ev): return
		if not _must(b2.waves.next_regular_ms == next_z_before, "early_zombie timing changed for %s" % ev): return
		if not _must(b2.events.sun_rain_left == rain_before, "sun_rain_left changed for %s" % ev): return
		if not _must(b2.events.schedule.size() == sched_before, "schedule count changed for %s" % ev): return
		if ev == "bonus_pea":
			if not _must(b2.plants[Vector2i(1, 1)].bonus_passives == bonus_before and not bonus_before.is_empty(), "bonus_pea passive lost on reload"): return
		elif ev == "bonus_corn":
			if not _must(b2.plants[Vector2i(1, 2)].bonus_passives == bonus_before and bonus_before == ["popcorn_corn"], "bonus_corn passive lost on reload"): return

	print("LEVEL_EVENTS_QA_PASS: single event per stage + lossless multi-reload checkpoint verified.")
	quit(0)
