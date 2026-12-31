extends RefCounted
class_name MintPlantActions

const STAR_DIRECTIONS := [Vector2.LEFT, Vector2.UP, Vector2.DOWN, Vector2(0.7071, -0.7071), Vector2(0.7071, 0.7071)]
const DENSE_FOG_RANGE_BONUS := [0.0, 0.2, 0.4, 0.6, 1.0]

static func update(p: MintPlant, world, delta: float) -> void:
	var now: float = world.now
	var t: Dictionary = world.t
	var run: MintRun = world.run
	var center := p.bounds.get_center()
	if now >= p.regen_at and p.health < p.max_health:
		p.health = minf(p.max_health, p.health + p.max_health * float(run.passive_value("regenerative_tissue")) * delta)
	match p.id:
		"peashooter": _pea(p, world)
		"sunflower":
			var interval := maxf(1000, float(t.SUNFLOWER_PRODUCE_INTERVAL) - float(run.passive_value("sun_blessing")) * 1000)
			# Each millisecond under fertilizer advances one extra millisecond,
			# including the part of a tick before expiry. Keep the next normal interval.
			var tick_ms := delta * 1000.0
			p.ready_at -= clampf(p.fertilizer_until - (now - tick_ms), 0.0, tick_ms)
			var count := 2 if run.has_passive("twin_sunflower") else 1
			p.art = "sunflower_twin" if count == 2 else p.id
			while now + 0.001 >= p.ready_at:
				for i in count:
					if world.events != null and world.events.should_drop_gold_coin():
						world.drop_sunflower_coin(Vector2(center.x + 18 + i * 15, p.bounds.position.y + 12))
					else:
						world.spawn_sun(Vector2(center.x + 18 + i * 15, p.bounds.position.y + 24), p.bounds.position.y - 8 - i * 5)
				p.ready_at += interval / world.sunflower_rate()
			if run.is_projectile_plant(p.id): _sunflower_seed_barrage(p, world)
			var latte := float(run.passive_value("latte_coffee"))
			if latte > 0.0:
				for other: MintPlant in world.plants.values():
					if other.id == "coffee_shroom" and other.health > 0.0 and other.health < other.max_health \
						and absi(other.cell.x - p.cell.x) <= 1 and absi(other.cell.y - p.cell.y) <= 1:
						other.health = minf(other.max_health, other.health + latte * delta)
						if now - other.latte_heal_fx_at >= 1200.0:
							other.latte_heal_fx_at = now
		"wallnut":
			p.tall_wallnut = run.has_passive("tall_wallnut")
			p.art = "wallnut_thorn" if run.has_passive("thorn_nut") else p.id
		"squash": _squash(p, world)
		"cherry_bomb": _cherry(p, world)
		"potato_mine": _mine(p, world)
		"chomper": _chomper(p, world)
		"jalapeno": _jalapeno(p, world)
		"starfruit": _star(p, world)
		"corn_thrower": _corn(p, world)
		"watermelon": _watermelon(p, world)
		"coffee_shroom": _coffee_shroom(p, world, delta)
		"spikeweed":
			while p.ready_at <= minf(now, p.expiry) + 0.001:
				for z: MintZombie in world.targets():
					if z.row == p.cell.y and p.bounds.intersects(z.bounds(world.lawn)) and world.hit(z, p.direct_damage(40.0), "spikeweed"):
						world.spikeweed_hit.emit(p, z)
				p.ready_at += 1000
			if now + 0.001 >= p.expiry: p.health = 0

static func _sunflower_seed_barrage(p: MintPlant, world) -> void:
	# Sunflower seeds use the pea's unmodified base time and damage, not pea-only buffs.
	var twin_mult := 2.0 if world.run.has_passive("twin_sunflower") else 1.0
	var interval := float(world.t.PLANT_ATTACK_INTERVAL) / (3.0 * twin_mult * p.projectile_attack_rate(_last_stand_attack_bonus(world)))
	if world.now - p.last_shot + 0.001 < interval: return
	var center := p.bounds.get_center()
	for z: MintZombie in world.targets():
		if z.row != p.cell.y or z.center_x() <= center.x: continue
		var source_y: float = world.lawn.origin.y + p.cell.y * world.lawn.tile_size.y + 33.0
		var ratio := float(world.run.passive_value("sunflower_seed_barrage"))
		var shot := MintProjectile.new(Vector2(p.bounds.end.x - 2.0, source_y), p.cell.y, p.direct_damage(float(world.t.BULLET_DAMAGE) * ratio), p)
		shot.type = "sunflower_seed"
		world.projectiles.append(shot)
		p.last_shot = world.now
		world.plant_fired.emit(p)
		var released: Array[MintProjectile] = [shot]
		world.plant_release.emit(p, released)
		return

static func _fertilizer_attack_bonus(p: MintPlant, now: float) -> float:
	return 1.0 if now < p.fertilizer_until else 0.0

static func _last_stand_attack_bonus(world) -> float:
	return float(world.run.passive_value("last_stand")) if world.last_stand_active() else 0.0

static func _pea(p: MintPlant, world) -> void:
	var run: MintRun = world.run
	var t: Dictionary = world.t
	var rows: Array[int] = [p.cell.y]
	if p.has_bonus("threepeater", run):
		rows = world.lawn.nearby_rows(p.cell.y)
	var rear_damage: float = run.passive_value("split_pea")
	if rear_damage <= 0.0 and "split_pea" in p.bonus_passives:
		rear_damage = float(t.BULLET_DAMAGE)
	var count := 4 if p.has_bonus("gatling_pea", run) else (2 if p.has_bonus("double_pea", run) else 1)
	p.art = "peashooter" + ("_threepeater" if rows.size() > 1 else "") + ("_gatling" if count == 4 else ("_double" if count == 2 else "")) + ("_split" if rear_damage > 0 else "")
	var first_lane := -1
	var rear := false
	var center := p.bounds.get_center().x
	for z: MintZombie in world.zombies:
		if z.row not in rows or not z.targetable(): continue
		if z.center_x() > center and (first_lane < 0 or z.row < first_lane):
			first_lane = z.row
		if rear_damage > 0.0 and z.row == p.cell.y and z.center_x() < center: rear = true
		if first_lane == rows[0] and (rear_damage <= 0.0 or rear): break
	if first_lane < 0 and not rear:
		if p.absent_since < 0.0: p.absent_since = world.now
		elif world.now - p.absent_since >= t.PEA_CHARGE_DELAY: p.charged = true
		return
	p.absent_since = -1.0
	var bonus := 0.0
	var pod := float(run.passive_value("pea_pod"))
	if pod != 0.0:
		for other: MintPlant in world.plants.values():
			if other.health > 0 and other.id == p.id: bonus += pod
	var behind: MintPlant = world.plants.get(p.cell + Vector2i.LEFT)
	if behind != null and behind.health > 0.0 and behind.id == "sunflower":
		bonus += float(run.passive_value("princess_knight"))
	bonus += _last_stand_attack_bonus(world)
	bonus += float(run.passive_value("sharpshooter"))
	var rate := p.projectile_attack_rate(bonus + _fertilizer_attack_bonus(p, world.now))
	run.achievement_stats["peak_pea_rate"] = maxf(float(run.achievement_stats.get("peak_pea_rate", 1.0)), rate)
	var interval: float = t.PLANT_ATTACK_INTERVAL / rate
	var fronts: bool = first_lane >= 0 and world.now - p.last_shot >= interval
	rear = rear and world.now - p.last_rear >= interval
	if not fronts and not rear: return
	var multiplier := 1.0
	if p.charged:
		multiplier += float(run.passive_value("charge_shot"))
		p.charged = false
	var first_shot: int = world.projectiles.size()
	if fronts:
		for lane in rows:
			for shot in count:
				# Charge belongs to one pea, not the whole volley or a shot into an empty lane.
				var bonus_damage := multiplier if lane == first_lane and shot == 0 else 1.0
				_make_pea(p, world, p.bounds.end.x - 2 - shot * 10, lane, p.direct_damage(float(t.BULLET_DAMAGE), 0.0, bonus_damage), 1)
		multiplier = 1.0
		p.last_shot = world.now
	if rear:
		_make_pea(p, world, p.bounds.position.x + 3, p.cell.y, p.direct_damage(rear_damage, 0.0, multiplier), -1)
		p.last_rear = world.now
	world.plant_release.emit(p, world.projectiles.slice(first_shot))
	world.plant_fired.emit(p)

static func _make_pea(p: MintPlant, world, x: float, lane: int, damage: float, heading: int) -> void:
	var run: MintRun = world.run
	var source_y: float = world.lawn.origin.y + p.cell.y * world.lawn.tile_size.y + 21
	if run.rng.randf() < float(run.passive_value("pea_critical")): damage *= 2.0
	var shot := MintProjectile.new(Vector2(x, source_y), lane, damage, p)
	shot.goal_y = world.lawn.origin.y + lane * world.lawn.tile_size.y + 21
	shot.heading = heading
	shot.speed_scale = 1.0 + float(run.passive_value("supersonic_pea"))
	shot.pierce = int(run.passive_value("piercing_pea"))
	if p.has_bonus("ice_fire", run):
		shot.element = "fire" if p.element_index % 2 == 0 else "ice"
		p.element_index += 1
	elif p.has_bonus("fire_pea", run): shot.element = "fire"
	elif p.has_bonus("ice_pea", run): shot.element = "ice"
	shot.slow = run.passive_value("ice_pea") if run.has_passive("ice_pea") else (0.5 if "ice_pea" in p.bonus_passives or "ice_fire" in p.bonus_passives else 0.0)
	world.projectiles.append(shot)

static func squash_candidates(p: MintPlant, world) -> Array[MintZombie]:
	var candidates: Array[MintZombie] = []
	var center := p.bounds.get_center()
	var distance: float = world.t.SQUASH_TRIGGER_RANGE
	for z: MintZombie in world.targets():
		if z.id == "winged": continue
		if z.row == p.cell.y and z.x + z.width >= p.bounds.position.x - distance and z.x <= p.bounds.end.x + distance:
			candidates.append(z)
	candidates.sort_custom(func(a: MintZombie, b: MintZombie) -> bool: return absf(a.center_x() - center.x) < absf(b.center_x() - center.x))
	return candidates

static func _squash(p: MintPlant, world) -> void:
	if world.now < p.ready_at: return
	# Presentation may sample the same moving target in flight. Damage
	# still resolves against a fresh list only on the landing tick.
	if p.state_at >= 0.0 and world.now-p.state_at < world.t.SQUASH_ATTACK_DELAY: return
	var candidates := squash_candidates(p,world)
	var center := p.bounds.get_center()
	if p.state_at < 0.0:
		if not candidates.is_empty():
			p.state_at = world.now
			p.attack_x = candidates[0].center_x()
			world.plant_fired.emit(p)
		return
	var landing := p.attack_x
	var footprint: Array[Rect2] = []
	if not candidates.is_empty():
		landing = candidates[0].center_x()
		var impact_col: int = world.lawn.cell_at(Vector2(candidates[0].center_x(), center.y)).x
		var wide: bool = world.run.has_passive("big_squash")
		var cell := Vector2i(impact_col, p.cell.y)
		if wide and world.lawn.contains(cell): footprint.append(world.lawn.cell_rect(cell))
		var heavy_mult := 1.0 + float(world.run.passive_value("heavy_squash"))
		var sq_dmg := p.direct_damage(float(world.t.ZOMBIE_MAX_HEALTH * world.t.SQUASH_DAMAGE_MULTIPLIER), 0.0, heavy_mult)
		for z in candidates:
			var same_cell: bool = world.lawn.cell_at(Vector2(z.center_x(), center.y)).x == impact_col
			if z == candidates[0] or (same_cell and wide):
				world.hit(z, sq_dmg, p.id)
	var stun_sec := float(world.run.passive_value("local_quake"))
	if stun_sec > 0.0:
		var qcell: Vector2i = world.lawn.cell_at(Vector2(landing, center.y))
		if not world.lawn.contains(qcell): qcell = p.cell
		var quake_area: Rect2 = world.lawn.clipped_area(qcell, Vector2i.ONE)
		for z: MintZombie in world.targets():
			if z.boss or z.id == "winged" or z.life <= 0.0: continue
			if world.lawn.hits_area(z, quake_area):
				z.stun_until = maxf(z.stun_until, world.now + stun_sec * 1000.0)
				z.freeze_until = maxf(z.freeze_until, z.stun_until)
				z.attacking = false
	world.plant_impact.emit("squash", p, Vector2(landing, p.bounds.end.y + 3), footprint, float(world.t.SQUASH_IMPACT_DURATION))
	if world.run.has_passive("homing_squash"):
		p.state_at = -1.0
		p.ready_at = world.now + 500.0
	else: p.health = 0

static func _cherry(p: MintPlant, world) -> void:
	var run: MintRun = world.run
	if p.state == "second_blast" and world.now < p.ready_at: return
	var area: Rect2 = Rect2(0, 0, world.t.WINDOW_WIDTH, world.t.WINDOW_HEIGHT) if run.has_passive("cherry_nuke") else world.lawn.clipped_area(p.cell, Vector2i.ONE)
	var damage := p.second_blast_damage
	# Older v5 timers lack the snapshot. Only those need the previous live calculation.
	if p.state != "second_blast" or damage < 0.0:
		damage = p.direct_damage(float(world.t.ZOMBIE_MAX_HEALTH * world.t.CHERRY_BOMB_DAMAGE_MULTIPLIER), 0.0, 1.0 + float(run.passive_value("imported_cherry")))
		if run.has_passive("mini_cherry"): damage *= 0.5
		if run.has_passive("cherry_nuke"): damage *= 2.0
		if p.state == "second_blast": damage *= float(run.passive_value("second_blast"))
	var kills := 0
	for z: MintZombie in world.targets():
		if world.lawn.hits_area(z, area):
			var alive_before := z.life > 0.0
			world.hit(z, damage, p.id)
			if alive_before and z.life <= 0.0: kills += 1
	if kills > int(run.achievement_stats.get("max_cherry_kills", 0)):
		run.achievement_stats["max_cherry_kills"] = kills
	var footprint: Array[Rect2] = [area]
	world.plant_impact.emit("cherry", p, Vector2(p.bounds.get_center().x, p.bounds.end.y + 3), footprint, float(world.t.CHERRY_EXPLOSION_DURATION))
	if p.state != "second_blast" and run.has_passive("second_blast"):
		p.second_blast_damage = damage * float(run.passive_value("second_blast"))
		p.state = "second_blast"
		p.ready_at = world.now + 1000.0
		p.health = 1.0
	else: p.health = 0.0

static func explode_wallnut(p: MintPlant, world) -> void:
	if p.id != "wallnut" or not world.run.has_passive("explosive_wallnut"): return
	var lawn: MintLawn = world.lawn
	var areas: Array[Rect2] = [lawn.cell_rect(p.cell)]
	var damage := float(world.t.ZOMBIE_MAX_HEALTH * world.t.CHERRY_BOMB_DAMAGE_MULTIPLIER) * float(world.run.passive_value("explosive_wallnut")) * 0.25
	for z: MintZombie in world.targets():
		if z.id == "winged" or z.row != p.cell.y: continue
		if areas.any(func(area: Rect2) -> bool: return area.intersects(z.bounds(lawn))):
			world.hit(z, damage, "potato_mine")
	world.plant_impact.emit("nut_blast", p, Vector2(p.bounds.get_center().x, p.bounds.end.y + 3), areas, float(world.t.POTATO_EXPLOSION_DURATION))

static func mine_ready_at(world) -> float:
	return maxf(world.now, world.now + float(world.t.POTATO_MINE_ARM_DELAY) - float(world.run.passive_value("potato_fertilizer")) * 1000.0)

static func _mine(p: MintPlant, world) -> void:
	var was_buried := p.art == "potato_mine_buried"
	var armed: bool = world.now >= p.ready_at
	p.art = p.id if armed else "potato_mine_buried"
	p.blocks = not (armed and world.run.has_passive("underground_ambush"))
	if armed and was_buried:
		world.potato_armed.emit(p)
	if not armed: return
	var areas: Array[Rect2] = []
	var lawn: MintLawn = world.lawn
	match int(world.run.passive_value("high_risk_mine")):
		1:
			areas.append(lawn.cell_rect(p.cell).merge(lawn.cell_rect(Vector2i(maxi(0, p.cell.x - 1), p.cell.y))))
		2: areas.append(lawn.clipped_area(p.cell, Vector2i(1, 0)))
		4:
			areas.append(lawn.clipped_area(p.cell, Vector2i(1, 0)))
			areas.append(lawn.clipped_area(p.cell, Vector2i(0, 1)))
		9: areas.append(lawn.clipped_area(p.cell, Vector2i.ONE))
		_: areas.append(lawn.cell_rect(p.cell))
	var exploded := false
	for z: MintZombie in world.zombies:
		if z.id == "winged" or not z.targetable(p.id): continue
		if areas.any(func(area: Rect2) -> bool: return lawn.hits_area(z, area)):
			world.hit(z, p.direct_damage(float(world.t.ZOMBIE_MAX_HEALTH * world.t.POTATO_MINE_DAMAGE_MULTIPLIER)), p.id)
			exploded = true
	if not exploded: return
	var duration := float(world.t.POTATO_EXPLOSION_DURATION)
	if world.run.has_passive("potato_regrowth"):
		# Retain the existing plant and its health. Restart the very same
		# planting maturity clock, with only the current explosion window
		# as a floor when fertilizer would make maturity instantaneous.
		p.state_at = world.now
		p.ready_at = maxf(mine_ready_at(world), world.now + duration)
		p.art = "potato_mine_buried"
		p.blocks = true
	else:
		p.health = 0.0
	world.plant_impact.emit("mine", p, Vector2(p.bounds.get_center().x, p.bounds.end.y + 3), areas, duration)
	if world.run.has_passive("potato_chain"):
		for other: MintPlant in world.plants.values():
			if other != p and other.id == p.id and absi(other.cell.x - p.cell.x) <= 1 and absi(other.cell.y - p.cell.y) <= 1:
				# A mine which just exploded must complete that animation
				# before another mine can accelerate its new planting cycle.
				if other.health <= 0.0 or (other.state_at >= 0.0 and world.now < other.state_at + duration): continue
				# Resolve even a neighbor that was already visited earlier in this tick.
				# Mark it ready first so a chain cannot revisit the same buried mine.
				if other.ready_at > world.now:
					other.ready_at = world.now
					_mine(other, world)

static func _chomper(p: MintPlant, world) -> void:
	var dual := p.has_bonus("double_chomper", world.run)
	_chomper_mouth(p, world, false, dual)
	if dual: _chomper_mouth(p, world, true, true)

# The ordinary mouth keeps its original front reach/overlap geometry. A
# double chomper partitions the lane by center; front owns the exact middle.
# Both select legal prey before capping; an ineligible Boss never uses a slot.
const CHOMP_EXTEND_MS := 240.0
const CHOMP_RETURN_MS := 180.0
const CHOMP_HOME := 37.0

static func _chomp_legal(p: MintPlant, z: MintZombie, reach: float, rear: bool, dual: bool, pressure: bool) -> bool:
	if not z.targetable() or z.row != p.cell.y or z.id == "winged": return false
	var offset := z.center_x() - p.bounds.get_center().x
	if dual:
		if (rear and offset >= 0.0) or (not rear and offset < 0.0): return false
		if absf(offset) > reach: return false
	else:
		if offset > reach: return false
		if pressure and z.center_x() < p.bounds.position.x: return false
		if not pressure and z.x + z.width < p.bounds.position.x: return false
	return pressure or not z.boss

static func _chomp_set_sweep(plant: MintPlant, rear: bool, value: Dictionary) -> void:
	if rear: plant.rear_chomp_sweep = value
	else: plant.front_chomp_sweep = value

static func _chomp_advance_sweep(p: MintPlant, world, rear: bool, dual: bool, sweep: Dictionary) -> void:
	var center := p.bounds.get_center().x
	var facing := -1.0 if rear else 1.0
	var age: float = world.now - float(sweep.start)
	var pressure: bool = sweep.pressure
	var reach: float = sweep.reach
	if not bool(sweep.out_done):
		var remaining: Array[MintZombie] = []
		for z: MintZombie in world.targets():
			if z.get_instance_id() in sweep.targets and _chomp_legal(p, z, reach, rear, dual, pressure):
				remaining.append(z)
				# Track a selected target moving slightly farther while the
				# mouth is outbound, but never expand beyond the legal range.
				sweep.far = minf(reach, maxf(float(sweep.far), (z.center_x()-center)*facing))
		remaining.sort_custom(func(a: MintZombie, b: MintZombie) -> bool:
			return (a.center_x()-center)*facing < (b.center_x()-center)*facing)
		var progress := clampf(age / CHOMP_EXTEND_MS, 0.0, 1.0)
		var distance := lerpf(CHOMP_HOME, float(sweep.far), smoothstep(0.0,1.0,progress))
		# All hit timing belongs exclusively to the outward crossing.
		# Consume only the locked legal target IDs as the head reaches them.
		for z: MintZombie in remaining:
			var offset := (z.center_x()-center)*facing
			if offset > distance: continue
			if not _chomp_legal(p,z,reach,rear,dual,pressure): continue
			sweep.targets.erase(z.get_instance_id())
			sweep.mouth_x = center + facing * maxf(CHOMP_HOME, offset)
			if pressure:
				if not world.hit(z,float(sweep.damage),"plant",p): continue
				if rear:
					world.rear_chomper_bite.emit(p,null)
					var hits: Array[MintZombie] = [z]
					world.rear_chomper_pressure.emit(p,hits)
				else:
					world.chomper_bite.emit(p,null)
					var hits: Array[MintZombie] = [z]
					world.chomper_pressure.emit(p,hits)
			else:
				z.life = 0.0
				z.lethal_source = "chomper"
				if not bool(sweep.ate):
					sweep.ate = true
					var deadline := float(sweep.start) + maxf(1000.0,float(world.t.CHOMPER_DIGEST_TIME)-float(world.run.passive_value("digestive_tablet"))*1000.0)
					if rear:
						p.rear_chomp_state = "digesting"
						p.rear_chomp_ready_at = deadline
					else:
						p.front_ate_plant = false
						p.state = "digesting"
						p.ready_at = deadline
						p.art = p.id if dual else "chomper_full"
					world.plant_fired.emit(p)
				if rear: world.rear_chomper_bite.emit(p,z)
				else: world.chomper_bite.emit(p,z)
		sweep.mouth_x = center + facing * distance
		if progress >= 1.0:
			sweep.out_done = true
			# Invalid, removed or out-of-range targets were not eaten. No
			# replacement targets, nor any damage on the return path.
			sweep.targets.clear()
	if age >= CHOMP_EXTEND_MS:
		var retract := clampf((age-CHOMP_EXTEND_MS)/CHOMP_RETURN_MS,0.0,1.0)
		sweep.mouth_x = center + facing * lerpf(float(sweep.far),CHOMP_HOME,smoothstep(0.0,1.0,retract))
	if age >= CHOMP_EXTEND_MS + CHOMP_RETURN_MS:
		_chomp_set_sweep(p,rear,{})

static func _chomper_mouth(p: MintPlant, world, rear: bool, dual: bool) -> void:
	var active: Dictionary = p.rear_chomp_sweep if rear else p.front_chomp_sweep
	if not active.is_empty():
		_chomp_advance_sweep(p,world,rear,dual,active)
		return
	var run: MintRun = world.run
	var state: String = p.rear_chomp_state if rear else p.state
	var ready: float = p.rear_chomp_ready_at if rear else p.ready_at
	if state == "digesting" and world.now >= ready:
		state = "swallowing"
		ready = world.now + world.t.CHOMPER_SWALLOW_DURATION
	elif state == "swallowing" and world.now >= ready:
		state = ""
		if not rear: p.front_ate_plant = false
	var chew: float = run.passive_value("slow_chew")
	var consumed: Array[MintZombie] = []
	var chewed: Array[MintZombie] = []
	if (chew > 0.0 and world.now >= ready) or (chew == 0.0 and state == ""):
		var center := p.bounds.get_center().x
		var limit := 1 + int(run.passive_value("big_chomper"))
		var extra_range: float = float(run.passive_value("long_neck_chomper")) * world.lawn.tile_size.x
		var reach: float = world.t.CHOMPER_ATTACK_RANGE + extra_range
		var candidates: Array[MintZombie] = []
		for z: MintZombie in world.targets():
			if _chomp_legal(p,z,reach,rear,dual,chew>0.0): candidates.append(z)
		candidates.sort_custom(func(a: MintZombie, b: MintZombie) -> bool:
			return a.x + a.width > b.x + b.width if rear else a.x < b.x)
		if extra_range > 0.0 and not candidates.is_empty():
			var selected: Array[MintZombie] = []
			for z in candidates:
				if selected.size() >= limit: break
				selected.append(z)
			var facing := -1.0 if rear else 1.0
			var far := 0.0
			var target_ids: Array[int] = []
			for z in selected:
				far = maxf(far,(z.center_x()-center)*facing)
				target_ids.append(z.get_instance_id())
			# Adjacent targets retain their exact old quick bite animation.
			# Further targets use the new timed neck extension and return.
			if far > world.lawn.tile_size.x:
				var sweep := {"start":world.now,"far":far,"reach":reach,"targets":target_ids,
					"pressure":chew>0.0,"damage":p.direct_damage(chew),"ate":false,"out_done":false,
					"mouth_x":center+facing*CHOMP_HOME}
				_chomp_set_sweep(p,rear,sweep)
				if rear:
					p.rear_chomp_state = state
					p.rear_chomp_ready_at = world.now+2000.0 if chew>0.0 else ready
					p.rear_chomp_bite_at = world.now
					p.rear_chomp_pressure = chew>0.0
				else:
					p.state = state
					p.ready_at = world.now+2000.0 if chew>0.0 else ready
					p.front_chomp_bite_at = world.now
					p.front_chomp_pressure = chew>0.0
				_chomp_advance_sweep(p,world,rear,dual,sweep)
				return
		for z: MintZombie in candidates:
			if chewed.size()+consumed.size() >= limit: break
			if not z.targetable(): continue
			if chew > 0.0:
				if world.hit(z, p.direct_damage(chew), "plant", p): chewed.append(z)
			else:
				z.life = 0.0
				z.lethal_source = "chomper"
				consumed.append(z)
		if not chewed.is_empty():
			ready = world.now + 2000.0
		elif not consumed.is_empty():
			if not rear: p.front_ate_plant = false
			state = "digesting"
			# One mouthful has one original digestion deadline, irrespective
			# of how many ordinary zombies were swallowed in this action.
			ready = world.now + maxf(1000.0, float(world.t.CHOMPER_DIGEST_TIME) - float(run.passive_value("digestive_tablet")) * 1000.0)
			world.plant_fired.emit(p)
		elif not rear:
			var vanguard := float(run.passive_value("vanguard_chomp"))
			if vanguard > 0.0:
				var front: MintPlant = world.plants.get(p.cell + Vector2i.RIGHT)
				if front != null and front != p and front.health > 0.0 and front.id not in ["cherry_bomb", "jalapeno", "spikeweed"] and not (front.id == "squash" and front.state_at >= 0.0):
					var before_hp := front.health
					var gain := front.max_health * vanguard
					front.health = 0.0
					front.enemy_death = true
					front._record_thorn_loss(before_hp)
					p.max_health += gain
					p.base_health += gain
					p.health_base_amount += gain
					p.health += gain
					if chew > 0.0:
						ready = world.now + 2000.0
					else:
						state = "digesting"
						ready = world.now + maxf(1000.0, float(world.t.CHOMPER_DIGEST_TIME) - float(run.passive_value("digestive_tablet")) * 1000.0)
					p.state = state
					p.ready_at = ready
					p.front_ate_plant = state == "digesting"
					p.art = "chomper_full" if not dual and state != "" else p.id
					p.front_chomp_bite_at = world.now
					p.front_chomp_pressure = false
					world.plant_fired.emit(p)
					world.chomper_bite.emit(p, null)
					return
	if rear:
		p.rear_chomp_state = state
		p.rear_chomp_ready_at = ready
	else:
		p.state = state
		p.ready_at = ready
		p.art = "chomper_full" if not dual and state != "" else p.id
	if not consumed.is_empty() or not chewed.is_empty():
		if rear:
			p.rear_chomp_bite_at = world.now
			p.rear_chomp_pressure = consumed.is_empty()
			for prey: MintZombie in consumed: world.rear_chomper_bite.emit(p, prey)
			if consumed.is_empty():
				world.rear_chomper_bite.emit(p, null)
				world.rear_chomper_pressure.emit(p, chewed)
		else:
			p.front_chomp_bite_at = world.now
			p.front_chomp_pressure = consumed.is_empty()
			for prey: MintZombie in consumed: world.chomper_bite.emit(p, prey)
			if consumed.is_empty():
				world.chomper_bite.emit(p, null)
				world.chomper_pressure.emit(p, chewed)

static func _jalapeno(p: MintPlant, world) -> void:
	var run: MintRun = world.run
	var calm := run.has_passive("calm_jalapeno")
	var rows: Array[int] = [p.cell.y]
	if run.has_passive("skyward_pepper"): rows = world.lawn.nearby_rows(p.cell.y)
	var kills := 0
	for z: MintZombie in world.targets():
		if z.row not in rows: continue
		if calm:
			z.cold_freeze_until = maxf(z.cold_freeze_until, world.now + float(run.passive_value("calm_jalapeno")) * 1000.0)
			z.freeze_until = maxf(z.freeze_until, z.cold_freeze_until)
		else:
			var alive_before := z.life > 0.0
			world.hit(z, p.direct_damage(float(world.t.ZOMBIE_MAX_HEALTH * world.t.JALAPENO_DAMAGE_MULTIPLIER), 0.0, 1.0 + float(run.passive_value("jiangxi_jalapeno"))), p.id)
			if alive_before and z.life <= 0.0: kills += 1
	if kills > int(run.achievement_stats.get("max_jalapeno_kills", 0)):
		run.achievement_stats["max_jalapeno_kills"] = kills
	if run.has_passive("pepper_afterheat"):
		for row in rows:
			world.fire_lanes[row] = maxf(world.fire_lanes.get(row, 0.0), world.now + float(run.passive_value("pepper_afterheat")) * 1000.0)
	world.pepper_sweep.emit(p.cell, rows, calm)
	p.health = 0.0

static func _star(p: MintPlant, world) -> void:
	var run: MintRun = world.run
	var t: Dictionary = world.t
	var limit: int = run.passive_value("satellite_orbit")
	var interval: float = float(t.STARFRUIT_ATTACK_INTERVAL) / p.projectile_attack_rate(float(run.passive_value("star_flow")) + _last_stand_attack_bonus(world) + _fertilizer_attack_bonus(p, world.now))
	if world.now - p.last_shot < interval: return
	if limit <= 0 and world.targets().is_empty(): return
	var center := p.bounds.get_center()
	var damage := p.direct_damage(float(t.STARFRUIT_DAMAGE), float(run.passive_value("star_light_boost")))
	var used: Array[int] = []
	var eight_way := run.has_passive("eight_way_star")
	var per_attack := 8 if eight_way else STAR_DIRECTIONS.size()
	var orbit_phase := 0.0
	if limit > 0:
		for shot: MintProjectile in world.projectiles:
			if shot.orbit_owner != p: continue
			if used.is_empty() and eight_way:
				orbit_phase = shot.orbit_angle - _eight_way_slot_angle(shot.orbit_slot, limit)
			used.append(shot.orbit_slot)
	var empty_ring := used.is_empty()
	var count := mini(per_attack, limit - used.size()) if limit > 0 else per_attack
	if count <= 0: return
	var first_shot: int = world.projectiles.size()
	for i in count:
		var shot := MintProjectile.new(center, p.cell.y, damage, p)
		shot.type = "star"
		shot.element = "fire" if run.has_passive("star_fire") else ("ice" if run.has_passive("cold_star") else "star")
		shot.slow = run.passive_value("cold_star")
		if limit > 0:
			var best := -1
			if eight_way and empty_ring:
				best = roundi(float(i * limit) / 8.0)
			else:
				var distance := -1
				for slot in limit:
					if slot in used: continue
					var nearest := limit
					for prior in used: nearest = mini(nearest, mini(posmod(slot - prior, limit), posmod(prior - slot, limit)))
					if nearest > distance:
						distance = nearest
						best = slot
			used.append(best)
			shot.orbit_owner = p
			shot.orbit_slot = best
			shot.orbit_angle = orbit_phase + _eight_way_slot_angle(best, limit) if eight_way else TAU * best / limit
			shot.position += Vector2.from_angle(shot.orbit_angle) * float(t.STAR_ORBIT_RADIUS)
		else:
			var direction: Vector2 = Vector2.from_angle(TAU * i / 8.0) if eight_way else STAR_DIRECTIONS[i]
			shot.position += direction * 14.0
			shot.velocity = direction * float(t.STAR_BULLET_SPEED)
		world.projectiles.append(shot)
	p.last_shot = world.now
	world.plant_release.emit(p, world.projectiles.slice(first_shot))
	world.plant_fired.emit(p)

static func _watermelon(p: MintPlant, world) -> void:
	var interval := 2.0 * float(world.t.PLANT_ATTACK_INTERVAL) / p.projectile_attack_rate(float(world.run.passive_value("watermelon_attack_speed")) + _last_stand_attack_bonus(world) + _fertilizer_attack_bonus(p, world.now))
	if world.now - p.last_shot < interval: return
	var target: MintZombie
	var center := p.bounds.get_center()
	for z: MintZombie in world.targets():
		if z.id == "winged" or z.row != p.cell.y or z.center_x() < p.bounds.position.x: continue
		if target == null or z.center_x() < target.center_x(): target = z
	if target == null: return
	var source := Vector2(center.x + 15.0, p.bounds.position.y + 10.0)
	var speed := float(world.t.BULLET_SPEED)
	var travel := maxf(0.38, (target.center_x() - source.x) / speed)
	var target_x := target.center_x() - (0.0 if target.freeze_until > world.now else target.speed * travel)
	var destination := Vector2(clampf(target_x, world.lawn.rect.position.x, world.lawn.rect.end.x - 0.01), target.bounds(world.lawn).get_center().y)
	var direct_bonus := 1.0 + float(world.run.passive_value("qilin_watermelon"))
	var alloy_bonus := float(world.run.passive_value("alloy_watermelon"))
	var shot := MintProjectile.new(source, p.cell.y, p.direct_damage(float(world.t.BULLET_DAMAGE) * 4.0, 0.0, direct_bonus * (1.0 + alloy_bonus)), p)
	shot.type = "watermelon"
	shot.alloy_melon = alloy_bonus > 0.0
	shot.melon_hops_left = int(world.run.passive_value("bounce_watermelon"))
	if world.run.has_passive("ice_watermelon"):
		shot.element = "ice"
		shot.slow = float(world.run.passive_value("ice_watermelon"))
	elif world.run.has_passive("hot_watermelon"):
		shot.element = "fire"
	shot.origin = source
	shot.landing = destination
	shot.flight = maxf(0.38, absf(destination.x - source.x) / speed)
	shot.arc = 46.0 + absf(destination.y - source.y) * 0.65
	world.projectiles.append(shot)
	world.lob_launched.emit(shot, target)
	p.last_shot = world.now
	world.plant_fired.emit(p)

# Reserve eight exact 45-degree anchor slots regardless of the orbit rarity cap.
# Extra satellites fill the gaps rather than throwing those eight out of alignment.
static func _eight_way_slot_angle(slot: int, limit: int) -> float:
	for i in 8:
		var start := roundi(float(i * limit) / 8.0)
		var finish := roundi(float((i + 1) * limit) / 8.0)
		if slot < finish:
			return TAU * (float(i) + float(slot - start) / float(maxi(1, finish - start))) / 8.0
	return 0.0

static func _corn(p: MintPlant, world) -> void:
	var run: MintRun = world.run
	var t: Dictionary = world.t
	var interval := float(t.CORN_THROWER_ATTACK_INTERVAL) / p.projectile_attack_rate(float(run.passive_value("corn_harvest")) + _last_stand_attack_bonus(world))
	if world.now - p.last_shot < interval: return
	var center := p.bounds.get_center()
	var offsets := [-1, 0, 1] if run.has_passive("triple_corn") else [0]
	var rows: Array[int] = []
	for offset: int in offsets: rows.append(clampi(p.cell.y + offset, 0, world.lawn.shape.y - 1))
	var targets: Array[MintZombie] = []
	for z: MintZombie in world.targets():
		if z.id != "winged" and z.row in rows and z.center_x() > center.x: targets.append(z)
	if targets.is_empty(): return
	targets.sort_custom(func(a: MintZombie, b: MintZombie) -> bool: return a.center_x() < b.center_x())
	for i in offsets.size():
		var lane := rows[i]
		var target := targets[0]
		var same := false
		for z in targets:
			if z.row == lane:
				target = z
				same = true
				break
		var source := Vector2(center.x + 10, p.bounds.position.y + 20)
		var travel := maxf(0.35, (target.center_x() - source.x) / float(t.BULLET_SPEED))
		var x := maxf(source.x + 25, target.center_x() - target.speed * travel)
		if lane == p.cell.y and offsets[i] != 0: x += offsets[i] * 16
		var y: float = (target.bounds(world.lawn).get_center().y if same else
			world.lawn.cell_rect(Vector2i(0, lane)).get_center().y)
		var variant := "popcorn" if p.has_bonus("popcorn_corn", run) else (
			"butter" if run.rng.randf() < float(run.passive_value("butter_time")) else "normal")
		var amount := p.direct_damage(float(t.CORN_KERNEL_DAMAGE), float(run.passive_value("plump_corn")))
		var shot := MintProjectile.new(source, lane, amount * (2.0 if variant == "popcorn" else 1.0), p)
		shot.type = "corn"
		shot.corn_variant = variant
		shot.origin = source
		shot.landing = Vector2(x, y)
		shot.flight = maxf(0.35, absf(x - source.x) / float(t.BULLET_SPEED))
		shot.arc = float(t.CORN_KERNEL_ARC_HEIGHT) + absf(y - source.y) * 0.7 + absi(offsets[i]) * 8
		world.projectiles.append(shot)
		if same and variant != "popcorn": world.lob_launched.emit(shot, target)
	p.last_shot = world.now
	world.plant_fired.emit(p)

static func _coffee_shroom(p: MintPlant, world, delta: float) -> void:
	var run: MintRun = world.run
	if run.has_passive("hypno_shroom") and p.max_health > 1.0:
		p.max_health = 1.0
		p.base_health = 1.0
		p.health_base_amount = 1.0
		p.health = minf(p.health, 1.0)
	# The cap produces even while the second form hides. Its clock uses the
	# ordinary sunflower period, independent of attack speed and weather.
	var sun_rate := float(run.passive_value("sun_shroom"))
	if sun_rate > 0.0:
		p.shroom_sun_ms += delta * 1000.0 * sun_rate
		var period := float(world.t.SUNFLOWER_PRODUCE_INTERVAL)
		if p.shroom_sun_ms + 0.001 >= period:
			p.shroom_sun_ms = maxf(0.0, p.shroom_sun_ms - period)
			var at := Vector2(p.bounds.get_center().x + 26, p.bounds.position.y + 22)
			var small_sun: MintSun = world.spawn_sun(at, p.bounds.position.y - 3, 15)
			small_sun.small = true
	p.shroom_age += delta
	var brave := run.has_passive("brave_shroom")
	var hold_backline_sniper := p.shroom_stage == 2 and p.cell.x <= 1 and brave
	if run.has_passive("auto_ripen") and p.shroom_stage < world.max_shroom_stage() and not hold_backline_sniper:
		var ripen_sec := maxf(1.0, float(run.passive_value("auto_ripen")))
		if p.shroom_age >= ripen_sec or p.shroom_kills >= 6:
			world.evolve_shroom(p)
	var pierce := int(run.passive_value("dense_fog"))
	var range_bonus: float = DENSE_FOG_RANGE_BONUS[clampi(pierce, 0, DENSE_FOG_RANGE_BONUS.size() - 1)]
	var espresso := float(run.passive_value("double_espresso"))
	var rate := p.projectile_attack_rate(espresso + _last_stand_attack_bonus(world) + _fertilizer_attack_bonus(p, world.now))
	var net_per_stage := float(run.passive_value("mycelium_network"))
	var net_mult := 1.0
	if net_per_stage > 0.0:
		var total_stages := 0
		for other: MintPlant in world.plants.values():
			if other.health > 0.0 and other.id == "coffee_shroom":
				total_stages += other.shroom_stage
		net_mult += minf(1.0, float(total_stages) * net_per_stage)
	var center := p.bounds.get_center()
	var tile_x: float = world.lawn.tile_size.x
	var tile_y: float = world.lawn.tile_size.y
	match p.shroom_stage:
		1:
			p.shroom_scared = false
			p.art = "coffee_shroom"
			var reach := 3.2 * tile_x
			var interval := 1350.0 / rate
			if world.now - p.last_shot < interval: return
			var has_target := false
			for z: MintZombie in world.targets():
				if z.id != "winged" and z.row == p.cell.y and z.center_x() > center.x and z.center_x() - center.x <= reach:
					has_target = true
					break
			if not has_target: return
			var shot := MintProjectile.new(Vector2(p.bounds.end.x - 2.0, p.bounds.end.y - 10.5), p.cell.y, p.direct_damage(16.0, 0.0, net_mult), p)
			shot.type = "spore_small"
			shot.pierce = pierce
			shot.max_distance = reach
			world.projectiles.append(shot)
			p.last_shot = world.now
			world.plant_fired.emit(p)
			var released: Array[MintProjectile] = [shot]
			world.plant_release.emit(p, released)
		2:
			var scared := false
			for z: MintZombie in world.targets():
				if z.id == "winged": continue
				var dx := absf(z.center_x() - center.x)
				var drow := absi(z.row - p.cell.y)
				if (drow == 0 and dx <= 1.5 * tile_x) or (drow == 1 and dx <= 0.85 * tile_x):
					scared = true
					break
			p.shroom_scared = scared and not brave
			p.art = "coffee_scaredy_hide" if p.shroom_scared else "coffee_scaredy"
			if p.shroom_scared: return
			var interval := 1150.0 / rate
			if world.now - p.last_shot < interval: return
			var has_target := false
			for z: MintZombie in world.targets():
				if (z.id != "winged" or brave) and z.row == p.cell.y and z.center_x() > center.x:
					has_target = true
					break
			if not has_target: return
			var shot := MintProjectile.new(Vector2(p.bounds.end.x - 1.0, p.bounds.position.y + 31.0), p.cell.y, p.direct_damage(24.0, 0.0, net_mult), p)
			shot.type = "spore_long"
			shot.speed_scale = 1.15
			shot.pierce = pierce
			shot.anti_air = brave
			world.projectiles.append(shot)
			p.last_shot = world.now
			world.plant_fired.emit(p)
			var released: Array[MintProjectile] = [shot]
			world.plant_release.emit(p, released)
		3:
			p.shroom_scared = false
			p.art = "coffee_fume"
			var reach := 4.2 * tile_x * (1.0 + range_bonus)
			var interval := 1300.0 / rate
			if world.now - p.last_shot < interval: return
			var victims: Array[MintZombie] = []
			for z: MintZombie in world.targets():
				if z.id != "winged" and z.row == p.cell.y and z.center_x() >= p.bounds.position.x and z.center_x() <= center.x + reach:
					victims.append(z)
			if victims.is_empty(): return
			var dmg := p.direct_damage(26.0, 0.0, net_mult)
			for z in victims:
				world.hit(z, dmg, "fume", p)
			p.last_shot = world.now
			world.plant_fired.emit(p)
			var area := Rect2(center.x, p.bounds.position.y, reach, tile_y)
			world.shroom_fume.emit(p, 3, reach, area)
		_:
			p.shroom_scared = false
			p.art = "coffee_gloom"
			var rx := 1.60 * tile_x * (1.0 + range_bonus)
			var ry := 1.05 * tile_y * (1.0 + range_bonus)
			var interval := 1550.0 / rate
			if world.now - p.last_shot < interval: return
			var area := Rect2(center.x - rx, center.y - ry, rx * 2.0, ry * 2.0)
			var victims: Array[MintZombie] = []
			for z: MintZombie in world.targets():
				if z.id == "winged": continue
				if area.intersects(z.bounds(world.lawn)):
					victims.append(z)
			if victims.is_empty(): return
			var dmg := p.direct_damage(84.0, 0.0, net_mult)
			for z in victims:
				world.hit(z, dmg, "fume", p)
			p.last_shot = world.now
			world.plant_fired.emit(p)
			world.shroom_fume.emit(p, 4, rx, area)
