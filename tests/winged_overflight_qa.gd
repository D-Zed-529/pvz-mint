extends SceneTree
## Deterministic gameplay simulation; no user's save or preview is read.
const DT := 1.0 / 60.0
var errors := 0

func _initialize() -> void:
	call_deferred("_run")

func _expect(ok: bool, label: String) -> void:
	if ok: return
	errors += 1
	printerr("FAIL: ", label)

func _world() -> MintBattle:
	var run := MintRun.new(MintCatalog.from_baseline(), 701)
	run.level = 10
	run.boss_order.assign(["winged","dancer","writer"])
	var w := MintBattle.new(run)
	w.waves.next_regular_ms = 90000.0
	w.next_sky = 90000.0
	w.next_airdrop = 90000.0
	return w

func _pilot(w: MintBattle, row: int) -> MintZombie:
	var z := w.add_boss("winged",row,false)
	z.x = w.lawn.cell_rect(Vector2i(7,row)).get_center().x
	z.max_life = 100000.0
	z.life = z.max_life
	return z

func _overflight(row: int) -> void:
	var w := _world()
	var a := w.add_plant("peashooter",Vector2i(5,row))
	var b := w.add_plant("wallnut",Vector2i(3,row))
	var z := _pilot(w,row)
	var first := z.x
	var ah := a.health
	var bh := b.health
	var mark := z.visual_bite_at
	var count := z.visual_bite_count
	var file := MintCheckpoint.pack(w)
	var old_next := w.next_airdrop
	var passed := false
	var clean := true
	for tick in 2300:
		if tick == 90:
			# Repack after real movement, restore all live objects, then proceed.
			file = MintCheckpoint.pack(w)
			var at := z.x
			var t := w.now
			var restored := MintCheckpoint.restore(w.run.catalog,file)
			w = restored.battle
			z = w.zombies[0]
			a = w.plants[Vector2i(5,row)]
			b = w.plants[Vector2i(3,row)]
			mark = z.visual_bite_at
			count = z.visual_bite_count
			_expect(absf(z.x-at) < 0.001 and w.now == t and w.next_airdrop == old_next,"in-flight checkpoint keeps position, clock and drop deadline")
		w.advance(DT)
		clean = clean and not z.attacking and z.visual_bite_at == mark and z.visual_bite_count == count and a.health == ah and b.health == bh and a.hit_until <= 0.0 and b.hit_until <= 0.0
		if z.bounds(w.lawn).end.x < b.bounds.position.x-1.0:
			passed = true
			break
		if a.health <= 0.0 or b.health <= 0.0: break
	_expect(passed and z.x < first,"winged actually advances left across both plant hitboxes")
	_expect(clean,"winged overflight never damages, flashes, or emits a bite")
	_expect(w.plants.has(Vector2i(5,row)) and w.plants.has(Vector2i(3,row)),"ordinary plants remain on lawn")
	if passed:
		for tick in 2300:
			if w.done: break
			w.advance(DT)
		_expect(w.done,"untouched original lane boundary produces game over")
	print("OVERFLIGHT row=",row," first=",first," last=",z.x," passed=",passed," damage-free=",clean)

func _tall(row: int) -> void:
	var w := _world()
	var cell := Vector2i(4,row)
	var side := Vector2i(5,(row+1)%5)
	_expect(not w.run.catalog.plants.has("tallnut"),"development plant must not enter paying card catalog")
	_expect(not w.place_developer_tallnut(Vector2i(-1,row)),"fixture refuses off-lawn placement")
	_expect(w.place_developer_tallnut(side),"developer placement works beside the aisle")
	_expect(w.place_developer_tallnut(cell) and not w.place_developer_tallnut(cell),"developer placement does not replace an existing plant")
	var tall: MintPlant = w.plants.get(cell)
	if tall == null:
		_expect(false,"tallnut fixture exists")
		return
	_expect(tall.blocks_flight(),"same-lane fixture exposes the flight barrier predicate")
	var beside: MintPlant = w.plants[side]
	var beside_hp := beside.health
	var z := _pilot(w,row)
	var hp := tall.health
	var count := z.visual_bite_count
	var reached := false
	for i in 1700:
		w.advance(DT)
		if z.blocked == tall:
			reached = true
			break
	_expect(reached and z.x < beside.bounds.position.x,"neighboring tallnut is passed before reaching same-route tallnut")
	var at := z.x
	var saved := MintCheckpoint.restore(w.run.catalog,MintCheckpoint.pack(w))
	w = saved.battle
	z = w.zombies[0]
	tall = w.plants[cell]
	beside = w.plants[side]
	_expect(z.blocked == tall and tall.blocks_flight(),"restored high barrier remains the actual blocked object")
	for i in 110: w.advance(DT)
	_expect(z.attacking and tall.health == hp and z.visual_bite_count == count, "no early damage before air bite")
	for i in 14: w.advance(DT)
	_expect(absf(z.x-at) < 0.1 and z.attacking and tall.health == hp-z.bite and tall.hit_until > w.now and z.visual_bite_count == count+1 and beside.health == beside_hp, "only the tallnut directly in front takes one bite")
	tall.health = z.bite
	for i in 130: w.advance(DT)
	_expect(not w.plants.has(cell) and z.x < at and not z.attacking, "flight resumes when the tallnut has actually been eaten")
	_expect(w.place_developer_tallnut(Vector2i(3,row)), "second fixture for manual removal")
	tall = w.plants[Vector2i(3,row)]
	for i in 400:
		w.advance(DT)
		if z.blocked == tall: break
	_expect(z.blocked == tall, "stops again at a fresh air barrier")
	at = z.x
	_expect(w.shovel(tall.bounds.get_center()),"real shovel removes the same blocking tallnut")
	for i in 300: w.advance(DT)
	_expect(z.x < at-4.0 and z.blocked == null and not z.attacking and w.plants.has(side),"overflight resumes, keeping neighboring fixture intact")
	print("TALL row=",row," blocked=",at," after shovel=",z.x)
func _frozen_and_targeting(row: int) -> void:
	var w := _world()
	var z := _pilot(w,row)
	z.freeze_until = 700.0
	var at := z.x
	for i in 30: w.advance(DT)
	_expect(z.x == at,"winged does not move while frozen")
	for i in 50: w.advance(DT)
	_expect(z.x < at,"winged resumes overflight when freeze expires")
	var hp := z.life
	w.hit(z,100.0,"fire")
	_expect(z.life == hp,"existing non-pea damage restriction remains")
	w.hit(z,100.0,"pea")
	_expect(z.life < hp,"existing pea damage remains effective")

func _drop(row: int) -> void:
	var w := _world()
	w.waves.spawned_count = 1
	w.waves.boss_kind = "winged"
	w.next_airdrop = 250.0
	for i in 17: w.advance(DT)
	var rider: MintZombie = null
	for z in w.zombies:
		if z.airdrop_until > w.now: rider = z
	_expect(rider != null and rider.id != "winged","real wave callback creates a falling ground zombie")
	if rider == null: return
	var deadline := rider.airdrop_until
	_expect(not rider.targetable(),"airdrop rider remains invulnerable until landing")
	var restored := MintCheckpoint.restore(w.run.catalog,MintCheckpoint.pack(w))
	w = restored.battle
	for z in w.zombies:
		if z.airdrop_until == deadline: rider = z
	_expect(rider.airdrop_until == deadline and deadline > w.now,"airdrop checkpoint preserves its exact future deadline")
	while w.now < deadline+34.0: w.advance(DT)
	_expect(rider.targetable() and rider.airdrop_until < 0.0,"original touchdown restores vulnerability")

func _run() -> void:
	var small := OS.get_cmdline_user_args().has("small")
	root.size = Vector2i(800,480) if small else Vector2i(1200,720)
	var row := 0 if small else 1
	_overflight(row)
	_tall(row)
	_frozen_and_targeting(row)
	_drop(row)
	print("winged_overflight_qa errors=",errors," at ",root.size)
	quit(int(errors > 0))
