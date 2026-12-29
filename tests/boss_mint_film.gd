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
	if args.has("mint"):
		await _ward()
	else:
		await _watch()

func _watch() -> void:
	var run := MintRun.new(MintCatalog.from_baseline(), 65)
	run.level = 10
	run.boss_order.assign(["gargantuar", "winged", "writer"])
	var model := MintBattle.new(run)
	model.next_sky = 400000.0
	model.waves.next_regular_ms = 400000.0
	model.add_plant("sunflower", Vector2i(1, 1))
	model.add_plant("wallnut", Vector2i(3, 2))
	model.add_plant("peashooter", Vector2i(1, 3))
	var view = _battle(model)
	view.set_physics_process(false)
	await _settle()
	var hud = view.hud
	if not hud.boss_readout or hud.flags.size() != 2 or hud.clock.text != "04:00" or not _readable(hud):
		return _fail("the Boss name, original countdown and numbered pins fit together")
	if not await _capture("boss-opening"): return _fail("opening HUD screenshot")
	var first: Control = hud.flags[0]
	_move(first.get_global_rect().get_center())
	await create_timer(0.62).timeout
	if not _hint(hud.hint, first, "第 1 波 · 120 秒", "尚未集结") or not await _capture("boss-pin-detail"):
		return _fail("hover explains the scheduled first wave below the rail")
	var idle: Color = first.modulate
	_at(model, 115200.0)
	await _settle()
	if model.waves.warned_waves != [1] or not model.waves.started_waves.is_empty() or first.modulate == idle or hud.clock.text != "02:05":
		return _fail("the real first warning changes the crest and keeps the countdown")
	if not _hint(hud.hint, first, "第 1 波 · 120 秒", "即将进攻"):
		return _fail("an open note follows the actual phase without moving the mouse")
	_move(Vector2(590, 340))
	await _settle()
	if not await _capture("boss-first-warning"): return _fail("warning screenshot")
	_at(model, 120000.0)
	await _settle()
	if model.waves.started_waves != [1] or model.zombies.any(func(z: MintZombie) -> bool: return z.boss):
		return _fail("first wave has its original time and no early Boss")
	if not await _capture("boss-first-wave"): return _fail("first wave HUD screenshot")
	_at(model, 205300.0)
	await _settle()
	if model.waves.warned_waves != [1, 2] or model.waves.completed_waves != [1] or hud.flags[1].modulate == first.modulate:
		return _fail("first completion and final warning remain distinct")
	if not await _capture("boss-last-warning"): return _fail("second warning screenshot")
	_at(model, 210000.0)
	await _settle()
	var bosses := model.zombies.filter(func(z: MintZombie) -> bool: return z.boss)
	if model.waves.started_waves != [1, 2] or bosses.size() != 1 or bosses[0].id != "gargantuar" or hud.clock.text != "00:30":
		return _fail("the original final wave spawns exactly one giant at 210 seconds")
	bosses[0].x = 819.0
	await _settle()
	if not await _capture("boss-final-wave"): return _fail("final wave screenshot")
	var packed := MintCheckpoint.pack(model)
	var restored: MintBattle = MintCheckpoint.restore(run.catalog, packed).battle
	_drop(view)
	view = _battle(restored)
	view.set_physics_process(false)
	await _settle()
	if view.hud.clock.text != "00:30" or view.hud.flags[1].modulate == view.hud.flags[0].modulate:
		return _fail("checkpoint shows the distinct flags and original elapsed time")
	_drop(view)
	for kind: String in ["dancer", "miner", "writer", "winged", ""]:
		var sample := MintRun.new(run.catalog, 65)
		sample.level = 1 if kind.is_empty() else 20
		if not kind.is_empty(): sample.boss_order[1] = kind
		var alternate := MintBattle.new(sample)
		view = _battle(alternate)
		view.set_physics_process(false)
		await _settle()
		if not _readable(view.hud) or view.hud.flags.size() != (1 if kind.is_empty() else 2):
			return _fail("the name, clock and marker count fit for " + kind)
		if view.hud.clock.text != ("02:00" if kind.is_empty() else "04:00"):
			return _fail("the event schedule still controls the length for " + kind)
		if not await _capture("watch-" + ("ordinary" if kind.is_empty() else kind)):
			return _fail("alternate HUD screenshot")
		_drop(view)
	print("PASS: real two-wave warning/start/completion and Boss spawn, name and pin hover, saved phase, other Boss labels and ordinary clock")
	quit()

func _ward() -> void:
	var run := MintRun.new(MintCatalog.from_baseline(), 64)
	run.passives = {"cold_star": "blue", "prepared_bag": "white"}
	run.add_item("mint", "blue")
	run.add_item("pumpkin", "blue")
	run.add_item("spikeweed", "blue")
	var model := MintBattle.new(run)
	model.sun = 500
	model.next_sky = 45000.0
	model.waves.next_regular_ms = 45000.0
	var pea := model.add_plant("peashooter", Vector2i(2, 0))
	var flower := model.add_plant("sunflower", Vector2i(2, 2))
	var star := model.add_plant("starfruit", Vector2i(4, 2))
	var nut := model.add_plant("wallnut", Vector2i(4, 1))
	var gap := Vector2i(6, 3)
	if not MintItems.activate_in_battle(model, "spikeweed|blue", model.lawn.cell_rect(gap).get_center()):
		return _fail("placed spikeweed")
	var spikes: MintPlant = model.plants[gap]
	var attacker := model.add_zombie(1, "normal", false)
	attacker.x = nut.bounds.end.x - 2.0
	attacker.last_bite = -attacker.bite_interval
	var view = _battle(model)
	view.set_physics_process(false)
	var shell_point := nut.bounds.get_center()
	if not MintItems.activate_in_battle(model, "pumpkin|blue", shell_point): return _fail("normal pumpkin placement")
	await _settle()
	var before := _actor(view, nut)
	var cold_paint: Material = _actor(view, star).sprite.material
	if before.has("mint_rim") or cold_paint == null or not await _capture("ward-before"):
		return _fail("unprotected stage, pumpkin, and cold star palette")
	_press(KEY_1)
	_click(view.projection.point(shell_point))
	await _settle()
	if run.active_items.has("mint|blue") or model.mint_until != 3000.0 or star.mint_until != model.mint_until:
		return _fail("hotkey and field click use the original blue mint duration")
	for p: MintPlant in [pea, flower, star, nut, spikes]:
		if not _rim_matches(_actor(view, p), "mint_rim", "sprite"):
			return _fail("each active shape has a matched contour: " + p.id)
	if _actor(view, star).sprite.material != cold_paint or not _rim_matches(before, "mint_shell_rim", "overlay"):
		return _fail("cold star retains its color and pumpkin gets its own contour")
	var shell_health := nut.shield
	if nut.damage(30.0, model.now, run) != 0.0 or nut.shield != shell_health or pea.destroy_by_enemy(model.now):
		return _fail("true protection keeps both plant and pumpkin health")
	if not await _capture("ward-start"): return _fail("visible protected state")
	_at(model, 550.0)
	if not attacker.attacking or nut.shield != shell_health:
		return _fail("a real close bite leaves the shield unchanged while protected")
	var next_cell := Vector2i(7, 0)
	_click(view.hud.cards.peashooter.get_global_rect().get_center())
	_click(view.projection.point(model.lawn.cell_rect(next_cell).get_center()))
	await _settle()
	var newcomer: MintPlant = model.plants.get(next_cell)
	if newcomer == null or newcomer.mint_until != model.mint_until or not _rim_matches(_actor(view, newcomer), "mint_rim", "sprite"):
		return _fail("a plant actually sown during the effect inherits it")
	var rim: Sprite2D = _actor(view, newcomer).mint_rim
	var paused_at: float = rim.material.get_shader_parameter("clock_ms")
	view.paused = true
	await create_timer(0.23).timeout
	if paused_at != rim.material.get_shader_parameter("clock_ms") or not await _capture("ward-new-plant"):
		return _fail("ward is paused at the model time")
	view.paused = false
	view.set_physics_process(true)
	await create_timer(0.40).timeout
	if not await _capture("ward-active"): return _fail("actual moving gleam")
	view.set_physics_process(false)
	var loaded: MintBattle = MintCheckpoint.restore(run.catalog, MintCheckpoint.pack(model)).battle
	_drop(view)
	view = _battle(loaded)
	view.set_physics_process(false)
	await _settle()
	var loaded_pea: MintPlant = loaded.plants[next_cell]
	if loaded_pea.mint_until != 3000.0 or not _rim_matches(_actor(view, loaded_pea), "mint_rim", "sprite"):
		return _fail("saved status reconstructs its art without extra state")
	var loaded_rim: Sprite2D = _actor(view, loaded_pea).mint_rim
	_at(loaded, 2925.0)
	await _settle()
	if not loaded_rim.visible or not await _capture("ward-fade"):
		return _fail("late gleam lasts to the real protection deadline")
	_at(loaded, 3001.0)
	await _settle()
	if loaded_rim.visible or not await _capture("ward-expired"):
		return _fail("no outline remains after expiration")
	if loaded_pea.damage(3.0, loaded.now, loaded.run) <= 0.0:
		return _fail("actual plant damage comes back")
	await _settle()
	if _actor(view, loaded_pea).sprite.material == null or not await _capture("ward-hit-after"):
		return _fail("an ordinary hit still lights the body without a ward")
	print("PASS: actual mint duration, multiple contours, cold palette, pumpkin, newly planted, resting clock, save/restore, expiry and ordinary hit")
	quit()

func _battle(model: MintBattle):
	var view = load("res://scenes/battle.tscn").instantiate()
	view.state = model
	root.add_child(view)
	return view

func _drop(view) -> void:
	root.remove_child(view)
	view.queue_free()

func _readable(hud) -> bool:
	return (hud.stage.get_minimum_size().x <= hud.stage.size.x and hud.clock.get_minimum_size().x <= hud.clock.size.x
		and (not hud.boss_readout or not hud.stage.get_rect().intersects(hud.clock.get_rect()))
		and Rect2(779, 12, 212, 70).encloses(hud.stage.get_rect()))

func _hint(note: MintHoverNote, anchor: Control, title: String, detail: String) -> bool:
	return note.visible and note.source == anchor and note.title.text == title and note.body.text == detail \
		and note.position.y >= anchor.get_rect().end.y and note.get_rect().end.x <= 1000.0

func _actor(view, plant: MintPlant) -> Dictionary:
	return view.art.peeks[plant.get_instance_id()]

func _rim_matches(actor: Dictionary, key: String, source: String) -> bool:
	return actor.has(key) and actor[key].texture == actor[source].texture and actor[key].is_visible_in_tree()

func _at(model: MintBattle, ms: float) -> void:
	model.now = ms
	model.advance(0.0, Vector2(-260, -260))

func _settle() -> void:
	await process_frame
	await process_frame

func _press(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	root.push_input(event, true)

func _click(spot: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = spot
	event.pressed = true
	root.push_input(event, true)
	var release := event.duplicate() as InputEventMouseButton
	release.pressed = false
	root.push_input(release, true)

func _move(spot: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = spot
	root.push_input(event, true)

func _capture(name: String) -> bool:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().save_png(folder.path_join(name + ".png")) == OK

func _fail(reason: String) -> void:
	printerr("FAIL: " + reason)
	quit(1)
