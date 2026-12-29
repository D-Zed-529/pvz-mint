extends RefCounted
class_name MintWingedArt

const FLIGHT := preload("res://assets/combat/aviator_flight.png")
const WING_TRANSFER := preload("res://assets/combat/aviator_wing_transfer.png")
const PORCH := preload("res://assets/combat/aviator_porch.png")
const LANDING := preload("res://assets/combat/aviator_landing.png")
const LANDING_POSES := [
	[Rect2(174, 68, 644, 612), Vector2(493, 653), 730, 426.0],
	[Rect2(1297, 111, 688, 589), Vector2(1652, 661), 710, 1615.0],
]
const CHUTE := preload("res://assets/combat/airdrop_canvas_folds.png")
const COMPACT_CHUTE := preload("res://assets/combat/airdrop_canvas_compact.png")
const CHUTE_POSES := [Rect2(71, 36, 580, 628), Rect2(761, 89, 617, 575), Rect2(1461, 392, 679, 278)]
const COMPACT_CHUTE_POSE := Rect2(188, 43, 930, 1111)
const STROKE := [1, 0, 2, 2, 0, 1]
const BATTLE_BEATS := [Vector2(0.17, 1), Vector2(0.34, 0), Vector2(0.44, 4), Vector2(0.58, 2),
	Vector2(0.68, 4), Vector2(0.84, 0), Vector2(1.0, 1)]
# Crop, foot-plane anchor, body height and supporting shoe x in the source sheet.
const WING_POSES := [
	[Rect2(43, 74, 715, 396), Vector2(409, 454), 372, 409.0],
	[Rect2(878, 5, 594, 465), Vector2(1177, 454), 372, 1177.0],
	[Rect2(127, 586, 528, 415), Vector2(409, 966), 372, 409.0],
	[Rect2(837, 586, 670, 395), Vector2(1177, 966), 372, 1177.0],
]
const TRANSFER_POSE := [Rect2(34, 77, 1468, 846), Vector2(805, 907), 854, 805.0]
const DOOR_POSES := [
	[Rect2(57, 19, 545, 544), Vector2(404, 548), 520, 404.0],
	[Rect2(691, 26, 557, 544), Vector2(951, 553), 520, 876.0],
	[Rect2(113, 596, 462, 543), Vector2(361, 1124), 522, 203.0],
	[Rect2(748, 590, 453, 583), Vector2(984, 1159), 560, 929.0],
]

static var flight: Array[Dictionary] = []
static var porch: Array[Dictionary] = []
static var landing: Array[Dictionary] = []
static var canopies: Array[AtlasTexture] = []
static var compact_canopy: AtlasTexture

static func beats() -> Array[Dictionary]:
	if flight.is_empty():
		flight = _frames(FLIGHT, WING_POSES)
		flight.append_array(_frames(WING_TRANSFER, [TRANSFER_POSE]))
	return flight

static func battle_beat(phase: float) -> int:
	for beat: Vector2 in BATTLE_BEATS:
		if phase < beat.x: return int(beat.y)
	return 1

static func grounded(seated: bool) -> Dictionary:
	if landing.is_empty(): landing = _frames(LANDING, LANDING_POSES)
	return landing[int(seated)]

static func doorstep() -> Array[Dictionary]:
	if porch.is_empty(): porch = _frames(PORCH, DOOR_POSES)
	return porch

static func display_chute(stage: int = 0, compact := false) -> Texture2D:
	if compact and stage == 0:
		if compact_canopy == null: compact_canopy = _crop(COMPACT_CHUTE, COMPACT_CHUTE_POSE)
		return compact_canopy
	if canopies.is_empty():
		for region: Rect2 in CHUTE_POSES:
			canopies.append(_crop(CHUTE, region))
	return canopies[stage]

static func _crop(sheet: Texture2D, region: Rect2) -> AtlasTexture:
	var cel := AtlasTexture.new()
	cel.atlas = sheet
	cel.region = region
	cel.filter_clip = true
	return cel

static func _frames(sprites: Texture2D, definitions: Array) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for spec: Array in definitions:
		var texture := _crop(sprites, spec[0])
		var anchor: Vector2 = spec[1]
		result.append({"texture": texture, "origin": anchor - texture.region.position,
			"span": spec[2], "shoe": float(spec[3]) - anchor.x})
	return result
