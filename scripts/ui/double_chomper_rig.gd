extends Node2D
## A rooted rigid-part skeleton: two leaf fans, one or two neck/head/jaw
## chains. The left head uses the same right-facing paint under a mirrored
## neck bone, never a duplicated full plant picture.
const FOLDER := "res://assets/combat/double_chomper_"
const PlantSpring := preload("res://scripts/ui/plant_spring.gd")
const NAMES := ["root", "neck", "upper", "lower"]
static var cutouts: Dictionary = {}
var body_hit := {}
var skeleton: Skeleton2D
var root_bone: Bone2D
var leaves: Array[Bone2D] = []
var mood := ""
var feeling := 0.0
var attention := Vector2.ZERO
var heads: Array[Dictionary] = []
var parts: Array[Sprite2D] = []

static func available() -> bool:
	for kind: String in NAMES:
		if not cutouts.has(kind) and not ResourceLoader.exists(FOLDER + kind + ".png"): return false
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
	# Split at the midrib. Both leaf fans share the whole vertical seam,
	# so the tips can spring independently without opening a crack.
	var blade := art("root")
	var half := blade.get_width() * 0.5
	for i in 2:
		var fan := _bone(root_bone,"LeftLeaves" if i == 0 else "RightLeaves",Vector2.ZERO,29.5)
		leaves.append(fan)
		var region := AtlasTexture.new()
		region.atlas = blade
		region.region = Rect2(half*i,0,half,blade.get_height())
		region.filter_clip = true
		var leaf := _part(fan,"root",anchor("root","foot")-region.region.position,59.0/blade.get_width())
		leaf.texture = region
		leaf.z_index = 3
	for i in (2 if dual else 1):
		var facing := 1.0 if i==0 else -1.0
		var side := "Front" if i==0 else "Rear"
		var length := 37.0 if dual else 34.0
		var neck := _bone(root_bone, side+"Neck", Vector2(5.0*facing if dual else -17.0,-9.0), length)
		# Preserve one painted neck per head, reflected at its own rooted pivot.
		var neck_delta := anchor("neck","top") - anchor("neck","foot")
		neck.set_bone_angle(neck_delta.angle())
		neck.scale = Vector2(facing, 1.0)
		neck.rest = neck.transform
		var neck_fit := length / maxf(neck_delta.length(), 1.0)
		var neck_paint := _part(neck,"neck",anchor("neck","foot"),neck_fit)
		var extended := _long_stem(neck)
		var hinge := _bone(neck,side+"Head",neck_delta * neck_fit, 22.0)
		var upper := _bone(hinge,side+"UpperJaw",Vector2.ZERO, 23.0)
		var lower := _bone(hinge,side+"LowerJaw",Vector2.ZERO, 24.0)
		var head_fit := 59.0 / maxf(float(art("upper").get_width()),1.0)
		if dual: head_fit *= MintPlantCombatArt.PAIR_SCALE
		var lining := _mouth_lining(hinge, head_fit)
		_part(lower,"lower",anchor("lower","hinge"),head_fit)
		_part(upper,"upper",anchor("upper","hinge"),head_fit)
		var meal := Sprite2D.new()
		meal.name = "Mouthful"
		meal.centered = false
		meal.offset = -Vector2(22,72)
		meal.scale = Vector2.ONE * (59.0 / 75.0) * (MintPlantCombatArt.PAIR_SCALE if dual else 1.0)
		meal.z_index = 2
		meal.hide()
		hinge.add_child(meal)
		lower.z_index = 1
		upper.z_index = 2
		heads.append({"meal":meal,"lining":lining,"neck":neck,"head":hinge,"upper":upper,"lower":lower,"facing":facing,"foot":neck.position,
			"rest_head":hinge.position,"neck_paint":neck_paint,"extended":extended,"mouth_tip":head_fit*365.0})
	# The skin is attached as distinct rigid sprite sections, not one composite.

# The two jaw paintings stop at the teeth. Sample only the dark throat
# and tongue of the original portrait, behind both tooth rows.
func _mouth_lining(hinge: Bone2D, fit: float) -> Polygon2D:
	var lining := Polygon2D.new()
	lining.name = "MouthLining"
	lining.texture = preload("res://assets/portraits_v2/plants/chomper.png")
	lining.uv = PackedVector2Array([
		Vector2(197,201), Vector2(214,183), Vector2(235,195), Vector2(245,163),
		Vector2(274,182), Vector2(285,150), Vector2(306,167), Vector2(302,179),
		Vector2(301,194), Vector2(306,209), Vector2(316,222), Vector2(333,241),
		Vector2(319,252), Vector2(293,246), Vector2(268,258), Vector2(262,224),
		Vector2(232,239), Vector2(208,218)])
	lining.polygon = PackedVector2Array([
		Vector2(0,0), Vector2(49,-83), Vector2(104,-108), Vector2(158,-135),
		Vector2(222,-150), Vector2(300,-162), Vector2(267,-119), Vector2(236,-83),
		Vector2(218,-34), Vector2(221,10), Vector2(243,47), Vector2(302,110),
		Vector2(286,135), Vector2(240,134), Vector2(188,140), Vector2(151,129),
		Vector2(87,113), Vector2(42,67)])
	lining.scale = Vector2.ONE * fit
	hinge.add_child(lining)
	return lining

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

func response(manner: String, strength: float, toward: Vector2) -> void:
	mood = manner
	feeling = strength
	attention = toward

# An eyeless plant acts with a soft jaw, a recoil of the neck and a
# delayed rustle. The two mouths look towards a neighbour in turn.
func _gesture(clock: float, facing: float) -> Vector3:
	var weight := feeling * clampf(0.8 + attention.x * facing * 0.4,0.4,1.0)
	if weight <= 0.0: return Vector3.ZERO
	var wag := sin(clock*0.006)
	match mood:
		"hello","bloom","cheer": return Vector3(0.08 + 0.03*wag,0.09*wag,0.06)*weight
		"kill","blast": return Vector3(-0.09 + 0.04*wag,0.18+0.09*wag,0.12)*weight
		"threat": return Vector3(0.16,0.39,0.09)*weight
		"bite","hammer": return Vector3(-0.20,0.36,-0.12)*weight
		"lost","dug": return Vector3(0.20,-0.46,-0.10)*weight
	return Vector3.ZERO

func update_pose(plant: MintPlant, now: float, swallow_time: float, surface: Material, flash_time: float, jump: float, proj_scale_x := 1.0) -> void:
	position.y = -jump
	for sprite in parts:
		if sprite.material != surface: sprite.material = surface
	# Only the neck flexes when the body takes damage. A pumpkin may have
	# absorbed the hit that triggered the flash.
	var since := PlantSpring.body_age(plant, body_hit, now, flash_time)
	var hurt := 0.133 * MintPeaMotion.impact(since, {"settle":310.0})
	var last_snap := maxf(plant.front_chomp_bite_at,plant.rear_chomp_bite_at)
	var release := MintPeaMotion.impact(now-last_snap-90.0,{"settle":305.0}) if last_snap >= 0.0 else 0.0
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var phase := now + plant.cell.x*100.0 + plant.cell.y*74.0 - i*92.0
		var lift := 0.046*sin(phase*0.004) + _gesture(phase, side).z + 0.16*release - hurt
		leaves[i].transform = Transform2D(Vector2(1.0,-side*lift), Vector2.DOWN, Vector2.ZERO)
	for i in heads.size():
		var rear := i == 1
		var h: Dictionary = heads[i]
		var state: String = plant.rear_chomp_state if rear else plant.state
		var ready: float = plant.rear_chomp_ready_at if rear else plant.ready_at
		var bite_at: float = plant.rear_chomp_bite_at if rear else plant.front_chomp_bite_at
		var pressure: bool = plant.rear_chomp_pressure if rear else plant.front_chomp_pressure
		var sweep: Dictionary = plant.rear_chomp_sweep if rear else plant.front_chomp_sweep
		var age := now - bite_at if bite_at >= 0.0 else INF
		var clock := now + plant.cell.x * 180.0 + plant.cell.y * 117.0 + i * 410.0
		var breath := clock * (0.00324 if rear else 0.00353)
		var idle := 0.80 + 0.075 * sin(breath - 0.67)
		var drive := 0.055 * sin(breath) + 0.014 * sin(2.0*breath + 0.31)
		var gesture := _gesture(clock,h.facing)
		var engaged := not sweep.is_empty() or age < 245.0
		if engaged: gesture *= 1.0 - smoothstep(0.0,62.0,age)
		elif age < 410.0: gesture *= smoothstep(245.0,410.0,age)
		drive += gesture.x
		idle += gesture.y
		var opening := idle
		var belly := 0.0
		var swallow := 0.0
		if state == "digesting" or state == "swallowing":
			# Inflate only as the jaw locks. Fade the same pose into a
			# swallow, including when a checkpoint resumes mid-chew.
			if state == "swallowing":
				swallow = clampf(1.0 - (ready - now) / maxf(swallow_time, 1.0), 0.0, 1.0)
			var chew := smoothstep(133.0, 258.0, age) * (1.0 - smoothstep(0.0, 1.0, swallow))
			belly = (0.19 + 0.025 * sin(clock * 0.008)) * chew
			drive += 0.03 * sin(clock * 0.006) * chew - 0.18 * sin(swallow * PI)
			opening = lerpf(0.039 + 0.024 * sin(clock * 0.011), idle, smoothstep(0.32, 1.0, swallow))
		if sweep.is_empty() and age >= 0.0 and age < 245.0:
			var snap := smoothstep(0.0, 52.0, age)
			var lunge := smoothstep(0.0, 85.0, age) * (1.0 - smoothstep(85.0, 195.0, age))
			drive += 0.30 * lunge - 0.092 * sin(clampf((age - 118.0) / 127.0, 0.0, 1.0) * PI)
			opening = lerpf(idle, 1.30 if pressure else 1.42, snap) * (1.0 - smoothstep(82.0, 158.0, age))
			if pressure or state.is_empty():
				opening += idle * smoothstep(174.0, 245.0, age)
			else:
				opening += (0.039 + 0.024 * sin(clock * 0.011)) * smoothstep(158.0, 245.0, age)
		var neck: Bone2D = h.neck
		var head: Bone2D = h.head
		var upper: Bone2D = h.upper
		var lower: Bone2D = h.lower
		var facing: float = h.facing
		# Keep both basal pivots fixed. Mirror the whole local chain once,
		# so Godot never decomposes a negative X scale between frames.
		neck.transform = Transform2D(facing * (drive - hurt), Vector2(facing, 1.0), 0.0, h.foot)
		head.position = h.rest_head
		head.rotation = -drive * 0.25 + 0.033 * sin(breath - 0.84) * opening
		head.scale = Vector2(1.0 + belly * 0.65, 1.0 + belly)
		upper.rotation = -0.07 * opening
		lower.rotation = lerpf(-0.69, -0.04, opening)
		if not sweep.is_empty():
			_sweep_pose(h, plant, sweep, now, proj_scale_x, hurt, drive)
		# Let each full jaw settle on its own hinge, then lift before reopening.
		var full := state == "digesting" or state == "swallowing"
		var closed_for := age - (155.0 if sweep.is_empty() else MintPlantActions.CHOMP_EXTEND_MS)
		if full:
			var settled := smoothstep(-22.0, 145.0, closed_for) * (1.0 - smoothstep(0.0, 0.62, swallow))
			head.rotation += 0.06 * settled
			lower.rotation -= 0.17 * settled
		# Follow the final jaw angles (including an extended bite), not the
		# attack timer: one jaw can swallow while its partner is still open.
		var lining: Polygon2D = h.lining
		var gap := lower.rotation - upper.rotation + 0.72
		var meal: Sprite2D = h.meal
		meal.visible = full and closed_for >= 0.0 and swallow < 0.67
		if meal.visible:
			# The wrist disappears first. Keep the closed, empty mouth
			# through the gulp, then let the jointed jaws open again.
			var plant_meal := (not rear and plant.front_ate_plant) or swallow >= 0.30
			var label := &"PlantMeal" if plant_meal else &"Mouthful"
			if meal.name != label: meal.name = label
			var elapsed := closed_for if is_finite(closed_for) else clock
			_paint_chew(meal, not plant_meal, elapsed if swallow < 0.30 else 0.0, heads.size()==2)
			if meal.material != surface: meal.material = surface
		upper.visible = not meal.visible
		lower.visible = not meal.visible
		lining.visible = gap > 0.02 and not meal.visible
		if lining.visible:
			if lining.material != surface: lining.material = surface
			lining.rotation = (lower.rotation + upper.rotation) * 0.5 - 0.19
			lining.scale.y = lining.scale.x * gap * 1.46
		# Blend the painted S-curve into the moving neck at both ends.
		# The extended stem always terminates at the same head hinge.
		var stretch := smoothstep(0.0,15.0,head.position.x - h.rest_head.x)
		h.neck_paint.modulate.a = 1.0 - stretch
		if stretch > 0.0: _curve_stem(h, head.position, plant.immortality_used, hurt)
		for line: Line2D in h.extended:
			line.modulate.a = stretch
			line.visible = stretch > 0.0

# Paint from the approved current PVZ Mint portraits; crop only the head.
static var hd_supper := {}
static func _head_pose(handed: bool) -> Dictionary:
	if hd_supper.has(handed): return hd_supper[handed]
	var src: Texture2D = preload("res://assets/portraits_v2/plants/chomper_full.png") if handed else preload("res://assets/combat/chomper_digest_full.png")
	var im := src.get_image()
	im.convert(Image.FORMAT_RGBA8)
	var rect := Rect2i(70,10,442,306) if handed else Rect2i(305,58,725,715)
	var seam := 220 if handed else 526
	var edge_pad := 4 if handed else 10
	var cut := im.get_region(rect)
	# Retain the painted head outline, but not the original separate neck.
	for y in range(seam, rect.end.y):
		var first := -1
		for x in range(rect.position.x, rect.position.x + int(rect.size.x * 0.76)):
			var c := im.get_pixel(x,y)
			if c.a > 0.12 and c.r > c.g*1.12 and c.b > c.g*1.12 and c.b > 0.11:
				first=x
				break
		if first > 0:
			var w := clampi(first-rect.position.x-edge_pad,0,rect.size.x)
			if w>0: cut.fill_rect(Rect2i(0,y-rect.position.y,w,1),Color.TRANSPARENT)
		else:
			cut.fill_rect(Rect2i(0,y-rect.position.y,rect.size.x,1),Color.TRANSPARENT)
	var tex:=ImageTexture.create_from_image(cut)
	var atlas:=AtlasTexture.new()
	atlas.atlas=tex
	atlas.region=Rect2(Vector2.ZERO,Vector2(rect.size))
	atlas.filter_clip=true
	var pivot := Vector2(177,229) if handed else Vector2(502,558)
	var data := {"texture":atlas,"pivot":pivot-Vector2(rect.position),"fit":59.0/(345.0 if handed else 700.0)}
	hd_supper[handed]=data
	return data

# Preserve original six-exposure timing (5x180ms + 90ms return).
func _paint_chew(meal:Sprite2D, handed:bool, elapsed:float, dual:bool) -> void:
	var data := _head_pose(handed)
	var phase := int(fposmod(elapsed,990.0) / 180.0)
	var squish := [Vector2(1.00,1.00),Vector2(1.015,0.975),Vector2(1.035,0.960),Vector2(0.995,1.025),Vector2(0.985,1.020),Vector2(0.995,1.005)]
	var tilt := [0.0,0.014,0.026,0.0,-0.019,-0.009]
	var scale_fit:float=data.fit*(MintPlantCombatArt.PAIR_SCALE if dual else 1.0)
	meal.texture=data.texture
	meal.offset=-data.pivot
	meal.scale=Vector2.ONE*scale_fit*squish[phase]
	meal.rotation=tilt[phase]


func _sweep_pose(h: Dictionary, plant: MintPlant, sweep: Dictionary, now: float, proj_scale_x: float, hurt: float, drive: float) -> void:
	var elapsed := now - float(sweep.start)
	var turn := MintPlantActions.CHOMP_EXTEND_MS
	var finish := turn + MintPlantActions.CHOMP_RETURN_MS
	var returning := smoothstep(turn, finish, elapsed)
	var carry := smoothstep(0.0, 52.0, elapsed) * (1.0 - smoothstep(finish - 52.0, finish, elapsed))
	var close := smoothstep(turn - 18.0, turn + 52.0, elapsed)
	var ate := bool(sweep.ate)
	var neck: Bone2D = h.neck
	var head: Bone2D = h.head
	var upper: Bone2D = h.upper
	var lower: Bone2D = h.lower
	var facing: float = h.facing
	# Follow the same outward crossing as the battle. Bend into the reach
	# and settle back to the current idle/digest pose at either endpoint.
	var distance := absf(float(sweep.mouth_x) - plant.bounds.get_center().x) * proj_scale_x / maxf(scale.x, 0.01)
	var rest: Vector2 = h.rest_head
	var reach := maxf(rest.x, distance - float(h.mouth_tip) - h.facing*float(h.foot.x))
	neck.transform = Transform2D(facing * (drive - hurt) * (1.0 - carry), Vector2(facing, 1.0), 0.0, h.foot)
	head.position.x = lerpf(rest.x,reach,carry)
	head.rotation = lerpf(head.rotation, lerpf(-0.03, 0.02, close), carry)
	var fullness := smoothstep(turn, turn + 100.0, elapsed) if ate else 0.0
	head.scale = Vector2.ONE.lerp(head.scale, fullness)
	var closed := 0.0 if ate else lerpf(0.19, 0.80, smoothstep(0.25, 1.0, returning))
	var opening := lerpf(1.35, closed, close)
	upper.rotation = lerpf(upper.rotation, -0.07 * opening, carry)
	lower.rotation = lerpf(lower.rotation, -0.69 + 0.65 * opening, carry)
