extends SceneTree
## Catalog portraits, joint-mounted street gear and painted worker kits.

var directory: String

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		quit(2)
		return
	directory = args[0]
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1200, 720)
	if args.has("film"):
		await _film()
		return
	var run := MintRun.new(MintCatalog.from_baseline(), 183)
	var world := MintBattle.new(run)
	var view = load("res://scenes/battle.tscn").instantiate()
	view.state = world
	root.add_child(view)
	view.set_physics_process(false)
	var names := ["conehead", "buckethead", "worker_normal", "worker_conehead", "worker_buckethead"]
	var subjects: Array[MintZombie] = []
	for row in names.size():
		var enemy := world.add_zombie(row, names[row], false)
		enemy.mining = "surface" if enemy.worker else ""
		enemy.x = [472.0, 722.0, 493.0, 726.0, 516.0][row]
		subjects.append(enemy)
	for row in range(1, 5):
		world.add_plant(["sunflower", "peashooter", "wallnut", "corn_thrower"][row - 1], Vector2i(1, row))
	await process_frame
	view.art.update_views(0.0)
	for row in names.size():
		var actor := subjects[row]
		var rig: MintWalkerVisual = view.art.peeks[actor.get_instance_id()].rig
		var bank := MintFittedWalkerArt.frames(names[row])
		var passing := MintFittedWalkerArt.worker_passing(names[row])
		if not actor.worker:
			var bounds := actor.bounds(world.lawn)
			if rig.street == null or not rig.gear.visible or rig.gear.texture != MintWalkerVisual.equipment(actor.id) or MintWalkerVisual.portrait(names[row]) != bank[0].texture:
				return _fail("live helmet and catalog " + names[row])
			var foot := rig.street.boots[0].position
			actor.x -= 10.0
			view.art.update_views(0.0)
			if rig.street.boots[0].position == foot or actor.bounds(world.lawn).size != bounds.size:
				return _fail("mounted gait and hitbox")
			continue
		var before := rig.figure.texture
		var original_bounds := actor.bounds(world.lawn)
		if (bank.size() < 2 or before not in [bank[0].texture, bank[1].texture, passing.get("texture")]
				or rig.gear.visible or rig.hand_item.visible or MintWalkerVisual.portrait(names[row]) != bank[0].texture):
			_fail("the gear/hand must be part of the complete art: " + names[row])
			return
		actor.x -= 10.0
		view.art.update_views(0.0)
		if before == passing.get("texture") and rig.figure.texture == before:
			actor.x -= 4.0
			view.art.update_views(0.0)
		if rig.figure.texture == before or actor.bounds(world.lawn).size != original_bounds.size:
			_fail("walking should change the full-body pose without changing the hitbox: " + names[row])
			return
	await _capture("fitted-battle.png")
	for actor: MintZombie in subjects:
		if actor.id == "normal": continue
		var rig: MintWalkerVisual = view.art.peeks[actor.get_instance_id()].rig
		var old_debris := rig.gear.texture
		actor.life *= 0.64 if actor.id == "conehead" else 0.42
		rig.set_outfit(actor)
		if rig.active_gear != actor.id + "_damaged" or rig.gear_changed != old_debris:
			_fail("damage must preserve the damaged kit and accessory drop")
			return
		view.art.update_views(0.0)
		if not actor.worker:
			if not rig.gear.visible or rig.gear.texture != MintWalkerVisual.equipment(rig.active_gear):
				return _fail("worn helmet mount")
			continue
		var key := MintFittedWalkerArt.key_for(rig.active_gear, actor.worker)
		var bank := MintFittedWalkerArt.frames(key)
		var passing := MintFittedWalkerArt.worker_passing(key)
		if rig.figure.texture not in [bank[0].texture, bank[1].texture, passing.get("texture")] or rig.gear.visible or rig.hand_item.visible:
			_fail("the damaged helmet or pickaxe was drawn as a loose piece")
			return
	await create_timer(0.73).timeout
	await _capture("fitted-damage.png")
	for actor: MintZombie in subjects:
		if actor.id == "normal": continue
		actor.life = actor.max_life * 0.12
	view.art.update_views(0.0)
	for actor: MintZombie in subjects:
		var rig: MintWalkerVisual = view.art.peeks[actor.get_instance_id()].rig
		if rig.gear.texture != null or rig.active_gear != "" or (actor.worker and rig.hand_item.visible):
			_fail("gear loss must remove the helmet and keep only the painted worker tool")
			return
	print("PASS: 整身佩戴、正常与破损装、脱落、编辑器预览、帮工步态和原有判定")
	quit()

func _film() -> void:
	var run := MintRun.new(MintCatalog.from_baseline(), 278)
	run.level = 10
	var world := MintBattle.new(run)
	world.waves.next_regular_ms = 20000
	world.next_sky = 20000
	var view = load("res://scenes/battle.tscn").instantiate()
	view.state = world
	root.add_child(view)
	var subjects: Array[MintZombie] = []
	for id in ["worker_conehead", "worker_buckethead"]:
		var row := 1 + subjects.size() * 2
		var worker := world.add_zombie(row, id, false)
		worker.x = world.lawn.origin.x + 30.0
		subjects.append(worker)
	while subjects[0].mining == "burrowing": await physics_frame
	var rises_at := subjects[0].mining_until
	var duration := float(world.t.MINER_EMERGE_TIME)
	while world.now < rises_at - duration * 0.57: await physics_frame
	await _capture("worker-half-rise.png")
	if OS.get_cmdline_user_args().has("rise"):
		var rise = view.art.peeks[subjects[0].get_instance_id()]
		var art: AtlasTexture = rise.sprite.texture
		if subjects[0].targetable() or art == null or not art.atlas.resource_path.ends_with("fitted_worker_walk.png") or not rise.miner_mound.visible:
			_fail("the fitted emerging torso is behind soil and stays untargetable")
			return
	while world.now < rises_at + 110.0: await physics_frame
	await _capture("worker-first-stride.png")
	if OS.get_cmdline_user_args().has("rise"):
		for worker in subjects:
			var emerged = view.art.peeks[worker.get_instance_id()]
			var figure: Sprite2D = emerged.rig.figure
			var visual_left := figure.global_position.x - figure.texture.get_width() * figure.scale.x * 0.5
			var grass: float = view.projection.point(Vector2(world.lawn.origin.x, 0.0)).x
			if visual_left < grass or not emerged.shadow.visible:
				_fail("workers arrive entirely onto the turf with a contact shadow")
				return
	for worker in subjects:
		if worker.mining != "surface" or worker.direction() != 1:
			_fail("a worker should rise and walk right")
			return
		var ratio := 0.64 if worker.id == "conehead" else 0.42
		world.hit(worker, worker.max_life * (1.0 - ratio), "pea")
	await create_timer(0.32).timeout
	await _capture("worker-worn.png")
	await create_timer(0.65).timeout
	for worker in subjects:
		if world.done or worker.portrait() != worker.id + "_damaged":
			_fail("a worker must keep working after damage, without ending the battle")
			return
		world.hit(worker, worker.life - worker.max_life * 0.15, "pea")
	await create_timer(1.36).timeout
	for worker in subjects:
		var rig: MintWalkerVisual = view.art.peeks[worker.get_instance_id()].rig
		if worker.portrait() != "zombie" or not rig.active_gear.is_empty() or rig.hand_item.visible:
			_fail("the exposed worker did not keep the integrated pickaxe")
			return
	await _capture("worker-bare.png")
	print("PASS: 帮工沿原潜地路线出土向右，完整、破损及掉盔后的矿镐始终跟手")
	quit()

func _capture(file: String) -> void:
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(directory.path_join(file)) != OK:
		_fail("unable to write " + file)

func _fail(message: String) -> void:
	printerr("FAIL: " + message)
	quit(1)
