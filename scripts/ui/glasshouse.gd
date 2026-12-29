extends RefCounted
## The Glasshouse family: actual vector fixtures behind live controls.
## All input, focus, layout and save state are still owned by the scene.
const MARKET := preload("res://assets/ui/glasshouse/dew-market.svg")
const REWARD := preload("res://assets/ui/glasshouse/dew-reward.svg")
const PRIMARY := preload("res://assets/ui/glasshouse/action-primary.svg")
const SECONDARY := preload("res://assets/ui/glasshouse/action-secondary.svg")
const PARCHMENT_INK := Color("#38261b")
const CREAM := Color("#fff0c9")
const MINT_LIGHT := Color("#d4ddbd")
const STRIP_BOX := Rect2(0, 0, 1000, 600)

static func dress(host: Control, market: bool) -> void:
	var plate := TextureRect.new()
	plate.name = "GlasshouseCabinet" if market else "GlasshousePress"
	plate.texture = MARKET if market else REWARD
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	plate.position = STRIP_BOX.position
	plate.size = STRIP_BOX.size
	host.add_child(plate)
	host.move_child(plate, 0)

static func lettering(label: Label, points := 17, tone := CREAM) -> void:
	MintGardenText.copy(label, points, tone)
	label.add_theme_color_override("font_shadow_color", Color("#172921"))
	label.add_theme_constant_override("shadow_offset_x", 0)
	label.add_theme_constant_override("shadow_offset_y", 1)

static func ambient(label: Label, points: int, tone: Color, rim: int) -> void:
	lettering(label, points, tone)
	label.add_theme_color_override("font_outline_color", Color("#172922"))
	label.add_theme_constant_override("outline_size", rim)
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

static func button(control: Button, primary: bool) -> void:
	var states := {
		"normal":Color.WHITE, "hover":Color(1.17,1.13,1.05), "pressed":Color("#cdb994"),
		"disabled":Color("#8a9584"), "focus":Color.WHITE
	}
	for state: String in states:
		if state == "focus": continue
		var style := StyleBoxTexture.new()
		style.texture = PRIMARY if primary else SECONDARY
		style.modulate_color = states[state]
		for side: Side in [SIDE_TOP,SIDE_BOTTOM,SIDE_LEFT,SIDE_RIGHT]:
			style.set_texture_margin(side,14.0)
			style.set_content_margin(side, 9.0 if side in [SIDE_LEFT,SIDE_RIGHT] else 3.0)
		control.add_theme_stylebox_override(state,style)
	var focus := StyleBoxFlat.new()
	focus.bg_color = Color.TRANSPARENT
	focus.border_color = Color("#e7d5a0")
	focus.set_border_width_all(1)
	focus.set_corner_radius_all(7)
	control.add_theme_stylebox_override("focus",focus)
	for key: String in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_disabled_color"]:
		control.add_theme_color_override(key, Color("#342921") if primary else CREAM)
	control.add_theme_constant_override("outline_size",0)
	control.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

static func slot(tint: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	var idle := Color("#263d36")
	var wood := Color("#8d6d43")
	box.bg_color = Color(idle.r*tint.r,idle.g*tint.g,idle.b*tint.b,0.95)
	box.border_color = Color(minf(wood.r*tint.r,1.0),minf(wood.g*tint.g,1.0),minf(wood.b*tint.b,1.0))
	box.set_corner_radius_all(5)
	box.set_border_width_all(1)
	box.shadow_color = Color("#192922")
	box.shadow_size = 2
	box.shadow_offset = Vector2(0,1.0)
	return box
