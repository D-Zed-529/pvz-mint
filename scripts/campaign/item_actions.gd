extends RefCounted
class_name MintItems

# Combat items share one deadline, measured on the same clock as planting.
const ACTIVE_COOLDOWN_MS := 2000.0

static func remaining_cooldown(world: MintBattle) -> float:
	return maxf(0.0, world.active_item_until - world.now)

static func _refresh_plant_cards(world: MintBattle) -> void:
	var count := int(world.run.passive_value("tool_juggler"))
	if count <= 0: return
	var waiting: Array[String] = []
	var order := world.run.plant_loadout
	for id: String in order:
		if world.remaining_cooldown(id) > 0.0: waiting.append(id)
	waiting.sort_custom(func(a: String, b: String) -> bool:
		var a_left := world.remaining_cooldown(a)
		var b_left := world.remaining_cooldown(b)
		return order.find(a) < order.find(b) if a_left == b_left else a_left > b_left)
	for index in mini(count, waiting.size()):
		var id := waiting[index]
		world.cooldowns[id] = maxf(world.now, float(world.cooldowns[id]) - 1000.0)

static func activate_in_battle(world: MintBattle, key: String, position: Vector2,
		target_card: String = "", target_item: String = "") -> bool:
	var run := world.run
	if world.done or remaining_cooldown(world) > 0.0 or not run.active_items.has(key): return false
	var id := key.get_slice("|", 0)
	var rarity := key.get_slice("|", 1)
	if id == "shopping_catalog": return false
	var value: Variant = run.catalog.value(run.catalog.items[id], rarity)
	var cell := world.lawn.cell_at(position)
	var plant: MintPlant = world.plants.get(cell)
	var has_plant := plant != null and plant.is_live_plant()
	match id:
		"watering_can":
			if target_card not in run.plant_loadout or world.remaining_cooldown(target_card) <= 0.0: return false
			world.cooldowns[target_card] = maxf(world.now, float(world.cooldowns.get(target_card, 0.0)) - float(value) * 1000.0)
		"first_aid":
			if not has_plant or plant.health >= plant.max_health: return false
			plant.health = minf(plant.max_health, plant.health + float(value))
		"pumpkin":
			if not has_plant: return false
			var pv := float(value)
			if plant.has_pumpkin_shell:
				var extra := maxf(0.0, plant.shield - plant.pumpkin_max)
				if extra + pv <= plant.shield: return false
				plant.pumpkin_max = maxf(plant.pumpkin_max, pv)
				plant.shield = extra + pv
			else:
				plant.has_pumpkin_shell = true
				plant.pumpkin_max = pv
				plant.shield += pv
			plant.shield_max = maxf(plant.shield_max, plant.shield)
		"fertilizer":
			if not has_plant or plant.id not in ["sunflower", "peashooter"]: return false
			var expires := world.now + float(value) * 1000.0
			if expires <= plant.fertilizer_until: return false
			plant.fertilizer_until = expires
		"garlic", "spikeweed":
			if not world.lawn.contains(cell) or world.plants.has(cell) or cell in world.tombstones or world.writer_blocks_cell(cell): return false
			var placed := world.add_plant(id, cell, float(value) if id == "garlic" else 300.0)
			if id == "spikeweed": placed.expiry = world.now + float(value) * 1000.0
			world.plant_placed.emit(placed)
		"ice_shroom":
			var until := world.now + float(value) * 1000.0
			var applied := false
			for z in world.targets():
				if z.boss or z.cold_freeze_until >= until: continue
				z.cold_freeze_until = until
				z.freeze_until = maxf(z.freeze_until, until)
				applied = true
			if not applied: return false
		"mint":
			world.apply_mint(float(value))
		"melon_meteor":
			if not world.lawn.contains(cell): return false
			var area := world.lawn.clipped_area(cell, Vector2i.ONE)
			for z in world.targets():
				if world.lawn.hits_area(z, area): world.hit(z, float(value), "melon_meteor")
			world.melon_impact.emit(cell, area)
		"coin_magnet": world.magnet_until = maxf(world.magnet_until, world.now + float(value) * 1000.0)
		"sun_battery":
			# Shift the whole cluster, not individual suns: the outer drops
			# must stay reachable even when released against a viewport edge.
			var count := int(value)
			var last := Vector2((mini(4, count) - 1) * 18.0, floorf((count - 1) / 4.0) * 18.0)
			var safe := world.lawn.rect.grow(-float(world.t.SUN_RADIUS))
			var start := (position - last * 0.5).clamp(safe.position, safe.end - last)
			for i in count:
				var pos := start + Vector2(i % 4, floori(i / 4.0)) * 18.0
				var drop := world.spawn_sun(pos, pos.y)
				drop.state = "waiting"
				drop.wait_since = world.now
		"time_hourglass":
			var targets := world.targets().filter(func(z: MintZombie) -> bool: return not z.boss)
			if targets.is_empty(): return false
			for z: MintZombie in targets:
				var old_x := z.x
				z.x = clampf(z.x - z.direction() * float(value) * world.lawn.tile_size.x,
					world.lawn.origin.x - z.width, maxf(old_x, world.t.ZOMBIE_SPAWN_X))
				if z.id == "pole_vault" and z.action_at >= 0.0:
					# Move the entire arc by the actual (possibly clipped) displacement.
					var shift := z.x - old_x
					z.jump_origin += shift
					z.jump_target += shift
					if z.jump_pause_at < 0.0: z.jump_pause_at = world.now
				z.hourglass_until = world.now + float(value) * 500.0
				z.released_until = maxf(z.released_until, z.hourglass_until)
				z.attacking = false
		"wrench":
			if not world.lawn.contains(cell): return false
			var row := cell.y
			if world.mowers.any(func(m: Dictionary) -> bool: return not bool(m.get("used", false)) and int(m.get("row", -1)) == row):
				return false
			world.mowers.append({"row": row, "x": world.lawn.origin.x - 32, "active": false, "used": false})
		"lucky_coin":
			var coins := run.rng.randi_range(value[0], value[1])
			run.coins += coins
			world.coin_credited.emit(coins, position)
		"copy_glove":
			if not run.active_items.has(target_item) or target_item.begins_with("copy_glove|"): return false
			if run.catalog.rarities.find(target_item.get_slice("|", 1)) > run.catalog.rarities.find(rarity): return false
			run.active_items[target_item] += 1
		_: return false
	world.active_item_until = world.now + ACTIVE_COOLDOWN_MS
	run.achievement_stats["used_active_items"] = true
	_refresh_plant_cards(world)
	consume(run, key)
	return true

static func use_lucky_coin(run: MintRun, key: String) -> int:
	if not key.begins_with("lucky_coin|") or not run.active_items.has(key): return -1
	var value: Array = run.catalog.value(run.catalog.items.lucky_coin, key.get_slice("|", 1))
	var coins := run.rng.randi_range(value[0], value[1])
	run.coins += coins
	run.achievement_stats["used_active_items"] = true
	consume(run, key)
	return coins

static func consume(run: MintRun, key: String) -> void:
	if not run.has_passive("alchemist") or run.rng.randf() >= float(run.passive_value("alchemist")):
		run.consume_item(key)
