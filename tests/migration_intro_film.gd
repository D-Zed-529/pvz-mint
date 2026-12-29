extends SceneTree
const Elite := preload("res://scripts/campaign/elite_levels.gd")
const ArtPath := "res://assets/ui/elite_notice_migration.svg"

func _initialize() -> void:
	root.mode = Window.MODE_WINDOWED
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	root.position = Vector2i(-16000,-16000)
	root.size = Vector2i(1200,720)
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("FAIL: output directory missing")
		quit(1)
		return
	var folder := args[0]
	root.position = Vector2i(-16000,-16000)
	var run := MintRun.new(MintCatalog.from_baseline(),1)
	run.level = 15
	for seed_value in range(1,1000):
		run.rng.seed = seed_value
		if run.elite_for_level(15) == Elite.MIGRATION: break
	var game: Node = load("res://scenes/campaign.tscn").instantiate()
	root.add_child(game)
	game.run = run
	game._new_battle(false)
	for frame in 8: await process_frame
	await create_timer(0.35).timeout
	if game.battle.elite_id != Elite.MIGRATION or not game.elite_intro_active:
		printerr("FAIL: no actual migration intro")
		quit(1)
		return
	var intro: Control = game.modal.get_node("EliteIntro")
	var badge: Control = intro.get_node("Condition")
	var has_art := false
	for child in badge.get_children():
		if child is TextureRect and child.texture != null and child.texture.resource_path == ArtPath:
			has_art = true
	if not has_art or intro.get_node("DuskGardenFrame").texture.resource_path != "res://assets/ui/elite_notice_frame.svg":
		printerr("FAIL: imported art or shared frame missing")
		quit(1)
		return
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(folder.path_join("migration-plate.png")) != OK:
		printerr("FAIL: first screenshot")
		quit(1)
		return
	var note: MintHoverNote = intro.get_node("EliteRuleNote")
	note._wait(badge, func() -> String: return "%s\n%s" % [Elite.title(Elite.MIGRATION), Elite.detail(Elite.MIGRATION, 15)], MintHoverNote.Edge.BOTTOM_RAIL)
	note._present()
	await process_frame
	await RenderingServer.frame_post_draw
	if not note.visible or root.get_texture().get_image().save_png(folder.path_join("migration-plate-hover.png")) != OK:
		printerr("FAIL: hover screenshot")
		quit(1)
		return
	print("PASS: native level-15 elite migration uses the same frame, imported vector lettering, and existing hover note.")
	quit()