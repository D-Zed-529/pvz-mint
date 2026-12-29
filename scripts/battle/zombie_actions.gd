extends RefCounted
class_name MintZombieActions

const EliteRules := preload("res://scripts/battle/elite_rules.gd")

const DANCE_SLOTS := {"front": Vector2i(-75, 0), "back": Vector2i(75, 0), "up": Vector2i(0, -1), "down": Vector2i(0, 1)}

static func update(z: MintZombie, world, delta: float) -> void:
	var now: float = world.now
	var t: Dictionary = world.t
	if z.life <= 0.0: return
	if z.hypnotized:
		_update_hypnotized(z, world, delta)
		return
	if z.airdrop_until >= 0.0:
		if now < z.airdrop_until: return
		z.airdrop_until = -1.0
		z.last_bite = now
		var ground := z.bounds(world.lawn)
		world.effect.emit("airdrop_dust", Vector2(ground.get_center().x, ground.end.y - 1), Vector2(100, 27), 0.42)
	if z.mining not in ["", "surface"]:
		_mine(z, world, delta)
		return
	if z.id == "newspaper" and not z.upgraded:
		if z.action_at < 0 and z.life <= z.max_life * float(t.NEWSPAPER_BREAK_HEALTH_RATIO):
			z.action_at = now
			world.effect.emit("newspaper_shard", z.bounds(world.lawn).get_center(), Vector2(64, 55), 0.5)
		if z.action_at >= 0.0:
			z.attacking = false
			if now - z.action_at < t.NEWSPAPER_SURPRISE_TIME: return
			z.upgraded = true
			z.action_at = -1.0
			z.speed *= float(t.NEWSPAPER_RAGE_MULTIPLIER)
			z.bite_interval = floorf(z.bite_interval / float(t.NEWSPAPER_RAGE_MULTIPLIER))
	if z.id == "winged":
		_fly(z, world, delta)
		return
	if z.id == "writer" and z.action_at >= 0.0:
		_writer_edit(z, world)
		return
	if now < z.freeze_until or now < z.hourglass_until:
		if z.id == "pole_vault" and z.action_at >= 0.0 and z.jump_pause_at < 0.0:
			z.jump_pause_at = now
		z.attacking = false
		return
	if _migration(z, world, delta): return
	var blockers: Array[MintPlant] = []
	var touching: Array[MintPlant] = []
	var body := z.bounds(world.lawn)
	for p: MintPlant in world.plants_in_row(z.row):
		if p.blocks: blockers.append(p)
		if (p.blocks or z.id in ["gargantuar", "writer"]) and body.intersects(p.bounds): touching.append(p)
	match z.id:
		"exploder":
			if _explode(z, world, touching): return
		"pole_vault":
			if _vault(z, world, delta): return
		"gargantuar":
			if _hammer(z, world, touching): return
		"dancer":
			for slot: String in z.followers.keys():
				var follower: MintZombie = z.followers[slot]
				if follower.life <= 0 and not z.resummons.has(slot):
					z.resummons[slot] = now + t.DANCER_RESUMMON_TIME
				if z.resummons.has(slot) and now >= z.resummons[slot]:
					var arrival: Array[MintZombie] = [add_dancer(z, slot, world)]
					world.dance_summon.emit(z, arrival)
					z.resummons.erase(slot)
		"writer":
			if now < z.released_until: return
			# Older saves can contain an ordinary bite in progress on the writer.
			z.blocked = null
			z.attacking = false
			if z.next_write_col == -2:
				z.next_write_col = mini(world.lawn.shape.x - 1, floori((z.center_x() - world.lawn.origin.x - floorf(world.lawn.tile_size.x / 2.0)) / world.lawn.tile_size.x))
			if not z.row_edited and not touching.is_empty() and _can_start_writer_edit(z, world):
				_start_edit(z, world, z.row, -1)
				return
			# Plants trigger edits, never a bite or a stop at the plant's edge.
			_walk(z, world, delta, [], [])
			_writer_after_walk(z, world)
			return
	if now < z.released_until:
		z.attacking = false
		return
	_walk(z, world, delta, blockers, touching)
	if z.id == "exploder":
		# Collide on arrival, not on next tick after crossing the plant edge.
		for p in blockers:
			if z.bounds(world.lawn).intersects(p.bounds): touching.append(p)
		if not touching.is_empty(): _explode(z, world, touching)

static func _migration(z: MintZombie, world, delta: float) -> bool:
	if world.elite_id != EliteRules.MIGRATION or z.boss: return false
	# Health thresholds are independent of hit sources; this also covers burns.
	# Multiple thresholds skipped by one large hit collapse into one pending
	# movement rather than chaining several instant dodges.
	var thresholds: Array = EliteRules.MIGRATION_THRESHOLDS.get(world.run.level, [])
	var remaining := z.life / maxf(1.0, z.max_life)
	var crossed := 0
	for threshold: float in thresholds:
		if remaining <= threshold + 0.00001: crossed += 1
	if crossed > z.migration_threshold_cursor:
		z.migration_threshold_cursor = crossed
		z.migration_pending = true
	# Never interrupt a vault or another special motion.
	if z.action_at >= 0.0: return false
	if z.migration_to_row < 0:
		if not z.migration_pending or world.now < z.released_until: return false
		var neighbors: Array[int] = world.lawn.nearby_rows(z.row)
		neighbors.erase(z.row)
		if neighbors.is_empty(): return false
		# Do not slide through a blocker from the rear. Defer only when every
		# neighboring lane is occupied at the actor's current x coordinate.
		var safe: Array[int] = []
		var incoming := z.direction()
		for lane in neighbors:
			var blocked_from_rear := false
			for p: MintPlant in world.plants_in_row(lane):
				if not p.blocks: continue
				if p.bounds.position.x < z.x + z.width and p.bounds.end.x > z.x \
					and incoming * (p.bounds.get_center().x - z.center_x()) < 0.0:
					blocked_from_rear = true
					break
			if not blocked_from_rear: safe.append(lane)
		if safe.is_empty(): return false
		z.migration_from_row = z.row
		z.migration_to_row = safe[world.run.rng.randi_range(0, safe.size() - 1)]
		z.migration_progress = 0.0
		z.migration_pending = false
		z.blocked = null
		z.attacking = false
		z.stack_exempt = true
		z.last_bite = world.now
	var direction := z.direction()
	var pace := clampf(1.0 - (z.slow if world.now < z.slow_until else 0.0), 0.0, 1.0)
	var old_x := z.x
	var next_x := z.x + direction * z.speed * pace * delta
	# Honor horizontal blocker edges while moving across lanes. In particular,
	# another nut cannot be passed simply by changing the logical lane midstep.
	var relevant: Array = [z.row, z.migration_to_row] if z.row != z.migration_to_row else [z.row]
	for lane in relevant:
		for p: MintPlant in world.plants_in_row(lane):
			if not p.blocks: continue
			var edge := p.bounds.position.x - z.width + 1.0 if direction > 0 else p.bounds.end.x - 1.0
			if direction * (edge - old_x) >= 0.0 and direction * (next_x - edge) >= 0.0:
				next_x = edge
			elif direction * (p.bounds.get_center().x - z.center_x()) >= 0.0 \
				and p.bounds.position.x < old_x + z.width and p.bounds.end.x > old_x:
				next_x = old_x
	z.x = next_x
	z.migration_progress = minf(1.0, z.migration_progress + delta * pace / EliteRules.MIGRATION_MOVE_SECONDS)
	z.row = z.migration_to_row if z.migration_progress >= 0.5 else z.migration_from_row
	z.attacking = false
	if z.migration_progress >= 1.0:
		z.migration_from_row = -1
		z.migration_to_row = -1
		z.migration_progress = 0.0
		z.stack_exempt = false
		z.last_bite = world.now
	return true

static func _fly(z: MintZombie, world, delta: float) -> void:
	# Ordinary ground plants do not enter this path. Flight may stop and
	# reuse the ground bite clock only at a live, same-row air barrier.
	var now: float = world.now
	if now < z.freeze_until:
		z.attacking = false
		return
	var pace := z.speed * (1.0 - (z.slow if now < z.slow_until else 0.0))
	var next := z.x - pace * delta
	var nearest: MintPlant
	for p: MintPlant in world.plants_in_row(z.row):
		if not p.blocks_flight() or p.bounds.get_center().x > z.center_x(): continue
		var edge := p.bounds.end.x
		if next > edge: continue
		# A barrier planted into an approaching wing takes up the remaining
		# space without teleporting the zombie backwards over the lawn.
		var stop := minf(z.x, edge)
		if stop >= next:
			next = stop
			nearest = p
	z.x = next
	if nearest == null:
		z.blocked = null
		z.attacking = false
		return
	if z.blocked != nearest:
		z.last_bite = now
	_walk(z, world, 0.0, [], [nearest])

static func _walk(z: MintZombie, world, delta: float, blockers: Array[MintPlant], touching: Array[MintPlant]) -> void:
	var direction := z.direction()
	var now: float = world.now
	if not touching.is_empty():
		touching.sort_custom(func(a: MintPlant, b: MintPlant) -> bool:
			return direction * a.bounds.get_center().x < direction * b.bounds.get_center().x)
		var target := touching[0]
		z.blocked = target
		z.attacking = true
		z.stack_exempt = true
		if now - z.last_bite >= z.bite_interval:
			var shield_before := target.shield
			var lost := target.damage(z.bite, now, world.run)
			if lost > 0.0 or target.shield < shield_before:
				z.visual_bite_at = now
				z.visual_bite_count += 1
				world.plant_bitten.emit(target, z)
			if lost > 0.0 and target.health <= 0.0:
				if z.id == "winged" or z.from_airdrop: world.winged_destroyed_plant = true
				world.plant_eaten.emit(target, z)
				if target.id == "coffee_shroom" and world.run.has_passive("hypno_shroom") and not z.boss and z.id != "winged" and not z.hypnotized:
					world.hypnotize_zombie(z)
					return
			if target.id == "wallnut" and target.health > 0.0 and lost > 0.0 and world.run.has_passive("thorn_nut"):
				world.hit(z, lost * float(world.run.passive_value("thorn_nut")), "thorn")
			if target.id == "garlic":
				world.garlic_repel.emit(target, z)
				var lanes: Array[int] = world.lawn.nearby_rows(z.row)
				lanes.erase(z.row)
				z.row = lanes[world.run.rng.randi_range(0, lanes.size() - 1)]
				z.x += direction * world.lawn.tile_size.x * 0.5
				z.attacking = false
				z.blocked = null
				z.stack_exempt = false
			z.last_bite = now
	else:
		var ally := _touching_hypno_ally(z, world)
		if ally != null:
			z.blocked = null
			z.attacking = true
			z.stack_exempt = true
			if now - z.last_bite >= z.bite_interval:
				ally.life -= z.bite
				ally.hit_until = now + float(world.run.catalog.tuning.HIT_FLASH_DURATION)
				z.visual_bite_at = now
				z.visual_bite_count += 1
				world.plant_bitten.emit(null, z)
				z.last_bite = now
			return
		z.attacking = false
		var new_x := z.x + direction * z.speed * (1.0 - (z.slow if now < z.slow_until else 0.0)) * delta
		for p in blockers:
			if direction > 0:
				var edge := p.bounds.position.x - z.width + 1.0
				if floorf(z.x) <= edge and edge <= new_x: new_x = minf(edge, new_x)
			else:
				var edge := p.bounds.end.x - 1.0
				if new_x <= edge and edge <= floorf(z.x): new_x = maxf(edge, new_x)
		for other: MintZombie in world.zombies:
			if not other.hypnotized or other.life <= 0.0 or other.row != z.row: continue
			var ab := other.bounds(world.lawn)
			if direction > 0:
				var edge := ab.position.x - z.width + 1.0
				if floorf(z.x) <= edge and edge <= new_x: new_x = minf(edge, new_x)
			else:
				var edge := ab.end.x - 1.0
				if new_x <= edge and edge <= floorf(z.x): new_x = maxf(edge, new_x)
		z.x = new_x
	if direction > 0 and z.center_x() - (59 if z.boss else 50) >= world.t.WINDOW_WIDTH:
		z.mining = "returning" if z.boss else "escaped"
		z.mining_until = now + world.t.MINER_RETURN_DELAY
		z.attacking = false
		z.burn_until = 0.0
		z.burn_tick = 0.0

static func _mine(z: MintZombie, world, delta: float) -> void:
	var now: float = world.now
	match z.mining:
		"burrowing":
			# The mound follows the tunnel center. Only a live, buried mine can
			# stop it; armed mines resolve in the plant phase before bites.
			var col: int = world.lawn.cell_at(Vector2(z.center_x(), world.lawn.origin.y)).x
			var mine: MintPlant = world.plants.get(Vector2i(col, z.row))
			if mine != null and mine.id == "potato_mine" and mine.health > 0.0 and now < mine.ready_at:
				if z.blocked != mine: z.last_bite = now
				_walk(z, world, 0.0, [], [mine])
				return
			z.blocked = null
			z.attacking = false
			z.stack_exempt = false
			var goal := _burrow_exit_x(z, world)
			z.x = move_toward(z.x, goal, float(world.t.MINER_BURROW_SPEED) * delta)
			if z.x == goal:
				z.mining = "emerging"
				z.mining_until = now + world.t.MINER_EMERGE_TIME
				world.miner_phase.emit(z, "emerge")
		"emerging":
			# A new rear plant must not cover the rising body until its last frame.
			# If one was removed, keep the already established, safe tunnel mouth.
			z.x = minf(z.x, _burrow_exit_x(z, world))
			if now >= z.mining_until:
				z.mining = "surface"
				z.last_bite = now
		"returning":
			if now >= z.mining_until:
				var candidates := range(world.lawn.shape.y)
				candidates.erase(z.row)
				z.row = candidates[world.run.rng.randi_range(0, candidates.size() - 1)]
				z.x = world.t.ZOMBIE_SPAWN_X
				z.mining = "burrowing"
				z.released_until = 0
				z.stack_exempt = false
				z.blocked = null
				world.miner_phase.emit(z, "burrow")

static func _burrow_exit_x(z: MintZombie, world) -> float:
	var plants: Array[MintPlant] = world.plants_in_row(z.row)
	if not plants.is_empty():
		# Leave the whole zombie body behind the rearmost living plant.
		return plants[0].bounds.position.x - z.width - 6.0
	return world.lawn.origin.x + 6.0 - floorf(z.width * 0.5)

static func _explode(z: MintZombie, world, touching: Array[MintPlant]) -> bool:
	if z.action_at < 0.0:
		if touching.is_empty(): return false
		touching.sort_custom(func(a: MintPlant, b: MintPlant) -> bool:
			return absf(a.bounds.get_center().x - z.center_x()) < absf(b.bounds.get_center().x - z.center_x()))
		z.action_col = touching[0].cell.x
	# Resolve old in-flight fuses and new contacts on the first active tick.
	# There is no attack stance and no opportunity to enter the bite cycle.
	z.action_at = -1.0
	z.attacking = false
	z.blocked = null
	var tile := Vector2i(z.action_col, z.row)
	var victim: MintPlant = world.plants.get(tile)
	if victim != null and victim.destroy_by_enemy(world.now) and z.from_airdrop:
		world.winged_destroyed_plant = true
	for other: MintZombie in world.targets():
		if other.row != z.row or world.lawn.cell_at(other.bounds(world.lawn).get_center()).x != z.action_col: continue
		if other.boss: world.hit(other, world.t.EXPLODER_BOSS_DAMAGE, "friendly_explosion")
		else:
			other.lethal_source = "friendly_explosion"
			other.life = 0.0
	z.lethal_source = "runner_soot"
	z.life = 0.0
	world.effect.emit("runner_soot", z.bounds(world.lawn).get_center(), Vector2(150, 135), 0.6)
	return true

static func _vault(z: MintZombie, world, _delta: float) -> bool:
	if z.action_at >= 0.0:
		if z.jump_pause_at >= 0.0:
			z.action_at += world.now - z.jump_pause_at
			z.jump_pause_at = -1.0
		var progress := minf(1.0, (world.now - z.action_at) / float(world.t.POLE_VAULT_JUMP_TIME))
		if z.jump_barred:
			# Reach the shell near the apex, then let the normal vault cels
			# finish descending on the approach side without crossing it.
			var short_x := lerpf(z.jump_origin, z.jump_target, smoothstep(0.0, 0.54, progress))
			z.x = minf(z.x, short_x)
		else:
			var next_x := lerpf(z.jump_origin, z.jump_target, progress)
			var stop_x := -INF
			for p: MintPlant in world.plants_in_row(z.row):
				var edge := p.bounds.end.x - 1.0
				if p.blocks_vault() and next_x <= edge and edge <= z.x:
					stop_x = maxf(stop_x, edge)
			if stop_x > -INF:
				# An adjacent tall nut or one planted mid-vault can also
				# intercept the remaining sweep without a backward snap.
				z.jump_barred = true
				z.jump_target = stop_x
				z.x = stop_x
			else:
				z.x = next_x
		if progress >= 1.0:
			z.action_at = -1.0
			if z.jump_barred:
				z.jumps_left = 0
				z.upgraded = true
				z.speed = world.t.ZOMBIE_SPEED
				z.last_bite = world.now
				z.jump_barred = false
				# Feed at the obstacle that interrupted the trajectory.
				# When two cells are adjacent the body can still overlap old bait.
				var body := z.bounds(world.lawn)
				var nut: MintPlant
				for p: MintPlant in world.plants_in_row(z.row):
					if p.blocks_vault() and body.intersects(p.bounds) and p.bounds.get_center().x < z.center_x():
						if nut == null or p.bounds.end.x > nut.bounds.end.x: nut = p
				if nut != null:
					_walk(z, world, 0.0, [], [nut])
				# A displaced arc can land clear of the nut. The jump already
				# consumed this tick; start ground movement on the next one.
				return true
			z.jumps_left = maxi(0, z.jumps_left - 1)
			if z.jumps_left <= 0:
				z.upgraded = true
				z.speed = world.t.ZOMBIE_SPEED
		return true
	if z.upgraded:
		if z.blocked != null and z.blocked.blocks_vault() and z.bounds(world.lawn).intersects(z.blocked.bounds):
			_walk(z, world, 0.0, [], [z.blocked])
			return true
		return false
	var target: MintPlant
	for p: MintPlant in world.plants_in_row(z.row):
		if p.bounds.get_center().x < z.center_x() and floorf(z.x) - p.bounds.end.x <= 20:
			if target == null or p.bounds.end.x > target.bounds.end.x: target = p
	if target == null: return false
	z.action_at = world.now
	z.jump_origin = z.x
	z.jump_barred = target.blocks_vault()
	z.jump_target = minf(z.x, target.bounds.end.x - 1.0) if z.jump_barred else target.bounds.position.x - z.width - 5
	world.pole_vault_jumped.emit(z, z.jump_barred)
	return true

static func _hammer(z: MintZombie, world, touching: Array[MintPlant]) -> bool:
	if not z.upgraded and z.life <= z.max_life * float(world.t.GARGANTUAR_THROW_HEALTH_RATIO):
		z.upgraded = true
		var imp: MintZombie = world.add_zombie(z.row, "imp", false)
		imp.max_life = maxi(1, int(z.max_life * 0.01))
		imp.life = imp.max_life
		imp.speed = float(world.t.ZOMBIE_SPEED * world.t.IMP_SPEED_MULTIPLIER)
		imp.bite = world.t.ZOMBIE_ATTACK_DAMAGE
		imp.bounty = false
		imp.reward_multiplier = 1.0
		var raw_x: float = z.x - world.lawn.tile_size.x * world.t.GARGANTUAR_THROW_DISTANCE
		var has_mower: bool = world.mowers.any(func(m: Dictionary) -> bool: return not bool(m.get("used", false)) and int(m.get("row", -1)) == z.row)
		if raw_x <= world.lawn.origin.x and not has_mower:
			imp.x = world.lawn.origin.x
			world.imp_thrown.emit(z, imp)
			world.intruder = imp
			world.done = true
			world.battle_finished.emit(false)
			return true
		imp.x = maxf(world.lawn.origin.x + 2.0, raw_x)
		world.imp_thrown.emit(z, imp)
	if touching.is_empty():
		var ally := _touching_hypno_ally(z, world)
		if ally != null:
			if z.action_at < 0.0: z.action_at = world.now
			z.blocked = null
			z.stack_exempt = true
			z.attacking = true
			if world.now - z.action_at >= world.t.GARGANTUAR_HAMMER_TIME:
				ally.life = 0.0
				var ab := ally.bounds(world.lawn)
				world.effect.emit("airdrop_dust", Vector2(ab.get_center().x, ab.end.y - 1.0), Vector2(100, 27), 0.42)
				z.action_at = -1.0
			return true
		z.action_at = -1.0
		return false
	touching.sort_custom(func(a: MintPlant, b: MintPlant) -> bool: return a.bounds.get_center().x > b.bounds.get_center().x)
	var target := touching[0]
	if target != z.blocked or z.action_at < 0.0: z.action_at = world.now
	z.blocked = target
	z.stack_exempt = true
	z.attacking = true
	if world.now - z.action_at >= world.t.GARGANTUAR_HAMMER_TIME:
		var destroyed := target.destroy_by_enemy(world.now)
		world.hammer_contact.emit(z, target, destroyed)
		z.action_at = -1.0
		z.blocked = null
	return true

static func dancer_spawn_x(requested_x: float, world) -> float:
	return maxf(requested_x, world.lawn.origin.x + world.lawn.tile_size.x)

static func add_dancer(boss: MintZombie, slot: String, world) -> MintZombie:
	var offset: Vector2i = DANCE_SLOTS[slot]
	var dancer: MintZombie = world.add_zombie(boss.row + offset.y, "backup_dancer", false)
	# A summon must approach the house on foot, not bypass the loss line.
	dancer.x = dancer_spawn_x(boss.x + offset.x, world)
	dancer.max_life = maxi(1, int(boss.max_life * 0.5))
	dancer.life = dancer.max_life
	dancer.bite = boss.bite
	dancer.coin = 5
	dancer.boss = true
	dancer.speed = float(world.t.ZOMBIE_SPEED * world.t.BACKUP_DANCER_SPEED_MULTIPLIER)
	boss.followers[slot] = dancer
	return dancer

static func _clear_writer_control(z: MintZombie) -> void:
	z.freeze_until = 0.0
	z.cold_freeze_until = 0.0
	z.butter_until = 0.0
	z.stun_until = 0.0
	z.slow_until = 0.0
	z.slow = 0.0
	z.corrosion_until = 0.0
	z.corrosion_bonus = 0.0

static func _touching_hypno_ally(z: MintZombie, world) -> MintZombie:
	var body := z.bounds(world.lawn)
	var chosen: MintZombie
	for other: MintZombie in world.zombies:
		if not other.hypnotized or other.life <= 0.0 or other.row != z.row: continue
		if body.intersects(other.bounds(world.lawn)):
			if chosen == null or absf(other.center_x() - z.center_x()) < absf(chosen.center_x() - z.center_x()):
				chosen = other
	return chosen

static func _update_hypnotized(z: MintZombie, world, delta: float) -> void:
	var now: float = world.now
	var t: Dictionary = world.t
	if z.id == "newspaper" and not z.upgraded:
		if z.action_at < 0.0 and z.life <= z.max_life * float(t.NEWSPAPER_BREAK_HEALTH_RATIO):
			z.action_at = now
			world.effect.emit("newspaper_shard", z.bounds(world.lawn).get_center(), Vector2(64, 55), 0.5)
		if z.action_at >= 0.0:
			z.attacking = false
			if now - z.action_at < float(t.NEWSPAPER_SURPRISE_TIME): return
			z.upgraded = true
			z.action_at = -1.0
			z.speed *= float(t.NEWSPAPER_RAGE_MULTIPLIER)
			z.bite_interval = floorf(z.bite_interval / float(t.NEWSPAPER_RAGE_MULTIPLIER))
	var body := z.bounds(world.lawn)
	var foe: MintZombie
	for other: MintZombie in world.targets():
		if other.row != z.row or other.id == "winged": continue
		if body.intersects(other.bounds(world.lawn)):
			if foe == null or other.center_x() < foe.center_x():
				foe = other
	if foe != null:
		z.attacking = true
		if now - z.last_bite >= z.bite_interval:
			if world.hit(foe, z.bite, "hypno"):
				z.visual_bite_at = now
				z.visual_bite_count += 1
				world.plant_bitten.emit(null, z)
			z.last_bite = now
		return
	z.attacking = false
	var new_x := z.x + z.speed * delta
	for other: MintZombie in world.targets():
		if other.row != z.row or other.id == "winged": continue
		var ob := other.bounds(world.lawn)
		var edge := ob.position.x - z.width + 1.0
		if floorf(z.x) <= edge and edge <= new_x:
			new_x = minf(edge, new_x)
	z.x = new_x
	if z.x >= float(t.WINDOW_WIDTH) + 24.0:
		z.mining = "escaped"
		z.life = 0.0

static func _can_start_writer_edit(z: MintZombie, world) -> bool:
	if not world.endless: return true
	if world.writer_busy(): return false
	return world.now >= z.action_end

static func _start_edit(z: MintZombie, world, row: int, col: int) -> void:
	_clear_writer_control(z)
	z.action_at = world.now
	z.action_row = row
	z.action_col = col
	z.writer_erased = false
	z.blocked = null
	z.attacking = false
	if row >= 0 and col < 0: z.row_edited = true

static func _writer_edit(z: MintZombie, world) -> void:
	_clear_writer_control(z)
	var since: float = world.now - z.action_at
	var write: float = world.t.WRITER_WRITE_TIME
	var commit: float = write + world.t.WRITER_INK_TIME
	if z.action_row < 0:
		if since >= write:
			z.action_at = -1.0
			if world.endless: z.action_end = world.now + 2800.0
		return
	if not z.writer_erased and since >= commit:
		z.writer_erased = true
		for p: MintPlant in world.plants.values():
			if p.cell.y == z.action_row and (z.action_col < 0 or p.cell.x == z.action_col):
				if p.destroy_by_enemy(world.now):
					world.writer_cut.emit(p, z.action_at + commit)
	if since >= commit + world.t.WRITER_CRUMBLE_TIME:
		z.action_at = -1.0
		z.last_bite = world.now
		if world.endless: z.action_end = world.now + 2800.0

static func _writer_after_walk(z: MintZombie, world) -> void:
	var body := z.bounds(world.lawn)
	var reached: bool = z.next_write_col >= 0 and z.center_x() <= (
		world.lawn.origin.x + floorf(world.lawn.tile_size.x * 0.5) + z.next_write_col * world.lawn.tile_size.x)
	if reached: z.next_write_col -= 1
	var living: Array[MintPlant] = []
	for p: MintPlant in world.plants.values():
		if not p.enemy_targetable(): continue
		if not z.row_edited and p.cell.y == z.row and body.intersects(p.bounds):
			if _can_start_writer_edit(z, world):
				_start_edit(z, world, z.row, -1)
				return
		living.append(p)
	if reached and _can_start_writer_edit(z, world):
		if living.is_empty(): _start_edit(z, world, -1, -1)
		else:
			var target := living[world.run.rng.randi_range(0, living.size() - 1)]
			_start_edit(z, world, target.cell.y, target.cell.x)

