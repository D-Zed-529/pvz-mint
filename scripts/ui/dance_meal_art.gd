extends RefCounted
## Each tile is a complete pose, with the grounded feet and the off-hand
## already in place. Frames 0 and 16 are the two real mouthfuls.
const LEAD := preload("res://assets/combat/dance_meal_lead.png")
const CREW := preload("res://assets/combat/dance_meal_crew.png")
const CELL := 320
const HALF := 16
static var styles := {}

static func pose(lead: bool, phase: float, hand: int, first: bool, contact: bool) -> Dictionary:
	var p := clampf(phase, 0.0, 1.0)
	var cel := posmod(hand, 2) * HALF
	if not contact:
		# Approach from the pickup, not from a phantom previous bite.
		if first:
			cel -= 8 - mini(7, floori(p * 8.0))
		else:
			cel += mini(HALF - 1, floori(p * HALF))
	cel = posmod(cel, 2 * HALF)
	var key := (2 * HALF if lead else 0) + cel
	if not styles.has(key):
		var tex := AtlasTexture.new()
		tex.atlas = LEAD if lead else CREW
		tex.region = Rect2(Vector2(cel % 8, floori(cel / 8.0)) * CELL, Vector2(CELL, CELL))
		tex.filter_clip = true
		var factor := CELL / 627.0
		styles[key] = {"texture": tex, "origin": Vector2(298.0 if lead else 306.0, 596.0) * factor,
			"span": (595.0 if lead else 582.0) * factor, "shoe": 0.0}
	return styles[key]

