extends RefCounted
## The walking skeleton keeps its pelvis, legs and head for the entire swing.
## Arm and tool sockets use the same 400-high coordinates as stride_parts.
const SkinKit := preload("res://scripts/ui/painted_skin.gd")
const FAR := 9
const TOOL := 11
const NEAR := 12
const SHOULDER := Vector2(304,146)
const ELBOW := Vector2(349,206)
const FIST := Vector2(338,271)
const GRIP := Vector2(150,231)
const SECOND_HAND := Vector2(23,75)
const SOLE := Vector2(14,105)
const FIT := 0.84
const DOWN := -1.26
const RECOVERY_MS := 780.0
const FALL_MS := 494.0

var bone: Bone2D
var loaded := false
var last_pose: Dictionary
var interrupted: Dictionary
var release_at := -INF
var stance := Vector2.ZERO

static func append_bones(specs: Array) -> void:
	var back := Vector2(214,155)
	specs.append(["FarBicep",1,back,back + ELBOW-SHOULDER])
	specs.append(["FarForearm",FAR,back + ELBOW-SHOULDER,back + FIST-SHOULDER])
	specs.append(["Mallet",FAR+1,back + FIST-SHOULDER,back + FIST-SHOULDER + SOLE-GRIP])
	specs.append(["NearBicep",1,SHOULDER,ELBOW])
	specs.append(["NearForearm",NEAR,ELBOW,FIST])

func bind(rig) -> void:
	# The whole grip (including the thumb) stays on the staff. The other
	# hand reaches across and closes around the lower end as it comes down.
	for arm: int in [FAR,NEAR]:
		rig._cut(arm,SHOULDER,[264,153,266,140,272,129,278,132,281,121,292,113,303,110,
			315,112,329,120,337,135,339,144,368,145,384,188,376,214,360,225,337,222,
			316,205,306,203,291,197,277,182,270,170],rig.pattern.texture,arm==FAR)
		rig._cut(arm+1,ELBOW,[314,207,323,190,338,178,354,174,370,174,383,182,397,205,
			392,284,369,307,343,303,322,299,306,290,298,280,298,269,304,253,320,241,321,235],rig.pattern.texture,arm==FAR)
		rig.joints[arm].move_child(rig.joints[arm+1],-1)
	rig.joints[1].move_child(rig.joints[2],-1)
	rig.joints[1].move_child(rig.joints[NEAR],-1)
	rig.joints[FAR+1].move_child(rig.joints[TOOL],-1)
	# Both upper limbs draw under their respective forearms, the far one
	# behind the collar. The head can occlude the handle on the upswing.
	rig.joints[FAR].show_behind_parent = true
	bone = rig.joints[TOOL]
	rig._cut(TOOL,GRIP,[0,0,190,0,190,83,190,106,197,130,191,148,169,177,179,193,189,212,
		190,249,181,265,202,322,196,331,177,341,162,341,143,279,120,270,104,222,100,201,0,212],MintZombieVisuals.giant(false))

func ground_world() -> Vector2:
	return bone.to_global(SOLE-GRIP)

# Only hammer_contact may put the iron on the ground. Track the same lawn
# point as the dust while the simulation resumes movement under recovery.
func sample(now: float, left: float, duration: float, age: float, ground: Vector2, under_tray: bool) -> Dictionary:
	var load_ms := duration-left
	var brace := smoothstep(0.0,398.0,load_ms)
	var raise := smoothstep(346.0,1600.0,load_ms)
	var heave := smoothstep(1720.0,2470.0,load_ms)
	# A fractional last tick may still be waiting for the damage event.
	var release := clampf(1.0-left/FALL_MS,0.0,0.992)
	var drive := release*release
	var strike := is_finite(age)
	var locked := is_finite(left)
	var recovery := smoothstep(125.0,RECOVERY_MS,age) if strike else 1.0
	var tension := sin(PI*release)
	var crouch := 13.0*brace - 18.0*raise + 7.0*heave + 30.0*drive
	var load := Vector2(-6*brace + 15*raise - 23*drive, crouch)
	var tilt := -0.091*brace + 0.24*raise - 0.53*smoothstep(0.0,0.90,release)
	var hand := Vector2(-137,-166).lerp(Vector2(-133,-128),brace)
	hand = hand.lerp(Vector2(-100,-313),raise) + Vector2(-26.0,-5.0)*sin(raise*PI)
	hand += Vector2(20,-11)*heave - Vector2(15.0,2.0)*tension
	var angle := -0.11*brace + 1.01*raise + 0.24*heave
	# In the first lane a vertical lift would vanish behind the tray.
	# Pull the tool in low, then reach out sideways and drive it down.
	# Its painted size, grip and ground face remain unchanged.
	if under_tray:
		load.y += (7.0*raise + 5.0*heave)*(1.0-drive)
		hand = Vector2(-108,-155).lerp(Vector2(-79,-115),brace)
		hand = hand.lerp(Vector2(-125,-160),raise) + Vector2(-25,-32)*heave
		hand.x -= 22.0*tension
		angle = -0.94 - 0.34*brace + 0.37*raise - 0.28*heave
	var slam := ground - (SOLE-GRIP).rotated(DOWN)*FIT
	var peak := sin(PI*drive)
	var grip := smoothstep(0.15,0.79,release)
	hand = hand.lerp(slam,drive) + (Vector2(-40,0) if under_tray else Vector2(-49,10))*peak
	angle = lerpf(angle,DOWN,drive)
	if under_tray: angle += 0.07*peak
	var weight := brace
	var nod := -0.09*raise+0.20*drive
	if strike:
		var absorb := sin(PI * smoothstep(0.0,185.0,age))
		weight = lerpf(1.0,brace,recovery)
		hand = slam.lerp(hand,recovery) + Vector2(-46,0)*sin(recovery*PI)
		angle = lerpf(DOWN,angle,recovery)
		grip = lerpf(1.0,grip,smoothstep(200.0,634.0,age))
		load = Vector2(-14,32+6*absorb).lerp(load,recovery)
		tilt = lerpf(-0.381-0.055*absorb,tilt,recovery)
		nod = lerpf(0.11-0.065*absorb,nod,recovery)
	var motion := {"hand":hand,"angle":angle,"grip":grip,"shift":load,"tilt":tilt,"nod":nod,"weight":weight}
	# An uprooted target can abort the windup between any two ticks.
	if loaded and not locked and not strike:
		interrupted = last_pose
		release_at = now
	if now-release_at < 415.0 and not strike:
		var fade := smoothstep(0.0,415.0,now-release_at)
		for field: String in motion: motion[field] = lerp(interrupted[field],motion[field],fade)
	loaded = locked
	last_pose = motion
	return motion

func pose(rig, p: Dictionary) -> void:
	var hold: float = p.weight
	var hips: Bone2D = rig.joints[0]
	var back: Bone2D = rig.joints[1]
	var head: Bone2D = rig.joints[2]
	hips.position = hips.position.lerp(Vector2(0,-151),hold) + Vector2(p.shift)
	back.rotation = back.rotation*(1.0-hold) + float(p.tilt)
	head.rotation = head.rotation*(1.0-hold) + float(p.nod)
	var chest := hips.transform * back.transform
	if hold <= 0.0:
		stance = Vector2.ZERO
	else:
		if stance == Vector2.ZERO:
			# Keep the loaded boot in place. Only the airborne foot takes
			# the final balancing step before both legs absorb the blow.
			var support: int = rig.support
			stance[support] = rig.legs[support].ankle.x
			stance[1-support] = -55.0 if stance[support] > 0.0 else 55.0
		for i in 2:
			var leg: Dictionary = rig.legs[i]
			leg.ankle = Vector2(leg.ankle).lerp(Vector2(stance[i],-leg.depth),hold)
			leg.roll = lerpf(leg.roll,leg.level,hold)
			rig._place_leg(i)
	var sway := sin(rig.phase*TAU-1.85)*(1.0-hold)
	var far: Vector2 = p.hand + Vector2(2,4)*sway
	var angle := float(p.angle) + 0.026*sway
	var near: Vector2 = chest * (rig.joints[NEAR].rest.origin+FIST-SHOULDER)
	near.x -= 12.0*sway
	near = near.lerp(far+SECOND_HAND.rotated(angle)*FIT,p.grip)
	_arm(rig.joints,chest,FAR,far)
	_arm(rig.joints,chest,NEAR,near)
	var wrist: Bone2D = rig.joints[FAR+1]
	var parent: Transform2D = chest * rig.joints[FAR].transform * wrist.transform
	bone.transform = parent.affine_inverse()*Transform2D(angle,Vector2.ONE*FIT,0,far)

func _arm(joints: Array[Bone2D], chest: Transform2D, index: int, aim: Vector2) -> void:
	var upper := joints[index]
	var lower := joints[index+1]
	var start := chest * upper.rest.origin
	var elbow := SkinKit.solve_joint(start,aim,SHOULDER.distance_to(ELBOW),ELBOW.distance_to(FIST),-1)
	var bicep := Transform2D((ELBOW-SHOULDER).angle_to(elbow-start),start)
	var forearm := Transform2D((FIST-ELBOW).angle_to(aim-elbow),elbow)
	upper.transform = chest.affine_inverse() * bicep
	lower.transform = bicep.affine_inverse() * forearm
