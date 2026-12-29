extends SceneTree
## Real title -> backyard smoke and isolated save/resume for the shared boss intro.
const MILESTONES := [10, 20, 30]
const YARD := 2
var failed := false

func _initialize() -> void:
	call_deferred("_run")

func _need(ok: bool, reason: String) -> bool:
	if not ok and not failed:
		failed = true
		printerr("FAIL: ", reason)
		quit(1)
	return ok

func _frames(count: int = 2) -> void:
	for i in count: await process_frame

func _screen(game: Node) -> Node:
	return game.get_node("Stage").get_child(0)

func _enter(resume: bool) -> Node:
	current_scene.get_node("Stack/Continue" if resume else "Stack/Play").pressed.emit()
	var game := current_scene
	_screen(game).get_node("Yard%d" % YARD).pressed.emit()
	if resume:
		_screen(game).get_node("ResumeCampaign").pressed.emit()
	else:
		_screen(game).get_node("NewCampaign").pressed.emit()
		_screen(game).get_node("Bottom/Fill").pressed.emit()
		_screen(game).get_node("Bottom/Start").pressed.emit()
	return game

func _reopen(game: Node) -> Node:
	game._go_title()
	await _frames(3)
	return _enter(true)

func _key(code: Key, ctrl := false, shift := false) -> void:
	var press := InputEventKey.new()
	press.keycode = code
	press.pressed = true
	press.ctrl_pressed = ctrl
	press.shift_pressed = shift
	root.push_input(press, true)

func _run() -> void:
	var app := OS.get_environment("APPDATA").replace("\\", "/").simplify_path()
	var temp := OS.get_environment("TEMP").replace("\\", "/").simplify_path()
	var actual := ProjectSettings.globalize_path("user://").replace("\\", "/").simplify_path().trim_suffix("/")
	if not _need(app.get_base_dir() == temp and app.get_file().begins_with("MintBossIntro-") and actual == app.path_join("PVZ Mint Godot"), "isolated APPDATA required"): return
	if not _need(not FileAccess.file_exists(MintBackyards.new().yard_path(YARD)), "isolated yard already present"): return
	change_scene_to_file("res://scenes/title.tscn")
	await _frames(5)
	var game := _enter(false)
	if not _need(game.mode == "game" and game.run.level == 1 and not game.boss_intro_active, "ordinary stage got boss intro"): return
	game.run.boss_order = ["gargantuar", "writer", "winged"]
	for level: int in MILESTONES:
		game.run.level = level
		game._new_battle()
		await _frames(4)
		if not _need(game.boss_intro_active and game.battle_view.suspended and game.battle.now == 0.0, "intro does not freeze at %d" % level): return
		if not _need(game.modal.get_node("BossIntro/Milestone").text == "第 %02d 关 Boss 挑战" % level, "wrong heading"): return
		var pending: Dictionary = game.storage.read(YARD)
		if not _need(level not in pending.run_state.boss_intros_seen, "unconfirmed intro was stored as dismissed"): return
		game = await _reopen(game)
		if not _need(game.boss_intro_active and game.battle_view.suspended, "pending intro lost on resume"): return
		_key(KEY_ESCAPE)
		_key(KEY_K, true, true)
		game._pause()
		game._developer()
		await _frames(4)
		if not _need(game.boss_intro_active and game.modal.has_node("BossIntro") and game.battle.now == 0.0, "mandatory intro bypassed"): return
		game.modal.get_node("BossIntro/Confirm").pressed.emit()
		if not _need(not game.boss_intro_active and not game.battle_view.suspended and level in game.run.boss_intros_seen, "confirm failed"): return
		var confirmed: Dictionary = game.storage.read(YARD)
		if not _need(level in confirmed.run_state.boss_intros_seen and confirmed.battle.now == 0.0, "confirm not written before gameplay"): return
		game = await _reopen(game)
		await _frames(4)
		if not _need(not game.boss_intro_active and game.battle.now > 0.0 and game.run.level == level, "confirmed intro was replayed or world stayed frozen"): return
		print("PASS stage ", level, ": mandatory intro, pending resume, accepted exact-time resume")
	# Old v5 checkpoint, some elapsed, no new metadata: no intrusive new overlay.
	var legacy := MintCheckpoint.pack(game.battle)
	legacy.run_state.erase("boss_intros_seen")
	if not _need(game.storage.write(YARD, legacy) == OK, "could not seed legacy checkpoint"): return
	game = await _reopen(game)
	if not _need(not game.boss_intro_active and game.battle.now > 0.0, "mid-fight legacy checkpoint interrupted"): return
	# A terminal reward-pending checkpoint must still open its reward, not a boss intro.
	game.run.level = 10
	var boss := MintBattle.new(game.run)
	boss.done = true
	if not _need(game.storage.write(YARD, MintCheckpoint.pack(boss, null, {"boss_reward_pending": true})) == OK, "seed reward checkpoint"): return
	game = await _reopen(game)
	if not _need(game.mode == "reward" and game.reward.gold and not game.boss_intro_active, "boss reward state intercepted"): return
	print("PASS legacy in-flight and existing gold reward restore")
	quit()
