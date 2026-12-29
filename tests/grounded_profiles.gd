extends SceneTree

# Read only existing atlas landmarks in actor-space. Eye, prop center, ground support.
const Z := preload("res://scripts/ui/zombie_visuals.gd")
var marks := {}
var world: MintBattle
var stage
var folder: String

func _initialize() -> void:
	call_deferred("_run")

func _landmarks() -> void:
	marks = {
		Z.giant_step(0): [Vector2(316,172), Vector2(138,152), Vector2(386,635)],
		Z.giant_step(1): [Vector2(309,194), Vector2(138,152), Vector2(382,635)],
		Z.giant_step(2): [Vector2(321,175), Vector2(138,152), Vector2(393,635)],
		Z.giant(false): [Vector2(441,179), Vector2(181,169), Vector2(410,744)],
		Z.giant(true): [Vector2(335,335), Vector2(572,160), Vector2(380,868)],
		Z.low_hammer_pose(false): [Vector2(412,150), Vector2(157,282), Vector2(551,651)],
		Z.low_hammer_pose(true): [Vector2(390,174), Vector2(169,395), Vector2(654,584)],
		Z.hammer_pose(0): [Vector2(369,243), Vector2(139,130), Vector2(420,695)],
		Z.hammer_pose(1): [Vector2(310,106), Vector2(121,379), Vector2(473,482)],
		Z.hammer_pose(2): [Vector2(342,113), Vector2(122,404), Vector2(459,558)],
		Z.defeat_pose("gargantuar",true): [Vector2(560,239), Vector2(221,771), Vector2(972,970)],
		Z.imp_contact_pose(1): [Vector2(131,86), null, Vector2(157,470)],
		Z.imp_contact_pose(2): [Vector2(479,110), null, Vector2(355,505)]}
	for i in 4:
		var step := Z.imp_steps()[i]
		marks[step.texture] = [[Vector2(153,123),Vector2(164,127),Vector2(254,136),Vector2(157,125)][i],null,step.origin]

func _point(view: Dictionary, index: int) -> Vector2:
	var sprite: Sprite2D = view.sprite
	var pos: Vector2 = marks[sprite.texture][index] - sprite.texture.get_size() * 0.5
	if index == 1 and view.get("braced",{}).has("joint") and view.braced.joint.visible:
		var local := pos + sprite.texture.get_size()*0.5
		return stage.art.actors.to_local(view.braced.joint.to_global(view.braced.joint.mark(local)))
	if sprite.flip_h: pos.x *= -1.0
	if index == 0 and view.has("meal") and view.meal.visible:
		return stage.art.actors.to_local(view.meal.head_mark_world(pos))
	return view.node.transform * (sprite.transform * pos)

func _run() -> void:
	_landmarks()
	var args := OS.get_cmdline_user_args()
	folder = args[0]
	var top := args.has("small")
	var brace := args.has("brace")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800,480) if top else Vector2i(1200,720)
	var run := MintRun.new(MintCatalog.from_baseline(), 592)
	run.level = 10
	run.boss_order.assign(["gargantuar", "dancer", "writer"])
	world = MintBattle.new(run)
	world.next_sky = 45000.0
	world.waves.next_regular_ms = 45000.0
	var row := 0 if top else 2
	var nut := world.add_plant("wallnut", Vector2i(5, row)) if brace else null
	var bean := world.add_plant("wallnut", Vector2i(3, 4))
	var giant := world.add_boss("gargantuar", row, false)
	giant.x = nut.bounds.end.x - 1.0 if brace else 590.0
	var biting := world.add_zombie(4, "imp", false)
	biting.x = bean.bounds.end.x - 1.0
	var walking := world.add_zombie(3, "imp", false)
	walking.x = 800.0
	var safe := world.add_zombie(3, "normal", false)
	safe.x = 311.0
	var victims := [giant,biting,walking]
	stage = load("res://scenes/battle.tscn").instantiate()
	stage.state = world
	root.add_child(stage)
	await _at(330.0)
	if not biting.attacking or (brace and giant.action_at < 0.0): return _fail("contact setup")
	var views := []
	var eyes := []
	var refs := []
	var coins := run.coins
	for z: MintZombie in victims:
		var view: Dictionary = stage.art.peeks[z.get_instance_id()]
		views.append(view)
		refs.append([view.node,view.shadow])
		eyes.append(_point(view,0))
		coins += int(run.kill_coin_reward(z.coin) * z.reward_multiplier)
	var prop := _point(views[0],1)
	var original := world.now
	var health := bean.health
	var start := []
	world.zombie_defeated.connect(func(z: MintZombie) -> void: start.append([z.id,world.now,z.lethal_source]))
	for z: MintZombie in victims:
		world.hit(z,z.life+1.0,"pea")
	await _at(original+1.0)
	if world.zombies != [safe] or world.zombies_defeated != 3 or run.coins != coins or start.size() != 3:
		return _fail("single live-model removal/reward")
	var onset: float = views[0].defeat_at
	var peak := [0.0,0.0,0.0]
	var floor_error := [0.0,0.0,0.0]
	var prop_peak := 0.0
	var paused := false
	var log := []
	var sample := 0
	var pixels := 0
	var hinged := false
	while world.now - onset < 395.0:
		var age := world.now - onset
		if stage.art.retired_enemies.size() != 3: return _fail("missing presentation")
		var pos := []
		if not views[0].has("braced") or not views[1].has("braced") or not views[2].has("braced"):
			return _fail("missing shared seat")
		var track: Dictionary = views[0].braced
		if track.has("joint"):
			hinged = true
			if age >= 141.0: return _fail("stale tool")
			var image := root.get_texture().get_image()
			var joint: Node2D = track.joint
			# Also inspect the rendered cap. A correct mathematical pivot alone did not catch clipped UVs.
			for local in [Vector2(139,130),Vector2(66,130),Vector2(212,130),Vector2(139,58),Vector2(139,202)]:
				var coord: Vector2 = joint.get_global_transform_with_canvas() * joint.mark(local)
				var pt := Vector2i(coord * Vector2(image.get_size()) / root.get_visible_rect().size)
				if not Rect2i(Vector2i.ZERO,image.get_size()).has_point(pt): return _fail("outside viewport")
				var ink := image.get_pixelv(pt)
				if ink.g > ink.r + 0.09: return _fail("cap lost %s -> %s (%s)" % [local,pt,ink])
				pixels += 1
		if age < 140.0 and not views[1].meal.visible: return _fail("grip discarded early")
		if age >= 140.0 and views[1].meal.visible: return _fail("grip remained in seated cel")
		for i in 3:
			var v: Dictionary = views[i]
			var eye := _point(v,0)
			var root_mark := _point(v,2)
			peak[i] = maxf(peak[i],eye.distance_to(eyes[i]))
			floor_error[i] = maxf(floor_error[i], absf(root_mark.y - v.defeat_origin.y))
			eyes[i] = eye
			pos.append((eye-Vector2(v.defeat_origin)).round())
			if i == 0:
				var next := _point(v,1)
				prop_peak = maxf(prop_peak,prop.distance_to(next))
				prop = next
				pos.append((next-Vector2(v.defeat_origin)).round())
			if absf(v.shadow.position.y - v.defeat_origin.y - 2.0) > 0.1: return _fail("shadow not on lane")
			if age >= 240 and v.sprite.texture != (Z.defeat_pose("gargantuar",true) if i == 0 else Z.imp_contact_pose(2)):
				return _fail("painted landing missing")
		log.append([roundi(age),pos])
		if sample in [0,3,5,8]:
			if root.get_texture().get_image().save_png(folder.path_join("rest-%d.png" % sample)) != OK: return _fail("image")
		if not paused and age >= 100:
			paused = true
			var held_clock := world.now
			stage.paused = true
			await create_timer(0.12).timeout
			for i in 3:
				if world.now != held_clock or _point(views[i],0) != eyes[i]: return _fail("pause drift")
			stage.paused = false
		sample += 1
		await RenderingServer.frame_post_draw
	await _at(onset+590)
	if not stage.art.retired_enemies.is_empty() or not stage.art.peeks.has(safe.get_instance_id()): return _fail("cleanup")
	for pair in refs:
		if is_instance_valid(pair[0]) or is_instance_valid(pair[1]): return _fail("body or shadow")
	if run.coins != coins or bean.health != health or (brace and nut.health != nut.max_health) or not stage.art.hammer_cues.is_empty():
		return _fail("no extra damage, contact, rewards")
	print("MOTION start=%s step_ms=%s seed=592 top=%s brace=%s" % [start,onset-original,top,brace])
	if args.has("trace"): print("MOTION path(age/eye+prop/bite/walk)=",log)
	print("MOTION peak_eye=",peak," peak_prop=",prop_peak," root_error=",floor_error)
	print("MOTION metal samples=",pixels)
	if hinged == (brace and top): return _fail("wrong transition for high/low kit")
	if peak[0] > 24.0 or peak[1] > 12.0 or peak[2] > 13.0 or prop_peak > (30.0 if top and brace else 74.0):
		return _fail("motion steps exceed fitted 30/60 Hz thresholds")
	if floor_error.max() > 0.25: return _fail("seat root drift")
	if not is_equal_approx(onset-original,1000.0/60.0): return _fail("late removal")
	for hit in start:
		if not is_equal_approx(hit[1],onset) or hit[2] != "pea": return _fail("source/clock mismatch")
	print("PASS: two body types, active bite and walk, three paid removals, no extra plant damage, pause, painted poses, cleanup")
	quit()

func _at(t: float) -> void:
	while world.now < t: await physics_frame
	await RenderingServer.frame_post_draw

func _fail(reason: String) -> void:
	printerr("FAIL: ",reason)
	quit(1)
