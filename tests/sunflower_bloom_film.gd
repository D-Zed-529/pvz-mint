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
	if not await _produce(false): return
	if not await _produce(true): return
	await preload("res://tests/scene_cleanup.gd").finish(self)
	print("PASS: ordinary and twin bloom, original schedule and pickup geometry, matched pause, clear restored waiting suns and painted exit")
	quit()

func _produce(twin: bool) -> bool:
	var run := MintRun.new(MintCatalog.from_baseline(), 166)
	if twin: run.passives = {"twin_sunflower": "blue"}
	var model := MintBattle.new(run)
	model.next_sky = 60000.0
	model.waves.next_regular_ms = 60000.0
	var row := 0 if compact else 3
	var plot := Vector2i(4 if twin else 2, row)
	var flower := model.add_plant("sunflower", plot)
	var start_sun := model.sun
	var view = _battle(model)
	await process_frame
	await process_frame
	var normal_pose: Texture2D = _actor(view, flower).sprite.texture
	var actor := _actor(view,flower)
	var rig = actor.stem_rig
	if not rig.active or rig.bloom.discs.size() != (2 if twin else 1):
		return _fail("independent flower disc bones")
	var wilt: Texture2D = MintPlantCombatArt.flower_pose(twin, 2).texture
	var tag := "twin" if twin else "single"
	if not await _capture(tag + "-rest"): return _fail("opening still for " + tag)
	var deadline := flower.ready_at
	if not await _until(func() -> bool: return rig.bloom.bow > 0.035 and actor.expression.blink > 0.70 and actor.sprite.texture == normal_pose, 250):
		return _fail("closed-eye anticipation on the true production clock")
	if not model.suns.is_empty() or model.now >= deadline or not await _capture(tag + "-prep"):
		return _fail("the flower takes the pose before a pickup is released")
	if not await _until(func() -> bool: return rig.bloom.age >= 0 and rig.bloom.age < 120 and actor.sprite.texture == normal_pose and not model.suns.is_empty(), 85):
		return _fail("opening petals match actual creation of the sun")
	var art: Sprite2D = _actor(view, flower).sprite
	var figure_box := art.get_global_transform() * art.get_rect()
	if figure_box.position.y < 80.0 or not await _capture(tag + "-bloom"):
		return _fail("the open flower fits below the seed HUD")
	if model.suns.size() != (2 if twin else 1) or flower.ready_at != deadline + float(model.t.SUNFLOWER_PRODUCE_INTERVAL):
		return _fail("production count and next release timing stay original")
	for i in model.suns.size():
		var drop: MintSun = model.suns[i]
		if drop.value != model.t.SUN_VALUE or not is_equal_approx(drop.position.x, flower.bounds.get_center().x + 18.0 + i * 15.0) \
				or not is_equal_approx(drop.target_y, flower.bounds.position.y - 8.0 - i * 5.0):
			return _fail("no gameplay anchor, value or trajectory is changed")
		var visual: Node2D = view.art.peeks[drop.get_instance_id()].node
		if visual.position != view.projection.point(drop.position) or visual.z_index >= 10:
			return _fail("the uncollected sun stays aligned but passes behind the petals")
	if not rig.active or not actor.expression.visible or rig.bloom.smile < 0.8:
		return _fail("opening remains attached to the living stem")
	var held := [rig.head.global_transform,rig.bloom.turn,actor.expression.blink]
	var paused_at := model.now
	view.paused = true
	await create_timer(0.21).timeout
	if model.now != paused_at or held != [rig.head.global_transform,rig.bloom.turn,actor.expression.blink]:
		return _fail("pause freezes the articulated opening and the original drop")
	view.paused = false
	if not await _until(func() -> bool: return model.suns.all(func(drop: MintSun) -> bool: return drop.state == "waiting"), 150):
		return _fail("the original drop reaches its pickable resting position")
	await process_frame
	if compact and twin:
		var crop := Rect2(view.projection.point(model.suns[0].position) - Vector2(46, 34), Vector2(106, 93))
		if view.hud.notice.text != "鼠标移过阳光即可拾取" or view.hud.notice.get_rect().intersects(crop):
			return _fail("the first pickup hint clears both the top-row sunshine and the flower")
	if art.texture != normal_pose or not await _capture(tag + "-waiting"):
		return _fail("waiting sunshine and returned idle flower coexist")
	var save: Dictionary = MintCheckpoint.pack(model)
	var restored: MintBattle = MintCheckpoint.restore(run.catalog, save).battle
	root.remove_child(view)
	view.queue_free()
	view = _battle(restored)
	await process_frame
	await process_frame
	# Waiting pickups in the crown must remain visible above it. Falling
	# pickups use the opposite layer, tested at the release point above.
	for drop: MintSun in restored.suns:
		var pickup: Node2D = view.art.peeks[drop.get_instance_id()].node
		if drop.state != "waiting" or pickup.position != view.projection.point(drop.position) \
				or pickup.z_index <= view.art.actors.z_index:
			return _fail("restored waiting sun stays visible at its pickup position")
	var first: MintSun = restored.suns[0]
	var outside := first.position - Vector2(float(model.t.SUN_RADIUS) + 1.0, 0)
	restored.advance(0, outside)
	if first.state != "waiting": return _fail("outside the old pointer target does not collect")
	restored.advance(0, first.position)
	if not await _until(func() -> bool: return restored.sun != start_sun, 160):
		return _fail("real pickup still reaches the counter")
	if restored.sun - start_sun != int(model.t.SUN_VALUE) * (2 if twin else 1) or not restored.suns.is_empty():
		return _fail("hovering the old center still collects the same amount")
	if not await _capture(tag + "-collected"): return _fail("collected still")
	var planted: MintPlant = restored.plants[plot]
	var body: Sprite2D = _actor(view, planted).sprite
	planted.health = 1.0
	var eater := restored.add_zombie(row, "normal", false)
	eater.x = planted.bounds.end.x - 2.0
	eater.last_bite = -eater.bite_interval
	if not await _until(func() -> bool: return body.texture == wilt and not restored.plants.has(plot), 45):
		return _fail("actual bite death now draws the rooted wilt")
	if not await _capture(tag + "-wilt") or not await _until(func() -> bool: return view.art.retired_plants.is_empty(), 90):
		return _fail("finished wilt still or grounded exit clears")
	root.remove_child(view)
	view.queue_free()
	return true

func _actor(view, flower: MintPlant) -> Dictionary:
	return view.art.peeks[flower.get_instance_id()]

func _battle(model: MintBattle):
	var view = load("res://scenes/battle.tscn").instantiate()
	view.state = model
	root.add_child(view)
	return view

func _until(predicate: Callable, budget: int) -> bool:
	for frame in budget:
		if predicate.call(): return true
		await process_frame
	return false

func _capture(name: String) -> bool:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().save_png(folder.path_join(name + ".png")) == OK

func _fail(reason: String) -> bool:
	printerr("FAIL: " + reason)
	quit(1)
	return false
