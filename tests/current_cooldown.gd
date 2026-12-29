extends SceneTree
## The board can change the cost of a future cooldown, not an existing deadline.
## Fill and break two columns, then shorten live timers with real watering cans.
const IDS := ["peashooter","sunflower"]
const CELLS := [Vector2i(3,2),Vector2i(5,2)]
var world: MintBattle
var stage
var out: String

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var args := OS.get_cmdline_user_args()
	var baseline := args.has("baseline")
	out = args[0]
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800,480) if args.has("small") else Vector2i(1200,720)
	var run := MintRun.new(MintCatalog.from_baseline(),605)
	run.passives = {"prepared_bag":"gold","orderly_garden":"purple","fast_pea_card":"gold","fast_sunflower_card":"gold"}
	run.add_item("watering_can","purple")
	run.add_item("watering_can","white")
	run.add_item("watering_can","gold",2)
	run.add_item("ice_shroom","gold")
	world = MintBattle.new(run)
	world.waves.next_regular_ms = 45000.0
	world.next_sky = 45000.0
	world.sun = 800
	for i in 2:
		for y in [0,1,3,4]: world.add_plant(IDS[i],Vector2i(CELLS[i].x,y))
	var z := world.add_zombie(0,"buckethead",false)
	z.x = world.lawn.cell_rect(Vector2i(8,0)).get_center().x
	var start_x := z.x
	await _open_field()
	var windows := [4000.0,2000.0]
	var errors := [0.0,0.0]
	var unlocked := []
	var held := []
	var deadline := []
	var log := PackedStringArray()
	for i in 77:
		if i==0:
			if not _item("ice_shroom|gold",Vector2(235,355)): return _fail("frost")
			for j in 2:
				if not _plant(j,CELLS[j]) or world.remaining_cooldown(IDS[j])!=windows[j]: return _fail("ordered sow")
				deadline.append(world.cooldowns[IDS[j]])
		if i==10:
			for j in 2:
				_click(stage.hud.shovel.get_global_rect().get_center())
				_click(_point(CELLS[j]))
				if world.plants.has(CELLS[j]) or world.card_cooldown(IDS[j])!=windows[j]+1000.0 or world.cooldowns[IDS[j]]!=deadline[j]:
					return _fail("dig or unchanged deadline")
		if i==15:
			if not _item("watering_can|purple",_tray(0)) or not _item("watering_can|white",_tray(1)): return _fail("water")
			if world.cooldowns.peashooter!=1000.0 or world.cooldowns.sunflower!=1000.0: return _fail("water amount")
		if i==36:
			windows=[5000.0,3000.0]
			for j in 2:
				if not _plant(j,CELLS[j]+Vector2i.RIGHT) or not is_equal_approx(world.remaining_cooldown(IDS[j]),windows[j]): return _fail("normal sow")
		if i==44:
			if not _item("watering_can|gold",_tray(0)) or not _item("watering_can|gold",_tray(1)): return _fail("gold water")
			if world.remaining_cooldown("sunflower")!=0.0 or world.remaining_cooldown("peashooter")<=0.0: return _fail("saturating reduction")
		if i==49 or i==70:
			var slot := 1 if i==49 else 0
			windows[slot]-=1000.0
			if not _plant(slot,CELLS[slot]) or not is_equal_approx(world.remaining_cooldown(IDS[slot]),windows[slot]): return _fail("refill")
		stage.paused = i>=16 and i<20
		var before := world.now
		stage._physics_process(1.0/30.0)
		stage._process(1.0/30.0)
		if stage.paused and world.now!=before: return _fail("pause")
		if i<24 and (z.freeze_until<=world.now or z.x!=start_x): return _fail("lost freeze")
		var row := [i,snappedf(world.now,0.1)]
		for j in 2:
			var key: String = IDS[j]
			var card: MintBattleSeed = stage.cards[key]
			var left := world.remaining_cooldown(key)
			if card.mask.visible!=(left>0.0) or card.wait.visible!=card.mask.visible or world.can_select(key)!=(left==0.0): return _fail("eligibility")
			if i>0 and left==0.0 and before<world.cooldowns[key]: unlocked.append([i,key])
			if left>0.0 and card.wait.text!="%.1f"%(ceili(left/500.0)/2.0): return _fail("countdown")
			var value := float(card.cooldown_shader.get_shader_parameter("elapsed_fraction")) if card.mask.visible else 0.0
			var expected: float = left/windows[j]
			if i==15: held.append(value)
			if stage.paused and value!=held[j]: return _fail("mask moved on pause")
			errors[j]=maxf(errors[j],absf(value-expected)*card.mask.size.y)
			row.append([snappedf(left,0.1),snappedf(value,0.0001),snappedf(expected,0.0001)])
		if i in [9,10,15,19,33,34,36,44,49,70]: log.append(str(row))
		await RenderingServer.frame_post_draw
		if i==9 and args.has("restore"):
			# An in-memory checkpoint has no HUD or prior placement signal.
			var restored: Dictionary = MintCheckpoint.restore(run.catalog,MintCheckpoint.pack(world))
			root.remove_child(stage)
			stage.queue_free()
			world = restored.battle
			run = world.run
			z = world.zombies[0]
			await _open_field()
			for j in 2:
				var card: MintBattleSeed = stage.cards[IDS[j]]
				var value := float(card.cooldown_shader.get_shader_parameter("elapsed_fraction"))
				if absf(value-world.remaining_cooldown(IDS[j])/windows[j])>0.0001: return _fail("restored span")
			print("MOTION restored both live windows in memory before the dig")
		if i in [9,10,15,36,70] and not args.has("restore"):
			if root.get_texture().get_image().save_png(out.path_join("mask-%d.png"%i))!=OK: return _fail("save")
	if world.plants_planted!=6 or world.sun!=350 or not run.active_items.is_empty(): return _fail("cost or items")
	print("MOTION ",root.get_texture().get_image().get_size()," errors px ",errors," unlocked ",unlocked," sown ",world.plants_planted," sun ",world.sun," RNG ",run.rng.state)
	print("MOTION frame/time, pea & sunflower [left, shown, target] ","; ".join(log))
	if not baseline and errors.max()>0.001: return _fail("mask changed with next cooldown")
	print("PASS: observed baseline" if baseline else "PASS: two cards, order broken, watering, pause, freeze, refill and exact costs")
	quit()

func _open_field() -> void:
	stage = load("res://scenes/battle.tscn").instantiate()
	stage.state = world
	root.add_child(stage)
	stage.set_process(false)
	stage.set_physics_process(false)
	await process_frame
	stage._process(0.0)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw

func _tray(i: int) -> Vector2:
	return stage.cards[IDS[i]].get_global_rect().get_center()

func _point(cell: Vector2i) -> Vector2:
	return stage.projection.point(world.lawn.cell_rect(cell).get_center())

func _plant(i: int, cell: Vector2i) -> bool:
	_click(_tray(i))
	_click(_point(cell))
	return world.plants.has(cell) and world.plants[cell].id==IDS[i]

func _item(key: String, point: Vector2) -> bool:
	var index := world.run.active_items.keys().find(key)
	if index<0: return false
	var event := InputEventKey.new()
	event.keycode = KEY_1+index
	event.pressed = true
	root.push_input(event,true)
	if stage.item_key!=key: return false
	_click(point)
	return stage.item_key==""

func _click(point: Vector2) -> void:
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event,true)

func _fail(reason: String) -> void:
	printerr("FAIL: ",reason)
	quit(1)
