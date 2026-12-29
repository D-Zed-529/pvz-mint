extends RefCounted
## Small joinery details for menus and inventory pages, in 1000 x 600 design units.
## Separate from combat: controls retain their original input bounds and focus order.
const STOCK := preload("res://assets/ui/pause_woodwork.png")
const GRAIN := Rect2(255, 670, 1023, 293)
const FRAME_TINT := Color("#effbea")
const GOLD := Color("#ebbe78")
const NAME_INK := {
	"white": Color("#f7f5ef"), "blue": Color("#9ddaff"),
	"purple": Color("#dfb1ff"), "gold": Color("#ffda75")
}

static func board(host: Node, bounds: Rect2, ratio: float, name: String) -> NinePatchRect:
	var rim := NinePatchRect.new()
	rim.name = name
	rim.texture = STOCK
	rim.region_rect = GRAIN
	rim.position = bounds.position
	rim.scale = Vector2.ONE * ratio
	rim.size = bounds.size / ratio
	rim.self_modulate = FRAME_TINT
	rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		rim.set_patch_margin(side, 44)
	host.add_child(rim)
	return rim

static func _leaf(host: CanvasItem, stem: Vector2, end: Vector2, blade: float, light: Color, shade: Color) -> void:
	var axis := end - stem
	var face := axis.orthogonal().normalized() * blade
	var outline := PackedVector2Array()
	var vein := PackedVector2Array()
	for i in 13:
		var t := i / 12.0
		var middle := stem + axis * t + face * sin(t * PI) * 0.18
		vein.append(middle)
		outline.append(middle + face * sin(t * PI) * (1.32 - 0.60 * t))
	var sunlit := outline.duplicate()
	for i in range(11, 0, -1):
		var t := i / 12.0
		outline.append(vein[i] - face * sin(t * PI) * (1.20 - 0.48 * t))
		sunlit.append(vein[i])
	host.draw_colored_polygon(outline, shade)
	host.draw_colored_polygon(sunlit, light)
	outline.append(outline[0])
	host.draw_polyline(outline, Color("#271e14ce"), 1.25, true)
	host.draw_polyline(vein.slice(0,11), Color("#ffe3a1b5"), 0.9, true)

static func sprig(host: CanvasItem, foot: Vector2, scale: float = 1.0, flipped: bool = false) -> void:
	var axis := Vector2(-scale if flipped else scale, scale)
	var a := foot + Vector2(15,-7)*axis
	host.draw_line(foot, a, Color("#211f13"), 3.0*scale, true)
	host.draw_line(foot, a, GOLD, 1.2*scale, true)
	_leaf(host, foot + Vector2(5,-2)*axis, foot + Vector2(10,-19)*axis, 5.2*scale, Color("#d5d882"), Color("#759956"))
	_leaf(host, foot + Vector2(10,-4)*axis, foot + Vector2(30,-13)*axis, 5.8*scale, Color("#a4c272"), Color("#52784b"))
	_leaf(host, foot + Vector2(8,-3)*axis, foot + Vector2(24,5)*axis, 4.2*scale, Color("#b9d47f"), Color("#678d4c"))
	rivet(host, foot, 2.5*scale)

static func rivet(host: CanvasItem, at: Vector2, radius: float) -> void:
	host.draw_circle(at + Vector2(0,0.8), radius + 1.2, Color("#2d1f19ce"), true, -1, true)
	host.draw_circle(at, radius, Color("#ad6f3a"), true, -1, true)
	host.draw_circle(at - Vector2(0.3,0.6), radius * 0.71, GOLD, true, -1, true)
	host.draw_circle(at - Vector2(0.5,1), radius * 0.31, Color("#ffeabe"), true, -1, true)

static func rule(host: CanvasItem, a: Vector2, b: Vector2) -> void:
	host.draw_line(a + Vector2.DOWN, b + Vector2.DOWN, Color("#170d0d80"), 1.0, true)
	host.draw_line(a, b, Color("#d9ad6995"), 1.0, true)
	for at: Vector2 in [a, b]:
		rivet(host, at, 1.65)

static func signed(host: Control, left: Vector2, right: Vector2, ratio: float = 1.0) -> void:
	host.draw.connect(func() -> void:
		sprig(host, left, ratio)
		sprig(host, right, ratio, true))

# Never let a large total renegotiate a grid column or push its neighbour.
# Measure rendered glyphs, not digit count: wallet and final report use different fonts.
static func fit_number(label: Label, width: float, cap: int) -> void:
	var face := label.get_theme_font("font")
	var points := cap
	while points > 8 and face.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > width:
		points -= 1
	label.add_theme_font_size_override("font_size", points)
