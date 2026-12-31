extends Node2D
class_name MintWalkerPuppetRig
## True multi-part rigid-body 2D skeletal puppet for the entire ordinary zombie family:
## normal, conehead (intact/damaged), buckethead (intact/damaged), and 3 miner helpers.
## Units: 1000 per standing height (origin at turf between boots), matching StreetRig.

const SkinKit := preload("res://scripts/ui/painted_skin.gd")
const BASE := "res://assets/combat/walker_puppet/"
const TEX_HEAD_WALK := preload("res://assets/combat/walker_puppet/head_walk.png")
const TEX_HEAD_BITE := preload("res://assets/combat/walker_puppet/head_bite.png")
const TEX_HEAD_CLOSED := preload("res://assets/combat/walker_puppet/head_closed.png")
const TEX_TORSO := preload("res://assets/combat/walker_puppet/torso.png")

const TEX_UARM_NEAR := preload("res://assets/combat/walker_puppet/upper_arm_near.png")
const TEX_FARM_NEAR := preload("res://assets/combat/walker_puppet/forearm_near.png")
const TEX_UARM_FAR := preload("res://assets/combat/walker_puppet/upper_arm_far.png")
const TEX_FARM_FAR := preload("res://assets/combat/walker_puppet/forearm_far.png")

const TEX_HAND_WALK_NEAR := preload("res://assets/combat/walker_puppet/hand_walk_near.png")
const TEX_HAND_WALK_FAR := preload("res://assets/combat/walker_puppet/hand_walk_far.png")
const TEX_HAND_EAT_PALM := preload("res://assets/combat/walker_puppet/hand_eat_palm.png")
const TEX_HAND_EAT_GRAB := preload("res://assets/combat/walker_puppet/hand_eat_grab.png")
const TEX_HAND_GRIP_FINGERS := preload("res://assets/combat/walker_puppet/hand_grip_fingers.png")

const TEX_THIGH_FULL := preload("res://assets/combat/walker_puppet/thigh_full.png")
const TEX_SHIN_FULL := preload("res://assets/combat/walker_puppet/shin_full.png")
const TEX_SHOE_BACK := preload("res://assets/combat/walker_puppet/shoe_back.png")

const TEX_THIGH_TORN := preload("res://assets/combat/walker_puppet/thigh_torn.png")
const TEX_SHIN_TORN := preload("res://assets/combat/walker_puppet/shin_torn.png")
const TEX_SHOE_FRONT := preload("res://assets/combat/walker_puppet/shoe_front.png")

const TEX_HAT_CONE := preload("res://assets/combat/walker_puppet/hat_cone.png")
const TEX_HAT_CONE_DMG := preload("res://assets/combat/walker_puppet/hat_cone_damaged.png")
const TEX_HAT_BUCKET := preload("res://assets/combat/walker_puppet/hat_bucket.png")
const TEX_HAT_BUCKET_DMG := preload("res://assets/combat/walker_puppet/hat_bucket_damaged.png")
const TEX_PICKAXE := preload("res://assets/combat/miner_pickaxe_painted.png")

# Master coordinate space (768x1024, standing height 708px, ground origin (425, 956))
const ART_HEIGHT := 708.0
const RIG_SCALE := 1000.0 / ART_HEIGHT

# Exact rest-pose bone vectors in master pixels
const HIP_REST := Vector2(7.0, -306.0)
const NECK_REL := Vector2(-84.0, -206.0)
const SH_NEAR_REL := Vector2(-7.0, -162.0)
const SH_FAR_REL := Vector2(-108.0, -144.0)
const HIP_BACK_REL := Vector2(-20.0, 22.0)
const HIP_FRONT_REL := Vector2(42.0, 18.0)

const THIGH_BACK_LEN := 111.5
const THIGH_BACK_REST_ANG := 1.733
const SHIN_BACK_LEN := 105.0
const SHIN_BACK_REST_ANG := 1.881
# The lowest opaque pixels of the two shoes in their respective ankle
# frames. The painted cuffs do not share a baseline or a common pivot.
const SOLE_BACK := Vector2(6.0, 61.0)
const SOLE_FRONT := Vector2(-19.0, 85.0)

const THIGH_FRONT_LEN := 102.0
const THIGH_FRONT_REST_ANG := 1.551
const SHIN_FRONT_LEN := 121.0
const SHIN_FRONT_REST_ANG := 1.413

const UARM_NEAR_LEN := 113.3
const UARM_NEAR_REST_ANG := 1.721
const FARM_NEAR_LEN := 96.2
const FARM_NEAR_REST_ANG := 1.866

const UARM_FAR_LEN := 102.0
const UARM_FAR_REST_ANG := 1.721
const FARM_FAR_LEN := 84.6
const FARM_FAR_REST_ANG := 1.689

# Natural pointing angles of each hand texture (wrist -> fingertips)
const HAND_WALK_NEAR_ANG := 1.82
const HAND_WALK_FAR_ANG := 1.69
const HAND_EAT_PALM_ANG := -2.64
const HAND_EAT_GRAB_ANG := 3.10
# Coordinates within each painted palm relative to its wrist pivot.
const PALM := Vector2(-49.0, -23.0)
const GRAB := Vector2(-56.0, -6.0)
const LIP := Vector2(-73.0, -2.0)

# Visual root (scaled to 1000-unit StreetRig space)
var rig_root := Skeleton2D.new()

# Back leg (full denim pants)
var leg_back := _joint("FarHip", HIP_REST + HIP_BACK_REL, THIGH_BACK_LEN, THIGH_BACK_REST_ANG)
var thigh_back_sp: Sprite2D
var knee_back := _joint("FarKnee", Vector2.from_angle(THIGH_BACK_REST_ANG) * THIGH_BACK_LEN, SHIN_BACK_LEN, SHIN_BACK_REST_ANG)
var shin_back_sp: Sprite2D
var ankle_back := _joint("FarAnkle", Vector2.from_angle(SHIN_BACK_REST_ANG) * SHIN_BACK_LEN, 61.0, PI / 2.0)
var shoe_back_sp: Sprite2D

# Front leg (torn denim shorts + exposed green knee/shin + bunched cuff)
var leg_front := _joint("NearHip", HIP_REST + HIP_FRONT_REL, THIGH_FRONT_LEN, THIGH_FRONT_REST_ANG)
var thigh_front_sp: Sprite2D
var knee_front := _joint("NearKnee", Vector2.from_angle(THIGH_FRONT_REST_ANG) * THIGH_FRONT_LEN, SHIN_FRONT_LEN, SHIN_FRONT_REST_ANG)
var shin_front_sp: Sprite2D
var ankle_front := _joint("NearAnkle", Vector2.from_angle(SHIN_FRONT_REST_ANG) * SHIN_FRONT_LEN, 85.0, PI / 2.0)
var shoe_front_sp: Sprite2D

# Spine & Torso
var spine := _joint("Spine", HIP_REST, NECK_REL.length(), NECK_REL.angle())
var torso_sp: Sprite2D

# Head & Headgear
var head_bone := _joint("Head", NECK_REL, 160.0, -PI / 2.0)
var head_sp: Sprite2D
var hat_sp: Sprite2D
var bucket_face: Polygon2D
var bucket_bail: Polygon2D

# Far arm (behind torso)
var arm_far := _joint("FarShoulder", HIP_REST + SH_FAR_REL, UARM_FAR_LEN, UARM_FAR_REST_ANG)
var uarm_far_sp: Sprite2D
var elbow_far := _joint("FarElbow", Vector2.from_angle(UARM_FAR_REST_ANG) * UARM_FAR_LEN, FARM_FAR_LEN, FARM_FAR_REST_ANG)
var farm_far_sp: Sprite2D
var wrist_far := _joint("FarWrist", Vector2.from_angle(FARM_FAR_REST_ANG) * FARM_FAR_LEN, 66.0, HAND_WALK_FAR_ANG)
var hand_far_sp: Sprite2D

# Near arm (in front of torso) + optional sandwiched Miner Pickaxe
var arm_near := _joint("NearShoulder", HIP_REST + SH_NEAR_REL, UARM_NEAR_LEN, UARM_NEAR_REST_ANG)
var uarm_near_sp: Sprite2D
var elbow_near := _joint("NearElbow", Vector2.from_angle(UARM_NEAR_REST_ANG) * UARM_NEAR_LEN, FARM_NEAR_LEN, FARM_NEAR_REST_ANG)
var farm_near_sp: Sprite2D
var wrist_near := _joint("NearWrist", Vector2.from_angle(FARM_NEAR_REST_ANG) * FARM_NEAR_LEN, 70.0, HAND_WALK_NEAR_ANG)
var hand_near_sp: Sprite2D
var pick_sp := Sprite2D.new()
var hand_grip_front_sp: Sprite2D

var is_worker := false
var crown_key := ""
var eat_phase := 0.0
var head_pop := false

# Death-fall captured start transforms (in master pixel space under rig_root)
var fall_started := false
var fall_spine_pos := Vector2.ZERO
var fall_spine_rot := 0.0
var fall_head_pos := Vector2.ZERO
var fall_head_rot := 0.0
var fall_ankle_b := Vector2.ZERO
var fall_ankle_f := Vector2.ZERO
var fall_shoe_b_rot := 0.0
var fall_shoe_f_rot := 0.0
var fall_wrist_f := Vector2.ZERO
var fall_wrist_n := Vector2.ZERO
var fall_hand_f := 0.0
var fall_hand_n := 0.0
var fall_head_scale := Vector2.ONE
var fall_pick_pos := Vector2.ZERO
var fall_pick_rot := 0.0
var fall_pick_scale := Vector2.ONE
var fall_pick_released := false

static func hat_texture(key: String) -> Texture2D:
	if key == "conehead": return TEX_HAT_CONE
	if key.begins_with("conehead"): return TEX_HAT_CONE_DMG
	if key == "buckethead": return TEX_HAT_BUCKET
	if key.begins_with("buckethead"): return TEX_HAT_BUCKET_DMG
	return null

# Limbs are separate IK chains. The posed spine supplies their four sockets
# in skeleton space so that neck sway never moves a planted shoe.
static func _joint(label: String, origin: Vector2, length: float, angle: float) -> Bone2D:
	var joint := Bone2D.new()
	joint.name = label
	joint.set_autocalculate_length_and_angle(false)
	joint.set_length(length)
	joint.set_bone_angle(angle)
	joint.position = origin
	joint.rest = joint.transform
	return joint

func _mk_sprite(parent: Node, tex: Texture2D, pivot: Vector2, z: int = 0) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = tex
	sp.centered = false
	sp.offset = -pivot
	sp.z_index = z
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sp.use_parent_material = true
	parent.add_child(sp)
	return sp

func _init() -> void:
	use_parent_material = true
	rig_root.name = "WalkerSkeleton"
	rig_root.scale = Vector2.ONE * RIG_SCALE
	rig_root.use_parent_material = true
	add_child(rig_root)

	# 1. Back leg (behind torso, slightly darker depth tint)
	leg_back.z_index = 0
	leg_back.modulate = Color(0.87, 0.88, 0.92)
	leg_back.use_parent_material = true
	rig_root.add_child(leg_back)
	thigh_back_sp = _mk_sprite(leg_back, TEX_THIGH_FULL, Vector2(54, 38), 1)
	knee_back.z_index = 2
	knee_back.use_parent_material = true
	leg_back.add_child(knee_back)
	shin_back_sp = _mk_sprite(knee_back, TEX_SHIN_FULL, Vector2(94, 38), 1)
	ankle_back.z_index = 0
	ankle_back.use_parent_material = true
	knee_back.add_child(ankle_back)
	shoe_back_sp = _mk_sprite(ankle_back, TEX_SHOE_BACK, Vector2(61, 27), 0)

	# 2. Far arm (behind torso)
	arm_far.z_index = 1
	arm_far.modulate = Color(0.85, 0.83, 0.87)
	arm_far.use_parent_material = true
	rig_root.add_child(arm_far)
	uarm_far_sp = _mk_sprite(arm_far, TEX_UARM_FAR, Vector2(52, 38), 1)
	uarm_far_sp.scale = Vector2.ONE * 0.90
	elbow_far.z_index = 2
	elbow_far.use_parent_material = true
	arm_far.add_child(elbow_far)
	farm_far_sp = _mk_sprite(elbow_far, TEX_FARM_FAR, Vector2(50, 32), 2)
	wrist_far.z_index = 1
	wrist_far.use_parent_material = true
	elbow_far.add_child(wrist_far)
	hand_far_sp = _mk_sprite(wrist_far, TEX_HAND_WALK_FAR, Vector2(50, 24), 0)

	# 3. Front leg (iconic torn denim shorts OVER exposed green knee, bunched cuff OVER front shoe)
	leg_front.z_index = 2
	leg_front.use_parent_material = true
	rig_root.add_child(leg_front)
	thigh_front_sp = _mk_sprite(leg_front, TEX_THIGH_TORN, Vector2(56, 52), 3)
	knee_front.z_index = 2
	knee_front.use_parent_material = true
	leg_front.add_child(knee_front)
	shin_front_sp = _mk_sprite(knee_front, TEX_SHIN_TORN, Vector2(29, 76), 2)
	ankle_front.z_index = 1
	ankle_front.use_parent_material = true
	knee_front.add_child(ankle_front)
	shoe_front_sp = _mk_sprite(ankle_front, TEX_SHOE_FRONT, Vector2(111, 24), 0)

	# 4. Spine & Torso
	spine.z_index = 3
	spine.position = HIP_REST
	spine.use_parent_material = true
	rig_root.add_child(spine)
	torso_sp = _mk_sprite(spine, TEX_TORSO, Vector2(146, 246), 1)

	# 5. Head & Headgear (child of Spine so head nods naturally on top of torso)
	head_bone.z_index = 2
	head_bone.position = NECK_REL
	head_bone.use_parent_material = true
	spine.add_child(head_bone)
	head_sp = _mk_sprite(head_bone, TEX_HEAD_WALK, Vector2(156, 212), 1)
	hat_sp = Sprite2D.new()
	hat_sp.z_index = 2
	hat_sp.visible = false
	hat_sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	hat_sp.use_parent_material = true
	head_bone.add_child(hat_sp)

	# 6. Near arm (in front of torso) + optional Miner Pickaxe sandwiched inside fist
	arm_near.z_index = 5
	arm_near.use_parent_material = true
	rig_root.add_child(arm_near)
	uarm_near_sp = _mk_sprite(arm_near, TEX_UARM_NEAR, Vector2(52, 38), 1)
	elbow_near.z_index = 2
	elbow_near.use_parent_material = true
	arm_near.add_child(elbow_near)
	farm_near_sp = _mk_sprite(elbow_near, TEX_FARM_NEAR, Vector2(74, 33), 2)
	wrist_near.z_index = 1
	wrist_near.use_parent_material = true
	elbow_near.add_child(wrist_near)
	hand_near_sp = _mk_sprite(wrist_near, TEX_HAND_WALK_NEAR, Vector2(56, 25), 0)

	pick_sp.texture = TEX_PICKAXE
	pick_sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	pick_sp.use_parent_material = true
	pick_sp.flip_h = false
	pick_sp.offset = Vector2(-TEX_PICKAXE.get_width() * 0.22, 2.0)
	pick_sp.scale = Vector2.ONE * 0.86
	pick_sp.position = Vector2(-4.0, 42.0)
	pick_sp.rotation = -0.14
	pick_sp.z_index = 1
	pick_sp.visible = false
	wrist_near.add_child(pick_sp)

	hand_grip_front_sp = _mk_sprite(wrist_near, TEX_HAND_GRIP_FINGERS, Vector2(50, -10), 2)
	hand_grip_front_sp.visible = false

func set_variant(crown: String, worker: bool) -> void:
	is_worker = worker
	# The worker brings the far hand forward past the chin. Its near hand
	# stays on the pick. Keep the other walker's support hand behind the chest.
	wrist_far.z_index = 4 if worker else 1
	if not fall_pick_released:
		pick_sp.visible = worker
		hand_grip_front_sp.visible = worker
	if crown != crown_key:
		crown_key = crown
		_apply_hat()

# The intact sprite behind the skull also supplies the whole falling hat.
# Only the near wall, rolled lip and near end of the handle cross the face.
func _bucket_layer() -> Polygon2D:
	var layer := Polygon2D.new()
	layer.position = -TEX_HAT_BUCKET.get_size() * 0.5
	layer.z_index = 2
	layer.use_parent_material = true
	hat_sp.add_child(layer)
	return layer

func _fit_bucket(tex: Texture2D) -> void:
	if bucket_face == null:
		bucket_face = _bucket_layer()
		bucket_bail = _bucket_layer()
		bucket_bail.polygon = PackedVector2Array([
			Vector2(263,224), Vector2(259,254), Vector2(245,285), Vector2(223,320),
			Vector2(196,349), Vector2(149,383), Vector2(78,389), Vector2(40,360),
			Vector2(25,327), Vector2(0,337), Vector2(0,426), Vector2(221,426),
			Vector2(236,347), Vector2(251,325), Vector2(265,300), Vector2(280,265), Vector2(289,224)])
		bucket_bail.uv = bucket_bail.polygon
	var lip := PackedVector2Array([Vector2(0,0), Vector2(0,229), Vector2(19,224), Vector2(25,211), Vector2(42,208)])
	if tex == TEX_HAT_BUCKET:
		lip.append_array(PackedVector2Array([Vector2(70,208), Vector2(104,212), Vector2(145,222),
			Vector2(188,237), Vector2(226,254), Vector2(264,277)]))
	else:
		lip.append_array(PackedVector2Array([Vector2(71,205), Vector2(84,197), Vector2(99,193),
			Vector2(102,209), Vector2(142,216), Vector2(174,228), Vector2(193,224),
			Vector2(208,238), Vector2(219,241), Vector2(266,277)]))
	lip.append_array(PackedVector2Array([Vector2(284,294), Vector2(295,310), Vector2(310,314), Vector2(336,314), Vector2(336,0)]))
	bucket_face.polygon = lip
	bucket_face.uv = lip
	bucket_face.texture = tex
	bucket_bail.texture = tex

func _apply_hat() -> void:
	var tex := hat_texture(crown_key)
	hat_sp.texture = tex
	hat_sp.visible = tex != null
	var bucket := crown_key.begins_with("buckethead")
	hat_sp.z_index = 0 if bucket else 2
	if bucket: _fit_bucket(tex)
	if bucket_face != null:
		bucket_face.visible = bucket
		bucket_bail.visible = bucket
	if tex == null: return
	if crown_key.begins_with("conehead"):
		hat_sp.position = Vector2(-24.0, -210.0)
		hat_sp.scale = Vector2.ONE * 0.61
		hat_sp.rotation = 0.04
	else:
		hat_sp.position = Vector2(-34.0, -140.0)
		hat_sp.scale = Vector2.ONE * 0.80
		hat_sp.rotation = 0.01
	# The last dent shares the torn artwork. Tip the loose shell about the
	# forehead, without moving the head or detaching the band when frozen.
	if crown_key.ends_with("_heavy"):
		var cone := crown_key.begins_with("conehead")
		var brim := Vector2(-12, 61) if cone else Vector2(4, -17)
		var tilt := 0.26 if cone else -0.26
		hat_sp.position += brim - brim.rotated(tilt) + Vector2(0, 5)
		hat_sp.rotation += tilt

func hat_global_position() -> Vector2:
	return hat_sp.global_position if hat_sp.visible else head_bone.to_global(Vector2(-32.0, -180.0))

func hat_global_rotation() -> float:
	return hat_sp.global_rotation

func hat_visual_height(rig_height: float) -> float:
	if hat_sp.texture == null: return 0.0
	return hat_sp.texture.get_height() * hat_sp.scale.y * RIG_SCALE * (rig_height / 1000.0)

func shoulder_rig_pos() -> Vector2:
	return (spine.transform * SH_NEAR_REL) * RIG_SCALE

func tool_rig_pos() -> Vector2:
	return rig_root.transform * (arm_near.transform * elbow_near.transform * wrist_near.position)

func morsel_rig_pos() -> Vector2:
	# Use the solved chain, even for a short plant outside full arm reach.
	if is_worker:
		return rig_root.transform * arm_far.transform * elbow_far.transform * wrist_far.transform * GRAB
	return rig_root.transform * arm_near.transform * elbow_near.transform * wrist_near.transform * PALM

func sole_world(side: int) -> Vector2:
	return ankle_back.to_global(SOLE_BACK) if side == 0 else ankle_front.to_global(SOLE_FRONT)

func _pose_leg(hip_node: Node2D, knee_node: Node2D, ankle_node: Node2D,
		hip_pos: Vector2, ankle_pos: Vector2, shoe_rot: float,
		l1: float, r1: float, l2: float, r2: float) -> void:
	var knee_pos := SkinKit.solve_joint(hip_pos, ankle_pos, l1, l2, 1.0)
	var a1 := (knee_pos - hip_pos).angle()
	var a2 := (ankle_pos - knee_pos).angle()
	hip_node.position = hip_pos
	hip_node.rotation = a1 - r1
	knee_node.position = Vector2(cos(r1), sin(r1)) * l1
	knee_node.rotation = (a2 - r2) - (a1 - r1)
	ankle_node.position = Vector2(cos(r2), sin(r2)) * l2
	ankle_node.rotation = shoe_rot - (a2 - r2)

func _pose_arm(arm_node: Node2D, elbow_node: Node2D, wrist_node: Node2D,
		sh_pos: Vector2, wr_pos: Vector2, hand_world_rot: float,
		l1: float, r1: float, l2: float, r2: float, hand_rest_ang: float) -> void:
	var el_pos := SkinKit.solve_joint(sh_pos, wr_pos, l1, l2, -1.0)
	var a1 := (el_pos - sh_pos).angle()
	var a2 := (wr_pos - el_pos).angle()
	arm_node.position = sh_pos
	arm_node.rotation = a1 - r1
	elbow_node.position = Vector2(cos(r1), sin(r1)) * l1
	elbow_node.rotation = (a2 - r2) - (a1 - r1)
	wrist_node.position = Vector2(cos(r2), sin(r2)) * l2
	wrist_node.rotation = (hand_world_rot - hand_rest_ang) - (a2 - r2)

func _set_hand_near_mode(eating_palm: bool, worker_grip: bool) -> void:
	if worker_grip:
		if hand_near_sp.texture != TEX_HAND_WALK_FAR:
			hand_near_sp.texture = TEX_HAND_WALK_FAR
			hand_near_sp.offset = -Vector2(50, 24)
		return
	if eating_palm:
		if hand_near_sp.texture != TEX_HAND_EAT_PALM:
			hand_near_sp.texture = TEX_HAND_EAT_PALM
			hand_near_sp.offset = -Vector2(103, 86)
	else:
		if hand_near_sp.texture != TEX_HAND_WALK_NEAR:
			hand_near_sp.texture = TEX_HAND_WALK_NEAR
			hand_near_sp.offset = -Vector2(56, 25)

func _set_hand_far_mode(eating_grab: bool) -> void:
	if eating_grab:
		if hand_far_sp.texture != TEX_HAND_EAT_GRAB:
			hand_far_sp.texture = TEX_HAND_EAT_GRAB
			hand_far_sp.offset = -Vector2(108, 55)
	else:
		if hand_far_sp.texture != TEX_HAND_WALK_FAR:
			hand_far_sp.texture = TEX_HAND_WALK_FAR
			hand_far_sp.offset = -Vector2(50, 24)

func _set_mouth_state(opening: float, reach: float) -> void:
	var target_tex: Texture2D = TEX_HEAD_WALK
	if reach > 0.18:
		if opening > 0.48:
			target_tex = TEX_HEAD_BITE
		elif opening < 0.24:
			target_tex = TEX_HEAD_CLOSED
	if head_sp.texture != target_tex:
		head_sp.texture = target_tex

# A real support phase moves exactly as far as the walker, in reverse.
# Convert the gait's thousandths of height once, then solve from the sole up.
# Rock each shoe around its own contact patch instead of the ankle center.
static func _ankle(sole: Vector3, neutral: float, contact: Vector2, roll: float) -> Vector2:
	var planted := Vector2(neutral + (sole.x - 36.0) / RIG_SCALE, sole.y / RIG_SCALE)
	return planted + Vector2(contact.x, 0.0) - contact.rotated(roll)

# The IK solver cannot reach a distant step by lengthening the shins.
# Lower the pelvis just enough for the extended leg to keep a small knee bend.
static func _hip_floor(hip: Vector2, ankle: Vector2, reach: float) -> float:
	var dx := hip.x - ankle.x
	return ankle.y - sqrt(maxf(0.0, reach * reach - dx * dx)) - hip.y

func update_pose(gait, meal, hit: float, suspended: float, sway: float, lower_tool: float, biting: bool, dt: float) -> void:
	if fall_started: return
	var g_stride: float = gait.stride
	var g_contact: float = gait.contact
	var g_breath: float = gait.breath
	var g_swing: float = gait.swing
	var step: float = sin(TAU * g_stride) * (1.0 - g_contact)
	var reach: float = meal.reach
	var pluck: float = meal.pluck
	var lift: float = meal.lift
	var chew: float = meal.chew
	var clench: float = meal.clench
	var lean: float = reach * pluck * (1.0 - lift)

	# Pelvis is lowest at double support, rising over the loaded leg.
	var bob := 15.0 - 10.0 * step * step + g_contact * (4.0 + 10.0 * lean + 4.0 * chew)
	var hip_pos := HIP_REST + Vector2(-14.0 * clench * reach - 7.0 * lean, bob)
	var torso_rot: float = -0.045 - 0.085 * lean + 0.11 * hit + 0.032 * step + g_breath * 1.4
	if suspended > 0.01:
		torso_rot = lerpf(torso_rot, sway * 0.0028, suspended)
	var sole_b: Vector3 = gait.sole(0, 0.0)
	var sole_f: Vector3 = gait.sole(1, 0.0)
	var shoe_b_rot := sole_b.z * 0.85
	var shoe_f_rot := sole_f.z * 0.85
	var ankle_b := _ankle(sole_b, -13.0, SOLE_BACK, shoe_b_rot)
	var ankle_f := _ankle(sole_f, 35.0, SOLE_FRONT, shoe_f_rot)
	if suspended > 0.01:
		var hang_b := Vector2(-46.0 + sway * 0.65, -42.0 + sway * 0.22)
		var hang_f := Vector2(68.0 + sway * 0.72, -56.0 - sway * 0.25)
		ankle_b = ankle_b.lerp(hang_b, suspended)
		ankle_f = ankle_f.lerp(hang_f, suspended)
		shoe_b_rot = lerpf(shoe_b_rot, 0.26, suspended)
		shoe_f_rot = lerpf(shoe_f_rot, -0.22, suspended)

	var back_socket := HIP_BACK_REL.rotated(torso_rot)
	var front_socket := HIP_FRONT_REL.rotated(torso_rot)
	var lower := maxf(_hip_floor(hip_pos + back_socket, ankle_b, (THIGH_BACK_LEN + SHIN_BACK_LEN) * 0.989),
			_hip_floor(hip_pos + front_socket, ankle_f, (THIGH_FRONT_LEN + SHIN_FRONT_LEN) * 0.989))
	hip_pos.y += maxf(lower, 0.0)
	spine.position = hip_pos
	spine.rotation = torso_rot
	var hip_back_pos := hip_pos + back_socket
	var hip_front_pos := hip_pos + front_socket

	# 2. Head nod & chewing squash/tilt
	head_bone.position = NECK_REL
	var head_rot: float = -torso_rot * 0.55 - 0.10 * lean + 0.08 * hit + 0.095 * chew - 0.065 * clench * reach
	head_rot += sin(TAU * g_stride - 0.8) * 0.035 * (1.0 - g_contact)
	head_bone.rotation = head_rot
	# Subtle comic chomp squash when biting shut
	var chomp_sq := 1.0 - 0.045 * chew
	head_bone.scale = Vector2(1.0 + 0.03 * chew, chomp_sq)
	var opening := lerpf(0.42, float(meal.opening), reach)
	_set_mouth_state(opening, reach)

	_pose_leg(leg_back, knee_back, ankle_back, hip_back_pos, ankle_b, shoe_b_rot,
		THIGH_BACK_LEN, THIGH_BACK_REST_ANG, SHIN_BACK_LEN, SHIN_BACK_REST_ANG)
	_pose_leg(leg_front, knee_front, ankle_front, hip_front_pos, ankle_f, shoe_f_rot,
		THIGH_FRONT_LEN, THIGH_FRONT_REST_ANG, SHIN_FRONT_LEN, SHIN_FRONT_REST_ANG)

	# 4. Arms & Hands (Smooth hanging walk -> Continuous arm raise -> Palm-facing-camera eating!)
	var sh_near_pos := spine.transform * SH_NEAR_REL
	var sh_far_pos := spine.transform * SH_FAR_REL
	var mouth_master := (spine.transform * head_bone.transform) * LIP

	# Rest hanging wrist positions with lazy opposite-phase zombie swing
	var arm_sw: float = g_swing * 0.52 * (1.0 - reach)
	var idle_wrist_near := sh_near_pos + Vector2(-44.0 - arm_sw, 198.0 - absf(arm_sw) * 0.18)
	var idle_wrist_far := sh_far_pos + Vector2(-28.0 + arm_sw * 0.9, 178.0 - absf(arm_sw) * 0.16)

	if suspended > 0.01:
		idle_wrist_near = idle_wrist_near.lerp(sh_near_pos + Vector2(-110.0 - sway * 0.55, 85.0 + sway * 0.3), suspended)
		idle_wrist_far = idle_wrist_far.lerp(sh_far_pos + Vector2(-135.0 - sway * 0.65, 55.0 + sway * 0.35), suspended)

	# The pick occupies a worker's near hand. Its free hand needs the full
	# trip to the mouth, while the ordinary walker's far hand only steadies the bite.
	var pickup: Vector2 = (meal.pickup / RIG_SCALE).clamp(Vector2(-290, -430), Vector2(-145, -210))
	var bite := mouth_master + Vector2(-9.0, 5.0)
	var far_lift := lift if is_worker else clampf(lift * 0.66 + 0.08 * pluck, 0.0, 1.0)
	var far_is_eat := reach > 0.32
	_set_hand_far_mode(far_is_eat)
	# Turn the palm upwards before closing the elbow. This avoids folding
	# the wrist into the shoulder as the worker lowers its empty hand.
	var far_angle := lerpf(HAND_WALK_FAR_ANG + arm_sw * 0.005,
			3.05 + (1.0 if is_worker else 0.55) * far_lift, reach)
	var far_rest := HAND_EAT_GRAB_ANG if far_is_eat else HAND_WALK_FAR_ANG
	var far_grip := pickup.lerp(bite, far_lift) + Vector2(-28, -8) * sin(far_lift * PI)
	var far_target := far_grip - GRAB.rotated(far_angle - HAND_EAT_GRAB_ANG)
	var wr_far := idle_wrist_far.lerp(far_target, reach)
	_pose_arm(arm_far, elbow_far, wrist_far, sh_far_pos, wr_far, far_angle,
		UARM_FAR_LEN, UARM_FAR_REST_ANG, FARM_FAR_LEN, FARM_FAR_REST_ANG, far_rest)

	# Apply Near Arm (Worker keeps pickaxe gripped & tucks it aside while eating; standard walkers eat palm-facing-camera!)
	if is_worker:
		_set_hand_near_mode(false, true)
		var tuck := smoothstep(0.0, 1.0, lower_tool)
		var walk_pick_wr := sh_near_pos + Vector2(-72.0 - arm_sw * 0.35, 165.0)
		var tuck_pick_wr := sh_near_pos + Vector2(62.0, 162.0)
		var wr_near := walk_pick_wr.lerp(tuck_pick_wr, tuck)
		var pick_ang := lerpf(1.74 - arm_sw * 0.003, 0.72, tuck)
		_pose_arm(arm_near, elbow_near, wrist_near, sh_near_pos, wr_near, pick_ang,
			UARM_NEAR_LEN, UARM_NEAR_REST_ANG, FARM_NEAR_LEN, FARM_NEAR_REST_ANG, HAND_WALK_FAR_ANG)
	else:
		var show_palm := reach > 0.36
		_set_hand_near_mode(show_palm, false)
		var near_rest := HAND_EAT_PALM_ANG if show_palm else HAND_WALK_NEAR_ANG
		var hand_turn := smoothstep(0.0, 0.87, reach)
		var near_angle := lerp_angle(HAND_WALK_NEAR_ANG - arm_sw * 0.005,
				lerpf(-2.95, -2.28, lift) + 0.10 * chew, hand_turn)
		# Follow the palm, not the wrist, on an arc with a little clearance
		# at the lips. The rotation affects the grip before the IK solve.
		var grasp := pickup.lerp(bite, lift) + Vector2(-31, -15) * sin(lift * PI)
		var target := grasp - PALM.rotated(near_angle - HAND_EAT_PALM_ANG)
		var wr_near := idle_wrist_near.lerp(target, reach)
		_pose_arm(arm_near, elbow_near, wrist_near, sh_near_pos, wr_near, near_angle,
			UARM_NEAR_LEN, UARM_NEAR_REST_ANG, FARM_NEAR_LEN, FARM_NEAR_REST_ANG, near_rest)

	# Keep eat_phase advancing smoothly when biting for subtle life
	if biting:
		eat_phase = fposmod(eat_phase + dt * 0.004, TAU)

func begin_fall(pop_head: bool = false) -> void:
	if fall_started: return
	fall_started = true
	head_pop = pop_head
	fall_spine_pos = spine.position
	fall_spine_rot = spine.rotation
	fall_head_pos = spine.transform * head_bone.position
	fall_head_rot = spine.rotation + head_bone.rotation
	fall_head_scale = head_bone.scale
	# Reparent head_bone to rig_root if popping off so it tumbles independently!
	if head_pop:
		head_bone.reparent(rig_root, false)
		head_bone.position = fall_head_pos
		head_bone.rotation = fall_head_rot
		head_bone.z_index = 8
	fall_ankle_b = leg_back.transform * (knee_back.transform * ankle_back.position)
	fall_ankle_f = leg_front.transform * (knee_front.transform * ankle_front.position)
	fall_shoe_b_rot = leg_back.rotation + knee_back.rotation + ankle_back.rotation
	fall_shoe_f_rot = leg_front.rotation + knee_front.rotation + ankle_front.rotation
	fall_wrist_f = arm_far.transform * (elbow_far.transform * wrist_far.position)
	fall_wrist_n = arm_near.transform * (elbow_near.transform * wrist_near.position)
	fall_hand_f = arm_far.rotation + elbow_far.rotation + wrist_far.rotation
	fall_hand_n = arm_near.rotation + elbow_near.rotation + wrist_near.rotation
	fall_hand_f += HAND_EAT_GRAB_ANG if hand_far_sp.texture == TEX_HAND_EAT_GRAB else HAND_WALK_FAR_ANG
	fall_hand_n += HAND_WALK_FAR_ANG if is_worker else (
			HAND_EAT_PALM_ANG if hand_near_sp.texture == TEX_HAND_EAT_PALM else HAND_WALK_NEAR_ANG)
	if is_worker and pick_sp.visible:
		fall_pick_released = true
		var pick_tr := rig_root.global_transform.affine_inverse() * pick_sp.global_transform
		pick_sp.reparent(rig_root, false)
		pick_sp.position = pick_tr.origin
		pick_sp.rotation = pick_tr.get_rotation()
		pick_sp.scale = pick_tr.get_scale()
		pick_sp.z_index = 0
		fall_pick_pos = pick_sp.position
		fall_pick_rot = pick_sp.rotation
		fall_pick_scale = pick_sp.scale
		hand_grip_front_sp.hide()

func fall(age: float) -> void:
	if not fall_started: begin_fall(false)
	var recoil := smoothstep(0.0, 126.0, age)
	var sink := smoothstep(36.0, 260.0, age)
	var bounce := sin(PI * smoothstep(260.0, 368.0, age))

	# Collapsing backward onto the lawn
	spine.position = fall_spine_pos.lerp(Vector2(150.0, -72.0), sink) + Vector2(18.0 * recoil, -16.0 * bounce)
	spine.rotation = lerpf(fall_spine_rot, 0.52, recoil) + 0.88 * sink - 0.08 * bounce

	if head_pop:
		# Classic PvZ popping head tumbling forward onto the grass!
		var air := clampf(age / 310.0, 0.0, 1.0)
		var settle := clampf(inverse_lerp(310.0, 440.0, age), 0.0, 1.0)
		var arc := sin(PI * air)
		var hop := sin(PI * settle) if settle < 1.0 else 0.0
		var ground_y := -82.0
		head_bone.position = Vector2(
			fall_head_pos.x - 120.0 * air - 28.0 * settle,
			lerpf(fall_head_pos.y, ground_y, air * air) - 42.0 * arc - 14.0 * hop
		)
		head_bone.rotation = lerpf(fall_head_rot, -1.65, air) - 0.35 * settle
	else:
		head_bone.rotation = lerpf(fall_head_rot - fall_spine_rot, -0.18, recoil) - 0.22 * sink + 0.05 * bounce
	head_bone.scale = fall_head_scale.lerp(Vector2.ONE, recoil)
	if age > 50.0:
		head_sp.texture = TEX_HEAD_WALK

	var hip_b := spine.transform * HIP_BACK_REL
	var hip_f := spine.transform * HIP_FRONT_REL
	var slide_b := smoothstep(15.0, 240.0, age)
	var slide_f := smoothstep(40.0, 255.0, age)
	var ab := fall_ankle_b.lerp(Vector2(-115.0, -48.0), slide_b)
	var af := fall_ankle_f.lerp(Vector2(-30.0, -46.0), slide_f)
	_pose_leg(leg_back, knee_back, ankle_back, hip_b, ab, lerpf(fall_shoe_b_rot, 0.55, slide_b),
		THIGH_BACK_LEN, THIGH_BACK_REST_ANG, SHIN_BACK_LEN, SHIN_BACK_REST_ANG)
	_pose_leg(leg_front, knee_front, ankle_front, hip_f, af, lerpf(fall_shoe_f_rot, 0.32, slide_f),
		THIGH_FRONT_LEN, THIGH_FRONT_REST_ANG, SHIN_FRONT_LEN, SHIN_FRONT_REST_ANG)

	var sh_f := spine.transform * SH_FAR_REL
	var sh_n := spine.transform * SH_NEAR_REL
	var wf := fall_wrist_f.lerp(Vector2(-105.0, -340.0), recoil).lerp(Vector2(-45.0, -85.0), sink)
	var wn := fall_wrist_n.lerp(Vector2(175.0, -240.0), recoil).lerp(Vector2(290.0, -55.0), sink)
	if age > 65.0:
		_set_hand_far_mode(false)
		_set_hand_near_mode(false, false)
	var far_rest := HAND_EAT_GRAB_ANG if hand_far_sp.texture == TEX_HAND_EAT_GRAB else HAND_WALK_FAR_ANG
	var near_rest := HAND_WALK_FAR_ANG if hand_near_sp.texture == TEX_HAND_WALK_FAR else (
			HAND_EAT_PALM_ANG if hand_near_sp.texture == TEX_HAND_EAT_PALM else HAND_WALK_NEAR_ANG)
	_pose_arm(arm_far, elbow_far, wrist_far, sh_f, wf, lerp_angle(fall_hand_f, lerpf(1.69, 0.85, sink), recoil),
		UARM_FAR_LEN, UARM_FAR_REST_ANG, FARM_FAR_LEN, FARM_FAR_REST_ANG, far_rest)
	_pose_arm(arm_near, elbow_near, wrist_near, sh_n, wn, lerp_angle(fall_hand_n, lerpf(1.82, -0.35, sink), recoil),
		UARM_NEAR_LEN, UARM_NEAR_REST_ANG, FARM_NEAR_LEN, FARM_NEAR_REST_ANG, near_rest)

	if fall_pick_released:
		var t := smoothstep(14.0, 260.0, age)
		var hop := sin(PI * t) * 48.0
		pick_sp.position = fall_pick_pos.lerp(Vector2(295.0, -34.0), t) - Vector2(0.0, hop)
		pick_sp.rotation = lerp_angle(fall_pick_rot, -0.85, t)
		pick_sp.scale = fall_pick_scale
