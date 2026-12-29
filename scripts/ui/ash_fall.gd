extends Node2D

const CHAR := preload("res://ui/shaders/charred.gdshader")
const END_MS := 1370.0
const COLORS := [Color("#201b22"), Color("#493d40"), Color("#776965"), Color("#342a2d")]
var charred := ShaderMaterial.new()
var height: float
var elapsed := 0.0
var offset: float
var spread_bias: float
var lag: float

func start(actor: Node2D, span: float) -> void:
	height = span
	offset = actor.global_position.x * 0.31 + actor.global_position.y
	spread_bias = sin(offset) * 0.085
	lag = 42.0 * cos(offset)
	charred.shader = CHAR
	charred.set_shader_parameter("foot", actor.global_position.y)
	charred.set_shader_parameter("span", span)
	for part: Sprite2D in actor.find_children("*", "Sprite2D", true, false):
		if not part.is_visible_in_tree(): continue
		part.use_parent_material = false
		part.material = charred
	actor.add_child(self)

func advance(age: float) -> void:
	if elapsed == age: return
	elapsed = age
	charred.set_shader_parameter("progress", smoothstep(395.0, 994.0, age - lag))
	queue_redraw()

func _draw() -> void:
	# Break the silhouette from the crown down. All motion follows the battle clock.
	var fade := 1.0 - smoothstep(1090.0, END_MS, elapsed)
	var clock := elapsed - lag
	var pile := smoothstep(729.0, 1030.0, clock)
	if pile > 0.0:
		var half := height * (0.31 + spread_bias) * sqrt(pile)
		var peak := height * 0.093 * pile
		draw_colored_polygon(PackedVector2Array([Vector2(-half, 0), Vector2(-0.55 * half, -peak * 0.5),
			Vector2(0.07 * half, -peak), Vector2(0.27 * half, -peak * 0.69), Vector2(half, 0),
			Vector2(0.12 * half, 1.8)]), Color(0.10, 0.08, 0.09, fade * 0.94))
	for i in 58:
		var level := float(i) / 58.0
		var side := sin(i * 2.39996 + offset) * (0.6 + 0.4 * sin(i * 13.64))
		var t := (clock - 485.0 - 295.0 * level - 45.0 * side) / 410.0
		if t <= 0.0: continue
		var spread := 0.19 + (0.14 + spread_bias) * minf(t, 1.0)
		var x := (side * spread + 0.045 * sin(minf(1.0, t) * 6.0 + i)) * height
		var floor_y := -2.0 - (1.0 - absf(side)) * height * 0.085 + 2.7 * cos(i * 5.5 + offset)
		var y := minf(floor_y, height * (level - 1.0 + t * t))
		var size := (1.3 + float(i % 4) * 0.48) * clampf(height / 100.0, 0.7, 1.5)
		var tone: Color = COLORS[i % COLORS.size()]
		if t < 0.24 and i % 5 == 0: tone = Color("#ffab46")
		tone.a = fade * smoothstep(0.0, 0.12, t)
		var edge := Vector2(size, 0).rotated((i + t * 4.0) if y < floor_y else side * 0.42)
		draw_line(Vector2(x, y) - edge, Vector2(x, y) + edge, tone, size * (1.18 if y < floor_y else 0.83), true)
