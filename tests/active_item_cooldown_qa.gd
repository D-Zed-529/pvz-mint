extends SceneTree
## Combat item throttle, rarity scaling, legacy saves and native inventory dial.
const DECK := ["peashooter", "sunflower", "wallnut", "squash", "potato_mine"]
const KEY := "coin_magnet|white"
const RANKS := ["white", "blue", "purple", "gold"]
var failed := false

func _initialize() -> void:
	call_deferred("_run")

func _need(ok: bool, problem: String) -> bool:
	if not ok:
		failed = true
		printerr("FAIL: ", problem)
		quit(1)
	return ok

func _run() -> void:
	var temp := OS.get_environment("TEMP").replace("\\","/").simplify_path()
	var app := OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	var resolved := ProjectSettings.globalize_path("user://").replace("\\","/").simplify_path().trim_suffix("/")
	if not _need(app.get_base_dir() == temp and app.get_file().begins_with("MintItemCD-") and resolved == app.path_join("PVZ Mint Godot"), "use isolated APPDATA"): return
	var defs := MintCatalog.from_baseline()
	for index in RANKS.size():
		var c := MintRun.new(defs, 37)
		if not _need(c.acquire_passive("tool_juggler", RANKS[index]), "cannot acquire required rank"): return
		c.add_item("coin_magnet", "white", 2)
		c.add_item("garlic", "white")
		c.add_item("watering_can", "white")
		var b := MintBattle.new(c)
		b.now = 1800.0
		var seconds := [5100.0, 4000.0, 4000.0, 600.0, 0.0]
		for i in DECK.size():
			b.cooldowns[DECK[i]] = b.now + seconds[i]
		if not _need(not MintItems.activate_in_battle(b, "watering_can|white", Vector2.ZERO, "not_a_card"), "invalid target accepted"): return
		if not _need(b.active_item_until == 0.0 and b.remaining_cooldown(DECK[0]) == seconds[0], "invalid use triggered cooldown or passive"): return
		if not _need(MintItems.activate_in_battle(b, KEY, Vector2.ZERO), "valid use failed"): return
		if not _need(MintItems.remaining_cooldown(b) == 2000.0 and c.active_items.get(KEY, 0) == 1, "successful consumption/deadline"): return
		for i in DECK.size():
			var expected := maxf(0.0, seconds[i] - (1000.0 if i <= index else 0.0))
			if not _need(b.remaining_cooldown(DECK[i]) == expected, "wrong rank or tie order: " + str([index, i])): return
		var pos := b.lawn.cell_rect(Vector2i(1, 1)).get_center()
		var count := b.plants.size()
		if not _need(not MintItems.activate_in_battle(b, "garlic|white", pos) and b.plants.size() == count, "different tool used during cooldown"): return
		if not _need(not MintItems.activate_in_battle(b, KEY, Vector2.ZERO) and c.active_items.get(KEY, 0) == 1, "same stack used during cooldown"): return
		b.now += 1999.0
		var saved := MintCheckpoint.pack(b)
		var restored: MintBattle = MintCheckpoint.restore(defs, saved).battle
		if not _need(MintItems.remaining_cooldown(restored) == 1.0, "restore lost active deadline"): return
		saved.battle.erase("active_item_until")
		var legacy: MintBattle = MintCheckpoint.restore(defs, saved).battle
		if not _need(MintItems.remaining_cooldown(legacy) == 0.0, "legacy deadline default"): return
		if not _need(not MintItems.activate_in_battle(b, "garlic|white", pos), "unlocked one millisecond early"): return
		b.now += 1.0
		if not _need(MintItems.activate_in_battle(b, "garlic|white", pos), "did not unlock exactly at two seconds"): return
	print("PASS four rarities, deterministic ties, partial/empty clocks, invalid target, repeat and cross-item block, exact 2s, legacy and restored saves")
	var args := OS.get_cmdline_user_args()
	if args.has("capture"):
		await _stage(defs, app, Vector2i(1200, 720))
		if not failed: await _stage(defs, app, Vector2i(800, 480))
	else:
		await _stage(defs, "", Vector2i(1200, 720))
	quit(1 if failed else 0)

func _stage(defs: MintCatalog, folder: String, dims: Vector2i) -> void:
	root.mode = Window.MODE_WINDOWED
	root.size = dims
	var c := MintRun.new(defs, 17)
	c.level = 8
	c.passives = {"tool_juggler": "gold", "prepared_bag": "blue"}
	c.add_item("coin_magnet", "white", 2)
	c.add_item("ice_shroom", "blue", 2)
	c.add_item("mint", "purple", 3)
	c.add_item("first_aid", "gold", 8)
	var b := MintBattle.new(c)
	b.now = 16000.0
	b.sun = 325
	for row in range(1, 5):
		b.add_plant("sunflower", Vector2i(1, row))
		b.add_plant("peashooter", Vector2i(4, row))
		b.add_plant("wallnut", Vector2i(5, row))
		var enemy := b.add_zombie(row, "buckethead" if row % 2 == 0 else "conehead", false)
		enemy.x = 795.0 + 29.0 * row
	b.cooldowns["peashooter"] = b.now + 2600.0
	b.cooldowns["sunflower"] = b.now + 5700.0
	b.cooldowns["wallnut"] = b.now + 9700.0
	b.cooldowns["squash"] = b.now + 8700.0
	b.cooldowns["potato_mine"] = b.now + 500.0
	var view: Variant = load("res://scenes/battle.tscn").instantiate()
	view.state = b
	root.add_child(view)
	view.set_physics_process(false)
	for i in 3: await process_frame
	if not _need(view.hud.bag_slots.size() >= 4 and not view.hud.bag_slots[0].disabled, "initial battle tray"): return
	_key_pressed(view, KEY_1)
	if not _need(view.item_key == KEY, "hotkey failed to select"): return
	_left_click(view, view.projection.point(b.lawn.cell_rect(Vector2i(3, 2)).get_center()))
	if not _need(b.active_item_until == b.now + 2000.0 and view.item_key.is_empty(), "board click did not use item"): return
	b.now += 850.0
	view._process(1.0 / 60.0)
	_key_pressed(view, KEY_2)
	if not _need(view.item_key.is_empty() and c.active_items.get("ice_shroom|blue", 0) == 2, "hotkey bypassed cooldown"): return
	for i in 4:
		var s: Variant = view.hud.bag_slots[i]
		if not _need(s.disabled and s.recovery_dial.visible and is_equal_approx(s.recovery_dial.fraction, 0.575), "shared dial did not reach every item"): return
	if not folder.is_empty():
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		if not _need(image != null and image.save_png(folder.path_join("battle-dial-%d.png" % dims.x)) == OK, "capture did not save"): return
		var box: Rect2 = view.hud.bag_backdrop.get_global_rect()
		var target := Rect2i(root.get_stretch_transform() * box)
		image.get_region(target).save_png(folder.path_join("rail-dial-%d.png" % dims.x))
	view.paused = true
	var frozen := b.now
	view._physics_process(50.0)
	if not _need(b.now == frozen and MintItems.remaining_cooldown(b) == 1150.0, "pause advanced cooldown"): return
	view.paused = false
	b.now += 1150.0
	view._process(1.0 / 60.0)
	for i in 4:
		var slot: Variant = view.hud.bag_slots[i]
		if not _need(not slot.disabled and not slot.recovery_dial.visible, "slot not restored at ready edge"): return
	if not folder.is_empty() and dims.x == 1200 and OS.get_cmdline_user_args().has("gif"):
		var clip := Rect2i(636, 648, 564, 72)
		for frame in 32:
			if frame == 3:
				_key_pressed(view, KEY_3)
				_left_click(view, view.projection.point(b.lawn.cell_rect(Vector2i(3, 2)).get_center()))
			if frame > 3: b.now += 80.0
			view._process(0.08)
			await RenderingServer.frame_post_draw
			var image := root.get_texture().get_image().get_region(clip)
			if not _need(image.save_png(folder.path_join("dial-frame-%02d.png" % frame)) == OK, "dial animation frame save"): return
	await preload("res://tests/scene_cleanup.gd").finish(self, view)
	print("PASS battle HUD, hotkeys and click, pause and dial at ", dims)

func _key_pressed(view: Variant, code: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	view._input(e)

func _left_click(view: Variant, pos: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = pos
	event.pressed = true
	view._unhandled_input(event)
