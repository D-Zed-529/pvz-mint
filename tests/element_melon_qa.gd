extends SceneTree

const Wisdom := preload("res://scripts/campaign/wisdom.gd")
const Canopy := preload("res://scripts/ui/growth_canopy_sprays.gd")
const MelonArt := preload("res://scripts/ui/melon_element_art.gd")
var failures := 0
var data := MintCatalog.from_baseline()

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, test: String) -> void:
	if ok: return
	failures += 1
	printerr("FAIL: ", test)

func fresh() -> MintRun:
	var r := MintRun.new(data, 2052)
	if "watermelon" not in r.plant_loadout: r.plant_loadout.append("watermelon")
	if "starfruit" not in r.plant_loadout: r.plant_loadout.append("starfruit")
	return r

func actor(w: MintBattle, cell: Vector2i, boss := false) -> MintZombie:
	var z := w.add_zombie(cell.y, "normal", false)
	z.x = w.lawn.cell_rect(cell).get_center().x - z.width * 0.5
	z.speed = 0
	z.life = 200.0
	z.max_life = 200.0
	z.boss = boss
	return z

func rules() -> void:
	var r := fresh()
	var pairs := [["ice_pea","white","fire_pea","gold"],["cold_star","white","star_fire","gold"],["ice_watermelon","white","hot_watermelon","gold"]]
	for pair in pairs:
		r.passives.clear()
		check(r.acquire_passive(pair[0],pair[1]) and not r.can_offer_passive(pair[2],pair[3]), "held cold blocks hot "+pair[0])
		r.passives.clear()
		check(r.acquire_passive(pair[2],pair[3]) and not r.can_offer_passive(pair[0],pair[1]), "held hot blocks cold "+pair[0])
	r.passives.clear()
	check(not r.can_offer_passive("ice_fire","gold"), "no element no mixed offer")
	check(r.acquire_passive("fire_pea","gold") and r.acquire_passive("ice_fire","gold") and r.passives.ice_pea=="gold", "existing fire gifts gold cold")
	r.passives.clear()
	check(r.acquire_passive("ice_pea","blue") and r.acquire_passive("ice_fire","gold") and r.passives.ice_pea=="blue" and r.passives.fire_pea=="gold", "existing cold retains rarity, gifts gold fire")
	for effect in ["fire_spread","freeze_shatter"]:
		r.passives.clear()
		check(not r.can_offer_passive(effect,"white"), "no prerequisite "+effect)
		for prereq: String in data.passives[effect].requires_any:
			r.passives.clear()
			r.passives[prereq] = data.passives[prereq].rarities.front()
			check(r.can_offer_passive(effect,"white"), "unlocks from "+prereq)
	var leaf: Dictionary = Wisdom.nodes().filter(func(n: Dictionary) -> bool: return n.id == "hot_watermelon").front()
	check(leaf.id=="hot_watermelon" and leaf.cost==3 and Canopy.contours().size() == Wisdom.nodes().size(), "real leaf same count")
	r.passives.clear()
	r.apply_wisdom({})
	check(not r.can_offer_passive("hot_watermelon","gold"), "gold cannot bypass Wisdom")
	r.apply_wisdom({"hot_watermelon":true})
	check(r.can_offer_passive("hot_watermelon","gold") and r.wisdom_can_draw("hot_watermelon","gold"), "unlocked gold leaf")

func spreads() -> void:
	var r := fresh()
	r.passives = {"fire_spread":"white","freeze_shatter":"white"}
	var w := MintBattle.new(r)
	var cell := Vector2i(4,2)
	var good := actor(w,cell)
	var next := actor(w,cell+Vector2i.RIGHT)
	var down := actor(w,cell+Vector2i.DOWN)
	var first := actor(w,cell)
	w.now = 1000.0
	good.burn_until = 9000.0
	good.slow_until = 9000.0
	good.burn_tick = 1250.0
	first.burn_until = 2000.0
	first.slow_until = 2000.0
	first.slow = 0.5
	first.life = 0
	w._collect_deaths()
	check(good.burn_until == 3000.0 and good.burn_tick == 1250.0 and good.slow_until == 3000.0 and good.slow == 0.5, "replace timer and keep burn tick")
	w.now += 100.0
	var second := actor(w,cell)
	second.burn_until = 2000.0
	second.slow_until = 2000.0
	second.slow = 0.2
	second.life = 0
	w._collect_deaths()
	check(good.burn_until == 3100.0 and good.slow_until == 3100.0 and good.slow == 0.2, "last carrier wins; no additive time")
	for excluded in [next,down]:
		check(excluded.burn_until == 0.0 and excluded.slow_until == 0.0, "adjacent tile excluded")


func cascades() -> void:
	var r := fresh()
	r.passives = {"fire_spread":"white","freeze_shatter":"white"}
	var w := MintBattle.new(r)
	var a := Vector2i(4,2)
	var b := a + Vector2i.RIGHT
	var original := actor(w,a)
	var carrier := actor(w,a)
	var next := actor(w,b)
	var end := actor(w,b)
	var outside := actor(w,b+Vector2i.DOWN)
	var expired := actor(w,b+Vector2i.RIGHT)
	w.now = 100.0
	w.burn(original,2000.0)
	original.slow = 0.30
	original.slow_until = 2100.0
	original.life = 0.0
	w._collect_deaths()
	check(carrier.burn_until == 2100.0 and carrier.slow_until == 2100.0, "initial receiver")
	w.now = 800.0
	carrier.x = w.lawn.cell_rect(b).get_center().x - carrier.width * 0.5
	carrier.life = 0.0
	w._collect_deaths()
	check(next.burn_until == 2800.0 and next.slow_until == 2800.0 and next.slow == 0.30, "inherited statuses relay again at death in new tile")
	w.now = 1400.0
	next.life = 0.0
	w._collect_deaths()
	check(end.burn_until == 3400.0 and end.slow_until == 3400.0 and end.slow == 0.30, "third transfer refreshes but does not stack")
	w.now = 3401.0
	end.x = w.lawn.cell_rect(b+Vector2i.RIGHT).get_center().x - end.width * 0.5
	end.life = 0.0
	w._collect_deaths()
	check(expired.burn_until == 0.0 and expired.slow_until == 0.0 and outside.burn_until == 0.0 and outside.slow_until == 0.0, "expired carriers and other rows never relay")

func butter() -> void:
	for boss in [false,true]:
		var w := MintBattle.new(fresh())
		var cell := Vector2i(4,2)
		var z := actor(w,cell,boss)
		var shot := MintProjectile.new(Vector2.ZERO,2,10.0)
		shot.landing = w.lawn.cell_rect(cell).get_center()
		shot.corn_variant = "butter"
		w._corn_impact(shot, w.targets())
		check(z.freeze_until == (1000.0 if boss else 3000.0) and z.butter_until == z.freeze_until,"butter duration")

func melon() -> void:
	for kind in ["normal","ice","fire"]:
		var r := fresh()
		if kind == "ice": r.passives.ice_watermelon = "gold"
		if kind == "fire": r.passives.hot_watermelon = "gold"
		if kind == "normal":
			r.passives.qilin_watermelon = "gold"
			r.passives.splash_watermelon = "blue"
			r.passives.fast_watermelon_card = "purple"
		var w := MintBattle.new(r)
		w.next_sky = 90000.0
		w.waves.next_regular_ms = 90000.0
		var plant := w.add_plant("watermelon", Vector2i(0,2))
		check(w.card_cooldown("watermelon") == (5500.0 if kind=="normal" else 7000.0), "plant cooldown independent of attack")
		var target := actor(w,Vector2i(4,2))
		var diagonal := actor(w,Vector2i(5,3))
		var excluded := actor(w,Vector2i(6,2))
		w.now = 3000.0
		w.advance(1.0/60.0)
		check(w.projectiles.size()==1, "real projectile created")
		if w.projectiles.is_empty(): continue
		var shot := w.projectiles[0]
		check(is_equal_approx(shot.amount,144.0 if kind=="normal" else 80.0) and shot.element == kind, "direct multiplier only and element")
		shot.landing = w.lawn.cell_rect(Vector2i(4,2)).get_center()
		var event := []
		w.watermelon_element_landed.connect(func(_at,_cell,element):event.append(element))
		w._watermelon_impact(shot,w.targets())
		check(is_equal_approx(target.life,56.0 if kind=="normal" else 120.0) and is_equal_approx(diagonal.life,176.0 if kind=="normal" else 180.0) and excluded.life==200.0, "damage channels, diagonal and no double-hit")
		check(event == [kind], "render receives correct element")
		if kind=="ice":
			check(target.slow == 0.5 and diagonal.slow_until == w.now+1000.0 and excluded.slow_until==0.0,"ice splash and duration")
		if kind=="fire":
			check(target.burn_until == w.now+2000.0 and diagonal.burn_until==w.now+2000.0 and excluded.burn_until==0.0,"burn splash and duration")
			w._watermelon_impact(shot,w.targets())
			check(target.burn_until == w.now+4000.0,"directly applied burn still stacks")
		var first := plant.last_shot
		while w.now < first + 2180.0: w.advance(1.0/60.0)
		check(plant.last_shot == first, "not fired before 2.2 seconds")
		while w.now < first + 2230.0: w.advance(1.0/60.0)
		check(plant.last_shot - first >= 2199.999 and plant.last_shot - first < 2230.0, "fired at 2.2 seconds")

func same_palette(seed: ShaderMaterial, field: ShaderMaterial) -> bool:
	for tone in ["dark_tone","light_tone","melon"]:
		if field.get_shader_parameter(tone) != seed.get_shader_parameter(tone): return false
	return field.get_shader_parameter("melon") == true and field.get_shader_parameter("alloy") == false

func roster_and_art() -> void:
	var table = load("res://scenes/seed_table.tscn").instantiate()
	root.add_child(table)
	await process_frame
	var grid := table.get_node("Candidates") as GridContainer
	check(table.picked.size() == mini(data.plants.size(),table.PAGE_SIZE) and table.picked.has("watermelon") and grid.columns == 6, "melon on first page")
	var card = table.picked.watermelon
	check(grid.get_global_rect().encloses(card.get_global_rect()) and card.portrait.texture != null, "visible melon card within seed bench")
	table._fill()
	table._remove(0)
	table._toggle("watermelon")
	var roster: Array = table.choices.duplicate()
	check(roster.size() == 10 and "watermelon" in roster and not "peashooter" in roster and not table.get_node("Bottom/Start").disabled, "choose melon and start with ten cards")
	root.remove_child(table)
	table.queue_free()
	var r := fresh()
	r.plant_loadout = roster
	var w := MintBattle.new(r)
	var view = load("res://scenes/battle.tscn").instantiate()
	view.state = w
	root.add_child(view)
	view.set_physics_process(false)
	var p := w.add_plant("watermelon", Vector2i(2,2))
	var star := w.add_plant("starfruit", Vector2i(1,1))
	await process_frame
	await process_frame
	var chip = view.cards.watermelon
	var on_field := view.art.peeks[p.get_instance_id()].sprite as Sprite2D
	var star_field := view.art.peeks[star.get_instance_id()].sprite as Sprite2D
	var original: Material = chip.figure.material
	var cold: ShaderMaterial
	for mode in ["ice","fire","normal"]:
		r.passives.erase("ice_watermelon")
		r.passives.erase("hot_watermelon")
		if mode == "ice":
			check(r.acquire_passive("ice_watermelon","blue"), "in-run ice acquire")
			check(r.acquire_passive("cold_star","blue"), "in-run star acquire")
		if mode == "fire": check(r.acquire_passive("hot_watermelon","gold"), "in-run heat acquire")
		await process_frame
		await process_frame
		view.selected = "watermelon"
		view._set_seed_preview()
		check(view.preview.material == chip.figure.material, "seed ghost follows tray "+mode)
		check(view.cards.starfruit.figure.material == star_field.material and star_field.material != null, "existing elemental star look still shared")
		if mode == "ice":
			cold = chip.figure.material as ShaderMaterial
			check(cold != null and cold != original and same_palette(cold,on_field.material), "ice color shared by live field and tray")
		elif mode == "fire":
			check(chip.figure.material != null and chip.figure.material != cold and same_palette(chip.figure.material,on_field.material), "fresh hot color shared by live field and tray")
		else:
			check(chip.figure.material == original and on_field.material.get_shader_parameter("melon") == false, "clearing either buff restores normal visuals")
	await preload("res://tests/scene_cleanup.gd").finish(self,view)

func roster_pool() -> void:
	var r := fresh()
	var melon_keys := ["fast_watermelon_card","qilin_watermelon","splash_watermelon","ice_watermelon","hot_watermelon"]
	for id: String in melon_keys:
		var mats = load("res://scripts/ui/materials.gd")
		var badge: Texture2D = mats.emblem("passive", id)
		check(badge != null and badge.resource_path.ends_with(id+".png"), "resolved final badge "+id)
		check(r.can_offer_passive(id, data.passives[id].rarities.front()), "available when planted "+id)
	r.plant_loadout.erase("watermelon")
	r.plant_loadout.erase("peashooter")
	var excluded := {}
	for id: String in data.passives:
		var related: bool = id in melon_keys or "peashooter" in data.passive_plants.get(id, [])
		for tier: String in data.passives[id].rarities:
			if related: check(not r.can_offer_passive(id,tier), "unselected plant excluded "+id)
			else: excluded[r.item_key(id,tier)] = true
	check(r.roll_shop_offer("passive",excluded).is_empty(), "real shop cannot draw unselected plant badges")
	for tier: String in data.rarities:
		for offer: Dictionary in r.generate_passive_offers(200,tier):
			check(not offer.id in melon_keys and not "peashooter" in data.passive_plants.get(offer.id, []), "reward filtered at "+tier)
	r.passives.ice_watermelon = "purple"
	check(not r.can_offer_passive("freeze_shatter","white"), "stale passive for an absent plant does not unlock relay")

func _run() -> void:
	rules()
	spreads()
	cascades()
	butter()
	melon()
	for kind in ["ice","fire"]:
		check(MelonArt.fruit(kind) != MelonArt.fruit("normal"), "alternate palette texture "+kind)
	roster_pool()
	await roster_and_art()
	if failures == 0: print("PASS: elemental mechanics, Wisdom, cooldowns, 5 icons, seed bench, shop/reward roster and live seed/ghost/field sync")
	quit(failures)

