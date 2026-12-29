extends RefCounted
## Two renderers share the same palette and atlas coordinates.
const STILL := preload("res://ui/shaders/plant_portrait_pigment.gdshader")
const GRADES := {"peashooter_threepeater": 0.78, "peashooter_threepeater_split": 0.83,
	"peashooter_threepeater_gatling_split": 0.74, "peashooter_threepeater_gatling": 0.60}
## Cap shade, muzzle edge contrast and layout index on the authored crop.
const DETAILS := {"peashooter_threepeater_gatling_split": Vector3(0.92, 0.88, 1.0),
	"peashooter_threepeater_gatling": Vector3(0.58, 0.92, 2.0),
	"peashooter_threepeater_split": Vector3(0.88, 0.0, 3.0)}
static var stills := {}
static var badges := {}

static func profile(key: String) -> float:
	return float(GRADES.get(key.trim_suffix("_spread"), 0.0))

static func badge_finish(texture: Texture2D, strength: float, side_glint: float) -> ShaderMaterial:
	if texture == null or (strength <= 0.0 and is_zero_approx(side_glint)): return null
	var key := Vector2(strength, side_glint)
	if not badges.has(texture): badges[texture] = {}
	var finishes: Dictionary = badges[texture]
	if not finishes.has(key):
		var finish := ShaderMaterial.new()
		finish.shader = STILL
		finish.set_shader_parameter("tile", MintPeaMotion.tile(texture))
		finish.set_shader_parameter("badge_leaf_lift", strength)
		finish.set_shader_parameter("badge_side_glint", side_glint)
		finishes[key] = finish
	return finishes[key]

static func details(key: String) -> Vector3:
	return DETAILS.get(key.trim_suffix("_spread"), Vector3.ZERO)

static func portrait(key: String, texture: Texture2D, pea_element := 0) -> ShaderMaterial:
	var grade := profile(key)
	if (grade <= 0.0 and pea_element == 0) or texture == null: return null
	if not stills.has(texture): stills[texture] = {}
	var colors: Dictionary = stills[texture]
	if not colors.has(pea_element):
		var finish := ShaderMaterial.new()
		finish.shader = STILL
		finish.set_shader_parameter("tile", MintPeaMotion.tile(texture))
		finish.set_shader_parameter("leaf_grade", grade)
		finish.set_shader_parameter("painted_details", details(key))
		finish.set_shader_parameter("pea_element", pea_element)
		colors[pea_element] = finish
	return colors[pea_element]
