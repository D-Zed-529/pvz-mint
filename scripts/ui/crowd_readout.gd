extends Control
## A small count by the trailing foot for nearly coincident enemies. Drawn in
## HUD space so the board's y-sort can't hide it behind another body.
const OVERLAP := 16.0
var stacks: Array[Vector2] = []
var sizes: Array[int] = []
var last_sample := -INF
var previous_count := 0
var previous_shift := -INF

func _init() -> void:
	name = "CrowdReadout"
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func sync(battle: MintBattle, projection: MintLawnProjection) -> void:
	var count := 0 if battle.done else battle.zombies.size()
	if count == previous_count and projection.shift_x == previous_shift and battle.now >= last_sample and battle.now - last_sample < 65.0:
		return
	last_sample = battle.now
	previous_count = count
	previous_shift = projection.shift_x
	if not stacks.is_empty():
		stacks.clear()
		sizes.clear()
		queue_redraw()
	if count < 2: return
	var lanes := {}
	var reserved: Array[Rect2] = []
	var screen := get_global_transform().affine_inverse()
	var hud := get_parent() as MintBattleHud
	for rect: Rect2 in hud.preview_obstacles():
		reserved.append((screen * rect).grow(18.0))
	for z: MintZombie in battle.zombies:
		if z.boss or z.id == "backup_dancer":
			# Raised hammers and the dance crew extend above the collision box.
			var body: Rect2 = screen * projection.area(z.bounds(battle.lawn))
			reserved.append(body.grow_individual(24, 56, 36, 18))
		elif z.targetable() and z.migration_to_row < 0:
			if not lanes.has(z.row): lanes[z.row] = []
			lanes[z.row].append(z)
	for lane: Array in lanes.values():
		if lane.size() < 2: continue
		lane.sort_custom(func(a: MintZombie, b: MintZombie) -> bool: return a.center_x() < b.center_x())
		var first := 0
		while first < lane.size():
			var z: MintZombie = lane[first]
			var end := first + 1
			while end < lane.size() and lane[end].center_x() - z.center_x() < OVERLAP:
				end += 1
			if end - first > 1:
				var box: Rect2 = screen * projection.area(z.bounds(battle.lawn))
				var at := Vector2(box.get_center().x - z.direction() * 33.0, box.end.y - 14.0).round()
				if _available(at, reserved):
					stacks.append(at)
					sizes.append(end - first)
					reserved.append(Rect2(at - Vector2(33, 33), Vector2(66, 66)))
			first = end
	if not stacks.is_empty(): queue_redraw()

func _available(at: Vector2, reserved: Array[Rect2]) -> bool:
	if at.x < 18 or at.x > 911 or at.y < 103: return false
	for box in reserved:
		if box.has_point(at): return false
	return true

func _draw() -> void:
	var font := get_theme_font("font", "Label")
	for i in stacks.size():
		var at := stacks[i]
		var radius := 12.0 if sizes[i] < 10 else 15.0
		draw_circle(at + Vector2.DOWN, radius + 2, Color("#402418"), true, -1, true)
		draw_circle(at, radius + 1, Color("#e3ae60"), true, -1, true)
		draw_circle(at, radius - 1, Color("#60381f"), true, -1, true)
		draw_string(font, at + Vector2(-radius, 5), "×%d" % sizes[i],
			HORIZONTAL_ALIGNMENT_CENTER, radius * 2, 13, Color("#fff1bf"))
