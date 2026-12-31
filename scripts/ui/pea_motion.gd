extends RefCounted
class_name MintPeaMotion

const BODY := preload("res://ui/shaders/pea_body.gdshader")
const PlantSpring := preload("res://scripts/ui/plant_spring.gd")
const SPRING_MS := 302.0

# All displacements use fractions of the painted tile. The last 12% stays
# planted by pea_stem.gdshaderinc; muzzle marks and the ward read the same bend.
# pressure = (side, down); settle is a rendering duration, never a fire cooldown.
const STEMS := {
	"peashooter":{"nod":0.034, "rate":0.0030, "phase":0.0, "sway":0.0252, "pressure":Vector2(-0.028,0.033),
		"settle":235.0,"shot":Vector3(-0.128,0.123,0.034),"rear":true},
	"watermelon":{"nod":0.021, "pivot_y":0.54, "rate":0.00224, "phase":1.8, "sway":0.016,
		"pressure":Vector2(-0.023,0.032), "settle":345.0},
	"corn_thrower":{"nod":0.018, "pivot_y":0.50, "rate":0.00245, "phase":1.2, "sway":0.023, "pressure":Vector2(-0.032,0.044),
		"settle":285.0,"shot":Vector3(-0.013,-0.030,-0.016),"forked":true,
		"limb_pivot":Vector2(0.50,0.31),"limb_span":0.28,"limb_throw":0.26,"limb_return":0.115},
	"sunflower":{"nod":0.067, "rate":0.0028, "phase":0.55, "sway":0.039, "pressure":Vector2(-0.054,0.049),
		"settle":300.0,"shot":Vector3(-0.048,-0.048,0.012)},
	"sunflower_twin":{"nod":0.044, "rate":0.00255, "phase":0.8, "sway":0.031, "pressure":Vector2(-0.041,0.046),
		"settle":315.0,"forked":true,"counter":0.009,"shot":Vector3(-0.052,-0.014,0.012)},
	"coffee_shroom":{"nod":0.040,"pivot_y":0.49,"rate":0.0035,"phase":1.3,"sway":0.024,
		"pressure":Vector2(-0.037,0.041),"settle":235.0,"shot":Vector3(-0.090,-0.090,0.033)},
	"coffee_scaredy":{"nod":0.054,"pivot_y":0.41,"rate":0.0039,"phase":1.3,"sway":0.034,
		"pressure":Vector2(-0.05,0.048),"settle":245.0,"shot":Vector3(-0.081,-0.081,0.027)},
	"coffee_scaredy_hide":{"nod":0.016,"pivot_y":0.52,"rate":0.0068,"phase":1.3,"sway":0.012,
		"pressure":Vector2(-0.015,0.027),"settle":180.0},
	"coffee_fume":{"nod":0.028,"pivot_y":0.40,"rate":0.00245,"phase":1.3,"sway":0.018,
		"pressure":Vector2(-0.026,0.038),"settle":310.0,"shot":Vector3(-0.055,-0.055,0.021)},
	"coffee_gloom":{"nod":0.026,"pivot_y":0.43,"rate":0.0020,"phase":1.3,"sway":0.014,
		"pressure":Vector2(-0.02,0.033),"settle":335.0,"shot":Vector3(0.0,0.0,0.034)}
}

static func profile(plant: MintPlant) -> Dictionary:
	return STEMS.get(plant.art if plant.id in ["sunflower", "coffee_shroom"] else plant.id,{})

static func phase_at(plant: MintPlant, spec: Dictionary, now: float) -> float:
	# A slight variation in cadence keeps neighbours from nodding like a metronome.
	var seed := plant.cell.x * 1.31 + plant.cell.y * 2.17
	var cycle := now * float(spec.rate) * (1.0 + 0.077 * cos(seed)) + float(spec.phase) + seed
	return cycle + 0.17 * sin(cycle * 2.0 - 0.65)


static func nod(plant: MintPlant, spec: Dictionary, motion: Vector4, now: float) -> float:
	var phase := phase_at(plant, spec, now - 112.0)
	var tilt := (1.47 * sin(phase) + 0.24 * sin(2.0 * phase - 0.24)) * float(spec.nod)
	var torque := motion.x + (motion.y if spec.get("rear", false) else 0.0)
	return clampf(tilt + 0.63 * torque + 0.49 * motion.w - 0.45 * motion.z, -0.23, 0.20)


static func impact(age: float, spec: Dictionary) -> float:
	var t := age / float(spec.settle)
	if t < 0.0 or t >= 1.0: return 0.0
	# Compress fast, carry the weight across the rest pose and damp the return.
	var press := smoothstep(0.0, 0.17, t) * (1.0 - smoothstep(0.18, 0.55, t))
	var spring := smoothstep(0.43, 0.65, t) * (1.0 - smoothstep(0.65, 0.86, t))
	return press - 0.37 * spring + 0.09 * sin(PI * smoothstep(0.81, 1.0, t))


static func sample(plant: MintPlant, spec: Dictionary, view: Dictionary, now: float, flash_ms: float) -> Vector4:
	var motion := Vector4.ZERO
	if spec.has("shot"):
		motion = _fire(spec, now-plant.last_shot, now-plant.last_rear)
		if plant.id == "peashooter" and plant.art.ends_with("_split"):
			motion.x *= 0.62
			motion.y *= 0.62
	var phase := phase_at(plant, spec, now)
	motion.w = (1.83 * sin(phase) + 0.29 * sin(2.0 * phase + 0.3)) * float(spec.sway)
	if spec.has("counter"):
		var head := cos(phase * 1.18) * float(spec.counter)
		motion.x += head
		motion.y -= head
	var hit := impact(PlantSpring.body_age(plant, view, now, flash_ms), spec)
	var side := float(view.get("bitten_from", 1.0))
	var impulse := Vector2(spec.pressure) * hit
	motion.w += impulse.x * side * 2.1
	motion.z += impulse.y * 1.73
	return motion


# Follow-through is separate from the pressure impulse. Vertical motion is
# local to each crown. Its x/y scales compress in opposite directions.
static func follow(plant: MintPlant, spec: Dictionary, view: Dictionary, now: float) -> Vector4:
	var phase := phase_at(plant, spec, now)
	var breath := sin(phase - 0.94) + 0.48 * sin(phase * 2.0 + 0.57)
	var lift := breath * float(spec.sway) * 0.98
	var hit := impact(now - float(view.get("body_struck", -INF)), spec)
	var age := now - plant.last_shot
	var shot := _spring(age) if spec.has("shot") else 0.0
	var squash := 0.017 * breath + 0.067 * hit
	var split := 0.0
	match plant.id:
		"sunflower":
			# Lead and trailing flower take turns lifting their cheeks.
			if spec.has("counter"): split = 0.047 * cos(phase - 0.6) + 0.017 * shot
			squash += 0.035 * shot
		"peashooter":
			var back := _spring(now - plant.last_rear) if plant.art.ends_with("_split") else 0.0
			if plant.art.ends_with("_split"):
				split = 0.023 * cos(phase) - 0.032 * (shot - back)
			squash -= 0.068 * (shot if absf(shot) >= absf(back) else back)
		"coffee_shroom":
			squash += 0.079 * shot
			lift -= 0.036 * _spring(age - 52.0)
		"corn_thrower":
			lift += 0.038 * _spring(age - 34.0)
			squash += 0.063 * shot
	squash = clampf(squash, -0.092, 0.108)
	return Vector4(lift + split, lift - split, 1.0 + squash * 0.68, 1.0 - squash)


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
	var release := lerpf(0.12, 1.0, smoothstep(0.0, 48.0, age)) * (1.0 - smoothstep(51.0, 147.0, age))
	var ring := 0.34 * sin(PI * smoothstep(96.0, 219.0, age)) - 0.10 * sin(PI * smoothstep(212.0, SPRING_MS, age))
	return release - ring

static func limb_profile(spec: Dictionary, age: float) -> Vector4:
	if not spec.has("limb_pivot") or age <= 0.0 or age >= 225.0: return Vector4.ZERO
	var release := smoothstep(0.0, 64.0, age) * (1.0 - smoothstep(65.0, 146.0, age))
	var settle := sin(clampf((age - 123.0) / 102.0, 0.0, 1.0) * PI)
	var angle := float(spec.limb_throw) * release - float(spec.limb_return) * settle
	var pin: Vector2 = spec.limb_pivot
	return Vector4(pin.x, pin.y, angle, float(spec.limb_span))

static func port(at: Vector2, motion: Vector4, split: bool, limb := Vector4.ZERO, roll := Vector4.ZERO, flex := Vector4.ZERO) -> Vector2:
	# The pulse rides the same painted nozzle deformation as the fighter sprite.
	var stem := 1.0 - smoothstep(0.53, 0.88, at.y)
	var forward := smoothstep(0.23, 0.71, at.x) if split else 1.0
	var local := Vector2.ZERO
	var aspect := Vector2(roll.z, 1.0) if roll.z > 0.0 else Vector2.ONE
	if limb.z != 0.0:
		var pin := Vector2(limb.x, limb.y)
		var weight := (1.0 - smoothstep(pin.x - limb.w, pin.x - limb.w * 0.04, at.x)) * (1.0 - smoothstep(pin.y + limb.w * 0.04, pin.y + limb.w * 0.70, at.y))
		var arm := (at - pin) * aspect
		local = (arm.rotated(limb.z * weight) - arm) / aspect
	if roll.z > 0.0:
		var head := (at + local - Vector2(0.5, roll.w)) * aspect
		local += Vector2(roll.x*head.x - (roll.y+flex.z)*head.y, roll.y*head.x + (roll.x+flex.w)*head.y) * stem / aspect
	return at + Vector2(lerpf(motion.y, motion.x, forward) + motion.w, motion.z + lerpf(flex.y, flex.x, forward)) * stem + local

static func tile(texture: Texture2D) -> Vector4:
	if texture is AtlasTexture:
		var picked := texture as AtlasTexture
		var dims := picked.atlas.get_size()
		return Vector4(picked.region.position.x / dims.x, picked.region.position.y / dims.y,
			picked.region.size.x / dims.x, picked.region.size.y / dims.y)
	return Vector4(0.0, 0.0, 1.0, 1.0)

static func paint(sprite: Sprite2D, view: Dictionary, motion: Vector4, split: bool, flash: float, leaf_grade := 0.0, painted_details := Vector3.ZERO, limb := Vector4.ZERO, pea_element := 0, roll := Vector4.ZERO, clock_ms := 0.0, flex := Vector4.ZERO) -> void:
	var material: ShaderMaterial = view.get("pea_body")
	if material == null:
		material = ShaderMaterial.new()
		material.shader = BODY
		view["pea_body"] = material
	if view.get("pea_tile_texture") != sprite.texture:
		material.set_shader_parameter("tile", tile(sprite.texture))
		view["pea_tile_texture"] = sprite.texture
	material.set_shader_parameter("bend", motion)
	material.set_shader_parameter("crown_pose", roll)
	material.set_shader_parameter("crown_flex", flex)
	if pea_element != 0: material.set_shader_parameter("clock_s", clock_ms * 0.001)
	if view.get("pea_forked") != split:
		material.set_shader_parameter("forked", split)
		view["pea_forked"] = split
	if view.get("pea_flash") != flash:
		material.set_shader_parameter("flash", flash)
		view["pea_flash"] = flash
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
