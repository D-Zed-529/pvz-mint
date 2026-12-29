extends RefCounted
class_name MintGardenText

const INK := Color("#392417")
const LIGHT_EDGE := Color("#f5d5a0")
const PAPER := Color("#f1e4c4")
const MUTED := Color("#c9ba96")
const WOOD_FRAME := preload("res://assets/ui/catalog_surface.svg")

static func carve(label: Label, points: int = 25) -> void:
	label.add_theme_font_size_override("font_size", points)
	label.add_theme_color_override("font_color", INK)
	label.add_theme_color_override("font_outline_color", LIGHT_EDGE)
	label.add_theme_color_override("font_shadow_color", Color("#efc58f"))
	label.add_theme_constant_override("outline_size", 1)
	label.add_theme_constant_override("shadow_offset_x", 0)
	label.add_theme_constant_override("shadow_offset_y", 1)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

static func copy(label: Label, points: int = 15, tone: Color = PAPER) -> void:
	label.add_theme_font_size_override("font_size", points)
	label.add_theme_color_override("font_color", tone)
	label.add_theme_constant_override("outline_size", 0)
	label.add_theme_constant_override("line_spacing", 3)

static func words(label: Label) -> void:
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

static func board(parent: Node, area: Rect2) -> NinePatchRect:
	var trim := NinePatchRect.new()
	trim.texture = WOOD_FRAME
	trim.position = area.position
	trim.size = area.size
	trim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		trim.set_patch_margin(side, 17)
	parent.add_child(trim)
	parent.move_child(trim, 0)
	return trim

static func scrolling(parent: Node, area: Rect2) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.position = area.position
	scroll.size = area.size
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE
	scroll.follow_focus = true
	parent.add_child(scroll)
	return scroll
