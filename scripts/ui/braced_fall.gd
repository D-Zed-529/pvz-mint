extends RefCounted
## A landing with one authored seat, optional transfer cels and a live grip.
## Time is always measured from the model's removal, not from a previous frame.
const BodySize := preload("res://scripts/ui/zombie_proportions.gd")
const Z := preload("res://scripts/ui/zombie_visuals.gd")
const Tool := preload("res://scripts/ui/braced_tool.gd")
const BODIES := {
	"imp": {"form":"seated", "seat":140.0, "lead":-15.0, "span":680.0,
		"lean":0.15, "compress":0.097, "rebound":0.043},
	"gargantuar": {"form":"kneeling", "seat":186.0, "lead":11.0, "zoom":0.151,
		"lean":-0.09, "compress":0.038, "rebound":0.025}
}
const CONTACT := 238.0
const DROP_AT := 141.0

static func start(view: Dictionary) -> void:
	var body: Dictionary = BODIES[view.defeat_kind]
	var sprite: Sprite2D = view.sprite
	var track := {"body":body, "slots":[], "turn":view.node.rotation, "lead":0.0, "active":-1}
	view["braced"] = track
	if view.get("meal") != null and view.meal.visible:
		track["grip"] = view.meal.wrist
		track["leaf"] = view.meal.food
		track.lead = sprite.position.x
		view.meal.material = null
	if body.form == "seated":
		track.lead += float(body.lead) * float(view.defeat_away)
		_slot(track,body.seat,Z.imp_contact_pose(2),Z.IMP_CONTACT_ROOTS[2],float(view.visual_height)/float(body.span))
	elif body.form == "kneeling":
		var lane := BodySize.giant_lane(int(view.defeat_lane))
		# A low brace is already close to the floor. Never raise it or replay the impact cel.
		var kit := sprite.texture as AtlasTexture
		track.lead = float(body.lead)*lane
		if kit.atlas == Z.GIANT_STRIDE or kit.atlas == Z.GIANT or kit == Z.hammer_pose(0):
			var high := kit == Z.giant(true)
			track["lift_at"] = 34.0 if high else 55.0
			track["lift_angle"] = 0.95 if high else -0.13
			_slot(track,track.lift_at,Z.hammer_pose(0),Z.HAMMER_ROOTS[0],0.283*lane)
			_slot(track,DROP_AT,Z.hammer_pose(2),Z.HAMMER_ROOTS[2],0.265*lane)
		elif kit == Z.low_hammer_pose(false):
			_slot(track,109.0,Z.hammer_pose(2),Z.HAMMER_ROOTS[2],0.164)
			track.lead = 3.0
		_slot(track,body.seat,Z.defeat_pose("gargantuar",true),Z.GIANT_DEFEAT_ROOT,float(body.zoom)*lane)

static func _slot(track: Dictionary, at: float, texture: Texture2D, foot: Vector2, zoom: float) -> void:
	track.slots.append({"at":at,"texture":texture,"center":(texture.get_size()*0.5-foot)*zoom,"zoom":zoom})

static func paint(view: Dictionary, age: float) -> void:
	var actor: Node2D = view.node
	var sprite: Sprite2D = view.sprite
	var track: Dictionary = view.braced
	var body: Dictionary = track.body
	var side: float = view.defeat_away
	var seat: float = body.seat
	var drop := smoothstep(10.0,seat,age)
	var catch := smoothstep(seat,CONTACT,age)
	var recoil := smoothstep(0.0,62.0,age) * (1.0 - smoothstep(62.0,seat,age))
	var bounce := sin(PI * smoothstep(CONTACT,316.0,age))
	var seated := age >= seat
	if track.has("grip"):
		if seated:
			view.meal.hide()
			track.erase("grip")
			sprite.self_modulate.a = 1.0
		else: view.meal.release_grip(track.grip,track.leaf,smoothstep(0.0,86.0,age),drop)
	for i in range(track.slots.size()-1,-1,-1):
		var slot: Dictionary = track.slots[i]
		if age < slot.at: continue
		if track.active != i:
			track.active = i
			sprite.texture = slot.texture
			sprite.scale = Vector2.ONE * slot.zoom
			sprite.rotation = 0.0
			sprite.position = slot.center * Vector2(-1.0 if sprite.flip_h else 1.0,1.0)
			sprite.modulate = view.defeat_tint
		if track.has("lift_at") and age < DROP_AT:
			if not track.has("joint"):
				track["joint"] = Tool.new()
				track.joint.mount(sprite)
			var phase := inverse_lerp(track.lift_at,DROP_AT,age)
			track.joint.angle = lerpf(track.lift_angle,-1.32,phase)
			track.joint.queue_redraw()
		elif track.has("joint"):
			track.joint.queue_free()
			track.erase("joint")
			sprite.self_modulate.a = 1.0
		break
	# Bend above the support point. The toe / folded knee stays at the lane, including on a skipped beat.
	var tilt := float(track.turn) * (1.0 - smoothstep(0.0,52.0,age)) + side * (0.038 * recoil + float(body.lean) * (drop-catch))
	var height := 1.0 - float(body.compress)*drop
	if seated: height = 1.0 + float(body.compress)*(1.0-catch) - float(body.rebound)*bounce
	var slide := 17.0*smoothstep(25.0,CONTACT,age)
	var offset := float(track.lead) * (1.0-catch) if seated else 0.0
	actor.transform = Transform2D(Vector2.RIGHT,Vector2(-tilt,height),Vector2(view.defeat_origin)+Vector2(side*slide+offset,0.0))
