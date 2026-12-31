extends SceneTree
## Keep a real battle defeat plus a deterministic 360-pose doorway audit.
var output: String

func _initialize() -> void: call_deferred("_test")

func _test() -> void:
	var args := OS.get_cmdline_user_args()
	output = args[0]
	var out := output.replace("\\","/").simplify_path()
	if ProjectSettings.globalize_path("user://").simplify_path().trim_suffix("/") != out.path_join("PVZ Mint Godot"):
		return _stop("isolated profile")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800,480) if args.has("small") else Vector2i(1200,720)
	var run := MintRun.new(MintCatalog.from_baseline(),77)
	if not _manual_door(run): return
	Engine.max_fps = 96
	var world := MintBattle.new(run)
	world.waves.next_regular_ms = 45000.0
	world.next_sky = 45000.0
	var stage = load("res://scenes/battle.tscn").instantiate()
	stage.state = world
	root.add_child(stage)
	var complete := [false]
	stage.next_requested.connect(func(won: bool) -> void: complete[0] = not won)
	var visitor := world.add_zombie(2,"normal",false)
	visitor.x = world.lawn.origin.x - 1.0
	var done_time := -1.0
	var arrival := PackedFloat32Array()
	var stages := {}
	var snapshots := 0
	for i in 770:
		if DisplayServer.get_name()=="headless": await process_frame
		else: await RenderingServer.frame_post_draw
		if complete[0]: break
		if not is_instance_valid(stage.breach_scene): continue
		if done_time<0.0: done_time=world.now
		if not world.done or world.now != done_time or world.intruder != visitor: return _stop("battle not frozen")
		var scene: MintBreachView = stage.breach_scene
		var actor := scene.actor
		if actor.threshold_pose<0 and scene.shot.visible and actor.position.x<450.0:
			arrival.append(actor.position.x)
			if args.has("approach-pictures") and not _record("approach-%02d" % arrival.size()): return _stop("approach screenshot")
		if actor.threshold_pose>=0 and not stages.has(actor.threshold_pose):
			stages[actor.threshold_pose] = true
			if not _record("enter-%02d" % snapshots): return _stop("threshold screenshot")
			snapshots+=1
	if stages.size()!=4 or arrival.size()<7 or not complete[0]: return _stop("real loss or a threshold beat did not play")
	if args.has("brake"):
		var end := arrival.size()-1
		if arrival[end-1]-arrival[end]>5.0 or arrival[end-2]-arrival[end-1]>8.0 or arrival[end-3]-arrival[end-2]>10.0:
			return _stop("last stride still snaps in the approach tween")
	await preload("res://tests/scene_cleanup.gd").finish(self, stage)
	print("PASS: 360 continuous shared-rig poses, same sill masks, four original threshold beats and real frozen-battle loss")
	quit()

func _manual_door(run: MintRun) -> bool:
	var scene := MintBreachView.new()
	scene.intruder = MintZombie.new("normal",2,run)
	root.add_child(scene)
	scene.shot.show()
	var actor := scene.actor
	var walker := actor.porch_street
	if walker==null or walker.street==null or scene.foreground.get_index()<=actor.get_index() or scene.foreground.get_child_count()!=3:
		_stop("missing shared rig or transparent foreground layers");return false
	var live := walker.street
	var stamps := {}
	var masked := 0
	var max_foot_error := 0.0
	var last_crown := Vector2.ZERO
	var max_crown_step := 0.0
	for i in 360:
		if i<200:
			scene._approach(i/199.0)
		else:
			scene._enter((i-200)/159.0)
			stamps[actor.threshold_pose]=true
		if actor.figure.visible or actor.porch_street.street!=live or not live.clean_body or live.puppet == null or live.face_art.texture!=live.puppet.TEX_HEAD_WALK:
			_stop("the normal intruder switched to an older image");return false
		if actor.handheld!=null or walker.hand_item.visible or walker.hand_item.texture!=null:
			_stop("the plain zombie picked up a miner's tool");return false
		var sole_a:=actor.to_local(live.puppet.sole_world(0))
		var sole_b:=actor.to_local(live.puppet.sole_world(1))
		var shoe:=sole_a if sole_a.y>=sole_b.y else sole_b
		var foot_error:= maxf(absf(shoe.y),absf(shoe.x-actor.contact.position.x))
		max_foot_error=maxf(max_foot_error,foot_error)
		if foot_error>0.05 or absf(actor.contact.modulate.a+actor.previous_contact.modulate.a-actor.shadow.modulate.a*(0.66/0.68))>0.001:
			_stop("planted shoe moved off its ground contact");return false
		var crown:=actor.to_local(live.face_art.global_position)
		if i>0: max_crown_step=maxf(max_crown_step,crown.distance_to(last_crown))
		last_crown=crown
		if scene.foreground.visible:
			var point:=scene.shot.to_local(live.puppet.sole_world(0))
			for p: Polygon2D in scene.foreground.get_children():
				if p.texture!=MintBreachView.PORCH or p.uv.size()!=p.polygon.size():
					_stop("door crop changed");return false
				if Geometry2D.is_point_in_polygon(point,p.polygon): masked+=1;break
	if stamps.size()!=4 or masked<5 or max_crown_step>8.0:
		_stop("turn lost a beat, misses the sill occlusion, or snaps the crown");return false
	print("DOOR 360 | phase counts ",stamps," | sill contact samples ",masked," | sole error ",max_foot_error," | crown motion ",max_crown_step)
	scene.free()
	return true

func _record(name: String) -> bool:
	if DisplayServer.get_name()=="headless": return true
	return root.get_texture().get_image().save_png(output.path_join(name+".png"))==OK

func _stop(reason: String) -> void:
	printerr("FAIL: "+reason)
	quit(1)
