extends RefCounted
## A bloom is a pose of the living plant. Time is relative to the scheduled
## release, including the negative part of the curve before a sun appears.
const LEAD := 325.0
const TAIL := 590.0
const SINGLE := Vector2(0.53,0.405)
const LEFT := Vector2(0.277,0.285)
const RIGHT := Vector2(0.707,0.39)

var age := INF
var bow := 0.0
var tilt := 0.0
var stretch := 0.0
var spread := 0.0
var blades := 0.0
var smile := 0.0
var turn := Vector4.ZERO
var discs: Array[Bone2D] = []
var bound_crop := Rect2()
var bound_twin := false

static func _beat(t: float, start: float, peak: float, end: float) -> float:
	return smoothstep(start,peak,t)*(1.0-smoothstep(peak,end,t))

func sample(t: float, twin: bool) -> void:
	# Sample once on leaving a bloom to reset every channel. While idle
	# the stem still sways independently of these production curves.
	if t == INF and age == INF: return
	age = t
	# The stem compresses first. The petals lag behind the rise a little,
	# then the stalk settles while the outer leaf tips are still moving.
	var dip := _beat(t,-LEAD,-62.0,120.0)
	var rise := _beat(t,-48.0,141.0,465.0)
	var settle := _beat(t,248.0,406.0,TAIL)
	bow = 0.075*dip - 0.064*rise + 0.009*settle
	tilt = -0.122*_beat(t,-277.0,-24.0,176.0) + 0.088*_beat(t,28.0,206.0,542.0)
	stretch = 0.047*dip - 0.038*rise + 0.012*settle
	spread = 0.028*_beat(t,-30.0,116.0,450.0) - 0.013*dip
	blades = -0.033*dip + 0.066*_beat(t,24.0,192.0,503.0)
	smile = _beat(t,-224.0,31.0,490.0)
	if twin: tilt *= 0.57

func eyelids(index: int) -> float:
	if age == INF: return 0.0
	var local := age - 48.0*index
	return smoothstep(-202.0,-98.0,local)*(1.0-smoothstep(-24.0,132.0,local))

func lift(motion: Vector4) -> Vector4:
	motion.z += bow
	motion.w += tilt*0.21
	return motion

func follow(flex: Vector4, twin: bool) -> Vector4:
	if age == INF: return flex
	if twin:
		# The right flower follows the left one without changing drop timing.
		var delayed := _beat(age,-57.0,55.0,197.0) - _beat(age,143.0,231.0,457.0)
		flex.x += 0.028*delayed
		flex.y -= 0.015*delayed
	flex.z += stretch*0.54 + spread
	flex.w += spread - stretch*0.74
	return flex

func bind_faces(rig, view: Dictionary) -> void:
	var twin: bool = rig.split
	var pose: Vector4 = view.get("pose",Vector4.ZERO)
	var look := Vector2(pose.z,pose.w)
	var crop := Rect2(rig.pivot,rig.size)
	var rebind := crop != bound_crop or twin != bound_twin
	# At rest the disc bones inherit the living crown transform. Only
	# update their local offsets for a look, a bloom, or the return home.
	if not rebind and age == INF and look == Vector2.ZERO and turn == Vector4.ZERO: return
	bound_crop = crop
	bound_twin = twin
	# Let the eyes lead a look towards a neighbour. The coloured disc moves
	# inside the petal ring. Its translation also drives the expression pins.
	turn = Vector4.ZERO
	for i in (2 if twin else 1):
		if rebind:
			var center := (LEFT if i == 0 else RIGHT) if twin else SINGLE
			var parent: Bone2D = rig.rear if twin and i == 0 else rig.front
			if i >= discs.size():
				discs.append(rig._joint(parent,"FlowerDisc%d" % i,0.0))
			var disc := discs[i]
			if disc.get_parent() != parent: disc.reparent(parent,false)
			disc.rest = Transform2D(0.0,(center-rig.pivot)*rig.size-parent.rest.origin)
			disc.length = rig.size.x*(0.13 if twin else 0.21)
		var bone := discs[i]
		var t := age - i*48.0
		var tuck := _beat(t,-LEAD,-66.0,134.0)
		var release := _beat(t,-18.0,128.0,475.0)
		var shift := Vector2(-0.042*tuck+0.016*release,0.017*tuck-0.023*release)
		shift += look*Vector2(0.041,0.024)
		if twin: shift *= 0.55
		bone.position = bone.rest.origin + shift*rig.size
		var local: Vector2 = (bone.position - bone.rest.origin) / rig.size
		turn[i*2] = local.x
		turn[i*2+1] = local.y
	view.pea_body.set_shader_parameter("disc_turn",turn)

# Paired with disc_source() in pea_body. All landmarks inside the central
# part travel together. The edge falls off before it reaches the petals.
func skin(at: Vector2, twin: bool) -> Vector2:
	if turn == Vector4.ZERO: return at
	var right := twin and at.x > 0.5
	var center := (RIGHT if right else LEFT) if twin else SINGLE
	var radii := Vector2(0.17,0.18) if twin else Vector2(0.307,0.238)
	var weight := 1.0-smoothstep(0.66,1.04,((at-center)/radii).length())
	return at + (Vector2(turn.z,turn.w) if right else Vector2(turn.x,turn.y))*weight
