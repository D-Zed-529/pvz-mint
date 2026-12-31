extends SceneTree
## Same three legal rows, opposite edge starts. The crowded lane has
## foreground plants; the upper/lower strips show the unoccluded gust.
var out: String
var failed := false

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800,480) if args.has("small") else Vector2i(1440,720)
	for cold in [false,true]:
		await _pass(cold,args.has("center"))
		if failed: return
	await preload("res://tests/scene_cleanup.gd").finish(self)
	print("PASS: paid edge/center fire and ice, row contacts, clock hold, expiry and disposal")
	quit()

func _pass(cold: bool,middle: bool) -> void:
	var run := MintRun.new(MintCatalog.from_baseline(),610)
	run.level = 4
	if not run.acquire_passive("skyward_pepper","gold"): return _fail("three-row loadout")
	if cold and not run.acquire_passive("calm_jalapeno","white"): return _fail("ice loadout")
	var world := MintBattle.new(run)
	world.next_sky = 60000.0
	world.waves.next_regular_ms = 60000.0
	world.sun = 500
	var source := Vector2i(4 if middle else (8 if cold else 0),2)
	for col in [1,2,3,5,6,7]: world.add_plant("wallnut",Vector2i(col,2))
	var group: Array[MintZombie] = []
	for row in 5:
		var z := world.add_zombie(row,"buckethead",false)
		z.life = 10000.0
		z.max_life = z.life
		z.x = world.lawn.cell_rect(Vector2i([3,7,6,1,3][row],row)).get_center().x-z.width*0.5
		group.append(z)
	var stage = load("res://scenes/battle.tscn").instantiate()
	stage.state = world
	root.add_child(stage)
	stage.set_process(false)
	stage.set_physics_process(false)
	await process_frame
	var layer: MintLanePayloads = stage.art.lane_payloads
	var element := "ice" if cold else "fire"
	var hits := []
	var ref: WeakRef = weakref(world)
	world.pepper_sweep.connect(func(cell,rows,frost): hits.append([cell,rows.duplicate(),frost,ref.get_ref().now]))
	var initial := run.coins
	var at := 0.0
	var onset := []
	var elapsed := []
	var pre: Image
	for frame in 41:
		var step := frame-7
		if step==0:
			stage._select("jalapeno")
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.pressed = true
			click.position = stage.get_global_transform_with_canvas()*stage.projection.point(world.lawn.cell_rect(source).get_center())
			stage._unhandled_input(click)
			if not world.plants.has(source) or world.sun!=(450 if cold else 375): return _fail("plant/cost")
		var old := world.now
		stage.paused = step in [7,8,9]
		stage._physics_process(1.0/30)
		stage._process(1.0/30)
		if step==0:
			at = world.now
			if hits!=[[source,[1,2,3],cold,at]] or world.plants.has(source): return _fail("cue "+str(hits))
			if layer.sweeps.size()!=1 or layer.sweeps[0].at!=at or layer.sweeps[0].rows!=[1,2,3] or layer.sweeps[0].cold!=cold: return _fail("mismatched view")
			for z in group: onset.append([10000.0-z.life,roundi(z.freeze_until-at) if z.freeze_until>0.0 else 0])
			var goal := [0.0,3000] if cold else [1200.0,0]
			if onset!=[[0.0,0],goal,goal,goal,[0.0,0]]: return _fail("mechanics "+str(onset))
		if step>=0:
			var age := world.now-at
			if (stage.paused and world.now!=old) or layer.clock!=world.now: return _fail("paused")
			if (age<850.0)!=(layer.sweeps.size()==1): return _fail("expiry")
			if step in [0,2,6,9,11,16,24,29]: elapsed.append([step,roundi(age)])
		await RenderingServer.frame_post_draw
		if step in [-1,0,2,6,9,11,16,24,29]:
			var image := root.get_texture().get_image()
			if step==-1: pre = image
			if step in [0,2] and not _has_limits(pre,image): return _fail("row limits "+str(step))
			if image.save_png(out.path_join(element+"-"+str(step)+".png"))!=OK: return _fail("capture")
	if run.coins!=initial or world.plants_planted!=1 or hits.size()!=1 or not layer.sweeps.is_empty() or not layer.fire_rows.is_empty(): return _fail("cleanup")
	if cold and group[3].freeze_until<=world.now: return _fail("visual cleared freeze")
	print("MOTION ",element," ",root.get_texture().get_image().get_size()," ",hits," damage/freeze ",onset," sun ",world.sun," RNG ",run.rng.state," steps ",elapsed)
	stage.queue_free()
	await process_frame
	await process_frame
	if is_instance_valid(layer): return _fail("live effect after exit")

# Open verge strips in this fixture only. Assert both ends are visible
# on contact and before the delayed far crest can arrive.
func _has_limits(before: Image, now: Image) -> bool:
	var scale := now.get_width() / 1000.0
	var turf := MintLawnProjection.SCREEN_RECT
	for row: int in [1,2,3]:
		var y := turf.position.y + turf.size.y * (row+1) / 5.0
		for x: float in [turf.position.x+2.0,turf.end.x-17.0]:
			var marked := 0
			for px in range(roundi(x*scale),roundi((x+15.0)*scale)):
				for py in range(roundi((y-38.0)*scale),roundi((y-4.0)*scale)):
					var d := now.get_pixel(px,py)-before.get_pixel(px,py)
					if maxf(absf(d.r),maxf(absf(d.g),absf(d.b))) > 35.0/255.0: marked += 1
			if marked<12: return false
	return true

func _fail(reason: String) -> void:
	failed = true
	printerr("FAIL: ",reason)
	quit(1)
