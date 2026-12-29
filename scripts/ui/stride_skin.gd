extends Skeleton2D
## Interpolate within the original hand-drawn running poses. Coordinates are
## thousandths of the current atlas cell, independent of viewport and zoom.
const SkinKit := preload("res://scripts/ui/painted_skin.gd")
const Gait := preload("res://scripts/ui/street_gait.gd")
const CENTER := Vector2(500, 500)
const GRID := Vector2i(16, 20)
# The weight-bearing shoe in each drawing in playback order. Index 0 is
# screen left in the source image, before hypnosis or other mirroring.
const LOAD := {
	"newspaper":[1,0,1,0], "newspaper_angry":[0,0,0,0],
	"exploder":[0,1,0,1], "pole_vault":[0,1,0,1], "pole_vault_no_pole":[0,1],
	"dancing":[0,0,0,0], "backup_dancer":[0,0,0,0],
	"writer":[1,0,0,0], "miner":[1,1,0,1], "gargantuar":[1,0,0],
}
# Horizontal face centres measured from the painted root in percent of
# height, in the same order as LOAD. The returning pose has its own slot.
const FACE := {
	"newspaper":[-9,3,-11,3], "newspaper_angry":[-12,-5,-11,-5],
	"exploder":[-22,-17,-24,-17], "pole_vault":[-10,-5,-9,-5],
	"pole_vault_no_pole":[-13,-4], "dancing":[5,1,-2,1],
	"backup_dancer":[-2,-7,-4,-7], "writer":[-3,-4,-7,-4],
	"miner":[11,13,12,11], "gargantuar":[14,21,13]
}
static var bindings := {}
var joints: Array[Bone2D]
var mesh := Polygon2D.new()
var cel: Texture2D
var body: Sprite2D
var ink := Color.WHITE
var run := 0.0
var support := -1
var uv_cache := {}

func bind(sprite: Sprite2D, kind: String) -> void:
	body = sprite
	body.add_child(self)
	var hip := 576.0
	var divide := 530.0
	var ankle := 918.0
	match kind:
		"imp":
			hip = 654.0
			divide = 561.0
			ankle = 852.0
		"wild_dog":
			hip = 552.0
			divide = 541.0
			ankle = 868.0
		"miner": divide = 410.0
		"gargantuar": divide = 611.0
		"newspaper": divide = 595.0
		"pole_vault": divide = 462.0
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
	var key := Vector3(hip, divide, ankle)
	if not bindings.has(key): bindings[key] = _bind_grid(hip, divide, ankle)
	SkinKit.attach(mesh, self, joints, null, bindings[key])
	mesh.texture_filter = sprite.texture_filter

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

func release() -> void:
	if visible:
		body.self_modulate = ink
		hide()

func _paint() -> void:
	if cel != body.texture:
		cel = body.texture
		var region := Rect2(Vector2.ZERO, cel.get_size())
		mesh.texture = cel
		if cel is AtlasTexture:
			var tile := cel as AtlasTexture
			mesh.texture = tile.atlas
			region = tile.region
		if not uv_cache.has(region):
			var uv := PackedVector2Array()
			for p in mesh.polygon:
				uv.append(region.position + Vector2.ONE*0.5 + (p+CENTER) * (region.size-Vector2.ONE) / 1000.0)
			uv_cache[region] = uv
		mesh.uv = uv_cache[region]
	if position != body.offset: position = body.offset
	var fit := cel.get_size() * Vector2(-0.001 if body.flip_h else 0.001, 0.001)
	if fit != scale: scale = fit
	ink = body.self_modulate
	mesh.self_modulate = ink
	if mesh.material != body.material: mesh.material = body.material
	body.self_modulate.a = 0.0
	if not visible: show()

func advance(z: MintZombie, beat: float, pitch: float, stretch: float, speed: float, dt: float, frozen: bool) -> void:
	_paint()
	if frozen: return
	var span := cel.get_width() * absf(body.scale.x)
	var height := cel.get_height() * absf(body.scale.y)
	if dt > 0.0: run = Gait.pace(run, dt, speed * stretch * 1000.0 / height)
	var key := z.portrait()
	var order: Array = LOAD.get(key, [0,1])
	var k := floori(beat)
	var u := fposmod(beat, 1.0)
	var dog := z.id == "wild_dog"
	var flying := z.id == "winged"
	var light := dog or flying or z.id == "imp"
	var heavy := z.id == "gargantuar"
	var power := (0.52 + 0.48*run) * (0.57 if light else 1.0)
	var air := Gait.flight(u)
	var rock := sin(beat*PI) * power
	# Absorb weight through the pelvis just after contact. Ribcage and
	# head follow with different phase delays instead of rotating the sprite.
	var dip := (5.0*sin(TAU*u) - 22.0*air.y) * power
	var lean := 0.029 * rock - 0.023 * run
	if heavy:
		dip *= 0.60
		lean *= 0.42
	# The two cels on either side of a cut agree at the midpoint.
	# Interpolate only the upper mass. Shoe pivots stay in ground space.
	var carry := 0.0
	if FACE.has(key):
		var offsets: Array = FACE[key]
		var next := k+1 if u >= 0.5 else k-1
		var delta := float(offsets[posmod(next, offsets.size())]) - float(offsets[k % offsets.size()])
		carry = 5.0*delta*height/span*smoothstep(0.0,0.5,absf(u-0.5))
	joints[0].position = joints[0].rest.origin + Vector2(7.0 * rock + 0.60*carry, dip)
	joints[1].position.x = joints[1].rest.origin.x + 0.40*carry
	joints[1].rotation = lean
	joints[2].rotation = -0.55*lean + 0.018 * power * sin(PI*beat - 0.58)
	support = -1 if flying else int(order[posmod(k,order.size())])
	# Left-facing art travels left, including a hypnotized actor flipped
	# by its parent. The miner is painted facing right.
	var sign_x := -1.0 if z.id == "miner" else 1.0
	var stroke := pitch * stretch * 1000.0 / span
	# A full reel already contains the stride. Cancel only the distance
	# covered while each drawing is held. Otherwise the extra half-step
	# pulls the imp's ankle through its other leg at the passing pose.
	var contact := u
	if dog or z.id == "imp":
		var drawings := 8.0 if dog else 6.0
		stroke /= drawings
		contact = fposmod(beat*drawings, 1.0)
		air.x = Gait.flight(contact).x
		air.y *= 0.58
	var excess := maxf(0.0, stroke - 124.0)
	stroke -= excess
	# Very long steps (notably the lead dancer) exceed the safe span
	# between both painted shins. Move both ankles by the residual.
	for i in 2:
		var aim := Vector2(sign_x * (stroke+excess) * (contact-0.5), 0.0)
		var roll := 0.0
		if flying:
			var trail := sin(PI*beat + i*PI + 0.42)
			aim = Vector2(26*trail, -16*trail)
			roll = 0.065*trail
		elif i != support:
			aim.x = sign_x * (stroke * (0.5-air.x) + excess * (contact-0.5))
			aim.y = -air.y * (33.0 if heavy else 59.0) * power
			roll = 0.084 * sign_x * air.z * power
		var bend := -sign_x * (0.23*absf(aim.y) + 4.0*air.y*power)
		_leg(i, aim, roll, bend)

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
