extends "res://tests/current_cooldown.gd"
## Real Godot stage rendering at identical time/positions for before/after star filtering.
const VARIANTS := ["star","fire","ice"]

func _test() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	if not out.get_file().begins_with("MintProjectile-") or ProjectSettings.globalize_path("user://").replace("\\","/").simplify_path().trim_suffix("/") != out.replace("\\","/").simplify_path().path_join("PVZ Mint Godot"): return _fail("incorrect isolated profile")
	var key := "800" if args.has("small") else "1200"
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800,480) if args.has("small") else Vector2i(1200,720)
	root.position = Vector2i(-15000,-15000)
	var run := MintRun.new(MintCatalog.from_baseline(), 951)
	run.passives = {"eight_way_star": "gold", "satellite_orbit": "white"}
	world = MintBattle.new(run)
	world.waves.next_regular_ms = 60000.0
	world.next_sky = 60000.0
	var star := world.add_plant("starfruit", Vector2i(3, 2))
	await _open_field()
	for j in VARIANTS.size():
		if j == 1:
			run.passives["star_fire"] = "gold"
		elif j == 2:
			run.passives.erase("star_fire")
			run.passives["cold_star"] = "gold"
		world.projectiles.clear()
		star.last_shot = -10000.0
		world.now = 0.0
		for i in 17:
			stage._physics_process(1.0/30.0)
			stage._process(1.0/30.0)
			await RenderingServer.frame_post_draw
			if i in [4,8,12,16]:
				var tag := "%s-%s-%02d.png" % [key,VARIANTS[j],i]
				var img := root.get_texture().get_image()
				var screen_size := 0.8 if args.has("small") else 1.2
				var center: Vector2 = stage.projection.point(star.bounds.get_center()) * screen_size
				var frame := img.get_region(Rect2i(Vector2i(center - Vector2(138.0,109.0) * screen_size), Vector2i(Vector2(276.0,218.0) * screen_size)))
				if frame.save_png(out.path_join(tag))!=OK: return _fail("capture failed")
				if world.projectiles.size()!=8 or not world.projectiles.all(func(shot: MintProjectile) -> bool: return shot.element==VARIANTS[j] and shot.orbit_owner==star): return _fail("live orbit/projectile mismatch")
	print("PASS: all three actual star variants rendered ", root.size)
	quit()