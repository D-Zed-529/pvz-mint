extends SceneTree

var errors := 0
var cuts := 0

func _initialize() -> void:
	call_deferred("_test")

func expect(condition: bool, label: String) -> void:
	if condition: return
	printerr("FAIL: ", label)
	errors += 1

func world(level: int, kind: String = "writer") -> MintBattle:
	var run := MintRun.new(MintCatalog.from_baseline(), 531)
	run.level = level
	run.boss_order.assign([kind, kind, kind])
	return MintBattle.new(run)

func connect_cuts(b: MintBattle) -> void:
	b.writer_cut.connect(func(_p: MintPlant, _at: float) -> void: cuts += 1)

func go(b: MintBattle, time: float) -> void:
	b.advance((time - b.now) / 1000.0)

func _test() -> void:
	var cells := [Vector2i(0,0), Vector2i(1,0), Vector2i(1,1)]
	for level: int in [10,20,30]:
		var every: float = {10:15000.0,20:12000.0,30:10000.0}[level]
		var b := world(level)
		for cell: Vector2i in cells: b.add_plant("wallnut", cell)
		go(b, 9999)
		expect(b.writer_prelude.is_empty(), "opening grace L%d" % level)
		go(b, every - 1)
		expect(b.writer_prelude.is_empty(), "no premature stroke L%d" % level)
		go(b, every)
		expect(not b.writer_prelude.is_empty() and not b.writer_busy(), "first stroke no planting lock L%d" % level)
		if b.writer_prelude.is_empty(): continue
		var marked := Vector2i(b.writer_prelude.col, b.writer_prelude.row)
		var commit: float = every + b.t.WRITER_WRITE_TIME + b.t.WRITER_INK_TIME
		go(b, commit - 1)
		expect(b.plants.size() == 3, "animated tell precedes deletion")
		var restored: MintBattle = MintCheckpoint.restore(b.run.catalog, JSON.parse_string(JSON.stringify(MintCheckpoint.pack(b)))).battle
		var view = load("res://scenes/battle.tscn").instantiate()
		view.state = restored
		root.add_child(view)
		view.set_physics_process(false)
		view.art.writer_effects.sync()
		expect(view.art.writer_effects.edits.size() == 1, "real battle view consumes restored stroke")
		connect_cuts(restored)
		cuts = 0
		go(restored, commit + 1)
		expect(cuts == 1 and not restored.plants.has(marked) and restored.plants.size() == 2, "exactly one cut committed after restore")
		go(restored, every * 2)
		expect(cuts == 1 and is_equal_approx(float(restored.writer_prelude.get("at", -1)), every * 2), "second stroke on fixed interval")
		view.queue_free()
		await process_frame

	var empty := world(10)
	go(empty, 15000.0)
	expect(empty.writer_prelude.is_empty() and empty.next_writer_prelude == 30000.0, "empty lawn skips without backlog")
	var other := world(10, "dancer")
	other.add_plant("wallnut", cells[0])
	go(other, 15000.0)
	expect(other.writer_prelude.is_empty() and other.next_writer_prelude < 0.0, "other bosses have no offscreen cuts")

	var cutoff := world(30)
	cutoff.add_plant("wallnut", cells[0])
	var arrival: float = cutoff.t.SECOND_WAVE_START_TIME * 1000
	go(cutoff, arrival - 10000.0)
	expect(not cutoff.writer_prelude.is_empty(), "last available cadence before arrival")
	go(cutoff, arrival)
	expect(cutoff.writer_prelude.is_empty() and cutoff.next_writer_prelude < 0.0 and cutoff.zombies.any(func(z: MintZombie) -> bool: return z.id == "writer"), "real boss spawn disables timer")
	go(cutoff, arrival + 10000)
	expect(cutoff.writer_prelude.is_empty(), "no recurrence after entrance")

	var replaced := world(10)
	var tile: Vector2i = cells[0]
	replaced.add_plant("wallnut", tile)
	go(replaced, 15000.0)
	go(replaced, 15400.0)
	replaced.plants.erase(tile)
	var survivor := replaced.add_plant("peashooter", tile)
	go(replaced, 17500.0)
	expect(replaced.plants.get(tile) == survivor, "replacement isn't cut")
	print("WRITER_PRELUDE errors=", errors)
	quit(1 if errors else 0)
