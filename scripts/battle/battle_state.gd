extends RefCounted
class_name MintBattle

signal effect(id: String, center: Vector2, art_size: Vector2, seconds: float)
signal plant_impact(kind: String, plant: MintPlant, ground: Vector2, areas: Array[Rect2], duration: float)
signal pepper_sweep(cell: Vector2i, rows: Array[int], cold: bool)
signal melon_impact(cell: Vector2i, area: Rect2)
signal plant_fired(plant: MintPlant)
signal plant_release(plant: MintPlant, shots: Array[MintProjectile])
signal plant_placed(plant: MintPlant)
signal seed_used(id: String)
signal shroom_evolved(plant: MintPlant, stage: int)
signal shroom_fume(plant: MintPlant, stage: int, range_px: float, area: Rect2)
signal zombie_hypnotized(zombie: MintZombie)
signal plant_dug(plant: MintPlant)
signal plant_bitten(plant: MintPlant, eater: MintZombie)
signal plant_eaten(plant: MintPlant, eater: MintZombie)
signal plant_revived(plant: MintPlant)
signal potato_armed(plant: MintPlant)
signal garlic_repel(plant: MintPlant, zombie: MintZombie)
signal spikeweed_hit(plant: MintPlant, zombie: MintZombie)
signal chomper_bite(plant: MintPlant, prey: MintZombie)
signal chomper_pressure(plant: MintPlant, targets: Array[MintZombie])
signal rear_chomper_bite(plant: MintPlant, prey: MintZombie)
signal rear_chomper_pressure(plant: MintPlant, targets: Array[MintZombie])
signal projectile_contact(kind: String, element: String, position: Vector2, direction: Vector2, small: bool)
signal lob_launched(shot: MintProjectile, target: MintZombie)
signal lob_contact(shot: MintProjectile, target: MintZombie)
signal corn_landed(variant: String, position: Vector2, lane: int, target: MintZombie)
signal watermelon_landed(position: Vector2, cell: Vector2i)
signal watermelon_element_landed(position: Vector2, cell: Vector2i, element: String)
signal watermelon_solid_landed(position: Vector2, cell: Vector2i, color: String)
signal writer_cut(plant: MintPlant, commit_time: float)
signal dance_summon(lead: MintZombie, arriving: Array[MintZombie])
signal hammer_contact(giant: MintZombie, plant: MintPlant, destroyed: bool)
signal imp_thrown(giant: MintZombie, imp: MintZombie)
signal edge_imp_thrown(imp: MintZombie, origin: Vector2)
signal tombstone_spawn(cell: Vector2i, zombie: MintZombie)
signal gold_drop(position: Vector2, amount: int)
signal zombie_spawned(zombie: MintZombie)
signal zombie_defeated(zombie: MintZombie)
# Presentation only. Emit while the actual projectile owner is still available.
signal projectile_victory(plant: MintPlant, zombie: MintZombie)
signal pole_vault_jumped(zombie: MintZombie, barred: bool)
signal miner_phase(zombie: MintZombie, phase: String)
# Read-only presentation cue; no status queries or range tests in the renderer.
signal status_spread(family: String, source: Vector2, recipient_id: int)
signal wave_notice(text: String)
signal sun_credited(amount: int)
signal sun_changed(delta: int)
signal coin_credited(amount: int, position: Vector2)
signal defeat_coins_credited(amount: int)
signal battle_finished(won: bool)

const WRITER_PRELUDE_INTERVALS := {10: 15000.0, 20: 12000.0, 30: 10000.0}
const EliteRules := preload("res://scripts/battle/elite_rules.gd")
const ButterSplash := preload("res://scripts/battle/butter_splash.gd")

const QUICK_CARDS := {
	"peashooter": "fast_pea_card", "sunflower": "fast_sunflower_card",
	"wallnut": "fast_wallnut_card", "squash": "fast_squash_card",
	"potato_mine": "fast_potato_card", "cherry_bomb": "fast_cherry_card",
	"chomper": "fast_chomper_card", "jalapeno": "fast_jalapeno_card",
	"starfruit": "fast_starfruit_card", "corn_thrower": "fast_corn_card", "watermelon": "fast_watermelon_card",
	"coffee_shroom": "fast_shroom_card"
}

var run: MintRun
var t: Dictionary
var lawn: MintLawn
var waves: MintWaves
var now := 0.0
var sun: int:
	set(value):
		var delta := value - sun
		sun = value
		if delta != 0: sun_changed.emit(delta)
var elite_id := ""
var elite_costs: Dictionary = {}
var events: MintLevelEvents
var tombstones: Array[Vector2i] = []
var free_seed_ids: Array[String] = []
var plants: Dictionary = {}
var zombies: Array[MintZombie] = []
var projectiles: Array[MintProjectile] = []
var suns: Array[MintSun] = []
var mowers: Array[Dictionary] = []
var cooldowns := {}
var fire_lanes := {}
var next_sky := 0.0
var next_airdrop := -1.0
var next_writer_prelude := -1.0
var writer_prelude := {}
var mint_until := 0.0
var magnet_until := 0.0
var shovel_until := 0.0
var active_item_until := 0.0
var no_cooldown := false
var done := false
var intruder: MintZombie
var collected_sun := 0
var plants_planted := 0
var zombies_defeated := 0
var endless := false
var endless_bosses_defeated := 0
var winged_destroyed_plant := false
var extra_modifiers: Array[String] = []
var endless_boss_buffs: Dictionary = {}

func has_modifier(id: String) -> bool:
	return elite_id == id or id in extra_modifiers

func has_boss_buff(kind: String) -> bool:
	return (not endless and waves != null and waves.boss_kind == kind) or bool(endless_boss_buffs.get(kind, false))

func _init(campaign: MintRun, modifier: String = "", restoring: bool = false, endless_mode: bool = false) -> void:
	run = campaign
	endless = endless_mode
	run.in_endless = endless
	elite_id = "" if endless else (modifier if EliteRules.is_allowed(run.level, modifier) else "")
	if endless:
		extra_modifiers = [EliteRules.OVERCAST, EliteRules.DOG_PACK]
	t = run.catalog.tuning
	lawn = MintLawn.new(t)
	waves = MintWaves.new(run, self, endless)
	if not endless and waves.boss_kind == "writer": next_writer_prelude = writer_prelude_interval()
	sun = int(t.INITIAL_SUN) + int(run.passive_value("strategist")) + run.boss_sun_bonus()
	next_sky = _roll_sky_interval()
	if not restoring:
		_roll_juggler()
		var available := range(lawn.shape.y)
		for i in mini(available.size(), int(run.passive_value("lawn_driver"))):
			var row: int = available.pop_at(run.rng.randi_range(0, available.size() - 1))
			mowers.append({"row": row, "x": lawn.origin.x - 32.0, "active": false, "used": false})
	events = null if endless else MintLevelEvents.new(self, "", restoring)

func _on_wave_start(number: int) -> void:
	if events != null: events.on_wave_start(number)
	wave_notice.emit("第 %d 波大规模进攻！" % number)

func drop_sunflower_coin(at: Vector2) -> void:
	var amount := MintLevelEvents.GOLD_SUNFLOWER_VALUE
	run.coins += amount
	coin_credited.emit(amount, at)
	gold_drop.emit(at, amount)

func event_imp_thrown(imp: MintZombie, origin: Vector2) -> void:
	edge_imp_thrown.emit(imp, origin)

func _on_wave_warning(_number: int) -> void:
	wave_notice.emit("大规模进攻将在 5 秒后到来！")

func _roll_juggler() -> void:
	var amount: int = run.passive_value("juggler")
	if amount <= 0: return
	var entries: Array = run.catalog.items.keys() if run.active_items.size() < run.item_slot_count() else run.active_items.keys()
	var id: String = entries[run.rng.randi_range(0, entries.size() - 1)]
	if id.contains("|"):
		run.add_item(id.get_slice("|", 0), id.get_slice("|", 1), amount)
	else:
		var rarities: Array = run.catalog.items[id].rarities
		run.add_item(id, rarities[run.rng.randi_range(0, rarities.size() - 1)], amount)

func is_fate() -> bool:
	return elite_id == EliteRules.FATE

func card_cost(id: String) -> int:
	if id in free_seed_ids: return 0
	if is_fate():
		var fixed := EliteRules.fate_slot_price(run.level, run.plant_loadout.find(id))
		if fixed >= 0: return fixed
	if elite_costs.has(id): return int(elite_costs[id])
	return base_card_cost(id)

func base_card_cost(id: String) -> int:
	var cost: float = run.catalog.plants[id].cost
	match id:
		"sunflower": cost = run.passive_value("twin_sunflower", cost)
		"cherry_bomb":
			if run.has_passive("mini_cherry"): cost *= 0.5
			if run.has_passive("cherry_nuke"): cost *= 1.5
		"squash":
			if run.has_passive("homing_squash"): cost *= 2.0
		"jalapeno":
			if run.has_passive("calm_jalapeno"): cost = 50.0
	return run.effective_plant_sun_cost(id, int(cost))

func card_cooldown(id: String) -> float:
	if is_fate(): return EliteRules.FATE_COOLDOWN
	var base: float = run.catalog.plants[id].cooldown
	# A replacement plant may set a different base. Relative and flat modifiers
	# are then added to this base, never applied on top of each other.
	if id == "jalapeno" and run.has_passive("calm_jalapeno"): base = 10000.0
	var relative := 0.0
	if id == "cherry_bomb":
		if run.has_passive("mini_cherry"): relative -= 0.5
		if run.has_passive("cherry_nuke"): relative += 0.5
	if id == "squash" and run.has_passive("homing_squash"): relative += 1.0
	var cooldown := base + base * relative
	if QUICK_CARDS.has(id): cooldown -= float(run.passive_value(QUICK_CARDS[id])) * 1000.0
	if id == "wallnut": cooldown -= float(run.passive_value("explosive_wallnut")) * 1000.0
	if run.has_passive("orderly_garden"):
		for column in lawn.shape.x:
			var count := 0
			for row in lawn.shape.y:
				var p: MintPlant = plants.get(Vector2i(column, row))
				if p != null and p.health > 0 and p.id == id: count += 1
			if count == lawn.shape.y:
				cooldown -= 1000.0
				break
	return maxf(1000.0, floorf(cooldown))

func remaining_cooldown(id: String) -> float:
	return maxf(0.0, float(cooldowns.get(id, 0.0)) - now)

func last_stand_active() -> bool:
	if not run.has_passive("last_stand") or not waves.final_wave_started(): return false
	# A wild plant outside the chosen loadout is still a real shooter on the field.
	return run.has_projectile_loadout() or plants.values().any(func(p: MintPlant) -> bool: return p.health > 0.0 and run.is_projectile_plant(p.id))

func can_select(id: String) -> bool:
	if done or id not in run.plant_loadout or remaining_cooldown(id) > 0.0: return false
	if last_stand_active(): return false
	var deficit := maxi(0, card_cost(id) - sun)
	return deficit == 0 or (run.has_passive("pay_to_plant") and run.coins >= _coin_substitute(deficit))

func _coin_substitute(deficit: int) -> int:
	return ceili(deficit * float(run.passive_value("pay_to_plant")))

func writer_busy() -> bool:
	return zombies.any(func(z: MintZombie) -> bool: return z.id == "writer" and z.action_at >= 0.0 and z.life > 0.0)

func writer_blocks_cell(cell: Vector2i) -> bool:
	if not endless: return writer_busy()
	for z: MintZombie in zombies:
		if z.id == "writer" and z.action_at >= 0.0 and z.life > 0.0 and z.action_row >= 0:
			if z.action_row == cell.y and (z.action_col < 0 or z.action_col == cell.x):
				return true
	return false

func max_shroom_stage() -> int:
	return 4 if run.has_passive("gloom_shroom") else 3

static func shroom_art_for(stage: int, scared: bool = false) -> String:
	match stage:
		2: return "coffee_scaredy_hide" if scared else "coffee_scaredy"
		3: return "coffee_fume"
		4: return "coffee_gloom"
		_: return "coffee_shroom"

func can_evolve_shroom(cell: Vector2i) -> bool:
	var existing: MintPlant = plants.get(cell)
	return existing != null and existing.health > 0.0 and existing.id == "coffee_shroom" and existing.shroom_stage < max_shroom_stage()

func evolve_shroom(plant: MintPlant) -> bool:
	if plant == null or plant.health <= 0.0 or plant.id != "coffee_shroom": return false
	if plant.shroom_stage >= max_shroom_stage(): return false
	plant.shroom_stage += 1
	plant.shroom_scared = false
	plant.shroom_age = 0.0
	plant.shroom_kills = 0
	plant.health = plant.max_health
	plant.art = shroom_art_for(plant.shroom_stage, false)
	plant.last_shot = now - 1600.0
	var sv := float(run.passive_value("shroom_shield"))
	if sv > 0.0:
		var cap := (plant.pumpkin_max if plant.has_pumpkin_shell else 0.0) + sv
		plant.shield = maxf(plant.shield, minf(cap, plant.shield + sv)) if plant.has_pumpkin_shell else maxf(plant.shield, sv)
		plant.shield_max = maxf(plant.shield_max, plant.shield)
		var push_reach := lawn.tile_size.x * 2.5
		var push_dx := lawn.tile_size.x * 0.65
		var origin_x := plant.bounds.position.x - 8.0
		var max_x := float(t.ZOMBIE_SPAWN_X)
		for z: MintZombie in targets():
			if z.boss or z.id == "winged" or z.row != plant.cell.y: continue
			if z.direction() >= 0: continue
			if z.id == "pole_vault" and z.action_at >= 0.0: continue
			if z.center_x() >= origin_x and z.center_x() <= plant.bounds.get_center().x + push_reach:
				z.x = maxf(z.x, minf(max_x, z.x + push_dx))
				z.blocked = null
				z.attacking = false
				z.released_until = maxf(z.released_until, now + 180.0)
	shroom_evolved.emit(plant, plant.shroom_stage)
	return true

func can_plant(id: String, cell: Vector2i) -> bool:
	if not lawn.contains(cell) or not can_select(id) or cell in tombstones or writer_blocks_cell(cell):
		return false
	if not plants.has(cell):
		return true
	return not is_fate() and id == "coffee_shroom" and can_evolve_shroom(cell)

func plant_seed(id: String, cell: Vector2i) -> bool:
	if not can_plant(id, cell): return false
	var evolving := not is_fate() and id == "coffee_shroom" and can_evolve_shroom(cell)
	# The key only identifies the spent slot; the plant is rolled on valid placement.
	var planted_id := id
	if is_fate():
		planted_id = run.plant_loadout[run.rng.randi_range(0, run.plant_loadout.size() - 1)]
	var cost := card_cost(id)
	var spent_free := id in free_seed_ids
	var used := mini(sun, cost)
	var deficit := cost - used
	var previous_sun := sun
	sun -= used
	if deficit > 0: run.coins -= _coin_substitute(deficit)
	if sun < 25 and run.rng.randf() < float(run.passive_value("penny_pincher")): sun += used
	var p: MintPlant
	if evolving:
		p = plants[cell]
		evolve_shroom(p)
		if spent_free: free_seed_ids.erase(id)
		var net_paid := previous_sun - sun
		p.paid_sun = (maxi(0, p.paid_sun) + net_paid) if p.paid_sun >= 0 else net_paid
	else:
		p = add_plant(planted_id, cell)
		if spent_free: free_seed_ids.erase(id)
		if events != null: events.on_plant_placed(p)
		# Track net sun, not any coins or a purchase refunded by Penny Pincher.
		p.paid_sun = previous_sun - sun
	if elite_id == EliteRules.CHAOS:
		var cost_band := EliteRules.chaos_band(run.level, base_card_cost(id))
		elite_costs[id] = cost_band.x + run.rng.randi_range(0, cost_band.y) * EliteRules.SUN_STEP
	if not evolving:
		for z: MintZombie in targets():
			if z.row == cell.y and z.bounds(lawn).intersects(p.bounds): z.last_bite = now
	cooldowns[id] = now if no_cooldown else now + card_cooldown(id)
	plants_planted += 1
	var planted_map: Dictionary = run.achievement_stats.get("planted_kinds", {})
	planted_map[planted_id] = true
	run.achievement_stats["planted_kinds"] = planted_map
	if not evolving:
		plant_placed.emit(p)
	seed_used.emit(id)
	return true

func _plant_fixed_health(id: String, auxiliary_hp: float) -> float:
	if id == "coffee_shroom" and run.has_passive("hypno_shroom"): return 1.0
	var fixed: float = run.catalog.plants[id].health if run.catalog.plants.has(id) else auxiliary_hp
	if id == "wallnut": fixed += float(run.passive_value("super_wallnut"))
	if id == "starfruit": fixed += float(run.passive_value("starfruit_can"))
	return fixed

func _plant_health_percent(id: String) -> float:
	if id == "spikeweed" or id == MintPlant.AIR_BARRIER_KIND: return 0.0
	if id == "coffee_shroom" and run.has_passive("hypno_shroom"): return 0.0
	var total := float(run.passive_value("master_gardener"))
	if id == "wallnut":
		total += float(run.passive_value("tall_wallnut"))
		if run.has_passive("explosive_wallnut"): total -= 0.5
	return total

func add_plant(id: String, cell: Vector2i, auxiliary_hp: float = 300.0) -> MintPlant:
	var fixed := _plant_fixed_health(id, auxiliary_hp)
	var base := fixed * (1.0 + _plant_health_percent(id))
	var plant := MintPlant.new(id, cell, lawn, now, base)
	plant.health_base_amount = fixed
	plant.tall_wallnut = id == "wallnut" and run.has_passive("tall_wallnut")
	plant.mint_until = mint_until
	match id:
		"sunflower":
			var rate := sunflower_rate()
			plant.ready_at = now + float(t.SUNFLOWER_FIRST_PRODUCE_DELAY) / (rate if rate > 0.0 else 1.0)
		"potato_mine":
			plant.ready_at = MintPlantActions.mine_ready_at(self)
			plant.art = "potato_mine_buried"
		"watermelon": plant.last_shot = -2.0 * float(t.PLANT_ATTACK_INTERVAL)
		"starfruit": plant.last_shot = -float(t.STARFRUIT_ATTACK_INTERVAL)
		"coffee_shroom": plant.last_shot = -1600.0
		"chomper":
			plant.ready_at = now
			plant.rear_chomp_ready_at = now
		MintPlant.AIR_BARRIER_KIND:
			# Developer-only stand-in; durability is not a campaign balance value.
			plant.max_health = float(run.catalog.plants.wallnut.health) * 2.0
			plant.health = plant.max_health
			plant.base_health = plant.max_health
			plant.health_base_amount = plant.max_health
			var bottom := plant.bounds.end.y
			plant.bounds.size.y = 120.0
			plant.bounds.position.y = bottom - plant.bounds.size.y
		"spikeweed":
			plant.blocks = false
			plant.ready_at = now + 1000.0
			plant.bounds.size.y = 25.0
			plant.bounds.position.y = lawn.cell_rect(cell).end.y - 46.0
	plant.bind_battle(self)
	plants[cell] = plant
	if plants.size() >= lawn.shape.x * lawn.shape.y:
		run.achievement_stats["full_garden_reached"] = true
	return plant

func _thorn_burst(plant: MintPlant, cumulative_loss: float) -> void:
	if not run.has_passive("thorn_burst") or not run.has_passive("thorn_nut") or plant.id != "wallnut": return
	# A crossing always launches exactly one independent ray in all eight
	# directions. Damage is captured now, not changed by later wounds/healing.
	for i in 8:
		var direction := Vector2.from_angle(float(i) * TAU / 8.0)
		var shot := MintProjectile.new(plant.bounds.get_center(), plant.cell.y, cumulative_loss, plant)
		shot.type = "thorn_burst"
		shot.velocity = direction * float(t.BULLET_SPEED)
		projectiles.append(shot)

func sunflower_rate() -> float:
	var elite_rate := EliteRules.sunflower_rate(run.level) if has_modifier(EliteRules.OVERCAST) else 1.0
	return maxf(0.0, elite_rate - (0.25 if run.has_passive("sunflower_seed_barrage") else 0.0))

func place_developer_tallnut(cell: Vector2i) -> bool:
	if done or not lawn.contains(cell) or plants.has(cell): return false
	var plant := add_plant(MintPlant.AIR_BARRIER_KIND, cell)
	plant_placed.emit(plant)
	return true

func shovel(point: Vector2) -> bool:
	if now < shovel_until or done: return false
	if run.has_passive("shovel_knight"):
		var selected: MintZombie
		for z: MintZombie in targets():
			if z.id == "winged": continue
			if z.bounds(lawn).has_point(point) and (selected == null or z.boss or not selected.boss): selected = z
		if selected != null:
			hit(selected, float(run.passive_value("shovel_knight")), "shovel")
			shovel_until = now + 15000.0
			run.achievement_stats["used_shovel"] = true
			_collect_deaths()
			effect.emit("shovel", point, Vector2(75, 82), 0.36)
			return true
	var cell := lawn.cell_at(point)
	var p: MintPlant = plants.get(cell)
	if p == null or not p.is_live_plant(): return false
	var price := 0
	if run.catalog.plants.has(p.id):
		if elite_id == EliteRules.CHAOS or is_fate() or (p.id == "coffee_shroom" and p.paid_sun >= 0):
			price = maxi(0, p.paid_sun)
		else:
			price = card_cost(p.id)
	var refund := roundi(price * float(run.passive_value("stingy_shovel")))
	var bequest := _sunflower_bequest(p)
	if bequest > 0:
		# In old saves and free placements a payment may be unknown; never invent it.
		refund = mini(maxi(0, p.paid_sun), refund + bequest)
	p.health = 0.0
	plants.erase(cell)
	_drop_removal_sun(p.bounds.get_center(), refund)
	if run.has_passive("shovel_knight"): shovel_until = now + 15000.0
	run.achievement_stats["used_shovel"] = true
	plant_dug.emit(p)
	return true

func _sunflower_bequest(plant: MintPlant) -> int:
	return int(run.passive_value("last_bequest")) if plant.id == "sunflower" else 0

func _drop_removal_sun(pos: Vector2, amount: int) -> void:
	var index := 0
	while amount > 0:
		var value := mini(amount, int(t.SUN_VALUE))
		var at := pos + Vector2((index % 3 - 1) * 20.0, -floorf(index / 3.0) * 16.0)
		var drop := spawn_sun(at, at.y, value, false)
		drop.state = "waiting"
		drop.wait_since = now
		index += 1
		amount -= value

func spawn_sun(position: Vector2, target_y: float, amount: int = -1, inflate: bool = true) -> MintSun:
	var value := int(t.SUN_VALUE) if amount < 0 else amount
	var drop := MintSun.new(position, target_y, value + (int(run.passive_value("sun_inflation")) if inflate else 0))
	suns.append(drop)
	return drop

func add_zombie(row: int, id: String, record: bool = true) -> MintZombie:
	var lane := row if row >= 0 else run.rng.randi_range(0, lawn.shape.y - 1)
	var vault_party: bool = has_modifier(EliteRules.VAULT_PARTY) and id not in t.BOSS_TYPES
	if vault_party:
		id = "pole_vault"
	var z := MintZombie.new(id, lane, run)
	if vault_party:
		var z_scale := 1.0 + (run.level - 1) * 0.08
		var base_hp := float(int(float(run.catalog.enemies.normal.health) * z_scale))
		if z.bounty:
			base_hp = float(int(base_hp * float(t.BOUNTY_HEALTH_MULTIPLIER)))
		z.max_life = base_hp
		z.life = base_hp
		z.jumps_left = EliteRules.vault_party_jumps(run.level)
	if endless:
		var mins := now / 60000.0
		var late := maxf(0.0, mins - 6.0)
		var time_hp := 1.0 + mins * 0.14 + late * late * 0.025
		var time_bite := 1.0 + mins * 0.08 + late * late * 0.012
		z.max_life = maxf(1.0, z.max_life * time_hp)
		z.bite *= time_bite
		if not z.boss and z.id != "backup_dancer":
			if has_boss_buff("gargantuar"):
				z.max_life *= 2.5
			if has_boss_buff("dancer"):
				z.speed *= 1.35
				z.bite *= 2.2
		z.life = z.max_life
	var same_row := zombies.filter(func(other: MintZombie) -> bool: return other.life > 0 and other.row == lane)
	var spacing: int = t.ZOMBIE_SPAWN_MIN_SPACING
	var origin: float = t.ZOMBIE_SPAWN_X
	var steps := [0]
	for i in range(1, same_row.size() * 3 + 12):
		if not z.boss: steps.append(i)
		steps.append(-i)
	for step: int in steps:
		var offset := origin + step * spacing
		if offset > int(t.WINDOW_WIDTH) - int(t.ZOMBIE_SPAWN_MIN_VISIBLE): continue
		if same_row.all(func(other: MintZombie) -> bool: return absf(offset - floorf(other.x)) >= spacing):
			z.x = offset
			break
	zombies.append(z)
	if record: waves.record_spawn()
	zombie_spawned.emit(z)
	return z

func add_boss(id: String, row: int = -1, record: bool = true) -> MintZombie:
	if id == "writer":
		if not endless:
			next_writer_prelude = -1.0
			writer_prelude.clear()
		if row < 0 or endless:
			var live_writers := 0
			var busy_rows := {}
			for o: MintZombie in zombies:
				if o.life > 0.0 and o.id == "writer":
					live_writers += 1
					busy_rows[o.row] = true
			var free_rows: Array[int] = []
			for r in lawn.shape.y:
				if not busy_rows.has(r): free_rows.append(r)
			if endless and live_writers >= 2:
				var alts := ["gargantuar", "dancer", "winged", "miner"]
				id = alts[run.rng.randi_range(0, alts.size() - 1)]
			elif not free_rows.is_empty():
				if row < 0 or row not in free_rows:
					row = free_rows[run.rng.randi_range(0, free_rows.size() - 1)]
			elif endless:
				var alts := ["gargantuar", "dancer", "winged", "miner"]
				id = alts[run.rng.randi_range(0, alts.size() - 1)]
	if endless and id in t.BOSS_TYPES and not bool(endless_boss_buffs.get(id, false)):
		endless_boss_buffs[id] = true
		if id == "writer" and next_writer_prelude < 0.0:
			next_writer_prelude = now + 20000.0
		if id == "winged" and next_airdrop < 0.0:
			next_airdrop = now + 7000.0
	if id == "dancer":
		row = run.rng.randi_range(1, lawn.shape.y - 2) if row < 0 else clampi(row, 1, lawn.shape.y - 2)
	elif id in ["gargantuar", "winged"] and row < 0:
		row = run.rng.randi_range(1, lawn.shape.y - 1)
	var boss := add_zombie(row, id, record)
	if id == "dancer":
		var crew: Array[MintZombie] = []
		for slot: String in MintZombieActions.DANCE_SLOTS:
			crew.append(MintZombieActions.add_dancer(boss, slot, self))
		dance_summon.emit(boss, crew)
		if record: waves.record_spawn(4)
	return boss

func _scheduled_zombie(row: int, id: String) -> void:
	var kind := "pole_vault" if has_modifier(EliteRules.VAULT_PARTY) else (EliteRules.DOG if has_modifier(EliteRules.DOG_PACK) and id == EliteRules.dog_source(run.level) else id)
	add_zombie(row, kind, false)

func _scheduled_boss(id: String) -> void:
	add_boss(id, -1, false)

func targets() -> Array[MintZombie]:
	return zombies.filter(func(z: MintZombie) -> bool: return z.targetable())

func plants_in_row(row: int) -> Array[MintPlant]:
	var out: Array[MintPlant] = []
	for col in lawn.shape.x:
		var plant: MintPlant = plants.get(Vector2i(col, row))
		if plant != null and plant.enemy_targetable(): out.append(plant)
	return out

func hit(zombie: MintZombie, amount: float, reason: String, source: MintPlant = null) -> bool:
	var alive := zombie.life > 0.0
	var landed := zombie.damage(amount, reason, now, run, waves.finished)
	if landed and zombie.life > 0.0 and reason in ["spore", "spore_air", "fume"] and run.has_passive("spore_corrosion"):
		zombie.corrosion_until = maxf(zombie.corrosion_until, now + 3000.0)
		zombie.corrosion_bonus = maxf(zombie.corrosion_bonus, float(run.passive_value("spore_corrosion")))
	if landed and alive and zombie.life <= 0.0:
		_credit_projectile_kill(source)
		if source != null: projectile_victory.emit(source, zombie)
	return landed

func plant_bonus_damage_multiplier(plant: MintPlant) -> float:
	var bonus := 0.0
	var gold_rate := float(run.passive_value("gold_might"))
	if gold_rate > 0.0:
		bonus += float(floori(float(maxi(0, run.coins)) / 100.0)) * gold_rate
	var shield_rate := float(run.passive_value("shield_bash"))
	if shield_rate > 0.0 and plant != null and plant.shield > 0.0:
		bonus += float(floori(plant.shield / 50.0)) * shield_rate
	return 1.0 + bonus

func _on_wallnut_survived_hit(wallnut: MintPlant) -> void:
	var gain := float(run.passive_value("sacrifice_spirit"))
	if gain <= 0.0 or wallnut == null or wallnut.health <= 0.0: return
	var cap := gain * 30.0
	for other: MintPlant in plants.values():
		if other == wallnut or other.health <= 0.0 or other.id == "spikeweed": continue
		if other.cell.y == wallnut.cell.y and other.cell.x < wallnut.cell.x:
			var room := maxf(0.0, cap - other.sacrifice_shield_gained)
			var add := minf(gain, room)
			if add > 0.0:
				other.shield += add
				other.shield_max = maxf(other.shield_max, other.shield)
				other.sacrifice_shield_gained += add

func hypnotize_zombie(z: MintZombie) -> void:
	if z == null or z.boss or z.id == "winged" or z.hypnotized or z.life <= 0.0: return
	z.hypnotized = true
	if z.mining == "surface": z.mining = ""
	z.freeze_until = 0.0
	z.cold_freeze_until = 0.0
	z.butter_until = 0.0
	z.stun_until = 0.0
	z.slow_until = 0.0
	z.slow = 0.0
	z.burn_until = 0.0
	z.burn_tick = 0.0
	z.corrosion_until = 0.0
	z.corrosion_bonus = 0.0
	z.migration_pending = false
	z.migration_from_row = -1
	z.migration_to_row = -1
	z.migration_progress = 0.0
	z.blocked = null
	z.attacking = false
	z.stack_exempt = false
	z.last_bite = now
	zombies_defeated += 1
	var amount := int(run.kill_coin_reward(z.coin) * z.reward_multiplier)
	if now < magnet_until: amount *= 2
	z.coin = 0
	if amount > 0:
		run.coins += amount
		defeat_coins_credited.emit(amount)
	zombie_hypnotized.emit(z)

func _credit_projectile_kill(source: MintPlant) -> void:
	if source == null or source.health <= 0.0 or plants.get(source.cell) != source: return
	if source.id == "coffee_shroom":
		source.shroom_kills += 1
		_try_spore_spread(source)
	if not run.is_projectile_plant(source.id): return
	var bonus := float(run.passive_value("bloodlust"))
	if bonus > 0.0: source.add_projectile_kill_speed(bonus)

func _try_spore_spread(source: MintPlant) -> void:
	var chance := float(run.passive_value("spore_spread"))
	if chance <= 0.0 or run.rng.randf() >= chance: return
	var candidates: Array[Vector2i] = []
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			if dx == 0 and dy == 0: continue
			var c := source.cell + Vector2i(dx, dy)
			if lawn.contains(c) and not plants.has(c) and c not in tombstones and not writer_blocks_cell(c):
				candidates.append(c)
	if candidates.is_empty(): return
	var chosen: Vector2i = candidates[run.rng.randi_range(0, candidates.size() - 1)]
	var sprout := add_plant("coffee_shroom", chosen)
	sprout.paid_sun = 0
	for z: MintZombie in targets():
		if z.row == chosen.y and z.bounds(lawn).intersects(sprout.bounds):
			z.last_bite = now
	plant_placed.emit(sprout)

func burn(zombie: MintZombie, duration: float, source: MintPlant = null, refresh := false) -> void:
	zombie.burn_until = (now if refresh else maxf(now, zombie.burn_until)) + duration
	if source != null or refresh:
		zombie.burn_source = source
		zombie.burn_source_until = zombie.burn_until
	if zombie.burn_tick <= now:
		zombie.burn_tick = now + 500.0

func apply_mint(seconds: float) -> void:
	mint_until = maxf(mint_until, now + seconds * 1000.0)
	for plant: MintPlant in plants.values(): plant.mint_until = mint_until

func advance(delta_seconds: float, pointer: Vector2 = Vector2(-1000, -1000)) -> void:
	if done: return
	now += delta_seconds * 1000.0
	var delta := minf(delta_seconds, float(t.MAX_DELTA_TIME))
	if not waves.finished:
		waves.advance(now)
		_airdrops()
	else:
		waves.elapsed_ms = now
	if events != null: events.advance(now)
	_tick_airborne()
	_sky_sun()
	_statuses()
	_plant_synergy()
	for plant: MintPlant in plants.values():
		if plant.health > 0.0: MintPlantActions.update(plant, self, delta)
	_update_projectiles(delta)
	_collect_deaths()
	_release_stacks()
	_separate_stacks()
	for z: MintZombie in zombies.duplicate():
		MintZombieActions.update(z, self, delta)
		if done: return
	_tick_writer_prelude()
	_revive_dead_plants()
	_release_stacks()
	_separate_stacks()
	for cell: Vector2i in plants.keys():
		var plant: MintPlant = plants[cell]
		if plant.health > 0.0: continue
		plants.erase(cell)
		_death_effects(plant)
	_update_suns(delta, pointer)
	_update_mowers(delta)
	_collect_deaths()
	for z: MintZombie in zombies:
		if z.targetable() and z.direction() < 0 and floorf(z.x) <= lawn.origin.x:
			intruder = z
			done = true
			battle_finished.emit(false)
			return
	if not endless and waves.finished and not zombies.any(func(z: MintZombie) -> bool: return not z.hypnotized):
		if waves.boss_kind == "winged" and not winged_destroyed_plant:
			run.achievement_stats["winged_flawless"] = true
		collect_pending_sun()
		done = true
		battle_finished.emit(true)

func can_revive(plant: MintPlant) -> bool:
	return run.has_passive("plant_immortality") and plant.can_revive()

func _death_effects(plant: MintPlant) -> void:
	MintPlantActions.explode_wallnut(plant, self)
	_drop_removal_sun(plant.bounds.get_center(), _sunflower_bequest(plant))
	if plant.enemy_death and plant.id in MintPlant.FRUIT_PLANTS and run.has_passive("fruit_platter"):
		var gain := float(run.passive_value("fruit_platter"))
		if gain > 0.0:
			for other: MintPlant in plants.values():
				if other != plant and other.health > 0.0 and other.id in MintPlant.FRUIT_PLANTS \
					and absi(other.cell.x - plant.cell.x) <= 1 and absi(other.cell.y - plant.cell.y) <= 1:
					other.shield += gain
					other.shield_max = maxf(other.shield_max, other.shield)

func _revive_dead_plants() -> void:
	if not run.has_passive("plant_immortality"): return
	for plant: MintPlant in plants.values():
		if not can_revive(plant): continue
		_death_effects(plant)
		plant.revive(float(run.passive_value("plant_immortality")))
		plant_revived.emit(plant)

func writer_prelude_interval() -> float:
	if endless: return 26000.0
	return float(WRITER_PRELUDE_INTERVALS.get(run.level, -1.0))

func _tick_writer_prelude() -> void:
	if next_writer_prelude < 0.0 or (not endless and waves.final_wave_started()): return
	if not writer_prelude.is_empty():
		var age := now - float(writer_prelude.at)
		var commit := float(t.WRITER_WRITE_TIME) + float(t.WRITER_INK_TIME)
		if age >= commit and not writer_prelude.committed:
			writer_prelude.committed = true
			var tile := Vector2i(int(writer_prelude.col), int(writer_prelude.row))
			var target: MintPlant = plants.get(tile)
			# The stroke is locked to the marked plant; a replacement isn't hit.
			if target != null and target.born == float(writer_prelude.born) and target.destroy_by_enemy(now):
				writer_cut.emit(target, float(writer_prelude.at) + commit)
		if age >= commit + float(t.WRITER_CRUMBLE_TIME):
			writer_prelude.clear()
	if now < next_writer_prelude: return
	var interval := writer_prelude_interval()
	next_writer_prelude += (floorf((now - next_writer_prelude) / interval) + 1.0) * interval
	if not writer_prelude.is_empty(): return
	var living: Array[MintPlant] = []
	for plant: MintPlant in plants.values():
		if plant.enemy_targetable(): living.append(plant)
	if living.is_empty(): return
	var marked := living[run.rng.randi_range(0, living.size() - 1)]
	writer_prelude = {"at": now, "row": marked.cell.y, "col": marked.cell.x, "born": marked.born, "committed": false}

func _tick_airborne() -> void:
	for z: MintZombie in zombies:
		if z.airdrop_until >= 0.0 and now >= z.airdrop_until:
			z.airdrop_until = -1.0
			z.last_bite = now
			var ground := z.bounds(lawn)
			effect.emit("airdrop_dust", Vector2(ground.get_center().x, ground.end.y - 1), Vector2(100, 27), 0.42)

func _sky_sun_penalty() -> float:
	return EliteRules.natural_sun_penalty(run.level) if has_modifier(EliteRules.OVERCAST) else 0.0

func natural_sun_rate(base_interval: float) -> float:
	var reduction := float(run.passive_value("morning_light")) * 1000.0
	# Convert the existing flat interval reduction into an equivalent rate
	# bonus for this roll. Normal-weather cadence stays the same, and the
	# resulting bonus adds to (rather than multiplies) the weather modifier.
	var boosted_interval := maxf(1000.0, base_interval - reduction)
	var bonus := base_interval / boosted_interval - 1.0
	return maxf(0.0, 1.0 + bonus - _sky_sun_penalty())

func _roll_sky_interval() -> float:
	var base := float(run.rng.randi_range(t.SKY_SUN_MIN_INTERVAL, t.SKY_SUN_MAX_INTERVAL))
	var rate := natural_sun_rate(base)
	# Keep the saved deadline finite. _sky_sun gates zero-rate weather;
	# if a developer grants the passive mid-battle the next drop can resume.
	return maxf(1000.0, base / rate) if rate > 0.0 else base

func _sky_sun() -> void:
	if now < next_sky or natural_sun_rate(float(t.SKY_SUN_MIN_INTERVAL)) <= 0.0: return
	var x := run.rng.randi_range(t.GRID_X + t.SUN_RADIUS + 10, t.GRID_RIGHT - t.SUN_RADIUS - 10)
	var target_y := run.rng.randi_range(t.GRID_Y + t.SUN_RADIUS + 20, t.GRID_BOTTOM - t.SUN_RADIUS - 20)
	spawn_sun(Vector2(x, t.GRID_Y - t.SUN_RADIUS), target_y)
	next_sky = now + _roll_sky_interval()

func _airdrops() -> void:
	if not has_boss_buff("winged") or waves.spawned_count <= 0 or (not endless and now >= t.SECOND_WAVE_START_TIME * 1000): return
	var interval: int = (12000 if now >= 540000.0 else 10000) if endless else int(t.WINGED_AIRDROP_INTERVALS[str(run.level)])
	if next_airdrop < 0.0:
		next_airdrop = now + interval
		return
	while now >= next_airdrop:
		var pool := ["normal", "conehead", "buckethead", "football", "imp", "exploder", "pole_vault", "newspaper"]
		if run.level >= 11: pool.erase("normal")
		else: pool.erase("newspaper")
		if run.level >= 21: pool.erase("conehead")
		var z := add_zombie(-1, pool[run.rng.randi_range(0, pool.size() - 1)])
		z.x = lawn.origin.x + run.rng.randi_range(2, lawn.shape.x - 1) * lawn.tile_size.x
		z.airdrop_until = now + float(t.WINGED_AIRDROP_FALL_TIME)
		z.from_airdrop = true
		next_airdrop += interval

func _plant_synergy() -> void:
	if not run.has_passive("five_flora"): return
	var all_ids := {}
	for p: MintPlant in plants.values():
		if p.health > 0.0: all_ids[p.id] = true
	var multiplier := 1.0 + float(run.passive_value("five_flora")) if all_ids.size() >= 5 else 1.0
	for p: MintPlant in plants.values():
		if p.health <= 0.0: continue
		if p.damage_multiplier != multiplier:
			if p.id == "coffee_shroom" and run.has_passive("hypno_shroom"):
				p.damage_multiplier = multiplier
				continue
			# base_health already includes the static bonuses. The conditional
			# bonus uses the same fixed-value base, rather than multiplying them.
			var maximum := p.base_health + p.health_base_amount * (multiplier - 1.0)
			p.health = p.health / p.max_health * maximum
			p.max_health = maximum
			p.damage_multiplier = multiplier

func _statuses() -> void:
	var cooking_multiplier := maxf(1.0, float(run.passive_value("zombie_cooking")))
	for row: int in fire_lanes.keys():
		if now >= fire_lanes[row]: fire_lanes.erase(row)
	for z: MintZombie in zombies:
		if not z.targetable():
			if z.burn_tick > 0.0 and z.burn_tick <= minf(now, z.burn_until): z.burn_tick = now + 500.0
			continue
		if fire_lanes.has(z.row) and z.id != "winged":
			if z.burn_until <= now: z.burn_tick = now + 500.0
			z.burn_until = maxf(z.burn_until, now + 1000.0)
		while z.life > 0.0 and z.burn_tick > 0.0 and z.burn_tick <= minf(now, z.burn_until):
			var burn_damage := z.max_life * (0.01 if z.boss else 0.05)
			# Use the tick deadline, not the current frame, for overdue ticks.
			if z.butter_until > z.burn_tick: burn_damage *= cooking_multiplier
			var landed := z.damage(burn_damage, "pea_fire", z.burn_tick, run, waves.finished)
			if landed and z.life <= 0.0 and z.burn_tick <= z.burn_source_until:
				_credit_projectile_kill(z.burn_source)
			z.burn_tick += 500.0

func _update_projectiles(delta: float) -> void:
	if projectiles.is_empty(): return
	var remaining: Array[MintProjectile] = []
	var eligible := targets()
	# Bound each lane once. A moving target belongs to both lanes. Only
	# reject clear misses here; the ordered narrow phase still breaks ties.
	var lanes: Array[Array] = []
	var coverage: Array[Rect2] = []
	var field := Rect2()
	for row in lawn.shape.y:
		lanes.append([])
		coverage.append(Rect2())
	var boxes := {}
	for z in eligible:
		var box := z.bounds(lawn)
		boxes[z.get_instance_id()] = box
		var padded := box.grow(1.0)
		field = field.merge(padded) if field.has_area() else padded
		coverage[z.row] = coverage[z.row].merge(padded) if not lanes[z.row].is_empty() else padded
		lanes[z.row].append(z)
		if z.migration_to_row >= 0:
			var neighbor: int = z.migration_to_row if z.row == z.migration_from_row else z.migration_from_row
			coverage[neighbor] = coverage[neighbor].merge(padded) if not lanes[neighbor].is_empty() else padded
			lanes[neighbor].append(z)
	var orbit_hits_this_frame := {}
	var play_area := Rect2(-40, -40, t.WINDOW_WIDTH + 80, t.WINDOW_HEIGHT + 80)
	var bullet_radius := float(t.BULLET_RADIUS)
	const NO_TARGETS := []
	for p in projectiles:
		if p.orbit_owner != null and p.orbit_owner.health <= 0.0: continue
		var before := p.position
		var before_orbit := p.orbit_angle
		var orbiting := p.orbit_owner != null
		p.advance(delta, t, eligible, lawn)
		if p.type == "thorn_burst":
			if not _thorn_impact(p, before, eligible, boxes) and play_area.has_point(p.position):
				remaining.append(p)
			continue
		if p.type == "corn":
			if p.elapsed >= p.flight: _corn_impact(p, eligible)
			else: remaining.append(p)
			continue
		if p.type == "watermelon":
			if p.elapsed < p.flight or _watermelon_impact(p, eligible): remaining.append(p)
			continue
		var is_spore := p.type == "spore_small" or p.type == "spore_long"
		var in_lane := is_spore or p.type == "pea" or p.type == "sunflower_seed"
		var radius := bullet_radius * (0.6 if p.type == "sunflower_seed" else 1.0)
		var area := Rect2(before, Vector2.ZERO).expand(p.position).grow(radius)
		var candidate: MintZombie
		var best := INF
		var possible: Array = lanes[p.row] if in_lane else eligible
		if orbiting:
			# A satellite may cross its target between samples. Cull against
			# the full ring, not the chord between consecutive positions.
			var hub := p.orbit_owner.bounds.get_center()
			area = Rect2(hub, Vector2.ZERO).grow(p.orbit_radius + MintProjectile.ORBIT_EDGE_PAD)
		if not area.intersects(coverage[p.row] if in_lane else field): possible = NO_TARGETS
		for z: MintZombie in possible:
			var identity := z.get_instance_id()
			var box: Rect2 = boxes[identity]
			if not area.intersects(box, orbiting): continue
			if z.life <= 0.0 or p.hits.has(identity): continue
			if is_spore and z.id == "winged" and not p.anti_air: continue
			var priority: float
			if orbiting:
				var pair := [p.orbit_owner.get_instance_id(), identity]
				if orbit_hits_this_frame.has(pair) or not p.sweeps_orbit_contact(box, before_orbit, z.row < p.orbit_owner.cell.y): continue
				var hub := p.orbit_owner.bounds.get_center()
				priority = hub.distance_squared_to(hub.clamp(box.position, box.end))
			else:
				# A diagonal star can brush two sides of the swept AABB without touching the corner.
				if p.type == "star" and is_inf(MintProjectile.segment_entry(before, p.position, box.grow(radius))):
					continue
				priority = p.position.distance_squared_to(box.get_center()) if p.type == "star" else (box.position.x if p.heading > 0 else -box.end.x)
			if priority < best:
				candidate = z
				best = priority
		if candidate != null:
			var multiplier := 1.0 if (p.hits.is_empty() or is_spore) else float(t.PEA_PENETRATION_DAMAGE_MULTIPLIER)
			p.hits[candidate.get_instance_id()] = true
			if orbiting:
				orbit_hits_this_frame[[p.orbit_owner.get_instance_id(), candidate.get_instance_id()]] = true
			var hit_reason := "spore_air" if (is_spore and p.anti_air) else ("spore" if is_spore else "pea")
			if hit(candidate, p.amount * multiplier, hit_reason, p.source_plant):
				var target: Rect2 = boxes[candidate.get_instance_id()]
				var contact := p.position.clamp(target.position, target.end)
				if orbiting: contact = p.orbit_owner.bounds.get_center().clamp(target.position, target.end)
				elif in_lane: contact.x = target.position.x if p.heading > 0 else target.end.x
				projectile_contact.emit(p.type, p.element, contact, p.position - before, p.small_star)
			if p.type == "star" and p.split_enabled and not p.split_done:
				p.split_done = true
				for i in 2:
					var child := MintProjectile.new(p.position, p.row, p.amount * p.split_ratio, p.source_plant)
					child.type = "star"
					child.element = p.element
					child.slow = p.slow
					child.small_star = true
					child.velocity = Vector2.from_angle(run.rng.randf() * TAU) * float(t.STAR_BULLET_SPEED)
					remaining.append(child)
			if p.element == "fire" and candidate.life > 0: burn(candidate, 1000.0, p.source_plant)
			if p.element == "ice":
				candidate.slow_until = now + float(t.ICE_PEA_SLOW_DURATION)
				candidate.slow = p.slow
			if p.pierce <= 0: continue
			p.pierce -= 1
		if p.max_distance > 0.0 and p.traveled >= p.max_distance: continue
		if play_area.has_point(p.position): remaining.append(p)
	projectiles = remaining

func _thorn_impact(p: MintProjectile, before: Vector2, enemies: Array[MintZombie], boxes: Dictionary) -> bool:
	var first: MintZombie
	var first_entry := INF
	for z: MintZombie in enemies:
		# Winged immunity remains exactly as before: a ground thorn is not
		# a pea/star anti-air attack, nor can hidden or dead targets absorb it.
		if z.id == "winged" or not z.targetable(): continue
		var box: Rect2 = boxes[z.get_instance_id()]
		var entry := MintProjectile.segment_entry(before, p.position, box.grow(float(t.BULLET_RADIUS)))
		if entry < first_entry:
			first = z
			first_entry = entry
	if first == null: return false
	if not hit(first, p.amount, "thorn_burst", p.source_plant): return false
	p.position = before.lerp(p.position, first_entry)
	var hitbox: Rect2 = boxes[first.get_instance_id()]
	projectile_contact.emit("thorn_burst", "normal", p.position.clamp(hitbox.position, hitbox.end), p.velocity, false)
	return true

# Also used by the renderer. Keep the original tie breaks: first kernel, last melon.
func lob_target(p: MintProjectile, enemies: Array[MintZombie]) -> MintZombie:
	var target: MintZombie
	var nearest := float(t.CORN_KERNEL_HIT_TOLERANCE)
	for z in enemies:
		if z.row != p.row or z.id == "winged" or not z.targetable(): continue
		var dx := absf(z.center_x() - p.landing.x)
		if dx < nearest or (dx == nearest and (target == null or p.type == "watermelon")):
			target = z
			nearest = dx
	return target

func _corn_impact(p: MintProjectile, enemies: Array[MintZombie]) -> void:
	var target := lob_target(p, enemies) if p.corn_variant != "popcorn" else null
	lob_contact.emit(p, target)
	if p.corn_variant == "popcorn":
		var impact_col := clampi(lawn.cell_at(p.landing).x, 0, lawn.shape.x - 1)
		for z in enemies:
			if not z.targetable() or z.id == "winged": continue
			var dx := absf(z.center_x() - p.landing.x)
			var col := clampi(lawn.cell_at(z.bounds(lawn).get_center()).x, 0, lawn.shape.x - 1)
			if absi(z.row - p.row) <= 1 and absi(col - impact_col) <= 1 and dx <= lawn.tile_size.x * 1.5:
				hit(z, p.amount, "popcorn", p.source_plant)
	elif target != null:
		hit(target, p.amount, "corn", p.source_plant)
		if p.corn_variant == "butter" and target.life > 0.0:
			ButterSplash.apply_control(target, now, t)
	corn_landed.emit(p.corn_variant, p.landing, p.row, target)

func _watermelon_impact(p: MintProjectile, enemies: Array[MintZombie]) -> bool:
	var raw_cell := lawn.cell_at(p.landing)
	var impact_cell := raw_cell.clamp(Vector2i.ZERO, lawn.shape - Vector2i.ONE)
	var target := lob_target(p, enemies)
	lob_contact.emit(p, target)
	if target != null: _watermelon_hit(p, target, p.amount)
	if p.melon_hops_left > 0 or p.alloy_melon:
		watermelon_landed.emit(p.landing, impact_cell)
		watermelon_solid_landed.emit(p.landing, impact_cell, p.melon_color())
		if p.melon_hops_left > 0:
			_start_melon_hop(p)
			return true
		return false
	var splash_cell := raw_cell if p.melon_hop_index > 0 else impact_cell
	var base_splash := float(t.BULLET_DAMAGE) * (1.0 + float(run.passive_value("splash_watermelon")))
	for z: MintZombie in enemies:
		if z == target or not z.targetable() or z.id == "winged": continue
		var col := lawn.cell_at(Vector2(z.center_x(), p.landing.y)).x
		if lawn.contains(Vector2i(col, z.row)) and absi(col - splash_cell.x) <= 1 and absi(z.row - splash_cell.y) <= 1:
			_watermelon_hit(p, z, base_splash)
	watermelon_landed.emit(p.landing, impact_cell)
	watermelon_element_landed.emit(p.landing, impact_cell, p.element)
	return false

func _start_melon_hop(p: MintProjectile) -> void:
	p.melon_hops_left -= 1
	p.melon_hop_index += 1
	p.origin = p.landing
	p.position = p.origin
	# Sample a continuous front-facing angle; never query enemy positions.
	var hop_tiles := 1.55
	var max_slope := sin(deg_to_rad(36.0))
	var up := minf(max_slope, (p.origin.y - lawn.rect.position.y - 0.01) / (hop_tiles * lawn.tile_size.y))
	var down := minf(max_slope, (lawn.rect.end.y - p.origin.y - 0.01) / (hop_tiles * lawn.tile_size.y))
	var angle := run.rng.randf_range(-asin(clampf(up, 0.0, 1.0)), asin(clampf(down, 0.0, 1.0)))
	p.landing = p.origin + Vector2.from_angle(angle) * lawn.tile_size * hop_tiles
	p.row = clampi(lawn.cell_at(p.landing).y, 0, lawn.shape.y - 1)
	p.flight = 0.44 if p.melon_hop_index == 1 else 0.37
	p.arc = 23.0 if p.melon_hop_index == 1 else 17.0
	p.elapsed = 0.0

func _watermelon_hit(p: MintProjectile, target: MintZombie, amount: float) -> void:
	if not hit(target, amount, "watermelon", p.source_plant) or target.life <= 0.0:
		return
	if p.element == "ice":
		target.slow = p.slow
		target.slow_until = now + 1000.0
	elif p.element == "fire":
		burn(target, 2000.0, p.source_plant)

func _collect_deaths() -> void:
	var survivors: Array[MintZombie] = []
	for fallen in zombies:
		if fallen.mining == "escaped": continue
		if fallen.life > 0.0:
			survivors.append(fallen)
			continue
		if fallen.hypnotized:
			zombie_defeated.emit(fallen)
			continue
		zombies_defeated += 1
		if fallen.lethal_source in ["thorn", "thorn_burst"]:
			run.achievement_stats["thorn_kills"] = int(run.achievement_stats.get("thorn_kills", 0)) + 1
		if fallen.direction() < 0 and fallen.x > lawn.origin.x and fallen.x < lawn.origin.x + lawn.tile_size.x * 0.5 and fallen.lethal_source != "mower":
			if not mowers.any(func(m: Dictionary) -> bool: return int(m.get("row", -1)) == fallen.row and (m.get("used", false) or m.get("active", false))):
				run.achievement_stats["clutch_kill"] = true
		if endless and fallen.boss and fallen.id in t.BOSS_TYPES:
			endless_bosses_defeated += 1
			if endless_bosses_defeated >= 5:
				run.achievement_stats["endless_achieved"] = true
		ButterSplash.spread(self, fallen)
		zombie_defeated.emit(fallen)
		var amount := int(run.kill_coin_reward(fallen.coin) * fallen.reward_multiplier)
		if now < magnet_until: amount *= 2
		run.coins += amount
		if amount > 0: defeat_coins_credited.emit(amount)
		var spreads_fire := fallen.burn_until > now and run.has_passive("fire_spread")
		var spreads_ice := (fallen.slow_until > now or fallen.freeze_until > now) and run.has_passive("freeze_shatter")
		if not spreads_fire and not spreads_ice: continue
		var cell := Vector2i(lawn.cell_at(fallen.bounds(lawn).get_center()).x, fallen.row)
		if not lawn.contains(cell): continue
		for z in zombies:
			if z.life <= 0.0 or not z.targetable() or z.row != cell.y or lawn.cell_at(z.bounds(lawn).get_center()).x != cell.x: continue
			if spreads_fire:
				burn(z, float(run.passive_value("fire_spread")) * 1000.0, fallen.burn_source if fallen.burn_source_until > now else null, true)
				status_spread.emit("fire", fallen.bounds(lawn).get_center(), z.get_instance_id())
			if spreads_ice:
				z.slow_until = now + float(run.passive_value("freeze_shatter")) * 1000.0
				z.slow = 1.0 if fallen.freeze_until > now else fallen.slow
				status_spread.emit("ice", fallen.bounds(lawn).get_center(), z.get_instance_id())
	zombies = survivors

func _release_stacks() -> void:
	var groups := {}
	for z: MintZombie in zombies:
		if z.blocked != null and z.blocked.health <= 0.0:
			if z.id == "winged":
				z.blocked = null
				continue
			var key := [z.blocked, z.direction()]
			if not groups.has(key): groups[key] = []
			groups[key].append(z)
			z.blocked = null
	for actors: Array in groups.values():
		actors.sort_custom(func(a: MintZombie, b: MintZombie) -> bool: return a.x * a.direction() > b.x * b.direction())
		for i in actors.size(): actors[i].released_until = maxf(actors[i].released_until, now + i * float(t.ZOMBIE_STACK_RELEASE_DELAY))

func _separate_stacks() -> void:
	var lanes := {}
	for z: MintZombie in targets():
		if z.id == "winged" or z.migration_to_row >= 0: continue
		var key := Vector2i(z.direction(), z.row)
		if not lanes.has(key): lanes[key] = []
		lanes[key].append(z)
	var by_row := {}
	for key: Vector2i in lanes:
		if not by_row.has(key.y):
			by_row[key.y] = plants_in_row(key.y).filter(func(p: MintPlant) -> bool: return p.blocks)
		var lane: Array = lanes[key]
		var direction := key.x
		lane.sort_custom(func(a: MintZombie, b: MintZombie) -> bool:
			if floorf(a.x) == floorf(b.x): return a.get_instance_id() < b.get_instance_id()
			return direction * floorf(a.x) > direction * floorf(b.x))
		var previous: MintZombie
		for z: MintZombie in lane:
			var body := z.bounds(lawn)
			for p: MintPlant in by_row[key.y]:
				if body.intersects(p.bounds):
					z.stack_exempt = true
					break
			if previous != null and not previous.stack_exempt and not z.stack_exempt:
				var spaced_x := floorf(previous.x) - direction * float(t.ZOMBIE_STACK_MIN_SPACING)
				if direction * (floorf(z.x) - spaced_x) > 0.0: z.x = spaced_x
			previous = z
func _update_suns(delta: float, pointer: Vector2) -> void:
	var remaining: Array[MintSun] = []
	var total := 0
	var radius := float(t.SUN_RADIUS)
	var speed: float = t.SUN_INFLATION_SPEED_MULTIPLIER if run.has_passive("sun_inflation") else 1.0
	for drop in suns:
		if drop.state != "collecting" and Rect2(drop.position - Vector2.ONE * radius, Vector2.ONE * radius * 2).has_point(pointer):
			drop.state = "collecting"
		if drop.advance(delta, now, t, speed):
			sun += drop.value
			total += drop.value
			continue
		if drop.state == "waiting":
			if run.has_passive("auto_collect_sun"): drop.state = "collecting"
			elif now - drop.wait_since >= t.SUN_LIFETIME: continue
		remaining.append(drop)
	suns = remaining
	_credit_sun(total)

# Close only pickups already in flight, before taking the settlement snapshot.
func collect_pending_sun() -> void:
	var total := 0
	for i in range(suns.size() - 1, -1, -1):
		if suns[i].state == "collecting":
			sun += suns[i].value
			total += suns[i].value
			suns.remove_at(i)
	_credit_sun(total)

func _credit_sun(total: int) -> void:
	if total > 0:
		collected_sun += total
		sun_credited.emit(total)

func _update_mowers(delta: float) -> void:
	for mower: Dictionary in mowers:
		if not mower.used and zombies.any(func(z: MintZombie) -> bool:
			return z.targetable() and z.direction() < 0 and z.row == mower.row and z.x <= lawn.origin.x + 8):
			mower.used = true
			mower.active = true
			run.achievement_stats["triggered_mower"] = true
		if mower.active:
			var prev_x := float(mower.x)
			mower.x += (lawn.rect.size.x + 92.0) / float(t.MOWER_CROSS_TIME) * delta
			for z in targets():
				if z.row == mower.row and not z.boss and z.x <= float(mower.x) + 42.0 and z.x + z.width >= prev_x - 20.0:
					z.life = 0.0
					z.lethal_source = "mower"
			if mower.x >= lawn.rect.end.x + 60: mower.active = false





