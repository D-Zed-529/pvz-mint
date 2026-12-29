extends SceneTree
## Check painted landmarks independently of the runtime rig configuration.
## Offsets relative to the lip, measured on each source panel at rest.
const CROWN := [Vector2(53,-137), Vector2(55,-129), Vector2(32,-147), Vector2(53,-137)]
const BREAK := Vector2(105,-109)

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var args := OS.get_cmdline_user_args()
	var baseline := args.has("baseline")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800,480) if args.has("small") else Vector2i(1200,720)
	var run := MintRun.new(MintCatalog.from_baseline(),38)
	run.passives = {"butter_time":"gold"}
	var world := MintBattle.new(run)
	world.waves.next_regular_ms = 30000.0
	world.next_sky = 30000.0
	var actors: Array[MintZombie] = []
	var blockers: Array[MintPlant] = []
	var sources: Array[MintPlant] = []
	for row in 4:
		var col := 4 + 2*(row%2)
		var plant := world.add_plant("potato_mine", Vector2i(col,row))
		plant.ready_at = 30000.0
		blockers.append(plant)
		sources.append(world.add_plant("corn_thrower", Vector2i(col-1-row%2,row)))
		var z := world.add_zombie(row,["football","imp","pole_vault","football"][row],false)
		if row == 2: z.upgraded = true
		if row == 3: z.life = z.max_life*0.5 + 5.0
		z.x = plant.bounds.end.x - 1.0
		actors.append(z)
	# Choose four genuine consecutive butter rolls, not four forced status flags.
	var chance := float(run.passive_value("butter_time"))
	for seed_value in 10000:
		run.rng.seed = seed_value
		if run.rng.randf() < chance and run.rng.randf() < chance and run.rng.randf() < chance and run.rng.randf() < chance:
			run.rng.seed = seed_value
			break
	var stage = load("res://scenes/battle.tscn").instantiate()
	stage.state = world
	root.add_child(stage)
	stage.set_process(false)
	stage.set_physics_process(false)
	await process_frame
	world.advance(1.0/60.0)
	if world.projectiles.size() != 4: return _fail("four first throws")
	for shot: MintProjectile in world.projectiles:
		if shot.corn_variant != "butter": return _fail("missing real butter roll")
		var z := actors[shot.row]
		# One approach per shape; start each clock so that the impact freezes a low grip.
		z.last_bite = shot.flight * 1000.0 - z.bite_interval * 0.56
		sources[shot.row].last_shot = 30000.0
	var peak := [0.0,0.0,0.0,0.0]
	var frames := [0,0,0,0]
	var released := [false,false,false,false]
	var frozen_wrist := [Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO]
	var previous := [Vector2.INF,Vector2.INF,Vector2.INF,Vector2.INF]
	var wrist_step := [0.0,0.0,0.0,0.0]
	var bites := [-1.0,-1.0,-1.0,-1.0]
	var chip_error := -1.0
	var independent := false
	var ice: Material
	for f in 57:
		world.advance(1.0/30.0)
		stage._process(1.0/30.0)
		var cold := 0
		for row in actors.size():
			var z := actors[row]
			var view: Dictionary = stage.art.peeks[z.get_instance_id()]
			if frames[row] > 0 or world.now < z.butter_until:
				if not view.meal.visible: return _fail("grip hidden across thaw")
				var hand: Vector2 = view.meal.to_global(view.meal.wrist)
				if previous[row].is_finite(): wrist_step[row] = maxf(wrist_step[row],hand.distance_to(previous[row]))
				previous[row] = hand
				if blockers[row].health < blockers[row].max_health and bites[row] < 0.0: bites[row] = world.now
			if world.now >= z.butter_until:
				if frames[row] > 0:
					released[row] = true
					if view.statuses.butter.visible or view.statuses.frost.visible: return _fail("status survived thaw")
				continue
			cold += 1
			if z.butter_until != z.freeze_until or not view.meal.visible or not view.statuses.butter.visible or not view.statuses.frost.visible:
				return _fail("missing grip, butter, or freeze")
			if blockers[row].health != blockers[row].max_health: return _fail("damage before contact")
			if ice == null: ice = view.statuses.frost.material
			if ice == null or ice != view.statuses.frost.material: return _fail("shared frost material")
			if frames[row] == 0:
				frozen_wrist[row] = view.meal.wrist
				if view.meal.reach < 0.86: return _fail("impact outside low grip")
			if view.meal.wrist != frozen_wrist[row]: return _fail("arm moved while frozen")
			var target: Vector2 = view.node.to_local(view.meal.to_global(view.meal.lips + CROWN[row]))
			target.y = maxf(target.y,90.0-view.node.position.y)
			peak[row] = maxf(peak[row],view.statuses.butter.position.distance_to(target))
			if row == 3 and frames[row] == 0:
				if z.portrait() != "football_damaged" or stage.art.football_chips.size() != 1:
					return _fail("helmet threshold must cross on a real impact")
				var fracture: Vector2 = stage.art.to_local(view.meal.to_global(view.meal.lips + BREAK))
				chip_error = fracture.distance_to(stage.art.football_chips[0].from)
			frames[row] += 1
		if cold > 0 and cold < 4 and released.has(true): independent = true
		await RenderingServer.frame_post_draw
		if f in [8,26,48] and root.get_texture().get_image().save_png(args[0].path_join("mount-%d.png"%f)) != OK:
			return _fail("snapshot")
	print("MOTION crown peak offsets ", peak, ", chip origin error ", chip_error, ", frozen frames ", frames)
	print("MOTION thaw wrist peaks ", wrist_step, ", first damage observed ", bites)
	for row in actors.size():
		if blockers[row].health != blockers[row].max_health - actors[row].bite: return _fail("incorrect thaw damage")
	if not baseline and wrist_step.max() > 18.0: return _fail("snap across same-tick thaw and bite")
	if frames.min() < 29 or not independent or released.has(false): return _fail("missing independent real freezes")
	if not stage.art.football_chips.is_empty(): return _fail("loose chip cleanup")
	if not baseline and (peak.max() > 0.1 or chip_error < 0.0 or chip_error > 0.1): return _fail("head mount drift")
	print("PASS: four authentic butter contacts, independent frost, visible frozen grips, one helmet fracture and cleanup")
	quit()

func _fail(reason: String) -> void:
	printerr("FAIL: " + reason)
	quit(1)
