extends RefCounted
class_name MintVaulterArt

const RUN := preload("res://assets/combat/vaulter_run.png")
const CONTACT := preload("res://assets/combat/vaulter_braced.png")
const JUMP := preload("res://assets/combat/vaulter_jump.png")
const TRANSITIONS := preload("res://assets/combat/vaulter_vault_transitions.png")
const PORCH := preload("res://assets/combat/vaulter_porch.png")
const PORCH_TURN := preload("res://assets/combat/vaulter_pole_turn.png")
const PORCH_EMPTY := preload("res://assets/combat/vaulter_empty_threshold.png")
const STEP := 14.0
const GAIT := [0, 1, 2, 1]
const RELEASE := 0.63
# Bottom cap and visible shaft axis, in each unscaled crop. The first upper end hides behind the collar.
const PLANTED := [
	[Vector2(21,541), Vector2(264,186)],
	[Vector2(22,782), Vector2(729,38)],
	[Vector2(61,581), Vector2(440,71)],
]

static func shaft(progress: float) -> Array:
	return PLANTED[0 if progress < 0.18 else (1 if progress < 0.33 else 2)]

# Atlas crop, pelvis-to-ground origin, body span, and supporting shoe in source pixels.
const RUN_POSES := [
	[Rect2(16, 19, 482, 470), Vector2(332, 474), 435, 158],
	[Rect2(535, 20, 353, 473), Vector2(800, 478), 435, 772],
	[Rect2(1044, 20, 466, 471), Vector2(1329, 478), 435, 1196],
	[Rect2(57, 540, 408, 465), Vector2(293, 991), 438, 119],
	[Rect2(612, 541, 287, 469), Vector2(771, 995), 438, 763],
]
const CONTACT_POSES := [
	[Rect2(325, 18, 574, 686), Vector2(505, 691), 785, 540],

]
const JUMP_POSES := [
	[Rect2(68, 38, 526, 560), Vector2(407, 583), 525, 232],
	[Rect2(780, 5, 461, 599), Vector2(1027, 450), 540, 887],
	[Rect2(84, 631, 530, 529), Vector2(397, 1143), 520, 195],
]
const JUMP_TRANSITIONS := [
	[Rect2(70, 58, 753, 806), Vector2(590, 740), 710, 382],
	[Rect2(1078, 80, 615, 670), Vector2(1407, 731), 665, 1204],
]
const PORCH_POSES := [
	[Rect2(59, 10, 534, 567), Vector2(370, 558), 487, 255],
	[Rect2(776, 7, 372, 571), Vector2(956, 560), 492, 843],
	[Rect2(142, 623, 415, 518), Vector2(341, 1123), 490, 222],
	[Rect2(769, 613, 397, 548), Vector2(959, 1144), 509, 902],
]
const PORCH_HANDOFF := [[Rect2(306, 11, 705, 1184), Vector2(724, 1172), 979, 493]]
const PORCH_EMPTY_POSES := [
	[Rect2(148, 55, 664, 795), Vector2(560, 842), 771, 350],
	[Rect2(1014, 48, 552, 816), Vector2(1337, 842), 778, 1160],
]

static var run_poses: Array[Dictionary] = []
static var contact_poses: Array[Dictionary] = []
static var jump_poses: Array[Dictionary] = []
static var jump_transitions: Array[Dictionary] = []
static var porch_poses: Array[Dictionary] = []
static var porch_handoff: Array[Dictionary] = []
static var porch_empty: Array[Dictionary] = []
static var pole: AtlasTexture

static func steps(spent: bool) -> Array[Dictionary]:
	if run_poses.is_empty(): run_poses = _frames(RUN, RUN_POSES)
	return run_poses.slice(3, 5) if spent else run_poses.slice(0, 3)

static func contact(bite: bool) -> Dictionary:
	if contact_poses.is_empty():
		contact_poses = _frames(CONTACT, CONTACT_POSES)
		contact_poses.append_array(_frames(MintZombieVisuals.FIELD_MEAL, [
			[Rect2(599, 517, 335, 496), Vector2(681, 990), 546, 701]]))
	return contact_poses[int(bite)]

static func stride(spent: bool, distance: float) -> Dictionary:
	if run_poses.is_empty(): run_poses = _frames(RUN, RUN_POSES)
	var step := floori(distance / STEP)
	if spent: return run_poses[3 + step % 2]
	return run_poses[GAIT[step % GAIT.size()]]

static func vault(progress: float) -> Dictionary:
	if jump_poses.is_empty(): jump_poses = _frames(JUMP, JUMP_POSES)
	if jump_transitions.is_empty(): jump_transitions = _frames(TRANSITIONS, JUMP_TRANSITIONS)
	if progress < 0.18: return jump_poses[0]
	if progress < 0.33: return jump_transitions[0]
	if progress < RELEASE: return jump_poses[1]
	return jump_transitions[1] if progress < 0.79 else jump_poses[2]

static func doorstep(spent: bool) -> Array[Dictionary]:
	if porch_poses.is_empty(): porch_poses = _frames(PORCH, PORCH_POSES)
	if spent:
		if porch_empty.is_empty(): porch_empty = _frames(PORCH_EMPTY, PORCH_EMPTY_POSES)
		return [stride(true, 14.0), porch_empty[0], porch_poses[3], porch_empty[1]]
	if porch_handoff.is_empty(): porch_handoff = _frames(PORCH_TURN, PORCH_HANDOFF)
	return [stride(false, 14.0), porch_poses[0], porch_handoff[0], porch_poses[1]]

static func dropped_pole() -> Texture2D:
	if pole == null: pole = _patch(JUMP, Rect2(719, 622, 518, 552))
	return pole

static func _frames(sheet: Texture2D, definitions: Array) -> Array[Dictionary]:
	var frames: Array[Dictionary] = []
	for row: Array in definitions:
		var texture := _patch(sheet, row[0])
		var source_origin: Vector2 = row[1]
		frames.append({"texture": texture, "origin": source_origin - texture.region.position,
			"span": row[2], "shoe": float(row[3]) - source_origin.x})
	return frames

static func _patch(sheet: Texture2D, crop: Rect2) -> AtlasTexture:
	var texture := AtlasTexture.new()
	texture.atlas = sheet
	texture.region = crop
	texture.filter_clip = true
	return texture
