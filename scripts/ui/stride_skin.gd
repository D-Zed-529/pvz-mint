extends Skeleton2D
## Rigid painted cutouts for ground travel. Only the wings use a deforming
## atlas mesh. Combat cels remain available for bite, skill and defeat poses.
const Mallet := preload("res://scripts/ui/giant_hammer_rig.gd")
const SkinKit := preload("res://scripts/ui/painted_skin.gd")
const Gait := preload("res://scripts/ui/street_gait.gd")
const Patterns := preload("res://scripts/ui/stride_parts.gd")
const CENTER := Vector2(500, 500)
const GRID := Vector2i(16, 20)
static var bindings := {}
var hammer: Mallet
var mesh: Polygon2D
var uv_cache := {}
var body: Sprite2D
var flight_cel: Texture2D
var ink := Color.WHITE
var key: String
var joints: Array[Bone2D]
var pieces: Array[Polygon2D]
var pattern: Dictionary
var legs: Array[Leg]
var support := -1
var run := 0.0
var phase := 0.0
var half_step := 0.0
var forward := -1.0
var fit := 1.0

# Bind once in rig space, including the tiny rounding differences introduced
# by parenting the joints. The hammer may retarget the same ankles mid-step.
class Leg:
	var length: float
	var depth: float
	var level: float
	var max_reach_squared: float
	var hip: Vector2
	var upper: Vector2
	var lower: Vector2
	var upper_length: float
	var lower_length: float
	var ankle: Vector2
	var roll: float

	func _init(span: float, thickness: float, angle: float) -> void:
		length = span
		depth = thickness
		level = angle
		max_reach_squared = pow(span*0.99,2)

	func bind(thigh: Bone2D, shin: Bone2D, shoe: Bone2D) -> void:
		hip = thigh.rest.origin
		upper = shin.rest.origin
		lower = shoe.rest.origin
		upper_length = upper.length()
		lower_length = lower.length()

func release() -> void:
	if visible:
		body.self_modulate = ink
		hide()

func bind(sprite: Sprite2D, costume: String, span: float) -> void:
	body = sprite
	body.add_child(self)
	key = costume
	if key == "winged":
		_bind_flight()
		return
	pattern = Patterns.pattern(key)
	fit = span / float(pattern.height)
	forward = 1.0 if pattern.get("right",false) else -1.0
	var center: Vector2 = pattern.center
	var neck: Vector2 = pattern.neck
	var spine := center.lerp(neck,0.44)
	var specs := [["Pelvis",-1,center,spine],["Chest",0,spine,neck],["Head",1,neck,pattern.top]]
	var count := 4 if key == "wild_dog" else 2
	for i in count:
		var part: Dictionary = pattern.leg if i < 2 else pattern.rear
		var hip: Vector2 = part.hip
		var top: Vector2 = part.knee - hip
		var bottom: Vector2 = part.ankle - part.knee
		var joint := specs.size()
		var pivot: Vector2 = center + Vector2.RIGHT * pattern.separation * 0.58 * (1 if i%2 else -1)
		if count == 4: pivot = hip
		var label := ["Far","Near","FarBack","NearBack"][i] as String
		specs.append([label+"Thigh",0,pivot,pivot+top])
		specs.append([label+"Shin",joint,pivot+top,pivot+top+bottom])
		specs.append([label+"Boot",joint+1,pivot+top+bottom,pivot+top+bottom+Vector2(30*forward,part.depth)])
		legs.append(Leg.new(top.length()+bottom.length(),part.depth,part.level))
	half_step = legs[0].length * (0.42 if count == 4 else 0.38)
	for arm: Array in pattern.get("arms",[]):
		specs.append(["Arm"+str(specs.size()),1,arm[0],arm[0]+Vector2.DOWN*80])
	if pattern.has("tail"):
		specs.append(["Tail",1,pattern.tail[0],pattern.tail[0]+Vector2.RIGHT*90])
	if key == "gargantuar": Mallet.append_bones(specs)
	joints = SkinKit.joints_for(self, specs, center)
	use_parent_material = true
	for bone in joints: bone.use_parent_material = true
	for i in count*3: joints[3+i].show_behind_parent = true
	# Both legs sit behind the jacket. Lower limbs draw first so the cuffs
	# cover the pivot without needing a stretchable bridge across the knee.
	for i in count:
		var part: Dictionary = pattern.leg if i < 2 else pattern.rear
		var cloth: Texture2D = pattern.get("leg_texture",pattern.texture)
		var n := 3+i*3
		legs[i].bind(joints[n],joints[n+1],joints[n+2])
		if pattern.has("lining"):
			_cut(n,part.hip,pattern.lining,cloth,i%2==0)
			pieces.back().polygon = PackedVector2Array([Vector2(-40,-5),Vector2(24,-10),
				Vector2(50,20),Vector2(44,65),Vector2(-3,72),Vector2(-32,39)])
			# Draw the lining behind both the cuff and painted thigh.
			joints[n].move_child(pieces.back(),0)
			pieces.back().show_behind_parent = true
		_cut(n+2,part.ankle,part.boot,cloth,i%2==0)
		_cut(n+1,part.knee,part.lower,cloth,i%2==0)
		_cut(n,part.hip,part.upper,cloth,i%2==0)
	_cut(1,spine,pattern.shirt,pattern.texture)
	_cut(2,neck,pattern.face,pattern.texture)
	var index := 3+count*3
	for arm: Array in pattern.get("arms",[]):
		_cut(index, arm[0], arm[2], pattern.texture)
		index += 1
	if pattern.has("tail"): _cut(index,pattern.tail[0],pattern.tail[1],pattern.texture)
	if key == "gargantuar":
		hammer = Mallet.new()
		hammer.bind(self)
	if pattern.has("item"): _cut(1,spine,pattern.item,pattern.texture)

func _cut(index: int, pivot: Vector2, outline: Array, source: Texture2D, far := false) -> void:
	var part := Polygon2D.new()
	var region := Rect2(Vector2.ZERO, source.get_size())
	if source is AtlasTexture:
		region = source.region
		part.texture = source.atlas
	else:
		part.texture = source
	var vertices := PackedVector2Array()
	var uv := PackedVector2Array()
	for i in range(0,outline.size(),2):
		var pt := Vector2(outline[i],outline[i+1])
		vertices.append(pt-pivot)
		uv.append(region.position + (pt*(region.size.y/400.0)).clamp(Vector2.ONE*0.5,region.size-Vector2.ONE*0.5))
	part.polygon = vertices
	part.uv = uv
	part.texture_filter = body.texture_filter
	if far: part.modulate = Color(0.73,0.76,0.78)
	part.use_parent_material = true
	joints[index].add_child(part)
	pieces.append(part)

func crown_world() -> Vector2:
	return joints[2].to_global(Vector2(pattern.top)-Vector2(pattern.neck))

func sole_world(i: int) -> Vector2:
	var shoe := joints[5+i*3]
	return shoe.to_global(Vector2(0,legs[i].depth).rotated(-legs[i].level))

func advance(actor: Node2D, facing: int, anchor: Vector2, travel: float, dt: float, frozen: bool, stroke: float) -> void:
	if key == "winged":
		_fly(stroke,frozen)
		return
	# Undo the held source cel's crop, rotation and scale, including the
	# newspaper parent. Work in the actor's foot space even across cel cuts.
	var mirror := float(facing) * forward
	transform = body.global_transform.affine_inverse() * actor.global_transform * Transform2D(0.0,Vector2(mirror*fit,fit),0.0,anchor)
	ink = body.self_modulate
	modulate = ink
	body.self_modulate.a = 0.0
	if not frozen or support < 0:
		_pose(travel / fit,dt)
	show()

func _pose(distance: float, dt: float) -> void:
	if dt > 0.0: run = Gait.pace(run,dt,distance*2.5/dt)
	phase = fposmod(phase + distance / (4.0*half_step),1.0)
	support = int(phase >= 0.5)
	var beat := fposmod(phase*2.0,1.0)
	var heavy := key == "gargantuar"
	var power := (0.80 + 0.47*run) * (0.72 if heavy else 1.0)
	var swing := sin(TAU*phase-PI*0.5)
	var lift := Gait.flight(beat).y
	var reach: float = legs[0].length
	var height: float = reach * (0.862 + (0.060*lift - 0.036*sin(TAU*beat))*power) + float(legs[0].depth)
	var sway := reach*0.031 * sin(TAU*phase)*power
	var torso := joints[0]
	for i in legs.size():
		var leg := legs[i]
		var rear := i >= 2
		var cycle := fposmod(phase + 0.5*(i%2) + (0.57 if rear else 0.0),1.0)
		var u := fposmod(cycle*2,1.0)
		var flight := Gait.flight(u) if cycle >= 0.5 else Vector3.ZERO
		var offset := forward*half_step * ((2*flight.x-1.0) if cycle>=0.5 else (1.0-2*u))
		var hip := leg.hip
		var ankle := Vector2(offset, -leg.depth - reach*0.25*flight.y*power)
		if legs.size()==4: ankle.x += hip.x + (10 if rear else -10)
		leg.ankle = ankle
		leg.roll = leg.level + forward * 0.58*flight.z*power
		# Sink the pelvis to respect reach instead of pulling a foot off
		# the lawn or stretching the two bones at long strides.
		var dx := ankle.x - hip.x - sway
		height = minf(height,sqrt(maxf(0.0,leg.max_reach_squared-dx*dx)) - ankle.y + hip.y)
	torso.position = Vector2(sway,-height)
	var lean := (0.042*swing + forward*0.046*run)*power
	joints[1].rotation = lean
	joints[2].rotation = -0.65*lean + 0.024*sin(TAU*phase-0.5)*power
	for i in legs.size(): _place_leg(i)
	var index := 3+legs.size()*3
	for arm: Array in pattern.get("arms",[]):
		joints[index].rotation = -arm[1]*power*sin(TAU*phase-1.85)
		index += 1
	if pattern.has("tail"): joints[index].rotation = 0.20*sin(TAU*phase+0.7)

func _place_leg(i: int) -> void:
	var thigh := joints[3+i*3]
	var shin := joints[4+i*3]
	var shoe := joints[5+i*3]
	var leg := legs[i]
	var hip := joints[0].transform * leg.hip
	var ankle := leg.ankle
	var bend := forward if key=="wild_dog" and i<2 else -forward
	var knee := SkinKit.solve_joint(hip,ankle,leg.upper_length,leg.lower_length,bend)
	var upper := leg.upper.angle_to(knee-hip)
	var lower := leg.lower.angle_to(ankle-knee)
	thigh.rotation = upper
	shin.rotation = lower - upper
	shoe.rotation = leg.roll - lower


# Winged actors never plant a foot. Retain the original wingbeat cels,
# with independent leg follow-through driven by the airborne stroke.
func _bind_flight() -> void:
	mesh = Polygon2D.new()
	var hip := 576.0
	var divide := 530.0
	var ankle := 918.0
	var mid := Vector2(500, hip)
	var spine := Vector2(500, hip - 130)
	var neck := Vector2(490, hip - 264)
	var specs := [["Pelvis",-1,mid,spine],["Ribs",0,spine,neck],["Head",1,neck,neck-Vector2(35,157)]]
	for i in 2:
		var x := divide + (165.0 if i else -165.0)
		var root := Vector2(x, hip)
		var knee := Vector2(x, lerpf(hip,ankle,0.48))
		var heel := Vector2(x,ankle)
		var prefix := "Right" if i else "Left"
		specs.append([prefix+"Thigh",0,root,knee])
		specs.append([prefix+"Shin",3 + 3*i,knee,heel])
		specs.append([prefix+"Boot",4 + 3*i,heel,heel+Vector2(-70,22)])
	joints = SkinKit.joints_for(self, specs, CENTER)
	add_child(mesh)
	if bindings.is_empty(): bindings = _bind_grid(hip, divide, ankle)
	SkinKit.attach(mesh, self, joints, null, bindings)
	mesh.texture_filter = body.texture_filter

static func _bind_grid(hip: float, divide: float, ankle: float) -> Dictionary:
	var vertices := PackedVector2Array()
	var weights: Array[PackedFloat32Array] = []
	var cells: Array[PackedInt32Array] = []
	for i in 9: weights.append(PackedFloat32Array())
	for y in GRID.y + 1:
		for x in GRID.x + 1:
			var p := Vector2(x,y) * 1000.0 / Vector2(GRID)
			vertices.append(p - CENTER)
			var leg := smoothstep(hip - 23, hip + 88, p.y)
			var head := 1.0 - smoothstep(hip - 309, hip - 191, p.y)
			var torso := 1.0 - smoothstep(hip - 167, hip - 30, p.y)
			weights[0].append(1.0 - torso - leg)
			weights[1].append(torso - head)
			weights[2].append(head)
			var t := (p.y - hip) / (ankle - hip)
			var knee := smoothstep(0.24, 0.62, t)
			var boot := smoothstep(0.63, 0.91, t)
			var side := smoothstep(divide - 148, divide + 148, p.x)
			for i in 2:
				var share := leg * (side if i else 1.0 - side)
				weights[3+i*3].append(share * (1.0-knee))
				weights[4+i*3].append(share * (knee-boot))
				weights[5+i*3].append(share * boot)
			if x < GRID.x and y < GRID.y:
				var k := y * (GRID.x+1) + x
				cells.append(PackedInt32Array([k,k+1,k+GRID.x+2,k+GRID.x+1]))
	return {"vertices":vertices,"cells":cells,"weights":weights,"uv":PackedVector2Array()}

func _paint() -> void:
	if flight_cel != body.texture:
		flight_cel = body.texture
		var region := Rect2(Vector2.ZERO, flight_cel.get_size())
		mesh.texture = flight_cel
		if flight_cel is AtlasTexture:
			var tile := flight_cel as AtlasTexture
			mesh.texture = tile.atlas
			region = tile.region
		if not uv_cache.has(region):
			var uv := PackedVector2Array()
			for p in mesh.polygon:
				uv.append(region.position + Vector2.ONE*0.5 + (p+CENTER) * (region.size-Vector2.ONE) / 1000.0)
			uv_cache[region] = uv
		mesh.uv = uv_cache[region]
	if position != body.offset: position = body.offset
	var wing_fit := flight_cel.get_size() * Vector2(-0.001 if body.flip_h else 0.001, 0.001)
	if wing_fit != scale: scale = wing_fit
	ink = body.self_modulate
	mesh.self_modulate = ink
	if mesh.material != body.material: mesh.material = body.material
	body.self_modulate.a = 0.0
	if not visible: show()

func _fly(stroke: float, frozen: bool) -> void:
	_paint()
	if frozen: return
	var angle := TAU*stroke
	var flex := Gait.flight(fposmod(stroke*2.0,1.0))
	var lean := 0.015*sin(angle)
	var dip := (5.0*sin(2.0*angle)-22.0*flex.y)*0.52
	joints[0].position = joints[0].rest.origin + Vector2(3.64*sin(angle),dip)
	joints[1].rotation = lean
	joints[2].rotation = -0.55*lean + 0.009*sin(angle-0.58)
	for i in 2:
		var trail := sin(angle+i*PI+0.42)
		_leg(i,Vector2(26*trail,-16*trail),0.065*trail,-3.68*absf(trail)-2.08*flex.y)

func _leg(i: int, aim: Vector2, roll: float, bend: float) -> void:
	var thigh := joints[3+3*i]
	var shin := joints[4+3*i]
	var shoe := joints[5+3*i]
	var pelvis := joints[0]
	var pivot := pelvis.rest.origin + thigh.rest.origin
	var knee := pivot + shin.rest.origin
	var foot := knee + shoe.rest.origin
	var root := pelvis.transform * thigh.rest.origin
	var target := knee + ((root-pivot) + aim)*0.5 + Vector2(bend,0.0)
	# Translation supplies the joint bend. Only twist the painted trouser
	# a fraction of the angle so folds on the opposite side cannot invert.
	var upper := Transform2D(((target-root).angle() - PI*0.5)*0.16, root)
	var lower := Transform2D(((foot+aim-target).angle() - PI*0.5)*0.16, target)
	thigh.transform = pelvis.transform.affine_inverse() * upper
	shin.transform = upper.affine_inverse() * lower
	shoe.transform = lower.affine_inverse() * Transform2D(roll,foot+aim)
