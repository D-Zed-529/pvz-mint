extends SceneTree

const STEP := 1.0 / 60.0
const GLASS := "time_hourglass|gold"
var catalog := MintCatalog.from_baseline()
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", label)

func _run() -> void:
	_rewards()
	_shop()
	_contact()
	_vault()
	_cherry()
	if failures == 0: print("PASS: manual rewards, reservations, resale, retreat, vault and delayed cherry interactions")
	quit(int(failures > 0))

func _resume(w: MintBattle) -> MintBattle:
	var data := JSON.stringify(MintCheckpoint.pack(w), "", false, true)
	return MintCheckpoint.restore(catalog, MintCatalog.normalize_json_numbers(JSON.parse_string(data))).battle

func _rewards() -> void:
	for order in [[5, 1], [1, 5]]:
		var r := MintRun.new(catalog, 7446)
		r.apply_wisdom({})
		r.level = 13
		r.passives = {"choice_problem":"purple", "prepared_choice":"purple"}
		var reward := MintReward.new(r, false)
		var granted := []
		r.trinity_granted.connect(func(items): granted.append_array(items))
		for index in order: reward.toggle(index)
		reward = MintReward.new(r, false, false, reward.to_dict())
		check(reward.claim() and not reward.claim(), "claim once after restore")
		check(r.has_passive("jiangxi_jalapeno") and not r.has_passive("calm_jalapeno"), "manual pick " + str(order))
		check(granted.size() == 3 and r.passives.size() == 7, "three independent grants")
		for item in granted: check(r.passives.get(item.id) == item.rarity, "grant retained " + item.id)

func _shop() -> void:
	var r := MintRun.new(catalog, 28)
	r.level = 6
	r.coins = 500
	var s := MintIntermission.new(r)
	r.toggle_shop_lock(s.offers.items[0])
	r.level = 7
	r.acquire_passive("membership_card", "white")
	r.level = 8
	s = MintIntermission.new(r)
	check(s.offers.items[0].price == 11 and r.locked_shop_offer.price == 11, "lock repriced on entry")
	check(s.buy(s.offers.items[0]) and r.coins == 489, "actual debit")
	for id in ["free_purchase", "refresh_ticket"]:
		r = MintRun.new(catalog, 70 if id == "free_purchase" else 33)
		r.apply_wisdom({})
		r.level = 8
		r.coins = 500
		r.passives = {"trade_genius":"blue", id:"purple"}
		s = MintIntermission.new(r)
		s.pick("passive", id)
		check(s.sell() > 0 and r.free_refreshes == 0 and r.free_purchases == 0, "sale clears " + id)
		check(r.refresh_cost() == 20 and s.refresh(), "paid refresh after sale")
		for o in s.offers.passives:
			if o.id == id: check(s.buy(o), "buy back " + id)
		check(r.passives.get(id) == "white", "white restock")
		var saved := r.to_dict()
		var field := "free_purchases" if id == "free_purchase" else "free_refreshes"
		var expected := 2 if id == "free_purchase" else 1
		check(saved[field] == expected, "quota after repurchase")
		saved[field] = 8
		r.load_dict(saved)
		check(r.get(field) == expected, "legacy excess clipped")

func _contact() -> void:
	for id in ["exploder", "pole_vault"]:
		var r := MintRun.new(catalog, 33)
		r.level = 11
		r.add_item("time_hourglass", "gold")
		var w := MintBattle.new(r)
		var cell := Vector2i(6, 2)
		var nut := w.add_plant("wallnut", cell)
		var z := w.add_zombie(2, id, false)
		z.x = nut.bounds.position.x + 6 - 4 * w.lawn.tile_size.x
		check(MintItems.activate_in_battle(w, GLASS, Vector2.ZERO), "retreat " + id)
		for i in 45: w.advance(STEP)
		w = _resume(w)
		for i in 74: w.advance(STEP)
		check(w.plants.has(cell) and w.zombies.size() == 1 and w.zombies[0].action_at < 0, "no special during retreat: " + id)
		for i in 3: w.advance(STEP)
		if id == "exploder":
			check(not w.plants.has(cell) and w.zombies.is_empty(), "contact detonation resumes after retreat")
		else:
			check(w.zombies[0].action_at >= 2000.0, "vault can start after retreat")

func _vault() -> void:
	for tall in [false, true]:
		for col in [2, 7]:
			var r := MintRun.new(catalog, 33)
			r.level = 11
			if tall: r.passives.tall_wallnut = "white"
			r.add_item("time_hourglass", "gold")
			var w := MintBattle.new(r)
			var p := w.add_plant("wallnut", Vector2i(col, 2))
			var z := w.add_zombie(2, "pole_vault", false)
			z.x = p.bounds.end.x + 10
			for i in 8: w.advance(STEP)
			var old_x := z.x
			var goal := z.jump_target
			check(z.action_at >= 0 and z.jump_barred == tall, "mid-vault fixture")
			check(MintItems.activate_in_battle(w, GLASS, Vector2.ZERO), "retreat during vault")
			var pushed := minf(old_x + 380.0, float(w.t.ZOMBIE_SPAWN_X))
			var landing := goal + pushed - old_x
			w = _resume(w)
			z = w.zombies[0]
			for i in 119: w.advance(STEP)
			check(is_equal_approx(z.x, pushed) and z.action_at >= 0, "hold shifted arc")
			for i in 50:
				w.advance(STEP)
				if z.action_at < 0: break
			check(z.upgraded and is_equal_approx(z.x, landing), "resume shifted arc, tall=%s col=%d" % [tall, col])
			print("vault tall=", tall, " col=", col, " displaced=", pushed-old_x, " actual/expected=", z.x, "/", landing)

func _cherry() -> void:
	var cell := Vector2i(4, 2)
	for boosted in [false, true]:
		var r := MintRun.new(catalog, 51)
		r.level = 19
		r.passives = {"second_blast":"blue", "five_flora":"gold", "stingy_shovel":"gold"}
		var w := MintBattle.new(r)
		w.sun = 500
		var center := w.lawn.cell_rect(cell).get_center()
		var z := w.add_zombie(2, "buckethead", false)
		z.x = center.x + 36
		z.life = 6000
		z.max_life = 6000
		w.add_plant("sunflower", Vector2i(0, 0))
		w.add_plant("peashooter", Vector2i(1, 0))
		w.add_plant("wallnut", Vector2i(2, 0))
		if boosted: w.add_plant("chomper", Vector2i(3, 0))
		check(w.plant_seed("cherry_bomb", cell), "cherry planted")
		w.advance(STEP)
		var first := 6000.0 - z.life
		check(first == (2400.0 if boosted else 1200.0), "primary damage")
		for id in ["pumpkin", "first_aid", "garlic", "spikeweed"]:
			var key: String = id + "|white"
			r.add_item(id, "white")
			check(not MintItems.activate_in_battle(w, key, center) and r.active_items.get(key) == 1 and w.active_item_until == 0, "timer rejects " + id)
			r.consume_item(key)
		var drops := w.suns.size()
		check(not w.shovel(center) and w.suns.size() == drops, "timer cannot be refunded")
		if boosted: w.shovel(w.lawn.cell_rect(Vector2i(3, 0)).get_center())
		else: w.add_plant("chomper", Vector2i(3, 0))
		for i in 20: w.advance(STEP)
		w = _resume(w)
		for i in 45: w.advance(STEP)
		var second := 6000.0 - first - w.zombies[0].life
		check(not w.plants.has(cell) and is_equal_approx(second, first * 0.4), "fixed echo after save and synergy change")
		print("cherry boosted=", boosted, " primary=", first, " echo=", second)

