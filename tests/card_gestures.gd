extends SceneTree
## Real buttons and real state consumers. "baseline" measures pose drift, never certifies a defect.
var folder: String
var baseline: bool
var errors := 0
var trace := {}

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	folder = args[0]
	baseline = args.has("baseline")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800,480) if args.has("small") else Vector2i(1200,720)
	var catalog := MintCatalog.from_baseline()
	# Use the last real gold offer: its staggered arrival overlaps a quick first click.
	var reward := MintReward.new(MintRun.new(catalog,594),true)
	var view = load("res://scenes/reward.tscn").instantiate()
	view.state = reward
	root.add_child(view)
	await _wait(0.17)
	var gold: MintCard = view.cards[2]
	var other: MintCard = view.cards[0]
	var hitbox := gold.get_global_rect()
	var point := hitbox.get_center()
	_move(point)
	await _wait(0.035)
	if gold.modulate.a <= 0 or gold.modulate.a >= 1: return _fail("interaction was not during entrance")
	_click(point)
	await _wait(0.42)
	if reward.chosen != [2] or not gold.selected or not gold.seal.visible or gold.get_global_rect() != hitbox:
		return _fail("gold selection/mark/click geometry")
	if gold.modulate.a != 1 or gold.surface.modulate != Color.WHITE: return _fail("arrival alpha or inherited icon tint")
	_pose("early-select",gold.surface,-7)
	_shot("early")
	_move(other.get_global_rect().get_center())
	await _wait(0.25)
	if reward.chosen != [2] or not _shows(view,reward,0): return _fail("hover changed earned offer")
	_pose("hover",other.surface,-4)
	_move(Vector2(30,410))
	await _wait(0.25)
	if not _shows(view,reward,2): return _fail("pointer preview did not return")
	_pose("hover-release",other.surface,0)
	other.grab_focus()
	await _wait(0.25)
	if not _shows(view,reward,0): return _fail("focus preview")
	_pose("focus",other.surface,-4)
	view.get_node("Actions/Confirm").grab_focus()
	await _wait(0.25)
	if not _shows(view,reward,2): return _fail("focus exit erased choice")
	_pose("focus-release",other.surface,0)
	_shot("chosen")
	_click(point)
	_move(Vector2(30,410))
	await _wait(0.25)
	if not reward.chosen.is_empty() or not view.get_node("Actions/Confirm").disabled or not reward.run.passives.is_empty():
		return _fail("cancel or unintended acquisition")
	_pose("clear",gold.surface,0)
	root.remove_child(view)
	view.queue_free()

	var run := MintRun.new(catalog,595)
	run.level = 3
	var world := MintBattle.new(run)
	world.next_sky = 45000
	world.waves.next_regular_ms = 45000
	world.sun = 450
	var battle = load("res://scenes/battle.tscn").instantiate()
	battle.state = world
	root.add_child(battle)
	await _wait(0.1)
	var seed: MintBattleSeed = battle.cards.peashooter
	var packet := seed.get_global_rect()
	point = packet.get_center()
	_move(point)
	await _wait(0.24)
	_pose("ready",seed.holder,-4)
	if not seed.hot or not world.can_select(seed.id): return _fail("packet hover")
	world.cooldowns[seed.id] = world.now + 485.0
	await _wait(0.24)
	if not seed.mask.visible or not seed.wait.visible or seed.wait.text != "0.5" or world.can_select(seed.id):
		return _fail("cooldown readout")
	_pose("cooldown",seed.holder,0)
	_shot("cooldown")
	_click(point)
	await _wait(0.1)
	if battle.selected != "" or not seed.mask.visible: return _fail("illegal early selection")
	await _wait(0.38)
	if seed.mask.visible or not world.can_select(seed.id) or not seed.hot: return _fail("ready with unmoved cursor")
	_pose("ready-again",seed.holder,-4)
	_shot("active")
	world.sun = 0
	await _wait(0.24)
	_pose("unaffordable",seed.holder,0)
	if seed.price.modulate == Color.WHITE: return _fail("missing price warning")
	world.sun = 450
	await _wait(0.24)
	_pose("replenished",seed.holder,-4)
	_click(point)
	_move(Vector2(25,405))
	await _wait(0.25)
	if battle.selected != seed.id or not seed.selected_rim.visible: return _fail("selection rejected")
	_pose("picked",seed.holder,-4)
	battle.paused = true
	await _wait(0.25)
	if not seed.disabled or seed.selected_rim.visible: return _fail("pause state")
	_pose("pause",seed.holder,0)
	_shot("pause")
	battle.paused = false
	await _wait(0.25)
	_pose("resume",seed.holder,-4)
	if seed.disabled or not seed.selected_rim.visible or battle.selected != seed.id: return _fail("selection lost")
	_click(point)
	_move(Vector2(25,405))
	await _wait(0.25)
	_pose("cancel",seed.holder,0)
	if world.sun != 450 or battle.selected != "" or seed.get_global_rect() != packet or world.plants.size():
		return _fail("packet bounds, sun or actions changed")
	if args.has("hold"):
		_move(point)
		await _wait(0.25)
		var resting := seed.gesture.motion
		await _wait(0.12)
		if resting != seed.gesture.motion: return _fail("idle packet restarted its gesture")
		_button(point,true)
		await _wait(0.25)
		if not seed.is_pressed() or not seed.holder.scale.is_equal_approx(Vector2.ONE*0.94) or absf(seed.holder.position.y+2.0)>0.08:
			return _fail("held pose")
		battle.paused = true
		await _wait(0.25)
		if not seed.disabled or not seed.holder.scale.is_equal_approx(Vector2.ONE) or absf(seed.holder.position.y)>0.08:
			return _fail("stale press after input blocked")
		_button(point,false)
		_move(Vector2(25,405))
		battle.paused = false
		await _wait(0.25)
		if seed.disabled or battle.selected != "" or seed.get_global_rect() != packet or world.sun != 450:
			return _fail("paused release triggered action")
		print("MOTION idle tween stable; hold -2 / 0.94; pause 0 / 1; no action on release")
	print("MOTION window=",root.get_texture().get_image().get_size()," surface_y=",trace," wrong endpoints=",errors,"/",trace.size())
	if not baseline and errors: return _fail("painted control did not match current state")
	print("PASS: baseline observations only" if baseline else "PASS: interrupted arrival, mouse/keyboard preview, cooldown/rejection, affordability, selection and resume")
	quit()

func _shows(view: Control, reward: MintReward, index: int) -> bool:
	var offer: Dictionary = reward.offers[index]
	var def: Dictionary = reward.run.catalog.passives[offer.id]
	var desc: Label = view.get_node("Description")
	return view.get_node("DetailTitle").text.contains(def.name) and desc.text == reward.run.catalog.description(def,offer.rarity) and desc.get_line_count() == desc.get_visible_line_count()

func _pose(label: String, face: Control, wanted: float) -> void:
	trace[label] = snappedf(face.position.y,0.001)
	if absf(face.position.y-wanted) > 0.08 or not face.scale.is_equal_approx(Vector2.ONE): errors += 1

func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout
	await RenderingServer.frame_post_draw

func _move(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	root.push_input(motion,true)

func _click(point: Vector2) -> void:
	_move(point)
	_button(point,true)
	_button(point,false)

func _button(point: Vector2, down: bool) -> void:
	var click := InputEventMouseButton.new()
	click.position = point
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = down
	root.push_input(click,true)

func _shot(label: String) -> void:
	if root.get_texture().get_image().save_png(folder.path_join(label+".png")) != OK: _fail(label)

func _fail(why: String) -> void:
	printerr("FAIL: ",why)
	quit(1)
