extends RefCounted
## Shared artwork and immutable palettes. All timers remain on the battle clock.
const SURFACE := preload("res://ui/shaders/element_glint.gdshader")
const ELEMENTS := {
	"ice": {"pea":"ice","star":"star_ice","edge":Color("#87dbff"),"relay":"slow","bend":-1.0},
	"fire":{"pea":"fire","star":"star_fire","edge":Color("#ff9e37"),"relay":"flame","bend":1.0}
}
const TAGS := {
	"slow":{"family":"ice","frequency":0.009,"swing":0.105,"lift":0.55,"pulse":0.08},
	"frost":{"family":"ice","frequency":0.006,"swing":0.0,"lift":0.0,"pulse":0.06},
	"frost_spur":{"family":"ice","frequency":0.011,"swing":0.0,"lift":0.0,"pulse":0.12},
	"flame":{"family":"fire","frequency":0.019,"swing":0.085,"lift":1.1,"pulse":0.12}
}
static var materials := {}

static func impact(kind: String, element: String) -> String:
	if not ELEMENTS.has(element): return kind
	return ELEMENTS[element].star if kind == "star" else ELEMENTS[element].pea

static func surface(key: String) -> ShaderMaterial:
	var family: String = TAGS[key].family
	if not materials.has(family):
		var shared := ShaderMaterial.new()
		shared.shader = SURFACE
		var edge: Color = ELEMENTS[family].edge
		shared.set_shader_parameter("edge",Vector3(edge.r,edge.g,edge.b))
		materials[family] = shared
	return materials[family]

# The shader does not read TIME. Target-local motion, intensity and expiry never
# mutate a shared material or advance while paused.
static func animate(sprite: Sprite2D, key: String, clock: float, phase: float) -> void:
	var form: Dictionary = TAGS[key]
	var t := clock * float(form.frequency) + phase
	var wave := sin(t)
	sprite.rotation = float(form.swing) * cos(t)
	sprite.position.y -= float(form.lift) * wave
	if key == "flame":
		sprite.scale *= 1.0 + wave * 0.075
	var value := 1.0 + wave * float(form.pulse)
	sprite.self_modulate = Color(value,value,value)
	if key == "frost_spur": sprite.modulate.a = 0.81 + wave * 0.12
