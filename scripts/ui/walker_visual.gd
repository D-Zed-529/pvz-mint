extends Node2D
class_name MintWalkerVisual
## The floor and equipment anchors are per pose, independent of collision and travel speed.

const FRAMES := preload("res://assets/combat/walker_frames.png")
const NORMAL_FRAMES := preload("res://assets/combat/walker_warm_steps.png")
const Profiles := preload("res://scripts/ui/street_profiles.gd")
const StreetRig := preload("res://scripts/ui/street_rig.gd")
const FamilyArt := preload("res://scripts/ui/street_family_art.gd")
const PaperMeal := preload("res://scripts/ui/newspaper_meal_art.gd")
const BiteClock := preload("res://scripts/ui/zombie_bite_clock.gd")
var paper_feeding := false
var paper_bite_at := -INF
var paper_still := {}
var paper_still_rage := false
var street: StreetRig
var tool_blend := 0.0
var target := Vector2(-44, -55)
var pre_bite := INF
const IMPACT := preload("res://ui/shaders/walker_impact.gdshader")
const EQUIPMENT := preload("res://assets/combat/walker_equipment.png")
# Source rect, pair of feet center, crown, near hand. Anchors are in atlas pixels.
const POSES := [
	[Rect2(190, 16, 386, 548), Vector2(379, 561), Vector2(272, 60), Vector2(298, 358)],
	[Rect2(771, 15, 356, 552), Vector2(954, 565), Vector2(856, 61), Vector2(899, 364)],
	[Rect2(165, 615, 433, 553), Vector2(380, 1165), Vector2(274, 652), Vector2(296, 960)],
	[Rect2(645, 638, 542, 526), Vector2(992, 1163), Vector2(867, 681), Vector2(756, 881)],
]
const STEP_ORDER := [0, 1, 2, 1]
const PAPER_STEP := 10.0
const PAPER_RAGE_STEP := 13.0
const GEAR_REGIONS := {
	"conehead": Rect2(61, 20, 378, 460), "conehead_damaged": Rect2(562, 22, 398, 457),
	"buckethead": Rect2(1074, 49, 390, 425), "buckethead_damaged": Rect2(51, 553, 389, 431),
	"paper": Rect2(489, 548, 522, 444), "pickaxe": Rect2(1070, 531, 446, 466)
}
const LOOSE_HELMETS := preload("res://assets/combat/street_loose_helmets.png")
const LOOSE_RECTS := {
	"conehead": Rect2(16,16,378,460), "conehead_damaged": Rect2(410,16,398,457),
	"buckethead": Rect2(824,16,390,425), "buckethead_damaged": Rect2(1230,16,389,431)
}
static var textures := {}

var figure: Sprite2D
var gear: Sprite2D
var hand_item: Sprite2D
var last_x := NAN
var last_ground_lane := NAN
var distance := 0.0
var active_gear := ""
var active_item := ""
var gear_changed: Texture2D
var gear_dropped_at: Vector2
var gear_dropped_span := 0.0
var pose_index := -1
var rim_light: ShaderMaterial

static func _tile(key: String, atlas: Texture2D, region: Rect2) -> AtlasTexture:
	if not textures.has(key):
		var tile := AtlasTexture.new()
		tile.atlas = atlas
		tile.region = region
		tile.filter_clip = true
		textures[key] = tile
	return textures[key]

static func equipment(key: String) -> Texture2D:
	if key == Profiles.TOOL.tile: return StreetRig.PuppetRig.TEX_PICKAXE
	var puppet_hat := StreetRig.PuppetRig.hat_texture(key)
	if puppet_hat != null: return puppet_hat
	if FamilyArt.HEADS.has(key): return FamilyArt.helmet(key)
	return _tile(key, EQUIPMENT, GEAR_REGIONS[key])

static func _frame(index: int, ordinary := false) -> AtlasTexture:
	if ordinary: return _tile("normal-portrait", NORMAL_FRAMES, Rect2(170, 8, 392, 581))
	return _tile(str(index), FRAMES, POSES[index][0])

func _ready() -> void:
	figure = Sprite2D.new()
	gear = Sprite2D.new()
	hand_item = Sprite2D.new()
	add_child(figure)
	add_child(gear)
	add_child(hand_item)

static func helmet_key(actor: MintZombie) -> String:
	return Profiles.helmet_key(actor)

static func handheld_key(actor: MintZombie) -> String:
	return Profiles.TOOL.tile if actor.worker else ("paper" if actor.portrait() == "newspaper" else "")

static func fitted_key(actor: MintZombie) -> String:
	return actor.portrait() if actor.id == "newspaper" else MintFittedWalkerArt.key_for(helmet_key(actor), actor.worker)

func set_outfit(actor: MintZombie) -> void:
	var hat := helmet_key(actor)
	if hat != active_gear:
		if active_gear != "":
			gear_changed = gear.texture
			gear_dropped_at = gear.global_position
			gear_dropped_span = worn_gear_span()
		active_gear = hat
		gear.texture = equipment(hat) if hat != "" else null
	var hand := handheld_key(actor)
	if active_item != hand:
		if active_item != "":
			gear_changed = hand_item.texture
			gear_dropped_at = hand_item.global_position
		active_item = hand
		hand_item.texture = equipment(hand) if hand != "" else null

func worn_gear_span() -> float:
	if street != null and street.puppet != null and street.puppet.hat_sp.visible and street.puppet.hat_sp.texture != null:
		var s := street.puppet.hat_sp.texture.get_size() * street.puppet.hat_sp.global_scale.abs()
		return maxf(s.x, s.y)
	if gear.texture == null or not FamilyArt.same_crown(gear.texture): return 0.0
	var size := gear.texture.get_size() * gear.global_scale.abs()
	return maxf(size.x, size.y)

func prepare_contact(at: Vector2, lead_ms: float, lower_tool: float) -> void:
	target = at
	pre_bite = lead_ms
	tool_blend = lower_tool

func animate(actor: MintZombie, now: float, height: float, freeze: bool, flash: Material, finishing_bite := false, hit := 0.0, stretch := 1.0, falling := 0.0, travel_x := NAN) -> void:
	var x := actor.x if is_nan(travel_x) else float(travel_x)
	if is_nan(last_x):
		last_x = x
		distance = (actor.get_instance_id() % 13) * 3.3
	var lane := actor.ground_lane()
	var cross_travel := 0.0
	# Walking cels follow diagonal ground distance, not just horizontal drift.
	# Only the actual migration state contributes; unrelated row teleports do not.
	if actor.migration_to_row >= 0 and not is_nan(last_ground_lane):
		cross_travel = (lane - last_ground_lane) * 90.0
	var travel := Vector2(x - last_x, cross_travel).length() if not freeze else 0.0
	distance += travel
	last_x = x
	last_ground_lane = lane
	var pace := PAPER_RAGE_STEP if actor.id == "newspaper" and actor.upgraded else PAPER_STEP
	var pedestrian := Profiles.BODIES.has(actor.id)
	var biting := not freeze and (actor.attacking or finishing_bite)
	scale.x = -1.0 if actor.direction() > 0 else 1.0
	var tool_pose := actor.worker
	if pedestrian or tool_pose:
		if street == null:
			street = StreetRig.new()
			add_child(street)
			move_child(street, 0)
		street.show()
		figure.hide()
		hand_item.visible = tool_pose
		gear.visible = not active_gear.is_empty() and not pedestrian
		street.pose(actor, now, height, travel * stretch, hit, finishing_bite, gear, target, tool_blend, pre_bite, falling)
		if tool_pose:
			street.fit_worker_tool(hand_item)
			if street.family != null or street.puppet != null: hand_item.hide()
		pose_index = 3 if biting else floori(street.stride * 4.0) % 4
		modulate = Color("#b2cdef") if freeze else Color.WHITE
		if street.material != flash:
			street.material = flash
			for part in street.pieces: part.material = flash
			if street.puppet != null: street.puppet.material = flash
		hand_item.material = flash
		gear.material = _impact_light(street.crown.glint, hit) if gear.visible and hit > 0.0 else null
		return
	if street != null:
		street.hide()
		figure.show()
		gear.rotation = 0.0
	var index: int = STEP_ORDER[posmod(floori(distance / pace), STEP_ORDER.size())]
	if biting: index = 3
	if actor.id == "newspaper" and actor.action_at >= 0.0 and not actor.upgraded: index = 0
	pose_index = index
	var key := fitted_key(actor)
	var fitted := MintFittedWalkerArt.frames(key)
	gear.visible = fitted.is_empty()
	hand_item.visible = fitted.is_empty()
	if fitted.is_empty():
		var pose: Array = POSES[index]
		var crop: Rect2 = pose[0]
		var feet: Vector2 = pose[1]
		var zoom := height / 546.0
		figure.texture = _frame(index)
		figure.scale = Vector2.ONE * zoom
		figure.position = (crop.get_center() - feet) * zoom
		gear.position = (pose[2] - feet) * zoom + Vector2(4, -7 if active_gear.begins_with("bucket") else -10)
		if gear.texture != null: gear.scale = Vector2.ONE * (height * 0.27 / gear.texture.get_height())
		hand_item.position = (pose[3] - feet) * zoom + Vector2(-4, 1)
		if hand_item.texture != null: hand_item.scale = Vector2.ONE * (height * 0.27 / hand_item.texture.get_height())
	else:
		var art_index := posmod(floori(distance / pace), mini(fitted.size(), 2))
		if key in ["newspaper", "newspaper_angry"]: art_index = STEP_ORDER[posmod(floori(distance / pace), STEP_ORDER.size())]
		var pose := fitted[art_index]
		if actor.id == "newspaper":
			var can_eat := actor.action_at < 0.0 or actor.upgraded
			var active := can_eat and not freeze and (biting or is_finite(pre_bite))
			var held := freeze and can_eat and not paper_still.is_empty() and paper_still_rage == actor.upgraded
			paper_feeding = active or held
			if active:
				var first := BiteClock.first(actor) or is_finite(pre_bite)
				var remaining := pre_bite if is_finite(pre_bite) else BiteClock.remaining(actor, now)
				var feed_phase := clampf(1.0 - remaining / 720.0, 0.0, 1.0) if first else BiteClock.phase(actor, now)
				var contact := BiteClock.happened(actor, now)
				pose = PaperMeal.pose(actor.upgraded, feed_phase, (actor.visual_bite_count % 2 if first and not contact else BiteClock.hand(actor)), first, contact)
				paper_still = pose
				paper_still_rage = actor.upgraded
				if contact and actor.visual_bite_at == now: paper_bite_at = now
			elif held:
				pose = paper_still
			else:
				paper_still = {}
		var tex: Texture2D = pose.texture
		var zoom := height / float(pose.span)
		figure.texture = tex
		figure.scale = Vector2.ONE * zoom
		figure.position = (tex.get_size() * 0.5 - Vector2(pose.origin)) * zoom
		var accessory := Vector2(pose.accessory) * zoom
		gear.position = accessory
		if actor.id == "newspaper": hand_item.position = accessory
	modulate = Color("#b2cdef") if freeze else Color.WHITE
	for sprite: Sprite2D in [figure, gear, hand_item]:
		if sprite.material != flash: sprite.material = flash

func _impact_light(glint: Color, pulse: float) -> ShaderMaterial:
	if rim_light == null:
		rim_light = ShaderMaterial.new()
		rim_light.shader = IMPACT
		rim_light.set_shader_parameter("glint", glint)
	rim_light.set_shader_parameter("crown", Vector2.ZERO)
	rim_light.set_shader_parameter("radius", gear.texture.get_size() * 0.61)
	rim_light.set_shader_parameter("pulse", pulse)
	return rim_light

static func portrait(id: String) -> Texture2D:
	if id in ["normal", "zombie"]: return StreetRig.OrdinaryCels.portrait()
	var fitted := FamilyArt.portrait(id)
	if fitted != null: return fitted
	if id.begins_with("worker_"): return StreetRig.WorkerTool.portrait(id.trim_prefix("worker_"))
	var clean := StreetRig.Finish.portrait(id)
	if clean != null: return clean
	var legacy := MintFittedWalkerArt.frames(id)
	return legacy[0].texture if not legacy.is_empty() else _frame(0, id == "normal")
