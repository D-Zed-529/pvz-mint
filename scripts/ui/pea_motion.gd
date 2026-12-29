extends RefCounted
class_name MintPeaMotion

const BODY := preload("res://ui/shaders/pea_body.gdshader")
const PlantSpring := preload("res://scripts/ui/plant_spring.gd")
const SPRING_MS := 245.0

# All displacements use fractions of the painted tile. The last 12% stays
# planted by pea_stem.gdshaderinc; muzzle marks and the ward read the same bend.
# pressure = (side, down); settle is a rendering duration, never a fire cooldown.
const STEMS := {
	"peashooter":{"rate":0.0030, "phase":0.0, "sway":0.0252, "pressure":Vector2(-0.028,0.033),
		"settle":235.0,"shot":Vector3(-0.128,0.123,0.034),"rear":true},
	"corn_thrower":{"rate":0.00245, "phase":1.2, "sway":0.023, "pressure":Vector2(-0.032,0.044),
		"settle":285.0,"shot":Vector3(-0.013,-0.030,-0.016),"forked":true,
		"limb_pivot":Vector2(0.50,0.31),"limb_span":0.28,"limb_throw":0.25,"limb_return":0.09},
	"sunflower":{"rate":0.0028, "phase":0.55, "sway":0.039, "pressure":Vector2(-0.054,0.049),
		"settle":300.0,"shot":Vector3(-0.048,-0.048,0.012)},
	"sunflower_twin":{"rate":0.00255, "phase":0.8, "sway":0.031, "pressure":Vector2(-0.041,0.046),
		"settle":315.0,"forked":true,"counter":0.009,"shot":Vector3(-0.048,-0.048,0.012)}
}

static func profile(plant: MintPlant) -> Dictionary:
	return STEMS.get(plant.art if plant.id == "sunflower" else plant.id,{})

static func sample(plant: MintPlant, spec: Dictionary, view: Dictionary, now: float, flash_ms: float) -> Vector4:
	var motion := Vector4.ZERO
	if spec.has("shot"):
		motion = _fire(spec, now-plant.last_shot, now-plant.last_rear)
	# Cell-dependent phase, independent of plant processing order or gameplay RNG.
	var phase := now * float(spec.rate) + float(spec.phase) + plant.cell.x*1.31 + plant.cell.y*2.17
	motion.w = sin(phase)*float(spec.sway)
	if spec.has("counter"):
		var head := cos(phase*1.18)*float(spec.counter)
		motion.x += head
		motion.y -= head
	var t := PlantSpring.body_age(plant,view,now,flash_ms) / float(spec.settle)
	if t >= 0.0 and t < 1.0:
		var press := smoothstep(0.0,0.16,t)*(1.0-smoothstep(0.16,0.68,t))
		press -= 0.24*sin(clampf((t-0.57)/0.43,0.0,1.0)*PI)
		var impulse := Vector2(spec.pressure)*press
		motion.w += impulse.x
		motion.z += impulse.y
	return motion

static func _fire(spec: Dictionary, front_ms: float, rear_ms: float) -> Vector4:
	var shot: Vector3 = spec.shot
	var front := _spring(front_ms)
	if spec.get("rear",false):
		var back := _spring(rear_ms)
		return Vector4(shot.x*front,shot.y*back,maxf(absf(front),absf(back))*shot.z,0.0)
	return Vector4(shot.x*front,shot.y*front,shot.z*front,0.0)

static func recoil(plant: MintPlant, now: float) -> Vector4:
	return _fire(STEMS.peashooter,now-plant.last_shot,now-plant.last_rear)

static func cup_recoil(age: float) -> Vector4:
	return _fire(STEMS.corn_thrower,age,INF)

static func _spring(age: float) -> float:
	if age < 0.0 or age >= SPRING_MS: return 0.0
	var release := 1.0 - smoothstep(18.0, 132.0, age)
	var ring := sin(clampf((age - 82.0) / 163.0, 0.0, 1.0) * TAU) * 0.30
	return release - ring

static func limb_profile(spec: Dictionary, age: float) -> Vector4:
	if not spec.has("limb_pivot") or age <= 0.0 or age >= 225.0: return Vector4.ZERO
	var release := smoothstep(0.0, 64.0, age) * (1.0 - smoothstep(65.0, 146.0, age))
	var settle := sin(clampf((age - 123.0) / 102.0, 0.0, 1.0) * PI)
	var angle := float(spec.limb_throw) * release - float(spec.limb_return) * settle
	var pin: Vector2 = spec.limb_pivot
	return Vector4(pin.x, pin.y, angle, float(spec.limb_span))

static func port(at: Vector2, motion: Vector4, split: bool, limb := Vector4.ZERO) -> Vector2:
	# The pulse rides the same painted nozzle deformation as the fighter sprite.
	var stem := 1.0 - smoothstep(0.53, 0.88, at.y)
	var forward := smoothstep(0.30, 0.62, at.x) if split else 1.0
	var local := Vector2.ZERO
	if limb.z != 0.0:
		var pin := Vector2(limb.x, limb.y)
		var weight := (1.0 - smoothstep(pin.x - limb.w, pin.x - limb.w * 0.04, at.x)) * (1.0 - smoothstep(pin.y + limb.w * 0.04, pin.y + limb.w * 0.70, at.y))
		var arm := at - pin
		local = arm.rotated(limb.z * weight) - arm
	return at + Vector2(lerpf(motion.y, motion.x, forward) + motion.w, motion.z) * stem + local

static func tile(texture: Texture2D) -> Vector4:
	if texture is AtlasTexture:
		var picked := texture as AtlasTexture
		var dims := picked.atlas.get_size()
		return Vector4(picked.region.position.x / dims.x, picked.region.position.y / dims.y,
			picked.region.size.x / dims.x, picked.region.size.y / dims.y)
	return Vector4(0.0, 0.0, 1.0, 1.0)

static func paint(sprite: Sprite2D, view: Dictionary, motion: Vector4, split: bool, flash: float, leaf_grade := 0.0, painted_details := Vector3.ZERO, limb := Vector4.ZERO, pea_element := 0) -> void:
	var material: ShaderMaterial = view.get("pea_body")
	if material == null:
		material = ShaderMaterial.new()
		material.shader = BODY
		view["pea_body"] = material
	if view.get("pea_tile_texture") != sprite.texture:
		material.set_shader_parameter("tile", tile(sprite.texture))
		view["pea_tile_texture"] = sprite.texture
	material.set_shader_parameter("bend", motion)
	material.set_shader_parameter("forked", split)
	material.set_shader_parameter("flash", flash)
	if view.get("pea_limb") != limb:
		material.set_shader_parameter("stem_limb", limb)
		view["pea_limb"] = limb
	if float(view.get("pea_leaf_grade", -1.0)) != leaf_grade:
		material.set_shader_parameter("leaf_grade", leaf_grade)
		view["pea_leaf_grade"] = leaf_grade
	if view.get("pea_painted_details") != painted_details:
		material.set_shader_parameter("painted_details", painted_details)
		view["pea_painted_details"] = painted_details
	if view.get("pea_element") != pea_element:
		material.set_shader_parameter("pea_element", pea_element)
		view["pea_element"] = pea_element
	if sprite.material != material: sprite.material = material
