extends RefCounted
class_name MintBattleMaterials

const SHEET := preload("res://assets/combat/battle_craft.png")
# Trim close to the inked contour. The generated sheet has a light translucent wash outside it.
const REGIONS := {
	"seeds": Rect2(25, 145, 553, 114), "satchel": Rect2(623, 144, 552, 115),
	"readout": Rect2(1224, 116, 520, 159), "packet": Rect2(141, 433, 325, 396),
	"well": Rect2(707, 437, 360, 388), "wave": Rect2(1198, 591, 564, 80)
}
static var art_cache := {}
static var trim: ShaderMaterial

static func art(name: String) -> Texture2D:
	if not art_cache.has(name):
		var tile := AtlasTexture.new()
		tile.atlas = SHEET
		tile.region = REGIONS[name]
		tile.filter_clip = true
		art_cache[name] = tile
	return art_cache[name]

static func rail(parent: Node, name: String, box: Rect2, cap: int = 12) -> NinePatchRect:
	var panel := NinePatchRect.new()
	panel.texture = art(name)
	if trim == null:
		trim = ShaderMaterial.new()
		trim.shader = preload("res://ui/shaders/oiled_trim.gdshader")
	panel.material = trim
	panel.position = box.position
	panel.size = box.size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		panel.set_patch_margin(side, cap)
	parent.add_child(panel)
	parent.move_child(panel, 0)
	return panel

static func picture(parent: Node, texture: Texture2D, box: Rect2) -> TextureRect:
	var panel := TextureRect.new()
	panel.texture = texture
	if texture == art("packet"): panel.material = trim
	panel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	panel.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	panel.position = box.position
	panel.size = box.size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(panel)
	return panel

static func label(parent: Node, box: Rect2, font_size: int, tone: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var copy := Label.new()
	copy.position = box.position
	copy.size = box.size
	copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	copy.horizontal_alignment = align
	copy.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	copy.add_theme_font_size_override("font_size", font_size)
	copy.add_theme_color_override("font_color", tone)
	copy.add_theme_color_override("font_outline_color", Color("#251f15"))
	copy.add_theme_constant_override("outline_size", 3)
	parent.add_child(copy)
	return copy

static func bare(button: Button) -> void:
	var empty := StyleBoxEmpty.new()
	for entry in ["normal","hover","pressed","disabled","focus"]:
		button.add_theme_stylebox_override(entry, empty)
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

