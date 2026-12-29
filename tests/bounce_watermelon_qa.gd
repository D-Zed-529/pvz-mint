extends SceneTree

const BOUNCE := "bounce_watermelon"
var cat := MintCatalog.from_baseline()
var errors := 0
var finished := false

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, label: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL: ", label)

func fresh(seed := 4118) -> MintRun:
	var run := MintRun.new(cat, seed)
	if "watermelon" not in run.plant_loadout: run.plant_loadout.append("watermelon")
	return run

func actor(b: MintBattle, point: Vector2, row: int) -> MintZombie:
	var z := b.add_zombie(row, "normal", false)
	z.x = point.x - z.width * 0.5
	z.speed = 0.0
	z.life = 1500.0
	z.max_life = 1500.0
	return z

func land(b: MintBattle, s: MintProjectile) -> void:
	b._update_projectiles(s.flight - s.elapsed + 0.0001)

func check_rolls() -> void:
	var b := MintBattle.new(fresh())
	var at := b.lawn.cell_rect(Vector2i(4,2)).get_center()
	var s := MintProjectile.new(at, 2, 80.0)
	var dirs := {}
	for i in 128:
		s.landing = at
		s.melon_hops_left = 1
		s.melon_hop_index = 0
		b._start_melon_hop(s)
		check(s.landing.x > at.x and b.lawn.contains(b.lawn.cell_at(s.landing)), "rebound always forward")
		dirs[s.row] = true
	check(dirs.has(1) and dirs.has(2) and dirs.has(3), "all three front directions occur")
	for row in [0,4]:
		for i in 25:
			s.landing = b.lawn.cell_rect(Vector2i(8,row)).get_center()
			s.melon_hops_left = 1
			s.melon_hop_index = 0
			b._start_melon_hop(s)
			check(s.row >= 0 and s.row < b.lawn.shape.y and s.landing.x > s.origin.x, "still forward at field edge")

func exercise(rarity: String, paint: String, alloy: bool) -> void:
	var run := fresh()
	run.apply_wisdom({"alloy_watermelon":true,"hot_watermelon":true})
	check(run.acquire_passive(BOUNCE,rarity), "may acquire "+rarity)
	if alloy: check(run.acquire_passive("alloy_watermelon","gold"), "coexists with alloy")
	if paint == "ice": check(run.acquire_passive("ice_watermelon","gold"), "coexists with ice")
	if paint == "fire": check(run.acquire_passive("hot_watermelon","gold"), "coexists with fire")
	var b := MintBattle.new(run)
	b.now = 3500.0
	var p := b.add_plant("watermelon",Vector2i(1,2))
	var first := actor(b,b.lawn.cell_rect(Vector2i(3,2)).get_center(),2)
	var bystander := actor(b,b.lawn.cell_rect(Vector2i(3,3)).get_center(),3)
	var solids := []
	var splashes := []
	b.watermelon_solid_landed.connect(func(_point,_cell,mat): solids.append(mat))
	b.watermelon_element_landed.connect(func(_point,_cell,mat): splashes.append(mat))
	MintPlantActions.update(p,b,0.0)
	check(b.projectiles.size() == 1, "real plant generated shot")
	if b.projectiles.is_empty(): return
	var s := b.projectiles[0]
	var count := 2 if rarity == "gold" else 1
	var strength := 240.0 if alloy else 80.0
	var high_arc := s.arc
	check(s.melon_hops_left == count and s.amount == strength, "shot payload")
	land(b,s)
	check(first.life == 1500.0-strength and bystander.life == 1500.0 and solids.size() == 1 and splashes.is_empty(), "first hit only deals direct damage")
	check(s.arc < high_arc and s.row == b.lawn.cell_at(s.landing).y, "shorter arc and true row")
	b._update_projectiles(s.flight*0.5)
	check(is_equal_approx(s.position.y, s.origin.lerp(s.landing,0.5).y-s.arc), "real parabolic midpoint")
	var packed := MintCheckpoint.pack(b)
	var loaded: MintBattle = MintCheckpoint.restore(cat,packed).battle
	if loaded.projectiles.is_empty():
		check(false,"in-flight projectile restored")
		return
	var copy := loaded.projectiles[0]
	check(copy.melon_hops_left==count-1 and copy.melon_hop_index==1 and copy.position.is_equal_approx(s.position) and copy.landing.is_equal_approx(s.landing) and copy.source_plant!=null, "save restores midpoint, ownership and count")
	if count == 2:
		var second := actor(b,s.landing,s.row)
		var off := actor(b,s.landing, mini(s.row+1,4) if s.row<4 else 3)
		land(b,s)
		land(loaded,copy)
		check(second.life == 1500.0-strength and off.life == 1500.0 and solids.size() == 2 and splashes.is_empty(), "gold middle hit still no splash")
		check(copy.landing.is_equal_approx(s.landing) and s.arc == 17.0, "save RNG matches next bounce regardless of nearby targets")
	var last := actor(b,s.landing,s.row)
	var neighbor := actor(b,s.landing, mini(s.row+1,4) if s.row<4 else 3)
	land(b,s)
	check(last.life==1500.0-strength and neighbor.life==(1500.0 if alloy else 1480.0), "final impact and ally precedence")
	check(b.projectiles.is_empty() and solids.size()==count+(1 if alloy else 0) and splashes.size()==(0 if alloy else 1), "correct termination and visual cue count")
	if paint == "ice":
		check(last.slow==0.5 and last.slow_until==b.now+1000.0, "ice kept on direct hit")
		check(neighbor.slow_until==(0.0 if alloy else b.now+1000.0), "only final splash spreads ice")
	if paint == "fire":
		check(last.burn_until==b.now+2000.0 and neighbor.burn_until==(0.0 if alloy else b.now+2000.0), "burn kept; no alloy spread")

func native_arc(out: String) -> void:
	var run := fresh()
	run.passives[BOUNCE] = "gold"
	var b := MintBattle.new(run)
	b.now = 3500.0
	b.sun = 550
	var p := b.add_plant("watermelon",Vector2i(2,2))
	var victim := actor(b,b.lawn.cell_rect(Vector2i(4,2)).get_center(),2)
	var view = load("res://scenes/battle.tscn").instantiate()
	view.state = b
	root.add_child(view)
	view.suspended = true
	await process_frame
	MintPlantActions.update(p,b,0.0)
	if b.projectiles.is_empty():
		check(false, "native shot")
		return
	var s := b.projectiles[0]
	var last := Vector2.ZERO
	var radius: float = view.art.MELON_FLIGHT_SPAN * 0.42
	for i in 3:
		if i>0:
			view.art.update_views(0.0)
			var rebound: Dictionary = view.art.peeks[s.get_instance_id()]
			check(rebound.node.position.distance_to(last + Vector2.UP*radius)<0.01,"relaunch from previous impact")
		b._update_projectiles(s.flight * 0.5)
		b.now += s.flight * 500.0
		view.art.update_views(1.0/60.0)
		var rendered: Dictionary = view.art.peeks.get(s.get_instance_id(), {})
		check(not rendered.is_empty() and rendered.sprite.visible and rendered.shadow.visible,"fruit and ground cue visible")
		var altitude: float = rendered.shadow.position.y - rendered.node.position.y - radius
		if i>0:
			var target := b.lob_target(s, b.zombies)
			var end: Vector2 = view.art._lob_crown(target, view.art._lob_ground(s, target))
			var rise: float = 0.5 * (last.y + end.y) - rendered.node.position.y - radius
			check(absf(rise - s.arc*view.art.projection.stretch.y)<0.02,"physical midpoint above line between contacts")
		else:
			check(altitude>60.0,"opening throw rises above the target")
		var held: Vector2 = rendered.node.position
		view.art.update_views(0.0)
		check(held == rendered.node.position,"pause cannot advance visual aim")
		await process_frame
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png(out.path_join("Bounce-Flight-%d.png" % i)) == OK, "real render "+str(i))
		var dt := s.flight - s.elapsed - 0.0001
		b._update_projectiles(dt)
		b.now += dt * 1000.0
		view.art.update_views(dt)
		var bottom: Vector2 = rendered.node.position + Vector2.DOWN*radius
		land(b,s)
		var hit: Dictionary = view.art.watermelon_impact.events.back()
		last = hit.contact
		check(bottom.distance_to(last)<0.35,"no spatial jump at impact")
		if i==0:
			var foot: Vector2 = view.art.peeks[victim.get_instance_id()].shadow.position
			check(hit.ground.distance_to(foot)<0.01 and last.y < foot.y - 48.0,"first thud on crown with separate ground")
	check(b.projectiles.is_empty(), "native bounce ends")
	await preload("res://tests/scene_cleanup.gd").finish(self, view)
	finished = true

func _run() -> void:
	var r := fresh()
	check(not r.can_offer_passive(BOUNCE,"white") and not r.can_offer_passive(BOUNCE,"blue") and r.can_offer_passive(BOUNCE,"purple") and r.can_offer_passive(BOUNCE,"gold"), "only purple and gold")
	r.plant_loadout.erase("watermelon")
	check(not r.can_offer_passive(BOUNCE,"purple"), "hidden when melon wasn't picked")
	check_rolls()
	for rarity in ["purple","gold"]:
		for mode in ["normal","ice","fire"]:
			for metal in [false,true]:
				exercise(rarity,mode,metal)
	var materials: Script = load("res://scripts/ui/materials.gd")
	var icon: Texture2D = materials.emblem("passive",BOUNCE)
	check(icon != null and icon.resource_path.ends_with("bounce_watermelon.png"), "card icon")
	if icon != null and OS.get_cmdline_user_args().size() > 0:
		check(icon.get_image().save_png(OS.get_cmdline_user_args()[0].path_join("Bouncing-Melon-Badge.png")) == OK, "export icon")
	if DisplayServer.get_name() != "headless" and OS.get_cmdline_user_args().size() > 0:
		await native_arc(OS.get_cmdline_user_args()[0])
		check(finished,"native renderer completed")
	if errors == 0: print("PASS: 12 real shot combinations, both rarities, low arcs, random untracked hops, final-only splash, checkpoint and card art")
	quit(errors)
