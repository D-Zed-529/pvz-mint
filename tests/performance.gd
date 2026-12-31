extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	root.mode = Window.MODE_WINDOWED
	var args := OS.get_cmdline_user_args()
	root.size = Vector2i(1280,800)
	if args.has("small"): root.size = Vector2i(800,480)
	elif args.has("wide"): root.size = Vector2i(1200,720)
	var playable := args.has("play")
	var catalog := MintCatalog.from_baseline()
	var run := MintRun.new(catalog, 21)
	run.level = 15 if args.has("night") else 28
	run.passives = {"gatling_pea": "purple", "threepeater": "purple", "split_pea": "gold"}
	var contacts := OS.get_cmdline_user_args().has("contacts")
	if contacts: run.passives.thorn_nut = "gold"
	var peak_chips := 0
	var peak_crosses := 0
	var springs := OS.get_cmdline_user_args().has("springs")
	var stems := OS.get_cmdline_user_args().has("stems")
	if stems: run.passives.twin_sunflower = "blue"
	var spread := OS.get_cmdline_user_args().has("spread")
	if spread:
		run.passives.merge({"ice_fire":"gold","ice_pea":"purple","fire_pea":"gold","fire_spread":"white","freeze_shatter":"white"})
	var world := MintBattle.new(run)
	var view = load("res://scenes/battle.tscn").instantiate()
	view.state = world
	root.add_child(view)
	for y in 5:
		for x in 9:
			if playable and x not in [0,1,2,3,6]: continue
			var plant_id := "peashooter" if x < 6 else "wallnut"
			if stems and x < 6: plant_id = ["peashooter","sunflower","corn_thrower"][x%3]
			if springs: plant_id = "starfruit" if x < 5 else "wallnut"
			world.add_plant(plant_id, Vector2i(x, y))
	var field := OS.get_cmdline_user_args().has("field")
	var elements := OS.get_cmdline_user_args().has("elements")
	var peak_fx := 0
	if playable:
		for i in 15:
			var walker := world.add_zombie(i%5,["normal","conehead","buckethead"][i%3])
			walker.x = 684.0+64.0*floorf(i/5.0)
	for i in (0 if playable else 45):
		var actor := world.add_zombie(i % 5, ["imp", "football", "pole_vault"][i % 3] if field else "buckethead")
		if actor.id == "pole_vault": actor.upgraded = true
		actor.x = 690 + 21 * floorf(i / 5.0)
		actor.life = 43000
		actor.max_life = 43000
		actor.last_bite = 0 if field else 99999
		if field and OS.get_cmdline_user_args().has("stagger"): actor.last_bite = -i * 41.0
	view.set_physics_process(false)
	view.set_process(false)
	if args.has("cadence"):
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
		print("READY ", Time.get_ticks_msec())
	var times := PackedFloat64Array()
	var model_ms := PackedFloat64Array()
	var sprites_ms := PackedFloat64Array()
	var peak := 0
	var shots := PackedInt32Array()
	var scene_nodes := PackedInt32Array()
	for i in 210:
		var start := Time.get_ticks_usec()
		if contacts and i in [35,127]:
			for p: MintPlant in world.plants.values():
				if p.id=="wallnut": p.damage(p.max_health*0.37,world.now,run)
		if (stems or springs) and i % 20 == 0:
			# Controlled, staggered body impulses on a full board; no production damage changes.
			for p: MintPlant in world.plants.values():
				var struck: bool = p.id == "wallnut" if springs else p.cell.x < 6
				if struck and (p.cell.y+int(i/20))%2 == 0: p.damage(1.0,world.now,run)
		if spread and i % 12 == 0:
			# One short-lived carrier beside a real crowd per 200ms, identical before/after.
			var carrier := world.add_zombie(2,"normal",false)
			carrier.x = world.zombies[7].x
			world.burn(carrier,1000.0)
			carrier.slow_until = world.now + 1000.0
			carrier.slow = 0.4
			world.hit(carrier,carrier.life+1.0,"pea")
		world.advance(1.0 / 60.0)
		if elements:
			# Synthetic presentation load only; clear before the next simulation tick.
			for j in world.zombies.size():
				var actor: MintZombie = world.zombies[j]
				if j % 2 == 0: actor.slow_until = world.now + 700.0
				if j % 3 == 0: actor.burn_until = world.now + 750.0
				if j % 5 == 0: actor.freeze_until = world.now + 500.0
			for j in 8:
				view.art.projectile_fx.contact("star" if j % 4 < 2 else "pea","ice" if j % 2 == 0 else "fire",
					Vector2(500+34*j,148+(j+i)%5*82),Vector2.RIGHT,world.now,false)
		if contacts and i in [35,81,127,173]:
			# Repeat only the visual cross; don't inject kills into the stress scene.
			for x in [2,4,6]:
				var cell := Vector2i(x,2)
				var tile := world.lawn.cell_rect(cell)
				var areas: Array[Rect2] = [world.lawn.clipped_area(cell,Vector2i.RIGHT),world.lawn.clipped_area(cell,Vector2i.DOWN)]
				view.art.plant_strikes.play("mine",Vector2(tile.get_center().x,tile.end.y-15),areas,world.now,world.t.POTATO_EXPLOSION_DURATION,false,false)
		var sim := Time.get_ticks_usec()
		view._process(1.0 / 60.0)
		var canvas := Time.get_ticks_usec()
		if contacts:
			peak_chips = maxi(peak_chips,view.art.plant_strikes.shell_chips.size())
			peak_crosses = maxi(peak_crosses,view.art.plant_strikes.active.size())
		if elements:
			peak_fx = maxi(peak_fx,view.art.projectile_fx.bursts.size())
			for actor: MintZombie in world.zombies:
				actor.slow_until = 0.0
				actor.burn_until = 0.0
				actor.freeze_until = 0.0
		if spread and view.art.projectile_fx.get("relays") != null:
			peak_fx = maxi(peak_fx, view.art.projectile_fx.get("relays").size())
		peak = maxi(peak, world.projectiles.size())
		await process_frame
		if i >= 30:
			times.append((Time.get_ticks_usec() - start) / 1000.0)
			model_ms.append((sim - start) / 1000.0)
			sprites_ms.append((canvas - sim) / 1000.0)
			shots.append(world.projectiles.size())
			scene_nodes.append(get_node_count())
	if args.has("snapshot"):
		# Compare deterministic gameplay outside the measured section. Skip
		# ObjectIDs, which change when presentation nodes are removed.
		print("FINAL ", world.zombies.map(func(z): return [z.row, z.x, z.life, z.upgraded]),
			" ", world.plants.values().map(func(p): return [p.health, p.last_shot, p.last_rear]),
			" ", world.projectiles.map(func(p): return [p.type, p.position, p.heading, p.pierce, p.element]))
	if field:
		var grips := 0
		for visual in view.art.peeks.values():
			if visual.has("meal") and visual.meal.visible: grips += 1
		print("Active grip meshes: ", grips)
	if elements:
		print("MOTION synthetic 8 elemental contacts/tick, peak live bursts ",peak_fx," (model time includes fixture setup)")
	if spread: print("MOTION carrier defeats ",world.zombies_defeated,", peak transfers ",peak_fx)
	if contacts:
		print("MOTION real thorn wear x2 + synthetic concurrent crosses. peak shells ",peak_chips," / crosses ",peak_crosses,
			"; ended ",view.art.plant_strikes.shell_chips.size(),"/",view.art.plant_strikes.active.size()," RNG ",run.rng.state)
	if args.has("cadence"):
		_report_cadence(times,model_ms,sprites_ms,shots,scene_nodes)
		# The viewport texture can report a scaled logical size. Read pixels
		# exactly once after measuring; never use movie frames for cadence.
		if DisplayServer.get_name() != "headless":
			print("MOTION window ",root.size," logical ",root.get_visible_rect().size," transform ",root.get_final_transform().get_scale()," readback ",root.get_texture().get_image().get_size())
		print("MOTION seed 21 clock ",world.now," RNG ",run.rng.state," KOs ",world.zombies_defeated," coins ",run.coins)
	times.sort()
	model_ms.sort()
	sprites_ms.sort()
	print("STRESS: %d plants, %d zombies, up to %d projectiles, viewport %s; frame median %.2f ms, p95 %.2f ms; model %.2f ms, sprites %.2f ms median" % [
		world.plants.size(), world.zombies.size(), peak, str(root.get_texture().get_size()),
		times[89], times[170], model_ms[89], sprites_ms[89]])
	await preload("scene_cleanup.gd").finish(self, view)
	quit()

# Same raw 180 samples as the original stress test. Awaiting another process
# frame includes driver, rendering, scheduling and idle work; not GPU time.
func _report_cadence(total: PackedFloat64Array, sim: PackedFloat64Array, sprite: PackedFloat64Array,
	shots: PackedInt32Array, scene_nodes: PackedInt32Array) -> void:
	var other := PackedFloat64Array()
	var sum := 0.0
	var miss60 := 0
	var miss30 := 0
	for i in total.size():
		sum += total[i]
		if total[i] > 1000.0/60.0: miss60 += 1
		if total[i] > 1000.0/30.0: miss30 += 1
		other.append(total[i]-sim[i]-sprite[i])
	var logic := sim.duplicate()
	var visuals := sprite.duplicate()
	logic.sort()
	visuals.sort()
	other.sort()
	var slow := 0
	var peaks := []
	for i in total.size():
		if total[i]>total[slow]: slow=i
		if i>0 and (shots[i]-shots[i-1]>60 or sprite[i]>visuals[176]):
			peaks.append([i+30,shots[i],shots[i]-shots[i-1],scene_nodes[i]-scene_nodes[i-1],snappedf(sprite[i],0.01)])
	print("MOTION [tick,shots,delta shots,delta nodes,prep ms] ",peaks)
	print("MOTION %d samples, %.1f fps; misses 60/30 %d/%d; p95 model %.2f, prep %.2f, other %.2f ms" % [
		total.size(),1000.0*total.size()/sum,miss60,miss30,logic[170],visuals[170],other[170]])
	print("MOTION worst tick %d total %.2f model %.2f prep %.2f other %.2f ms" % [
		slow+30,total[slow],sim[slow],sprite[slow],total[slow]-sim[slow]-sprite[slow]])


