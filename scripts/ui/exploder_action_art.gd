extends RefCounted
## Nine painted arm poses close around the same chest prop, then shield the
## face. The body and support shoe are registered to the old first stride cel.
## Actual fuse time is supplied by battle art; no timer or damage here.
const SHEET := preload("res://assets/combat/exploder_action_fuse.png")
const CELL := Vector2(360, 356)
const ORIGIN := Vector2(209, 348)
const STAGES := [0.09, 0.17, 0.25, 0.34, 0.43, 0.52, 0.63, 0.76, 0.89]
static var frames := {}

static func pose(fuse_progress: float) -> Dictionary:
	var stage := -1
	for i in STAGES.size():
		if fuse_progress < STAGES[i]: break
		stage = i
	if stage < 0: return MintZombieVisuals.exploder_walk()[0]
	if not frames.has(stage):
		var texture := AtlasTexture.new()
		texture.atlas = SHEET
		texture.region = Rect2(Vector2(stage % 3, stage / 3) * CELL, CELL)
		texture.filter_clip = true
		frames[stage] = {"texture": texture, "origin": ORIGIN, "span": 339.0, "shoe": -111.0}
	return frames[stage]
