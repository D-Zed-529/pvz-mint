extends SceneTree
## The same three profiles descend, land and return to their existing walk.
func _initialize() -> void:
	call_deferred("_check")

func _check() -> void:
	var args := OS.get_cmdline_user_args()
	var baseline := args.has("baseline")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800,480) if args.has("small") else Vector2i(1200,720)
	var world := MintBattle.new(MintRun.new(MintCatalog.from_baseline(),318))
	world.next_sky = 90000.0
	world.waves.next_regular_ms = 90000.0
	var view = load("res://scenes/battle.tscn").instantiate()
	view.state = world
	root.add_child(view)
	view.set_process(false)
	view.set_physics_process(false)
	var riders: Array[MintZombie] = []
	var due: float = world.now + world.t.WINGED_AIRDROP_FALL_TIME
	for i in 3:
		var rider := world.add_zombie(i*2,["conehead","normal","buckethead"][i],false)
		rider.x = 395.0 + 114.0*i
		rider.airdrop_until = due
		riders.append(rider)
	await process_frame
	var first := {}
	var travel := [0.0,0.0,0.0]
	var previous := {}
	var seen := {}
	var landing := -1
	for frame in 54:
		world.advance(1.0/30.0)
		view._process(1.0/30.0)
		if landing < 0 and world.now >= due: landing = frame
		for i in riders.size():
			var actor := riders[i]
			var v: Dictionary = view.art.peeks[actor.get_instance_id()]
			var rig: MintWalkerVisual = v.rig
			var body := rig.street
			if not body.visible or rig.figure.visible or body.pieces.size() != (17 if i == 1 else 16):
				return _fail("not a shared articulated body")
			if i == 1 and (body.ordinary == null or not body.ordinary.is_visible_in_tree()
					or body.spine.is_visible_in_tree()): return _fail("airborne ordinary cel")
			if not body.clean_body or not body.pieces.all(func(p: Sprite2D) -> bool:
					if p == body.ordinary: return p.texture == body.OrdinaryCels.ATLAS
					if p == body.face_art: return p.texture == body.Finish.INK
					if p in body.thighs: return p.texture == body.Finish.DENIM
					if p in body.shins: return p.texture == null and p.show_behind_parent
					return p.texture == body.Finish.body()):
				return _fail("the clean sheet must still articulate each limb")
			if not seen.has(i): seen[i] = body
			if seen[i] != body or actor.targetable() != (world.now >= due): return _fail("swapped rig or changed landing tick")
			if i != 1:
				var socket := Vector2(-40,-385 if i == 0 else -338)
				if rig.gear.visible or not body.has_fitted_crown() or body.face_art.texture != body.Finish.INK:
					return _fail("the helmet and face are not one cel")
				if body.face_art.get_parent() != body.head or rig.gear.global_position.distance_to(body.head.to_global(socket)) > 0.05:
					return _fail("head and debris socket lost the original joint")
			if not baseline and body.strap_ends.size() != (2 if world.now < due else 0): return _fail("straps did not release on landing")
			var foot := body.to_local(body.boots[1].global_position)
			if frame == 1: first[i] = foot
			if frame > 1 and world.now < due - 340:
				travel[i] = maxf(travel[i],foot.distance_to(first[i]))
			if frame > 0 and frame <= 32 and foot.distance_to(previous[i]) > 65.0: return _fail("air/ground snap")
			previous[i] = foot
			if frame == 49 and (v.canopy.visible or actor.x >= 395.0 + 114.0*i): return _fail("no walk after touchdown")
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			if frame in [5,21,29,47] and root.get_texture().get_image().save_png(args[0].path_join("delivery-%d.png" % frame)) != OK:
				return _fail("delivery snapshot")
		else: await process_frame
	print("MOTION landing tick ",landing,", suspended near boot excursion in rig units ",travel)
	if not baseline and travel.min() < 20.0: return _fail("no independent suspension")
	print("PASS: three riders, shared skeleton, 16 joints, seamless legs, fitted head cels, real landing and return to walk")
	quit()

func _fail(note: String) -> void:
	printerr("FAIL: " + note)
	quit(1)
