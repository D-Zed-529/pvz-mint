extends Node2D
## Separate the defeated character's own painted cel, preserving crowns, clothing
## and hand tools. Only watermelon strikes opt in; legacy defeat routes stay put.
const Finish := preload("res://scripts/ui/boss_finish.gd")
const CUT := preload("res://ui/shaders/watermelon_head_cut.gdshader")
const SHADE := preload("res://assets/combat/ground_shadow.svg")
const END_MS := 640.0
const PROFILES := {
	"conehead": Vector4(-0.085, -0.695, 0.25, -0.12),
	"buckethead": Vector4(-0.085, -0.695, 0.24, -0.12),
	"worker_grounded": Vector4(0.055, -0.71, 0.46, -0.34),
	"worker": Vector4(0.055, -0.71, 0.46, -0.34),
	"newspaper": Vector4(-0.085, -0.647, 0.363, 0.15),
	"backup_dancer": Vector4(-0.045, -0.65, 0.32, -0.08),
	"football": Vector4(0.025, -0.484, 0.24, -0.25),
	"pole_vault": Vector4(-0.17, -0.655, 0.27, -0.09),
	"exploder": Vector4(-0.233, -0.702, 0.197, -0.10),
	"wild_dog": Vector4(-0.20, -0.39, 0.0, 0.0),
}

var body: Node2D
var head: Node2D
var shadow: Sprite2D
var anchor: Vector2
var lift: float
var landing: float
var sweep: float
var facing: float
var grounded := false

func start(view: Dictionary) -> bool:
	var kind: String = view.defeat_kind
	if not PROFILES.has(kind): return false
	var actor: Node2D = view.node
	var span := float(view.visual_height)
	var r: Vector4 = PROFILES[kind]
	facing = -float(view.defeat_away)
	if facing == 0.0: facing = -1.0
	# Profile coordinates are authored with the usual left-facing portrait.
	var handed := -facing
	var neck := Vector2(r.x * handed, r.y) * span
	if kind == "pole_vault" and view.get("vaulter_hold", false):
		var sprite: Sprite2D = view.sprite
		var axis: Vector2 = actor.to_local(sprite.to_global(sprite.get_rect().get_center()))
		neck.y = minf(neck.y, axis.y - 0.10 * span)
	var edge := Vector2(neck.x - r.z * span, neck.x + r.z * span)
	if kind == "wild_dog":
		anchor = neck + Vector2(-0.25, -0.25) * span
	else:
		anchor = neck + Vector2(0.0, -0.17) * span
	lift = maxf(4.0, span * 0.08)
	landing = -maxf(5.0, span * (0.105 if kind == "wild_dog" else 0.145))
	sweep = clampf(span * 0.48, 25.0, 57.0)
	var oval := Vector2.ZERO
	if kind in ["newspaper", "pole_vault", "exploder", "backup_dancer"]:
		oval = Vector2(r.z * span, span * (0.255 if kind == "exploder" else 0.37))
	var rig: MintWalkerVisual = view.get("rig")
	var puppet: MintWalkerPuppetRig = rig.street.puppet if rig != null and rig.street != null else null
	var jointed := puppet != null and puppet.head_sp.is_visible_in_tree()
	var parts: Array[Sprite2D] = []
	if not jointed:
		for part: Sprite2D in actor.find_children("*", "Sprite2D", true, false):
			if part.is_visible_in_tree() and part.texture != null and part.self_modulate.a > 0.0 and part.modulate.a > 0.0:
				parts.append(part)
		if parts.is_empty(): return false
	body = Node2D.new()
	head = Node2D.new()
	shadow = Sprite2D.new()
	actor.add_child(self)
	add_child(shadow)
	add_child(body)
	add_child(head)
	head.z_index = 1
	shadow.texture = SHADE
	shadow.scale = Vector2(sweep * 0.53, 8.0) / shadow.texture.get_size()
	# A puppet already has a clean neck seam. Keep the skull, jaw and both
	# sides of the crown whole, and avoid clipping every limb into two draws.
	if jointed:
		rig.street.material = null
		puppet.material = null
		rig.reparent(body, true)
		head.modulate = rig.modulate
		head.z_index = puppet.spine.z_index + puppet.head_bone.z_index
		for part: Sprite2D in [puppet.head_sp, puppet.hat_sp]:
			part.reparent(head, true)
			part.position -= anchor
		advance(0.0)
		return true
	var original: Transform2D = actor.global_transform.affine_inverse()
	for part in parts:
		var pose := original * part.global_transform
		var skip_head: bool = part == view.get("shaft") or part == view.get("pole_set")
		var copied_body := _copy(part, actor, pose, neck, edge, r.w * handed, oval, 0.64 if kind == "football" else 0.15, kind == "wild_dog", false) if not skip_head else _plain_copy(part, actor, pose)
		body.add_child(copied_body)
		if not skip_head:
			var copied_head := _copy(part, actor, pose, neck, edge, r.w * handed, oval, 0.64 if kind == "football" else 0.15, kind == "wild_dog", true)
			head.add_child(copied_head)
			copied_head.position -= anchor
		part.hide()
	advance(0.0)
	return true

func _plain_copy(source: Sprite2D, actor: Node2D, pose: Transform2D) -> Sprite2D:
	var part := Sprite2D.new()
	part.texture = source.texture
	part.centered = source.centered
	part.offset = source.offset
	part.flip_h = source.flip_h
	part.flip_v = source.flip_v
	part.hframes = source.hframes
	part.vframes = source.vframes
	part.frame = source.frame
	part.region_enabled = source.region_enabled
	part.region_rect = source.region_rect
	part.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var tint := source.self_modulate
	var total_z := 0
	var cursor: Node = source
	while cursor != null and cursor != actor:
		if cursor is CanvasItem:
			var item := cursor as CanvasItem
			tint *= item.modulate
			if item.z_as_relative: total_z += item.z_index
			else:
				total_z = item.z_index
				break
		cursor = cursor.get_parent()
	part.modulate = tint
	part.z_index = total_z
	part.transform = pose
	return part

func _copy(source: Sprite2D, actor: Node2D, pose: Transform2D, neck: Vector2, edge: Vector2, slope: float, oval: Vector2, taper: float, distal: bool, fragment: bool) -> Sprite2D:
	var part := _plain_copy(source, actor, pose)
	var mask := ShaderMaterial.new()
	mask.shader = CUT
	if Finish.painted(source): mask.set_shader_parameter("painted", true)
	mask.set_shader_parameter("basis_x", pose.x)
	mask.set_shader_parameter("basis_y", pose.y)
	mask.set_shader_parameter("sprite_origin", pose.origin)
	mask.set_shader_parameter("crown_limit", edge)
	mask.set_shader_parameter("neck_origin", neck)
	mask.set_shader_parameter("neck_slope", slope)
	mask.set_shader_parameter("oval", oval)
	mask.set_shader_parameter("taper", taper)
	mask.set_shader_parameter("distal", distal)
	mask.set_shader_parameter("head_fragment", fragment)
	part.material = mask
	return part

func advance(age: float) -> void:
	var fall := clampf(age / 337.0, 0.0, 1.0)
	var bounce := clampf((age - 337.0) / 125.0, 0.0, 1.0)
	var coast := smoothstep(0.0, 1.0, fall) + 0.16 * bounce
	head.position = Vector2(anchor.x + facing * sweep * coast,
		lerpf(anchor.y, landing, fall * fall) - lift * sin(PI * fall) - 5.0 * sin(PI * bounce))
	head.rotation = facing * (0.88 * coast + 0.22 * bounce)
	head.modulate.a = 1.0 - smoothstep(467.0, END_MS, age)
	grounded = age >= 462.0
	var slump := smoothstep(35.0, 285.0, age)
	body.position = Vector2(-facing * 9.0 * slump, 5.0 * slump)
	body.rotation = -facing * 0.71 * slump
	body.modulate.a = 1.0 - smoothstep(337.0, 530.0, age)
	shadow.position = Vector2(head.position.x, 2.0)
	shadow.modulate.a = (0.16 + 0.59 * fall) * (1.0 - smoothstep(462.0, END_MS, age))

