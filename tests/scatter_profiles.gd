extends SceneTree

var stage
var world: MintBattle
var folder: String
var created := 0
var peak := 0
var emitters := {}
var gold := 0
var dirt := 0
var paid := 0
var last_drop := Vector2.ZERO
var initial_coins := 0
var start_rng := 0

func _initialize() -> void:
	call_deferred("_run")

func _observe(n: Node) -> void:
	if not (n is CPUParticles2D or n is MultiMeshInstance2D) or n.texture != MintAtmosphere.LEAF: return
	created += 1
	emitters[n.get_instance_id()] = n
	peak = maxi(peak,emitters.size())

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	folder = args[0]
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800,480) if args.has("small") else Vector2i(1200,720)
	var run := MintRun.new(MintCatalog.from_baseline(),593)
	run.level = 10
	run.passives = {"cherry_nuke":"gold"}
	world = MintBattle.new(run)
	world.next_sky = 45000.0
	world.waves.next_regular_ms = 45000.0
	initial_coins = run.coins
	start_rng = run.rng.state
	stage = load("res://scenes/battle.tscn").instantiate()
	stage.state = world
	root.add_child(stage)
	stage.art.child_entered_tree.connect(_observe)
	stage.art.child_exiting_tree.connect(func(n: Node) -> void: emitters.erase(n.get_instance_id()))
	world.coin_credited.connect(func(value: int,_point: Vector2) -> void:
		gold += 1
		paid += value)
	world.effect.connect(func(kind: String,pt: Vector2,_extent: Vector2,_seconds: float) -> void:
		if kind == "airdrop_dust":
			last_drop = stage.projection.point(pt)
			dirt += 1)
	if args.has("overflow"):
		await _overflow()
		return
	if args.has("perf"):
		await _perf()
		return
	var dense := args.has("dense")
	var count := 45 if dense else 5
	var prey: Array[MintZombie] = []
	for i in count:
		prey.append(_spawn(i % 5, i/5 if dense else 1 + (i*3)%6))
	var landing := _spawn(2,7)
	landing.airdrop_until = 450.0
	var expected := run.coins
	for z in prey: expected += int(run.kill_coin_reward(z.coin) * z.reward_multiplier)
	await _at(270.0)
	_shot("ready")
	world.add_plant("cherry_bomb",Vector2i(3,2))
	await _at(515.0)
	if world.zombies != [landing] or world.zombies_defeated != count or run.coins != expected:
		return _fail("shielded rider or rewards")
	for z in prey:
		if z.lethal_source != "cherry_bomb": return _fail("lethal event")
	if gold != count or dirt != 1 or landing.airdrop_until >= 0: return _fail("event counts")
	_shot("land")
	var clock := world.now
	stage.paused = true
	var live := _living()
	var focus: AnimationPlayer = stage.art.landing_clips.front()
	var spot := focus.current_animation_position
	var credit: MultiMeshInstance2D = stage.art.scatter_batches.credit
	var dust: MultiMeshInstance2D = stage.art.scatter_batches.ground
	if credit.multimesh.visible_instance_count != 8*count or dust.multimesh.visible_instance_count != 5:
		return _fail("normal load lost leaves")
	if credit.material == dust.material: return _fail("clocks alias")
	var frozen: float = credit.material.get_shader_parameter("now_s")
	await create_timer(1.15).timeout
	if world.now != clock: return _fail("simulation did not pause")
	var held := _living()
	if not is_instance_valid(focus) or focus.current_animation_position != spot: return _fail("cloud not paused")
	if credit.material.get_shader_parameter("now_s") != frozen or live != 2 or held != 2: return _fail("leaves not paused")
	_shot("hold")
	stage.paused = false
	await _at(clock+165.0)
	_shot("carry")
	await _at(clock+545.0)
	var expired := _living()
	if expired or not stage.art.landing_clips.is_empty() or is_instance_valid(focus): return _fail("expiry")
	if run.rng.state != start_rng or created != 2 or peak != 2: return _fail("emitter churn or RNG")
	print("MOTION seed=593 window=",root.get_texture().get_image().get_size()," model=",clock," gold=",gold," dust=",dirt," coins=",paid," landing=",last_drop)
	print("MOTION emitter_nodes created=",created," peak=",peak," visible before/after pause=",live,"/",held," expiry=",expired," RNG start/end=",start_rng,"/",run.rng.state)
	if paid + initial_coins != run.coins: return _fail("credit replayed")
	await _teardown()
	print("PASS: live cherry clear, airdrop, model pause, original reward and teardown")
	quit()

func _living() -> int:
	var count := 0
	for emitter in emitters.values():
		if emitter is CPUParticles2D: count += 1
		elif emitter.visible and emitter.multimesh.visible_instance_count > 0: count += 1
	return count

func _spawn(row: int, col: int) -> MintZombie:
	var z := world.add_zombie(row,"normal",false)
	z.x = world.lawn.cell_rect(Vector2i(col,row)).get_center().x - z.width*0.5 + 9.0
	z.life = 10.0
	return z

func _perf() -> void:
	# Timed through the actual view, no movie, no fixed FPS. Place a fresh short-lived
	# wave each time; all coin emissions are real model credits, not direct calls into the renderer.
	await _at(500.0)
	var times := PackedFloat64Array()
	var launch_times := PackedFloat64Array()
	var payment_times := PackedFloat64Array()
	var next := 0.0
	var wave := 0
	var prior := Time.get_ticks_usec()
	while wave < 9 or world.now < next + 540.0:
		var before := gold
		var launch := world.now >= next and wave < 9
		if launch:
			next = world.now + 680.0
			wave += 1
			var rider := _spawn(wave%5,7)
			rider.airdrop_until = world.now + 1
			for i in 45:
				var z := _spawn(i%5,i/5)
				world.hit(z,z.life+1.0,"pea")
		await RenderingServer.frame_post_draw
		var current := Time.get_ticks_usec()
		var ms := (current - prior)/1000.0
		if wave > 1:
			times.append(ms)
			if launch: launch_times.append(ms)
			if gold > before: payment_times.append(ms)
		prior = current
	if created != 2 or peak != 2 or start_rng != world.run.rng.state: return _fail("batch reuse or RNG")
	if gold != 405 or dirt != 9 or world.zombies_defeated != 405 or world.run.coins != initial_coins + paid:
		return _fail("pressure reward count")
	times.sort()
	launch_times.sort()
	payment_times.sort()
	if payment_times.size() != 8: return _fail("credit sampling")
	print("STRESS: seed=593 viewport=",root.get_texture().get_image().get_size()," 9x45 real credits + 9 landings; emitter_nodes=",created," peak=",peak," paid=",paid," rng=",world.run.rng.state)
	print("MOTION real frames=",times.size()," median/p95 ms=",snappedf(times[times.size()/2],0.01),"/",snappedf(times[ceili(times.size()*0.95)-1],0.01)," spawn frames=",launch_times," credit frames=",payment_times)
	await _teardown()
	print("PASS: live pressure, rewards, scene released")
	quit()

# Secondary synthetic load; does not replace the live event and viewport tests above.
func _overflow() -> void:
	await _at(310)
	var begin := world.now
	var a := Vector2(260,300)
	var b := Vector2(500,300)
	var c := Vector2(740,300)
	var clean := root.get_texture().get_image()
	stage.art._scatter("credit",a)
	stage.art._scatter("ground",b)
	await _at(begin+165)
	var initial := root.get_texture().get_image()
	var first := [_pixels(clean,initial,a),_pixels(clean,initial,b),_pixels(clean,initial,c)]
	if first[0] < 18 or first[1] < 12 or first[2]: return _fail("missing original batch "+str(first))
	stage.art._scatter("credit",c)
	await _at(begin+503)
	var later := root.get_texture().get_image()
	var second := [_pixels(clean,later,a),_pixels(clean,later,b),_pixels(clean,later,c)]
	if second[0] or second[1] or second[2] < 18: return _fail("lifetime leakage "+str(second))
	await _at(begin+725)
	if _living(): return _fail("empty meshes must hide")
	var accepted := [0,0]
	for j in 2:
		for i in 512:
			if stage.art._scatter(["credit","ground"][j],Vector2(210 + (i%13)*37,170+(i%5)*58)):
				accepted[j] += 1
	if accepted != [96,32] or _living() != 2 or created != 2: return _fail("reservation limits")
	if world.run.rng.state != start_rng or world.run.coins != initial_coins: return _fail("synthetic effects touched game state")
	await _at(begin+945)
	print("MOTION pixels first/crossed=",first,"/",second," extra decorative requests=512+512, accepted=",accepted," live nodes=",_living())
	await _teardown()
	print("PASS: real shader pixels, staggered expiry, saturation, priority, reuse and exit while active")
	quit()

func _pixels(clean: Image, exposed: Image, spot: Vector2) -> int:
	var p := Vector2i(spot * Vector2(clean.get_size()) / root.get_visible_rect().size)
	var n := 0
	for y in range(p.y-54,p.y+54):
		for x in range(p.x-56,p.x+56):
			var d := clean.get_pixel(x,y)-exposed.get_pixel(x,y)
			if absf(d.r) + absf(d.g) + absf(d.b) > 0.11: n += 1
	return n

func _teardown() -> void:
	var live := emitters.values()
	var actor_layer = stage.art
	stage.queue_free()
	await process_frame
	await process_frame
	if is_instance_valid(actor_layer) or not emitters.is_empty(): return _fail("scene retained")
	for n in live:
		if is_instance_valid(n): return _fail("emitter retained")

func _at(goal: float) -> void:
	while world.now < goal: await physics_frame
	await RenderingServer.frame_post_draw

func _shot(name: String) -> void:
	if root.get_texture().get_image().save_png(folder.path_join(name+".png")) != OK: _fail("capture")

func _fail(why: String) -> void:
	printerr("FAIL: ",why)
	quit(1)
