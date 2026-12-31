extends SceneTree

var folder: String
var compact: bool

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	folder = args[0]
	compact = args.has("small")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800, 480) if compact else Vector2i(1200, 720)
	if not await _play(false): return
	if not await _play(true): return
	print("PASS: original bodies, anchored leaves, true single and four-port recoil, preserved ward and damage, pause and grounded wilt")
	await preload("res://tests/scene_cleanup.gd").finish(self)
	quit()

func _play(dense: bool) -> bool:
	var run := MintRun.new(MintCatalog.from_baseline(), 67)
	var double_split := dense and OS.get_cmdline_user_args().has("double-split")
	var single_split := dense and OS.get_cmdline_user_args().has("single-split")
	if single_split and double_split: return _fail("choose a single split tier")
	if dense:
		run.passives = {"threepeater": "purple", "split_pea": "white"}
		if double_split: run.passives.double_pea = "blue"
		elif not single_split: run.passives.gatling_pea = "purple"
	var model := MintBattle.new(run)
	model.next_sky = 45000.0
	model.waves.next_regular_ms = 45000.0
	var row := 1 if (dense or compact) else 2
	var seed := model.add_plant("peashooter", Vector2i(3, row))
	var scene = load("res://scenes/battle.tscn").instantiate()
	scene.state = model
	root.add_child(scene)
	var art = scene.art
	await process_frame
	await process_frame
	var old: Dictionary = art.peeks[seed.get_instance_id()]
	var paint: Sprite2D = old.sprite
	var silhouette: Texture2D = paint.texture
	var tag := "split" if dense else "plain"
	if double_split or single_split:
		scene._select("peashooter")
		var atlas := "peas_split_tiered.png" if single_split else "pea_three_double_split.png"
		if scene.cards.peashooter.figure.texture != silhouette or scene.preview.texture != silhouette or silhouette.atlas.resource_path.get_file() != atlas:
			return _fail("the field, seed and preview use the same split art")
		if single_split and silhouette != root.get_node("Library").plant_art("peashooter_threepeater_split"):
			return _fail("wrong tier from the shared atlas")
		scene._cancel()
	if not await _capture(tag + "-idle"): return _fail("portrait at rest")
	var dummy := model.add_zombie(row, "buckethead", false)
	dummy.x = seed.bounds.end.x + 174.0
	dummy.speed = 0.0
	if dense:
		var flank := model.add_zombie(row, "conehead", false)
		flank.x = seed.bounds.position.x - 130.0
		flank.speed = 0.0
		model.apply_mint(1.1)
	var front_hp := dummy.life
	if not await _until(func() -> bool: return seed.last_shot >= 0.0 and art.plant_launch.volleys.has(seed.get_instance_id()) \
		and Vector4(paint.material.get_shader_parameter("bend")).x < -0.06):
		return _fail("actual forward release from the loaded port")
	var bank: Dictionary = art.plant_launch.volleys[seed.get_instance_id()]
	var kick: Vector4 = paint.material.get_shader_parameter("bend")
	if kick.x >= -0.06 or paint.texture != silhouette or bank.ports.size() != (4 if dense else 1):
		return _fail("recoil=%s, same texture=%s, real ports=%d" % [kick, paint.texture == silhouette, bank.ports.size()])
	if MintPeaMotion.port(Vector2(0.38, 0.98), kick, dense) != Vector2(0.38, 0.98):
		return _fail("the rooted plant leaves do not move with its head")
	if dense:
		if seed.last_rear < 0.0 or kick.y <= 0.05:
			return _fail("a simultaneous rear shot moves its own port")
		var rim: Sprite2D = old.mint_rim
		if not rim.visible or not rim.material.get_shader_parameter("shaped") or rim.material.get_shader_parameter("bend") != kick:
			return _fail("protection follows the bent silhouette on the real recoil frame")
	if double_split or single_split:
		var per_lane := 1 if single_split else 2
		var lanes := {row - 1: 0, row: 0, row + 1: 0}
		var rear := 0
		for shot: MintProjectile in model.projectiles:
			if shot.heading > 0: lanes[shot.row] += 1
			elif shot.row == row: rear += 1
		if rear != 1 or not lanes.values().all(func(n: int) -> bool: return n == per_lane):
			return _fail("wrong count per forward lane or extra rear shot")
		if art.plant_launch.packed_peas.size() != per_lane * 3: return _fail("forward ports only")
		var spans := []
		for shot: MintProjectile in model.projectiles:
			var display: Dictionary = art.peeks[shot.get_instance_id()]
			var span: float = display.sprite.scale.x * maxf(display.sprite.texture.get_width(),display.sprite.texture.get_height())
			var tip: Vector3 = art.plant_launch.muzzles.get(shot.get_instance_id(),Vector3.ZERO)
			var spacing: float = (display.sprite.position.x - tip.x) * shot.heading
			if display.packed or tip.z <= 0.0 or spacing < 0.0: return _fail("pellet behind or detached from muzzle")
			if span <= 11.0 or span >= 29.0: return _fail("stacked launch "+str(span))
			if shot.heading < 0 and not is_equal_approx(span,29.0*(1.0-0.53*tip.z)):
				return _fail("rear port follows the wrong barrel")
			spans.append(snappedf(span,0.1))
		print("MOTION ", root.size, " split tier ", seed.art, " lanes ", lanes, " rear ", rear, " ports ", bank.ports.size(), " spans ", spans)
	if not await _capture(tag + "-shot"): return _fail("first nozzle frame")
	var hold := model.now
	var bend: Vector4 = paint.material.get_shader_parameter("bend")
	scene.paused = true
	await create_timer(0.21).timeout
	if model.now != hold or paint.material.get_shader_parameter("bend") != bend: return _fail("pause freezes the same painted pose")
	scene.paused = false
	if not await _until(func() -> bool: return model.now - seed.last_shot >= 155.0): return _fail("spring-back stage")
	if single_split or double_split:
		if not art.plant_launch.packed_peas.is_empty() or not art.plant_launch.muzzles.is_empty(): return _fail("lingering launch state")
		for shot: MintProjectile in model.projectiles:
			var display: Dictionary = art.peeks[shot.get_instance_id()]
			if display.opening or display.sprite.scale != display.base or display.sprite.modulate.a < 0.999: return _fail("flight scale failed to recover")
	if not await _capture(tag + "-recover"): return _fail("spring-back still")
	if not await _until(func() -> bool: return dummy.life < front_hp): return _fail("original pea trajectory hits")
	if dense:
		if not await _until(func() -> bool: return model.now >= model.mint_until): return _fail("ward expiry")
	seed.health = 1.0
	var biter := model.add_zombie(row, "normal", false)
	biter.x = seed.bounds.end.x - 2.0
	biter.last_bite = -biter.bite_interval
	if not await _until(func() -> bool: return not model.plants.has(seed.cell) and not art.retired_plants.is_empty()):
		return _fail("real bite ends the plant's run")
	await create_timer(0.12).timeout
	var fall: Vector4 = paint.material.get_shader_parameter("bend")
	if fall.z <= 0.03 or not await _capture(tag + "-wilt"):
		return _fail("the stem visibly curls down without changing its original artwork")
	if not await _until(func() -> bool: return art.retired_plants.is_empty()): return _fail("wilt completes")
	root.remove_child(scene)
	scene.queue_free()
	return true

func _until(condition: Callable) -> bool:
	for frame in 175:
		if condition.call(): return true
		await process_frame
	return false

func _capture(name: String) -> bool:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().save_png(folder.path_join(name + ".png")) == OK

func _fail(reason: String) -> bool:
	printerr("FAIL: " + reason)
	quit(1)
	return false
