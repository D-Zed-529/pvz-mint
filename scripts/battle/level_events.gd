extends RefCounted
class_name MintLevelEvents
## Silent random battle events for normal campaign stages (2-4, 6-9, 12-14, 16-19, 22-24, 26-29).
## No popup or banner is emitted; players discover the quirk through gameplay itself.

const ACTIVE_LEVELS := [
	2, 3, 4,
	6, 7, 8, 9,
	12, 13, 14,
	16, 17, 18, 19,
	22, 23, 24,
	26, 27, 28, 29
]
const INSTANT_PLANTS := ["cherry_bomb", "jalapeno"]
const PEA_BUFFS := ["double_pea", "gatling_pea", "threepeater", "split_pea", "ice_pea", "fire_pea"]
const GOLD_SUNFLOWER_CHANCE := 0.02
const GOLD_SUNFLOWER_VALUE := 25
const GOLD_SUNFLOWER_START_MS := 15000.0

var _world_ref: WeakRef
var world:
	get:
		return _world_ref.get_ref() if _world_ref != null else null
	set(value):
		_world_ref = weakref(value) if value != null else null
var event_id := ""
var next_sun_rain_ms := -1.0
var sun_rain_left := 0
var schedule: Array[Dictionary] = []
var pea_bonus_used := false
var corn_bonus_used := false

static func is_event_level(level: int) -> bool:
	return level in ACTIVE_LEVELS

static func next_boss_kind(run: MintRun) -> String:
	var boss_levels: Array = run.catalog.tuning.BOSS_LEVELS
	for target_lvl: int in boss_levels:
		if target_lvl > run.level:
			return run.boss_for_level(target_lvl)
	return ""

func _init(battle, forced_id: String = "", skip_setup: bool = false) -> void:
	world = battle
	if skip_setup or battle == null:
		return
	if not forced_id.is_empty():
		event_id = forced_id
	elif is_event_level(battle.run.level):
		var pool := eligible_events(battle.run)
		if not pool.is_empty():
			event_id = pool[battle.run.rng.randi_range(0, pool.size() - 1)]
	if not event_id.is_empty():
		_setup_start()

func to_dict() -> Dictionary:
	return {
		"event_id": event_id,
		"next_sun_rain_ms": next_sun_rain_ms,
		"sun_rain_left": sun_rain_left,
		"schedule": schedule.duplicate(true),
		"pea_bonus_used": pea_bonus_used,
		"corn_bonus_used": corn_bonus_used,
	}

func load_dict(data: Dictionary) -> void:
	event_id = str(data.get("event_id", ""))
	next_sun_rain_ms = float(data.get("next_sun_rain_ms", -1.0))
	sun_rain_left = int(data.get("sun_rain_left", 0))
	schedule.clear()
	for entry: Variant in data.get("schedule", []):
		if entry is Dictionary:
			schedule.append({"at": float(entry.get("at", 0.0)), "kind": str(entry.get("kind", ""))})
	pea_bonus_used = bool(data.get("pea_bonus_used", false))
	corn_bonus_used = bool(data.get("corn_bonus_used", false))

func eligible_events(run: MintRun) -> Array[String]:
	var pool: Array[String] = [
		"sun_rain",
		"wild_plants",
		"early_zombie",
		"gold_sunflower",
		"tombstones",
		"free_seeds"
	]
	match next_boss_kind(run):
		"gargantuar": pool.append("imp_toss")
		"miner": pool.append("worker_helpers")
		"winged": pool.append("airdrop_bonus")
		"dancer": pool.append("backup_dancers")
		"writer": pool.append("newspaper_rush")
	if "peashooter" in run.plant_loadout and not _available_pea_buffs(run).is_empty():
		pool.append("bonus_pea")
	if "corn_thrower" in run.plant_loadout and not run.has_passive("popcorn_corn"):
		pool.append("bonus_corn")
	return pool

func _available_pea_buffs(run: MintRun) -> Array[String]:
	var options: Array[String] = []
	for buff: String in PEA_BUFFS:
		if run.has_passive(buff): continue
		if buff == "double_pea" and run.has_passive("gatling_pea"): continue
		if (buff == "ice_pea" or buff == "fire_pea") and run.has_passive("ice_fire"): continue
		options.append(buff)
	return options

func _scaled_count(low: int, high: int) -> int:
	var battle = world
	if battle == null: return low
	var progress := clampf((float(battle.run.level) - 2.0) / 27.0, 0.0, 1.0)
	var base := roundi(lerpf(float(low), float(high), progress))
	var jitter: int = battle.run.rng.randi_range(-1, 1)
	return clampi(base + jitter, low, high)

func _build_non_consecutive_schedule(count: int, start_ms: float, end_ms: float, min_gap_ms: float, kind: String) -> void:
	schedule.clear()
	var battle = world
	if count <= 0 or battle == null: return
	var span := maxf(min_gap_ms * count, end_ms - start_ms)
	var step := span / float(count)
	var last_ms := start_ms - min_gap_ms
	for i in count:
		var slot_start := maxf(last_ms + min_gap_ms, start_ms + step * float(i))
		var slot_end := maxf(slot_start + 500.0, start_ms + step * float(i + 1) - 1000.0)
		var at_ms: float = battle.run.rng.randf_range(slot_start, slot_end)
		last_ms = at_ms
		schedule.append({"at": at_ms, "kind": kind})

func _setup_start() -> void:
	var battle = world
	if battle == null: return
	var rng: RandomNumberGenerator = battle.run.rng
	var lawn: MintLawn = battle.lawn
	var t: Dictionary = battle.t
	match event_id:
		"sun_rain":
			sun_rain_left = rng.randi_range(5, 8)
			next_sun_rain_ms = 200.0
		"wild_plants":
			var count := rng.randi_range(1, 3)
			var candidates: Array[String] = []
			for id: String in battle.run.catalog.plants:
				if id not in INSTANT_PLANTS:
					candidates.append(id)
			var open_cells: Array[Vector2i] = []
			for col in range(0, mini(5, lawn.shape.x)):
				for row in lawn.shape.y:
					var cell := Vector2i(col, row)
					if not battle.plants.has(cell): open_cells.append(cell)
			for i in mini(count, open_cells.size()):
				var cell: Vector2i = open_cells.pop_at(rng.randi_range(0, open_cells.size() - 1))
				var pid: String = candidates[rng.randi_range(0, candidates.size() - 1)]
				var p: MintPlant = battle.add_plant(pid, cell)
				p.paid_sun = 0
		"early_zombie":
			battle.waves.next_regular_ms = mini(battle.waves.next_regular_ms, maxi(1200, int(float(t.FIRST_ZOMBIE_DELAY) * 0.25)))
		"imp_toss":
			_build_non_consecutive_schedule(_scaled_count(3, 8), 10000.0, 96000.0, 5500.0, "imp_toss")
		"worker_helpers":
			_build_non_consecutive_schedule(_scaled_count(2, 5), 2000.0, 92000.0, 8000.0, "worker_helpers")
		"airdrop_bonus":
			_build_non_consecutive_schedule(_scaled_count(2, 5), 12000.0, 95000.0, 8000.0, "airdrop_bonus")
		"backup_dancers":
			_build_non_consecutive_schedule(_scaled_count(1, 3), 18000.0, 96000.0, 20000.0, "backup_dancers")
		"newspaper_rush":
			_build_non_consecutive_schedule(_scaled_count(3, 8), 10000.0, 96000.0, 6000.0, "newspaper_rush")
		"tombstones":
			var count := _scaled_count(2, 4)
			var cells: Array[Vector2i] = []
			for col in range(maxi(4, lawn.shape.x - 4), lawn.shape.x):
				for row in lawn.shape.y:
					var cell := Vector2i(col, row)
					if not battle.plants.has(cell): cells.append(cell)
			for i in mini(count, cells.size()):
				var picked: Vector2i = cells.pop_at(rng.randi_range(0, cells.size() - 1))
				battle.tombstones.append(picked)
		"free_seeds":
			var count := mini(rng.randi_range(1, 2), battle.run.plant_loadout.size())
			var pool: Array = battle.run.plant_loadout.duplicate()
			for i in count:
				var chosen: String = pool.pop_at(rng.randi_range(0, pool.size() - 1))
				battle.free_seed_ids.append(chosen)

func advance(now: float) -> void:
	var battle = world
	if battle == null: return
	if event_id == "sun_rain" and sun_rain_left > 0 and now >= next_sun_rain_ms:
		var t: Dictionary = battle.t
		var x: float = battle.run.rng.randi_range(t.GRID_X + t.SUN_RADIUS + 10, t.GRID_RIGHT - t.SUN_RADIUS - 10)
		var target_y: float = battle.run.rng.randi_range(t.GRID_Y + t.SUN_RADIUS + 20, t.GRID_BOTTOM - t.SUN_RADIUS - 20)
		battle.spawn_sun(Vector2(x, t.GRID_Y - t.SUN_RADIUS), target_y)
		sun_rain_left -= 1
		next_sun_rain_ms = now + (2800.0 / 7.0)
	if schedule.is_empty(): return
	while not schedule.is_empty() and now >= float(schedule[0].at):
		var entry: Dictionary = schedule.pop_front()
		_fire_spawn(str(entry.kind))

func _fire_spawn(kind: String) -> void:
	var battle = world
	if battle == null: return
	var rng: RandomNumberGenerator = battle.run.rng
	var lawn: MintLawn = battle.lawn
	var t: Dictionary = battle.t
	match kind:
		"imp_toss":
			var row := rng.randi_range(0, lawn.shape.y - 1)
			var imp: MintZombie = battle.add_zombie(row, "imp", false)
			imp.x = lawn.origin.x + rng.randf_range(5.2, 7.0) * lawn.tile_size.x
			# Reuse the giant's throw presentation from the far right edge
			battle.event_imp_thrown(imp, Vector2(float(t.WINDOW_WIDTH) - 18.0, lawn.cell_rect(Vector2i(0, row)).get_center().y))
		"worker_helpers":
			var choices := ["worker_normal", "worker_conehead", "worker_buckethead"]
			var level: int = battle.run.level
			if level < 5: choices = ["worker_normal", "worker_conehead"]
			elif level >= 20: choices = ["worker_conehead", "worker_buckethead"]
			battle.add_zombie(-1, choices[rng.randi_range(0, choices.size() - 1)], false)
		"airdrop_bonus":
			var pool := ["normal", "conehead", "buckethead", "football", "imp", "exploder", "pole_vault", "newspaper"]
			if battle.run.level >= 11: pool.erase("normal")
			else: pool.erase("newspaper")
			if battle.run.level >= 21: pool.erase("conehead")
			var z: MintZombie = battle.add_zombie(-1, pool[rng.randi_range(0, pool.size() - 1)], false)
			z.x = lawn.origin.x + rng.randi_range(2, lawn.shape.x - 1) * lawn.tile_size.x
			z.airdrop_until = battle.now + float(t.WINGED_AIRDROP_FALL_TIME)
		"backup_dancers":
			# Spawn a classic 4-dancer cross formation with base-family stats for this stage.
			var level: int = battle.run.level
			var base_kind := "normal" if level <= 10 else ("conehead" if level <= 20 else "buckethead")
			var center_row := rng.randi_range(1, maxi(1, lawn.shape.y - 2))
			var center_x := float(t.ZOMBIE_SPAWN_X) + 75.0
			for slot: String in MintZombieActions.DANCE_SLOTS:
				var offset: Vector2i = MintZombieActions.DANCE_SLOTS[slot]
				var target_row := clampi(center_row + offset.y, 0, lawn.shape.y - 1)
				var ref_base := MintZombie.new(base_kind, target_row, battle.run)
				var dancer: MintZombie = battle.add_zombie(target_row, "backup_dancer", false)
				dancer.x = maxf(lawn.origin.x + lawn.tile_size.x, center_x + float(offset.x))
				dancer.max_life = ref_base.max_life
				dancer.life = dancer.max_life
				dancer.bite = ref_base.bite
				dancer.coin = 5
				dancer.boss = false
				dancer.speed = float(t.ZOMBIE_SPEED * t.BACKUP_DANCER_SPEED_MULTIPLIER)
		"newspaper_rush":
			battle.add_zombie(-1, "newspaper", false)

func on_wave_start(_number: int) -> void:
	var battle = world
	if battle == null or event_id != "tombstones" or battle.tombstones.is_empty(): return
	var pool: Array = battle.waves.random_pool().filter(func(id: String) -> bool: return id in ["normal", "conehead", "buckethead", "football", "newspaper"])
	if pool.is_empty(): pool = ["normal"]
	for cell: Vector2i in battle.tombstones:
		var z: MintZombie = battle.add_zombie(cell.y, str(pool[battle.run.rng.randi_range(0, pool.size() - 1)]), false)
		var rect: Rect2 = battle.lawn.cell_rect(cell)
		z.x = rect.get_center().x - z.width * 0.5
		battle.tombstone_spawn.emit(cell, z)

func should_drop_gold_coin() -> bool:
	var battle = world
	if battle == null: return false
	return event_id == "gold_sunflower" and battle.now >= GOLD_SUNFLOWER_START_MS and battle.run.rng.randf() < GOLD_SUNFLOWER_CHANCE

func on_plant_placed(p: MintPlant) -> void:
	var battle = world
	if battle == null: return
	if event_id == "bonus_pea" and not pea_bonus_used and p.id == "peashooter":
		var options := _available_pea_buffs(battle.run)
		if options.is_empty(): return
		pea_bonus_used = true
		var pick: String = options[battle.run.rng.randi_range(0, options.size() - 1)]
		if pick == "gatling_pea":
			p.bonus_passives.erase("double_pea")
			p.bonus_passives.append("gatling_pea")
		elif (pick == "fire_pea" and battle.run.has_passive("ice_pea")) or (pick == "ice_pea" and battle.run.has_passive("fire_pea")):
			p.bonus_passives.append("ice_fire")
		else:
			p.bonus_passives.append(pick)
	elif event_id == "bonus_corn" and not corn_bonus_used and p.id == "corn_thrower":
		if not battle.run.has_passive("popcorn_corn"):
			corn_bonus_used = true
			p.bonus_passives.append("popcorn_corn")
