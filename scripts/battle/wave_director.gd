extends RefCounted
class_name MintWaves
## Emits planned spawns. Actors and collision belong to the battle, not the schedule.

const EliteRules := preload("res://scripts/battle/elite_rules.gd")

signal zombie_queued(row: int, kind: String)
signal boss_queued(kind: String)
signal wave_started(number: int)
signal wave_warning(number: int)

var _battle_ref: WeakRef
var run: MintRun
var tuning: Dictionary
var level: int
var boss_kind: String
var random: RandomNumberGenerator
var elapsed_ms := 0.0
var duration_ms := 0
var finished := false
var next_regular_ms := 0
var interval_ms := 0
var spawned_count := 0
var early_rows: Array[int] = []
var active_wave := 0
var started_waves: Array[int] = []
var completed_waves: Array[int] = []
var warned_waves: Array[int] = []
var burst_spawned := 0
var burst_row := 0
var next_wave_ms := 0
var wave_cones := 0
var wave_buckets := 0
var miner_extra_count := 0
var endless := false
var endless_boss_queue: Array[String] = []
var next_endless_boss_ms := 30000.0
var endless_boss_interval_ms := 35000.0
var next_endless_spawn_ms := 2600.0
var next_endless_miner_ms := -1.0

func _init(campaign: MintRun, battle: Object = null, endless_mode: bool = false) -> void:
	_battle_ref = weakref(battle) if battle != null else null
	run = campaign
	tuning = run.catalog.tuning
	level = run.level
	endless = endless_mode
	boss_kind = "" if endless else run.boss_for_level()
	random = run.rng
	duration_ms = 600000 if endless else (1000 * int(tuning.GAME_DURATION if boss_kind == "" else tuning.BOSS_LEVEL_DURATION))
	next_regular_ms = tuning.FIRST_ZOMBIE_DELAY
	interval_ms = tuning.ZOMBIE_INITIAL_SPAWN_INTERVAL
	if endless:
		endless_boss_queue.assign(tuning.BOSS_TYPES)
		for index in range(endless_boss_queue.size() - 1, 0, -1):
			var other := random.randi_range(0, index)
			var tmp := endless_boss_queue[index]
			endless_boss_queue[index] = endless_boss_queue[other]
			endless_boss_queue[other] = tmp
	for row in tuning.GRID_ROWS:
		early_rows.append(row)
	for index in range(early_rows.size() - 1, 0, -1):
		var other := random.randi_range(0, index)
		var value := early_rows[index]
		early_rows[index] = early_rows[other]
		early_rows[other] = value

func random_pool() -> Array:
	var options := []
	for id: String in run.catalog.enemies:
		var entry: Array = run.catalog.enemies[id].pool
		if level >= entry[0] and level <= entry[1]:
			for copy in entry[2]: options.append(id)
	return options

func _spawn_rate_multiplier() -> float:
	var battle = _battle()
	if battle != null and battle.has_modifier(EliteRules.VAULT_PARTY):
		return EliteRules.VAULT_PARTY_SPAWN_RATE
	return 1.0

func wave_settings(number: int) -> Dictionary:
	var rate := _spawn_rate_multiplier()
	if boss_kind == "":
		var progress := (level - 1.0) / (int(tuning.CAMPAIGN_LEVELS) - 1.0)
		var base_burst := roundi(lerpf(tuning.NORMAL_FINAL_WAVE_BASE_COUNT, tuning.NORMAL_FINAL_WAVE_MAX_COUNT, progress))
		var base_interval := roundi(lerpf(tuning.NORMAL_FINAL_WAVE_BASE_INTERVAL, tuning.NORMAL_FINAL_WAVE_MIN_INTERVAL, progress))
		return {
			"start_seconds": tuning.NORMAL_FINAL_WAVE_TIME,
			"burst_count": maxi(1, roundi(float(base_burst) * rate)),
			"burst_duration": tuning.NORMAL_FINAL_WAVE_BURST_DURATION,
			"spawn_interval": maxi(350, roundi(float(base_interval) / rate)),
			"conehead_count": floori(level / 4.0), "buckethead_count": floori(level / 10.0)
		}
	if number == 1:
		return {
			"start_seconds": tuning.FIRST_WAVE_START_TIME,
			"burst_count": tuning.FIRST_WAVE_BURST_COUNT,
			"burst_duration": tuning.FIRST_WAVE_BURST_DURATION,
			"spawn_interval": tuning.FIRST_WAVE_SPAWN_INTERVAL,
			"conehead_count": 0, "buckethead_count": 0
		}
	return {
		"start_seconds": tuning.SECOND_WAVE_START_TIME,
		"burst_count": tuning.SECOND_WAVE_BURST_COUNT,
		"burst_duration": tuning.SECOND_WAVE_BURST_DURATION,
		"spawn_interval": tuning.SECOND_WAVE_SPAWN_INTERVAL,
		"conehead_count": tuning.SECOND_WAVE_CONEHEAD_COUNT,
		"buckethead_count": tuning.SECOND_WAVE_BUCKETHEAD_COUNT
	}

func record_spawn(amount: int = 1) -> void:
	spawned_count += amount

func _sample(options: Array) -> String:
	return options[random.randi_range(0, options.size() - 1)]

func _battle():
	return _battle_ref.get_ref() if _battle_ref != null else null

func _schedule(row: int, kind: String) -> void:
	record_spawn()
	var battle = _battle()
	var miner_active: bool = boss_kind == "miner" or (battle != null and battle.has_boss_buff("miner"))
	if miner_active and kind in ["normal", "conehead", "buckethead"]:
		# In Endless, keep half of bucketheads eligible for dog_pack so dogs and workers coexist.
		if not endless or kind != "buckethead" or random.randf() < 0.5:
			kind = "worker_" + kind
	if battle != null: battle._scheduled_zombie(row, kind)
	zombie_queued.emit(row, kind)

func _miner_extras(previous: float, capped: float) -> void:
	if boss_kind != "miner": return
	var begins := 10000
	var every := int(tuning.MINER_HELPER_INTERVALS[str(level)])
	if capped < begins: return
	var slot := maxi(0, floori((previous - begins) / every) + 1)
	if begins + slot * every > capped: return
	var pool := random_pool().filter(func(id: String) -> bool: return id in ["normal", "conehead", "buckethead"])
	while begins + slot * every <= capped:
		record_spawn()
		miner_extra_count += 1
		var kind := "worker_" + _sample(pool)
		var battle = _battle()
		if battle != null: battle._scheduled_zombie(-1, kind)
		zombie_queued.emit(-1, kind)
		slot += 1

func _regular(now: float) -> void:
	var rate := _spawn_rate_multiplier()
	while now >= next_regular_ms:
		var normal_count := spawned_count - miner_extra_count
		var row: int = early_rows[normal_count] if normal_count < tuning.EARLY_BALANCED_ZOMBIE_COUNT else -1
		_schedule(row, _sample(random_pool()))
		if spawned_count - miner_extra_count >= tuning.ZOMBIE_ACCELERATION_START_COUNT:
			interval_ms = maxi(tuning.ZOMBIE_MIN_SPAWN_INTERVAL, interval_ms - tuning.ZOMBIE_INTERVAL_DECREASE)
		next_regular_ms += maxi(250, roundi(float(interval_ms) / rate))

func _attack(number: int, now: float) -> void:
	var config := wave_settings(number)
	var start_ms: int = config.start_seconds * 1000
	if number not in started_waves:
		started_waves.append(number)
		active_wave = number
		var battle = _battle()
		if battle != null: battle._on_wave_start(number)
		wave_started.emit(number)
		burst_row = random.randi_range(0, tuning.GRID_ROWS - 1)
		burst_spawned = 0
		wave_cones = 0
		wave_buckets = 0
		next_wave_ms = start_ms + config.burst_duration + config.spawn_interval
		if number == 2:
			record_spawn(5 if boss_kind == "dancer" else 1)
			var boss_battle = _battle()
			if boss_battle != null: boss_battle._scheduled_boss(boss_kind)
			boss_queued.emit(boss_kind)
	var expected := mini(config.burst_count,
		floori((now - start_ms) / (float(config.burst_duration) / float(config.burst_count))) + 1)
	var cone_slots := []
	var bucket_slots := []
	for i in config.buckethead_count:
		bucket_slots.append(floori((i + 0.5) * config.burst_count / float(config.buckethead_count)))
	for i in config.conehead_count:
		var slot := floori(i * config.burst_count / float(config.conehead_count))
		while (slot in bucket_slots or slot in cone_slots) and slot < int(config.burst_count) - 1:
			slot += 1
		while (slot in bucket_slots or slot in cone_slots) and slot > 0:
			slot -= 1
		cone_slots.append(slot)
	while burst_spawned < expected:
		var kind := "normal"
		if burst_spawned in bucket_slots:
			kind = "buckethead"
			wave_buckets += 1
		elif burst_spawned in cone_slots:
			kind = "conehead"
			wave_cones += 1
		if kind == "normal" and level >= 11:
			kind = _sample(random_pool())
		elif kind == "conehead" and level >= 21:
			kind = "buckethead"
		_schedule((burst_row + burst_spawned) % int(tuning.GRID_ROWS), kind)
		burst_spawned += 1
	if burst_spawned >= int(config.burst_count):
		while now >= next_wave_ms:
			_schedule(-1, _sample(random_pool()))
			next_wave_ms += config.spawn_interval

func advance(now: float) -> void:
	var previous := elapsed_ms
	elapsed_ms = now
	if endless:
		_advance_endless(now)
		return
	if finished:
		return
	var starts: Array = [tuning.NORMAL_FINAL_WAVE_TIME] if boss_kind == "" else [tuning.FIRST_WAVE_START_TIME, tuning.SECOND_WAVE_START_TIME]
	for index in starts.size():
		var start: int = starts[index]
		if now >= (start - tuning.WAVE_WARNING_ADVANCE) * 1000 and now < start * 1000 and index + 1 not in warned_waves:
			warned_waves.append(index + 1)
			var battle = _battle()
			if battle != null: battle._on_wave_warning(index + 1)
			wave_warning.emit(index + 1)
	var capped := minf(now, duration_ms - 1)
	var first_ms: int = starts[0] * 1000
	if capped < first_ms:
		_regular(capped)
	elif boss_kind == "":
		if 1 not in started_waves:
			_regular(first_ms - 1)
		_attack(1, capped)
	else:
		var first_end: int = tuning.FIRST_WAVE_END_TIME * 1000
		var second_ms: int = starts[1] * 1000
		if 1 not in started_waves:
			_regular(first_ms - 1)
		if capped < first_end:
			_attack(1, capped)
		else:
			if 1 not in completed_waves:
				_attack(1, first_end - 1)
				completed_waves.append(1)
				active_wave = 0
				next_regular_ms = maxi(next_regular_ms, first_end + interval_ms)
			_regular(minf(capped, second_ms - 1))
			if capped >= second_ms:
				_attack(2, capped)
	_miner_extras(previous, capped)
	finished = now >= duration_ms

func _advance_endless(now: float) -> void:
	var battle = _battle()
	if battle == null: return
	if now >= 600000.0:
		run.achievement_stats["endless_achieved"] = true
	var mins := now / 60000.0
	var boss_types: Array = tuning.BOSS_TYPES
	# Phase 1 (0:30–2:50): Introduce each of the 5 Bosses once to bring all Boss buffs online.
	while not endless_boss_queue.is_empty() and now >= next_endless_boss_ms:
		var chosen_boss: String = endless_boss_queue.pop_front()
		boss_queued.emit(battle.add_boss(chosen_boss).id)
		next_endless_boss_ms += endless_boss_interval_ms
	# Single-track pacing: once all 5 debuts finish (~3m+), blend smoothly into Bosses
	# without running a second overlapping Boss timer.
	var boss_ratio := 0.0 if not endless_boss_queue.is_empty() else clampf((mins - 3.0) / 6.0, 0.0, 1.0)
	var pool := ["conehead", "buckethead", "buckethead", "football", "football", "imp", "pole_vault", "exploder", "newspaper"]
	while now >= next_endless_spawn_ms:
		if boss_ratio >= 1.0 or (boss_ratio > 0.0 and random.randf() < boss_ratio):
			var bkind := String(boss_types[random.randi_range(0, boss_types.size() - 1)])
			# add_boss records the actual group after enforcing the writer cap.
			boss_queued.emit(battle.add_boss(bkind).id)
			# Dedicated Boss cadence: ~6.2s at 3m -> ~3.3s at 12m -> floor 2.4s (15–20 Bosses/min max).
			var boss_gap := lerpf(6200.0, 3250.0, clampf((mins - 3.0) / 9.0, 0.0, 1.0))
			if mins > 12.0:
				boss_gap = maxf(2400.0, boss_gap - (mins - 12.0) * 140.0)
			next_endless_spawn_ms += boss_gap
		else:
			_schedule(-1, _sample(pool))
			var mob_gap := lerpf(2550.0, 1150.0, clampf(mins / 8.5, 0.0, 1.0))
			next_endless_spawn_ms += mob_gap
	if battle.has_boss_buff("miner"):
		if next_endless_miner_ms < 0.0:
			next_endless_miner_ms = now + 13000.0
		var miner_gap := 18000.0 if mins >= 9.0 else 14500.0
		while now >= next_endless_miner_ms:
			record_spawn()
			miner_extra_count += 1
			var mkind := "worker_buckethead" if random.randf() < 0.65 else "worker_conehead"
			battle._scheduled_zombie(-1, mkind)
			zombie_queued.emit(-1, mkind)
			next_endless_miner_ms += miner_gap

func remaining_seconds() -> int:
	if endless: return maxi(0, floori(elapsed_ms / 1000.0))
	return maxi(0, ceili((duration_ms - elapsed_ms) / 1000.0))

func final_wave_started() -> bool:
	if endless: return false
	return (1 if boss_kind == "" else 2) in started_waves

