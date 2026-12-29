extends RefCounted
class_name MintAtmosphere

const LEAF := preload("res://assets/ui/effect_leaf.svg")

static func drift(parent: Node, span: Vector2, amount: int) -> void:
	var air := CPUParticles2D.new()
	air.texture = LEAF
	air.position = Vector2((span.x + span.y) * 0.5, -14)
	air.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	air.emission_rect_extents = Vector2((span.y - span.x) * 0.5, 2)
	air.amount = amount
	air.lifetime = 6.2
	air.preprocess = 4.0
	air.direction = Vector2(0.40, 1)
	air.spread = 23
	air.gravity = Vector2(3, 5)
	air.initial_velocity_min = 18
	air.initial_velocity_max = 34
	air.angular_velocity_min = -45
	air.angular_velocity_max = 49
	air.scale_amount_min = 0.42
	air.scale_amount_max = 0.68
	var light := Gradient.new()
	light.offsets = PackedFloat32Array([0.0, 0.32, 0.68, 1.0])
	light.colors = PackedColorArray([Color("#dafaaccc"), Color(1.32, 1.19, 0.84, 0.94),
		Color("#d3ffa7dc"), Color("#bfdd9700")])
	air.color_ramp = light
	parent.add_child(air)

# Separate reservations keep decorative credits from starving a landing.
const SCATTER := {
	"credit": {"limit":96, "leaves":8, "ink":Color("#fce29b")},
	"ground": {"limit":32, "leaves":5, "ink":Color("#d2d19b")}
}

class Scatter extends MultiMeshInstance2D:
	const MOTION := preload("res://ui/shaders/scatter.gdshader")
	const MS := 480.0
	var slots := PackedFloat64Array()
	var leaves: int
	var cursor := 0
	var serial := 0
	var epoch := 0.0
	var expiry := 0.0
	var last_clock := -1.0

	func _init(spec: Dictionary) -> void:
		texture = LEAF
		z_index = 92
		self_modulate = spec.ink
		leaves = spec.leaves
		slots.resize(spec.limit)
		var quad := QuadMesh.new()
		quad.size = texture.get_size()
		multimesh = MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_2D
		multimesh.use_custom_data = true
		multimesh.mesh = quad
		multimesh.instance_count = slots.size() * leaves
		multimesh.visible_instance_count = 0
		material = ShaderMaterial.new()
		material.shader = MOTION
		material.set_shader_parameter("life_s",MS/1000.0)
		hide()

	func scatter(point: Vector2, clock: float) -> bool:
		if clock >= expiry:
			cursor = 0
			epoch = clock
			last_clock = -1.0
			multimesh.visible_instance_count = 0
		elif slots[cursor] > clock: return false
		expiry = clock + MS
		slots[cursor] = expiry
		var first := leaves * cursor
		cursor = (cursor + 1) % slots.size()
		var time := (clock - epoch)/1000.0
		var placement := Transform2D(0.0,point)
		# Deterministic spread: never consume run RNG or the global RNG.
		for j in leaves:
			serial = (serial + 1) % 8192
			multimesh.set_instance_transform_2d(first+j,placement)
			multimesh.set_instance_custom_data(first+j,Color(time,
				fposmod(serial*0.618034,1.0),fposmod(serial*0.414214,1.0),fposmod(serial*0.732051,1.0)))
		multimesh.visible_instance_count = maxi(first+leaves,multimesh.visible_instance_count)
		show()
		sync(clock)
		return true

	func sync(clock: float) -> void:
		if not visible or clock == last_clock: return
		last_clock = clock
		if clock >= expiry:
			multimesh.visible_instance_count = 0
			hide()
		else: material.set_shader_parameter("now_s",(clock - epoch)/1000.0)
