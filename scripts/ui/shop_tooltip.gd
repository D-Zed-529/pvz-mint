extends Control
class_name MintShopTooltip

const WIDTH := 296.0
const INSET := 27.0

var source: Control
var paper: NinePatchRect
var icon: TextureRect
var heading: Label
var details: Label
var description: Label

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 30
	paper = MintShopTrim.note()
	add_child(paper)
	icon = MintBattleMaterials.picture(self, null, Rect2(INSET, 36, 40, 40))
	heading = MintBattleMaterials.label(self, Rect2(76, 30, WIDTH - 103, 27), 19, MintGardenText.INK)
	MintGardenText.copy(heading, 19, MintGardenText.INK)
	details = MintBattleMaterials.label(self, Rect2(76, 55, WIDTH - 103, 22), 14, MintGardenText.INK)
	MintGardenText.copy(details, 14, MintGardenText.INK)
	description = MintBattleMaterials.label(self, Rect2(INSET, 84, WIDTH - INSET * 2, 0), 16, MintGardenText.INK)
	MintGardenText.copy(description, 16, MintGardenText.INK)
	MintGardenText.words(description)
	description.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	hide()

func present(anchor: Control, badge: Texture2D, title: String, meta: String, body: String, tint: Color) -> void:
	source = anchor
	icon.texture = badge
	heading.text = title
	details.text = meta
	details.add_theme_color_override("font_color", tint)
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.add_theme_constant_override("line_spacing", 0)
	# Keep the purchase reason together when rarity, lock and price wrap.
	var split := meta.rfind(" · ")
	if split > 0 and details.get_line_count() > 1:
		details.text = meta.left(split) + "\n" + meta.substr(split + 3)
	details.size.y = maxf(22.0, details.get_line_count() * details.get_line_height() + 2.0)
	description.position.y = details.get_rect().end.y + 7.0
	description.text = body
	var lines := description.get_line_count()
	var height := description.get_line_height() * lines + maxi(0, lines - 1) * 3 + 3
	description.size = Vector2(WIDTH - INSET * 2, height)
	size = Vector2(WIDTH, description.position.y + height + 46)
	paper.size = size / paper.scale
	var shop := get_parent() as Control
	var bounds: Rect2 = shop.get_global_transform().affine_inverse() * anchor.get_global_rect()
	var x := bounds.end.x + 12.0 if bounds.end.x + 12.0 + size.x < shop.size.x - 12.0 else bounds.position.x - size.x - 12.0
	var y := bounds.get_center().y - size.y * 0.5
	position = Vector2(clampf(x, 12.0, shop.size.x - size.x - 12.0), clampf(y, 12.0, shop.size.y - size.y - 12.0))
	show()

func dismiss(anchor: Control = null) -> void:
	if anchor != null and source != anchor: return
	source = null
	hide()
