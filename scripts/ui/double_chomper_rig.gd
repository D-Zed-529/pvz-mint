extends Node2D
## A rooted rigid-part skeleton: one leaf root, two independent neck/head/jaw
## chains. The left head uses the same right-facing paint under a mirrored
## neck bone, never a duplicated full plant picture.
const FOLDER := "res://assets/combat/double_chomper_"
const NAMES := ["root", "neck", "upper", "lower"]
static var cutouts: Dictionary = {}
var skeleton: Skeleton2D
var root_bone: Bone2D
var leaf: Sprite2D
var heads: Array[Dictionary] = []
var parts: Array[Sprite2D] = []

static func available() -> bool:
	for kind: String in NAMES:
		if not ResourceLoader.exists(FOLDER + kind + ".png"): return false
	return true

static func art(kind: String) -> Texture2D:
	if not cutouts.has(kind): cutouts[kind] = load(FOLDER + kind + ".png") as Texture2D
	return cutouts[kind]

# Part anchors are expressed in original art coordinates, then converted into
# the same rig scale. All upper/lower jaws meet at one genuine hinge.
static func anchor(kind: String, key: String) -> Vector2:
	# Pixel anchors measured on the approved cutouts (never inferred from
	# unrelated portrait dimensions): root 520x224, neck 239x549,
	# upper 552x427, lower 488x248. Both jaw pivots coincide.
	return {
		"root:foot":Vector2(260,214),
		"neck:foot":Vector2(25,522), "neck:top":Vector2(207,42),
		"upper:hinge":Vector2(164,395), "lower:hinge":Vector2(40,43)
	}.get(kind+":"+key, art(kind).get_size()*0.5)

func build(extent: Vector2, dual := true) -> void:
	scale = Vector2.ONE * minf(extent.x / (94.0 if dual else 83.0), extent.y / (86.0 if dual else 82.0))
	skeleton = Skeleton2D.new()
	skeleton.name = "DoubleChomperSkeleton"
	add_child(skeleton)
	root_bone = _bone(skeleton, "SharedRoot", Vector2.ZERO, 10.0)
	var leaf_texture := art("root")
	leaf = _part(root_bone, "root", anchor("root","foot"), 59.0 / leaf_texture.get_width())
	leaf.z_index = 3
	for i in (2 if dual else 1):
		var facing := 1.0 if i==0 else -1.0
		var side := "Front" if i==0 else "Rear"
		var neck := _bone(root_bone, side+"Neck", Vector2(5.0*facing,-9.0), 37.0)
		# Preserve one painted neck per head, reflected at its own rooted pivot.
		var neck_delta := anchor("neck","top") - anchor("neck","foot")
		var neck_fit := (37.0 if i==0 else 34.0) / maxf(neck_delta.length(),1.0)
		var neck_paint := _part(neck,"neck",anchor("neck","foot"),neck_fit)
		var extended := _long_stem(neck)
		var hinge := _bone(neck,side+"Head",neck_delta * neck_fit, 22.0)
		var upper := _bone(hinge,side+"UpperJaw",Vector2.ZERO, 23.0)
		var lower := _bone(hinge,side+"LowerJaw",Vector2.ZERO, 24.0)
		var head_fit := (43.0 if i==0 else 39.5) / maxf(float(art("upper").get_width()),1.0) if dual else 55.0 / maxf(float(art("upper").get_width()),1.0)
		var jaw_fit := head_fit
		_part(lower,"lower",anchor("lower","hinge"),jaw_fit)
		_part(upper,"upper",anchor("upper","hinge"),head_fit)
		lower.z_index = 1
		upper.z_index = 2
		heads.append({"neck":neck,"head":hinge,"upper":upper,"lower":lower,"facing":facing,"foot":neck.position,
			"rest_head":hinge.position,"neck_paint":neck_paint,"extended":extended,"mouth_tip":head_fit*365.0})
	# The skin is attached as distinct rigid sprite sections, not one composite.

# A long neck is a continuous curved stem between the actual grounded neck
# bone and movable head hinge. Three tapered layers preserve the painted
# olive edge, green core and soft highlight; never stretch a whole plant.
func _long_stem(parent: Node2D) -> Array[Line2D]:
	var layers: Array[Line2D] = []
	for width: float in [14.0,11.0,7.0,2.5]:
		var line := Line2D.new()
		line.width = width
		line.joint_mode = Line2D.LINE_JOINT_ROUND
		line.begin_cap_mode = Line2D.LINE_CAP_ROUND
		line.end_cap_mode = Line2D.LINE_CAP_ROUND
		line.antialiased = true
		var taper := Curve.new()
		taper.add_point(Vector2(0.0,0.80))
		taper.add_point(Vector2(0.20,1.0))
		taper.add_point(Vector2(0.76,0.86))
		taper.add_point(Vector2(1.0,0.65))
		line.width_curve = taper
		parent.add_child(line)
		line.hide()
		layers.append(line)
	return layers

func layers_count(h: Dictionary) -> int: return h.extended.size()

func _curve_stem(h: Dictionary, head_at: Vector2, gray: bool, hurt: float) -> void:
	var outline: PackedVector2Array = []
	var gleam: PackedVector2Array = []
	var c1 := Vector2(minf(48.0,head_at.x*0.24),-minf(67.0,35.0+head_at.x*0.10))
	var c2 := Vector2(head_at.x*0.72,head_at.y+17.0)
	for i in 29:
		var t := float(i)/28.0
		var point := Vector2.ZERO.bezier_interpolate(c1,c2,head_at,t)
		outline.append(point)
		gleam.append(point + Vector2(0.0,-1.9*sin(t*PI)))
	var colors := [Color("#3a531a"),Color("#72a539"),Color("#94be4c"),Color("#b8d36a")]
	for i in layers_count(h):
		var line: Line2D = h.extended[i]
		var color: Color = colors[i].lerp(Color.WHITE,clampf(hurt,0.0,1.0))
		if gray:
			var luminance := color.r*0.299+color.g*0.587+color.b*0.114
			color = Color(luminance,luminance,luminance)
		line.default_color = color
		line.points = gleam if i==3 else outline
		line.show()

func _bone(parent: Node, named: String, at: Vector2, length: float) -> Bone2D:
	var bone := Bone2D.new()
	bone.name = named
	# Explicit lengths are established before entering the tree so the
	# runtime never tries to infer them from not-yet-attached child bones.
	bone.set_autocalculate_length_and_angle(false)
	bone.set_length(length)
	bone.set_bone_angle(0.0)
	bone.position = at
	bone.rest = Transform2D(0.0,at)
	parent.add_child(bone)
	return bone

func _part(parent: Node2D, kind: String, pivot: Vector2, fit: float) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.name = kind.capitalize()+ "Paint"
	sprite.texture = art(kind)
	sprite.centered = false
	sprite.offset = -pivot
	sprite.scale = Vector2.ONE * fit
	parent.add_child(sprite)
	parts.append(sprite)
	return sprite

func update_pose(plant: MintPlant, now: float, swallow_time: float, surface: Material, flash_time: float, jump: float, proj_scale_x := 1.0) -> void:
	position.y = -jump
	for sprite in parts:
		if sprite.material != surface: sprite.material = surface
	var hurt := 0.0
	if now < plant.hit_until:
		var since := 1.0-clampf((plant.hit_until-now)/maxf(flash_time,1.0),0.0,1.0)
		hurt = sin(since*PI) * 0.09
	root_bone.rotation = hurt * 0.25
	for i in heads.size():
		var rear := i==1
		var h: Dictionary=heads[i]
		var state: String = plant.rear_chomp_state if rear else plant.state
		var ready: float = plant.rear_chomp_ready_at if rear else plant.ready_at
		var bite_at: float = plant.rear_chomp_bite_at if rear else plant.front_chomp_bite_at
		var pressure: bool = plant.rear_chomp_pressure if rear else plant.front_chomp_pressure
		var sweep: Dictionary = plant.rear_chomp_sweep if rear else plant.front_chomp_sweep
		var age := now-bite_at if bite_at>=0.0 else INF
		var breathe := sin((now + plant.cell.x*180.0 + i*410.0)*0.0035)
		var drive := 0.018*breathe
		var opening := 0.80+0.035*breathe
		var belly := 0.0
		var lift := 0.0
		if age>=0.0 and age<245.0:
			# Open quickly, lunge to the target and close with a recoil.
			var mouth := smoothstep(0.0,52.0,age)*(1.0-smoothstep(75.0,160.0,age))
			var lunge := sin(clampf(age/220.0,0.0,1.0)*PI)
			# The approved jaw pieces are authored OPEN. During a snap they
			# open further, then rotate about the shared hinge into closure.
			opening = lerpf(0.80, 1.30 if pressure else 1.42, mouth)
			opening *= 1.0-smoothstep(103.0,155.0,age)
			if pressure: opening += 0.80*smoothstep(174.0,245.0,age)
			drive+=0.25*lunge-0.12*sin(clampf((age-118.0)/105.0,0.0,1.0)*PI)
			lift=1.8*lunge
		elif state=="digesting":
			belly=0.19+0.025*sin((now+i*310.0)*0.008)
			opening=0.015+0.024*(1.0+sin((now+i*500.0)*0.011))
			drive+=0.03*sin((now+i*220.0)*0.006)
		elif state=="swallowing":
			var swallow := clampf(1.0-(ready-now)/maxf(swallow_time,1.0),0.0,1.0)
			belly=0.19*(1.0-swallow)
			drive-=0.18*sin(swallow*PI)
			opening = 0.05+0.75*smoothstep(0.32,1.0,swallow)
		var neck: Bone2D=h.neck
		var head: Bone2D=h.head
		var upper: Bone2D=h.upper
		var lower: Bone2D=h.lower
		var facing: float=h.facing
		neck.position = h.foot + Vector2(facing*lift,0)
		head.position = h.rest_head
		neck.rotation = facing*(drive-hurt)
		neck.scale = Vector2(facing,1.0)
		head.rotation = -drive*0.25
		head.scale = Vector2(1.0+belly*0.65,1.0+belly)
		upper.rotation = -0.07*opening
		# The lower painted open jaw closes at roughly -35 degrees.
		lower.rotation = lerpf(-0.69,-0.04,opening)
		if sweep.is_empty():
			h.neck_paint.show()
			for line: Line2D in h.extended: line.hide()
		else:
			# Actual mouth position comes from the deterministic battle
			# action, so visual reach and damage use the same sweep.
			neck.position = h.foot
			neck.rotation = 0.0
			var distance := absf(float(sweep.mouth_x)-plant.bounds.get_center().x) * proj_scale_x / maxf(scale.x,0.01)
			var rest: Vector2 = h.rest_head
			var reach_x := maxf(rest.x, distance-float(h.mouth_tip)-absf(float(h.foot.x)))
			head.position = Vector2(reach_x,rest.y)
			head.rotation = -0.03 if not bool(sweep.out_done) else 0.02
			var extended := reach_x>rest.x+1.5
			h.neck_paint.visible = not extended
			if extended: _curve_stem(h,head.position,plant.immortality_used,hurt)
			else:
				for line: Line2D in h.extended: line.hide()
			if not bool(sweep.out_done):
				upper.rotation=-0.095
				lower.rotation=0.19
				head.scale = Vector2(1.0+0.05*float(sweep.ate),1.0+0.10*float(sweep.ate))
			elif bool(sweep.ate):
				upper.rotation=0.0
				lower.rotation=-0.69
				head.scale=Vector2(1.12,1.19)
			else:
				var recover := smoothstep(240.0,420.0,now-float(sweep.start))
				upper.rotation=-0.04
				lower.rotation=lerpf(-0.53,-0.10,recover)