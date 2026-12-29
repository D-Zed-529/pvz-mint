extends SceneTree

func _initialize() -> void:
	call_deferred("_check")

func bad(message: String) -> void:
	printerr("FAIL: "+message)
	quit(1)

func _check() -> void:
	var run := MintRun.new(root.get_node("Library").catalog, 20)
	run.level = 20
	var world := MintBattle.new(run)
	world.waves.finished = true
	var boss := world.add_boss("dancer", 2, false)
	var boss_hp := boss.max_life
	var initial := {}
	for slot: String in MintZombieActions.DANCE_SLOTS:
		var offset: Vector2i = MintZombieActions.DANCE_SLOTS[slot]
		var child: MintZombie = boss.followers[slot]
		if child.x != boss.x + offset.x or child.row != boss.row + offset.y:
			return bad("initial formation changed at "+slot)
		initial[slot] = child
		child.life = 0
	boss.x = world.lawn.origin.x + 45.0
	boss.speed = 0.0
	world.advance(1.0/60.0)
	var due := float(boss.resummons.front)
	while world.now + 1000.0/60.0 < due:
		world.advance(1.0/60.0)
	if boss.followers.front != initial.front:
		return bad("early respawn")
	world.advance(1.0/60.0)
	var minimum := world.lawn.origin.x + world.lawn.tile_size.x
	var front: MintZombie = boss.followers.front
	if world.done:
		return bad("spawn frame triggered instant breach: intruder=%s x=%.1f boundary=%.1f" % [world.intruder.id, world.intruder.x, world.lawn.origin.x])
	for slot: String in initial:
		var child: MintZombie = boss.followers[slot]
		var offset: Vector2i = MintZombieActions.DANCE_SLOTS[slot]
		if child == initial[slot] or child.row != boss.row + offset.y:
			return bad("missing replacement or wrong lane: "+slot)
		if child.x < minimum or child.max_life != int(boss_hp * 0.5):
			return bad("unsafe arrival or altered HP: "+slot)
	if boss.max_life != boss_hp or not boss.resummons.is_empty():
		return bad("Boss HP changed or queued duplicate")
	var start := world.now
	var reaction := (minimum - world.lawn.origin.x - 1.0) / front.speed * 1000.0
	while world.now + 1000.0/60.0 < start + reaction:
		world.advance(1.0/60.0)
		if world.done: return bad("no reaction time")
	for frame: int in 180:
		if world.done: break
		world.advance(1.0/60.0)
	if not world.done or world.intruder.id != "backup_dancer":
		return bad("backup dancers must still be able to breach")
	print("PASS: initial four / summon timer unchanged / all four lanes safe / HP unchanged / normal breach after %.0f ms" % (world.now - start))
	quit()
