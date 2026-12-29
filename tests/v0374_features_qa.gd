extends SceneTree

const EliteRules := preload("res://scripts/battle/elite_rules.gd")
const EliteLevels := preload("res://scripts/campaign/elite_levels.gd")
const Wisdom := preload("res://scripts/campaign/wisdom.gd")
const Canopy := preload("res://scripts/ui/growth_canopy_sprays.gd")

var catalog := MintCatalog.from_baseline()
var errors := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, msg: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL: ", msg)

func _battle(passives: Dictionary = {}, level := 1, elite := "") -> MintBattle:
	var r := MintRun.new(catalog, 73)
	r.level = level
	r.plant_loadout = ["peashooter", "sunflower", "wallnut", "cherry_bomb", "potato_mine", "squash", "chomper", "coffee_shroom", "watermelon", "starfruit"]
	r.passives = passives.duplicate()
	var w := MintBattle.new(r, elite)
	w.waves.next_regular_ms = 999999.0
	w.next_sky = 999999.0
	w.events = null
	return w

func _run() -> void:
	_test_cherry_and_aoe_no_4_row_bug()
	_test_free_shroom()
	_test_condensed_spore_non_piercing()
	_test_vanguard_chomp()
	_test_twin_sunflower_barrage_x2()
	_test_vault_party_elite()
	if errors == 0:
		print("PASS: v0374_features_qa (4-row fix, free_shroom, condensed spores, vanguard_chomp, twin barrage x2, vault_party)")
	else:
		printerr("FAIL: %d checks failed in v0374_features_qa" % errors)
	quit(1 if errors > 0 else 0)

func _test_cherry_and_aoe_no_4_row_bug() -> void:
	# 1. Cherry bomb at row 1 (3x3 covers rows 0, 1, 2 ONLY — NEVER row 3 or 4!)
	var w := _battle()
	var zs: Array[MintZombie] = []
	for row in 5:
		var z := w.add_zombie(row, "normal", false)
		z.x = w.lawn.cell_rect(Vector2i(4, row)).get_center().x - z.width * 0.5
		zs.append(z)
	w.add_plant("cherry_bomb", Vector2i(4, 1))
	w.advance(0.05)
	check(zs[0].life <= 0.0 and zs[1].life <= 0.0 and zs[2].life <= 0.0, "cherry at row 1 kills rows 0, 1, 2")
	check(is_equal_approx(zs[3].life, zs[3].max_life) and is_equal_approx(zs[4].life, zs[4].max_life), "cherry at row 1 does NOT hit row 3 or 4 (4-row bug fixed)")

	# 2. Cherry bomb at row 0 covers ONLY rows 0 and 1 (never row 2)
	var w0 := _battle()
	var z0 := w0.add_zombie(0, "normal", false)
	var z1 := w0.add_zombie(1, "normal", false)
	var z2 := w0.add_zombie(2, "normal", false)
	for z in [z0, z1, z2]:
		z.x = w0.lawn.cell_rect(Vector2i(4, z.row)).get_center().x - z.width * 0.5
	w0.add_plant("cherry_bomb", Vector2i(4, 0))
	w0.advance(0.05)
	check(z0.life <= 0.0 and z1.life <= 0.0 and is_equal_approx(z2.life, z2.max_life), "cherry at row 0 hits rows 0-1 only, not row 2")

	# 3. Potato mine on row 1 does NOT trigger on row 2 zombie
	var wm := _battle()
	var mine := wm.add_plant("potato_mine", Vector2i(4, 1))
	mine.ready_at = 0.0
	var zm := wm.add_zombie(2, "normal", false)
	zm.x = wm.lawn.cell_rect(Vector2i(4, 2)).get_center().x - zm.width * 0.5
	wm.advance(0.05)
	check(mine.health > 0.0 and is_equal_approx(zm.life, zm.max_life), "potato mine on row 1 ignores row 2 zombie")

	# 4. Local quake on row 1 stuns rows 0-2 only, NOT row 3
	var wq := _battle({"local_quake": "gold"})
	var sq := wq.add_plant("squash", Vector2i(4, 1))
	var qz: Array[MintZombie] = []
	for row in 4:
		var z := wq.add_zombie(row, "normal", false)
		z.x = wq.lawn.cell_rect(Vector2i(4, row)).get_center().x - z.width * 0.5
		z.max_life = 9000.0
		z.life = 9000.0
		z.speed = 0.0
		qz.append(z)
	for _t in 60:
		wq.advance(1.0 / 60.0)
	check(qz[0].stun_until > wq.now and qz[2].stun_until > wq.now, "local_quake stuns rows 0 and 2")
	check(qz[3].stun_until <= wq.now, "local_quake on row 1 does NOT stun row 3")

func _test_free_shroom() -> void:
	check(catalog.passives.has("free_shroom"), "free_shroom registered in catalog")
	check(Wisdom.requires_upgrade("free_shroom", "gold"), "free_shroom gated by Wisdom Tree")
	check(Canopy.contours().size() == Wisdom.nodes().size(), "Wisdom canopy leaf contours match node count (%d==%d)" % [Canopy.contours().size(), Wisdom.nodes().size()])
	var w_base := _battle()
	check(w_base.card_cost("coffee_shroom") == 25, "coffee_shroom costs 25 sun without free_shroom")
	var w_free := _battle({"free_shroom": "gold"})
	check(w_free.card_cost("coffee_shroom") == 0, "coffee_shroom costs 0 sun with free_shroom")
	w_free.sun = 0
	check(w_free.plant_seed("coffee_shroom", Vector2i(2, 2)), "can plant coffee_shroom at 0 sun with free_shroom")
	w_free.cooldowns.clear()
	check(w_free.plant_seed("coffee_shroom", Vector2i(2, 2)), "can evolve coffee_shroom at 0 sun with free_shroom")
	check(w_free.plants[Vector2i(2, 2)].shroom_stage == 2, "coffee_shroom evolved to stage 2 for free")
	var materials = load("res://scripts/ui/materials.gd")
	var tex: Texture2D = materials.emblem("passive", "free_shroom")
	check(tex != null and tex.get_size() == Vector2(256, 256), "free_shroom badge texture is 256x256")

func _test_condensed_spore_non_piercing() -> void:
	var w := _battle()
	var s1 := w.add_plant("coffee_shroom", Vector2i(2, 1))
	var s2 := w.add_plant("coffee_shroom", Vector2i(2, 2))
	s2.shroom_stage = 2
	var a1 := w.add_zombie(1, "normal", false)
	var a2 := w.add_zombie(1, "normal", false)
	a1.x = w.lawn.cell_rect(Vector2i(4, 1)).get_center().x
	a2.x = w.lawn.cell_rect(Vector2i(5, 1)).get_center().x
	var b1 := w.add_zombie(2, "normal", false)
	var b2 := w.add_zombie(2, "normal", false)
	b1.x = w.lawn.cell_rect(Vector2i(5, 2)).get_center().x
	b2.x = w.lawn.cell_rect(Vector2i(6, 2)).get_center().x
	for z in [a1, a2, b1, b2]:
		z.speed = 0.0
	MintPlantActions.update(s1, w, 0.016)
	MintPlantActions.update(s2, w, 0.016)
	check(w.projectiles.size() == 2 and w.projectiles[0].pierce == 0 and w.projectiles[1].pierce == 0, "small & long spores have no innate piercing")
	for _f in 90:
		w._update_projectiles(1.0 / 60.0)
	check(a1.life < a1.max_life and is_equal_approx(a2.life, a2.max_life), "spore_small hits first zombie only without piercing")
	check(b1.life < b1.max_life and is_equal_approx(b2.life, b2.max_life), "spore_long hits first zombie only without piercing")
	var t1: Texture2D = load("res://assets/effects/spore_small.png")
	var t2: Texture2D = load("res://assets/effects/spore_long.png")
	check(t1 != null and t2 != null and t1.get_size() == Vector2(128, 128) and t2.get_size() == Vector2(128, 128), "condensed spore textures loaded")

func _test_vanguard_chomp() -> void:
	# 1. Verify all 4 tiers HP gain (50/100/150/200%)
	var ratios := {"white": 0.5, "blue": 1.0, "purple": 1.5, "gold": 2.0}
	for rarity: String in ratios:
		var w := _battle({"vanguard_chomp": rarity})
		var ch := w.add_plant("chomper", Vector2i(2, 2))
		var base_max := ch.max_health
		var nut := w.add_plant("wallnut", Vector2i(3, 2))
		var nut_max := nut.max_health
		w.advance(0.05)
		check(not w.plants.has(Vector2i(3, 2)), rarity + ": front wallnut eaten by idle chomper")
		check(ch.state == "digesting", rarity + ": chomper enters digesting after eating front plant")
		check(is_equal_approx(ch.max_health, base_max + nut_max * float(ratios[rarity])), rarity + ": chomper max HP increased by exact ratio")
		check(is_equal_approx(ch.health, ch.max_health), rarity + ": chomper current HP increased alongside max HP")

	# 2. Triggers plant death buffs: last_bequest, explosive_wallnut, fruit_platter, AND plant_immortality (then eats revived plant too!)
	var wb := _battle({"vanguard_chomp": "gold", "last_bequest": "gold", "plant_immortality": "gold"})
	var ch2 := wb.add_plant("chomper", Vector2i(2, 1))
	var ch2_start := ch2.max_health
	var sf := wb.add_plant("sunflower", Vector2i(3, 1))
	var sf_orig_max := sf.max_health
	wb.advance(0.05)
	check(wb.suns.size() > 0, "vanguard_chomp eating sunflower triggers last_bequest sun drops")
	check(wb.plants.has(Vector2i(3, 1)) and sf.immortality_used and sf.health > 0.0, "vanguard_chomp triggers plant_immortality revival on front plant")
	var revived_max := sf.max_health
	check(is_equal_approx(ch2.max_health, ch2_start + sf_orig_max * 2.0), "first bite adds 200% of original max_health")
	# Advance past digest + swallow so chomper becomes idle again and eats the revived plant too!
	wb.now = ch2.ready_at + 10.0
	wb.advance(0.05) # enters swallowing
	wb.now = ch2.ready_at + 10.0
	wb.advance(0.05) # returns to idle and eats revived sunflower!
	check(not wb.plants.has(Vector2i(3, 1)), "chomper eats revived plant too once idle again")
	check(is_equal_approx(ch2.max_health, ch2_start + sf_orig_max * 2.0 + revived_max * 2.0), "second bite adds 200% of revived max_health")

	# 3. Triggers explosive_wallnut and fruit_platter
	var we := _battle({"vanguard_chomp": "white", "explosive_wallnut": "gold", "fruit_platter": "gold"})
	we.add_plant("chomper", Vector2i(2, 2))
	we.add_plant("wallnut", Vector2i(3, 2))
	var z_near := we.add_zombie(2, "normal", false)
	z_near.x = we.lawn.cell_rect(Vector2i(3, 2)).get_center().x
	we.add_plant("chomper", Vector2i(2, 4))
	we.add_plant("watermelon", Vector2i(3, 4))
	var star := we.add_plant("starfruit", Vector2i(4, 4))
	we.advance(0.05)
	check(z_near.life < z_near.max_life, "vanguard_chomp eating wallnut triggers explosive_wallnut blast")
	check(star.shield > 0.0, "vanguard_chomp eating watermelon triggers fruit_platter shield on adjacent fruit")

	var materials = load("res://scripts/ui/materials.gd")
	var tex: Texture2D = materials.emblem("passive", "vanguard_chomp")
	check(tex != null and tex.get_size() == Vector2(256, 256), "vanguard_chomp badge texture is 256x256")

func _test_twin_sunflower_barrage_x2() -> void:
	# Base barrage interval = PLANT_ATTACK_INTERVAL / 3.0
	# With twin_sunflower: interval = PLANT_ATTACK_INTERVAL / 6.0 (independent x2!)
	# With twin_sunflower + last_stand (gold = +1.0): interval = PLANT_ATTACK_INTERVAL / (3.0 * 2.0 * 2.0) = PLANT_ATTACK_INTERVAL / 12.0
	var base_interval := float(catalog.tuning.PLANT_ATTACK_INTERVAL)
	var w := _battle({"sunflower_seed_barrage": "gold", "twin_sunflower": "gold"})
	var sf := w.add_plant("sunflower", Vector2i(2, 2))
	var z := w.add_zombie(2, "normal", false)
	z.x = w.lawn.cell_rect(Vector2i(7, 2)).get_center().x
	z.speed = 0.0
	MintPlantActions.update(sf, w, 0.0)
	check(w.projectiles.size() == 1, "twin barrage initial shot")
	var expected_interval := base_interval / 6.0
	w.now = expected_interval - 1.0
	MintPlantActions.update(sf, w, 0.0)
	check(w.projectiles.size() == 1, "twin barrage does not fire before 1/6 base interval")
	w.now = expected_interval
	MintPlantActions.update(sf, w, 0.0)
	check(w.projectiles.size() == 2, "twin barrage fires at exact 1/6 base interval (x2 speed)")

	# Independent multiplier check with last_stand
	var w2 := _battle({"sunflower_seed_barrage": "gold", "twin_sunflower": "gold", "last_stand": "gold"})
	w2.waves.started_waves = [1]
	var sf2 := w2.add_plant("sunflower", Vector2i(2, 2))
	var z2 := w2.add_zombie(2, "normal", false)
	z2.x = w2.lawn.cell_rect(Vector2i(7, 2)).get_center().x
	z2.speed = 0.0
	MintPlantActions.update(sf2, w2, 0.0)
	var ls_bonus := float(w2.run.passive_value("last_stand"))
	var ind_interval := base_interval / (3.0 * 2.0 * (1.0 + ls_bonus))
	w2.now = ind_interval - 1.0
	MintPlantActions.update(sf2, w2, 0.0)
	check(w2.projectiles.size() == 1, "twin + last_stand does not fire prematurely")
	w2.now = ind_interval
	MintPlantActions.update(sf2, w2, 0.0)
	check(w2.projectiles.size() == 2, "twin_sunflower is a true x2 independent multiplier on top of last_stand")

func _test_vault_party_elite() -> void:
	check(EliteRules.is_allowed(5, EliteRules.VAULT_PARTY) and EliteRules.is_allowed(15, EliteRules.VAULT_PARTY) and EliteRules.is_allowed(25, EliteRules.VAULT_PARTY), "vault_party allowed on levels 5, 15, 25")
	check(not EliteRules.is_allowed(10, EliteRules.VAULT_PARTY), "vault_party not allowed on non-elite level")
	check(EliteLevels.title(EliteRules.VAULT_PARTY) == "跳跳乐", "vault_party Chinese title")

	# Check spawn conversion, 1x base normal HP, +50% spawn rate, and 1/2/3 jumps across levels 5/15/25
	for level: int in [5, 15, 25]:
		var expected_jumps := 1 if level == 5 else (2 if level == 15 else 3)
		var w_norm := _battle({}, level, "")
		var w_vp := _battle({}, level, EliteRules.VAULT_PARTY)
		var ref_normal := w_norm.add_zombie(2, "normal", false)
		var spawned := w_vp.add_zombie(2, "buckethead", false)
		check(spawned.id == "pole_vault", "Lv%d vault_party converts buckethead to pole_vault" % level)
		check(is_equal_approx(spawned.max_life, ref_normal.max_life), "Lv%d vault_party HP equals 1x base normal HP (%s==%s)" % [level, spawned.max_life, ref_normal.max_life])
		check(spawned.jumps_left == expected_jumps, "Lv%d vault_party grants %d jumps (got %d)" % [level, expected_jumps, spawned.jumps_left])
		var ws_norm := w_norm.waves.wave_settings(1)
		var ws_vp := w_vp.waves.wave_settings(1)
		check(ws_vp.burst_count == roundi(ws_norm.burst_count * 1.5), "Lv%d vault_party wave burst count +50%%" % level)
		check(ws_vp.spawn_interval < ws_norm.spawn_interval, "Lv%d vault_party wave spawn interval faster" % level)

	# Simulate Level 25 pole vaulter jumping 3 plants in a row, then stopping on plant 4!
	var w25 := _battle({}, 25, EliteRules.VAULT_PARTY)
	w25.add_plant("sunflower", Vector2i(6, 2))
	w25.add_plant("sunflower", Vector2i(5, 2))
	w25.add_plant("sunflower", Vector2i(4, 2))
	var blocker := w25.add_plant("wallnut", Vector2i(2, 2))
	var v := w25.add_zombie(2, "normal", false)
	v.x = w25.lawn.cell_rect(Vector2i(7, 2)).get_center().x
	var jumps_counted := [0]
	w25.pole_vault_jumped.connect(func(_z, _b): jumps_counted[0] += 1)
	for _step in 600:
		w25.advance(1.0 / 30.0)
		if v.upgraded and v.blocked == blocker:
			break
	check(jumps_counted[0] == 3 and v.jumps_left == 0 and v.upgraded, "Lv25 vault_party vaulter jumps 3 times then loses pole (jumps=%d, left=%d, upgraded=%s)" % [jumps_counted[0], v.jumps_left, v.upgraded])

	# Checkpoint roundtrip preserves jumps_left
	var w15 := _battle({}, 15, EliteRules.VAULT_PARTY)
	var z15 := w15.add_zombie(1, "normal", false)
	z15.jumps_left = 2
	var packed := MintCheckpoint.pack(w15)
	var restored: MintBattle = MintCheckpoint.restore(catalog, packed).battle
	check(restored.elite_id == EliteRules.VAULT_PARTY and restored.zombies[0].jumps_left == 2, "checkpoint preserves vault_party elite_id and jumps_left")

	# Signboard art exists
	var sign_tex: Texture2D = load("res://assets/ui/elite_notice_vault_party.png")
	check(sign_tex != null and sign_tex.get_width() >= 320, "elite_notice_vault_party.png loads cleanly")
