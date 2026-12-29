extends RefCounted
## Complete inked cels, hand-posed at joints. Render clocks only; no damage here.
const SHEET := preload("res://assets/combat/wild_dog_cels.svg")
const CEL := Vector2i(416, 272)
const ORIGIN := Vector2(224, 244)
const ZOOM := 0.235
const STRIDE_DISTANCE := 30.0
const WINDUP_MS := 345.0
const RECOVER_MS := 295.0
const CONTACT_INDEX := 22
static var frames: Array[AtlasTexture] = []

static func cel(index: int) -> AtlasTexture:
	if frames.is_empty():
		for i in 30:
			var tex := AtlasTexture.new()
			tex.atlas = SHEET
			@warning_ignore("integer_division")
			tex.region = Rect2(Vector2i((i % 6) * CEL.x, (i / 6) * CEL.y), CEL)
			tex.filter_clip = true
			frames.append(tex)
	return frames[index]

static func index(distance: float, until_bite: float, age: float, standing: bool) -> int:
	if age >= 0.0 and age < RECOVER_MS:
		if age < (1000.0 / 60.0): return CONTACT_INDEX
		return 23 + mini(6, floori((age - 1000.0 / 60.0) / ((RECOVER_MS - 1000.0 / 60.0) / 7.0)))
	if until_bite >= 0.0 and until_bite <= WINDUP_MS:
		return 16 + mini(5, floori((1.0 - until_bite / WINDUP_MS) * 6.0))
	if standing: return 16
	return floori(fposmod(distance / STRIDE_DISTANCE, 1.0) * 16.0)
