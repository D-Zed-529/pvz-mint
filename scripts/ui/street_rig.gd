extends Node2D
## Units: 1000 per standing height. Origin: turf, between the boots.
const Profiles := preload("res://scripts/ui/street_profiles.gd")
const TOOL := Profiles.TOOL
const AIR := Profiles.SUSPENDED
const Finish := preload("res://scripts/ui/street_finish_art.gd")
const WorkerTool := preload("res://scripts/ui/worker_tool_art.gd")
var crown: Dictionary
var clean_body := false
const OrdinaryCels := preload("res://scripts/ui/ordinary_cels.gd")
const OrdinaryBite := preload("res://scripts/ui/ordinary_bite_cels.gd")
const Painted := preload("res://scripts/ui/painted_street_cels.gd")
const PuppetRig := preload("res://scripts/ui/walker_puppet_rig.gd")
var ordinary: OrdinaryCels
var family: Painted
var puppet: PuppetRig
var torso: Sprite2D
const SLIM_LIMBS := 0.92
# Kept at default 1:1 for the original ordinary/street341 cels; painted walker masters stay on disk for later polish.
const BODY_PROPORTION := Vector2.ONE
var visual_crown := ""
var mouth_closed := false
var suspended := 0.0
var sway := 0.0
static var PARTS: Texture2D:
	get:
		if PARTS == null: PARTS = load("res://assets/combat/street_parts.png")
		return PARTS
const FOOD := preload("res://assets/combat/walker_hand_bite.png")

const MOUTH_OPEN := Rect2(34, 0, 392, 327)
const MOUTH_SHUT := Rect2(429, 0, 390, 422)
const FINGERS := Vector2(-249, -18)
const Meal := preload("res://scripts/ui/street_meal.gd")
var meal := Meal.new()
var spine := Node2D.new()
var head: Node2D
var face_art: Sprite2D
var jaw: Sprite2D
var neck: Sprite2D
var shins: Array[Sprite2D] = []
var boots: Array[Sprite2D] = []
var thighs: Array[Sprite2D] = []
var upper: Array[Sprite2D] = []
var sleeves: Array[Sprite2D] = []
var hands: Array[Sprite2D] = []
var leaf := Sprite2D.new()
var mouth := Vector2.ZERO
var grip := Vector2.ZERO
const Gait := preload("res://scripts/ui/street_gait.gd")
var gait := Gait.new()
var contact: float:
	get: return gait.contact
var stride: float:
	get: return gait.stride
var bend := 0.0
var last_time := -1.0
var pieces: Array[Sprite2D] = []
var fall_spine: Transform2D
var fall_head: float
var fall_hands: Array[Transform2D] = []
var fall_feet: Array[Transform2D] = []

var bare_hand_width := 1.0
var worker_tool: Sprite2D
var tool_fall := Transform2D.IDENTITY
var picking := false

func fit_worker_tool(tool: Sprite2D) -> void:
	if puppet != null:
		picking = true
		return
	if worker_tool == tool: return
	worker_tool = tool
	if family != null:
		family.fit_pick(tool)
	else:
		WorkerTool.attach(hands[1], tool)
	picking = true

func _release_worker_tool() -> void:
	if not picking: return
	picking = false
	if puppet != null or worker_tool == null:
		return
	if family != null:
		family.drop_pick()
		tool_fall = worker_tool.transform
		return
	worker_tool.reparent(self, true)
	worker_tool.show_behind_parent = true
	tool_fall = worker_tool.transform
	var palm := hands[1]
	palm.texture = Finish.body()
	palm.region_enabled = true
	palm.region_rect = Rect2(842,467,362,303)
	palm.offset = palm.region_rect.get_center() - Vector2(1153,640)

func _piece(parent: Node2D, crop: Rect2, pivot: Vector2, size: float) -> Sprite2D:
	var part := Sprite2D.new()
	part.texture = PARTS
	part.region_enabled = true
	part.region_rect = crop
	part.region_filter_clip_enabled = true
	part.offset = crop.get_center() - pivot
	part.scale = Vector2.ONE * size
	parent.add_child(part)
	pieces.append(part)
	return part

func _ready() -> void:
	add_child(spine)
	leaf.texture = FOOD
	leaf.region_enabled = true
	leaf.region_rect = Rect2(776, 269, 43, 25)
	add_child(leaf)

# Only workers outside the puppet family need the original joint sprites.
# Build them after the actor is known, before its first pose or tool bind.
func _build_fallback() -> void:
	for i in 2:
		var leg := _piece(self, Rect2(39, 832, 340, 412), Vector2(278, 916), 1.0)
		var shin := _piece(leg, Rect2(463, 838, 280, 391), Vector2(552, 919), 1.0)
		var shoe := _piece(shin, Rect2(808, 919, 432, 283), Vector2(1104, 1180), 0.63)
		if i == 0: leg.modulate = Color(0.74, 0.75, 0.81)
		thighs.append(leg)
		shins.append(shin)
		boots.append(shoe)
	move_child(spine,-1)
	_arm(true)
	torso = _piece(spine, Rect2(853, 25, 391, 397), Vector2(1074, 372), 0.94)
	head = Node2D.new()
	spine.add_child(head)
	neck = _piece(head, Rect2(226, 327, 95, 86), Vector2(268, 370), 1.0)
	jaw = _piece(head, Rect2(114, 327, 112, 89), Vector2(220, 327), 1.0)
	face_art = _piece(head, MOUTH_OPEN, Vector2(268, 370), 1.0)
	_arm(false)
	move_child(leaf,-1)

# Keep the existing inspection and portrait APIs tied to the live artwork.
# The puppet owns these nodes, so only it may pose or dress them.
func _bind_puppet_parts() -> void:
	head = puppet.head_bone
	torso = puppet.torso_sp
	face_art = puppet.head_sp
	thighs = [puppet.thigh_back_sp, puppet.thigh_front_sp]
	shins = [puppet.shin_back_sp, puppet.shin_front_sp]
	boots = [puppet.shoe_back_sp, puppet.shoe_front_sp]
	upper = [puppet.uarm_far_sp, puppet.uarm_near_sp]
	sleeves = [puppet.farm_far_sp, puppet.farm_near_sp]
	hands = [puppet.hand_far_sp, puppet.hand_near_sp]
	for limbs in [thighs, shins, boots, upper, sleeves, hands]:
		pieces.append_array(limbs)
	pieces.append(torso)
	pieces.append(face_art)

func _arm(far: bool) -> void:
	var arm := _piece(spine, Rect2(122, 426, 206, 401), Vector2(225, 522), 1.0)
	var sleeve := _piece(arm, Rect2(469, 437, 250, 373), Vector2(640, 505), 1.0)
	var hand := _piece(sleeve, Rect2(842, 467, 362, 303), Vector2(1153, 640), 0.51)
	if far: arm.modulate = Color(0.78, 0.74, 0.76)
	upper.append(arm)
	sleeves.append(sleeve)
	hands.append(hand)

# A child joint cancels the parent sprite's draw scale, keeping targets in rig space.
func _link(part: Sprite2D, base: Transform2D, a: Vector2, b: Vector2, axis: Vector2, width: float) -> Transform2D:
	var length := a.distance_to(b) / axis.length()
	var tr := Transform2D((b - a).angle() - PI / 2.0, Vector2(width, length), 0.0, a) * Transform2D(PI / 2.0 - axis.angle(), Vector2.ZERO)
	part.transform = base.affine_inverse() * tr
	return tr

func _reach(i: int, tip: Vector2, lift: float) -> void:
	var angle := lerpf(-1.02, 0.99, lift)
	var wrist := tip - (FINGERS * 0.51).rotated(angle)
	_arm_to(i, wrist, angle, lerpf(bare_hand_width, 1.0, smoothstep(0.0, 0.37, lift)))

func _arm_to(i: int, wrist: Vector2, angle: float, palm_width := 1.0) -> void:
	var shoulder := spine.transform * Vector2(-145 if i == 0 else -17, -218)
	var d := wrist - shoulder
	# Ease through full extension: the exact square root has infinite slope
	# at a straight elbow, producing a one-frame pop on low targets.
	var slack := 169.0 * 169.0 - d.length_squared() * 0.25
	var bow := sqrt(slack) if slack >= 3600.0 else maxf(0.0, 30.0 + slack / 120.0)
	var elbow := shoulder + d * 0.5 + d.normalized().orthogonal() * bow
	var arm := _link(upper[i], spine.transform, shoulder, elbow, Vector2(-4, 220), 0.76 * (SLIM_LIMBS if clean_body else 1.0))
	var fore := _link(sleeves[i], arm, elbow, wrist, Vector2(-81, 250), 0.74 * (SLIM_LIMBS if clean_body else 1.0))
	var palm := Transform2D(angle, Vector2.ONE * 0.51, 0.0, wrist)
	if palm_width != 1.0:
		# Keep the wrist -> fingertip vector identical. Only the transverse span changes.
		var axis := FINGERS.angle()
		palm = Transform2D(angle + axis, Vector2(0.51,0.51*palm_width),0.0,wrist) * Transform2D(-axis,Vector2.ZERO)
	hands[i].transform = fore.affine_inverse() * palm

func _legs(hip: Vector2, braking: float) -> void:
	for i in 2:
		var sole := gait.sole(i, braking)
		var foot := Vector2(sole.x, sole.y)
		var toe := sole.z
		if suspended > 0.0:
			var hanging: Vector2 = AIR.feet[i] + Vector2(sway, sway * (0.38 if i == 0 else -0.38))
			foot = foot.lerp(hanging, suspended)
			toe = lerpf(toe, AIR.toe[i], suspended)
		var shoe := Transform2D(toe, Vector2.ONE * 0.63, 0.0, foot)
		_leg_to(i, hip, shoe)

func _leg_to(i: int, hip: Vector2, shoe: Transform2D) -> void:
	var ankle := shoe * Vector2(3, -190)
	var base := hip + Vector2(-53 if i == 0 else 53, 0)
	var axis := ankle - base
	var bow := sqrt(maxf(0.0, 200.0 * 200.0 - axis.length_squared() * 0.25))
	var knee := base.lerp(ankle, 0.5) - axis.normalized().orthogonal() * bow
	var thigh := Finish.drape(thighs[i],base,axis,bow) if clean_body else _link(thighs[i], Transform2D.IDENTITY, base, knee, Vector2(-157,217), 0.86)
	var shin := _link(shins[i], thigh, knee, ankle, Vector2(62, 250), 0.71 * (SLIM_LIMBS if clean_body else 1.0))
	boots[i].transform = shin.affine_inverse() * shoe

# Capture once at the lethal frame, including a lifted foot or a hand at the mouth.
func begin_fall(pop_head := false) -> void:
	leaf.hide()
	if puppet != null:
		puppet.material = null
		puppet.begin_fall(pop_head)
		_release_worker_tool()
		return
	fall_spine = spine.transform
	fall_head = head.rotation
	var local := global_transform.affine_inverse()
	for i in 2:
		fall_feet.append(local * boots[i].global_transform)
		fall_hands.append(local * hands[i].global_transform)
	_release_worker_tool()

func falling() -> bool:
	return puppet.fall_started if puppet != null else fall_hands.size() == 2

func fall(age: float) -> void:
	if puppet != null:
		puppet.fall(age)
		return
	if ordinary != null: ordinary.fall(age)
	var recoil := smoothstep(0.0, 126.0, age)
	var sink := smoothstep(36.0, 246.0, age)
	var bounce := sin(PI * smoothstep(246.0, 352.0, age))
	spine.position = fall_spine.origin.lerp(Vector2(186, -92), sink) + Vector2(24 * recoil, -21 * bounce)
	spine.rotation = lerpf(fall_spine.get_rotation(), 0.62, recoil) + 0.19 * sink - 0.09 * bounce
	head.rotation = lerpf(fall_head, -0.14, recoil) - 0.32 * sink + 0.05 * bounce
	if age > 54.0:
		_expression(false, 0.96 - 0.47 * sink)
	for i in 2:
		var slide := smoothstep(15.0 + i * 29.0, 233.0, age)
		var boot := fall_feet[i]
		var foot := boot.origin.lerp(Vector2(-233 if i == 0 else -113, 0), slide)
		var toe := lerpf(boot.get_rotation(), 0.45 if i == 0 else 0.18, slide)
		_leg_to(i, spine.position, Transform2D(toe, Vector2.ONE * 0.63, 0.0, foot))
		var hand := fall_hands[i]
		var raised := Vector2(-170, -641) if i == 0 else Vector2(245, -391)
		var brace := Vector2(-75, -178) if i == 0 else Vector2(473, -87)
		var wrist := hand.origin.lerp(raised, recoil).lerp(brace, sink)
		var turn := lerp_angle(hand.get_rotation(), -0.71 if i == 0 else -2.83, recoil)
		_arm_to(i, wrist, turn)
	if worker_tool != null and not picking:
		var t := smoothstep(14.0,243.0,age)
		var hop := sin(PI*t)*40.0
		worker_tool.position = tool_fall.origin.lerp(Vector2(434,-56),t) - Vector2(0,hop)
		worker_tool.rotation = lerp_angle(tool_fall.get_rotation(),-0.95,t)
		worker_tool.scale = tool_fall.get_scale()

func has_fitted_crown() -> bool:
	return clean_body and not visual_crown.is_empty()

func release_fitted_crown() -> void:
	if has_fitted_crown():
		visual_crown = ""
		if puppet != null:
			puppet.set_variant("", picking)
		elif family != null:
			family.fit_helmet(visual_crown)
		else:
			Finish.paint(face_art, visual_crown, mouth_closed)

func _expression(closed: bool, opening: float) -> void:
	if clean_body:
		if closed != mouth_closed:
			mouth_closed = closed
			Finish.paint(face_art, visual_crown, mouth_closed)
		return
	face_art.region_rect = MOUTH_SHUT if closed else MOUTH_OPEN
	face_art.offset = face_art.region_rect.get_center() - (Vector2(653, 370) if closed else Vector2(268, 370))
	jaw.visible = not closed
	neck.visible = not closed
	jaw.position = Vector2(-48, -43)
	jaw.rotation = 0.38 * (1.0 - opening)

func pose(z: MintZombie, now: float, height: float, travel: float, hit: float, finishing: bool, hat: Sprite2D, target: Vector2, lower_tool: float, lead_ms: float, falling := 0.0) -> void:
	var first := last_time < 0.0
	if first:
		crown = Profiles.crown(z.id)
		gait.start(z)
		clean_body = Profiles.BODIES.has(z.id)
		if clean_body:
			visual_crown = Profiles.helmet_key(z)
			spine.hide()
			puppet = PuppetRig.new()
			puppet.set_variant(visual_crown, z.worker)
			add_child(puppet)
			_bind_puppet_parts()
			# Draw the morsel on top of the eating palm, including a mirrored helper.
			leaf.z_index = 8 if z.worker else 9
			move_child(leaf, -1)
		else:
			_build_fallback()
	if clean_body and not first:
		var next_crown := Profiles.helmet_key(z)
		if next_crown != visual_crown:
			visual_crown = next_crown
			if puppet != null:
				puppet.set_variant(visual_crown, z.worker)
			elif family != null:
				family.fit_helmet(visual_crown)
			else:
				Finish.paint(face_art, visual_crown, mouth_closed)
	var dt := 240.0 if first else now - last_time
	last_time = now
	scale = BODY_PROPORTION * (height / 1000.0)
	if now < z.freeze_until and not first:
		_mount(hat, height, Transform2D.IDENTITY if puppet != null else spine.transform * head.transform)
		return

	suspended = smoothstep(0.0, AIR.fade, falling) if falling > 0.0 else 0.0
	sway = sin(TAU * falling) * float(AIR.swing) if suspended > 0.0 else 0.0
	# The last bite may happen without a braced step. Preserve the planted feet
	# instead of forcing both shoes into a wide stance on that single frame.
	var stance := float(z.attacking and not finishing)
	var step := gait.advance(dt, travel / scale.x, stance)
	# Planting into a walker resets its cooldown without dealing damage.
	var struck := z.last_bite > 0.0 and (finishing or z.blocked == null or z.last_bite > z.blocked.born)
	meal.sample(dt, contact, target / scale.x, lead_ms, z.attacking, finishing,
		struck, now - z.last_bite, z.bite_interval)
	var arm_weight := meal.reach
	var carry := meal.lift
	leaf.visible = meal.morsel > 0.0
	if leaf.visible:
		leaf.modulate = Color(1.0, 0.60, 0.44) if target.y > -25.0 else Color.WHITE
		leaf.rotation = -0.35 + 0.5 * carry
		leaf.scale = Vector2.ONE * 1.7 * meal.morsel
	if puppet != null:
		# Use the solved chains for both the morsel and the loose helmet.
		var feeding := finishing or (z.attacking and z.blocked != null and z.blocked.health > 0.0)
		puppet.update_pose(gait, meal, hit, suspended, sway, lower_tool, feeding, dt)
		if leaf.visible: leaf.position = puppet.morsel_rig_pos()
		_mount(hat, height, Transform2D.IDENTITY)
		return
	var chew := meal.chew
	var lean := arm_weight * meal.pluck * (1.0 - carry)
	var stoop := smoothstep(-425.0, -150.0, meal.pickup.y) * lean
	var hip := Vector2(45.0 - 9.0 * lean, -457.0 + 12.0 * step * step + contact * (27.0 + 34.0 * lean + 8.0 * chew) + 74.0 * stoop)
	var braking := 0.0
	bend = -0.16 - 0.095 * lean - 0.093 * stoop + 0.14 * hit + 0.025 * step + gait.breath
	# Bite pressure belongs above the hips; a whole-rig lunge also moves the soles.
	spine.position = hip - Vector2(23.0 * meal.clench * arm_weight, 0.0)
	spine.rotation = bend
	head.position = Vector2(-126, -232)
	head.rotation = -bend * 0.68 - lean * 0.16 + hit * 0.09 + 0.046 * chew - 0.039 * meal.clench * arm_weight
	var face := spine.transform * head.transform
	_legs(hip, braking)
	mouth = face * Vector2(-106, -38)
	var opening := lerpf(0.6 - 0.15 * step, meal.opening, arm_weight)
	_expression(opening < 0.29, opening)
	_mount(hat, height, face)
	grip = meal.grip_at(mouth)
	for i in 2:
		var idle := Vector2(-360.0 if i == 0 else -178.0, -339.0) + Vector2(gait.swing if i == 0 else -gait.swing, 0)
		if suspended > 0.0:
			idle = idle.lerp(Vector2(AIR.hands[i]) + Vector2(-sway, sway * 0.67), suspended)
		var reach := grip + Vector2((-41 if i == 0 else 29) * (1.0 - 0.52 * carry), -9 if i == 0 else 15)
		if z.worker and i == 1:
			# This hand has one closed grip; the free hand performs the pickup.
			# Move the entire grasp before reclining the tool under the elbow.
			var retreat := smoothstep(0.0,1.0,lower_tool)
			# Leave a sliver of daylight between the tool and the forward eye.
			var socket := Vector2(-381.0 + gait.swing * 0.15, -498.0).lerp(Vector2(114.0,-449.0 + 22.0 * lean),retreat)
			var turn := WorkerTool.tilt(lower_tool,bend)
			_arm_to(i,WorkerTool.wrist_for(socket,turn),turn)
		else:
			_reach(i, idle.lerp(reach, arm_weight), arm_weight * (0.71 + 0.29 * carry))
	leaf.position = grip
	if ordinary != null:
		# The shovel can invalidate the blocker between simulation updates.
		# A genuine final bite still gets its finish; a shoveled tile does not.
		var feeding := finishing or (z.attacking and z.blocked != null and z.blocked.health > 0.0)
		if family != null:
			var confirmed := z.visual_bite_at == now and z.visual_bite_count > 0
			family.sync_bite(z, now, lead_ms)
			family.pose_family(travel / scale.x, leaf, feeding or confirmed, hit, suspended, sway, dt, lower_tool)
			_mount(hat, height, face)
		else:
			(ordinary as OrdinaryBite).pose_combat(z, now, lead_ms, travel / scale.x, leaf,
				feeding, hit, suspended, sway, dt)

# Draw the two straps behind the limbs. Their ends follow the live canopy and the
# shoulder chain, not a fixed screen offset. No standing actor allocates line nodes.
var strap_ends := PackedVector2Array()

func tether(canopy: Sprite2D, compact: bool) -> void:
	if canopy == null:
		if strap_ends.is_empty(): return
		strap_ends.clear()
	else:
		var tr := global_transform.affine_inverse() * canopy.global_transform
		var side := 0.155 if compact else 0.124
		var span := canopy.texture.get_size()
		strap_ends.resize(2)
		strap_ends[0] = tr * (span * Vector2(-side,0.45))
		strap_ends[1] = tr * (span * Vector2(side,0.45))
	queue_redraw()

func _draw() -> void:
	if strap_ends.is_empty(): return
	var shoulder := shoulder_socket()
	for i in 2:
		var grip := shoulder + Vector2(-32 if i == 0 else 57,47)
		draw_line(strap_ends[i],grip,Color("#432719"),13.0,true)
		draw_line(strap_ends[i],grip,Color("#bf8042"),5.0,true)

# All sockets return rig space, so mirroring, drop scaling and existing HUD limits apply once.
func shoulder_socket() -> Vector2:
	if puppet != null: return puppet.shoulder_rig_pos()
	return spine.transform * upper[1].position

func tool_socket() -> Vector2:
	if puppet != null: return to_local(puppet.wrist_near.global_position)
	if family != null: return family.transform * family.grip_pixel()
	return (spine.transform * upper[1].transform * sleeves[1].transform * hands[1].transform) * Vector2(TOOL.grip)

func _mount(hat: Sprite2D, height: float, face: Transform2D) -> void:
	if puppet != null:
		if not visual_crown.is_empty() and hat.texture != null:
			var parent_node := hat.get_parent() as Node2D
			if parent_node != null and puppet.is_inside_tree():
				hat.position = parent_node.to_local(puppet.hat_global_position())
				hat.rotation = puppet.hat_global_rotation() - parent_node.global_rotation
				var target_h := puppet.hat_visual_height(height)
				if target_h > 0.0:
					hat.scale = Vector2.ONE * (target_h / hat.texture.get_height())
		return
	if family != null:
		if not family.cap_key.is_empty() and hat.texture != null:
			hat.position = (hat.get_parent() as Node2D).to_local(family.to_global(family.crown_pixel()))
			hat.rotation = family.rotation
			hat.scale = Vector2.ONE * height / family.PAINTED_HEIGHT
		return
	# Street helmets are integral to the head texture. The hidden sprite is
	# only a release socket and carries the detached equipment art.
	if hat.visible or (has_fitted_crown() and hat.texture != null):
		hat.position = transform * (face * Vector2(crown.socket))
		hat.rotation = face.get_rotation()
		hat.scale = Vector2.ONE * height * float(crown.height) / hat.texture.get_height()
