extends RefCounted
class_name MintSun

var position: Vector2
var target_y: float
var value: int
var small := false
var state := "moving"
var wait_since := 0.0

func _init(at: Vector2, dest_y: float, amount: int) -> void:
	position = at
	target_y = dest_y
	value = amount

func advance(delta: float, now: float, tuning: Dictionary, speed_factor: float) -> bool:
	if state == "collecting":
		var target := Vector2(tuning.SUN_COUNTER_POSITION[0], tuning.SUN_COUNTER_POSITION[1])
		position = position.move_toward(target, float(tuning.SUN_COLLECT_SPEED) * speed_factor * delta)
		return position == target
	if state == "moving":
		position.y = move_toward(position.y, target_y, float(tuning.SUN_FALL_SPEED) * delta)
		if position.y == target_y:
			state = "waiting"
			wait_since = now
	return false
