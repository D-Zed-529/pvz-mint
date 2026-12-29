extends Node2D
## Local skinning for the four field_meal panels. Coordinates relative to (72,72) of each tile.
const SHEET := MintZombieVisuals.FIELD_MEAL
const INK := Color("#271710")
const SKIN := Color("#b29c72")
# A body owns its proportions, not its atlas address. Intact and cracked
# helmets share the same joints, cut and sockets. 'spent' excludes pole-in-hand.
# Joints: mouth, far/near shoulder, far/near wrist, radius (in tile units).
const BODIES := {
	"football":{"cut":0, "crown":Vector2(173,-56), "length":74.0, "shoulder":Color("#963322"), "pad":true,
		"skin":[Vector2(164,175),Vector2(214,198)],
		"joints":[Vector2(120,81), Vector2(141,133), Vector2(237,162), Vector2(70,150), Vector2(147,161), 21]},
	"imp":{"cut":1, "crown":Vector2(176,-52), "length":79.0, "shoulder":Color("#994c2c"),
		"skin":[Vector2(147,149),Vector2(187,185)],
		"joints":[Vector2(121,77), Vector2(136,125), Vector2(212,153), Vector2(77,128), Vector2(134,139), 16]},
	"pole_vault":{"cut":2, "crown":Vector2(148,-39), "length":79.0, "spent":true,
		"skin":[Vector2(145,175),Vector2(182,198)],
		"joints":[Vector2(116,108), Vector2(136,141), Vector2(212,117), Vector2(52,151), Vector2(121,164), 16]}
}
# Follow the contour from the upper lip around the sleeve to the hem.
const CUTS := [
	[0,63, 79,82, 95,67, 142,76, 142,92, 156,108, 171,144, 198,161, 208,176, 242,188, 223,221, 155,195, 138,190, 137,218, 0,218],
	[0,51, 83,59, 104,65, 148,73, 154,107, 156,133, 183,152, 192,146, 222,162, 204,191, 186,203, 150,181, 146,206, 0,206],
	[0,84, 69,96, 109,96, 131,100, 130,124, 140,142, 153,139, 167,154, 180,157, 194,140, 214,136, 219,181, 185,219, 158,206, 0,228],
]
const GRIPS := [
	[40,89, 77,84, 92,65, 142,73, 143,91, 157,106, 165,141, 172,149, 146,181, 99,151, 94,144, 91,161, 52,168, 33,126],
	[41,71, 70,71, 75,55, 105,61, 150,70, 156,112, 153,141, 126,151, 100,119, 88,130, 70,140, 40,108],
	[21,94, 60,100, 75,92, 131,100, 128,115, 141,137, 136,167, 110,177, 84,145, 74,144, 57,165, 25,143],
]
var kit: Texture2D
var profile: Dictionary
var profile_id: String
var origin: Vector2
var body: PackedVector2Array
var hands: PackedVector2Array
var fingers: Array[PackedVector2Array]
var food := 0.0
var jaw := 0.0
var reach := 0.0
var chew := 0.0
var carry := 0.0
var wrist := Vector2.ZERO
var lips := Vector2.ZERO
var last_sample := -1.0
var held_sample := -1.0
var thaw_at := -1.0
var thaw_time := 0.0
var held_bite := 0.0
var recovery := {}

func _points(coords: Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in range(0, coords.size(), 2): points.append(Vector2(coords[i], coords[i+1]))
	return points

static func accepts(actor: MintZombie) -> bool:
	return BODIES.has(actor.id) and (actor.upgraded or not BODIES[actor.id].get("spent", false))

func fit(sprite: Sprite2D, actor_id: String) -> void:
	profile_id = actor_id
	profile = BODIES[actor_id]
	var panel: int = profile.cut
	kit = sprite.texture
	var crop: Rect2 = sprite.texture.region
	origin = (crop.position / 512.0).floor() * 512.0 + Vector2(72,72)
	position = origin - crop.get_center()
	body = PackedVector2Array([Vector2(0,-71)])
	body.append_array(_points(CUTS[panel]))
	body.append_array(PackedVector2Array([Vector2(0,435), Vector2(430,435), Vector2(430,-71)]))
	hands = _points(GRIPS[panel])
	# The two gloves close independently after the leaf disappears.
	fingers = [
		_points([[39,87,74,83,91,96,95,122,91,140,94,156,55,172,34,126],
			[42,72,81,74,97,88,92,108,87,120,94,135,69,142,42,111],
			[21,94,64,101,77,110,74,132,64,146,70,153,54,165,24,142]][panel]),
		_points([[101,110,118,94,135,91,156,104,172,149,146,181,100,143,96,130],
			[102,112,114,91,131,85,147,92,156,119,154,139,132,151,111,136],
			[87,124,101,114,115,113,129,119,141,137,137,166,112,179,86,145]][panel])
	]

# The upper patch has weight 1 above y=120, including the helmet. Use the
# displayed sample (also during freeze/thaw), not the invisible source sprite.
func _head_world(rest: Vector2) -> Vector2:
	return to_global(rest + lips - Vector2(profile.joints[0]))

func crown_world() -> Vector2:
	return _head_world(profile.crown)

func head_mark_world(sprite_local: Vector2) -> Vector2:
	return _head_world(sprite_local - position)

func hold(last_bite: float) -> void:
	if held_sample < 0.0: held_bite = last_bite
	held_sample = last_sample
	thaw_at = -1.0

func cancel_hold() -> void:
	held_sample = -1.0
	recovery.clear()

func pose(age: float, interval: float, height: float, clock: float, last_bite: float) -> void:
	synced = false
	bite_pose = false
	if held_sample >= 0.0:
		if thaw_at < 0.0:
			thaw_at = clock
			thaw_time = minf(180.0, interval - age)
			if last_bite > held_bite:
				# A real bite already landed on thaw. Lift from the actual frozen
				# grip during the existing follow-through, without delaying damage.
				thaw_time = 135.0
				recovery = {"wrist":wrist,"lips":lips,"jaw":jaw,"food":food,"reach":reach,"carry":carry}
		if clock - thaw_at >= thaw_time or (recovery.is_empty() and age < held_sample):
			cancel_hold()
		elif recovery.is_empty():
			# Ordinary thaw still catches up on the original curve before impact.
			age = lerpf(held_sample, age, (clock - thaw_at) / thaw_time)
	last_sample = age
	# Quantize only the visual sample, never the hit deadline. Avoid wrapping before damage.
	age = floorf(age * 0.06) / 0.06
	var phase := age / interval
	carry = smoothstep(0.59,0.96,phase)
	if phase < 0.45: carry = 1.0 - smoothstep(0.12,0.39,phase)
	reach = smoothstep(0.30,0.58,phase) * (1.0 - smoothstep(0.59,0.93,phase))
	chew = (1.0 - cos(maxf(0.0,age - 51.0) * TAU / 156.0)) * 0.5 * (1.0 - smoothstep(220.0,460.0,age))
	food = smoothstep(0.50,0.61,phase) if phase > 0.4 else 1.0 - smoothstep(0.0,83.0,age)
	jaw = smoothstep(0.52,0.84,phase) * (1.0 - smoothstep(0.94,1.0,phase)) + chew * 0.55
	var low := snappedf(clampf((height - 222.0) / 103.0, 0.0, 1.0),0.125)
	lips = profile.joints[0] + Vector2(-26,21 + 68*low) * reach + Vector2(2,6) * chew
	wrist = lips + Vector2(-24,26) + Vector2(-42,56) * (1.0 - carry) + Vector2(-15,10 + 56*low) * reach
	if not recovery.is_empty():
		var t := (clock - thaw_at) / thaw_time
		lips = Vector2(recovery.lips).lerp(lips,t)
		wrist = Vector2(recovery.wrist).lerp(wrist,t)
		reach = lerpf(recovery.reach,reach,t)
		carry = lerpf(recovery.carry,carry,t)
		jaw = lerpf(recovery.jaw,jaw,t)
		food = lerpf(recovery.food,food,smoothstep(0.58,1.0,t))
	queue_redraw()

# Distinct arrival/readiness for the three existing rigs. Time only samples
# authored wrist/body poses: the damage event, not the motion, closes the jaw.
const SYNC_STYLE := {
	"football": {"lead":560.0,"reach":Vector2(-58,56),"mouth":Vector2(-10,24),"brace":Vector2(22,18),"nod":Vector2(-12,7),"recover":440.0},
	"imp": {"lead":450.0,"reach":Vector2(-52,51),"mouth":Vector2(-16,19),"brace":Vector2(20,23),"nod":Vector2(-10,10),"recover":330.0},
	"pole_vault": {"lead":620.0,"reach":Vector2(-53,66),"mouth":Vector2(-16,24),"brace":Vector2(28,25),"nod":Vector2(-14,5),"recover":480.0},
}
var bite_pose := false
var synced := false
var far_move := Vector2.ZERO
var near_move := Vector2.ZERO

func pose_synced(now: float, until_hit: float, since_hit: float, interval: float, height: float, first: bool) -> void:
	synced = true
	var style: Dictionary = SYNC_STYLE[profile_id]
	var joints: Array = profile.joints
	var base_lips: Vector2 = joints[0]
	var lead := minf(float(style.lead), interval * 0.48)
	# A projected deadline may show a reach or an open mouth, never a bite
	# indicator. At impact the snapped drawing skips the normal visual interpolation.
	bite_pose = is_zero_approx(since_hit)
	var progress := 0.0 if is_inf(until_hit) else clampf(1.0 - until_hit / lead, 0.0, 1.0)
	if first and progress < 1.0: progress *= smoothstep(0.0, 0.28, progress)
	var back := 0.0 if is_inf(since_hit) else 1.0 - smoothstep(30.0, float(style.recover), since_hit)
	if bite_pose: back = 1.0
	var outward := smoothstep(0.02,0.43,progress) * (1.0 - smoothstep(0.51,0.93,progress))
	var inward := smoothstep(0.44,1.0,progress)
	var tuck := maxf(inward,back)
	var nod := maxf(outward * 0.75, tuck)
	var ground_bias := clampf((height - 222.0) / 103.0,0.0,1.0)
	var from := Vector2(joints[4]) + Vector2(9,30)
	var reach_target := base_lips + Vector2(style.reach) + Vector2(0,39.0 * ground_bias)
	var lip_at := base_lips + Vector2(style.nod) * nod
	var target := from.lerp(reach_target,outward).lerp(lip_at + Vector2(style.mouth),tuck)
	var brace := Vector2(joints[3]) + Vector2(style.brace) + Vector2(-5, -13) * outward
	if profile_id == "football": brace += Vector2(-15,-4) * outward
	if profile_id == "pole_vault": brace += Vector2(-19,9) * outward
	if held_sample >= 0.0:
		if bite_pose:
			cancel_hold()
		else:
			if thaw_at < 0.0: thaw_at = now
			var thaw := smoothstep(0.0, minf(140.0,maxf(30.0,until_hit)), now-thaw_at)
			if thaw >= 1.0:
				cancel_hold()
			else:
				lip_at = lips.lerp(lip_at,thaw)
				target = wrist.lerp(target,thaw)
				brace = (Vector2(joints[3]) + far_move).lerp(brace,thaw)
	lips = lip_at.snapped(Vector2.ONE)
	wrist = target.snapped(Vector2.ONE)
	far_move = brace.snapped(Vector2.ONE) - Vector2(joints[3])
	near_move = wrist - Vector2(joints[4])
	reach = snappedf(outward,0.125)
	carry = snappedf(tuck,0.125)
	food = 0.0
	chew = back
	# Hold the compact follow-through briefly, but only the actual damage
	# sample reports bite_pose. A deadline alone keeps the jaw open.
	jaw = 0.0 if bite_pose else snappedf(maxf(smoothstep(0.39, 0.88,progress) * 0.92,
		smoothstep(45.0, 110.0, since_hit) * (1.0-smoothstep(110.0,240.0,since_hit))*0.20 if not is_inf(since_hit) else 0.0),0.0625)
	last_sample = clampf(since_hit,0.0,interval) if not is_inf(since_hit) else maxf(0.0, interval - until_hit)
	queue_redraw()

func release_grip(start: Vector2, leaf: float, recoil: float, fall: float) -> void:
	bite_pose = false
	wrist = start.lerp(lips + Vector2(-74,0), recoil).lerp(lips + Vector2(30,140), fall)
	food = leaf * (1.0 - recoil)
	jaw = recoil * (1.0 - fall)
	if synced: near_move = wrist - Vector2(profile.joints[4])
	queue_redraw()

# One indexed batch per kit and pose, shared even if the next runner arrives later.
const CACHE_LIMIT := 512
static var batches := {}
static var oldest := 0
static var order: Array = []
var positions := PackedVector2Array()
var indices := PackedInt32Array()
var colors := PackedColorArray()
var texels := PackedVector2Array()
## White of the eye on the intact helmet panel (no mipmaps), for solid fills.
const WHITE_UV := Vector2(175.5 / 1024.0, 85.5 / 1536.0)

func _draw() -> void:
	var key := [origin,profile_id,lips,wrist,jaw,food,reach,synced,far_move,near_move,snappedf(carry,0.125)]
	if not batches.has(key):
		if batches.size() >= CACHE_LIMIT:
			batches.erase(order[oldest])
			order[oldest] = key
			oldest = (oldest+1) % CACHE_LIMIT
		else:
			order.append(key)
		positions.clear()
		indices.clear()
		colors.clear()
		texels.clear()
		_build()
		batches[key] = [indices,positions,colors,texels]
	var data: Array = batches[key]
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),data[0],data[1],data[2],data[3],
		PackedInt32Array(),PackedFloat32Array(),SHEET.get_rid())

func _poly(points: PackedVector2Array, color: Color, uv := PackedVector2Array(), convex := true) -> void:
	var offset := positions.size()
	if convex:
		for i in range(2,points.size()):
			indices.append(offset)
			indices.append(offset+i-1)
			indices.append(offset+i)
	else:
		for index in Geometry2D.triangulate_polygon(points): indices.append(offset+index)
	positions.append_array(points)
	for i in points.size():
		colors.append(color)
		texels.append(WHITE_UV if uv.is_empty() else uv[i])

func _disc(center: Vector2, radius: float, color: Color) -> void:
	var ring := PackedVector2Array()
	for i in 12: ring.append(center+Vector2.from_angle(TAU*i/12.0)*radius)
	_poly(ring,color)

func _band(a: Vector2, b: Vector2, color: Color, width: float) -> void:
	var n := (b-a).normalized().orthogonal()*width*0.5
	_poly(PackedVector2Array([a+n,b+n,b-n,a-n]),color)

func _tooth(rect: Rect2, color: Color) -> void:
	var x := Vector2(rect.size.x,0)
	_poly(PackedVector2Array([rect.position,rect.position+x,rect.end,rect.end-x]),color)

func _patch(points: PackedVector2Array, shift: Vector2, torso := false, scale_around := Vector2.ZERO) -> void:
	var uv := PackedVector2Array()
	var vertices := PackedVector2Array()
	for point in points:
		uv.append((point + origin) / SHEET.get_size())
		var weight := 1.0 - smoothstep(120.0,330.0,point.y) if torso else 1.0
		var xy := point + shift * weight
		vertices.append(xy if scale_around == Vector2.ZERO else scale_around.lerp(xy,food))
	_poly(vertices,Color.WHITE,uv,false)

# Reuse skin from the near forearm. Rounded ends cover the joint throughout flexion.
func _bone(a: Vector2, b: Vector2, r: float, far: bool) -> void:
	var shade := 0.23 if far else 0.0
	var axis := (b-a).normalized()
	var normal := axis.orthogonal()
	var verts := PackedVector2Array()
	var uv := PackedVector2Array()
	var start: Vector2 = profile.skin[0]
	var end: Vector2 = profile.skin[1]
	var side := (end-start).normalized().orthogonal()
	for point in [Vector2(0,-0.62),Vector2(0.27,-1),Vector2(0.77,-0.94),Vector2(1,-0.74),
			Vector2(1,0.74),Vector2(0.7,1),Vector2(0.28,0.89),Vector2(0,0.62)]:
		verts.append(a.lerp(b,point.x) + normal*r*point.y)
		uv.append((origin + start.lerp(end,point.x) + side*point.y*r*0.59) / SHEET.get_size())
	for p in [a,b]: _disc(p,r*0.79,SKIN.darkened(shade + 0.06))
	_poly(verts,Color.WHITE.darkened(shade),uv)

func _arm(a: Vector2, b: Vector2, r: float, far: bool) -> void:
	var axis := b - a
	var length := float(profile.length) + 28.0 * reach
	var elbow := a.lerp(b,0.51) + axis.normalized().orthogonal() * sqrt(maxf(0.0, length*length - axis.length_squared()*0.25))
	for p in [a,elbow,b]: _disc(p,r+3,INK)
	_band(a,elbow,INK,r*2+7)
	_band(elbow,b,INK,r*2+7)
	_bone(a,elbow,r,far)
	_bone(b,elbow,r,far)

# Rigid upper and forearm links. Pick elbow branch independently for the
# two arms so the guard arm never folds through the one taking the food.
const LINKS := {
	"football":[Vector2(65,58),Vector2(86,85)],
	"imp":[Vector2(47,54),Vector2(62,66)],
	"pole_vault":[Vector2(65,68),Vector2(80,87)],
}

func _arm_track(shoulder: Vector2, goal: Vector2, far: bool) -> Array[Vector2]:
	var lengths: Vector2 = LINKS[profile_id][int(not far)]
	var delta := goal - shoulder
	var axis := delta.normalized() if delta.length_squared() > 0.01 else Vector2.LEFT
	var distance := clampf(delta.length(),absf(lengths.x-lengths.y)+6.0,lengths.x+lengths.y-5.0)
	var along := (lengths.x * lengths.x - lengths.y * lengths.y + distance * distance) / (2.0 * distance)
	var bend := sqrt(maxf(0.0,lengths.x*lengths.x-along*along))
	var normal := axis.orthogonal()
	if normal.y < 0.0: normal = -normal
	var elbow := shoulder + axis * along + normal * bend
	return [shoulder, elbow, shoulder + axis * distance]

func _articulated_hand(at: Vector2, forearm: Vector2, radius: float, far: bool, fold: float) -> void:
	var turn := forearm.angle() + (0.23 if far else -0.38) * fold
	if profile_id == "football": turn += -0.16 if far else 0.18
	var unit := Vector2.from_angle(turn)
	var side := unit.orthogonal()
	var palm := at + unit * (radius * 0.56)
	var spread := 1.0 - fold * 0.17
	var glove := profile_id == "football"
	var light := Color("#ae5140") if glove else Color("#bdaa7c")
	var deep := Color("#743227") if glove else Color("#77775b")
	if far: light = light.darkened(0.20); deep = deep.darkened(0.21)
	var outer := PackedVector2Array()
	var inset := PackedVector2Array()
	for point in [Vector2(-0.74,-0.52),Vector2(-0.30,-0.84),Vector2(0.50,-0.94),Vector2(0.88,-0.69),
		Vector2(1.01,-0.22),Vector2(0.94,0.28),Vector2(0.69,0.67),Vector2(0.23,0.70),
		Vector2(-0.21,0.48),Vector2(-0.65,0.53)]:
		var q: Vector2 = unit * point.x * radius + side * point.y * radius * spread
		outer.append(palm + q * 1.14)
		inset.append(palm + q)
	_poly(outer,INK,PackedVector2Array(),false)
	_poly(inset,deep,PackedVector2Array(),false)
	_disc(palm - unit * radius * 0.08 - side * radius * 0.26, radius * 0.54, light)
	# Four knuckles read as a fist and not as one pale rectangle. The thumb
	# crosses the fingers exactly when the curled wrist brings it to the lip.
	for i in 3:
		var knuckle := palm + unit * (radius * (0.24+i*0.23)) - side * (radius * 0.28)
		_band(knuckle,knuckle + side * (radius * 0.55),deep.darkened(0.18),maxf(1.0,radius*0.09))
	var thumb := palm - unit * radius * 0.12 + side * radius * 0.49
	_band(thumb,thumb + unit * radius * (0.68+fold*0.07) - side * radius * 0.11, INK,radius*0.37)
	_band(thumb,thumb + unit * radius * (0.62+fold*0.07) - side * radius * 0.10, light,radius*0.23)

func _draw_articulated(shoulder: Vector2, goal: Vector2, radius: float, far: bool) -> void:
	var joints := _arm_track(shoulder,goal,far)
	var a := joints[0]
	var elbow := joints[1]
	var w := joints[2]
	_band(a,elbow,INK,radius*1.75+4.0)
	_band(elbow,w,INK,radius*1.53+4.0)
	_disc(elbow,radius*0.88+2.0,INK)
	_bone(a,elbow,radius*0.85,far)
	_bone(w,elbow,radius*0.74,far)
	if profile_id == "football":
		var cuff := w.lerp(elbow,0.21)
		_band(w,cuff,INK,radius*1.40)
		_band(w,cuff,Color("#843328") if far else Color("#a44636"),radius*1.10)
	_articulated_hand(w,(w-elbow).normalized(),radius*0.73,far,carry if not far else 0.78)

func _build() -> void:
	var j: Array = profile.joints
	var shift: Vector2 = lips - j[0]
	var move: Vector2 = wrist - j[0] - Vector2(-24,38)
	var back_move := far_move if synced else move
	var front_move := near_move if synced else move
	if synced:
		var raise := Vector2(4.0 * carry,-(7.0 + reach * 8.0))
		_draw_articulated(Vector2(j[1])+shift+raise,Vector2(j[3])+back_move,j[5],true)
	else:
		_arm(j[1]+shift,j[3]+back_move,j[5],true)
	if profile.has("shoulder"):
		_disc(Vector2(191,162)+shift,52,INK)
		_disc(Vector2(191,162)+shift,48,profile.shoulder)
	_patch(body,shift,true)
	# Restore the lip behind the leaf; the lower teeth travel with the jaw.
	var chin := lips + Vector2(1, -15 + 34*jaw)
	_band(lips+Vector2(-13,-10),chin+Vector2(12,0),INK,46.0)
	_band(lips+Vector2(-11,-11),chin+Vector2(12,0),Color("#592419"),36.0)
	if jaw > 0.35: _disc(chin+Vector2(10,-2),10,Color("#b85038"))
	_band(chin+Vector2(-15,21),chin+Vector2(14,22),INK,13.0)
	_band(chin+Vector2(-21,14),chin+Vector2(19,17),INK,19.0)
	_band(chin+Vector2(-20,15),chin+Vector2(18,17),SKIN,12.0)
	for i in 2:
		_tooth(Rect2(chin+Vector2(-15+i*18,0),Vector2(16,14)),INK)
		_tooth(Rect2(chin+Vector2(-12+i*18,2),Vector2(11,9)),Color("#eee0b6"))
	if profile.get("pad",false):
		_band(Vector2(168,174)+shift,Vector2(199,186)+shift,Color("#822d21"),31)
	if synced:
		var raise := Vector2(-6.0 * reach,-(9.0 * reach + 8.0 * carry))
		_draw_articulated(Vector2(j[2])+shift+raise,Vector2(j[4])+front_move,j[5],false)
		return
	_arm(j[2]+shift,j[4]+front_move,j[5],false)
	if food > 0.0:
		var leaf := wrist + Vector2(0,-25)
		_patch(hands,move,false,leaf)
	if food < 1.0:
		for i in 2: _patch(fingers[i],(back_move if i == 0 else front_move)+Vector2((1-i*2)*6,0)*(1.0-food))

