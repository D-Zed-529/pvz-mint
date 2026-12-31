extends RefCounted
## Dedicated combat skin. The SVG is drawn at 2x; none of the display wells
## are cropped from another panel. The tote is the sole variable-width panel.
const SHEET := preload("res://assets/combat/field_kit.svg")
const REGIONS := {
	# The lower bevel belongs on the lawn plane; the card well stays on the HUD.
	"rack": Rect2(0, 0, 594, 75), "rack_lip": Rect2(0, 75, 594, 7),
	"sun": Rect2(598, 0, 84, 80),
	"coin": Rect2(900, 0, 150, 54),
	"time": Rect2(686, 0, 210, 80), "boss": Rect2(0, 87, 210, 80),
	"tote": Rect2(215, 87, 286, 54), "seed": Rect2(505, 87, 55, 57),
	"empty": Rect2(564, 87, 71, 34), "pause": Rect2(639, 87, 76, 48),
	"spade": Rect2(745, 87, 36, 36), "cooldown": Rect2(786, 87, 43, 20),
	"receipt": Rect2(833, 87, 62, 20), "key": Rect2(900, 87, 14, 17),
	"seed_lock": Rect2(625, 138, 364, 31), "stack": Rect2(997, 140, 36, 24),
}
static var textures := {}

static func art(id: String) -> AtlasTexture:
	if not textures.has(id):
		var part := AtlasTexture.new()
		part.atlas = SHEET
		var source: Rect2 = REGIONS[id]
		part.region = Rect2(source.position * 2.0, source.size * 2.0)
		part.filter_clip = true
		textures[id] = part
	return textures[id]

static func plate(parent: Control, id: String, at: Vector2) -> TextureRect:
	var box: Rect2 = REGIONS[id]
	var surface := MintBattleMaterials.picture(parent, art(id), Rect2(at, box.size))
	surface.name = "Field_" + id
	return surface

static func tote(parent: Control) -> NinePatchRect:
	var base := NinePatchRect.new()
	base.texture = art("tote")
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base.scale = Vector2(0.5, 0.5)
	base.size = base.texture.get_size()
	# The handle, nameplate and shovel socket are anchored at the right end.
	base.patch_margin_left = 38
	base.patch_margin_right = 252
	base.axis_stretch_horizontal = NinePatchRect.AXIS_STRETCH_MODE_TILE_FIT
	base.name = "Field_tote"
	parent.add_child(base)
	return base

## Fit the actual glyphs, including outline; reevaluate only when values change.
static func count_text(label: Label, value: String, points: int) -> void:
	if label.text == value: return
	var face := label.get_theme_font("font")
	var width := label.size.x * label.scale.x
	var outline := label.get_theme_constant("outline_size") * 2.0
	var size := points
	var ink := face.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + outline
	while size > 10 and ink > width:
		size -= 1
		ink = face.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + outline
	label.add_theme_font_size_override("font_size", size)
	label.text = value
	# The developer panel can push a balance beyond seven digits. Compress only
	# such extremes, keeping the exact value and the same physical text bounds.
	if width > 0.0:
		label.size.x = maxf(width, ink)
		label.scale.x = width / label.size.x
