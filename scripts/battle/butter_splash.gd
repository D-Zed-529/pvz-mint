extends RefCounted
## Shared butter-control path. A death relay is status-only, never a new attack.

static func apply_control(target: MintZombie, now: float, tuning: Dictionary) -> void:
	if not target.targetable() or target.id == "winged": return
	var duration := float(tuning.CORN_BUTTER_BOSS_FREEZE_DURATION if target.boss else tuning.CORN_BUTTER_FREEZE_DURATION)
	target.freeze_until = maxf(target.freeze_until, now + duration)
	target.butter_until = maxf(target.butter_until, now + duration)

static func spread(world: MintBattle, fallen: MintZombie) -> void:
	if fallen.life > 0.0 or fallen.butter_until <= world.now: return
	var size := int(world.run.passive_value("butter_splash"))
	if size <= 0: return
	var center := Vector2i(world.lawn.cell_at(fallen.bounds(world.lawn).get_center()).x, fallen.row)
	if not world.lawn.contains(center): return
	var radius := 1 if size >= 3 else 0
	for target: MintZombie in world.zombies:
		# Corpses and hidden/invulnerable actors are never newly controlled.
		if target == fallen or not target.targetable() or target.id == "winged": continue
		var cell := Vector2i(world.lawn.cell_at(target.bounds(world.lawn).get_center()).x, target.row)
		if not world.lawn.contains(cell) or absi(cell.x - center.x) > radius or absi(cell.y - center.y) > radius: continue
		var previous := target.butter_until
		apply_control(target, world.now, world.t)
		# Reuse the existing buttery contact splash and crown. No cold/ice VFX.
		if target.butter_until > previous:
			world.corn_landed.emit("butter", target.bounds(world.lawn).get_center(), target.row, target)
