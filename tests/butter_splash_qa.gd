extends SceneTree

const SPLASH := "butter_splash"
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

func actor(w: MintBattle, cell: Vector2i, id := "normal", boss := false) -> MintZombie:
	var z := w.add_zombie(cell.y, id, boss)
	z.x = w.lawn.cell_rect(cell).get_center().x - z.width * 0.5
	z.life = 100.0
	z.max_life = 100.0
	return z

func butter(w: MintBattle, z: MintZombie) -> void:
	var at := Vector2(z.center_x(), w.lawn.cell_rect(Vector2i(0,z.row)).get_center().y)
	var shot := MintProjectile.new(at, z.row, 10.0)
	shot.corn_variant = "butter"
	shot.landing = at
	w._corn_impact(shot,[z])

func battle(rarity: String) -> MintBattle:
	var r := MintRun.new(catalog,518)
	r.plant_loadout = ["corn_thrower"]
	if not rarity.is_empty(): r.passives[SPLASH] = rarity
	var w := MintBattle.new(r)
	w.now = 1000.0
	return w

func kill(w: MintBattle,z: MintZombie) -> void:
	w.hit(z, 1000.0, "pea")
	w._collect_deaths()

func _run() -> void:
	var profile := ProjectSettings.globalize_path("user://").replace("\\","/").simplify_path().get_base_dir()
	var temp := OS.get_environment("TEMP").replace("\\","/").simplify_path()
	if profile.get_base_dir() != temp or not profile.get_file().begins_with("Mint-ButterSplash-"):
		printerr("FAIL: expected isolated test profile")
		quit(1)
		return
	var leaf_index := Wisdom.nodes().find_custom(func(n: Dictionary) -> bool: return n.id == SPLASH)
	check(leaf_index < 0 and not Wisdom.requires_upgrade(SPLASH,"gold") and Canopy.contours().size() == Wisdom.nodes().size(), "multi-rarity butter splash has no paid tree leaf")
	var r := MintRun.new(catalog,518)
	r.plant_loadout = ["corn_thrower"]
	r.apply_wisdom({})
	check(r.can_offer_passive(SPLASH,"purple") and r.can_offer_passive(SPLASH,"gold"),"both tiers eligible without any leaf")
	check(not r.can_offer_passive(SPLASH,"white") and not r.can_offer_passive(SPLASH,"blue"),"no white or blue tiers")
	
	check(r.acquire_passive(SPLASH,"purple") and r.acquire_passive(SPLASH,"gold") and r.passive_value(SPLASH) == 3,"upgrade purple to gold")
	r.passives.clear()
	r.plant_loadout = ["peashooter"]
	check(not r.can_offer_passive(SPLASH,"purple") and not r.can_offer_passive(SPLASH,"gold"),"corn pool")

	var w := battle("purple")
	var source := actor(w,Vector2i(4,2))
	var same := actor(w,Vector2i(4,2))
	var other_row := actor(w,Vector2i(4,1))
	var other_col := actor(w,Vector2i(5,2))
	var already_dead := actor(w,Vector2i(4,2))
	var boss := actor(w,Vector2i(4,2),"gargantuar",true)
	var wing := actor(w,Vector2i(4,2),"winged",true)
	same.cold_freeze_until = 6000.0
	same.freeze_until = 6000.0
	already_dead.life = 0.0
	butter(w,source)
	check(source.butter_until == 4000.0 and source.life == 90.0,"native corn butter timing and damage")
	kill(w,source)
	check(same.butter_until == 4000.0 and same.freeze_until == 6000.0 and same.cold_freeze_until == 6000.0 and same.life == 100.0,"purple same tile, no damage or ice change")
	check(other_row.butter_until == 0.0 and other_col.butter_until == 0.0,"purple no neighboring cells")
	check(already_dead.butter_until == 0.0,"same-frame corpse excluded")
	check(boss.butter_until == 2000.0 and boss.freeze_until == 2000.0,"existing boss 1s cap")
	check(wing.butter_until == 0.0,"butter immunity winged unchanged")
	w.now = 1500.0
	var chain := actor(w,Vector2i(4,2))
	kill(w,same)
	check(chain.butter_until == 4500.0 and chain.life == 100.0,"subsequent death chains")
	var kills := w.zombies_defeated
	w._collect_deaths()
	check(w.zombies_defeated == kills,"no repeated death rewards or relay")

	w = battle("gold")
	source = actor(w,Vector2i(0,0))
	var diag := actor(w,Vector2i(1,1))
	var horizontal := actor(w,Vector2i(1,0))
	var vertical := actor(w,Vector2i(0,1))
	var far := actor(w,Vector2i(2,0))
	var outside := actor(w,Vector2i(-1,0))
	var burrow := actor(w,Vector2i(1,1),"miner",true)
	butter(w,source)
	kill(w,source)
	check(diag.butter_until == 4000.0 and horizontal.butter_until == 4000.0 and vertical.butter_until == 4000.0,"gold corner all valid neighbors and diagonal")
	check(far.butter_until == 0.0 and outside.butter_until == 0.0 and burrow.butter_until == 0.0,"gold clips grid and respects targetability")
	w = battle("gold")
	source = actor(w,Vector2i(4,2))
	same = actor(w,Vector2i(4,2))
	butter(w,source)
	w.now = 4000.0
	kill(w,source)
	check(same.butter_until == 0.0,"exact expiration no relay")
	w = battle("gold")
	source = actor(w,Vector2i(4,2))
	same = actor(w,Vector2i(4,2))
	source.freeze_until = 5000.0
	source.cold_freeze_until = 5000.0
	kill(w,source)
	check(same.butter_until == 0.0,"ordinary cold freeze not butter")
	w = battle("")
	source = actor(w,Vector2i(4,2))
	same = actor(w,Vector2i(4,2))
	butter(w,source)
	kill(w,source)
	check(same.butter_until == 0.0,"no passive no relay")
	var badge: Texture2D = load("res://scripts/ui/materials.gd").emblem("passive",SPLASH)
	check(ResourceLoader.exists("res://assets/ui/passive_badges/butter_splash.png") and badge != null and badge.get_width() == 256 and badge.get_height() == 256, "actual generated badge loaded by game card material")
	await leaf_ui(leaf_index)
	if failures == 0: print("PASS: Butter splash tiers, ordinary and boss controls, geometry, death chain/expiry, normal purple/gold pool, no paid leaf, game badge and nursery UI")
	quit(0 if failures == 0 else 1)

func leaf_ui(index: int) -> void:
	check(index < 0,"retired leaf is absent from node data")
	var view: Variant = Control.new()
	view.set_script(load("res://scripts/ui/nursery.gd"))
	view.points = 4
	view.profile_flags = {"xin_ya":true,"market_1":true,"market_2":true,"sun_1":true,"sun_2":true,"sun_3":true}
	root.add_child(view)
	await process_frame
	check(view.leaf_count == Wisdom.nodes().size() and view.leaf_nodes.size() == view.leaf_count and view.points == 4,"actual Wisdom UI has correct remaining nodes and no paid slot for splash")
	view.queue_free()
