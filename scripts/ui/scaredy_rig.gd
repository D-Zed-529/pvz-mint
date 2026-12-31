extends "res://scripts/ui/plant_stem_rig.gd"
## The stage-two mushroom folds one drawing. A fixed heel, contracting stalk,
## retractable tube and delayed cap stay connected even across a reversal.
## Coordinates are fractions of the upright crop, see scaredy.gdshaderinc.
const SPINE := 0.62
const BRIM := 0.49
const NECK := 0.69
const HEEL := 0.89
const LIP := 0.807
const PORT := Vector2(0.90,0.56)

var stalk: Bone2D
var cheek: Bone2D
var cap: Bone2D
var tube: Bone2D
var tucked := 0.0
var speed := 0.0
var sampled := -INF
var joints := Vector4.ZERO
var axes := Vector4.ZERO

func _build_fold() -> void:
	stalk = _joint(root_bone,"RetractingStalk",-PI/2)
	cheek = _joint(stalk,"Face",-PI/2)
	cap = _joint(cheek,"Cap",-PI/2)
	tube = _joint(cheek,"Spout",0.0)
	_bind(stalk,Vector2(SPINE,HEEL)*size-root_bone.position,(HEEL-NECK)*size.y)
	_bind(cheek,Vector2(0,-stalk.length),(NECK-BRIM)*size.y)
	_bind(cap,Vector2(0,-cheek.length),BRIM*size.y)
	_bind(tube,Vector2(LIP-SPINE,PORT.y-NECK)*size,(PORT.x-LIP)*size.x)

func _advance(now: float, down: bool) -> void:
	var goal := float(down)
	if sampled == -INF:
		# A restored mushroom is already at the saved end of the stroke.
		tucked = goal
		speed = 0.0
	elif now > sampled:
		# Closed-form damped spring. Preserve both position and velocity
		# when a walker crosses the scare radius several times in a row.
		var dt := (now-sampled)*0.001
		var drag := 18.5 if down else 14.0
		var omega := drag*0.84
		var d := tucked-goal
		var a := cos(omega*dt)
		var b := sin(omega*dt)/omega
		var envelope := exp(-drag*dt)
		tucked = goal + (d*a+(speed+drag*d)*b)*envelope
		speed = (speed*a-(drag*speed+(drag*drag+omega*omega)*d)*b)*envelope
		if absf(tucked-goal) < 0.0005 and absf(speed) < 0.02:
			tucked = goal
			speed = 0.0
	sampled = now

func crouch(plant: MintPlant, view: Dictionary, now: float) -> void:
	if plant.art not in ["coffee_scaredy","coffee_scaredy_hide"]:
		if sampled == -INF: return
		sampled = -INF
		joints = Vector4.ZERO
		axes = Vector4.ZERO
	else:
		if not stalk: _build_fold()
		_advance(now,plant.art == "coffee_scaredy_hide")
		_pose_fold()
	_apply(view.pea_body)
	if view.has("mint_rim"): _apply(view.mint_rim.material)

func _apply(surface: ShaderMaterial) -> void:
	surface.set_shader_parameter("scaredy_joints",joints)
	surface.set_shader_parameter("scaredy_axes",axes)

func _pose_fold() -> void:
	var reach := cheek.rest.origin + Vector2(-0.012,0.177)*size*tucked
	stalk.rotation = atan2(reach.x,-reach.y)
	cheek.position = Vector2(0,-reach.length())
	cheek.rotation = -stalk.rotation
	cap.position = cap.rest.origin*(1.0-0.69*tucked)
	cap.rotation = 0.14*tucked-0.008*speed
	cap.scale = Vector2((1.0+0.107*tucked)/cos(cap.rotation),1.0-0.153*tucked)
	# Slide the spout inside the cheek, following the angle of the skin
	# halfway between the tilting brim and the horizontal neck seam.
	var height := inverse_lerp(NECK,BRIM,PORT.y)
	var seam := Vector2(cap.transform.x.x,cap.transform.x.y*height)
	var marker := cap.position*height + seam*tube.rest.origin.x
	tube.transform = Transform2D(seam*(1.0-0.71*smoothstep(0.10,0.95,tucked)),Vector2.DOWN,marker)
	var face := root_bone.transform * stalk.transform * cheek.transform
	var crown := face * cap.transform
	var extension := tube.transform.x.x/crown.x.x
	joints = Vector4(crown.origin.x/size.x,crown.origin.y/size.y,face.origin.y/size.y,extension)
	axes = Vector4(crown.x.y*size.x/size.y,crown.y.x*size.y/size.x,crown.y.y,crown.x.x)

# Match the inverse skinning in the shader. Eyelids and the actual release
# port ride the same bands as their original paint, even on the first shot.
func skin(at: Vector2) -> Vector2:
	return super.skin(_fold(at))

func _fold(at: Vector2) -> Vector2:
	if joints.y == 0.0 or at.y >= HEEL: return at
	var uv := at
	if uv.x > LIP:
		uv.x = LIP + (uv.x-LIP)*lerpf(1.0,joints.w,smoothstep(0.415,0.443,uv.y))
	var dx := uv.x-SPINE
	var edge := joints.y+axes.x*dx
	if uv.y <= BRIM:
		uv = Vector2(joints.x+axes.w*dx,edge) + Vector2(axes.y,axes.z)*(uv.y-BRIM)
	elif uv.y <= NECK:
		uv = Vector2(joints.x+axes.w*dx,lerpf(edge,joints.z,inverse_lerp(BRIM,NECK,uv.y)))
	else:
		var t := inverse_lerp(NECK,HEEL,uv.y)
		uv = Vector2(lerpf(joints.x+axes.w*dx,uv.x,t),lerpf(joints.z,HEEL,t))
	return uv
