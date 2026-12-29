extends SceneTree

const T := 1.0/60.0
var camp
var view
var world: MintBattle
var failures := 0
var checks := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok: failures += 1
	print(("PASS " if ok else "BUG ") + what)

func wait_frames() -> void:
	for i in 6: await process_frame

func click(at: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.position = at
		e.button_index = button
		e.pressed = down
		root.push_input(e, true)

func press(c: Control) -> void:
	click(c.get_global_rect().get_center())

func board_at(p: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	click(view.get_global_transform_with_canvas() * view.projection.point(p), button)

func key(code: Key, chord := false) -> void:
	var e := InputEventKey.new()
	e.pressed = true
	e.keycode = code
	e.ctrl_pressed = chord
	e.shift_pressed = chord
	root.push_input(e, true)

func find_button(base: Node, label: String) -> Button:
	for n: Node in base.find_children("*","Button",true,false):
		if n.text.begins_with(label): return n
	return null

func jump(stage: int) -> void:
	key(KEY_K, true)
	await wait_frames()
	var spin := camp.panel.find_children("*","SpinBox",true,false)[0] as SpinBox
	spin.value = stage
	press(find_button(camp.panel,"跳到指定关卡"))
	await wait_frames()
	view = camp.battle_view
	view.set_physics_process(false)
	world = camp.battle
	check(camp.mode == "game" and world.run.level == stage, "developer stage %d" % stage)
	world.waves.next_regular_ms = 900000.0
	world.next_sky = 900000.0

func spawn_choice(id: String, amount := 1) -> void:
	key(KEY_K, true)
	await wait_frames()
	press(find_button(camp.panel, "放置僵尸"))
	await wait_frames()
	var browser = camp.modal.get_node("DeveloperBrowser")
	browser.search.text = id
	browser.search.text_changed.emit(id)
	await wait_frames()
	for tile in browser.shown:
		if tile.entry.id == id:
			press(tile)
			break
	browser.quantity.value = amount
	press(browser.action)
	await wait_frames()
	check(view.developer_spawn == id, "developer selects "+id)

func finish_ticks(until: Callable, count: int) -> void:
	for i in count:
		if until.call(): break
		world.advance(T)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var base := args[0].replace("\\","/").simplify_path()
	if not OS.get_user_data_dir().replace("\\","/").simplify_path().begins_with(base+"/"):
		printerr("unsafe profile")
		quit(2)
		return
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800,480) if args.has("small") else Vector2i(1200,720)
	camp=load("res://scenes/campaign.tscn").instantiate()
	root.add_child(camp)
	current_scene=camp
	camp._start_campaign(MintCatalog.from_baseline().tuning.DEFAULT_PLANT_LOADOUT)
	await wait_frames()

	await jump(10)
	await spawn_choice("writer")
	var c := Vector2i(5,2)
	var pc := world.lawn.cell_rect(c).get_center()
	board_at(pc + Vector2(12.0,0))
	board_at(pc, MOUSE_BUTTON_RIGHT)
	if world.zombies.size() != 1:
		check(false,"writer created exactly once")
		quit(2)
		return
	var writer: MintZombie = world.zombies[0]
	world.sun=1000
	press(view.cards.sunflower)
	board_at(pc)
	world.advance(T)
	check(writer.row_edited and writer.action_row==2 and writer.action_col==-1 and world.writer_busy(), "plant directly in front of writer starts row edit, not bite")
	var sun := world.sun
	var planted := world.plants_planted
	for i in 8:
		press(view.cards.wallnut)
		board_at(world.lawn.cell_rect(Vector2i(5,1)).get_center())
	check(world.sun==sun and world.plants_planted==planted and not world.plants.has(Vector2i(5,1)), "8 blocked clicks during writing do not spend sun or plant")
	var frozen := world.now
	var writing_age := world.now-writer.action_at
	key(KEY_ESCAPE)
	await wait_frames()
	check(camp.pause_menu_visible and view.suspended and world.now==frozen, "pause during writer edit freezes battle")
	key(KEY_ESCAPE)
	await wait_frames()
	check(not view.suspended and world.now-writer.action_at==writing_age, "resume keeps writer on the same frame")
	var restored := MintCheckpoint.restore(world.run.catalog, MintCheckpoint.pack(world)).battle as MintBattle
	var loaded := restored.zombies[0]
	check(restored.writer_busy() and loaded.action_at==writer.action_at and loaded.action_row==writer.action_row, "checkpoint keeps unfinished edit and target lane")
	finish_ticks(func(): return not world.writer_busy(), 280)
	check(not world.writer_busy() and not world.plants.has(c), "row edit commits once and clears lock")
	press(view.cards.wallnut)
	board_at(pc)
	world.advance(T)
	check(world.plants.has(c) and not writer.attacking, "same tile can be replanted immediately without locking writer into bite")
	var from_x := writer.x
	finish_ticks(func(): return writer.x < from_x-65 or world.done, 480)
	check(writer.x < from_x-65 or (not writer.targetable() and world.writer_busy()), "writer can proceed to next column after last-moment planting")

	await jump(20)
	await spawn_choice("dancer")
	board_at(Vector2(world.lawn.origin.x+4.0,world.lawn.cell_rect(Vector2i(0,2)).get_center().y))
	board_at(pc, MOUSE_BUTTON_RIGHT)
	var lead: MintZombie
	for z in world.zombies:
		if z.id=="dancer": lead=z
	if lead==null:
		check(false,"dancer placed through developer tools")
		quit(2)
		return
	var front: MintZombie = lead.followers.front
	var before := front.x
	var lead_x := lead.x
	world.advance(T)
	check(not world.done, "developer dancer by left edge does not instantly lose: dancer %.1f, backup %.1f, line %.1f, intruder %s" % [lead_x,before,world.lawn.origin.x,world.intruder.id if world.intruder else "none"])

	root.remove_child(camp)
	camp.queue_free()
	camp=load("res://scenes/campaign.tscn").instantiate()
	root.add_child(camp)
	current_scene=camp
	camp._start_campaign(MintCatalog.from_baseline().tuning.DEFAULT_PLANT_LOADOUT)
	await wait_frames()
	await jump(30)
	await spawn_choice("normal")
	var target := Vector2i(3,3)
	var pt := world.lawn.cell_rect(target).get_center()
	world.sun = 500
	press(view.cards.peashooter)
	check(view.selected=="peashooter", "seed can be selected after using developer spawn tool")
	board_at(pt)
	check(world.plants.has(target) and world.zombies.is_empty(), "selected seed on grass places plant, not stale developer zombie")
	board_at(pt,MOUSE_BUTTON_RIGHT)
	var shell := Vector2i(1,1)
	var spot := world.lawn.cell_rect(shell).get_center()
	world.sun=500
	press(view.cards.wallnut)
	board_at(spot)
	var funds := world.sun
	for i in 5: board_at(spot)
	check(world.sun==funds and world.plants.has(shell), "rapid repeated occupied-tile clicks do not charge")
	await spawn_choice("normal")
	press(view.hud.shovel)
	check(view.digging and view.developer_spawn.is_empty(), "switching to shovel clears developer placement")
	for i in 5: board_at(spot)
	check(not world.plants.has(shell) and not view.digging, "shovel clears once, no stale click state")

	await spawn_choice("buckethead",30)
	var edge := Vector2(world.lawn.rect.end.x-2.0,world.lawn.cell_rect(Vector2i(8,4)).get_center().y)
	board_at(edge)
	board_at(edge,MOUSE_BUTTON_RIGHT)
	check(world.zombies.filter(func(z: MintZombie): return z.id=="buckethead" and z.row==4).size()==30, "30 enemies on far-right bottom lane spawn once each")
	var started := world.now
	for i in 20: world.advance(T)
	check(world.now>started and world.zombies.all(func(z: MintZombie): return is_finite(z.x) and z.row>=0 and z.row<world.lawn.shape.y), "dense pack keeps legal rows and finite positions")
	check(not world.done, "far-right group does not instantly lose")
	print("AUDIT completed %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
