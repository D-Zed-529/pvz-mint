extends RefCounted
## The reader keeps his other hand on the page. After it breaks, the two
## sixteen-frame arcs alternate. Only the authoritative cue closes the jaw.
const SHEET := preload("res://assets/combat/newspaper_meal_frames.png")
const TILE := Vector2(320, 320)
const BEAT := 16
static var _tiles: Dictionary = {}

static func pose(rage: bool, phase: float, hand: int, first: bool, contact: bool) -> Dictionary:
	var p := clampf(phase, 0.0, 1.0)
	var cel := posmod(hand, 2) * BEAT if rage else 0
	if not contact:
		if first:
			cel -= 8 - mini(7, floori(p * 8.0))
		else:
			cel += mini(BEAT - 1, floori(p * BEAT))
	cel = BEAT + posmod(cel, 2 * BEAT) if rage else posmod(cel, BEAT)
	if not _tiles.has(cel):
		var tile := AtlasTexture.new()
		tile.atlas = SHEET
		tile.region = Rect2(Vector2(cel % 8, floori(cel / 8.0)) * TILE, TILE)
		tile.filter_clip = true
		var ratio := TILE / Vector2(500, 504 if rage else 489)
		var origin := Vector2(294, 491) if rage else Vector2(303, 471)
		_tiles[cel] = {"texture":tile, "origin":origin * ratio,
			"span": (435.0 if rage else 404.0) * ratio.y,
			"accessory":Vector2.ZERO if rage else Vector2(-119, -194) * ratio,
			"shoe":180.0 * ratio.x}
	return _tiles[cel]

