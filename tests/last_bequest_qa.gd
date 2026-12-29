extends SceneTree

const ID := "last_bequest"
const Elite := preload("res://scripts/battle/elite_rules.gd")
const CELL := Vector2i(3, 2)
var failures := 0
var catalog := MintCatalog.from_baseline()

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, label: String) -> void:
	if ok: return
	failures += 1
	printerr("FAIL: ", label)

func battle(passives: Dictionary, chaos: bool = false, seed: int = 74) -> MintBattle:
	var run := MintRun.new(catalog, seed)
	run.level = 5 if chaos else 2
	run.plant_loadout = ["sunflower","wallnut"]
	run.passives = passives.duplicate()
	var w := MintBattle.new(run, Elite.CHAOS if chaos else "")
	w.sun = 1000
	w.next_sky = 100000.0
	w.now = 5000.0
	w.waves.finished = true
	return w

func dropped(w: MintBattle) -> int:
	var total := 0
	for drop: MintSun in w.suns:
		total += drop.value
	return total

func dig(w: MintBattle) -> bool:
	return w.shovel(w.lawn.cell_rect(CELL).get_center())

func restored(w: MintBattle) -> MintBattle:
	var payload: Dictionary = JSON.parse_string(JSON.stringify(MintCheckpoint.pack(w)))
	return MintCheckpoint.restore(catalog, payload).battle

func _run() -> void:
	var r := MintRun.new(catalog, 74)
	r.plant_loadout = ["wallnut"]
	check(not r.can_offer_passive(ID, "purple"), "not offered if sunflower absent")
	r.plant_loadout.append("sunflower")
	check(not r.can_offer_passive(ID, "white") and not r.can_offer_passive(ID, "blue") and not r.can_offer_passive(ID,"gold"), "purple exclusive")
	check(r.can_offer_passive(ID, "purple") and r.acquire_passive(ID, "purple") and int(r.passive_value(ID)) == 25, "purple is immediately eligible with sunflower")
	var w := battle({ID:"purple", "sun_inflation":"gold", "fast_sunflower_card":"gold"})
	check(w.plant_seed("sunflower", CELL) and w.plants[CELL].paid_sun == 50 and w.remaining_cooldown("sunflower") == 3000.0, "plant paid 50 and normal 3s cooldown")
	check(dig(w) and dropped(w) == 25 and w.suns.size() == 1 and w.suns[0].state == "waiting", "normal shovel drops fixed 25, not 50")
	check(not dig(w) and dropped(w) == 25, "already removed cannot retrigger")
	var w2 := battle({ID:"purple","stingy_shovel":"purple","sun_inflation":"gold"})
	check(w2.plant_seed("sunflower", CELL), "plant for refund stacking")
	w2 = restored(w2)
	check(w2.plants[CELL].paid_sun == 50 and dig(w2) and dropped(w2) == 50, "restored plant capped combined refund at payment")
	w2 = restored(w2)
	check(dropped(w2) == 50 and not w2.plants.has(CELL) and not dig(w2), "pending drops and one-shot removal persist")
	var old := battle({"stingy_shovel":"purple","sun_inflation":"gold"})
	old.add_plant("wallnut", CELL)
	check(dig(old) and dropped(old) == 40, "existing refund basis retained without inflation")
	var legacy := battle({ID:"purple","stingy_shovel":"gold"})
	legacy.add_plant("sunflower", CELL)
	legacy = restored(legacy)
	check(legacy.plants[CELL].paid_sun == -1 and dig(legacy) and dropped(legacy) == 0, "free or legacy plant with unknown payment cannot generate shovel income")
	var chaos := battle({ID:"purple","stingy_shovel":"gold","sun_inflation":"gold"},true)
	chaos.elite_costs.sunflower = 0
	check(chaos.plant_seed("sunflower", CELL) and chaos.plants[CELL].paid_sun == 0, "Chaos free planting remembers exact spend")
	chaos.elite_costs.sunflower = 75
	check(dig(chaos) and dropped(chaos) == 0, "changing Chaos price cannot profit from free planting")
	var coin := battle({ID:"purple", "stingy_shovel":"gold", "pay_to_plant":"gold", "sun_inflation":"gold"})
	coin.sun = 12
	coin.run.coins = 100
	check(coin.plant_seed("sunflower", CELL) and coin.plants[CELL].paid_sun == 12 and coin.run.coins < 100, "coins are not plant sun payment")
	check(dig(coin) and dropped(coin) == 12, "partial real sun paid, not coins or listed cost, caps drop")
	var pinch := battle({ID:"purple", "penny_pincher":"gold", "stingy_shovel":"gold"})
	pinch.sun = 50
	for seed in range(1,100):
		pinch.run.rng.seed = seed
		var state := pinch.run.rng.state
		if pinch.run.rng.randf() < 0.75:
			pinch.run.rng.state = state
			break
	check(pinch.plant_seed("sunflower", CELL) and pinch.plants[CELL].paid_sun == 0 and pinch.sun == 50, "refunded seed payment is zero")
	check(dig(pinch) and dropped(pinch) == 0, "penny pincher cannot stack a profit")
	for id: String in ["normal","gargantuar","exploder"]:
		check_enemy(id)
	if failures == 0:
		print("PASS: purple sunflower gate, real bite/hammer/explosion, fixed drops, paid caps and checkpoint with no duplicate")
	quit(1 if failures > 0 else 0)

func check_enemy(id: String) -> void:
	var w := battle({ID:"purple", "sun_inflation":"gold"})
	var p := w.add_plant("sunflower", CELL)
	p.ready_at = 100000.0
	# Own a free plant to demonstrate that enemy casualties ignore the shovel cap.
	var z := w.add_zombie(CELL.y, id, false)
	z.x = p.bounds.get_center().x - z.width * 0.5
	z.speed = 0.0
	match id:
		"normal":
			p.health = 1.0
			z.last_bite = w.now - z.bite_interval
		"gargantuar":
			z.blocked = p
			z.action_at = w.now - float(w.t.GARGANTUAR_HAMMER_TIME)
	w.advance(1.0 / 60.0)
	check(not w.plants.has(CELL) and dropped(w) == 25 and w.suns.size() == 1, id + " removes sunflower and leaves one fixed drop")
	w.advance(1.0 / 60.0)
	check(dropped(w) == 25, id + " death cleared once")
