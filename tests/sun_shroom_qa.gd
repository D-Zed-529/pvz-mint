extends SceneTree

const CELL := Vector2i(2, 2)
const STEP := 1.0 / 60.0
const PERIODS := {"white": 1200, "blue": 800, "purple": 600, "gold": 400}
var catalog: MintCatalog
var failed := false

func _initialize() -> void:
	catalog = MintCatalog.from_baseline()
	for tier: String in PERIODS:
		_check_tier(tier, PERIODS[tier])
	if not failed: print("PASS sun_shroom: eligibility, timing, stacking, checkpoint and pickup")
	quit(1 if failed else 0)

func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL: ", message)

func _snapshot(b: MintBattle) -> Dictionary:
	var data: Dictionary = JSON.parse_string(JSON.stringify(MintCheckpoint.pack(b), "", false, true))
	check(MintBackyards.checkpoint_ok(data), "valid JSON checkpoint")
	return data

func _check_tier(tier: String, ticks: int) -> void:
	var run := MintRun.new(catalog, 129)
	check(not run.can_offer_passive("sun_shroom", tier), "requires coffee")
	run.plant_loadout[8] = "coffee_shroom"
	run.initial_loadout = run.plant_loadout.duplicate()
	check(run.acquire_passive("sun_shroom", tier), tier + " available")
	check(run.acquire_passive("gloom_shroom", "gold"), "fourth form")
	var b := MintBattle.new(run)
	b.next_sky = 99000.0
	b.waves.next_regular_ms = 99000.0
	b.no_cooldown = true
	check(b.plant_seed("coffee_shroom", CELL), "plant coffee")
	var quarter := ticks >> 2
	for stage in range(2, 5):
		for i in quarter: b.advance(STEP)
		check(b.plant_seed("coffee_shroom", CELL), "stack coffee")
		var p: MintPlant = b.plants[CELL]
		check(p.shroom_stage == stage and is_equal_approx(p.shroom_sun_ms, 2500.0 * (stage - 1)), "stack keeps progress")
	b = MintCheckpoint.restore(catalog, _snapshot(b)).battle
	check(is_equal_approx(b.plants[CELL].shroom_sun_ms, 7500.0), "resume keeps progress")
	for i in quarter - 1: b.advance(STEP)
	check(b.suns.is_empty(), "no early production")
	b.advance(STEP)
	check(b.suns.size() == 1, tier + " first sun")
	if b.suns.is_empty(): return
	var data := _snapshot(b)
	b = MintCheckpoint.restore(catalog, data).battle
	check(b.suns[0].small and b.suns[0].value == 15, "small sun restored")
	var before := b.sun
	b.advance(STEP, b.suns[0].position)
	for i in ticks - 2: b.advance(STEP)
	check(b.sun == before + 15 and b.collected_sun == 15 and b.suns.is_empty(), "one pickup, next sun not early")
	b.advance(STEP)
	check(b.suns.size() == 1 and b.suns[0].small, "steady interval")
	print(tier, " period (seconds): ", ticks * STEP, " pickup: ", b.sun - before)
	if tier == "white":
		data.battle.plants[0].erase("shroom_sun_ms")
		data.battle.suns[0].erase("small")
		data.battle.suns[0].value = 25
		data.run_state.passives.erase("sun_shroom")
		check(MintBackyards.checkpoint_ok(data), "legacy checkpoint valid")
		b = MintCheckpoint.restore(catalog, data).battle
		check(not b.suns[0].small and b.plants[CELL].shroom_sun_ms == 0.0, "legacy defaults")
		for i in ticks: b.advance(STEP)
		check(b.suns.is_empty(), "no production without passive")
