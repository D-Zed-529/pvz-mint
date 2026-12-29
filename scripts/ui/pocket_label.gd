extends RefCounted
## Only the combat rail abbreviates. The inventory and both tips stay exact.
static func amount(quantity: int, rail := false) -> String:
	if rail: return "99+" if quantity >= 100 else str(quantity)
	return "×%d" % quantity

# Reserve the text band before placing the icon. Never move the input surface.
# Run on count or card size changes only, not every HUD frame.
static func fit(label: Label, emblem: TextureRect, extent: Vector2, quantity: int, rail := false) -> void:
	label.text = amount(quantity,rail)
	if rail:
		label.add_theme_font_size_override("font_size",11 if quantity >= 100 else 13)
		label.add_theme_constant_override("outline_size",2 if quantity >= 100 else 3)
	var font := label.get_theme_font("font")
	var points := label.get_theme_font_size("font_size")
	var width := ceilf(font.get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x)
	var height := float(label.get_line_height())
	if rail:
		label.size = Vector2(width,height)
		label.position = Vector2(extent.x-6.0-width,roundf((extent.y-height)*0.5))
		emblem.size = Vector2.ONE * minf(extent.y - 10.0, label.position.x - emblem.position.x - 2.0)
		emblem.pivot_offset = emblem.size*0.5
	else:
		var band := extent.x-8.0
		label.size = Vector2(maxf(band,width+2.0),height)
		label.scale = Vector2.ONE * (band/label.size.x)
		label.position = Vector2(4.0,extent.y-5.0-height*label.scale.y)
		emblem.position.y = 6.0
		emblem.size.y = label.position.y-emblem.position.y
