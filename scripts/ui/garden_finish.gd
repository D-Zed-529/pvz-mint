extends RefCounted
class_name MintGardenFinish

const RANK := {"white": "普通", "blue": "精良", "purple": "稀有", "gold": "传说"}
static var primary_styles: Dictionary = {}

static func primary(button: Button) -> void:
	if primary_styles.is_empty():
		for key: String in ["normal", "hover", "pressed", "disabled"]:
			var finish := StyleBoxTexture.new()
			finish.texture = preload("res://assets/ui/engraved_primary.svg")
			for side: Side in [SIDE_LEFT, SIDE_RIGHT]:
				finish.set_texture_margin(side, 21.0)
				finish.set_content_margin(side, 21.0)
			for side: Side in [SIDE_TOP, SIDE_BOTTOM]:
				finish.set_texture_margin(side, 13.0)
				finish.set_content_margin(side, 6.0)
			finish.modulate_color = {"normal": Color.WHITE, "hover": Color("#fff6cd"),
				"pressed": Color("#c6bc83"), "disabled": Color(0.65, 0.64, 0.56, 0.88)}[key]
			primary_styles[key] = finish
	for key: String in primary_styles:
		button.add_theme_stylebox_override(key, primary_styles[key])
	for key in ["font_color", "font_pressed_color", "font_hover_color", "font_focus_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(key, Color("#26331c"))
	button.add_theme_color_override("font_disabled_color", Color("#494936"))
	button.add_theme_color_override("font_outline_color", Color("#f6dd9d"))
	button.add_theme_constant_override("outline_size", 1)
	button.add_theme_font_size_override("font_size", 17)

static func focus_ring(button: Button) -> void:
	var ring := StyleBoxFlat.new()
	ring.draw_center = false
	ring.border_color = Color("#ffe598")
	ring.set_border_width_all(2)
	ring.set_corner_radius_all(11)
	ring.set_expand_margin_all(2)
	ring.shadow_color = Color("#28160fca")
	ring.shadow_size = 2
	button.add_theme_stylebox_override("focus", ring)

static func secondary(button: Button) -> void:
	button.add_theme_font_size_override("font_size", 15)

static func legible_disabled(button: Button) -> void:
	var inactive := button.get_theme_stylebox("disabled").duplicate() as StyleBoxTexture
	inactive.texture = preload("res://assets/ui/engraved_inactive.svg")
	inactive.modulate_color = Color.WHITE
	button.add_theme_stylebox_override("disabled", inactive)
	button.add_theme_color_override("font_disabled_color", Color("#383326"))
