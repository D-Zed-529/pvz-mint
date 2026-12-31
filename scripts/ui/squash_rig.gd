extends Skeleton2D
## A single resting portrait, rooted at the soil. The cheek patch turns on
## the body before the stem follows. The light source never flips sides.
const SkinKit := preload("res://scripts/ui/painted_skin.gd")
const RECOVERY_MS := 436.0
const JOINTS := [
	["Base", -1, Vector2(0.5,1), Vector2(0.5,0.75), 0.4],
	["Shoulder", 0, Vector2(0.5,0.75), Vector2(0.5,0.37), 0.4],
	["Face", 1, Vector2(0.585,0.46), Vector2(0.68,0.44), 0.2],
	["Stalk", 1, Vector2(0.51,0.20), Vector2(0.56,0.09), 0.10],
	["Curl", 3, Vector2(0.56,0.09), Vector2(0.70,0.09), 0.10],
	["Gaze", 2, Vector2(0.525,0.45), Vector2(0.697,0.44), 0.05]
]
static var binding: Dictionary = {}
var joints: Array[Bone2D]
var mesh := Polygon2D.new()
var rim: Polygon2D
var target_x := NAN
var sampled_at := -INF
var facing := 1.0

func _ready() -> void:
	name = "SquashRig"
	var sprite: Sprite2D = get_parent()
	var crop: AtlasTexture = sprite.texture
	scale = crop.region.size
	use_parent_material = true
	joints = SkinKit.joints_for(self,JOINTS,Vector2(0.5,0.5))
	add_child(mesh)
	if binding.is_empty():
		binding = SkinKit.tessellate(JOINTS,func(_p): return [0],Vector2.ONE,Vector2(0.5,0.5),crop.region.size,Vector2i(36,42))
		for i in binding.vertices.size():
			binding.uv[i] += crop.region.position
			var p: Vector2 = binding.vertices[i] + Vector2(0.5,0.5)
			# Keep the furrow and both eyes in a single plane. Leave the
			# outer cheeks and bottom of the gourd attached to the trunk.
			var shoulder := 1.0-smoothstep(0.57,0.95,p.y)
			var face := smoothstep(-0.11,0.39,p.x)*(1.0-smoothstep(0.74,1.14,p.x))
			face *= smoothstep(0.12,0.36,p.y)*(1.0-smoothstep(0.62,0.88,p.y))
			var stalk := (1.0-face)*(1.0-smoothstep(0.13,0.21,p.y))
			var tip := smoothstep(0.53,0.67,p.x)
			var left := smoothstep(0.407,0.51,p.x)*(1.0-smoothstep(0.542,0.59,p.x))
			var right := smoothstep(0.627,0.686,p.x)*(1.0-smoothstep(0.706,0.75,p.x))
			var gaze := (left+0.77*right)*smoothstep(0.359,0.445,p.y)*(1.0-smoothstep(0.47,0.52,p.y))
			binding.weights[0][i] = 1.0-shoulder
			binding.weights[1][i] = shoulder*(1.0-face-stalk)
			binding.weights[2][i] = shoulder*face*(1.0-gaze)
			binding.weights[3][i] = stalk*(1.0-tip)
			binding.weights[4][i] = stalk*tip
			binding.weights[5][i] = shoulder*face*gaze
	SkinKit.attach(mesh,self,joints,crop.atlas,binding)
	mesh.use_parent_material = true

func ward(original: Sprite2D) -> void:
	if not visible: return
	if not original or not original.visible:
		if rim: rim.hide()
		return
	if not rim:
		rim = Polygon2D.new()
		add_child(rim)
		SkinKit.attach(rim,self,joints,mesh.texture,binding)
		rim.material = original.material
	rim.show()
	original.hide()

func tracking(now: float, desired: float) -> float:
	# A second zombie may become closer mid-flight. Catch up over several
	# samples instead of teleporting to the opposite side on a retarget.
	target_x = desired if is_nan(target_x) else move_toward(target_x,desired,maxf(0,now-sampled_at)*1.18)
	sampled_at = now
	return target_x

# When the previous target disappears just before impact, let the
# compression absorb residual travel. The footprint stays at the real hit.
static func contact(delta_x: float, age: float) -> float:
	return smoothstep(0.0,clampf(absf(delta_x)*1.5,58.0,146.0),age)

func _pose(press: float, lean: float, turn: float, lag: float) -> void:
	joints[0].scale = Vector2(1.0 + 0.16*press,1.0 - 0.26*press)
	joints[1].position = joints[1].rest.origin - Vector2(0.025*turn,0)
	joints[1].rotation = lean*0.68
	joints[2].position = joints[2].rest.origin + Vector2(-0.125*turn,0.032*press)
	joints[2].rotation = -0.20*lean
	joints[3].position = joints[3].rest.origin - Vector2(0.035*turn,0)
	joints[3].rotation = lag - lean*0.28
	joints[4].rotation = 0.65*lag
	joints[5].position = joints[5].rest.origin - Vector2(0.034*turn,0)

func takeoff(t: float, side: float) -> float:
	facing = side
	var flight := clampf((t-0.17)/0.83,0.0,1.0)
	var crouch := smoothstep(0,0.17,t)*(1.0-smoothstep(0.17,0.37,t))
	var stretch := sin(PI*flight)
	var turn := (0.5-0.5*side)*smoothstep(0,0.36,t)
	var lag := 0.26*crouch - 0.38*sin(TAU*flight)
	_pose(0.85*crouch-0.27*stretch, side*(0.28*stretch-0.13*crouch),turn,side*lag)
	return flight

func land(ms: float, side: float, returning: bool) -> float:
	var press := smoothstep(0,45,ms)
	var first_turn := 0.5-0.5*side
	if not returning:
		_pose(press,0.0,first_turn,-0.38*side*press)
		return 0.0
	var u := clampf((ms-105.0)/282.0,0.0,1.0)
	var release := smoothstep(78,163,ms)
	var sink := smoothstep(360,402,ms)*(1.0-smoothstep(402,RECOVERY_MS,ms))
	var turn := lerpf(first_turn,1.0-first_turn,smoothstep(54,185,ms))*(1.0-smoothstep(280,423,ms))
	var stretch := sin(PI*u)
	var lag := -0.38*press*(1.0-release)+0.33*sin(TAU*u)-0.15*sink
	_pose(press*(1.0-release)-0.19*stretch+0.27*sink, -0.24*stretch*side, turn, lag*side)
	return u
