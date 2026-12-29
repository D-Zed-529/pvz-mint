extends RefCounted
## One closed hand, one tool. Artists register both using the two anchor
## constants already measured by the street rig; no copy of an open palm remains.
const Profiles := preload("res://scripts/ui/street_profiles.gd")
const PICK := preload("res://assets/combat/worker_pick_rig.svg")
const FIST := preload("res://assets/combat/worker_fist_rig.svg")
const PREVIEW := "res://assets/combat/worker_portraits_rig.png"
const WRIST := Vector2(282,155)
const CEL := Vector2(260,334)
const KEYS := ["normal","conehead","buckethead","conehead_damaged","buckethead_damaged"]
static var thumbs: Dictionary = {}

static func attach(hand: Sprite2D, tool: Sprite2D) -> void:
	hand.texture = FIST
	hand.region_enabled = false
	hand.offset = FIST.get_size() * 0.5 - WRIST
	if tool.get_parent()!=hand: tool.reparent(hand, false)
	tool.texture = PICK
	tool.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	tool.position = Vector2.ZERO
	tool.rotation = 0.0
	tool.scale = Vector2.ONE * (float(Profiles.TOOL.scale) / 0.51)
	tool.position = Vector2(Profiles.TOOL.grip) - Vector2(Profiles.TOOL.pivot) * tool.scale.x
	tool.show_behind_parent = true
	tool.z_index = 0
	tool.show()

static func tilt(lower: float, breath: float) -> float:
	return lerpf(-0.28,-3.02,smoothstep(0.0,1.0,lower)) + breath * 0.35

static func wrist_for(socket: Vector2, angle: float) -> Vector2:
	return socket - (Vector2(Profiles.TOOL.grip) * 0.51).rotated(angle)

static func portrait(key: String) -> Texture2D:
	var index := KEYS.find(key)
	if index < 0 or not ResourceLoader.exists(PREVIEW): return null
	if not thumbs.has(key):
		var sub := AtlasTexture.new()
		sub.atlas = load(PREVIEW)
		sub.region = Rect2(Vector2(index * CEL.x,0),CEL)
		sub.filter_clip = true
		thumbs[key] = sub
	return thumbs[key]
