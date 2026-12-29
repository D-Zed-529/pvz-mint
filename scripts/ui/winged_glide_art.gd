extends RefCounted
## Normal flight uses its unmodified moving wings. Only a raised barrier
## gives this airborne actor a foothold and enables the held nut cels.
const Meal := preload("res://scripts/ui/winged_meal_art.gd")

static func pose(wing_beat: int, brace: float, phase := 0.0, first := true, contact := false) -> Dictionary:
	return Meal.pose(wing_beat, phase, first, contact, brace)
