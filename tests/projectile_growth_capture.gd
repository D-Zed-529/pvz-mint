extends "res://tests/current_cooldown.gd"
## Native in-game comparison, extracted without opening a foreground window.
func _test() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or not args[0].get_file().begins_with("MintProjectile-"): return _fail("missing isolated capture path")
	out = args[0]
	var expected := out.replace("\\","/").simplify_path()
	var actual := ProjectSettings.globalize_path("user://").replace("\\","/").simplify_path().trim_suffix("/")
	if actual != expected.path_join("PVZ Mint Godot"): return _fail("no isolated save directory")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1200, 720)
	root.position = Vector2i(-15000,-15000)
	if args.has("range"):
		await _range(args)
		return
	var names := ["orbit", "eight", "both"]
	var skills := [{"satellite_orbit": "white"}, {"eight_way_star": "gold"}, {"satellite_orbit": "white", "eight_way_star": "gold"}]
	var captures := [[13,55], [6,9], [13,55]]
	for j in names.size():
		var run := MintRun.new(MintCatalog.from_baseline(), 55)
		run.passives = skills[j]
		world = MintBattle.new(run)
		world.waves.next_regular_ms = 60000.0
		world.next_sky = 60000.0
		world.sun = 200
		var star := world.add_plant("starfruit", Vector2i(3, 2))
		for row in [1, 2, 3]:
			var zombie := world.add_zombie(row, "buckethead",false)
			zombie.x = world.lawn.cell_rect(Vector2i(8,row)).get_center().x
			zombie.freeze_until = 10000.0
		await _open_field()
		for i in 108:
			stage._physics_process(1.0/30.0)
			stage._process(1.0/30.0)
			await RenderingServer.frame_post_draw
			if i in captures[j]:
				var img := root.get_texture().get_image()
				if img.save_png(out.path_join("%s-%02d.png" % [names[j],i]))!=OK: return _fail("image output")
			if args.has("clip") and i % 2 == 0:
				var img := root.get_texture().get_image()
				var box := Rect2i(Vector2i(stage.projection.point(star.bounds.get_center())*1.2)-Vector2i(160,140), Vector2i(320,280))
				var part := img.get_region(box)
				if part.save_png(out.path_join("clip-%s-%03d.png" % [names[j],i]))!=OK: return _fail("crop output")
		root.remove_child(stage)
		stage.queue_free()
		await process_frame
	print("PASS: native Godot 3-way starfruit capture")
	quit()


func _range(_args: Array) -> void:
	var placements := [25, 76, 80]
	var labels := ["bite","edge","outside"]
	var damage := []
	for j in placements.size():
		var run := MintRun.new(MintCatalog.from_baseline(), 56)
		run.passives = {"satellite_orbit": "white", "eight_way_star": "gold"}
		world = MintBattle.new(run)
		world.waves.next_regular_ms = 60000.0
		world.next_sky = 60000.0
		var star := world.add_plant("starfruit", Vector2i(3, 2))
		var zombie := world.add_zombie(2,"normal",false)
		zombie.speed = 0.0
		zombie.bite = 0.0
		zombie.life = 1000.0
		zombie.max_life = 1000.0
		zombie.x = ceilf(star.bounds.get_center().x + placements[j])
		await _open_field()
		for i in 48:
			stage._physics_process(1.0/30.0)
			stage._process(1.0/30.0)
			await RenderingServer.frame_post_draw
			if i % 2 == 0:
				var img := root.get_texture().get_image()
				var box := Rect2i(Vector2i(stage.projection.point(star.bounds.get_center())*1.2)-Vector2i(129,115), Vector2i(320,255))
				var part := img.get_region(box)
				var tag := "range-%s-%03d-%d.png" % [labels[j],i,int(1000-zombie.life)]
				if part.save_png(out.path_join(tag))!=OK: return _fail("range output")
		damage.append(int(1000-zombie.life))
		if j == 0 and not zombie.attacking: return _fail("not in bite state")
		root.remove_child(stage)
		stage.queue_free()
		await process_frame
	if damage[0] <= 0 or damage[1] <= 0 or damage[2] != 0: return _fail("native range boundary")
	print("PASS: actual native damage bite / edge / outside ", damage)
	quit()