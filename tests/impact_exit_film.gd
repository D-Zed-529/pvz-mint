extends SceneTree

var world: MintBattle
var folder: String

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	folder = args[0]
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800, 480) if args.has("small") else Vector2i(1200, 720)
	var run := MintRun.new(MintCatalog.from_baseline(), 375)
	world = MintBattle.new(run)
	world.next_sky = 45000.0
	world.waves.next_regular_ms = 45000.0
	var subjects: Array[MintZombie] = []
	var cells := [Vector2i(2,0), Vector2i(6,1), Vector2i(3,2), Vector2i(6,3), Vector2i(2,4), Vector2i(7,4)]
	var balance := run.coins
	for kind in ["normal", "conehead", "buckethead", "normal", "football", "normal"]:
		var cell: Vector2i = cells[subjects.size()]
		var z := world.add_zombie(cell.y, kind, false)
		z.x = world.lawn.cell_rect(cell).get_center().x - z.width * 0.5 + 14.0
		z.life = 50.0
		subjects.append(z)
		balance += run.kill_coin_reward(z.coin)
	var stage = load("res://scenes/battle.tscn").instantiate()
	stage.state = world
	root.add_child(stage)
	var star_target := world.add_zombie(3, "normal", false)
	star_target.x = world.lawn.cell_rect(Vector2i(0, 3)).get_center().x
	balance += run.kill_coin_reward(star_target.coin)
	var late := world.add_zombie(2, "conehead", false)
	late.x = world.lawn.cell_rect(Vector2i(8, 2)).get_center().x
	await _at(350)
	var body: Node2D = stage.art.peeks[subjects[3].get_instance_id()].node
	var shadow: Node2D = stage.art.peeks[subjects[3].get_instance_id()].shadow
	var start := world.now
	var projectile := MintProjectile.new(star_target.bounds(world.lawn).get_center() - Vector2(29, 0), 3, star_target.life)
	projectile.type = "star"
	projectile.velocity = Vector2.RIGHT * 280.0
	world.projectiles.append(projectile)
	for i in 4:
		var p := world.add_plant(["jalapeno", "cherry_bomb", "potato_mine", "squash"][i], cells[i])
		p.ready_at = 0.0
		if i == 3: p.state_at = 0.0
	for i in [4, 5]:
		var shot := MintProjectile.new(Vector2.ZERO, 4, 100.0)
		shot.landing = world.lawn.cell_rect(cells[i]).get_center()
		if i == 4: shot.corn_variant = "popcorn"
		else: world.hit(subjects[i], 1.0, "popcorn")
		world._corn_impact(shot, subjects)
	await _at(start + 150)
	for i in 6:
		if subjects[i].lethal_source != ["jalapeno", "cherry_bomb", "potato_mine", "squash", "popcorn", "corn"][i]:
			return _fail(str(i) + " source " + subjects[i].lethal_source)
	if is_instance_valid(body) or is_instance_valid(shadow): return _fail("crushed residue")
	if run.coins != balance or world.zombies_defeated != 7: return _fail("rewards")
	if stage.art.retired_enemies.size() != 6 or star_target.life > 0.0: return _fail("fall and ash")
	for view in stage.art.retired_enemies:
		if view.defeat_lane in [3, 4] and view.defeat_kind == "normal" and (view.has("ash") or not view.has("ordinary_head")):
			return _fail("star and kernel should take the ordinary head-drop route")
	_shot("impact")
	world.hit(late, late.max_life, "cherry_bomb")
	await _at(start + 410)
	_shot("char")
	stage.paused = true
	var paused := world.now
	await create_timer(0.15).timeout
	if world.now != paused: return _fail("pause")
	stage.paused = false
	await _at(start + 660)
	_shot("falling")
	await _at(start + 762)
	if stage.art.retired_enemies.size() != 5: return _fail("corn fall")
	for view in stage.art.retired_enemies:
		if not view.has("ash"): return _fail("missing ash")
	_shot("crumble")
	await _at(start + 1060)
	_shot("dust")
	await _at(start + 1650)
	if not stage.art.retired_enemies.is_empty(): return _fail("cleanup")
	_shot("clean")
	print("PASS: star plus six lethal sources, squash cleanup, nonlethal popcorn then corn, pause, rewards, ash cleanup")
	quit()

func _at(time: float) -> void:
	while world.now < time: await physics_frame
	await RenderingServer.frame_post_draw

func _shot(key: String) -> void:
	if root.get_texture().get_image().save_png(folder.path_join(key + ".png")) != OK: _fail(key)

func _fail(what: String) -> void:
	printerr("FAIL: " + what)
	quit(1)
