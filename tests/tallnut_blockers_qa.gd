extends SceneTree
## Godot campaign high-nut behavior. No real saves or developer grants.
const DT := 1.0 / 60.0
const TALL := "tall_wallnut"
var errors := 0

func _initialize() -> void:
	call_deferred("_run")

func expect(ok: bool, what: String) -> void:
	if ok: return
	errors += 1
	printerr("FAIL: ",what)

func world(grade: String = "") -> MintBattle:
	var r := MintRun.new(MintCatalog.from_baseline(),38104)
	r.level = 10
	if not grade.is_empty(): expect(r.acquire_passive(TALL, grade),"acquire "+grade)
	var b := MintBattle.new(r)
	b.now = 2500.0
	b.waves.next_regular_ms = 90000.0
	b.next_sky = 90000.0
	b.next_airdrop = 90000.0
	b.sun = 250
	return b

func march(b: MintBattle, id: String, p: MintPlant, gap := 18.0) -> MintZombie:
	var z := b.add_zombie(p.cell.y,id,false)
	z.x = p.bounds.end.x + gap
	return z

func update_once(b: MintBattle, z: MintZombie) -> void:
	b.now += DT*1000.0
	MintZombieActions.update(z,b,DT)

func _barred(grade: String) -> void:
	var w := world(grade)
	var p := w.add_plant("wallnut",Vector2i(4,2))
	var z := march(w,"pole_vault",p)
	var hp := p.health
	var edge := p.bounds.end.x - 1.0
	var start_x := z.x
	update_once(w,z)
	expect(z.jump_barred and z.action_at >= 0.0 and not z.upgraded and not z.attacking,grade+" starts a visible vault")
	expect(p.blocks_vault() and p.blocks_flight(),grade+" establishes both barriers")
	var time := float(w.t.POLE_VAULT_JUMP_TIME)
	var saved := false
	while z.action_at >= 0.0 and w.now - z.action_at <= time + 100:
		update_once(w,z)
		expect(z.x >= edge-0.001,grade+" never crosses the front edge")
		if not saved and w.now - z.action_at > time*0.32 and z.action_at >= 0:
			var x_before := z.x
			var at_before := z.action_at
			w = MintCheckpoint.restore(w.run.catalog,MintCheckpoint.pack(w)).battle
			p = w.plants[Vector2i(4,2)]
			z = w.zombies[0]
			saved = true
			expect(z.jump_barred and z.action_at == at_before and is_equal_approx(z.x,x_before),grade+" mid-hop save continues")
	expect(z.action_at < 0.0 and z.upgraded and z.attacking and z.blocked == p and z.x < start_x and is_equal_approx(z.x,edge),grade+" lands on front and begins normal feeding")
	expect(is_equal_approx(p.health,hp),grade+" no damage during leap")
	for i in range(250):
		update_once(w,z)
		if z.visual_bite_count > 0: break
	expect(z.visual_bite_count == 1 and is_equal_approx(p.health,hp-z.bite),grade+" grounded bite has real damage")

func _wing(grade: String) -> void:
	var w := world(grade)
	var p := w.add_plant("wallnut",Vector2i(4,2))
	var decoy := w.add_plant("sunflower",Vector2i(5,2))
	var z := march(w,"winged",decoy)
	var hp := p.health
	var bait := decoy.health
	for i in range(700):
		update_once(w,z)
		if z.visual_bite_count > 0: break
	expect(z.visual_bite_count == 1 and z.blocked == p and z.attacking and is_equal_approx(z.x,p.bounds.end.x),grade+" winged stops and bites")
	expect(is_equal_approx(p.health,hp-z.bite) and is_equal_approx(decoy.health,bait),grade+" bypasses ordinary bait without damage")
	p.health = 0.0
	var stop := z.x
	update_once(w,z)
	expect(not z.attacking and z.blocked == null and z.x < stop,grade+" winged returns to flight once eaten")

func _normal() -> void:
	for type in ["wallnut","sunflower",MintPlant.AIR_BARRIER_KIND]:
		var w := world()
		var p := w.add_plant(type,Vector2i(4,2))
		var z := march(w,"pole_vault",p)
		var hp := p.health
		update_once(w,z)
		expect(not z.jump_barred and z.action_at >= 0 and not p.blocks_vault(),type+" unchanged pole target")
		for i in range(200):
			update_once(w,z)
			if z.upgraded: break
		expect(z.upgraded and z.x+z.width < p.bounds.position.x and p.health == hp,type+" still vaulted")
		expect(p.blocks_flight() == (type == MintPlant.AIR_BARRIER_KIND),type+" original flight behavior")
	var midway := world("white")
	var first := midway.add_plant("sunflower",Vector2i(4,2))
	var athlete := march(midway,"pole_vault",first)
	update_once(midway,athlete)
	expect(not athlete.jump_barred,"mid-flight fixture starts over a normal plant")
	midway.plants.erase(first.cell)
	var insert := midway.add_plant("wallnut",first.cell)
	for i in range(200):
		update_once(midway,athlete)
		if athlete.upgraded: break
	expect(athlete.upgraded and athlete.x >= insert.bounds.end.x-1.0 and athlete.blocked == insert,"mid-flight high nut intercepts remaining sweep")

func _adjacent_and_frozen() -> void:
	var w := world("gold")
	var target := w.add_plant("wallnut",Vector2i(3,2))
	var bait := w.add_plant("sunflower",Vector2i(4,2))
	var pole := march(w,"pole_vault",bait)
	var untouched := bait.health
	update_once(w,pole)
	expect(not pole.jump_barred and pole.action_at >= 0.0,"cheap bait still initiates its normal jump")
	for i in range(220):
		update_once(w,pole)
		if pole.visual_bite_count > 0: break
	expect(pole.upgraded and pole.x >= target.bounds.end.x-1.0 and pole.blocked == target and target.health < target.max_health and bait.health == untouched,"adjacent high nut interrupts cheap-bait sweep and receives the bite")
	var icy := world("blue")
	var nut := icy.add_plant("wallnut",Vector2i(4,2))
	var z := march(icy,"pole_vault",nut)
	for i in range(13): update_once(icy,z)
	var frozen_at := z.x
	z.freeze_until = icy.now + 1650.0
	update_once(icy,z)
	icy = MintCheckpoint.restore(icy.run.catalog,MintCheckpoint.pack(icy)).battle
	z = icy.zombies[0]
	expect(z.jump_pause_at >= 0.0 and z.jump_barred,"frozen short arc is serialized")
	for i in range(85): update_once(icy,z)
	expect(z.x == frozen_at and z.action_at >= 0.0 and not z.upgraded,"freeze preserves in-air position and phase")
	while icy.now < z.freeze_until: update_once(icy,z)
	expect(z.jump_pause_at < 0.0 and z.jump_barred and not z.upgraded and z.action_at >= 0.0,"thaw resumes short jump instead of snapping to ground")

func _save_frame(folder: String, file: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	expect(root.get_texture().get_image().save_png(folder.path_join(file)) == OK,"capture "+file)

func _native(folder: String) -> void:
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1000,600)
	var b := world("gold")
	var p := b.add_plant("wallnut",Vector2i(4,2))
	var q := b.add_plant("wallnut",Vector2i(4,3))
	p.born = -2000
	q.born = -2000
	var pole := march(b,"pole_vault",p)
	var wing := march(b,"winged",q,0.0)
	var view = load("res://scenes/battle.tscn").instantiate()
	view.state = b
	root.add_child(view)
	view.suspended = true
	await process_frame
	await process_frame
	var launch_frame := false
	var bite_frame := false
	var wing_bite := false
	for i in range(250):
		b.now += DT*1000.0
		MintZombieActions.update(pole,b,DT)
		MintZombieActions.update(wing,b,DT)
		view.art.update_views(DT)
		if not launch_frame and pole.jump_barred and b.now-pole.action_at >= float(b.t.POLE_VAULT_JUMP_TIME)*0.49:
			launch_frame = true
			var pv: Dictionary = view.art.peeks[pole.get_instance_id()]
			expect(pv.node.z_index == 2 and pole.x >= p.bounds.end.x-1.0 and not pole.attacking,"native midair short arc and uncleared shell")
			await _save_frame(folder,"高坚果-撑杆拦跳.png")
		if not bite_frame and pole.visual_bite_at == b.now:
			bite_frame = true
			var pv: Dictionary = view.art.peeks[pole.get_instance_id()]
			expect(pole.attacking and pv.has("vaulter_hold") and p.health < p.max_health,"native vaulter feed stage on real hit")
			await _save_frame(folder,"高坚果-撑杆落地啃咬.png")
		if not wing_bite and wing.visual_bite_at == b.now:
			wing_bite = true
			var wv: Dictionary = view.art.peeks[wing.get_instance_id()]
			var tex: AtlasTexture = wv.wing_pose.texture
			expect(q.health < q.max_health and tex.atlas.resource_path.ends_with("winged_meal_poses.png") and is_equal_approx(float(wv.wing_brake),1.0),"native winged nip uses meal texture on real hit")
			await _save_frame(folder,"高坚果-翼人停飞啃咬.png")
		if launch_frame and bite_frame and wing_bite: break
	expect(launch_frame and bite_frame and wing_bite,"native phases all captured")

func _run() -> void:
	for grade in ["white","blue","purple","gold"]:
		_barred(grade)
		_wing(grade)
	_normal()
	_adjacent_and_frozen()
	var args := OS.get_cmdline_user_args()
	if DisplayServer.get_name() != "headless" and not args.is_empty(): await _native(args[0])
	if errors == 0: print("PASS: 4 rarities, pole takeoff then grounded feeding, winged meal, overflight controls, mid-flight interruption, checkpoint")
	quit(errors)

