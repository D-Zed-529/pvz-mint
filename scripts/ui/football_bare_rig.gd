extends Node2D
## Reusable single-master 2D skin. All anatomy comes from the corrected master;
## neither the head nor the neck is pasted onto a moving frame.
const TEX := preload("res://assets/combat/football_bare_master.png")
const HELMET_TEX := preload("res://assets/combat/football_helmet_master.png")
const SkinKit := preload("res://scripts/ui/painted_skin.gd")
const Gait := preload("res://scripts/ui/street_gait.gd")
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
	["RearThigh", 0, Vector2(835,759), Vector2(959,867), 109.0],
	["RearShin", 13, Vector2(959,867), Vector2(1071,1014), 72.0],
	["RearShoe", 14, Vector2(1071,1014), Vector2(1009,1114), 85.0],
	["Jaw", 3, Vector2(627,377), Vector2(543,410), 39.0],
]
const LEGS := [[10, 11, 12], [13, 14, 15]]
var joints: Array[Bone2D] = []
var skeleton := Skeleton2D.new()
var mesh := Polygon2D.new()
var gait := Gait.new()

static var binding: Dictionary = {}

func _ready() -> void:
	skeleton.name = "FootballSkeleton"
	add_child(skeleton)
	gait.style = Gait.WALK
	joints = SkinKit.joints_for(skeleton,JOINTS,GROUND)
	add_child(mesh)
	if binding.is_empty():
		binding = SkinKit.tessellate(JOINTS,_group,SOURCE,GROUND,TEX.get_size(),Vector2i(35,32))
	SkinKit.attach(mesh,skeleton,joints,TEX,binding)

static func _group(p: Vector2) -> Array:
	# Hand/shoulder groups are excluded from the face, and jaw/mouth art stays in one plane.
	if p.x >= 475.0 and p.x < 645.0 and p.y >= 356.0 and p.y < 427.0: return [2,3,16]
	if p.y < 337 and p.x > 371.0 and p.x < 794.0: return [3]
	if p.x < 345.0: return [4,5,6]
	if p.x < 574.0 and p.y > 390.0 and p.y < 634.0: return [1,4,5]
	if p.x >= 801.0 and p.y > 340.0 and p.y < 645.0: return [1,7,8]
	if p.x > 670.0 and p.y >= 610.0 and p.y < 755.0: return [0,1,8,9]
	if p.y >= 755.0:
		return [0,10,11,12] if p.x < lerpf(781.0,725.0,clampf((p.y-760.0)/370.0,0.0,1.0)) else [0,13,14,15]
	if p.x > 463.0 and p.x < 790.0 and p.y < 472.0: return [1,2,3]
	return [0,1,4,7]

func set_helmeted(helmeted: bool) -> void:
	var target: Texture2D = HELMET_TEX if helmeted else TEX
	if mesh.texture != target:
		mesh.texture = target

func draw_pose(travel: float, bite_phase: float, striking: bool, hand: int, frozen: bool) -> void:
	if frozen: return
	for part: Bone2D in joints: part.apply_rest()
	var stepping := bite_phase < 0.0
	if stepping:
		var phase := fposmod(travel / 28.0, 1.0)
		gait.stride = phase
		var sway := sin(TAU*phase)
		joints[0].position.y -= absf(sway)*5.0
		joints[1].rotation = 0.055*sway
		joints[2].rotation = -0.035*sway
		joints[3].rotation = -0.065*sway
		# Relax both arms slightly downward while walking (natural stride hang).
		joints[4].rotation = 0.24 + sway * 0.11
		joints[5].rotation = 0.12 + sway * 0.08
		joints[7].rotation = 0.10 - sway * 0.12
		joints[8].rotation = 0.08 - sway * 0.08
		for i in 2:
			var angle := sin(TAU * (phase + 0.5 * i))
			var leg: Array = LEGS[i]
			joints[leg[0]].rotation = angle*0.17
			joints[leg[1]].rotation = 0.17*maxf(angle,0.0)
			joints[leg[2]].rotation = -joints[leg[0]].rotation - joints[leg[1]].rotation
			var boot: Bone2D = joints[leg[2]]
			var rest_y := boot.get_skeleton_rest().origin.y
			var relative := skeleton.to_local(boot.global_position)
			relative.y = rest_y + gait.sole(i, 0.0).y
			boot.position = boot.get_parent().to_local(skeleton.to_global(relative))
	else:
		# Lift the palm-facing right arm (joints[4]) naturally forward/up when biting,
		# and keep the near arm relaxed down instead of poking the back of the glove into the mouth.
		var reach := 0.72 if striking else smoothstep(0.50, 1.0, bite_phase)
		joints[1].rotation = -0.10 * reach
		joints[2].rotation = -0.09 * reach
		joints[3].rotation = 0.11 * reach
		joints[16].rotation = 0.18 if striking else 0.0
		joints[4].rotation = 0.22 - 0.50 * reach
		joints[5].rotation = 0.10 - 0.24 * reach
		joints[6].rotation = -0.12 * reach
		joints[7].rotation = 0.12 + 0.08 * reach
		joints[8].rotation = 0.08 + 0.06 * reach

