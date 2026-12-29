extends RefCounted
class_name MintCornArt

const SHEET := preload("res://assets/combat/corn_feedback.png")
const FLIGHT := {
	"normal": [preload("res://assets/effects/corn_kernel.png"), Rect2(170, 123, 936, 1003)],
	"butter": [preload("res://assets/effects/corn_butter.png"), Rect2(193, 162, 864, 849)],
	"popcorn": [preload("res://assets/effects/corn_popcorn.png"), Rect2(119, 140, 1013, 998)],
}
const TILES := {
	"normal": Rect2(97, 152, 330, 233), "butter": Rect2(551, 177, 439, 203),
	"splash": Rect2(1180, 164, 224, 208), "frost": Rect2(36, 715, 475, 156),
	"flake": Rect2(603, 634, 298, 251), "popcorn": Rect2(1024, 664, 474, 210),
}
static var tiles := {}
static var payloads := {}

static func span(key: String, plump := false) -> float:
	return (24.0 if plump else 15.0) if key == "normal" else (28.0 if key == "popcorn" else 26.0)

static func rotation_at(key: String, phase: float) -> float:
	var turns := 1.22 if key == "normal" else (0.76 if key == "popcorn" else 0.52)
	return phase * TAU * turns - 0.40

static func flight(key: String) -> AtlasTexture:
	if not payloads.has(key):
		var crop := AtlasTexture.new()
		crop.atlas = FLIGHT[key][0]
		crop.region = FLIGHT[key][1]
		crop.filter_clip = true
		payloads[key] = crop
	return payloads[key]

static func tile(key: String) -> AtlasTexture:
	if not tiles.has(key):
		var art := AtlasTexture.new()
		art.atlas = SHEET
		art.region = TILES[key]
		art.filter_clip = true
		tiles[key] = art
	return tiles[key]
