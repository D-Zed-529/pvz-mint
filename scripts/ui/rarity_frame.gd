extends RefCounted
class_name MintRarityFrame
## One painted frame per rarity. Item/ability identity never enters this lookup.
const ART := {
	"white": preload("res://assets/ui/tier_white.svg"),
	"blue": preload("res://assets/ui/tier_blue.svg"),
	"purple": preload("res://assets/ui/tier_purple.svg"),
	"gold": preload("res://assets/ui/tier_gold.svg"),
}

static func texture(quality: String) -> Texture2D:
	return ART[quality]

static func tool_well(quality: String, area: Rect2) -> NinePatchRect:
	var face := NinePatchRect.new()
	face.texture = texture(quality)
	face.position = area.position
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Keep the leaf/metalwork at the ends proportional on the wide combat rail.
	face.scale = Vector2.ONE * (area.size.y / face.texture.get_height())
	face.size = area.size / face.scale
	face.patch_margin_left = 51
	face.patch_margin_right = 51
	face.patch_margin_top = 36
	face.patch_margin_bottom = 42
	return face
