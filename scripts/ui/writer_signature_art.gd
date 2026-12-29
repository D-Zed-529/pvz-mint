extends RefCounted
## Writer frames 15 and 16 meet at nib contact. Only the renderer samples this; the battle chooses the commit time.
const ATLAS := preload("res://assets/combat/writer_signature_atlas.png")
const CELL := Vector2(290, 448)
static var cels := {}

static func pose(phase: float, cut: bool) -> Dictionary:
	var frame := clampi(roundi(clampf(phase, 0.0, 1.0) * 15.0), 0, 15) + (16 if cut else 0)
	if not cels.has(frame):
		var tex := AtlasTexture.new()
		tex.atlas = ATLAS
		tex.region = Rect2(Vector2(frame % 8, floori(frame / 8.0)) * CELL, CELL)
		tex.filter_clip = true
		cels[frame] = {"texture": tex, "origin": Vector2(135.5, 429.0), "span": 420.5, "shoe": -68.0}
	return cels[frame]

