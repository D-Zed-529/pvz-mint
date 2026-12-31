extends SceneTree
## A real charge and a real lead with four backups. Measure authored sprite
## landmarks, not the hitbox. The ice-pea control must continue to move.
var world: MintBattle
var stage
var folder: String
var actors: Array[MintZombie] = []
var views: Array[Dictionary] = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var baseline := args.has("baseline")
	var arrival := args.has("arrival")
	folder = args[0]
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800,480) if args.has("small") else Vector2i(1200,720)
	var run := MintRun.new(MintCatalog.from_baseline(),602)
	run.level = 10
	run.boss_order.assign(["dancer","gargantuar","writer"])
	run.passives = {"calm_jalapeno":"white","skyward_pepper":"gold","ice_pea":"purple"}
	world = MintBattle.new(run)
	world.waves.next_regular_ms = 60000.0
	world.next_sky = 60000.0
	world.t = world.t.duplicate()
	world.t.ZOMBIE_SPAWN_X = 735.0
	stage = load("res://scenes/battle.tscn").instantiate()
	stage.state = world
	root.add_child(stage)
	var lead := world.add_boss("dancer",1,false)
	var athlete := world.add_zombie(3,"football",false)
	athlete.x = 627.0
	var slow := world.add_zombie(4,"football",false)
	slow.x = athlete.x
	actors.assign([athlete,lead.followers.down,lead])
	await _at(300.0 if arrival else 1200.0)
	for z in actors: views.append(stage.art.peeks[z.get_instance_id()])
	var initial := _marks()
	var start_x := [athlete.x,actors[1].x,lead.x]
	var slow_x := slow.x
	var start := world.now
	var ice := MintProjectile.new(slow.bounds(world.lawn).get_center(),4,1.0)
	ice.element = "ice"
	ice.slow = run.passive_value("ice_pea")
	world.projectiles.append(ice)
	_shot("moving")
	var pepper := world.add_plant("jalapeno",Vector2i(2,2))
	pepper.ready_at = world.now
	await RenderingServer.frame_post_draw
	var due := lead.freeze_until
	for i in 3:
		var z := actors[i]
		if z.freeze_until!=due or due-world.now<2950.0 or z.x!=start_x[i]: return _fail("wrong freeze or movement")
		if not views[i].statuses.frost.visible: return _fail("missing frost")
	var frozen := _marks()
	var delta := _delta(initial,frozen)
	var tiles := [initial[0][0]==frozen[0][0],initial[1][0]==frozen[1][0],initial[2][0]==frozen[2][0]]
	_shot("frozen")
	await _at(start+460.0)
	var elapsed := world.now-start
	var slow_travel := slow_x-slow.x
	var expected := slow.speed*(1.0-ice.slow)*elapsed/1000.0
	if slow.slow_until<=world.now or slow.freeze_until>world.now or absf(slow_travel-expected)>0.1 or slow_travel<2.0:
		return _fail("ice slow is not a freeze "+str([slow_travel,expected]))
	if _delta(frozen,_marks()).max()>0.0001: return _fail("frozen body drift")
	var hold := world.now
	stage.paused = true
	await create_timer(0.12).timeout
	await RenderingServer.frame_post_draw
	stage.paused = false
	if hold!=world.now or _delta(frozen,_marks()).max()>0.0001: return _fail("pause")
	# Keep every cold tick, but do not draw a long strip of identical stills.
	if args.has("compact"):
		for i in 132: world.advance(1.0/60.0)
		stage._process(1.0/60.0)
	await _at(due-48.0)
	if _delta(frozen,_marks()).max()>0.0001: return _fail("late hold")
	await _at(due)
	var release := _delta(frozen,_marks())
	if arrival and not baseline:
		for i in [1,2]:
			var former: Sprite2D = views[i].get("lead_previous")
			if former==null or not former.visible or former.texture!=initial[i][0] or former.modulate.a<0.99:
				return _fail("the expiring raised arm jumped on thaw")
	_shot("resumed")
	await _at(due+290.0)
	for i in 3:
		if views[i].has("dance_pose") or views[i].has("thaw_blend") or actors[i].x>=start_x[i]-2.0 or views[i].statuses.frost.visible or actors[i].life!=actors[i].max_life:
			return _fail("bad thaw")
	if lead.followers.size()!=4 or world.zombies_defeated!=0 or slow.life!=slow.max_life-1.0: return _fail("mechanic changed")
	print("MOTION ",root.get_texture().get_image().get_size()," ",("summon" if arrival else "stride")," [runner, crew, lead] upper/feet max px start ",delta," thaw ",release," same tiles ",tiles)
	print("MOTION due ",snappedf(due,0.1)," slowed travel ",snappedf(slow_travel,0.01)," in ",snappedf(elapsed,0.1)," RNG ",run.rng.state," survivors ",world.zombies.size())
	if not baseline and (tiles.has(false) or delta.max()>0.01 or release.max()>1.8): return _fail("lost raised pose or stopped mid-stride")
	print("PASS: before observations only" if baseline else "PASS: three frozen bodies, moving slowed control, pause, thaw and real formation")
	await preload("res://tests/scene_cleanup.gd").finish(self, stage)
	quit()

func _marks() -> Array:
	var poses := []
	for v in views:
		if v.has("football_skin"):
			var skin = v.football_skin
			poses.append([skin.mesh.texture, v.node.to_local(skin.helmet_world()),
				v.node.to_local(skin.sole_world(0)), v.node.to_local(skin.sole_world(1))])
			continue
		var sprite: Sprite2D = v.sprite
		# On release the faded-in travel tile can be present with zero opacity.
		if v.has("thaw_blend") and v.lead_previous.modulate.a>sprite.modulate.a:
			sprite = v.lead_previous
		var box := sprite.get_rect()
		var marks := [sprite.texture]
		for uv in [Vector2(0.5,0.12),Vector2(0.28,0.91),Vector2(0.70,0.91)]:
			marks.append(sprite.transform*(box.position+box.size*uv))
		poses.append(marks)
	return poses

func _delta(a: Array,b: Array) -> Array:
	var result := []
	for i in a.size():
		var peak := 0.0
		for k in range(1,4):
			peak = maxf(peak,a[i][k].distance_to(b[i][k]))
		result.append(snappedf(peak,0.0001))
	return result

func _at(ms: float) -> void:
	while world.now<ms: await RenderingServer.frame_post_draw

func _shot(key: String) -> void:
	if root.get_texture().get_image().save_png(folder.path_join(key+".png"))!=OK: _fail(key)

func _fail(reason: String) -> void:
	printerr("FAIL: ",reason)
	quit(1)
