extends SceneTree
## Two real alternating peas finish one carrier. The enabled passives must
## transfer to eligible neighbors only; the illustrator never tests for range.
func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var baseline := args.has("baseline")
	var captures := DisplayServer.get_name() != "headless" and not args.is_empty() and DirAccess.dir_exists_absolute(args[0])
	var fire := args.has("fire")
	var ice := args.has("ice")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800,480) if args.has("small") else Vector2i(1200,720)
	var run := MintRun.new(MintCatalog.from_baseline(),597)
	run.passives = {"ice_fire":"gold","ice_pea":"purple","fire_pea":"gold"}
	if fire: run.passives.fire_spread = "white"
	if ice: run.passives.freeze_shatter = "white"
	var world := MintBattle.new(run)
	world.next_sky = 30000.0
	world.waves.next_regular_ms = 30000.0
	var close := world.add_plant("peashooter",Vector2i(3,2))
	var rear := world.add_plant("peashooter",Vector2i(2,2))
	rear.element_index = 1
	var carrier := world.add_zombie(2,"normal",false)
	var origin := world.lawn.cell_rect(Vector2i(5,2)).get_center().x
	carrier.x = origin - 28.0 - carrier.width * 0.5
	carrier.speed = 0.0
	carrier.life = 1.5 * float(world.t.BULLET_DAMAGE)
	var high := world.add_zombie(2,"football",false)
	high.x = origin + 12.0 - high.width * 0.5
	var low := world.add_zombie(2,"imp",false)
	low.x = origin + 22.0 - low.width * 0.5
	var excluded := world.add_zombie(1,"conehead",false)
	excluded.x = origin - excluded.width * 0.5
	var far := world.add_zombie(2,"buckethead",false)
	far.x = origin + world.lawn.tile_size.x - far.width * 0.5
	for z: MintZombie in [high,low,excluded,far]:
		z.speed = 0.0
	var stage = load("res://scenes/battle.tscn").instantiate()
	stage.state = world
	root.add_child(stage)
	stage.set_process(false)
	stage.set_physics_process(false)
	var fx = stage.art.projectile_fx
	var seen := []
	world.projectile_contact.connect(func(_kind,element,_at,_direction,_small): seen.append(element))
	await process_frame
	var elapsed := -1
	var awarded := -1
	var death := -1.0
	var count := (int(fire)+int(ice))*2
	var max_live := 0
	var paused_tips := []
	for frame in 128:
		if elapsed == 2: stage.paused = true
		if elapsed == 5: stage.paused = false
		var prev := world.now
		stage._physics_process(1.0/30.0)
		stage._process(1.0/30.0)
		if stage.paused and (world.now != prev or fx.now != prev): return _fail("paused clock drift")
		if frame == 0:
			if world.projectiles.size() != 2: return _fail("two real projectiles required")
			close.last_shot = 30000.0
			rear.last_shot = 30000.0
		if world.zombies_defeated == 0:
			if captures: await RenderingServer.frame_post_draw
			continue
		elapsed += 1
		if elapsed == 0:
			if seen != ["fire","ice"] or carrier.life > 0.0: return _fail("expected fire then ice")
			death = world.now
			awarded = run.coins
			for other: MintZombie in [high,low]:
				if other.life != other.max_life or other.freeze_until > world.now: return _fail("relay is neither damage nor freeze")
				if other.burn_until != (death+2000.0 if fire else 0.0): return _fail("burn duration")
				if other.slow_until != (death+2000.0 if ice else 0.0) or (ice and other.slow != carrier.slow): return _fail("slow duration")
			print("MOTION death ", death, "ms; hit order ",seen,", effect families fire/ice ",fire,"/",ice,", reward ",awarded)
		for other: MintZombie in [excluded,far]:
			if other.life < other.max_life or other.slow_until > 0.0 or other.burn_until > 0.0: return _fail("spread out of bounds")
		if not baseline:
			var links: Array = fx.relays
			max_live = maxi(max_live,links.size())
			if world.now - death < 167.0 and links.size() != count: return _fail("missing or duplicate trail")
			if world.now - death > 310.0 and not links.is_empty(): return _fail("transfer outlived cue")
			var received := {}
			for link: Dictionary in links:
				if (link.tag == "slow" and not ice) or (link.tag == "flame" and not fire): return _fail("unearned transfer")
				var pair := str(link.target) + ":" + str(link.tag)
				if received.has(pair): return _fail("duplicate destination")
				received[pair] = true
				if link.target not in [high.get_instance_id(),low.get_instance_id()]: return _fail("visual attached to an unaffected unit")
				var status: Sprite2D = stage.art.peeks[link.target].statuses[link.tag]
				if not status.visible or fx.to_global(link.tip).distance_to(status.global_position) > 0.05: return _fail("detached endpoint")
			if elapsed == 2: paused_tips = links.map(func(link): return link.tip)
			if stage.paused and paused_tips != links.map(func(link): return link.tip): return _fail("transfer moved on pause")
		if captures: await RenderingServer.frame_post_draw
		if captures and elapsed in [2,7,15] and root.get_texture().get_image().save_png(args[0].path_join("spread-%d.png"%elapsed)) != OK:
			return _fail("capture")
		if world.now > death + 2080.0:
			for other: MintZombie in [high,low]:
				var v: Dictionary = stage.art.peeks[other.get_instance_id()]
				if fire and (v.statuses.flame.visible or other.life != other.max_life * 0.8): return _fail("burn ticks or expiry")
				if not fire and other.max_life != other.life: return _fail("unexpected damage without fire")
				if ice and v.statuses.slow.visible: return _fail("slow expiry")
			if awarded != run.coins or world.zombies_defeated != 1: return _fail("combat accounting changed")
			break
	if elapsed < 65: return _fail("missing end of effect")
	print("MOTION live connections ",max_live,", ending health ",high.life,"/",low.life)
	var layer: WeakRef = weakref(fx)
	root.remove_child(stage)
	stage.queue_free()
	await process_frame
	await process_frame
	if layer.get_ref() != null: return _fail("stale scene")
	print("PASS: actual mixed projectile kill, same-tile statuses, exclusions, pause, expiry, health, reward and teardown")
	quit()

func _fail(reason: String) -> void:
	printerr("FAIL: "+reason)
	quit(1)
