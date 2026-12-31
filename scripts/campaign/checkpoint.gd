extends RefCounted
class_name MintCheckpoint
## Internal schema, separate from Pygame's v1–v4 JSON schema.

const VERSION := 5
const BATTLE_FIELDS := [
	"now", "sun", "cooldowns", "next_sky", "next_airdrop", "mint_until", "magnet_until",
	"shovel_until", "active_item_until", "no_cooldown", "done", "collected_sun", "plants_planted",
	"zombies_defeated", "mowers", "elite_id", "elite_costs", "next_writer_prelude", "writer_prelude",
	"winged_destroyed_plant"
]
const WAVE_FIELDS := [
	"elapsed_ms", "finished", "next_regular_ms", "interval_ms", "spawned_count", "early_rows",
	"active_wave", "started_waves", "completed_waves", "warned_waves", "burst_spawned",
	"burst_row", "next_wave_ms", "wave_cones", "wave_buckets", "miner_extra_count"
]
const PLANT_FIELDS := [
	"id", "health", "max_health", "base_health", "health_base_amount", "damage_multiplier", "born", "hit_until",
	"mint_until", "fertilizer_until", "regen_at", "armor_until", "bite_hits", "emergency_used",
	"shield", "shield_max", "has_pumpkin_shell", "pumpkin_max", "sacrifice_shield_gained", "shroom_stage", "shroom_scared", "shroom_age", "shroom_sun_ms", "shroom_kills", "blocks", "last_shot", "last_rear", "ready_at", "state", "state_at",
	"attack_x", "absent_since", "charged", "element_index", "second_blast_damage", "art", "expiry", "paid_sun", "kill_attack_speed", "immortality_used", "enemy_death", "thorn_health_lost", "bonus_passives", "rear_chomp_state", "rear_chomp_ready_at", "front_chomp_bite_at", "rear_chomp_bite_at", "front_chomp_pressure", "rear_chomp_pressure"
]
const ZOMBIE_FIELDS := [
	"id", "row", "x", "width", "height", "life", "max_life", "speed", "bite", "bite_interval",
	"coin", "reward_multiplier", "bounty", "boss", "worker", "last_bite", "hit_until",
	"freeze_until", "cold_freeze_until", "butter_until", "stun_until", "slow_until", "slow", "burn_until", "burn_tick", "burn_source_until", "corrosion_until", "corrosion_bonus", "hypnotized", "airdrop_until", "from_airdrop",
	"mining", "mining_until", "action_at", "action_end", "action_col", "action_row", "jump_origin",
	"jump_target", "jump_barred", "jump_pause_at", "jumps_left", "attacking", "released_until", "hourglass_until", "stack_exempt", "upgraded", "row_edited",
	"next_write_col", "writer_erased", "resummons",
	"migration_threshold_cursor", "migration_pending", "migration_from_row", "migration_to_row", "migration_progress"
]
const SHOT_FIELDS := [
	"row", "amount", "type", "element", "slow", "heading", "speed_scale", "goal_y", "pierce",
	"orbit_angle", "orbit_slot", "orbit_radius", "orbit_speed", "homing", "split_enabled",
	"split_done", "split_ratio", "small_star", "corn_variant", "alloy_melon", "melon_hops_left", "melon_hop_index", "flight", "arc", "elapsed", "max_distance", "traveled", "anti_air"
]
const DROP_FIELDS := ["target_y", "value", "state", "wait_since", "small"]

static func _fields(object: Object, names: Array) -> Dictionary:
	var payload := {}
	for key: String in names:
		payload[key] = object.get(key)
	return payload

static func _apply(object: Object, data: Dictionary, names: Array) -> void:
	for key: String in names:
		if data.has(key):
			var current: Variant = object.get(key)
			if current is Array and current.is_typed():
				current.assign(data[key])
				object.set(key, current)
			elif current is Dictionary:
				object.set(key, data[key].duplicate(true))
			else:
				object.set(key, data[key])

static func xy(point: Vector2) -> Array:
	return [point.x, point.y]

static func vector(data: Array) -> Vector2:
	return Vector2(data[0], data[1])

static func pack(battle: MintBattle, shop: MintIntermission = null, settlement: Dictionary = {}) -> Dictionary:
	var campaign := shop.run if shop != null else battle.run
	var out := {
		"version": VERSION,
		"scene": "shop" if shop != null else "game",
		"run_state": campaign.to_dict(),
		"seed": str(campaign.rng.seed),
		"rng": str(campaign.rng.state),
		"base_item_slots": campaign.base_item_slots,
		"settlement": settlement.duplicate(true)
	}
	if shop != null:
		out.shop = {"offers": shop.offers, "kind": shop.selected_kind, "key": shop.selected_key,
			"catalog_selected": shop.catalog_selected}
		return out
	out.battle = _fields(battle, BATTLE_FIELDS)
	out.battle.waves = _fields(battle.waves, WAVE_FIELDS)
	out.battle.tombstones = battle.tombstones.map(func(cell: Vector2i) -> Array: return xy(Vector2(cell)))
	out.battle.free_seed_ids = battle.free_seed_ids.duplicate()
	out.battle.events = battle.events.to_dict() if battle.events != null else {}
	out.battle.fire_lanes = {}
	for row: int in battle.fire_lanes: out.battle.fire_lanes[str(row)] = battle.fire_lanes[row]
	var index_by_id := {}
	for index in battle.zombies.size():
		index_by_id[battle.zombies[index].get_instance_id()] = index
	out.battle.plants = []
	for plant: MintPlant in battle.plants.values():
		var data := _fields(plant, PLANT_FIELDS)
		data.cell = xy(plant.cell)
		if plant.front_ate_plant: data.front_ate_plant = true
		if not plant.front_chomp_sweep.is_empty(): data.front_chomp_sweep = _pack_chomp_sweep(plant.front_chomp_sweep,index_by_id)
		if not plant.rear_chomp_sweep.is_empty(): data.rear_chomp_sweep = _pack_chomp_sweep(plant.rear_chomp_sweep,index_by_id)
		out.battle.plants.append(data)
	out.battle.zombies = []
	var removed_groups := {}
	for zombie in battle.zombies:
		var data := _fields(zombie, ZOMBIE_FIELDS)
		data.blocked = _active_source_cell(battle, zombie.blocked)
		# Shovelling can precede the next tick's staggered stack release.
		if zombie.blocked != null and zombie.blocked.health <= 0.0 and zombie.id != "winged":
			var group := [zombie.blocked, zombie.direction()]
			if not removed_groups.has(group): removed_groups[group] = []
			removed_groups[group].append(data)
		data.burn_source_cell = _active_source_cell(battle, zombie.burn_source)
		data.followers = {}
		for slot: String in zombie.followers:
			var companion: MintZombie = zombie.followers[slot]
			if index_by_id.has(companion.get_instance_id()):
				data.followers[slot] = index_by_id[companion.get_instance_id()]
			else:
				data.followers[slot] = _fields(companion, ZOMBIE_FIELDS)
		out.battle.zombies.append(data)
	var group_id := 0
	for key: Array in removed_groups:
		var members: Array = removed_groups[key]
		if members.size() < 2: continue
		var blocker: MintPlant = key[0]
		for member: Dictionary in members:
			member.release_group = {"index": group_id, "id": blocker.id, "cell": xy(blocker.cell)}
		group_id += 1
	out.battle.projectiles = []
	for shot in battle.projectiles:
		# A removed owner's remaining orbital art is dropped by the next battle step.
		if shot.orbit_owner != null and _active_source_cell(battle, shot.orbit_owner) == null: continue
		var data := _fields(shot, SHOT_FIELDS)
		for field: String in ["position", "velocity", "origin", "landing"]: data[field] = xy(shot.get(field))
		if shot.type in ["corn", "watermelon"]:
			data.crown_offset = xy(shot.crown_offset)
			data.release_offset = xy(shot.release_offset)
		data.orbit_cell = _active_source_cell(battle, shot.orbit_owner)
		data.source_cell = _active_source_cell(battle, shot.source_plant)
		data.hits = shot.hits.keys().map(func(id: int) -> Variant: return index_by_id.get(id))
		out.battle.projectiles.append(data)
	out.battle.suns = []
	for sun in battle.suns:
		var data := _fields(sun, DROP_FIELDS)
		data.position = xy(sun.position)
		out.battle.suns.append(data)
	return out

static func _pack_chomp_sweep(sweep: Dictionary, index_by_id: Dictionary) -> Dictionary:
	var serialized := sweep.duplicate(true)
	var targets: Array[int] = []
	for id: int in sweep.targets:
		if index_by_id.has(id): targets.append(index_by_id[id])
	serialized.targets = targets
	return serialized

static func _restore_chomp_sweep(sweep: Dictionary, zombies: Array[MintZombie]) -> Dictionary:
	if sweep.is_empty(): return {}
	var restored := sweep.duplicate(true)
	var targets: Array[int] = []
	for saved_index: Variant in sweep.get("targets",[]):
		var index := int(saved_index)
		if index >= 0 and index < zombies.size():
			targets.append(zombies[index].get_instance_id())
	restored.targets = targets
	return restored

static func _active_source_cell(world: MintBattle, plant: MintPlant) -> Variant:
	if plant == null or plant.health <= 0.0 or world.plants.get(plant.cell) != plant: return null
	return xy(plant.cell)

static func restore(catalog: MintCatalog, data: Dictionary) -> Dictionary:
	var saved_seed := int(data.get("seed", "0"))
	var campaign := MintRun.new(catalog, saved_seed)
	# A serialized 64-bit Godot seed can be negative; -1 is only a constructor sentinel.
	campaign.rng.seed = saved_seed
	campaign.load_dict(data.run_state)
	var saved_rng := int(data.get("rng", "0"))
	var slots := int(data.get("base_item_slots", 2))
	campaign.base_item_slots = slots
	if data.scene == "shop":
		var store := MintIntermission.new(campaign, data.shop.offers)
		store.selected_kind = data.shop.kind
		store.selected_key = data.shop.key
		store.catalog_selected = data.shop.catalog_selected
		campaign.rng.state = saved_rng
		return {"run": campaign, "shop": store, "settlement": data.get("settlement", {})}
	var items := campaign.active_items.duplicate()
	var b := MintBattle.new(campaign, str(data.battle.get("elite_id", "")), true)
	campaign.active_items = items
	_restore_battle(b, data.battle)
	campaign.rng.state = saved_rng
	return {"run": campaign, "battle": b, "settlement": data.get("settlement", {})}

static func _restore_battle(world: MintBattle, data: Dictionary) -> void:
	_apply(world, data, BATTLE_FIELDS)
	_apply(world.waves, data.waves, WAVE_FIELDS)
	world.tombstones.clear()
	for entry: Variant in data.get("tombstones", []):
		if entry is Array and entry.size() >= 2:
			world.tombstones.append(Vector2i(int(entry[0]), int(entry[1])))
	world.free_seed_ids.clear()
	for sid: Variant in data.get("free_seed_ids", []):
		world.free_seed_ids.append(str(sid))
	if world.events != null:
		var ev_data: Variant = data.get("events", {})
		world.events.load_dict(ev_data if ev_data is Dictionary else {})
	if not data.has("next_writer_prelude") and world.next_writer_prelude > 0.0:
		# Older checkpoints have no offscreen strokes. Resume at the next scheduled slot.
		var interval := world.writer_prelude_interval()
		world.next_writer_prelude = -1.0 if world.waves.final_wave_started() else (floorf(world.now / interval) + 1.0) * interval
	for row: String in data.fire_lanes:
		world.fire_lanes[int(row)] = data.fire_lanes[row]
	for st: Dictionary in data.plants:
		var auxiliary_hp := 300.0
		if not st.has("health_base_amount") and not world.run.catalog.plants.has(st.id) and st.id != MintPlant.AIR_BARRIER_KIND:
			# Garlic carries item-grade HP instead of a seed-catalog baseline.
			auxiliary_hp = roundf(float(st.get("base_health", auxiliary_hp)) / (1.0 + world._plant_health_percent(st.id)))
		var plant := world.add_plant(st.id, Vector2i(vector(st.cell)), auxiliary_hp)
		var current_base := plant.base_health
		_apply(plant, st, PLANT_FIELDS)
		plant.front_ate_plant = st.get("front_ate_plant", false)
		if not st.has("has_pumpkin_shell") and plant.shield > 0.0:
			plant.has_pumpkin_shell = true
		if plant.has_pumpkin_shell and plant.pumpkin_max <= 0.0:
			plant.pumpkin_max = maxf(plant.shield, plant.shield_max)
		if not st.has("health_base_amount"):
			# Preserve the old plant's HP fraction while adopting the new math.
			var fraction := plant.health / plant.max_health if plant.max_health > 0.0 else 0.0
			plant.base_health = current_base
			plant.max_health = current_base + plant.health_base_amount * (plant.damage_multiplier - 1.0)
			plant.health = fraction * plant.max_health
	var removed_groups := {}
	for st: Dictionary in data.zombies:
		var zombie := MintZombie.new(st.id, st.row, world.run)
		_apply(zombie, st, ZOMBIE_FIELDS)
		# Earlier builds stored the old interval in the save. Keep the
		# recorded last bite, but apply the current worker cadence on load.
		if zombie.worker: zombie.bite_interval = MintZombie.worker_bite_interval(world.t)
		elif zombie.id == "imp": zombie.restore_imp_cadence(world.t, world.now)
		if zombie.id == "winged": zombie.bite = float(world.t.WINGED_DAMAGE_PER_LEVEL) * world.run.level
		if st.blocked != null: zombie.blocked = world.plants.get(Vector2i(vector(st.blocked)))
		elif st.has("release_group"):
			# Detached zero-HP marker: never bind the replacement at the same cell.
			# _release_stacks consumes it at the same time as uninterrupted play.
			var group: Dictionary = st.release_group
			if not removed_groups.has(group.index):
				removed_groups[group.index] = MintPlant.new(group.id, Vector2i(vector(group.cell)), world.lawn, world.now, 0.0)
			zombie.blocked = removed_groups[group.index]
		if st.get("burn_source_cell") != null:
			zombie.burn_source = world.plants.get(Vector2i(vector(st.burn_source_cell)))
		world.zombies.append(zombie)
	# Pending mouth targets reference this exact restored zombie list, never
	# process-local instance IDs saved by a different session.
	for st: Dictionary in data.plants:
		var plant: MintPlant = world.plants[Vector2i(vector(st.cell))]
		plant.front_chomp_sweep = _restore_chomp_sweep(st.get("front_chomp_sweep",{}),world.zombies)
		plant.rear_chomp_sweep = _restore_chomp_sweep(st.get("rear_chomp_sweep",{}),world.zombies)
	for index in world.zombies.size():
		var actor := world.zombies[index]
		var references: Dictionary = data.zombies[index].followers
		for slot: String in references:
			var link: Variant = references[slot]
			if link is Dictionary:
				var dead := MintZombie.new(link.id, link.row, world.run)
				_apply(dead, link, ZOMBIE_FIELDS)
				actor.followers[slot] = dead
			else:
				actor.followers[slot] = world.zombies[int(link)]
	for st: Dictionary in data.projectiles:
		var shot := MintProjectile.new(vector(st.position), st.row, st.amount)
		_apply(shot, st, SHOT_FIELDS)
		for field: String in ["velocity", "origin", "landing"]: shot.set(field, vector(st[field]))
		for field: String in ["crown_offset", "release_offset"]:
			if st.has(field): shot.set(field, vector(st[field]))
		if st.get("orbit_cell") != null: shot.orbit_owner = world.plants.get(Vector2i(vector(st.orbit_cell)))
		if st.get("source_cell") != null:
			shot.source_plant = world.plants.get(Vector2i(vector(st.source_cell)))
		var gone := -1
		for hit: Variant in st.hits:
			if hit == null:
				shot.hits[gone] = true
				gone -= 1
			else:
				shot.hits[world.zombies[int(hit)].get_instance_id()] = true
		world.projectiles.append(shot)
	for st: Dictionary in data.suns:
		var drop := MintSun.new(vector(st.position), st.target_y, st.value)
		_apply(drop, st, DROP_FIELDS)
		world.suns.append(drop)


