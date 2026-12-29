extends SceneTree
## One live 100-point bite per row. Compare a clean break, overflow,
## wear only, immediate re-cover and digging while the old shell falls.
func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var before := args.has("baseline")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800,480) if args.has("small") else Vector2i(1200,720)
	var run := MintRun.new(MintCatalog.from_baseline(),606)
	if args.has("writer"):
		run.level = 10
		run.boss_order.assign(["writer","miner","dancer"])
	var world := MintBattle.new(run)
	world.next_sky = 60000.0
	world.waves.next_regular_ms = 60000.0
	var stage = load("res://scenes/battle.tscn").instantiate()
	stage.state = world
	root.add_child(stage)
	stage.set_process(false)
	stage.set_physics_process(false)
	await process_frame
	if args.has("writer"):
		await _writer(stage,world)
		return
	if args.has("full"):
		await _full(stage,world)
		return
	var hosts: Array[MintPlant] = []
	var panels: Array[Sprite2D] = []
	for row in 5:
		var p := world.add_plant("wallnut" if row in [0,2] else "sunflower",Vector2i(4,row))
		if not cover(world,p): return _fail("pumpkin")
		hosts.append(p)
	var held := []
	var observed := []
	var fallen_at := 0.0
	var frames := []
	var old_on_dig := false
	var coins := run.coins
	for frame in 42:
		if frame==3:
			# Light contact without changing wear.
			hosts[0].damage(25.0,world.now,run)
		if frame==7:
			for i in [0,1,3,4]:
				hosts[i].damage(hosts[i].shield-(60.0 if i==1 else 100.0),world.now,run)
		if frame==16:
			for row in 5:
				var z := world.add_zombie(row,"normal",false)
				z.x = hosts[row].bounds.end.x-1.0
				z.last_bite = world.now-z.bite_interval
		if frame==21:
			if not cover(world,hosts[3]) or not world.shovel(hosts[4].bounds.get_center()): return _fail("renew or dig")
		if frame==30:
			hosts[3].damage(300.0,world.now,run)
		stage.paused = frame in [18,19,20]
		var previous := world.now
		stage._physics_process(1.0/30)
		stage._process(1.0/30)
		if stage.paused and previous!=world.now: return _fail("pause advanced")
		if frame==0:
			for p in hosts: panels.append(stage.art.peeks[p.get_instance_id()].overlay)
		if frame<16:
			for i in 5:
				var expected := 2 if frame>=7 and i!=2 else 0
				if panels[i].texture!=MintPlantCombatArt.pumpkin_pose(expected): return _fail("wrong wear stage")
		if frame==16:
			fallen_at = world.now
			for p in hosts:
				observed.append([p.max_health-p.health,p.shield,p.bite_hits])
				var v: Dictionary = stage.art.peeks[p.get_instance_id()]
				if v.shield_meter.visible!=(p.shield>0.0) or v.meter.visible!=(p.health<p.max_health): return _fail("meters")
			if observed!=[[0.0,0.0,0],[40.0,0.0,1],[0.0,200.0,0],[0.0,0.0,0],[0.0,0.0,0]]: return _fail("absorption "+str(observed))
		if frame>=16:
			var elapsed := world.now-fallen_at
			for i in [0,1]:
				if panels[i].visible!=(elapsed<240.0): return _fail("expiry")
				if stage.art.peeks[hosts[i].get_instance_id()].shell_break_at!=fallen_at: return _fail("replayed at zero HP")
			if panels[2].texture!=MintPlantCombatArt.pumpkin_pose(1) or not panels[2].visible: return _fail("chipped guard")
			if frame==17:
				for s in panels: held.append([s.transform,s.texture,s.modulate])
			if stage.paused:
				for i in 5:
					if held[i]!=[panels[i].transform,panels[i].texture,panels[i].modulate]: return _fail("shell moved")
			if frame==21:
				old_on_dig = panels[4].visible
				if old_on_dig and not before: return _fail("dug an already broken shell")
			if frame>=21 and frame<30:
				if not panels[3].visible or panels[3].texture!=MintPlantCombatArt.pumpkin_pose(0) or hosts[3].shield!=300.0 or panels[3].modulate.a!=1.0: return _fail("new cover lost")
			if frame==30:
				if not panels[3].visible or stage.art.peeks[hosts[3].get_instance_id()].shell_break_at!=world.now: return _fail("second break")
			if frame in [16,17,20,21,24,26,27,30,38]: frames.append([frame,snappedf(elapsed,0.1),panels[1].visible,panels[3].visible])
		await RenderingServer.frame_post_draw
		if frame in [4,14,16,17,20,21,22,24,27,30,40]:
			if root.get_texture().get_image().save_png(args[0].path_join("shell-%d.png" % frame))!=OK: return _fail("save")
	if is_instance_valid(panels[4]) or panels[3].visible or run.coins!=coins or world.plants.size()!=4: return _fail("retirement or reward")
	print("MOTION ",root.get_texture().get_image().get_size()," bite ",observed," dug-old-shell ",old_on_dig," clocks ",frames," RNG ",run.rng.state)
	stage.queue_free()
	await process_frame
	await process_frame
	if is_instance_valid(panels[0]): return _fail("stale stage")
	print("PASS: two hosts, real attacks, wear, break, pause, cover, second break, shovel and stage release")
	quit()

func cover(world: MintBattle, plant: MintPlant) -> bool:
	world.run.add_item("pumpkin","white")
	return MintItems.activate_in_battle(world,"pumpkin|white",plant.bounds.get_center())

func _full(stage,world: MintBattle) -> void:
	for row in 5:
		for col in 9:
			var p := world.add_plant("wallnut" if col%2==0 else "sunflower",Vector2i(col,row))
			if not cover(world,p): return _fail("full cover")
	stage._process(1.0/30)
	await RenderingServer.frame_post_draw
	var initial := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var peak := initial
	var seen := []
	for frame in 11:
		if frame==0:
			for p: MintPlant in world.plants.values(): p.damage(p.shield,world.now,world.run)
		stage._physics_process(1.0/30)
		stage._process(1.0/30)
		var count := 0
		for p: MintPlant in world.plants.values():
			if stage.art.peeks[p.get_instance_id()].overlay.visible: count+=1
		seen.append(count)
		if count!=(45 if frame<8 else 0): return _fail("dense duration "+str(seen))
		await RenderingServer.frame_post_draw
		peak=maxi(peak,int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
	print("ROOT full board ",initial," +",peak-initial," shells ",seen)
	if peak!=initial: return _fail("node burst")
	print("PASS: 45 simultaneous breaks and expiry, no new nodes")
	quit()

# New protection can be applied between the last draw and the writer's
# physics commit. Even a splitting shell has to expose a valid drawn atlas.
func _writer(stage,world: MintBattle) -> void:
	var cell := Vector2i(5,2)
	var p := world.add_plant("sunflower",cell)
	if not cover(world,p): return _fail("writer setup")
	var z := world.add_boss("writer",2,false)
	z.next_write_col = 5
	z.x = p.bounds.get_center().x-z.width*0.5+1.0
	var applied := false
	var commit := -1.0
	for i in 150:
		if z.action_at>=0.0:
			commit = z.action_at+float(world.t.WRITER_WRITE_TIME+world.t.WRITER_INK_TIME)
			var left := commit-world.now
			if p.shield>0.0 and left<100.0 and not applied: p.damage(p.shield,world.now,world.run)
			if left<=1000.0/30 and not applied:
				if not cover(world,p): return _fail("writer re-cover")
				var shell: Sprite2D = stage.art.peeks[p.get_instance_id()].overlay
				if not shell.visible or shell.texture==null: return _fail("writer cannot sample shell before redraw")
				applied = true
		stage._physics_process(1.0/30)
		stage._process(1.0/30)
		await RenderingServer.frame_post_draw
		if not world.plants.has(cell):
			if not applied or z.attacking or p.bite_hits!=0 or stage.art.writer_effects.fragments.size()!=32:
				return _fail("writer layer ownership")
			print("PASS: re-cover before writer commit; 16 host and 16 shield pieces, zero bites")
			quit()
			return
	_fail("writer commit timeout")

func _fail(reason: String) -> void:
	printerr("FAIL: ",reason)
	quit(1)
