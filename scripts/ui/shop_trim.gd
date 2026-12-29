extends RefCounted
class_name MintShopTrim

const STOCK_SIZE := Vector2(121, 126)
const SHEET := preload("res://assets/ui/shop_counter_materials.png")
const REGIONS := {
	"paper": Rect2(36, 176, 600, 318), "sold": Rect2(664, 235, 633, 208),
	"lock": Rect2(15, 780, 636, 234), "index": Rect2(688, 766, 597, 268),
}
static var textures := {}

static func art(key: String) -> AtlasTexture:
	if not textures.has(key):
		var atlas := AtlasTexture.new()
		atlas.atlas = SHEET
		atlas.region = REGIONS[key]
		atlas.filter_clip = true
		textures[key] = atlas
	return textures[key]

# Scale only the plain paper between pins. Preserve the size of the
# brass tacks and bottom fold regardless of how much copy the note has.
static func note() -> NinePatchRect:
	var paper := NinePatchRect.new()
	paper.texture = art("paper")
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.scale = Vector2.ONE * 0.48
	paper.patch_margin_left = 132
	paper.patch_margin_right = 132
	paper.patch_margin_top = 61
	paper.patch_margin_bottom = 96
	return paper
