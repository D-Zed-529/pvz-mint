extends SceneTree
## Run with Godot --headless --script res://tests/living_backyard_checks.gd.
## All profile reads and writes are redirected before the title enters the tree.
var failures := 0
var app
var store: MintBackyards

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, reason: String) -> void:
	if condition: return
	failures += 1
	printerr("FAIL: ",reason)

func _press(id: String) -> void:
	var button := app.find_child(id,true,false) as Button
	_check(button != null and button.is_visible_in_tree() and not button.disabled,id)
	if button: button.pressed.emit()

func _key(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	root.push_input(event,true)

func _run() -> void:
	var sandbox := OS.get_temp_dir().path_join("mint-yard-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	store = MintBackyards.new(sandbox,sandbox.path_join("profile"))
	var catalog: MintCatalog = root.get_node("Library").catalog
	var data := store.load_yard(1)
	data.name = "测试十二个字的超长后院名"
	data.growth.unlocks["butter_splash"] = true
	_check(store._persist(1,data) == OK,"temporary yard")
	var original := FileAccess.get_file_as_string(store.yard_path(1))
	var damaged := FileAccess.open(store.yard_path(3),FileAccess.WRITE)
	damaged.store_string("{broken")
	damaged.close()
	app = load("res://scenes/title.tscn").instantiate()
	app.storage = store
	root.add_child(app)
	current_scene = app
	await process_frame
	var yard = app.courtyard
	_check(app.mode == "yards" and yard.signs.size() == 3,"boots straight into three slots")
	var show = yard.skirmish
	_check(show.model.plants.size() == 6 and show.model.zombies.size() >= 2,"live two-lane opening")
	show.set_process(false)
	# The nut tracks the closest threat. Brows, lids and jaw follow the
	# crown without moving it or affecting the combat model.
	var nut: MintPlant = show.model.plants[Vector2i(5,2)]
	var face = show.cast.peeks[nut.get_instance_id()].expression
	_check(face is Skeleton2D and face.get_bone_count() == 5,"separate expression bones")
	_check(face.gaze.x > 0.0,"nut watches its lane")
	var seen := {}
	for i in 2400:
		show._process(1.0/30.0)
		seen[show.active_buff] = true
		if i % 120 == 0:
			_check(not show.model.done and show.model.zombies.size() <= 6,"bounded waves")
			_check(show.cast.peeks.size() < 90,"retired actors released")
			await process_frame
	_check(show.model.zombies_defeated > 12 and seen.size() >= 2,"continued attacks and build changes")
	_check(app.run == null and app.battle == null,"no campaign state from background")
	_press("Yard3")
	_check(app.find_child("Unreadable",true,false) != null and not app.find_child("NewCampaign",true,false),"unreadable slot protected")
	_key(KEY_ESCAPE)
	_press("Yard1")
	_check(app.courtyard == yard and app.mode == "yard","same camera, reversible mid-push")
	_press("Back")
	_check(FileAccess.get_file_as_string(store.yard_path(1)) == original and FileAccess.get_file_as_string(store.yard_path(3)) == "{broken","browsing wrote no bytes")
	_check(not FileAccess.file_exists(store.yard_path(2)),"empty slot not created")
	var actors = yard.players
	actors.set_process(false)
	actors._set_cast(-1)
	actors._process(3.1)
	var resting: MintPlant = actors.model.plants[Vector2i(2,2)]
	var idle: Dictionary = actors.cast.peeks[resting.get_instance_id()]
	_check(is_inf(resting.ready_at) and is_inf(idle.stem_rig.bloom.age) and idle.expression.visible,"idle yard flower never winds up a missing sun")
	for i in 6:
		actors._set_cast(i)
		var triggered := false
		var second_face := false
		for frame in 120:
			actors._process(1.0/30.0)
			var b: MintBattle = actors.model
			if i in [2,5]:
				var actor: Dictionary = actors.cast.peeks[b.plants.values()[0].get_instance_id()]
				if actor.has("secondary") and actor.secondary.visible:
					second_face = second_face or (actor.secondary.blink != actor.expression.blink)
			match i:
				0: triggered = triggered or b.projectiles.any(func(p): return p.type == "sunflower_seed")
				1: triggered = triggered or b.zombies.is_empty()
				2: triggered = triggered or b.projectiles.any(func(p): return p.position.x < b.plants.values()[0].bounds.position.x)
				3: triggered = triggered or b.zombies.any(func(z): return z.butter_until > b.now)
				4: triggered = triggered or b.projectiles.any(func(p): return p.type == "watermelon" and p.melon_hops_left == 0)
				5: triggered = triggered or b.suns.size() == 2
		if i in [2,5]: _check(second_face,"second head blinks independently")
		_check(triggered,"sketch %d uses the live ability" % i)
		await process_frame
	_check(app.run == null and app.battle == null and not FileAccess.file_exists(store.yard_path(2)),"rehearsal isolated")
	_press("Yard2")
	_check(actors.playing == -1,"navigation stops rehearsal")
	_press("Almanac")
	_check(app.modal != null,"almanac")
	_key(KEY_ESCAPE)
	_press("OpenGrowth")
	_check(app.mode == "growth","growth")
	_key(KEY_ESCAPE)
	_press("NewCampaign")
	var seeds = app.get_node("Stage").get_child(0)
	seeds._fill()
	seeds.accepted.emit(seeds.choices)
	app.battle.done = true
	app.battle.sun = 0
	app._battle_ended(true)
	_check(app.mode == "reward","first reward")
	var reward = app.get_node("Stage").get_child(0)
	await process_frame
	reward.state.refreshes = 1
	reward._refresh()
	reward._refresh()
	_check(reward.state.refreshes == 0,"no extra reroll")
	await process_frame
	reward._toggle(0)
	var card_size: Vector2 = reward.cards[0].size
	var picked: String = reward.state.offers[0].id
	reward._claim()
	var departing := app.get_node("Dissolve").get_child(-1) as TextureRect
	_check(departing.size.is_equal_approx(card_size) and card_size.x < 180,"flight stays card-sized")
	reward._claim()
	_check(app.mode == "game" and app.run.level == 2 and app.run.has_passive(picked),"grant and advance once")
	for id in catalog.passives:
		if app.run.passives.size() >= 31: break
		app.run.passives[id] = catalog.passives[id].rarities[0]
	app._end(true)
	var result = app.get_node("Stage").get_child(0)
	_check(not result.book.visible and result.endless_button.visible,"victory actions")
	_press("OpenReport")
	_press("Page1")
	_press("BadgeNext")
	_press("BadgeNext")
	_check(result.offset == 24 and result.report.get_node("Badges").get_child_count() == 7,"last page accessible")
	_key(KEY_ESCAPE)
	_check(app.mode == "end" and not result.book.visible,"escape only closes book")
	result.record_error = true
	result.refresh_harvest()
	_check(result.record_button.visible and result.retry.disabled and result.back.disabled and result.endless_button.disabled,"save failure locks exits")
	_press("AbandonSave")
	_check(app.modal != null,"forced exit requires confirmation")
	_key(KEY_ESCAPE)
	var balance: int = store.describe(2).points
	_key(KEY_R)
	_check(not result.record_error and not result.record_button.visible and store.describe(2).points == balance,"retry settlement idempotent")
	_press("EnterEndless")
	_check(app.mode == "game" and app.battle.endless,"enter endless")
	app._end(false)
	result = app.get_node("Stage").get_child(0)
	_check(result.endless_mode and result.endless_button == null,"no duplicate endless entry")
	_press("Retry")
	_check(app.mode == "yard" and app.slot == 2,"back to chosen yard")
	await preload("res://tests/scene_cleanup.gd").finish(self,app)
	print("Backyard, six sketches, reward, book and settlement failures=",failures)
	quit(1 if failures else 0)
