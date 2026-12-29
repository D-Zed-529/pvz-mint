extends SceneTree
## QA suite for v0.3.72: 8 new passives (local_quake, heavy_squash, endless_terror,
## sacrifice_spirit, gold_might, shield_bash, latte_coffee, fruit_platter),
## Pumpkin compatibility on new plants, and checkpoint persistence.

var catalog: MintCatalog
var failures := 0

func _initialize() -> void:
	catalog = MintCatalog.from_baseline()
	_test_catalog_and_loadout_gating()
	_test_local_quake_and_butter_overlap()
	_test_heavy_squash()
	_test_endless_terror()
	_test_sacrifice_spirit()
	_test_gold_might_and_shield_bash_and_pumpkin()
	_test_latte_coffee()
	_test_fruit_platter()
	_test_checkpoint_roundtrip()
	if failures == 0:
		print("PASS v0372_passives_qa (all 8 new passives + pumpkin + checkpoint verified)")
	quit(1 if failures > 0 else 0)

func ck(ok: bool, msg: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", msg)

func _make_run(seed := 7200) -> MintRun:
	var r := MintRun.new(catalog, seed)
	r.plant_loadout = ["peashooter", "sunflower", "wallnut", "squash", "cherry_bomb",
		"potato_mine", "chomper", "jalapeno", "starfruit", "coffee_shroom"]
	r.initial_loadout = r.plant_loadout.duplicate()
	return r

func _test_catalog_and_loadout_gating() -> void:
	ck(catalog.passives.size() == 138, "catalog expanded to 138 passives (got %d)" % catalog.passives.size())
	for id in ["local_quake", "heavy_squash", "endless_terror", "sacrifice_spirit",
			"gold_might", "shield_bash", "latte_coffee", "fruit_platter"]:
		ck(catalog.passives.has(id), "passive registered: " + id)
		ck(ResourceLoader.exists("res://assets/ui/passive_badges/%s.png" % id), "badge exists: " + id)
	# Verify no collision with existing pay_to_plant ("以财服人")
	ck(catalog.passives["pay_to_plant"].name == "以财服人", "existing pay_to_plant preserved")
	ck(catalog.passives["gold_might"].name == "财大气粗", "new gold damage passive named 财大气粗")
	# Loadout gating: latte_coffee requires BOTH sunflower AND coffee_shroom
	var r := _make_run(7201)
	ck(r.can_offer_passive("latte_coffee", "white"), "latte_coffee offered when both sunflower & coffee_shroom in loadout")
	r.plant_loadout.erase("coffee_shroom")
	ck(not r.can_offer_passive("latte_coffee", "white"), "latte_coffee blocked without coffee_shroom")
	# fruit_platter uses requires_any_plant: starfruit alone OR watermelon alone works!
	var rf := MintRun.new(catalog, 7202)
	rf.plant_loadout = ["peashooter", "sunflower", "wallnut", "squash", "cherry_bomb",
		"potato_mine", "chomper", "jalapeno", "corn_thrower", "coffee_shroom"]
	ck(not rf.can_offer_passive("fruit_platter", "white"), "fruit_platter blocked with zero fruit plants")
	rf.plant_loadout[9] = "starfruit"
	ck(rf.can_offer_passive("fruit_platter", "white"), "fruit_platter offered with starfruit alone")
	rf.plant_loadout[9] = "watermelon"
	ck(rf.can_offer_passive("fruit_platter", "white"), "fruit_platter offered with watermelon alone")

func _test_local_quake_and_butter_overlap() -> void:
	var r := _make_run(7210)
	r.passives["local_quake"] = "purple" # 3s stun
	var b := MintBattle.new(r)
	var sq := b.add_plant("squash", Vector2i(4, 2))
	var target := b.add_zombie(2, "buckethead", false)
	target.x = b.lawn.cell_rect(Vector2i(4, 2)).position.x + 12.0
	var z_adj := b.add_zombie(1, "buckethead", false)
	z_adj.x = b.lawn.cell_rect(Vector2i(5, 1)).position.x + 8.0
	var z_butter := b.add_zombie(3, "buckethead", false)
	z_butter.x = b.lawn.cell_rect(Vector2i(3, 3)).position.x + 8.0
	var z_far := b.add_zombie(0, "conehead", false)
	z_far.x = b.lawn.cell_rect(Vector2i(8, 0)).position.x
	var z_boss := b.add_boss("gargantuar", 2, false)
	z_boss.x = b.lawn.cell_rect(Vector2i(5, 2)).position.x
	# Advance until right before squash lands, then butter z_butter for 3.0s
	for _t in 8: b.advance(0.05) # 400ms
	z_butter.butter_until = b.now + 3000.0
	z_butter.freeze_until = maxf(z_butter.freeze_until, z_butter.butter_until)
	var butter_deadline := z_butter.butter_until
	for _t in 10: b.advance(0.05) # squash lands at ~600ms
	ck(z_adj.stun_until > b.now and z_adj.freeze_until >= z_adj.stun_until,
		"local_quake stuns non-Boss zombie in 3x3 area")
	ck(z_far.stun_until <= 0.0, "local_quake does NOT stun zombie outside 3x3")
	ck(z_boss.stun_until <= 0.0, "local_quake does NOT stun Boss")
	# Overlap check: butter (3s) + stun (3s) -> max(~3s), NEVER 6s!
	ck(z_butter.stun_until > b.now and z_butter.butter_until > b.now, "z_butter has both butter and stun simultaneously")
	ck(z_butter.freeze_until <= maxf(butter_deadline, z_butter.stun_until) + 1.0 and (z_butter.freeze_until - b.now) <= 3100.0,
		"butter + stun takes max duration (~3s), NOT stacked 6s (rem=%.0fms)" % (z_butter.freeze_until - b.now))
	# Verify stunned zombie actually stays immobilized!
	var x_frozen := z_adj.x
	for _t in 20: b.advance(0.05) # +1.0s while stunned
	ck(is_equal_approx(z_adj.x, x_frozen), "stunned zombie stays immobile during stun window")
	for _t in 60: b.advance(0.05) # +3.0s past stun end
	ck(z_adj.x < x_frozen - 5.0, "zombie resumes walking after stun expires")

func _test_heavy_squash() -> void:
	var r := _make_run(7220)
	r.passives["heavy_squash"] = "gold" # +500% -> 6x damage = 7200
	var b := MintBattle.new(r)
	var _sq := b.add_plant("squash", Vector2i(4, 2))
	var giant := b.add_zombie(2, "football", false)
	giant.life = 20000.0; giant.max_life = 20000.0
	giant.x = b.lawn.cell_rect(Vector2i(4, 2)).position.x + 12.0
	for _t in 20: b.advance(0.05)
	var dealt := 20000.0 - giant.life
	ck(is_equal_approx(dealt, 7200.0), "gold heavy_squash deals 1200 * 6 = 7200 (got %.1f)" % dealt)

func _test_endless_terror() -> void:
	var r := _make_run(7230)
	r.passives["endless_terror"] = "gold" # +12% per debuff
	var b := MintBattle.new(r)
	var z := b.add_zombie(2, "football", false)
	z.life = 10000.0; z.max_life = 10000.0
	# 0 debuffs -> 100
	var hp0 := z.life
	b.hit(z, 100.0, "pea")
	ck(is_equal_approx(hp0 - z.life, 100.0), "0 debuffs -> 1.00x damage")
	# 4 debuffs (burn + cold/slow + butter + stun) -> +48% -> 148
	z.burn_until = b.now + 5000.0
	z.slow_until = b.now + 5000.0
	z.cold_freeze_until = b.now + 5000.0 # cold + slow count as 1 ice debuff, NOT 2!
	z.butter_until = b.now + 5000.0
	z.stun_until = b.now + 5000.0
	ck(z.debuff_count(b.now) == 4, "burn + (cold+slow) + butter + stun == 4 debuffs (got %d)" % z.debuff_count(b.now))
	var hp1 := z.life
	b.hit(z, 100.0, "pea")
	ck(is_equal_approx(hp1 - z.life, 148.0), "4 debuffs with gold endless_terror -> 148 dmg (got %.1f)" % (hp1 - z.life))
	# Add corrosion (5th debuff, bonus=0 so we isolate endless_terror 5*12%=+60%)
	z.corrosion_until = b.now + 5000.0
	z.corrosion_bonus = 0.0
	ck(z.debuff_count(b.now) == 5, "5 distinct debuffs counted")
	var hp2 := z.life
	b.hit(z, 100.0, "pea")
	ck(is_equal_approx(hp2 - z.life, 160.0), "5 debuffs with gold endless_terror -> 160 dmg (got %.1f)" % (hp2 - z.life))

func _test_sacrifice_spirit() -> void:
	var r := _make_run(7240)
	r.passives["sacrifice_spirit"] = "gold" # +20 per hit, cap 600
	var b := MintBattle.new(r)
	var nut := b.add_plant("wallnut", Vector2i(4, 2))
	var rear1 := b.add_plant("peashooter", Vector2i(2, 2))
	var rear2 := b.add_plant("coffee_shroom", Vector2i(3, 2))
	var front := b.add_plant("peashooter", Vector2i(5, 2))
	var other_row := b.add_plant("peashooter", Vector2i(2, 1))
	# Non-lethal hit -> grants +20 shield to rear same-row plants ONLY
	nut.damage(100.0, b.now, r)
	ck(is_equal_approx(rear1.shield, 20.0) and is_equal_approx(rear2.shield, 20.0),
		"sacrifice_spirit grants +20 shield to same-row plants behind wallnut")
	ck(is_equal_approx(front.shield, 0.0) and is_equal_approx(other_row.shield, 0.0),
		"sacrifice_spirit ignores plants in front or on other rows")
	# Cap check: 40 non-lethal hits must cap at 30 * 20 = 600!
	nut.max_health = 50000.0; nut.health = 50000.0
	for _i in 40: nut.damage(100.0, b.now, r)
	ck(is_equal_approx(rear1.shield, 600.0), "sacrifice_spirit caps cleanly at 30 hits (600 shield, got %.1f)" % rear1.shield)
	# Lethal hit must NOT trigger sacrifice_spirit!
	var rear3 := b.add_plant("sunflower", Vector2i(1, 2))
	nut.health = 50.0
	nut.damage(100.0, b.now, r)
	ck(nut.health <= 0.0 and is_equal_approx(rear3.shield, 0.0),
		"lethal wallnut hit does NOT trigger sacrifice_spirit")

func _test_gold_might_and_shield_bash_and_pumpkin() -> void:
	# Verify Pumpkin installs cleanly on ALL new plants (coffee_shroom, starfruit, watermelon, corn_thrower)
	var rp := _make_run(7250)
	rp.add_item("pumpkin", "gold", 4) # +1200 each
	var bp := MintBattle.new(rp)
	for pair in [["coffee_shroom", Vector2i(1, 1)], ["starfruit", Vector2i(2, 1)], ["watermelon", Vector2i(3, 1)], ["corn_thrower", Vector2i(4, 1)]]:
		var pl := bp.add_plant(String(pair[0]), pair[1])
		bp.active_item_until = 0.0
		var ok := MintItems.activate_in_battle(bp, "pumpkin|gold", pl.bounds.get_center())
		ck(ok and pl.has_pumpkin_shell and is_equal_approx(pl.shield, 1200.0),
			"pumpkin installs cleanly on " + String(pair[0]))

	# gold_might (+4% per 100 coins) + shield_bash (+4% per 50 shield)
	var rg := _make_run(7251)
	rg.coins = 1050 # 10 * 100 -> +40%
	rg.passives["gold_might"] = "gold"
	rg.passives["shield_bash"] = "gold"
	rg.add_item("pumpkin", "blue", 1) # 600 shield -> 12 * 50 -> +48%
	var bg := MintBattle.new(rg)
	var pea := bg.add_plant("peashooter", Vector2i(1, 2))
	# Without shield: 20 * (1 + 0.40) = 28.0
	ck(is_equal_approx(pea.direct_damage(20.0), 28.0), "gold_might 1050 coins -> +40%% (expected 28, got %.2f)" % pea.direct_damage(20.0))
	# Add blue pumpkin (600 shield -> +48%): 20 * (1 + 0.40 + 0.48) = 37.6
	MintItems.activate_in_battle(bg, "pumpkin|blue", pea.bounds.get_center())
	ck(is_equal_approx(pea.direct_damage(20.0), 37.6), "gold_might + shield_bash with 600 pumpkin shield -> 37.6 (got %.2f)" % pea.direct_damage(20.0))
	# Coffee Shroom with shroom_shield also benefits from shield_bash!
	rg.passives["shroom_shield"] = "gold" # 800 shield -> 16 * 50 -> +64%
	var sh := bg.add_plant("coffee_shroom", Vector2i(2, 2))
	bg.evolve_shroom(sh)
	# 1 + 0.40 (gold) + 0.64 (shield) = 2.04 -> 24 * 2.04 = 48.96
	ck(is_equal_approx(sh.direct_damage(24.0), 48.96), "coffee_shroom shroom_shield triggers shield_bash (got %.2f)" % sh.direct_damage(24.0))

func _test_latte_coffee() -> void:
	var r := _make_run(7260)
	r.passives["latte_coffee"] = "gold" # 12 HP/s
	var b := MintBattle.new(r)
	var _sf := b.add_plant("sunflower", Vector2i(2, 2))
	var sh_near := b.add_plant("coffee_shroom", Vector2i(3, 1)) # within 3x3
	var sh_far := b.add_plant("coffee_shroom", Vector2i(5, 2)) # outside 3x3
	sh_near.health = 100.0
	sh_far.health = 100.0
	for _t in 100: b.advance(0.05) # 5.0s -> +60 HP
	ck(is_equal_approx(sh_near.health, 160.0), "latte_coffee heals 3x3 coffee_shroom +60 HP in 5s (got %.1f)" % sh_near.health)
	ck(is_equal_approx(sh_far.health, 100.0), "latte_coffee does NOT heal coffee_shroom outside 3x3")

func _test_fruit_platter() -> void:
	var r := _make_run(7270)
	r.passives["fruit_platter"] = "purple" # +300 shield
	var b := MintBattle.new(r)
	var fallen := b.add_plant("starfruit", Vector2i(3, 2))
	var near_melon := b.add_plant("watermelon", Vector2i(4, 1))
	var near_star := b.add_plant("starfruit", Vector2i(2, 3))
	var near_pea := b.add_plant("peashooter", Vector2i(3, 1)) # not fruit
	var far_star := b.add_plant("starfruit", Vector2i(6, 2)) # outside 3x3
	# Shovel digging a fruit plant must NOT trigger fruit_platter!
	var dug_fruit := b.add_plant("starfruit", Vector2i(3, 3))
	ck(b.shovel(dug_fruit.bounds.get_center()), "shovel digs fruit cleanly")
	ck(is_equal_approx(near_star.shield, 0.0), "shoveling fruit does NOT trigger fruit_platter")
	# Enemy killing fallen fruit triggers +300 shield to nearby 3x3 living fruits ONLY!
	fallen.destroy_by_enemy(b.now)
	b.advance(0.05)
	ck(is_equal_approx(near_melon.shield, 300.0) and is_equal_approx(near_star.shield, 300.0),
		"fruit_platter grants +300 shield to nearby 3x3 starfruit and watermelon on enemy kill")
	ck(is_equal_approx(near_pea.shield, 0.0) and is_equal_approx(far_star.shield, 0.0),
		"fruit_platter ignores non-fruit plants and out-of-range fruits")

func _test_checkpoint_roundtrip() -> void:
	var r := _make_run(7280)
	r.passives["local_quake"] = "gold"
	r.passives["sacrifice_spirit"] = "purple"
	var b := MintBattle.new(r)
	var z := b.add_zombie(2, "conehead", false)
	z.stun_until = b.now + 4000.0
	z.freeze_until = z.stun_until
	var p := b.add_plant("peashooter", Vector2i(2, 2))
	p.shield = 150.0; p.shield_max = 150.0; p.sacrifice_shield_gained = 150.0
	var packed := MintCheckpoint.pack(b)
	var restored: MintBattle = MintCheckpoint.restore(catalog, packed).battle
	var rz: MintZombie = restored.zombies[0]
	var rp: MintPlant = restored.plants[Vector2i(2, 2)]
	ck(is_equal_approx(rz.stun_until, z.stun_until) and is_equal_approx(rp.sacrifice_shield_gained, 150.0),
		"checkpoint round-trip preserves stun_until and sacrifice_shield_gained")
