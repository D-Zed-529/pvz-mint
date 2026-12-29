extends Node2D
## Reusable single-master 2D skin. All anatomy comes from the corrected master;
## neither the head nor the neck is pasted onto a moving frame.
const TEX := preload("res://assets/combat/football_bare_master.png")
const HELMET_TEX := preload("res://assets/combat/football_helmet_master.png")
const SkinKit := preload("res://scripts/ui/painted_skin.gd")
const SOURCE := Vector2(1319, 1193)
const GROUND := Vector2(780, 1153)
const ART_HEIGHT := 1125.0
# name, parent, joint, segment endpoint, allowed falloff radius (master pixels)
const JOINTS := [
	["Hip", -1, Vector2(761,747), Vector2(767,620), 157.0],
	["Torso", 0, Vector2(767,620), Vector2(735,454), 178.0],
	["Neck", 1, Vector2(687,452), Vector2(674,382), 66.0],
	["Head", 2, Vector2(674,382), Vector2(573,186), 178.0],
	["FarArm", 1, Vector2(520,477), Vector2(361,506), 101.0],
	["FarForearm", 4, Vector2(361,506), Vector2(175,499), 48.0],
	["FarGlove", 5, Vector2(175,499), Vector2(99,367), 93.0],
	["NearArm", 1, Vector2(945,438), Vector2(960,616), 136.0],
	["NearForearm", 7, Vector2(960,616), Vector2(855,686), 63.0],
	["NearGlove", 8, Vector2(855,686), Vector2(758,698), 88.0],
	["ForwardThigh", 0, Vector2(700,765), Vector2(571,876), 100.0],
	["ForwardShin", 10, Vector2(571,876), Vector2(577,1020), 79.0],
	["ForwardShoe", 11, Vector2(577,1020), Vector2(485,1101), 84.0],
	["RearThigh", 0, Vector2(848,746), Vector2(891,902), 155.0],
	["RearShin", 13, Vector2(891,902), Vector2(1020,1029), 146.0],
	["RearShoe", 14, Vector2(1020,1029), Vector2(1009,1114), 101.0],
	["Jaw", 3, Vector2(627,377), Vector2(543,410), 39.0],
]
const LEGS := [[10, 11, 12], [13, 14, 15]]
var joints: Array[Bone2D] = []
var skeleton := Skeleton2D.new()
var mesh := Polygon2D.new()
# Cleat landmarks and helmet center on the two matched master canvases.
const SOLES := [Vector2(508,1154), Vector2(1006,1169)]
const HELMET := Vector2(605,187)
const STEP := 64.0
const Gait := preload("res://scripts/ui/street_gait.gd")
var previous_travel := 0.0
var run := 0.0
var stride := 0.0
var start_phase := 0.0
var brace := 0.0
var drive := 0.0
var last_time := -1.0
var fall_angles := PackedFloat32Array()
var fall_heel := Vector2.ZERO

static var binding: Dictionary = {}

func _ready() -> void:
	skeleton.name = "FootballSkeleton"
	add_child(skeleton)
	joints = SkinKit.joints_for(skeleton,JOINTS,GROUND)
	add_child(mesh)
	if binding.is_empty():
		binding = SkinKit.tessellate(JOINTS,_group,SOURCE,GROUND,TEX.get_size(),Vector2i(35,32))
		_blend_collar()
	SkinKit.attach(mesh,skeleton,joints,TEX,binding)

static func _blend_collar() -> void:
	# The left edge of the faceguard meets the outstretched sleeve. Blend
	# across the collar over four grid rows instead of switching bones mid-cell.
	for index in binding.vertices.size():
		var p: Vector2 = binding.vertices[index] + GROUND
		if p.x < 315.0 or p.x > 555.0 or p.y < 330.0 or p.y > 535.0: continue
		var face := smoothstep(311.0, 377.0, p.x) * (1.0 - smoothstep(330.0, 524.0, p.y))
		var jaw := smoothstep(422.0, 542.0, p.x) * (1.0 - smoothstep(415.0, 460.0, p.y)) * smoothstep(340.0, 390.0, p.y)
		for weights: PackedFloat32Array in binding.weights: weights[index] = 0.0
		binding.weights[3][index] = face * (1.0 - jaw)
		binding.weights[16][index] = face * jaw
		binding.weights[4][index] = 1.0 - face

static func _group(p: Vector2) -> Array:
	# Hand/shoulder groups are excluded from the face, and jaw/mouth art stays in one plane.
	if p.x > 350.0 and p.x < 645.0 and p.y >= 348.0 and p.y < 450.0: return [2,3,16]
	if p.y < 348 and p.x > 350.0 and p.x < 794.0: return [3]
	if p.x < 345.0: return [4,5,6]
	if p.x < 574.0 and p.y > 390.0 and p.y < 634.0: return [1,4,5]
	if p.x >= 801.0 and p.y > 340.0 and p.y < 645.0: return [1,7,8]
	if p.x > 670.0 and p.y >= 610.0 and p.y < 755.0: return [0,1,8,9]
	if p.y > 1080.0: return [12] if p.x < 745.0 else [15]
	if p.y >= 755.0:
		return [0,10,11,12] if p.x < lerpf(781.0,725.0,clampf((p.y-760.0)/370.0,0.0,1.0)) else [0,13,14,15]
	if p.x > 463.0 and p.x < 790.0 and p.y < 472.0: return [1,2,3]
	return [0,1,4,7]

func set_helmeted(helmeted: bool) -> void:
	var target: Texture2D = HELMET_TEX if helmeted else TEX
	if mesh.texture != target:
		mesh.texture = target

func helmet_world() -> Vector2:
	return joints[3].to_global(HELMET - JOINTS[3][2])

func sole_world(side: int) -> Vector2:
	var shoe: int = LEGS[side][2]
	return joints[shoe].to_global(SOLES[side] - JOINTS[shoe][2])

func _step(side: int) -> void:
	var cycle := fposmod(stride + 0.5 * side, 1.0)
	var swing := maxf(0.0, cycle * 2.0 - 1.0)
	var air := Gait.flight(swing)
	var along := cycle * 2.0 if cycle < 0.5 else 1.0 - air.x
	var lift := air.y * (1.0 - brace)
	var roll := (0.12 + 0.10*run) * air.z * (1.0 - brace)
	var leg: Array = LEGS[side]
	var thigh := joints[leg[0]]
	var shin := joints[leg[1]]
	var boot := joints[leg[2]]
	# The forward shoe holds for half the stride. Travel is already in the
	# master's units, so moving it back the same distance cancels world motion.
	var planted := Vector2(SOLES[side].x - GROUND.x, 0.0)
	planted.x += lerpf(-STEP, STEP, along) - (25.0 if side else 0.0)
	planted.y -= (35.0 + 20.0*run) * lift
	var ankle := planted - Vector2(SOLES[side] - JOINTS[leg[2]][2]).rotated(roll)
	var socket := joints[0].transform * thigh.position
	var knee := SkinKit.solve_joint(socket, ankle, thigh.length, shin.length, 1.0)
	thigh.rotation = (knee - socket).angle() - thigh.get_bone_angle()
	shin.rotation = (ankle - knee).angle() - shin.get_bone_angle() - thigh.rotation
	boot.rotation = roll - thigh.rotation - shin.rotation

func draw_pose(travel: float, bite_phase: float, striking: bool, hand: int, frozen: bool,
		now := 0.0, hit := 0.0, since_bite := INF, approaching := false) -> void:
	var dt := 180.0 if last_time < 0.0 else clampf(now - last_time, 0.0, 180.0)
	last_time = now
	var distance := absf(travel - previous_travel)
	previous_travel = travel
	if frozen: return
	if dt > 0.0: run = Gait.pace(run, dt, distance / (dt * absf(scale.x)))
	for part: Bone2D in joints: part.apply_rest()
	var eating := bite_phase >= 0.0
	brace = move_toward(brace, float(eating and not approaching), dt / 160.0)
	var windup := smoothstep(0.55, 0.99, bite_phase) if eating else 0.0
	var follow := 1.0 - smoothstep(48.0, 352.0, since_bite)
	drive = move_toward(drive, maxf(windup, follow), dt / 140.0)
	stride = fposmod(start_phase + travel / (4.0 * STEP * absf(scale.x)), 1.0)
	var step := sin(TAU * stride) * (1.0 - brace)
	# Plant the cleats even on impact. Transfer weight through the torso,
	# then close the face guard and glove on the actual damage cue.
	joints[0].position.y += 8.0 - (6.0 + 6.0*run) * step * step + 7.0 * drive
	joints[1].rotation = 0.046 * step - 0.018*run * (1.0 - brace) - 0.145 * drive + 0.09 * hit
	joints[2].rotation = -0.027 * step - 0.053 * drive + 0.026 * hit
	joints[3].rotation = -0.055 * step + 0.088 * drive - 0.047 * hit
	var accent := 0.025 if hand == 1 else -0.025
	joints[4].rotation = 0.24 + step * (0.091 + 0.024*run) - (0.44 + accent) * drive
	var curl := smoothstep(0.69, 1.0, drive)
	joints[5].rotation = 0.12 + step * 0.08 - 0.21 * drive + 0.42 * curl
	joints[6].rotation = -0.11 * drive - 0.25 * curl
	joints[7].rotation = 0.10 - step * (0.094 + 0.025*run) + (0.11 - accent) * drive
	joints[8].rotation = 0.08 - step * 0.08 + 0.045 * drive
	joints[16].rotation = 0.16 * (1.0 - smoothstep(20.0, 126.0, since_bite)) if striking else -0.065 * drive
	for i in 2: _step(i)


# Take the final live stance once. The cleats swing free as the shoulder
# pad takes the weight. Replay from the snapshot so pause cannot add drift.
func begin_fall() -> void:
	mesh.material = null
	fall_heel = transform * to_local(sole_world(1))
	for bone in joints: fall_angles.append(bone.rotation)

func fall(age: float, body: Node2D, origin: Vector2) -> void:
	var buckle := smoothstep(0.0, 125.0, age)
	var drop := smoothstep(64.0, 302.0, age)
	var settle := smoothstep(202.0, 335.0, age)
	var bounce := sin(PI * smoothstep(285.0, 406.0, age))
	var kick := sin(PI * smoothstep(41.0, 302.0, age))
	joints[1].rotation = lerpf(fall_angles[1], 0.10, buckle) - 0.16 * settle
	joints[3].rotation = fall_angles[3] - 0.17 * kick + 0.11 * settle
	joints[4].rotation = lerpf(fall_angles[4], -0.13, drop)
	joints[5].rotation = lerpf(fall_angles[5], 0.16, drop) + 0.20 * kick
	joints[7].rotation = fall_angles[7] + 0.13 * kick - 0.08 * settle
	joints[10].rotation = fall_angles[10] + 0.22 * kick - 0.13 * settle
	joints[11].rotation = fall_angles[11] - 0.25 * kick + 0.16 * settle
	joints[12].rotation = fall_angles[12] + 0.18 * kick
	joints[13].rotation = fall_angles[13] + 0.12 * buckle
	joints[14].rotation = fall_angles[14] - 0.22 * drop
	var turn := (0.14 * buckle + 1.49 * drop - 0.09 * bounce) * signf(scale.x)
	var shift := fall_heel - fall_heel.rotated(turn)
	shift.x -= 35.0 * signf(scale.x) * settle
	# Follow the outer edge of the pads on the last part of the roll.
	var pad := transform * to_local(joints[7].to_global(Vector2(148.0,-118.0)))
	var shoulder_y := pad.rotated(turn).y
	shift.y = lerpf(shift.y, -shoulder_y, smoothstep(0.54, 0.98, drop)) - 3.5 * bounce
	body.rotation = turn
	body.position = origin + shift
