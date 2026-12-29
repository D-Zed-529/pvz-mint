extends SceneTree

const COOK := "zombie_cooking"
const Wisdom := preload("res://scripts/campaign/wisdom.gd")
const Canopy := preload("res://scripts/ui/growth_canopy_sprays.gd")
var catalog := MintCatalog.from_baseline()
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", label)

func _run() -> void:
	var profile := ProjectSettings.globalize_path("user://").replace("\\", "/").simplify_path().get_base_dir()
	var temp := OS.get_environment("TEMP").replace("\\", "/").simplify_path()
	if profile.get_base_dir() != temp or not profile.get_file().begins_with("Mint-ZombieCooking-"):
		printerr("FAIL: expected isolated test profile")
		quit(1)
		return
	var leaf_index := Wisdom.nodes().find_custom(func(n: Dictionary) -> bool: return n.id == COOK)
	check(leaf_index >= 0 and Canopy.contours().size() == Wisdom.nodes().size() and Canopy.contours()[leaf_index].size() >= 12, "dedicated actual leaf contour")
	if leaf_index >= 0:
		var nodes := Wisdom.nodes()
		var leaf: Dictionary = nodes[leaf_index]
		check(leaf.cost == 3 and leaf.parent == 0 and leaf.ability == COOK and Wisdom.requires_upgrade(COOK, "gold"), "gold leaf costs three, only first leaf required")
		var store := MintBackyards.new()
		var record := store.load_yard(2)
		record.growth.points = 3
		check(store._persist(2, record) == OK and store.nourish_leaf(2, leaf_index) == ERR_UNAUTHORIZED, "requires parent leaf")
		record.growth.unlocks[nodes[int(leaf.parent)].id] = true
		record.growth.points = 2
		check(store._persist(2, record) == OK and store.nourish_leaf(2, leaf_index) == ERR_UNAVAILABLE, "two fertilizer insufficient")
		record.growth.points = 3
		check(store._persist(2, record) == OK and store.nourish_leaf(2, leaf_index) == OK, "purchase for exactly three")
		var reopened := MintBackyards.new().load_yard(2)
		check(reopened.growth.points == 0 and MintBackyards.wisdom_flags(reopened).get(COOK, false), "unlock survives reload")
	var r := MintRun.new(catalog, 518)
	r.plant_loadout = ["corn_thrower"]
	r.apply_wisdom({})
	r.passives = {"butter_time":"gold"}
	check(not r.can_offer_passive(COOK,"gold"), "butter without leaf")
	r.apply_wisdom({COOK:true})
	r.passives.clear()
	check(not r.can_offer_passive(COOK,"gold"), "leaf without butter")
	r.passives = {"butter_time":"white"}
	r.plant_loadout = ["peashooter"]
	check(not r.can_offer_passive(COOK,"gold"), "butter and leaf without corn")
	r.plant_loadout = ["corn_thrower"]
	for rarity: String in ["white","blue","purple"]:
		check(not r.can_offer_passive(COOK,rarity), "not offered at " + rarity)
	check(r.can_offer_passive(COOK,"gold") and r.acquire_passive(COOK,"gold"), "eligible gold without a fire passive")
	burn_case(false, true)
	burn_case(true, true)
	burn_case(false, false)
	burn_case(true, false)
	fire_sources()
	await leaf_ui(leaf_index)
	if failures == 0: print("PASS: gold offer, paid Wisdom leaf and replay, real butter impact, periodic burn across sources, expiration, unchanged direct damage")
	quit(0 if failures == 0 else 1)

func actor(w: MintBattle, id: String = "normal", boss := false, cell := Vector2i(6, 2)) -> MintZombie:
	var z := w.add_zombie(cell.y, id, boss)
	z.x = w.lawn.cell_rect(cell).get_center().x - z.width * 0.5
	z.life = 1000.0
	z.max_life = 1000.0
	return z

func butter(w: MintBattle, z: MintZombie) -> void:
	var at := Vector2(z.center_x(), w.lawn.cell_rect(Vector2i(6,2)).get_center().y)
	var shot := MintProjectile.new(at, z.row, 10.0)
	shot.corn_variant = "butter"
	shot.landing = at
	w._corn_impact(shot, [z])

func burn_case(boss: bool, has_cooking: bool) -> void:
	var r := MintRun.new(catalog, 518)
	if has_cooking: r.passives[COOK] = "gold"
	var w := MintBattle.new(r)
	var z := actor(w, "gargantuar" if boss else "normal", boss)
	var initial := 10.0 if boss else 50.0
	w.now = 1000.0
	z.freeze_until = w.now + 6000.0 # Other stun must not extend the butter mark.
	butter(w, z)
	var duration := 1000.0 if boss else 3000.0
	check(z.freeze_until == 7000.0 and z.butter_until == 1000.0 + duration and z.life == 990.0, "separate butter deadline and unchanged impact")
	w.burn(z, 5000.0)
	var last := 0.0
	for offset: float in [499.0, 500.0, duration - 1.0, duration, duration + 500.0]:
		w.now = 1000.0 + offset
		w._statuses()
		var expected := 990.0
		for tick in range(1, floori(offset / 500.0) + 1):
			expected -= initial * (2.0 if has_cooking and tick * 500.0 < duration else 1.0)
		check(is_equal_approx(z.life, expected), "tick amount/expiry boss=%s cook=%s t=%s" % [boss,has_cooking,offset])
		check(z.burn_tick == 1500.0 + floorf(offset / 500.0) * 500.0, "tick cadence unchanged")
		last = offset
	check(last == duration + 500.0 and z.burn_until == 6000.0, "burn duration unchanged")

func fire_sources() -> void:
	var r := MintRun.new(catalog, 518)
	r.passives = {COOK:"gold", "fire_spread":"gold"}
	var w := MintBattle.new(r)
	w.now = 1000.0
	var melon := actor(w, "normal", false, Vector2i(6,2))
	var lane := actor(w, "normal", false, Vector2i(6,3))
	var source := actor(w, "normal", false, Vector2i(6,4))
	var spread := actor(w, "normal", false, Vector2i(6,4))
	for z: MintZombie in [melon, lane, spread]: z.butter_until = 3000.0
	var shot := MintProjectile.new(Vector2.ZERO, melon.row, 80.0)
	shot.element = "fire"
	w._watermelon_hit(shot, melon, 80.0)
	check(melon.life == 920.0, "hot melon direct impact not doubled")
	w.fire_lanes[lane.row] = 3000.0
	w.burn(source, 2000.0)
	w.hit(source, 1000.0, "corn")
	w._collect_deaths()
	w._statuses()
	w.now = 1500.0
	w._statuses()
	check(melon.life == 820.0 and lane.life == 900.0 and spread.life == 900.0, "real hot melon, fire lane and spread share doubled ticks")
	for kind: String in ["pea", "star"]:
		var isolated := MintBattle.new(r)
		isolated.now = 1000.0
		var z := actor(isolated)
		butter(isolated, z)
		var fire := MintProjectile.new(z.bounds(isolated.lawn).get_center(), z.row, 20.0)
		fire.type = kind
		fire.element = "fire"
		isolated.projectiles.append(fire)
		isolated._update_projectiles(0.0)
		check(z.life == 970.0 and z.burn_until == 2000.0, "real fire " + kind + " direct hit and ignition")
		isolated.now = 1500.0
		isolated._statuses()
		check(z.life == 870.0, "real fire " + kind + " doubled periodic tick")

func leaf_ui(index: int) -> void:
	if index < 0: return
	var traced := Canopy.contours()
	for i in traced.size():
		if i != index: check(Geometry2D.intersect_polygons(traced[index],traced[i]).is_empty(), "no overlap with leaf %s" % i)
	var view: Variant = Control.new()
	view.set_script(load("res://scripts/ui/nursery.gd"))
	view.points = 4
	view.profile_flags = {"xin_ya":true,"market_1":true,"market_2":true,"sun_1":true,"sun_2":true,"sun_3":true}
	var bought := []
	view.persist_leaf = func(i: int) -> int: bought.append(i); return OK
	root.add_child(view)
	await process_frame
	var center: Vector2 = view.call("_point", index)
	view.call("_set_camera", clampf(338.0 - center.y, 0.0, view.get("camera_limit")))
	view.call("_refresh")
	view.call("_enter_tip", index)
	check(view.tooltip.visible and view.tip_label.text == catalog.passives[COOK].name and view.tip_action.text.contains("3"), "tooltip name and cost")
	var button: Button = view.leaf_nodes[index]
	check(button.visible and button.call("_has_point", center - button.position) and view.rims[index].visible, "leaf visible, clickable, and traced")
	view.call("_activate", index)
	check(bought == [index] and view.points == 1, "actual UI purchase spends three")
	view.queue_free()