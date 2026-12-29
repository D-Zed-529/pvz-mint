extends RefCounted
class_name MintFootballArt

const RUN := preload("res://assets/combat/football_run.png")
const PORCH := preload("res://assets/combat/football_porch.png")
const PORCH_CONTACT := preload("res://assets/combat/football_door_contact.png")
const BITE := preload("res://assets/combat/football_bite.png")
const BRACE := preload("res://assets/combat/football_brace.png")
const TACKLE := preload("res://assets/combat/football_tackle.png")
const PUSH := preload("res://assets/combat/football_push.png")
const STEP_SIZE := 8.0
const SNAP_TIME := 310.0
const WINDUP_TIME := 165.0

# Atlas crop, turf origin, artwork height, planted cleat x, and (when worn) fracture.
const RUN_POSES := [
	[Rect2(35, 32, 459, 455), Vector2(281, 470), 431, 121],
	[Rect2(578, 35, 385, 453), Vector2(781, 471), 429, 712],
	[Rect2(1037, 34, 470, 452), Vector2(1290, 469), 428, 1105],
	[Rect2(36, 538, 460, 462), Vector2(281, 983), 438, 121, Vector2(254, 562)],
	[Rect2(578, 544, 385, 457), Vector2(781, 984), 433, 712, Vector2(734, 568)],
	[Rect2(1037, 541, 471, 459), Vector2(1290, 983), 435, 1105, Vector2(1233, 562)],
]
const PUSH_POSES := [
	[Rect2(113, 52, 685, 804), Vector2(473, 831), 779, 369],
	[Rect2(943, 51, 687, 805), Vector2(1308, 831), 779, 1202, Vector2(1208, 107)],
]
const DOOR_POSES := [
	[Rect2(41, 24, 430, 450), Vector2(271, 458), 427, 150],
	[Rect2(531, 22, 415, 457), Vector2(790, 445), 424, 682],
	[Rect2(1056, 20, 376, 463), Vector2(1284, 442), 423, 1192],
	[Rect2(41, 531, 431, 458), Vector2(271, 972), 434, 152],
	[Rect2(533, 532, 413, 462), Vector2(790, 961), 429, 682],
	[Rect2(1056, 532, 377, 466), Vector2(1284, 956), 427, 1192],
]
const DOOR_CONTACT_POSES := [
	[Rect2(213, 25, 570, 844), Vector2(546, 853), 815, 336],
	[Rect2(1027, 25, 570, 844), Vector2(1360, 853), 815, 1150],
]
const BITE_REST := [[Rect2(75, 11, 515, 552), Vector2(350, 546), 527, 225]]
const BRACE_POSES := [
	[Rect2(209, 29, 590, 767), Vector2(501, 778), 740, 332, Vector2(487, 81)],
]
const TACKLE_POSES := [
	[Rect2(110, 5, 464, 579), Vector2(371, 568), 560, 245],
	[Rect2(110, 602, 464, 583), Vector2(371, 1168), 560, 244, Vector2(384, 639)],
]
const SNAP_POSES := [
	[Rect2(92, 4, 342, 493), Vector2(261, 473), 459, 165],
	[Rect2(604, 4, 342, 493), Vector2(773, 473), 459, 677, Vector2(809, 44)],
]

static var run: Array[Dictionary] = []
static var porch: Array[Dictionary] = []
static var porch_contact: Array[Dictionary] = []
static var bite: Array[Dictionary] = []
static var brace: Array[Dictionary] = []
static var tackle: Array[Dictionary] = []
static var snaps: Array[Dictionary] = []
static var push: Array[Dictionary] = []
static var chip: AtlasTexture

static func steps(worn: bool) -> Array[Dictionary]:
	if run.is_empty(): run = _poses(RUN, RUN_POSES)
	return run.slice(3, 6) if worn else run.slice(0, 3)

static func stride(worn: bool, distance: float) -> Dictionary:
	if run.is_empty(): run = _poses(RUN, RUN_POSES)
	var phase := posmod(floori(distance / STEP_SIZE), 4)
	if phase != 3: return run[(3 if worn else 0) + phase]
	if push.is_empty(): push = _poses(PUSH, PUSH_POSES)
	return push[int(worn)]

static func chew(worn: bool, since_bite: float, interval: float) -> Dictionary:
	if since_bite < SNAP_TIME:
		if snaps.is_empty(): snaps = _poses(MintZombieVisuals.FIELD_MEAL, SNAP_POSES)
		return snaps[int(worn)]
	if since_bite >= interval - WINDUP_TIME:
		if tackle.is_empty(): tackle = _poses(TACKLE, TACKLE_POSES)
		return tackle[int(worn)]
	if worn:
		if brace.is_empty(): brace = _poses(BRACE, BRACE_POSES)
		return brace[0]
	if bite.is_empty(): bite = _poses(BITE, BITE_REST)
	return bite[0]

static func doorstep(worn: bool) -> Array[Dictionary]:
	if porch.is_empty(): porch = _poses(PORCH, DOOR_POSES)
	if porch_contact.is_empty(): porch_contact = _poses(PORCH_CONTACT, DOOR_CONTACT_POSES)
	var entry := porch.slice(3, 6) if worn else porch.slice(0, 3)
	entry.insert(2, porch_contact[int(worn)])
	return entry

static func chip_texture() -> Texture2D:
	if chip == null: chip = _patch(BITE, Rect2(870, 803, 173, 158))
	return chip

static func _poses(sheet: Texture2D, spec: Array) -> Array[Dictionary]:
	var frames: Array[Dictionary] = []
	for row: Array in spec:
		var texture := _patch(sheet, row[0])
		var origin: Vector2 = row[1]
		var pose := {"texture": texture, "origin": origin - texture.region.position,
			"span": row[2], "shoe": float(row[3]) - origin.x}
		if row.size() > 4: pose["fracture"] = Vector2(row[4]) - texture.region.position
		frames.append(pose)
	return frames

static func _patch(sheet: Texture2D, region: Rect2) -> AtlasTexture:
	var texture := AtlasTexture.new()
	texture.atlas = sheet
	texture.region = region
	texture.filter_clip = true
	return texture
