extends SceneTree
## Real campaign intro with deterministic seeds; no production save writes.
const ELITE := preload("res://scripts/campaign/elite_levels.gd")
const ART := "res://assets/ui/elite_notice_fate.svg"
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func expect(ok: bool, message: String) -> void:
	if ok: return
	failures += 1
	printerr("FAIL: ", message)

func fresh_view() -> Node:
	var game: Node = load("res://scenes/campaign.tscn").instantiate()
	root.add_child(game)
	return game

func discard(game: Node) -> void:
	root.remove_child(game)
	game.queue_free()

func check_intro(game: Node, floor: int) -> void:
	expect(game.battle.elite_id == ELITE.FATE, "fate battle was instantiated on floor %d" % floor)
	expect(game.elite_intro_active and game.battle_view.suspended, "fate intro suspends floor %d" % floor)
	if not game.elite_intro_active: return
	var intro: Control = game.modal.get_node("EliteIntro")
	var badge: Control = intro.get_node("Condition")
	var note: MintHoverNote = intro.get_node("EliteRuleNote")
	var has_art := false
	for child in badge.get_children():
		if child is TextureRect and child.texture != null and child.texture.resource_path == ART:
			has_art = true
	expect(has_art and badge.size == Vector2(320, 91), "real animated modal shows fate label art")
	note._wait(badge, func() -> String: return "%s\n%s" % [ELITE.title(ELITE.FATE), ELITE.detail(ELITE.FATE, floor)], MintHoverNote.Edge.BOTTOM_RAIL)
	note._present()
	expect(note.visible and note.position.x + note.size.x <= 1000.0, "hover rules stay in viewport")
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	game._input(esc)
	expect(game.elite_intro_active, "Escape does not bypass the warning")

func _run() -> void:
	var catalog := MintCatalog.from_baseline()
	var fixture: Dictionary = {}
	for seed in range(256):
		var r := MintRun.new(catalog, seed)
		var before := r.rng.state
		var picked := []
		for floor: int in ELITE.LEVELS:
			var chosen := r.elite_for_level(floor)
			expect(chosen in ELITE.POOL and chosen not in picked, "only unique elite modifiers")
			picked.append(chosen)
			if chosen == ELITE.FATE and not fixture.has(floor): fixture[floor] = seed
		expect(r.rng.state == before and r.elite_for_level(6).is_empty(), "planning does not consume battle RNG")
	expect(fixture.size() == 3, "fate may roll at each elite milestone")
	for floor: int in fixture:
		var game := fresh_view()
		game.run = MintRun.new(catalog, fixture[floor])
		game.run.level = floor
		game._new_battle(false)
		await process_frame
		check_intro(game, floor)
		expect(is_zero_approx(game.battle.now), "battle clock stays frozen")
		var before_confirm: Dictionary = MintCheckpoint.pack(game.battle)
		discard(game)
		await process_frame
		game = fresh_view()
		game._restore(before_confirm)
		await process_frame
		check_intro(game, floor)
		if game.elite_intro_active:
			game.modal.get_node("EliteIntro/Confirm").pressed.emit()
		expect(game.run.fate_intro_seen and not game.elite_intro_active and not game.battle_view.suspended, "confirm starts the battle")
		var confirmed: Dictionary = MintCheckpoint.pack(game.battle)
		discard(game)
		await process_frame
		game = fresh_view()
		game._restore(confirmed)
		await process_frame
		expect(game.battle.elite_id == ELITE.FATE and not game.elite_intro_active, "reload keeps fate and does not repeat confirmation")
		discard(game)
		await process_frame
	var old_run := MintRun.new(catalog, int(fixture.get(5, 1)))
	var legacy := old_run.to_dict()
	legacy.erase("fate_in_pool")
	legacy.erase("fate_intro_seen")
	old_run.load_dict(legacy)
	expect(not old_run.fate_in_pool and not old_run.fate_intro_seen, "legacy run is migrated without reordering")
	var remains := ELITE.LEGACY_POOL.duplicate()
	for floor: int in ELITE.LEVELS:
		var id := old_run.elite_for_level(floor)
		expect(id in remains, "legacy elite preserved")
		remains.erase(id)
	if failures == 0: print("PASS: fate draw at all elite milestones, real modal and art, confirm/reload, stable legacy")
	quit(1 if failures else 0)
