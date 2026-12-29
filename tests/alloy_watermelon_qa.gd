extends SceneTree

const ALLOY := "alloy_watermelon"
const Wisdom := preload("res://scripts/campaign/wisdom.gd")
const Canopy := preload("res://scripts/ui/growth_canopy_sprays.gd")
const MelonArt := preload("res://scripts/ui/melon_element_art.gd")
var cat := MintCatalog.from_baseline()
var errors := 0
var finished_art := false

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, label: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL: ", label)

func fresh() -> MintRun:
	var r := MintRun.new(cat, 5602)
	if "watermelon" not in r.plant_loadout: r.plant_loadout.append("watermelon")
	return r

func ally_profile() -> void:
	var r := fresh()
	r.apply_wisdom({})
	check(not r.can_offer_passive(ALLOY, "gold"), "locked leaf hides alloy gold")
	var nodes := Wisdom.nodes()
	var index := nodes.find_custom(func(node: Dictionary) -> bool: return node.id == ALLOY)
	var leaf: Dictionary = nodes[index]
	var traced: Array = Canopy.contours()
	check(leaf.id == ALLOY and leaf.cost == 3 and traced.size() == nodes.size() and traced[index].size() > 12, "paid leaf aligned with dedicated contour")
	var store := MintBackyards.new()
	var record := store.load_yard(2)
	record.growth.points = 3
	check(store._persist(2,record) == OK and store.nourish_leaf(2,index) == ERR_UNAUTHORIZED, "respects branch prerequisites")
	record.growth.unlocks[nodes[int(leaf.parent)].id] = true
	record.growth.points = 2
	check(store._persist(2,record) == OK and store.nourish_leaf(2,index) == ERR_UNAVAILABLE, "two fertilizer not enough")
	record.growth.points = 3
	check(store._persist(2,record) == OK and store.nourish_leaf(2,index) == OK, "paid exactly three fertilizer")
	var reopened := MintBackyards.new().load_yard(2)
	r.apply_wisdom(MintBackyards.wisdom_flags(reopened))
	check(reopened.growth.points == 0 and r.can_offer_passive(ALLOY,"gold") and not r.can_offer_passive(ALLOY,"purple"), "reloaded leaf unlocks only gold")
	for other in ["ice_watermelon","hot_watermelon"]:
		r.passives.clear()
		r.apply_wisdom({ALLOY:true, "hot_watermelon":true})
		check(r.acquire_passive(ALLOY,"gold") and r.acquire_passive(other,"gold"), "alloy first can coexist with "+other)
		r.passives.clear()
		check(r.acquire_passive(other,"gold") and r.acquire_passive(ALLOY,"gold") and r.has_passive(other), "element first can coexist with "+other)
	r.passives.clear()
	r.plant_loadout.erase("watermelon")
	check(not r.can_offer_passive(ALLOY,"gold") and r.generate_passive_offers(256,"gold").all(func(offer: Dictionary) -> bool: return offer.id != ALLOY),"no melon in loadout, no alloy")
	var materials: Script = load("res://scripts/ui/materials.gd")
	var icon: Texture2D = materials.emblem("passive",ALLOY)
	check(icon != null and icon.resource_path.ends_with("alloy_watermelon.svg") and icon.get_width() == 256, "native alloy badge")
	if icon != null and not DisplayServer.get_name() == "headless" and OS.get_cmdline_user_args().size() > 0:
		icon.get_image().save_png(OS.get_cmdline_user_args()[0].path_join("合金西瓜-图标.png"))

func actor(w: MintBattle, cell: Vector2i, offset := 0.0) -> MintZombie:
	var z := w.add_zombie(cell.y,"normal",false)
	z.x = w.lawn.cell_rect(cell).get_center().x-z.width*0.5 + offset
	z.speed = 0.0
	z.life = 1500.0
	z.max_life = 1500.0
	return z

func shot_cases() -> void:
	for kind in ["alloy","ice","fire","boosted","miss"]:
		var r := fresh()
		r.passives = {ALLOY:"gold","splash_watermelon":"gold"}
		if kind == "ice": r.passives.ice_watermelon = "gold"
		if kind == "fire": r.passives.hot_watermelon = "gold"
		if kind == "boosted":
			r.passives.qilin_watermelon = "gold"
			r.passives.five_flora = "white"
		var w := MintBattle.new(r)
		w.waves.next_regular_ms = 90000.0
		w.next_sky = 90000.0
		var p := w.add_plant("watermelon", Vector2i(1,2))
		if kind == "boosted":
			for i in 4: w.add_plant(["sunflower","wallnut","squash","potato_mine"][i],Vector2i(i,0))
			w._plant_synergy()
		var cell := Vector2i(5,2)
		var center := actor(w,cell)
		var side := actor(w,cell+Vector2i.DOWN)
		var same := actor(w,cell,20.0)
		w.now = 3000.0
		MintPlantActions.update(p,w,0.0)
		check(w.projectiles.size() == 1,"fired "+kind)
		if w.projectiles.is_empty(): continue
		var shot := w.projectiles[0]
		var amount := 540.0 if kind == "boosted" else 240.0
		var color: String = kind if kind in ["ice","fire"] else "alloy"
		check(is_equal_approx(shot.amount,amount) and shot.melon_color() == color and shot.alloy_melon,"direct x3, independent and paint priority "+kind)
		var packed := MintCheckpoint.pack(w)
		var restored: MintBattle = MintCheckpoint.restore(cat,packed).battle
		var loaded := restored.projectiles[0]
		check(loaded.alloy_melon and loaded.melon_color() == color and is_equal_approx(loaded.amount,amount),"in-flight field and element persist "+kind)
		packed.battle.projectiles[0].erase("alloy_melon")
		var old: MintBattle = MintCheckpoint.restore(cat,packed).battle
		check(not old.projectiles[0].alloy_melon,"old save default remains splash")
		if kind == "miss":
			center.x += 180.0
			same.x += 180.0
		var solid := []
		var splash := []
		w.watermelon_solid_landed.connect(func(_at,_cell,paint): solid.append(paint))
		w.watermelon_element_landed.connect(func(_at,_cell,paint): splash.append(paint))
		shot.elapsed = shot.flight
		w._update_projectiles(0.0)
		check(is_equal_approx(center.life,1500.0 if kind == "miss" else 1500.0-amount) and side.life==1500.0 and same.life==1500.0, "one target or none; gold splash buff cannot restore it "+kind)
		check(solid == [color] and splash.is_empty(), "solid impact, no splash art "+kind)
		check(side.slow_until==0.0 and same.slow_until==0.0 and side.burn_until==0.0 and same.burn_until==0.0,"no status on nearby targets "+kind)
		if kind=="ice": check(center.slow==0.5 and center.slow_until==w.now+1000.0,"direct ice retained")
		if kind=="fire": check(center.burn_until==w.now+2000.0,"direct fire retained")

func art_cases(out: String) -> void:
	var r := fresh()
	var w := MintBattle.new(r)
	w.waves.next_regular_ms = 90000.0
	w.next_sky = 90000.0
	w.now = 7000.0
	w.sun = 550
	var p := w.add_plant("watermelon",Vector2i(2,2))
	actor(w,Vector2i(7,2))
	var view = load("res://scenes/battle.tscn").instantiate()
	view.state = w
	root.add_child(view)
	view.suspended = true
	await process_frame
	var original: Variant = view.cards.watermelon.figure.material
	var finishes := []
	for mode in ["alloy","ice","fire"]:
		r.passives = {ALLOY:"gold"}
		if mode == "ice": r.passives.ice_watermelon = "gold"
		if mode == "fire": r.passives.hot_watermelon = "gold"
		p.last_shot = -10000.0
		MintPlantActions.update(p,w,0.0)
		var shot := w.projectiles[0]
		shot.advance(0.22,w.t)
		w.now += 220.0
		view.art.update_views(1.0/60.0)
		view._process(1.0/60.0)
		view._select("watermelon")
		var pose: Sprite2D = view.art.peeks[p.get_instance_id()].sprite
		var seed: ShaderMaterial = view.cards.watermelon.figure.material
		var fruit: Sprite2D = view.art.peeks[shot.get_instance_id()].sprite
		check(seed != null and seed != original and view.preview.material == seed,"seed, planted and ghost shared "+mode)
		check(pose.material.get_shader_parameter("melon") == true and pose.material.get_shader_parameter("alloy") == (mode=="alloy"),"body finish "+mode)
		for tone in ["dark_tone","light_tone"]:
			check(seed.get_shader_parameter(tone) == pose.material.get_shader_parameter(tone),"body matches tray "+mode+" "+tone)
		check((seed.get_shader_parameter("alloy") == true) == (mode == "alloy") and seed.get_shader_parameter("dark_tone") == Color("#252830" if mode == "alloy" else ("#0c2557" if mode == "ice" else "#9d171d")), "element overrides metal visual "+mode)
		check(fruit.texture == MelonArt.fruit(mode) and fruit.texture != MelonArt.fruit("normal"), "flying fruit palette "+mode)
		finishes.append(seed)
		view._cancel()
		if not out.is_empty():
			await process_frame
			await RenderingServer.frame_post_draw
			check(root.get_texture().get_image().save_png(out.path_join("合金西瓜-"+mode+".png")) == OK,"native screenshot "+mode)
		w.projectiles.clear()
	check(finishes[0] != finishes[1] and finishes[0] != finishes[2] and finishes[1] != finishes[2],"unique palette material keys")
	finished_art = true
	view.queue_free()
	await process_frame

func _run() -> void:
	var temp := OS.get_environment("TEMP").replace("\\","/").simplify_path()
	var profile := OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	if profile.get_base_dir()!=temp or not profile.get_file().begins_with("MintAlloyQA-"):
		printerr("FAIL: expected isolated APPDATA")
		quit(1)
		return
	ally_profile()
	shot_cases()
	var args := OS.get_cmdline_user_args()
	await art_cases(args[0] if args.size()>0 else "")
	check(finished_art, "art cases completed")
	if errors == 0: print("PASS: paid GOLD leaf, pool, exact x3, no splash, ice/fire effects and palette, checkpoint, HUD and flying fruit")
	await preload("res://tests/scene_cleanup.gd").finish(self)
	quit(errors)

