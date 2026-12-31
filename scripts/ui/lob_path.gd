extends RefCounted
## One screen-space ballistic arc per throw or bounce. Phase 1 is the
## simulation's collision tick; a miss continues on the same curve beyond 1.
var start: Vector2
var finish: Vector2
var bend: float
var duration_ms: float

func _init(origin: Vector2, destination: Vector2, height: float, ceiling: float, seconds: float) -> void:
	start = origin
	finish = destination
	duration_ms = seconds * 1000.0
	start.y = maxf(start.y, ceiling)
	finish.y = maxf(finish.y, ceiling)
	# Largest quadratic lift that fits below the tray without flattening the apex.
	var room := sqrt(start.y - ceiling) + sqrt(finish.y - ceiling)
	bend = minf(4.0 * height, room * room)

func point(phase: float) -> Vector2:
	var pos := start.lerp(finish, phase)
	pos.y -= bend * phase * (1.0 - phase)
	return pos

func fall_ms(floor_y: float) -> float:
	var gap := floor_y - finish.y
	if gap <= 0.0 or bend <= 0.0: return 0.0
	# Solve y(1 + t) = floor_y for the descending side of the same arc.
	var slope := finish.y - start.y + bend
	return duration_ms * (sqrt(slope * slope + 4.0 * bend * gap) - slope) / (2.0 * bend)
