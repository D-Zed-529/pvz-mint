extends ProgressBar
## Small enamel gauges. Keep the native Range, layout and crowd hit rectangles.
# Clear the next lane's tall hats without raising the entire actor.
const NORMAL_Z := 1
const HALF_WIDTH := 21.0
enum Kind { PLANT, ENEMY, ALLY, SHIELD, BOSS }
# Lower lip, body, reflection, pin light.
const PAINT := [
	["427013", "96d92a", "d5ff5b", "faffbd"],
	["922321", "ee4e32", "ff9560", "ffe8a1"],
	["592881", "b35ee9", "e59cff", "fff1ff"],
	["185883", "23abee", "76f4ff", "e0ffff"],
	["880d21", "e92539", "ff7458", "ffe4a4"],
]
static var enamel := {}
var kind := Kind.PLANT

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	show_percentage = false
	max_value = 1.0
	step = 0.0
	position = Vector2(-HALF_WIDTH, 2)
	size = Vector2(2*HALF_WIDTH, 8)
	z_index = NORMAL_Z
	for layer in ["background", "fill"]:
		add_theme_stylebox_override(layer, StyleBoxEmpty.new())

func set_kind(next: Kind) -> void:
	if kind != next:
		kind = next
		queue_redraw()

func _band(rect: Rect2, paint: String, radius: int) -> void:
	var key := paint + str(radius)
	if not enamel.has(key):
		var style := StyleBoxFlat.new()
		style.bg_color = Color(paint)
		style.set_corner_radius_all(radius)
		style.anti_aliasing_size = 0.55
		enamel[key] = style
	draw_style_box(enamel[key], rect)

func _draw() -> void:
	var slot := Rect2(Vector2.ZERO, size)
	if kind != Kind.BOSS:
		_band(slot, "291c17", 4)
		_band(slot.grow(-0.85), "875333" if kind != Kind.SHIELD else "405971", 3)
		_band(Rect2(1, 0.85, size.x-2, 3), "f0c377" if kind != Kind.SHIELD else "b7e2ec", 2)
		slot = slot.grow_individual(-3.6, -1.65, -3.6, -1.65)
	_band(slot, "201519", 2)
	_band(slot.grow_individual(0,-1.3,0,-0.4), "47312b" if kind != Kind.SHIELD else "162844", 2)
	var fill := slot
	fill.size.x *= ratio
	var palette: Array = PAINT[kind]
	if fill.size.x > 0:
		_band(fill, palette[0], 2)
		_band(fill.grow_individual(0,0,0,-1.15), palette[1], 2)
		_band(Rect2(fill.position + Vector2(0,0.35), Vector2(fill.size.x, 1.35)), palette[2], 1)
		if fill.size.x > 3:
			draw_line(fill.position+Vector2(1.2,1.1), fill.position+Vector2(minf(4,fill.size.x-1),1.1), Color(palette[3]), 0.85)
	if kind == Kind.BOSS: return # The illustrated skull frame supplies its own caps.
	for x in [2.45, size.x - 2.45]:
		var pin := Vector2(x, 4.0)
		draw_circle(pin, 1.55, Color("382324"), true, -1, true)
		draw_circle(pin + Vector2.UP*0.25, 1.0, Color("ffcf75") if kind != Kind.SHIELD else Color("ccf4ff"), true, -1, true)
	if kind == Kind.PLANT:
		# One curled leaf, kept outside the readable fill.
		draw_colored_polygon(PackedVector2Array([Vector2(4,6),Vector2(0,6),Vector2(-2,4),Vector2(-3,0),Vector2(1,0),Vector2(4,2)]),Color("342516"))
		draw_colored_polygon(PackedVector2Array([Vector2(3,5),Vector2(0,5),Vector2(-1,3),Vector2(-2,1),Vector2(1,1),Vector2(3,3)]),Color("82b829"))
		draw_line(Vector2(-1,1.5),Vector2(2,3.5),Color("e1f571"),1)
