extends SceneTree

func _initialize() -> void:
	var run := MintRun.new(MintCatalog.from_baseline(), 617)
	run.level = 10
	run.boss_order.assign(["writer", "miner", "dancer"])
	var world := MintBattle.new(run)
	world.waves.next_regular_ms = 60000
	world.sun = 500
	var z := world.add_boss("writer", 2, false)
	var cell := Vector2i(5, 2)
	z.next_write_col = 5
	z.x = world.lawn.cell_rect(cell).get_center().x - z.width * 0.5 + 1.0
	world.add_plant("sunflower", cell)
	world.advance(1.0 / 60)
	for i in 160:
		if not world.writer_busy(): break
		world.advance(1.0 / 60)
	if not z.row_edited or not world.plant_seed("wallnut", cell):
		printerr("FAIL: setup")
		quit(1)
		return
	var wall: MintPlant = world.plants[cell]
	# Round-trip a previously stuck save as well as continuing the live battle.
	z.attacking = true
	z.blocked = wall
	var saved: MintBattle = MintCheckpoint.restore(run.catalog, MintCheckpoint.pack(world)).battle
	saved.apply_mint(10.0)
	z.attacking = false
	z.blocked = null
	for battle: MintBattle in [world, saved]:
		if not _resumes(battle, cell):
			printerr("FAIL: midpoint, protection, release or next column")
			quit(1)
			return
	print("PASS: writer row edit, last-moment wallnut, old blocked save, single edit, mint, no biting and next column")
	quit()

func _resumes(world: MintBattle, cell: Vector2i) -> bool:
	var z := world.zombies[0]
	var wall: MintPlant = world.plants[cell]
	var start := z.x
	for i in 6: world.advance(1.0 / 60)
	if not world.writer_busy() or z.targetable() or z.attacking or z.blocked != null: return false
	if z.next_write_col != 4 or Vector2i(z.action_col, z.action_row) != cell: return false
	var protected_wall := wall.mint_until > world.now
	for i in 168: world.advance(1.0 / 60)
	if world.writer_busy() or not z.targetable() or z.x >= start - 2.0: return false
	if world.plants.has(cell) != protected_wall or wall.bite_hits != 0: return false
	for i in 340:
		world.advance(1.0 / 60)
		if z.attacking or wall.bite_hits != 0: return false
		if world.writer_busy(): return z.next_write_col == 3 and z.x < start - 60.0
	return false
