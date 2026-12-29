extends SceneTree

func _initialize() -> void:
	call_deferred("_film")

func _film() -> void:
	var args := OS.get_cmdline_user_args()
	var folder := args[0]
	var identity := args[1]
	var old_art := args.has("before")
	var dense := args.has("dense")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800, 480) if args.has("small") else Vector2i(1200, 720)
	var run := MintRun.new(MintCatalog.from_baseline(), 419)
	if identity == "fire": run.passives = {"fire_pea": "gold", "star_fire": "gold"}
	if identity == "ice": run.passives = {"ice_pea": "purple", "cold_star": "purple"}
	if dense: run.passives.merge({"threepeater": "purple", "gatling_pea": "purple", "split_pea": "white"})
	var world := MintBattle.new(run)
	world.waves.next_regular_ms = 30000.0
	world.next_sky = 30000.0
	var view = load("res://scenes/battle.tscn").instantiate()
	view.state = world
	root.add_child(view)
	var shooter := world.add_plant("peashooter", Vector2i(2, 1))
	var star := world.add_plant("starfruit", Vector2i(5, 3))
	if args.has("look"):
		world.sun = 400
		await process_frame
		await process_frame
		var seed: Texture2D = view.cards.starfruit.figure.texture
		var figure: Sprite2D = view.art.peeks[star.get_instance_id()].sprite
		view._select("starfruit")
		if figure.texture != view.preview.texture or (figure.texture != seed and figure.texture.atlas != seed): return _fail("starfruit seed, ghost and battle share the same art")
		view._cancel()
		if not await _capture(folder, identity + "-idle"): return _fail("idle star portrait")
	var front := world.add_zombie(1, "buckethead", false)
	front.x = 652.0
	if dense:
		var behind := world.add_zombie(1, "buckethead", false)
		behind.x = 112.0
	var rear := world.add_zombie(3, "buckethead", false)
	rear.x = 135.0
	var diagonal := args.has("diagonal")
	var diagonals := {}
	if diagonal:
		for sign_y in [-1, 1]:
			var target := world.add_zombie(star.cell.y + sign_y, "buckethead", false)
			target.x = star.bounds.get_center().x + world.lawn.tile_size.y * 0.95
			diagonals[sign_y] = [target, target.life]
	var first_health := front.life
	var star_health := rear.life
	var seen := {}
	var contacts := {}
	var ice_hits: Array[Dictionary] = []
	if not old_art:
		world.connect("projectile_contact", func(kind: String, element: String, _at: Vector2, direction: Vector2, _small: bool) -> void:
			contacts[kind] = [element, direction]
			if diagonal and kind == "star" and element == "ice" and args.has("shards"):
				ice_hits.append({"born":world.now, "at":view.art.projection.point(_at)})
			if diagonal and kind == "star" and direction.x > 0.0 and absf(direction.y) > 0.0:
				contacts[int(signf(direction.y))] = world.now)
	await create_timer(0.065).timeout
	if not await _capture(folder, identity + "-release"): return _fail("first muzzle frame")
	if args.has("launch"):
		var volley: Dictionary = view.art.plant_launch.volleys[shooter.get_instance_id()]
		var star_volley: Dictionary = view.art.plant_launch.volleys[star.get_instance_id()]
		if view.art.plant_launch.star_tips.size() != 5:
			return _fail("all elemental variants use the five painted tips")
		if volley.ports.size() != (4 if dense else 1) or star_volley.ports.size() != 5:
			return _fail("one effect per actual pea nozzle or star direction")
		if dense:
			var front_rows := []
			var backs := 0
			for port: Dictionary in volley.ports.values():
				if port.direction == Vector2.LEFT: backs += 1
				else: front_rows.append(port.slot)
			if backs != 1 or front_rows != [0, 1, 2]: return _fail("rear nozzle and authentic three-lane headings")
			if diagonal:
				var width := 0.0
				var emerging := 0
				var total := 0
				var rear_size := 0.0
				for shot: MintProjectile in world.projectiles:
					if shot.type != "pea": continue
					var sprite: Sprite2D = view.art.peeks[shot.get_instance_id()].sprite
					var size := sprite.texture.get_size() * sprite.scale
					if shot.heading < 0:
						rear_size = maxf(size.x, size.y)
						continue
					width = maxf(width, maxf(size.x, size.y))
					if sprite.modulate.a < 0.95: emerging += 1
					total += 1
				var plain_star: bool = view.art.textures.has(view.art.EFFECTS + "star_projectile")
				print("VOLLEY ", identity, " window=", root.size, " forward=", total, " peak=", snappedf(width, 0.1), " emerging=", emerging, " reverse=", rear_size, " plain_star_loaded=", plain_star)
				if total != 12 or not is_equal_approx(rear_size, 29.0):
					return _fail("three four-shot lanes plus one independent rear projectile")
				if width > 17.1 or emerging == 0 or view.art.plant_launch.packed_peas.size() != total:
					return _fail("the front burst covered the three painted heads")
				if plain_star != (identity == "plain"):
					return _fail("elemental volley must use the atlas without loading unused plain stars")
			if args.has("lane-wake"):
				var row_wakes: Array = view.art.plant_launch.marks.filter(func(mark: Dictionary) -> bool: return mark.get("lane_wake", false))
				if row_wakes.size() != 3: return _fail("each of three real forward gatling ports opens one separate split wake")
				var visible_peas := 0
				var emerging_peas := 0
				for shot: MintProjectile in world.projectiles:
					if shot.type == "pea" and shot.heading > 0 and view.art.plant_launch.pea_departure(shot) < 0.88: visible_peas += 1
					if shot.type == "pea" and shot.heading > 0 and view.art.plant_launch.pea_opacity(shot) < 0.95: emerging_peas += 1
				if visible_peas < 3 or view.art.plant_launch.packed_peas.size() != 12:
					return _fail("twelve real projectiles keep their original trajectories but emerge gradually")
				if emerging_peas < 1: return _fail("packed shots do not mask the painted group of barrels on the early frames")
	await create_timer(0.155).timeout
	if (diagonal or args.has("lane-wake")) and not view.art.plant_launch.packed_peas.is_empty():
		return _fail("the rendered projectiles return to full size after clearing the barrels")
	for p in world.projectiles:
		if p.type == "pea" or p.type == "star": seen[p.type] = p.element
		if p.type == "star" and args.has("facets"):
			var face: AtlasTexture = view.art.peeks[p.get_instance_id()].sprite.texture
			if face.atlas.resource_path.get_file() != "star_projectile.png" or face.region != Rect2(47, 28, 1155, 1128):
				return _fail("real stars show the full faceted face")
	var pea_element := "normal" if identity == "plain" else identity
	var star_element := "star" if identity == "plain" else identity
	if seen.get("pea") != pea_element or seen.get("star") != star_element:
		return _fail("authentic pea and star shots should inherit the chosen element")
	if not old_art:
		var planted: Sprite2D = view.art.peeks[star.get_instance_id()].sprite
		if planted.material != view.cards.starfruit.figure.material: return _fail("planted star should match the tray element")
	if shooter.last_shot <= 0.0 or star.last_shot <= 0.0 or not await _capture(folder, identity + "-flight"):
		return _fail("the sources must visibly fire")
	if diagonal:
		while (not contacts.has(-1) or not contacts.has(1)) and world.now < 700.0: await physics_frame
		if not contacts.has(-1) or not contacts.has(1): return _fail("both oblique paths must actually hit")
		for sign_y in diagonals:
			var target: MintZombie = diagonals[sign_y][0]
			if target.life >= diagonals[sign_y][1]: return _fail("diagonal direction has no real contact")
			if identity == "ice" and target.slow_until <= world.now: return _fail("missing diagonal slow")
			if identity == "fire" and target.burn_until <= world.now: return _fail("missing diagonal burn")
		await create_timer(0.052).timeout
		if not await _capture(folder, identity + "-diagonal"): return _fail("simultaneous diagonal hits")
		print("CROSS real star hits (ms): ", contacts[-1], ", ", contacts[1])
	if identity == "ice" and args.has("stacked"):
		front.butter_until = world.now + 3000.0
		front.freeze_until = front.butter_until
	while front.life == first_health and world.now < 1900.0: await physics_frame
	await create_timer(0.065).timeout
	if front.life >= first_health or not await _capture(folder, identity + "-pea-hit"):
		return _fail("the front bucket should take pea damage")
	if identity == "fire" and front.burn_until <= world.now: return _fail("fire pea duration contract")
	if identity == "ice" and (front.slow_until <= world.now or not is_equal_approx(front.slow, 0.4)): return _fail("ice pea slows the real target")
	if identity == "ice" and args.has("stacked"):
		var status: Dictionary = view.art.peeks[front.get_instance_id()].statuses
		if not status.butter.visible or not status.frost.visible or not status.slow.visible:
			return _fail("true ice hit remains readable over three independent statuses")
	while rear.life == star_health and world.now < 2500.0: await physics_frame
	await create_timer(0.065).timeout
	if rear.life >= star_health or not await _capture(folder, identity + "-star-hit"):
		return _fail("the rear bucket should take star damage")
	if identity == "fire" and rear.burn_until <= world.now: return _fail("fire star duration contract")
	if identity == "ice" and (rear.slow_until <= world.now or not is_equal_approx(rear.slow, 0.3)): return _fail("ice star slows the real target")
	if not old_art:
		if not contacts.has("pea") or not contacts.has("star") or contacts.pea[0] != pea_element or contacts.star[0] != star_element:
			return _fail("visual events must come from the real damage and preserve kind and element")
		if Vector2(contacts.pea[1]).x <= 0.0 or Vector2(contacts.star[1]).x >= 0.0:
			return _fail("visual impact must follow projectile travel direction")
		if view.art.get("projectile_fx").get("bursts").is_empty(): return _fail("the scene must display a short impact")
	if identity == "ice" and args.has("shards"):
		var fx: MintProjectileEffects = view.art.projectile_fx
		if not fx.bursts.any(func(hit: Dictionary) -> bool: return hit.art == "star_ice"):
			return _fail("missing ice star impact")
		for flight in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			var shard := MintProjectileEffects.ice_offset(flight, 0, 0.55)
			if shard.y >= 0.0 or shard.x * flight.x > 0.0: return _fail("ice shard crossed the coat or fell through the turf")
		var held_time := fx.now
		view.paused = true
		await create_timer(0.08).timeout
		if fx.now != held_time: return _fail("impact clock moved on pause")
		view.paused = false
		await create_timer(0.21).timeout
		# The next diagonal volley can arrive exactly at the decay check. It must
		# match a real, later collision; the paused cohort is never allowed to linger.
		if diagonal:
			var fresh := 0
			for h: Dictionary in fx.bursts:
				if h.art != "star_ice": continue
				if h.born <= held_time or fx.now - h.born >= MintProjectileEffects.CONTACT_TIME:
					return _fail("stale star shards across pause")
				if not ice_hits.any(func(ev: Dictionary) -> bool: return ev.born == h.born and ev.at == h.at):
					return _fail("no authentic collision for a later volley")
				fresh += 1
			if fresh:
				print("MOTION paused cohort cleared: held ", held_time, ", checked ", fx.now, ", new collisions ", fresh)
				await create_timer(0.21).timeout
		if rear.slow_until <= world.now or fx.bursts.any(func(hit: Dictionary) -> bool: return hit.art == "star_ice"):
			return _fail("shards must clear before the slow status")
	if identity == "fire" and args.has("star-lift"):
		if not view.art.projectile_fx.bursts.any(func(burst: Dictionary) -> bool: return burst.art == "star_fire"):
			return _fail("actual fire star hit shows its own short-lived flare")
		await create_timer(0.16).timeout
		var burn: Dictionary = view.art.peeks[rear.get_instance_id()].statuses
		if not burn.flame.visible or view.art.projectile_fx.bursts.any(func(burst: Dictionary) -> bool: return burst.art == "star_fire"):
			return _fail("star flare clears while the original leg fire remains active")
		if not await _capture(folder, "fire-star-burning"): return _fail("sustained flame after the flare")
	if identity == "fire" and args.has("close"):
		var nearby := world.add_zombie(1, "buckethead", false)
		nearby.x = shooter.bounds.end.x + 53.0
		nearby.speed = 0.0
		var health := nearby.life
		while nearby.life >= health and world.now < 6000.0: await physics_frame
		await create_timer(0.060).timeout
		if nearby.life >= health or nearby.burn_until <= world.now or not await _capture(folder, "fire-close-hit"):
			return _fail("close hit still ignites and presents actual contact")
		await create_timer(0.22).timeout
		var burn: Dictionary = view.art.peeks[nearby.get_instance_id()]
		if not burn.statuses.flame.visible or not await _capture(folder, "fire-close-burn"):
			return _fail("fire status remains after impact has cleared")
	print("PASS: %s authentic pea and star travel, damage, status and impact" % identity)
	quit()

func _capture(folder: String, filename: String) -> bool:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().save_png(folder.path_join(filename + ".png")) == OK

func _fail(reason: String) -> void:
	printerr("FAIL: " + reason)
	quit(1)
