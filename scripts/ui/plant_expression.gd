extends Skeleton2D
## A face per head. The painted crown, expression pins and muzzle all
## sample the same stem deformation. The battle clock owns every gesture.
const Map := preload("res://scripts/ui/plant_face_map.gd")
const SLOTS := ["expression","secondary","third_face","fourth_face"]
const INK := Color("#381a0c")
var sockets: Array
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
var joy := 0.0
var worry := 0.0
var startle := 0.0
var mood := ""
var watch := Vector2.ZERO
var face_index := 0
var guard := false
var muted := false

static func hide_all(view: Dictionary) -> void:
	for slot in SLOTS:
		if not view.has(slot): break
		view[slot].hide()

static func sync(world: MintBattle, plant: MintPlant, view: Dictionary, key: String, element: String) -> void:
	var sprite: Sprite2D = view.sprite
	var heads: Array = Map.HEADS.get(key,[])
	var jumping := key == "squash" and (plant.state_at >= 0.0 or sprite.z_index != 0 or sprite.flip_h)
	if not sprite.visible or jumping:
		hide_all(view)
		return
	for i in SLOTS.size():
		var slot: String = SLOTS[i]
		if i >= heads.size():
			if not view.has(slot): break
			view[slot].hide()
			continue
		if not view.has(slot):
			var face := new()
			sprite.add_child(face)
			face.name = "Expression%d" % i
			view[slot] = face
		view[slot].pose(world,plant,view,key,element,i)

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
	if kind in ["sunflower","sunflower_twin","coffee_scaredy"] and rig != null and rig.active:
		var down: Vector2 = rig.skin(at/250.0+Vector2(0,0.04))
		piece.scale = Vector2(right.distance_to(pin),down.distance_to(pin))/0.04
	else:
		piece.scale = Vector2.ONE
	piece.queue_redraw()

func pose(world: MintBattle, plant: MintPlant, view: Dictionary, key: String, element: String, index: int) -> void:
	show()
	kind = key
	face_index = index
	sockets = Map.HEADS[key][index]
	var rect: Rect2 = view.sprite.get_rect()
	position = rect.position
	scale = rect.size / 250.0
	lid = Map.tint(key,plant.id,element)
	var t := world.now * 0.001
	var phase := 1.61 * plant.cell.x + 2.34 * plant.cell.y + index * 0.93
	var period := 4.30 + 0.85 * sin(phase)
	var pulse := fposmod(t + phase, period)
	blink = smoothstep(0.0,0.071,pulse) * (1.0-smoothstep(0.115,0.216,pulse))
	# A smile already closes the eyelids. Suppress an entire scheduled
	# blink by its onset so it cannot reappear halfway through recovery.
	var since_smile := world.now - 1000.0*pulse - float(view.get("mood_at",-INF))
	if view.get("last_mood") in ["hello","kill"] and since_smile >= 0.0 and since_smile < 1120.0:
		blink = 0.0
	var hit := world.now - plant.hit_until + float(world.t.HIT_FLASH_DURATION)
	stress = smoothstep(0,40,hit)*(1.0-smoothstep(86,365,hit)) if plant.hit_until > 0 else 0.0
	var rear: bool = key.ends_with("_split") and index == Map.HEADS[key].size()-1
	var shot := plant.last_rear if rear else plant.last_shot
	var age := world.now-shot
	recoil = smoothstep(0,41,age)*(1.0-smoothstep(54,196,age)) if shot >= 0.0 else 0.0
	grin = 0.45 + 0.23*sin(t*2.1+phase)
	if key in ["sunflower","sunflower_twin"] and view.has("stem_rig") and view.stem_rig.bloom:
		var bloom = view.stem_rig.bloom
		grin = lerpf(grin,1.0,bloom.smile)
		var onset := float(bloom.age) - pulse*1000.0
		if onset >= -325.0 and onset < 310.0: blink = 0.0
		blink = maxf(blink,bloom.eyelids(index))
	mood = view.get("display_mood","")
	var feeling := float(view.get("feeling",0.0))
	watch = view.get("attention",Vector2.ZERO)
	guard = plant.id == "wallnut"
	joy = feeling if mood in ["hello","bloom","kill","cheer"] else 0.0
	worry = feeling if mood in ["bite","lost","dug","hammer"] else 0.0
	startle = feeling if mood in ["blast","hammer","threat"] else 0.0
	if guard:
		var look := Vector2(0.20*tanh(sin(t*0.86+phase)*2),sin(t*1.15+phase)*0.08)
		var nearest := INF
		for enemy in world.zombies:
			if enemy.row != plant.cell.y or enemy.hypnotized or enemy.life <= 0.0: continue
			var offset: Vector2 = enemy.bounds(world.lawn).get_center() - plant.bounds.get_center()
			if absf(offset.x) >= nearest: continue
			nearest = absf(offset.x)
			look = Vector2(offset.x,offset.y-22).normalized()*0.48
		look = look.lerp(watch*0.52,feeling)
		gaze = gaze.lerp(look,1.0-exp(-15.0*maxf(t-last_pose,0.0)))
		last_pose = t
	muted = plant.immortality_used
	if muted: lid = _tone(lid)
	# A dropped seed can use a different pose while firing. Never draw
	# the painted smile over the round, pursed mouth on the fire cel.
	if key.ends_with("barrage") and age >= 0 and age < 138: kind = "spitting"
	if hit < world.t.HIT_FLASH_DURATION and plant.hit_until > 0.0: lid = lid.lightened(0.27)
	_bind_pieces(view.get("stem_rig"))

func _tone(color: Color) -> Color:
	if not muted: return color
	var gray := color.get_luminance()
	return Color(gray,gray,gray,color.a)

func _bind_pieces(rig: Variant) -> void:
	# A resting head only needs the underlying painting. Avoid re-skinning
	# invisible eyelids and brows on a lawn full of multi-headed shooters.
	var emote := maxf(joy,maxf(worry,startle))
	var brow_active := maxf(emote,maxf(stress,recoil)) > 0.02
	var eye_active := guard or brow_active or blink > 0.03
	for i in 2:
		eyes[i].visible = eye_active and i < sockets.size()
		brows[i].visible = brow_active and i < sockets.size()
		if not eyes[i].visible: continue
		var socket: Vector4 = sockets[i]
		var center := Vector2(socket.x,socket.y)
		_anchor(eyes[i],center,rig)
		if not brows[i].visible: continue
		_anchor(brows[i],center-Vector2(0,socket.w+4+startle*10+worry*4),rig)
		brows[i].rotation += (1.0 if i == 0 else -1.0) * (recoil*0.29+stress*0.42-worry*0.49)
	jaw.visible = sockets.size() > 2 and (brow_active or kind.begins_with("sunflower"))
	if jaw.visible: _anchor(jaw,sockets[2],rig)

# Instant seeds are consumed before the next render. Their short-lived
# expression skeletons ride the actual impact sprite, not a planted copy.
static func release(parent: Node, portrait: String, texture: Texture2D) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.centered = false
	sprite.offset = -texture.get_size()*Vector2(0.5,1.0)
	parent.add_child(sprite)
	for marks in Map.HEADS[portrait]:
		var face := new()
		sprite.add_child(face)
		face.kind = portrait
		face.sockets = marks
		face.lid = Map.tint(portrait,portrait,"")
		face.position = sprite.offset
		face.scale = texture.get_size()/250.0
	return sprite

static func squeeze(sprite: Sprite2D, force: float) -> void:
	for face in sprite.get_children():
		face.recoil = smoothstep(0.15*face.get_index(),1.0,force)
		face._bind_pieces(null)

func _eye(eye: Bone2D, side: int) -> void:
	var socket: Vector4 = sockets[side]
	var r := Vector2(socket.z,socket.w)
	if kind == "starfruit": r.x += 2
	if kind == "sunflower": r += Vector2(0.7,0.7)
	if kind in ["sunflower_twin","peashooter","peashooter_double"]: r.x += 1
	var wink := blink
	# Different temperaments. Shooters wink, flowers and stars beam, a
	# mushroom hides, and a nut stays wide-eyed until the impact.
	# Keep pupils clear through ordinary volleys. A smile closes the eyes
	# briefly at its peak without holding a half-blink for the whole nod.
	var smile := smoothstep(0.54,0.98,joy)
	if kind in ["sunflower","sunflower_twin","starfruit"]: wink = maxf(wink,smile)
	elif kind.begins_with("coffee"): wink = maxf(wink,smoothstep(0.42,0.94,maxf(startle,worry)))
	elif kind.begins_with("peashooter") and side == 0 and mood in ["hello","kill"]:
		wink = maxf(wink,smoothstep(0.33,0.50,joy))
	elif kind in ["corn_thrower","watermelon","squash"]: wink = maxf(wink,0.52*maxf(smile,startle))
	elif kind.begins_with("potato"): wink = maxf(wink,smoothstep(0.4,0.8,worry))
	var squeeze_amount := recoil*0.64 if kind in ["cherry_bomb","jalapeno","jalapeno_calm"] else 0.0
	var shut := maxf(wink,maxf(stress*0.96,squeeze_amount))
	if mood == "blast" and kind != "squash": shut = maxf(shut,startle)
	if guard:
		eye.draw_set_transform(Vector2.ZERO,0,r)
		eye.draw_circle(Vector2.ZERO,0.94,_tone(Color("#ffedc2")),true,-1,true)
		eye.draw_set_transform(Vector2.ZERO)
		var pupil := gaze*r
		var radius := minf(r.x,r.y)*(0.31+joy*0.08-startle*0.1)
		eye.draw_circle(pupil,radius,INK,true,-1,true)
		eye.draw_circle(pupil-Vector2(0.24,0.39)*radius,radius*0.34,Color.WHITE,true,-1,true)
	if shut < 0.035: return
	# Two moving eyelids meet on a curved ink line. No scaling of the head.
	var upper := PackedVector2Array()
	var lower := PackedVector2Array()
	var line := PackedVector2Array()
	for j in 15:
		var x := j / 7.0 - 1.0
		var h := sqrt(maxf(0.0,1.0-x*x))
		var seam := h * (-0.24 - joy*0.22 + x * (0.20 if side==0 else -0.20)*stress)
		upper.append(Vector2(x,-h)*r*1.10)
		lower.append(Vector2(x,h)*r*1.10)
		line.append(Vector2(x,lerpf(-h,seam,shut))*r*1.10)
	# The two contours share their endpoints. Repeating either corner
	# creates a zero-area triangle on the first frame of a blink.
	for j in range(13,0,-1):
		upper.append(line[j])
		var x := j / 7.0 - 1.0
		var h := sqrt(maxf(0.0,1.0-x*x))
		var seam := h * (-0.24 - joy*0.22 + x * (0.20 if side==0 else -0.20)*stress)
		lower.append(Vector2(x,lerpf(h,seam,shut))*r*1.10)
	if kind in ["sunflower","sunflower_twin"]:
		var patch: Array = LID_LIGHT[0 if kind == "sunflower" else 1+face_index][side]
		_flower_lid(eye,upper,r,patch)
		_flower_lid(eye,lower,r,patch)
	else:
		eye.draw_colored_polygon(upper,lid)
		eye.draw_colored_polygon(lower,lid.lightened(0.10))
	eye.draw_polyline(line,Color(INK,smoothstep(0.04,0.44,shut)),3.6,true)

# Corner colours sampled beside each painted eye, clockwise from top left.
# A flat fill leaves two conspicuous circles when the flower closes its eyes.
const LID_LIGHT := [
	[[0xf4a248,0xe48b32,0xcf7024,0xcf7026],[0xd17627,0xc16a21,0xbf6521,0xca6b23]],
	[[0xf3ae5e,0xdc8b41,0xcc7833,0xd58236],[0xda8c41,0xce803c,0xbb6726,0xc8712c]],
	[[0xf8be78,0xe99b4d,0xd47c34,0xd57c34],[0xdf8e42,0xc97530,0xc0712f,0xc37130]]
]

func _flower_lid(eye: Bone2D, points: PackedVector2Array, r: Vector2, patch: Array) -> void:
	var colors := PackedColorArray()
	var tl := _tone(Color.hex((patch[0]<<8)|255))
	var tr := _tone(Color.hex((patch[1]<<8)|255))
	var br := _tone(Color.hex((patch[2]<<8)|255))
	var bl := _tone(Color.hex((patch[3]<<8)|255))
	for point in points:
		var uv := point/(r*2.2)+Vector2(0.5,0.5)
		colors.append(tl.lerp(tr,uv.x).lerp(bl.lerp(br,uv.x),uv.y))
	eye.draw_polygon(points,colors)

func _brow(brow: Bone2D, side: int) -> void:
	var expression := maxf(maxf(stress,recoil*0.38),maxf(worry,startle))
	var socket: Vector4 = sockets[side]
	var radius := clampf(socket.z*0.95,5,19)
	if expression > 0.025 and (kind.begins_with("sunflower") or kind.begins_with("potato") or kind == "coffee_shroom" or kind=="coffee_gloom"):
		var line := PackedVector2Array()
		for j in 9:
			var x := (j-4)*0.25
			line.append(Vector2(radius*x,4*x*x-2.0))
		brow.draw_polyline(line,Color(INK,expression),minf(5,radius*0.47),true)
	if side > 0 or socket.z < 5.0: return
	if mood == "hammer" and startle > 0.06 and kind == "starfruit":
		# Two brief comic shock lines on the side away from the hammer.
		for j in 2:
			var dir := Vector2(-1 if watch.x>=0 else 1,-0.28-j*0.65).normalized()
			var origin := dir * (socket.z+11)
			brow.draw_line(origin,origin+dir*17*startle,Color(INK,startle),7,true)
			brow.draw_line(origin,origin+dir*16*startle,Color("#ffeaaa",startle),3,true)
	var bead := Vector2(-socket.z-20,6+21*(1.0-worry)+startle*5)
	var sweat := stress if guard else 0.0
	if kind.begins_with("coffee") and mood in ["threat","hammer"]: sweat = startle
	if kind == "starfruit" and mood == "lost": sweat = worry
	if sweat > 0.04:
		var tear := mood == "lost"
		if tear: bead = Vector2(-socket.z*0.5,2*socket.w+14+18*(1.0-worry))
		brow.draw_set_transform(bead,-0.15 if tear else 0.37,Vector2.ONE*(0.45+0.55*sweat))
		brow.draw_colored_polygon(PackedVector2Array([Vector2(0,-14),Vector2(-7,0),Vector2(7,0)]),Color("#65cbe5",sweat))
		brow.draw_circle(Vector2.ZERO,8,Color(INK,sweat),true,-1,true)
		brow.draw_circle(Vector2.ZERO,6,Color("#72d4ea",sweat),true,-1,true)
		brow.draw_circle(Vector2(-2,-2),2,Color(Color.WHITE,sweat),true,-1,true)
	if joy > 0.03 and mood == "hello" and kind == "sunflower" and watch.x < -0.5:
		brow.draw_set_transform(Vector2(-socket.z-14,-2-joy*13),-0.29,Vector2.ONE*joy)
		var heart := PackedVector2Array([Vector2(0,12),Vector2(-10,1),Vector2(-10,-6),Vector2(-5,-9),Vector2(0,-5),Vector2(5,-9),Vector2(10,-6),Vector2(10,1)])
		brow.draw_colored_polygon(heart,_tone(Color("#f46256")))
		heart.append(heart[0])
		brow.draw_polyline(heart,INK,2,true)
		brow.draw_circle(Vector2(-5,-4),2,Color("#ffddd4"))
	elif joy > 0.03 and mood == "kill":
		brow.draw_set_transform(Vector2(-socket.z-10,-6),0.35*joy,Vector2.ONE*joy)
		brow.draw_colored_polygon(PackedVector2Array([Vector2(0,-13),Vector2(3,-3),Vector2(10,0),Vector2(3,3),Vector2(0,13),Vector2(-3,3),Vector2(-10,0),Vector2(-3,-3)]),_tone(Color("#fff69f")))

func _mouth(part: Bone2D) -> void:
	if guard:
		var gasp := maxf(stress,maxf(startle,worry))
		if gasp <= 0.04: return
		var size := Vector2(21-10*startle,4+gasp*11)
		_oval(part,Vector2(0,4),size,Color(INK,gasp))
		_oval(part,Vector2(0,4+0.52*size.y),size*Vector2(0.50,0.30),Color("#e77a56",gasp))
	elif kind == "sunflower":
		# A separate lower lip, tongue and cheek highlights ride the crown.
		var smile := 2.6 * maxf(grin,joy)
		var arc := PackedVector2Array()
		for i in 19:
			var x := i/9.0 - 1.0
			arc.append(Vector2(x*31,(1.0-x*x)*(28+smile)))
		part.draw_polyline(arc,Color(INK,0.68),4,true)
		_oval(part,Vector2(0,19+smile*0.5),Vector2(11+grin*2,3+grin),Color("#ef7759",0.42))
		# Close the smile into a gasp, then a trembling lower lip. The
		# painted corners stay put while the jaw rides the crown bone.
		var sad := maxf(worry,startle) if mood in ["hammer","lost","dug","blast"] else 0.0
		if sad > 0.015:
			var lip := PackedVector2Array()
			for j in 19:
				var x := j/9.0-1
				lip.append(Vector2(28*x,3+sin(6*x)*worry+sad*(8+11*x*x)))
			# Follow the warm upper lip down into the shaded chin.
			var a := smoothstep(0.12,0.65,sad)
			var edge := PackedVector2Array([Vector2(-39,-7),Vector2(37,-7),Vector2(38,9),
				Vector2(17,34),Vector2(-18,34),Vector2(-39,8)])
			var tones := PackedColorArray()
			for c in ["#cc6a20","#bf621e","#b25719","#8e411a","#964619","#c4621e"]:
				tones.append(_tone(Color(c,a)))
			part.draw_polygon(edge,tones)
			if mood == "lost":
				var bead := Vector2(-32,3+26*(1.0-worry))
				_oval(part,bead,Vector2(7,10),Color(INK,a))
				_oval(part,bead,Vector2(5,8),_tone(Color("#73e4ff",a)))
				part.draw_circle(bead-Vector2(1,4),2,Color(Color.WHITE,a))
			if mood in ["lost","dug"]:
				part.draw_polyline(lip.slice(1,18),Color(INK,sad),4.7,true)
			else:
				_oval(part,Vector2(0,15),Vector2(8+5*startle,13*startle+1),Color(INK,sad))
		for sign_x in [-1,1]:
			part.draw_set_transform(Vector2(42*sign_x,-4),-sign_x*0.2,Vector2(12,5))
			part.draw_circle(Vector2.ZERO,1,_tone(Color(1.0,0.46,0.35,0.20+grin*0.49)),true,-1,true)
	elif kind == "sunflower_barrage":
		part.draw_arc(Vector2(0,-23),33,0.87,2.15,15,INK,2.8+recoil*3.2,true)
	elif kind == "sunflower_twin":
		part.draw_arc(Vector2(0,-3),21,0.70,2.13,14,Color(INK,grin),3.0,true)
	elif kind in ["starfruit","potato_mine"]:
		if kind == "starfruit" and worry>0.02:
			_oval(part,Vector2(1,9),Vector2(19,20),Color(lid,worry))
			part.draw_arc(Vector2(1,23),14,3.64,5.78,14,Color(INK,worry),4,true)
		else:
			_oval(part,Vector2(0,3),Vector2(12,5+7*worry),Color(INK,worry))

# A unit circle with a large anisotropic draw transform also stretches
# the antialias fringe. Draw the final ellipse in the bone's own units.
func _oval(part: Bone2D, center: Vector2, r: Vector2, tint: Color) -> void:
	if tint.a < 0.01: return
	var points := PackedVector2Array()
	for j in 24: points.append(center+Vector2.from_angle(j*TAU/24.0)*r)
	part.draw_colored_polygon(points,_tone(tint))
