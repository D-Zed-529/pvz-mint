extends SceneTree

var failures := 0
var data := MintCatalog.from_baseline()

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: ", label)

func battle(passives: Dictionary) -> MintBattle:
	var run := MintRun.new(data, 57)
	run.passives = passives
	return MintBattle.new(run)

func target(w: MintBattle, cell := Vector2i(6, 2)) -> MintZombie:
	var z := w.add_zombie(cell.y, "normal", false)
	z.x = w.lawn.cell_rect(cell).get_center().x - z.width * 0.5
	z.speed = 0.0
	z.life = 500.0
	z.max_life = 500.0
	return z

func add_synergy_plants(w: MintBattle) -> void:
	for i in 4:
		w.add_plant(["sunflower","wallnut","squash","potato_mine"][i], Vector2i(i, 0))
	w._plant_synergy()

func fires_at(w: MintBattle, p: MintPlant, interval: float, label: String) -> bool:
	p.last_shot = 1000.0
	w.now = 1000.0 + interval - 0.1
	MintPlantActions.update(p, w, 0.0)
	check(w.projectiles.is_empty(), label + " not early")
	w.now = 1000.0 + interval + 0.1
	MintPlantActions.update(p, w, 0.0)
	check(not w.projectiles.is_empty(), label + " ready")
	return not w.projectiles.is_empty()

func check_last_stand() -> void:
	var eligibility := MintRun.new(data, 57)
	eligibility.plant_loadout = ["sunflower","wallnut"]
	check(not eligibility.can_offer_passive("last_stand", "white"), "last stand requires projectile plant")
	for plant_id: String in ["peashooter", "corn_thrower", "watermelon", "starfruit"]:
		eligibility.plant_loadout = [plant_id]
		for tier: String in ["white","blue","purple","gold"]:
			check(eligibility.can_offer_passive("last_stand", tier), "last stand offers " + plant_id + " " + tier)
		for boss: String in ["", "gargantuar"]:
			for final: bool in [false, true]:
				var w := battle({"last_stand":"gold","bloodlust":"gold"})
				w.waves.boss_kind = boss
				if boss != "": w.waves.started_waves.append(1)
				if final: w.waves.started_waves.append(1 if boss == "" else 2)
				var p := w.add_plant(plant_id, Vector2i(0,2))
				p.add_projectile_kill_speed(0.4)
				target(w)
				w.sun = 1500
				w.run.plant_loadout = [plant_id, "sunflower"]
				var label := "last stand %s %s final=%s" % [plant_id, "boss" if boss != "" else "normal", final]
				check(w.can_plant("sunflower", Vector2i(1,1)) != final, label + " planting lock")
				var interval := float(w.t.PLANT_ATTACK_INTERVAL)
				match plant_id:
					"corn_thrower": interval = float(w.t.CORN_THROWER_ATTACK_INTERVAL)
					"starfruit": interval = float(w.t.STARFRUIT_ATTACK_INTERVAL)
					"watermelon": interval *= 2.0
				fires_at(w, p, interval / (1.4 + (2.0 if final else 0.0)), label + " stacks additively")

func _run() -> void:
	check_last_stand()
	var pea_w := battle({"sharpshooter":"gold","pea_pod":"gold","princess_knight":"blue","last_stand":"white","five_flora":"white","charge_shot":"gold","bloodlust":"gold"})
	var pea := pea_w.add_plant("peashooter",Vector2i(2,2))
	pea_w.add_plant("peashooter",Vector2i(4,1))
	pea_w.add_plant("sunflower",Vector2i(1,2))
	add_synergy_plants(pea_w)
	target(pea_w)
	pea_w.waves.started_waves.append(1)
	for i in 10: pea.add_projectile_kill_speed(0.04)
	pea.fertilizer_until = 10000.0
	pea.charged = true
	var pea_rate := 1.0 + 0.8 + 2.0 * 0.04 + 0.2 + 0.5 + 0.4 + 1.0
	if fires_at(pea_w, pea, float(pea_w.t.PLANT_ATTACK_INTERVAL)/pea_rate, "pea adds conditional/global/kinship/fertilizer/kill bonuses"):
		check(is_equal_approx(pea_w.projectiles[0].amount,20.0*1.25*4.0), "pea flat base then independent five_flora and charge multipliers")
	# The princess knight bonus only applies to the immediate cell behind this pea.
	pea_w.projectiles.clear()
	pea_w.plants.erase(Vector2i(1,2))
	pea_w.add_plant("sunflower",Vector2i(1,1))
	fires_at(pea_w, pea, float(pea_w.t.PLANT_ATTACK_INTERVAL)/(pea_rate - 0.2), "pea unrelated sunflower does not grant princess knight")
	var corn_w := battle({"corn_harvest":"gold","plump_corn":"gold","popcorn_corn":"gold","five_flora":"white","bloodlust":"gold"})
	var corn := corn_w.add_plant("corn_thrower",Vector2i(0,2))
	for i in 10: corn.add_projectile_kill_speed(0.04)
	add_synergy_plants(corn_w)
	target(corn_w)
	if fires_at(corn_w, corn, float(corn_w.t.CORN_THROWER_ATTACK_INTERVAL)/2.2, "corn +80% and +40% = 2.2x"):
		check(is_equal_approx(corn_w.projectiles[0].amount,(10.0+12.0)*1.25*2.0), "corn flat points enter base before percentage and popcorn")
	var star_w := battle({"star_flow":"gold","star_light_boost":"gold","five_flora":"white","bloodlust":"gold"})
	var star := star_w.add_plant("starfruit",Vector2i(0,2))
	star.add_projectile_kill_speed(0.4)
	add_synergy_plants(star_w)
	target(star_w)
	if fires_at(star_w, star, float(star_w.t.STARFRUIT_ATTACK_INTERVAL)/2.2, "star +80% and +40% = 2.2x"):
		check(is_equal_approx(star_w.projectiles[0].amount,(float(star_w.t.STARFRUIT_DAMAGE)+40.0)*1.25), "star flat points precede five_flora")
	var melon_offer := MintRun.new(data, 57)
	melon_offer.plant_loadout.erase("watermelon")
	check(not melon_offer.can_offer_passive("watermelon_attack_speed","white"), "melon speed requires melon loadout")
	melon_offer.plant_loadout.append("watermelon")
	for i in 4:
		var rarity: String = ["white","blue","purple","gold"][i]
		var bonus: float = [0.1,0.2,0.4,0.8][i]
		melon_offer.passives.clear()
		check(melon_offer.can_offer_passive("watermelon_attack_speed", rarity) and melon_offer.acquire_passive("watermelon_attack_speed", rarity), "melon speed available and acquirable " + rarity)
		check(is_equal_approx(float(melon_offer.passive_value("watermelon_attack_speed")),bonus), "melon speed bonus " + rarity)
		var melon_rate_battle := MintBattle.new(melon_offer)
		var melon_rate_plant := melon_rate_battle.add_plant("watermelon",Vector2i(0,2))
		target(melon_rate_battle)
		check(is_equal_approx(melon_rate_battle.card_cooldown("watermelon"),float(data.plants.watermelon.cooldown)), "melon planting cooldown unchanged " + rarity)
		fires_at(melon_rate_battle,melon_rate_plant,2200.0/(1.0+bonus), "melon attack speed " + rarity)
	var melon_stack := battle({"watermelon_attack_speed":"gold","bloodlust":"gold"})
	var melon_stack_plant := melon_stack.add_plant("watermelon",Vector2i(0,2))
	melon_stack_plant.add_projectile_kill_speed(0.4)
	target(melon_stack)
	if fires_at(melon_stack,melon_stack_plant,2200.0/2.2, "melon attack speed +80% and +40% = 2.2x"):
		check(is_equal_approx(melon_stack.projectiles[0].amount,80.0), "melon attack speed does not affect damage")
	var melon_w := battle({"qilin_watermelon":"gold","splash_watermelon":"gold","five_flora":"white"})
	var melon := melon_w.add_plant("watermelon",Vector2i(0,2))
	melon.add_projectile_kill_speed(0.4)
	add_synergy_plants(melon_w)
	var center := target(melon_w)
	var side := target(melon_w, Vector2i(6,3))
	if fires_at(melon_w, melon, 2200.0/1.4, "melon attack base and bloodlust"):
		var shot := melon_w.projectiles[0]
		check(is_equal_approx(shot.amount,180.0), "melon 80 x 1.8 x 1.25")
		melon_w._watermelon_impact(shot,[center,side])
		check(is_equal_approx(center.life,320.0) and is_equal_approx(side.life,464.0), "splash remains separate, no double damage")
	var cd_w := battle({"mini_cherry":"gold","fast_cherry_card":"gold","orderly_garden":"gold","fast_watermelon_card":"gold"})
	for row in cd_w.lawn.shape.y:
		cd_w.add_plant("cherry_bomb",Vector2i(0,row))
	var cherry_base: float = cd_w.run.catalog.plants.cherry_bomb.cooldown
	var quick := float(cd_w.run.passive_value("fast_cherry_card")) * 1000.0
	check(quick > 0.0 and cd_w.card_cooldown("cherry_bomb") == cherry_base*0.5-quick-1000.0,"cherry subtracts full flat and base-relative amounts independently")
	cd_w.run.plant_loadout = ["cherry_bomb","watermelon"]
	cd_w.sun = 1500
	check(cd_w.plant_seed("cherry_bomb", Vector2i(2,2)) and cd_w.remaining_cooldown("cherry_bomb") == cherry_base*0.5-quick-1000.0,"actual seed card uses additive cooldown")
	for row in cd_w.lawn.shape.y:
		cd_w.add_plant("watermelon",Vector2i(1,row))
	check(cd_w.card_cooldown("watermelon") == 4000.0, "7s - 2s - 1s = 4s")
	if failures == 0:
		print("PASS: actual projectile timings and damage, independent damage factors, additive seed cooldown on planting")
	quit(1 if failures else 0)

