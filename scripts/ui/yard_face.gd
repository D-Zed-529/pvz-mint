extends Skeleton2D
## Expression pieces in the local coordinates of each painted portrait.
## Each eye, its brow and the jaw can be posed independently. The source
## artwork remains visible at rest. Unsupported cels keep their painted face.
const SECOND := {"sunflower_twin":"twin_right","peashooter_split":"pea_rear"}
const FACE := {
	"sunflower":[Vector4(113,88,11,17),Vector4(170,85,10,16),Vector2(141,114)],
	"sunflower_barrage":[Vector4(113,98,10,10),Vector4(169,95,10,10),Vector2(135,120)],
	"sunflower_twin":[Vector4(63,63,8,12),Vector4(93,53,7,11),Vector2(81,75)],
	"twin_right":[Vector4(163,90,7,12),Vector4(192,95,7,12),Vector2(174,108)],
	"pea_rear":[Vector4(47,75,6,11)],
	"peashooter":[Vector4(157,70,11,16),Vector4(184,64,7,11)],
	"peashooter_double":[Vector4(159,75,10,14),Vector4(187,67,7,10)],
	"peashooter_gatling":[Vector4(147,74,11,13),Vector4(171,60,6,8)],
	"peashooter_split":[Vector4(192,68,7,12),Vector4(212,61,6,9)],
	"wallnut":[Vector4(118,94,26,25),Vector4(184,90,21,23),Vector2(157,132)],
	"corn_thrower":[Vector4(186,158,6,12),Vector4(204,156,5,10)]
}
const INK := Color("#381a0c")
var eyes: Array[Bone2D] = []
var brows: Array[Bone2D] = []
var jaw: Bone2D
var kind := ""
var lid := Color.WHITE
var blink := 0.0
var recoil := 0.0
var stress := 0.0
var grin := 0.0
var gaze := Vector2.ZERO
var last_pose := -1.0

static func sync(art: MintBattleArt) -> void:
	for plant: MintPlant in art.model.plants.values():
		var view: Dictionary = art.peeks.get(plant.get_instance_id(),{})
		if view.is_empty(): continue
		var sprite: Sprite2D = view.sprite
		var key: String = view.path.get_file()
		if view.has("secondary"): view.secondary.hide()
		if not FACE.has(key) or sprite.texture != art._trimmed(view.path):
			if view.has("expression"): view.expression.hide()
			continue
		if not view.has("expression"):
			var face := new()
			sprite.add_child(face)
			view.expression = face
		view.expression.pose(art.model,plant,view,key)
		if SECOND.has(key):
			if not view.has("secondary"):
				view.secondary = new()
				sprite.add_child(view.secondary)
				view.secondary.name = "SecondExpression"
			view.secondary.pose(art.model,plant,view,SECOND[key])

func _piece(label: String, paint: Callable) -> Bone2D:
	var bone := Bone2D.new()
	bone.name = label
	bone.set_autocalculate_length_and_angle(false)
	bone.length = 6
	bone.set_bone_angle(0)
	add_child(bone)
	bone.rest = Transform2D.IDENTITY
	bone.draw.connect(paint.bind(bone))
	return bone

func _ready() -> void:
	name = "Expression"
	for side in 2:
		eyes.append(_piece("Lid%d" % side,_eye.bind(side)))
		brows.append(_piece("Brow%d" % side,_brow.bind(side)))
	jaw = _piece("Jaw",_mouth)

func _anchor(piece: Bone2D, at: Vector2, rig: Variant) -> void:
	var pin := at / 250.0
	var right := pin + Vector2(0.04,0)
	if rig != null and rig.active:
		right = rig.skin(right)
		pin = rig.skin(pin)
	piece.position = pin * 250
	piece.rotation = (right - pin).angle()
	piece.queue_redraw()

func pose(world: MintBattle, plant: MintPlant, view: Dictionary, key: String) -> void:
	show()
	kind = key
	var rect: Rect2 = view.sprite.get_rect()
	position = rect.position
	scale = rect.size / 250.0
	var rig: Variant = view.get("stem_rig")
	var t := world.now * 0.001
	var phase := 1.61 * plant.cell.x + 2.34 * plant.cell.y
	if key in ["twin_right","pea_rear"]: phase += 0.93
	var period := 3.15 + 0.52 * sin(phase)
	var pulse := fposmod(t + phase, period)
	blink = smoothstep(0.0,0.079,pulse) * (1.0-smoothstep(0.131,0.253,pulse))
	var hit := world.now - plant.hit_until + float(world.t.HIT_FLASH_DURATION)
	stress = 1.0 - smoothstep(86.0,365.0,hit) if plant.hit_until > 0 else 0.0
	var shot := plant.last_rear if key == "pea_rear" else plant.last_shot
	recoil = 1.0 - smoothstep(34.0,192.0,world.now-shot) if shot >= 0.0 else 0.0
	var bloom := world.now - float(view.get("sun_bloom_at",-INF))
	grin = maxf(0.5+0.5*sin(t*3.4+phase),1.0-smoothstep(400,900,bloom))
	if key == "wallnut":
		var look := Vector2(0.39*tanh(sin(t*2.1+phase)*5),sin(t*2.6+phase)*0.16)
		var nearest := INF
		for enemy in world.zombies:
			if enemy.row != plant.cell.y: continue
			var offset: Vector2 = enemy.bounds(world.lawn).get_center() - plant.bounds.get_center()
			if absf(offset.x) >= nearest: continue
			nearest = absf(offset.x)
			look = Vector2(offset.x,offset.y - 22.0).normalized()*0.54
		gaze = gaze.lerp(look,1.0-exp(-15.0*(t-last_pose)))
		last_pose = t
	if plant.id == "sunflower": lid = Color("#b6602c")
	elif plant.id == "wallnut": lid = Color("#dd9336")
	elif plant.id == "corn_thrower": lid = Color("#efa728")
	elif world.run.has_passive("ice_pea"): lid = Color("#347cb2")
	elif world.run.has_passive("fire_pea"): lid = Color("#c24c23")
	else: lid = Color("#759627")
	for i in 2:
		eyes[i].visible = i < FACE[key].size()
		brows[i].visible = eyes[i].visible
		if not eyes[i].visible: continue
		var socket: Vector4 = FACE[key][i]
		var center := Vector2(socket.x,socket.y)
		_anchor(eyes[i],center,rig)
		_anchor(brows[i],center-Vector2(0,socket.w+6),rig)
		brows[i].rotation += (1.0 if i == 0 else -1.0) * (recoil*0.31+stress*0.48)
	jaw.visible = FACE[key].size() > 2
	if jaw.visible: _anchor(jaw,FACE[key][2],rig)

func _eye(eye: Bone2D, side: int) -> void:
	var socket: Vector4 = FACE[kind][side]
	var r := Vector2(socket.z,socket.w)
	var wink := blink
	if kind in ["sunflower","sunflower_barrage"] and side == 1 and grin > 0.72:
		wink *= 1.0 - smoothstep(0.72,0.97,grin)
	var shut := maxf(wink, maxf(stress * 0.96,recoil * 0.65))
	if kind == "wallnut":
		# Preserve the hand-inked rim. The whites hide only the old pupils.
		eye.draw_set_transform(Vector2.ZERO,0,r)
		eye.draw_circle(Vector2.ZERO,0.89,Color("#ffedc2"),true,-1,true)
		eye.draw_set_transform(Vector2.ZERO)
		var pupil := gaze*r
		eye.draw_circle(pupil,7.2,INK,true,-1,true)
		eye.draw_circle(pupil-Vector2(2.1,2.6),2.4,Color.WHITE,true,-1,true)
	if shut < 0.035: return
	# Two moving eyelids meet on a curved ink line. No scaling of the head.
	var upper := PackedVector2Array()
	var lower := PackedVector2Array()
	var line := PackedVector2Array()
	for j in 15:
		var x := j / 7.0 - 1.0
		var h := sqrt(maxf(0.0,1.0-x*x))
		var seam := h * (-0.24 + x * (0.20 if side==0 else -0.20)*stress)
		upper.append(Vector2(x,-h)*r*1.10)
		lower.append(Vector2(x,h)*r*1.10)
		line.append(Vector2(x,lerpf(-h,seam,shut))*r*1.10)
	# The two contours share their endpoints. Repeating either corner
	# creates a zero-area triangle on the first frame of a blink.
	for j in range(13,0,-1):
		upper.append(line[j])
		var x := j / 7.0 - 1.0
		var h := sqrt(maxf(0.0,1.0-x*x))
		var seam := h * (-0.24 + x * (0.20 if side==0 else -0.20)*stress)
		lower.append(Vector2(x,lerpf(h,seam,shut))*r*1.10)
	eye.draw_colored_polygon(upper,lid)
	eye.draw_colored_polygon(lower,lid.lightened(0.10))
	eye.draw_polyline(line,INK,3.9,true)

func _brow(brow: Bone2D, side: int) -> void:
	var expression := maxf(stress,recoil)
	if expression < 0.02: return
	var radius := 19.0 if kind == "wallnut" else 11.0
	var line := PackedVector2Array()
	for j in 9:
		var x := (j-4)*0.25
		line.append(Vector2(radius*x,5*x*x-3.0))
	brow.draw_polyline(line,Color(INK,expression),5,true)
	if kind == "wallnut" and side == 1:
		var bead := Vector2(26,16.0-15.0*stress)
		brow.draw_circle(bead,6,Color("#4b3730",expression),true,-1,true)
		brow.draw_circle(bead,4,Color("#b4f9fc",expression),true,-1,true)

func _mouth(part: Bone2D) -> void:
	if kind == "wallnut":
		if stress <= 0.08: return
		part.draw_set_transform(Vector2(0,5),0,Vector2(22,3+stress*12))
		part.draw_circle(Vector2.ZERO,1,INK,true,-1,true)
		part.draw_circle(Vector2(0.09,0.55),0.36,Color("#e77a56"),true,-1,true)
	elif kind == "sunflower":
		# A separate lower lip, tongue and cheek highlights ride the crown.
		var smile := 5.0 * grin
		var arc := PackedVector2Array()
		for i in 19:
			var x := i/9.0 - 1.0
			arc.append(Vector2(x*31,(1.0-x*x)*(28+smile)))
		part.draw_polyline(arc,INK,5,true)
		part.draw_set_transform(Vector2(0,21+smile*0.6),0,Vector2(14+grin*3,4+grin*2))
		part.draw_circle(Vector2.ZERO,1,Color("#ef7759"),true,-1,true)
		for sign_x in [-1,1]:
			part.draw_set_transform(Vector2(42*sign_x,-4),-sign_x*0.2,Vector2(12,5))
			part.draw_circle(Vector2.ZERO,1,Color(1.0,0.46,0.35,0.20+grin*0.49),true,-1,true)
	elif kind == "sunflower_barrage":
		part.draw_arc(Vector2(0,-23),33,0.87,2.15,15,INK,2.8+recoil*3.2,true)
	else:
		part.draw_arc(Vector2(0,-3),21,0.70,2.13,14,Color(INK,grin),3.0,true)
