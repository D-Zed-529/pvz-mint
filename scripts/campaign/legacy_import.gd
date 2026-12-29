extends RefCounted
class_name MintLegacyImport
## Converts files selected by the player. Never writes the source path or imports automatically.

const WAVE_MAP := {
	"active_wave_number": "active_wave", "started_attack_waves": "started_waves",
	"completed_attack_waves": "completed_waves", "wave_warnings_shown": "warned_waves",
	"wave_burst_spawned_count": "burst_spawned", "wave_start_row": "burst_row",
	"wave_coneheads_spawned": "wave_cones", "wave_bucketheads_spawned": "wave_buckets",
	"zombie_spawning_finished": "finished", "miner_spawns_since_helper": "miner_spawns",
	"zombies_spawned_count": "spawned_count", "spawn_interval": "interval_ms",
	"early_zombie_rows": "early_rows"
}
const ZOMBIE_MAP := {
	"health": "life", "max_health": "max_life", "x": "x", "speed": "speed",
	"attack_interval": "bite_interval", "attack_damage": "bite", "coin_reward": "coin",
	"slow_amount": "slow", "stack_spacing_exempt": "stack_exempt"
}
const ZOMBIE_DEADLINES := {
	"frozen_remaining": "freeze_until", "buttered_remaining": "butter_until", "slow_remaining": "slow_until",
	"burn_remaining": "burn_until", "burn_tick_remaining": "burn_tick",
	"mining_remaining": "mining_until", "movement_resume_remaining": "released_until"
}

static func convert(catalog: MintCatalog, data: Dictionary) -> Dictionary:
	var version: Variant = data.get("version")
	if version not in [1, 2, 3, 4] or not _valid(data, catalog): return {}
	var run := MintRun.new(catalog)
	if version >= 2:
		run.load_dict(data.get("run_state", {}))
		if not run.has_valid_loadout(run.plant_loadout):
			run.plant_loadout = catalog.tuning.DEFAULT_PLANT_LOADOUT.duplicate()
	_restore_achievement_evidence(run, data)
	var items := run.active_items.duplicate()
	var world := MintBattle.new(run, "", true)
	run.active_items = items
	if data.get("scene") == "shop":
		var store := MintIntermission.new(run, data.get("shop_offers", {"passives": [], "items": []}))
		var owned: Variant = data.get("shop_selected_owned")
		if owned is Array and owned.size() == 2:
			store.selected_kind = str(owned[0])
			store.selected_key = str(owned[1])
		return MintCheckpoint.pack(world, store)

	world.now = maxf(0.0, data.get("elapsed_time", 0))
	world.waves.elapsed_ms = world.now
	world.sun = int(data.get("sun", world.t.INITIAL_SUN))
	world.collected_sun = int(data.get("sun_collected", 0))
	world.plants_planted = int(data.get("plants_planted", 0))
	world.zombies_defeated = int(data.get("zombies_defeated", 0))
	world.next_sky = world.now + float(data.get("next_sky_sun_remaining", 0))
	world.shovel_until = world.now + float(data.get("shovel_cooldown_remaining", 0))
	var airdrop: Variant = data.get("next_winged_airdrop_remaining")
	if airdrop != null: world.next_airdrop = world.now + float(airdrop)
	world.mint_until = world.now + float(data.get("mint_remaining", 0))
	for row: String in data.get("fire_grounds_remaining", {}):
		world.fire_lanes[int(row)] = world.now + float(data.fire_grounds_remaining[row])
	for card: String in data.get("cooldowns", {}):
		if catalog.plants.has(card): world.cooldowns[card] = world.now + float(data.cooldowns[card])
	for key: String in WAVE_MAP:
		if not data.has(key): continue
		var dest: String = WAVE_MAP[key]
		var before: Variant = world.waves.get(dest)
		if before is Array: before.assign(data[key])
		else: world.waves.set(dest, data[key])
	world.waves.next_regular_ms = int(world.now + float(data.get("next_zombie_remaining", 0)))
	world.waves.next_wave_ms = int(world.now + float(data.get("next_wave_remaining", 0)))
	if data.get("lawn_mowers") is Array: world.mowers.assign(data.lawn_mowers)
	for plant: Dictionary in data.get("plants", []):
		_plant(world, plant)
	var dancer: MintZombie
	var companions := {}
	for entry: Dictionary in data.get("zombies", []):
		var z := _zombie(world, entry)
		if z.id == "dancer": dancer = z
		elif z.id == "backup_dancer" and entry.get("dance_slot") is String: companions[entry.dance_slot] = z
	if dancer != null: dancer.followers = companions
	for entry: Dictionary in data.get("bullets", []):
		_projectile(world, entry)
	for entry: Dictionary in data.get("sunshines", []):
		var drop := MintSun.new(Vector2(entry.x, entry.y), entry.target_y, maxi(0, int(entry.get("value", world.t.SUN_VALUE))))
		drop.state = entry.get("state", "moving")
		if entry.get("wait_elapsed") != null: drop.wait_since = world.now - float(entry.wait_elapsed)
		world.suns.append(drop)
	var settlement := _settlement(world, data.get("settlement"))
	world.done = not settlement.is_empty()
	return MintCheckpoint.pack(world, null, settlement)

# Old saves have no complete run history. Keep positive evidence, including
# the board retained by legacy shop saves, without inventing earlier actions.
static func _restore_achievement_evidence(run: MintRun, data: Dictionary) -> void:
	var stats := run.achievement_stats
	if data.get("shovel_cooldown_remaining", 0) > 0: stats.used_shovel = true
	if run.shop_refresh_count > 0: stats.shop_refreshed = true
	if data.get("mint_remaining", 0) > 0: stats.used_active_items = true
	for mower: Dictionary in data.get("lawn_mowers", []):
		if mower.get("used", false) or mower.get("active", false): stats.triggered_mower = true
	for plant: Dictionary in data.get("plants", []):
		if run.catalog.plants.has(plant.type): stats.planted_kinds[plant.type] = true
		if plant.type in ["garlic", "spikeweed"] or plant.get("fertilizer_remaining", 0) > 0:
			stats.used_active_items = true
	for id: String in data.get("cooldowns", {}):
		if run.catalog.plants.has(id) and data.cooldowns[id] > 0: stats.planted_kinds[id] = true

static func _valid(data: Dictionary, catalog: MintCatalog) -> bool:
	var scene: Variant = data.get("scene", "game")
	if scene not in ["game", "shop"]: return false
	var run: Variant = data.get("run_state", {})
	if not run is Dictionary or run.get("level", 1) not in range(1, 31): return false
	if data.version >= 2 and not run.has("level"): return false
	# Early battle saves have no scene or run_state. A version alone is not a save.
	if scene == "game":
		var has_board := data.has("plants") and data.has("zombies")
		if not has_board and not (data.has("elapsed_time") and (data.has("plants") or data.has("zombies"))): return false
	else:
		var offers: Variant = data.get("shop_offers")
		if not run.has("level") or not offers is Dictionary: return false
		for shelf in ["passives", "items"]:
			if not offers.get(shelf) is Array: return false
			var definitions := catalog.passives if shelf == "passives" else catalog.items
			for offer: Variant in offers[shelf]:
				if not offer is Dictionary or offer.get("kind") != shelf.trim_suffix("s"): return false
				if not definitions.has(offer.get("id")) or not offer.get("price") is int: return false
				if offer.get("rarity") not in definitions[offer.id].rarities: return false
	if not run.get("plant_loadout", []) is Array or not run.get("boss_order", []) is Array: return false
	if not run.get("passives", {}) is Dictionary or not run.get("active_items", {}) is Dictionary: return false
	for id: String in run.get("passives", {}):
		if not catalog.passives.has(id) or run.passives[id] not in catalog.passives[id].rarities: return false
	for key: String in run.get("active_items", {}):
		var id := key.get_slice("|", 0)
		if not catalog.items.has(id) or key.get_slice("|", 1) not in catalog.items[id].rarities: return false
	for key in ["elapsed_time", "sun", "mint_remaining", "shovel_cooldown_remaining"]:
		if data.has(key) and not (data[key] is int or data[key] is float): return false
	if not data.get("cooldowns", {}) is Dictionary: return false
	for remaining: Variant in data.get("cooldowns", {}).values():
		if not (remaining is int or remaining is float): return false
	for type in ["plants", "zombies", "bullets", "sunshines", "lawn_mowers"]:
		var entries: Variant = data.get(type, [])
		if not entries is Array or not entries.all(func(entry: Variant) -> bool: return entry is Dictionary): return false
	for mower: Dictionary in data.get("lawn_mowers", []):
		if not mower.has_all(["row", "x", "active", "used"]): return false
	for p: Dictionary in data.get("plants", []):
		if not p.has("type") or not p.has("health") or not p.has("row") or not p.has("col"): return false
		if not (p.get("fertilizer_remaining", 0) is int or p.get("fertilizer_remaining", 0) is float): return false
		if not catalog.plants.has(p.type) and p.type not in ["garlic", "spikeweed"]: return false
	for z: Dictionary in data.get("zombies", []):
		if not z.has("type") or not z.has("health") or not z.has("row") or not z.has("x"): return false
	for p: Dictionary in data.get("bullets", []):
		if not p.has("x") or not p.has("y") or not p.has("row"): return false
		if p.get("kind") == "corn_kernel" and not ["start_x", "start_y", "target_x", "target_y"].all(
			func(field: String) -> bool: return p.has(field)): return false
	for s: Dictionary in data.get("sunshines", []):
		if not s.has("x") or not s.has("y") or not s.has("target_y"): return false
	return true

static func _plant(world: MintBattle, data: Dictionary) -> void:
	var plant := world.add_plant(data.type, Vector2i(data.col, data.row), data.get("max_health", 300.0))
	plant.health = data.health
	plant.max_health = data.get("max_health", plant.max_health)
	plant.damage_multiplier = 1.0 + float(data.get("five_flora_bonus", 0.0))
	plant.base_health = float(data.get("five_flora_base_health") if data.get("five_flora_base_health") != null else plant.max_health)
	plant.fertilizer_until = world.now + float(data.get("fertilizer_remaining", 0))
	plant.born = minf(0.0, world.now - float(world.t.PLANT_ROOTED_DURATION))
	var interval: float = data.get("attack_interval", world.t.PLANT_ATTACK_INTERVAL)
	plant.last_shot = world.now + float(data.get("shot_cooldown", 0)) - interval
	plant.last_rear = world.now + float(data.get("rear_shot_cooldown", 0)) - interval
	match plant.id:
		"sunflower":
			plant.ready_at = world.now + float(data.get("produce_remaining", 0))
			plant.art = "sunflower_twin" if int(data.get("sun_count", 1)) >= 2 else "sunflower"
		"potato_mine":
			plant.ready_at = world.now + float(data.get("arm_remaining", 0))
			plant.art = "potato_mine" if plant.ready_at <= world.now else "potato_mine_buried"
			plant.blocks = not (plant.ready_at <= world.now and world.run.has_passive("underground_ambush"))
		"spikeweed":
			plant.expiry = world.now + float(data.get("expire_remaining", 1000))
			plant.ready_at = world.now + float(data.get("damage_tick_remaining", 1000))
		"chomper":
			plant.state = str(data.get("chomper_state", ""))
			if plant.state == "ready": plant.state = ""
			if plant.state != "":
				plant.art = "chomper_full"
				plant.ready_at = world.now + float(data.get("swallow_remaining", 0) if plant.state == "swallowing" else data.get("digest_remaining", 0))
		"squash":
			if data.has("attack_elapsed"):
				plant.state_at = world.now - float(data.attack_elapsed)
				plant.attack_x = float(data.get("attack_target_x", plant.bounds.get_center().x))

static func _zombie(world: MintBattle, data: Dictionary) -> MintZombie:
	var z := MintZombie.new(data.type, int(data.row), world.run)
	for field: String in ZOMBIE_MAP:
		if data.has(field): z.set(ZOMBIE_MAP[field], data[field])
	for field: String in ZOMBIE_DEADLINES:
		var remaining: float = data.get(field, 0.0)
		z.set(ZOMBIE_DEADLINES[field], world.now + remaining if remaining > 0.0 else 0.0)
	var legacy_cooldown := float(data.get("attack_cooldown", 0))
	z.bounty = false
	z.reward_multiplier = 1.0
	if data.get("mining_phase") != null: z.mining = data.mining_phase
	if z.mining != "" and z.id != "miner": z.worker = true
	var previous_interval := float(data.get("attack_interval", world.t.ZOMBIE_ATTACK_INTERVAL)) if z.worker or z.id == "imp" else z.bite_interval
	# Convert the old remaining time to elapsed time since the old tick.
	z.last_bite = world.now + legacy_cooldown - previous_interval
	if z.worker: z.bite_interval = MintZombie.worker_bite_interval(world.t)
	elif z.id == "imp":
		z.bite_interval = previous_interval
		z.restore_imp_cadence(world.t, world.now)
	if data.has("airdrop_remaining"): z.airdrop_until = world.now + float(data.airdrop_remaining)
	match z.id:
		"gargantuar":
			z.upgraded = data.get("imp_thrown", false)
			if data.get("hammer_remaining") != null:
				z.action_at = world.now - float(world.t.GARGANTUAR_HAMMER_TIME - data.hammer_remaining)
				for p: MintPlant in world.plants.values():
					if p.cell.y == z.row and p.bounds.intersects(z.bounds(world.lawn)):
						if z.blocked == null or p.bounds.get_center().x > z.blocked.bounds.get_center().x:
							z.blocked = p
		"exploder":
			if data.get("fuse_remaining") != null:
				z.action_at = world.now - float(world.t.EXPLODER_FUSE_TIME - data.fuse_remaining)
			if data.get("fuse_target_col") != null:
				z.action_col = int(data.fuse_target_col)
			elif z.action_at >= 0:
				z.action_col = clampi(world.lawn.cell_at(z.bounds(world.lawn).get_center()).x, 0, world.lawn.shape.x - 1)
		"pole_vault":
			z.upgraded = not data.get("has_pole", true)
			z.jump_origin = data.get("jump_start_x", z.x)
			z.jump_target = data.get("jump_end_x", z.x)
			if data.get("jump_remaining") != null:
				z.action_at = world.now - float(world.t.POLE_VAULT_JUMP_TIME - data.jump_remaining)
		"newspaper":
			z.upgraded = data.get("enraged", false)
			if data.has("paper_break_elapsed"): z.action_at = world.now - float(data.paper_break_elapsed)
		"backup_dancer": z.boss = true
		"writer":
			if data.get("next_write_col") != null: z.next_write_col = int(data.next_write_col)
			z.row_edited = data.get("row_erased", false)
			var edit: Variant = data.get("writer_edit")
			if edit is Dictionary:
				z.action_at = world.now - float(edit.get("elapsed", 0))
				z.action_row = int(edit.row) if edit.get("row") != null else -1
				z.action_col = int(edit.col) if edit.get("col") != null else -1
				z.writer_erased = edit.get("applied", false)
	world.zombies.append(z)
	return z

static func _projectile(world: MintBattle, data: Dictionary) -> void:
	var p := MintProjectile.new(Vector2(data.x, data.y), data.row, data.get("damage", world.t.BULLET_DAMAGE))
	if data.get("kind") == "corn_kernel":
		p.type = "corn"
		p.corn_variant = data.get("variant", "normal")
		p.origin = Vector2(data.start_x, data.start_y)
		p.landing = Vector2(data.target_x, data.target_y)
		p.arc = float(data.get("arc_height", world.t.CORN_KERNEL_ARC_HEIGHT))
		p.flight = maxf(0.35, absf(p.landing.x - p.origin.x) / float(world.t.BULLET_SPEED))
		p.elapsed = minf(float(data.get("elapsed", 0.0)), p.flight)
		p.advance(0, world.t)
	else:
		var orbit: Variant = data.get("orbit_owner")
		if orbit is Dictionary:
			p.orbit_owner = world.plants.get(Vector2i(orbit.col, orbit.row))
			if p.orbit_owner == null or p.orbit_owner.id != "starfruit": return
			p.orbit_angle = data.get("orbit_angle", 0.0)
			p.orbit_radius = data.get("orbit_radius", world.t.STAR_ORBIT_RADIUS)
			p.orbit_speed = data.get("orbit_speed", world.t.STAR_ORBIT_SPEED)
			p.orbit_slot = int(data.orbit_slot) if data.get("orbit_slot") != null else -1
		var direction: Variant = data.get("direction")
		if direction is Array and direction.size() == 2: p.velocity = Vector2(direction[0], direction[1])
		if data.get("star_projectile", false) or orbit != null or direction != null: p.type = "star"
		p.element = data.get("element", "normal")
		p.slow = data.get("slow_amount", 0)
		p.heading = data.get("heading", 1)
		p.speed_scale = data.get("speed_multiplier", 1.0)
		p.goal_y = data.get("target_y", data.y)
		p.pierce = data.get("pierce_remaining", 0)
		p.split_enabled = data.get("split_enabled", false)
		p.split_done = data.get("split_done", false)
		p.split_ratio = data.get("split_ratio", 0.0)
		p.small_star = data.get("is_small_star", false)
		p.homing = data.get("homing_strength", 0.0)
		for index: Variant in data.get("hit_zombie_indices", []):
			if index == null: p.hits[-1] = true
			elif int(index) >= 0 and int(index) < world.zombies.size():
				p.hits[world.zombies[int(index)].get_instance_id()] = true
	world.projectiles.append(p)

static func _settlement(world: MintBattle, value: Variant) -> Dictionary:
	if not value is Dictionary or not value.get("level_settlement") is Dictionary: return {}
	var rate: int = world.t.SUN_TO_COIN_RATE
	var credits: int = value.level_settlement.get("sun_coins", 0)
	var older: int = value.get("sun_coins_remaining", 0)
	var pending: int = value.get("sun_remaining", older * rate)
	var in_flight: int = value.get("current_batch_sun", 0)
	return {
		"pending": pending, "batch": maxi(rate, floori(float(value.get("batch_sun_size", rate)) / rate) * rate),
		"credited": int(value.get("sun_coins_credited", maxi(0, credits - older))), "in_flight": in_flight,
		"finance": int(value.level_settlement.get("finance_coins", 0))
	}

