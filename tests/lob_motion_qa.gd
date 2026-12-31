extends SceneTree
## Five real launches. Kill both kinds of target mid-flight, then check that
## horizontal steps and vertical acceleration never change, including on a miss.
const DT := 1.0 / 60.0
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, reason: String) -> void:
	if not ok:
		failures += 1
		if failures < 8: printerr("FAIL: ", reason)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var capture := args.size() > 0 and DisplayServer.get_name() != "headless"
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1200,720)
	var run := MintRun.new(MintCatalog.from_baseline(), 306)
	var world := MintBattle.new(run)
	world.next_sky = 30000.0
	world.waves.next_regular_ms = 30000.0
	var stage = load("res://scenes/battle.tscn").instantiate()
	stage.state = world
	root.add_child(stage)
	stage.suspended = true
	await process_frame
	var targets: Array[MintZombie] = []
	for lane in 5:
		var z := world.add_zombie(lane, "buckethead" if lane in [0,2,3] else "normal", false)
		z.x = [677, 512, 775, 510, 721][lane]
		targets.append(z)
		var plant := world.add_plant("watermelon" if lane in [2,4] else "corn_thrower", Vector2i([2,1,4,1,3][lane], lane))
		plant.born = -1000.0
		if lane == 3: plant.bonus_passives.append("popcorn_corn")
	stage.art.update_views(DT)
	var shots := {}
	var previous := {}
	var step := {}
	var ddy := {}
	var contacts := {}
	var misses := {}
	world.lob_contact.connect(func(p: MintProjectile, target: MintZombie): contacts[p.row] = target)
	for frame in 166:
		if frame == 32: world.hit(targets[1], targets[1].life + 5.0, "pea")
		if frame == 50: world.hit(targets[4], targets[4].life + 5.0, "pea")
		world.advance(DT)
		stage.art.update_views(DT)
		if frame == 0:
			for p in world.projectiles: shots[p.row] = p
			check(shots.size() == 5 and shots[3].corn_variant == "popcorn", "five launch variants")
		if frame == 48:
			for p: MintPlant in world.plants.values(): p.last_shot = 30000.0
		if frame == 44:
			var restored: MintBattle = MintCheckpoint.restore(run.catalog, MintCheckpoint.pack(world)).battle
			for p in restored.projectiles:
				check(p.crown_offset == shots[p.row].crown_offset and p.release_offset == shots[p.row].release_offset, "saved endpoints")
		for p in world.projectiles:
			var v: Dictionary = stage.art.peeks[p.get_instance_id()]
			if frame < 6: continue
			var pos: Vector2 = v.node.position + v.sprite.position
			var lane := p.row
			if previous.has(lane):
				var delta: Vector2 = pos - previous[lane]
				if step.has(lane):
					check(absf(delta.x - step[lane].x) < 0.001, "horizontal steering, lane %d frame %d" % [lane, frame])
					var gravity: float = delta.y - step[lane].y
					if not ddy.has(lane): ddy[lane] = gravity
					check(gravity > 0.0 and absf(gravity - ddy[lane]) < 0.001, "vertical steering, lane %d frame %d" % [lane, frame])
				step[lane] = delta
			previous[lane] = pos
			if frame == 10:
				print("lane ", lane, " start ", v.lob.start, " finish ", v.lob.finish, " lift ", v.lob.bend * 0.25)
		for cue: Dictionary in stage.art.projectile_fx.corn_bursts:
			if cue.miss != null: misses[1] = cue.miss
		for cue: Dictionary in stage.art.watermelon_impact.events:
			if cue.has("miss"): misses[4] = cue.miss
		if capture and ((args.has("film") and frame % 2 == 0) or (not args.has("film") and frame in [10, 35, 57, 79, 105])):
			await RenderingServer.frame_post_draw
			check(root.get_texture().get_image().save_png(args[0].path_join("frame-%03d.png" % (frame / 2 if args.has("film") else frame))) == OK, "capture")
	check(contacts.size() == 5 and contacts[0] == targets[0] and contacts[2] == targets[2], "living direct hits")
	check(contacts.get(3) == null and targets[3].life < targets[3].max_life, "ground pop only")
	check(misses.size() == 2 and contacts.get(1) == null and contacts.get(4) == null, "both missed arcs continue")
	for lane in misses:
		var arc = misses[lane]
		var dx: float = (arc.point(1.0 + DT * 1000.0 / arc.duration_ms) - arc.finish).x
		check(absf(dx - step[lane].x) < 0.001, "horizontal handoff")
		print("lane ", lane, " miss, step x=", dx, " gravity=", ddy[lane])
	check(stage.art.projectile_fx.corn_bursts.is_empty() and stage.art.watermelon_impact.events.is_empty(), "motion cleanup")
	await preload("res://tests/scene_cleanup.gd").finish(self, stage)
	if failures == 0: print("PASS: kernels, melon, popcorn; no steering on death; constant gravity; checkpoint and cleanup")
	quit(failures)
