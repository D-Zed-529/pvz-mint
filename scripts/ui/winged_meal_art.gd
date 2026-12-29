extends RefCounted
## Complete airborne cels. Columns 16..20 are the post-bite empty hand,
## so a returning wrist can never carry the eaten nut away from the mouth.
const SHEET := preload("res://assets/combat/winged_meal_poses.png")
const CELL := Vector2(412, 272)
const ORIGIN := Vector2(218.5, 243.0)
const SPAN := 186.0
const ROW_BY_BEAT := {0: 0, 1: 1, 2: 2, 4: 3}
static var frames := {}

static func pose(beat: int, phase: float, first: bool, contact: bool, brace := 1.0) -> Dictionary:
	if not ROW_BY_BEAT.has(beat): return MintWingedArt.beats()[0]
	if brace <= 0.01 and not contact: return MintWingedArt.beats()[beat]
	var key := 4
	if contact:
		key = 15
	elif not first and phase < 0.38:
		key = clampi(roundi(14.0 - 10.0 * smoothstep(0.055, 0.38, phase)), 4, 14)
		if key >= 10: key += 6
	else:
		key = 4 + roundi(5.0 * smoothstep(0.45, 0.75, phase)) + roundi(5.0 * smoothstep(0.76, 1.0, phase))
		key = roundi(float(key) * smoothstep(0.0, 0.87, brace))
	var slot := Vector2i(key % 7, int(ROW_BY_BEAT[beat]) * 3 + floori(float(key) / 7.0))
	if not frames.has(slot):
		var picture := AtlasTexture.new()
		picture.atlas = SHEET
		picture.region = Rect2(Vector2(slot) * CELL, CELL)
		picture.filter_clip = true
		frames[slot] = {"texture": picture, "origin": ORIGIN, "span": SPAN, "shoe": 0.0}
	return frames[slot]
