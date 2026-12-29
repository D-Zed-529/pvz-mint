extends "res://tests/market_roundtrip.gd"
## Lane 1 is a reflected presentation fixture ONLY; normal campaign vaulters
## always travel left. The next lane provides its real unreflected twin.
var battle: MintBattle
var stage
var racers: Array[MintZombie] = []
var walls: Array[MintPlant] = []
var actors: Array[Dictionary] = []

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	dest = args[0]
	if not _isolated(): return _fail("non-disposable user://")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800,480) if args.has("small") else Vector2i(1200,720)
	battle = MintBattle.new(MintRun.new(MintCatalog.from_baseline(),42))
	battle.waves.next_regular_ms = 30000
	battle.next_sky = 30000
	stage = load("res://scenes/battle.tscn").instantiate()
	stage.state = battle
	root.add_child(stage)
	for lane in 5:
		var p := battle.add_plant("wallnut",Vector2i(5,lane))
		var z := battle.add_zombie(lane,"pole_vault",false)
		z.x = p.bounds.end.x + 40.0
		racers.append(z)
		walls.append(p)
	await RenderingServer.frame_post_draw
	for z in racers: actors.append(stage.art.peeks[z.get_instance_id()])
	actors[1].node.scale.x = -1.0
	while battle.now < 290.0: await RenderingServer.frame_post_draw
	var before := _ends(0)
	if before.is_empty() or _ends(1).is_empty() or _ends(2).is_empty(): return _fail("missing grip")
	for i in 4:
		var a: Vector2 = _ends(1)[i] - actors[1].node.global_position
		var b: Vector2 = _ends(2)[i] - actors[2].node.global_position
		if a.distance_to(b*Vector2(-1,1)) > 0.05: return _fail("mirror mismatch")
	var prep := racers[0]
	var clock := battle.now
	prep.freeze_until = clock + 245.0
	racers[3].freeze_until = prep.freeze_until
	if not battle.shovel(walls[3].bounds.get_center()): return _fail("cancel")
	battle.hit(racers[4],racers[4].max_life*2,"cherry_bomb")
	await _shot("hold")
	if not _locked(before) or actors[4].sprite.material != actors[4].ash.charred or not actors[4].pole_set.use_parent_material:
		return _fail("grip wandered or charred parts detached")
	stage.paused = true
	var paused_at := battle.now
	for i in 6:
		await RenderingServer.frame_post_draw
		if not _locked(before) or battle.now != paused_at: return _fail("pause drift")
	stage.paused = false
	while battle.now < clock + 200.0:
		await RenderingServer.frame_post_draw
		if not _locked(before) or not actors[3].pole_set.visible: return _fail("ice drift")
	var last_angle: float = actors[0].pole_set.angle
	var last_tip: Vector2
	var max_step := 0.0
	while prep.action_at < 0.0 and battle.now < 1400.0:
		var grip = actors[0].pole_set
		var ends := _ends(0)
		if ends.is_empty(): return _fail("grip lost before plant")
		last_tip = ends[0]
		if grip.tail.y > grip.far.y or ends[1].y < 82.0: return _fail("tray or upper hand")
		for i in [2,3]:
			if Geometry2D.get_closest_point_to_segment(ends[i],ends[0],ends[1]).distance_to(ends[i])>0.05:
				return _fail("grip slipped off pole")
		max_step = maxf(max_step,absf(grip.angle-last_angle))
		last_angle = grip.angle
		await RenderingServer.frame_post_draw
	if prep.action_at < 0.0 or actors[0].pole_set.visible or actors[0].sprite.self_modulate.a < 0.99:
		return _fail("brace handoff")
	var sprite: Sprite2D = actors[0].sprite
	var planted := sprite.to_global(Vector2(21,541)-sprite.texture.get_size()*0.5)
	if last_tip.distance_to(planted)>6.0 or max_step>0.235: return _fail("cap jump %s / %s" % [last_tip.distance_to(planted),max_step])
	if actors[3].pole_set.visible or actors[3].sprite.self_modulate.a<0.99 or racers[3].action_at>=0:
		return _fail("removed target retained grip")
	if racers[1].action_at != racers[2].action_at or racers[1].x != racers[2].x or prep.action_at <= racers[2].action_at:
		return _fail("jump clock")
	print("MOTION cap step ",last_tip.distance_to(planted),"px peak turn ",rad_to_deg(max_step),"deg mirror/real/iced ",racers[1].action_at," / ",racers[2].action_at," / ",prep.action_at)
	await _shot("plant")
	while battle.now < prep.action_at+133.0: await RenderingServer.frame_post_draw
	var held := [prep.x,sprite.texture,sprite.position,sprite.rotation]
	prep.freeze_until = battle.now+102.0
	for i in 2:
		await RenderingServer.frame_post_draw
		if held != [prep.x,sprite.texture,sprite.position,sprite.rotation]: return _fail("ice changed airborne pose")
	while battle.now < 2800.0: await RenderingServer.frame_post_draw
	if not stage.art.pole_drops.is_empty() or not stage.art.retired_enemies.is_empty(): return _fail("retirement")
	for i in 3:
		if not racers[i].upgraded or walls[i].health != walls[i].max_health: return _fail("vault altered")
	print("PASS: isolated mirrored grip, actual top-lane ice and pause, shovel, ash, airborne hold, release and removal")
	quit()

func _ends(i: int) -> Array:
	var grip = actors[i].get("pole_set")
	if grip==null or not grip.visible: return []
	return [grip.to_global(grip.tip),grip.to_global(grip.tail),grip.to_global(grip.near),grip.to_global(grip.far)]

func _locked(snapshot: Array) -> bool:
	return _ends(0)==snapshot and racers[0].action_at<0.0
