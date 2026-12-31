extends RefCounted
## Common painted props. Positions are in the game's 1000 × 600 design space.
const SHEET := preload("res://assets/ui/homestead/props.png")
const YARD := preload("res://assets/ui/homestead/yard.png")
const FACE := preload("res://assets/ui/fonts/AlimamaDaoLiTi.ttf")
const INK := Color("#482512")
const PAPER := Color("#fff3cb")
const RECTS := [Rect2(4,31,489,252), Rect2(515,0,507,271), Rect2(1041,28,491,246),
	Rect2(71,293,344,371), Rect2(529,280,467,367), Rect2(1119,281,311,368),
	Rect2(47,665,372,357), Rect2(514,668,472,348), Rect2(1036,661,475,351)]
enum { HONEY, RED, DAISY, BOOK, STONE, MAIL, GEAR, TOOLS, BAG }

static func layer(parent: Node, box := Rect2(0, 0, 1000, 600)) -> Control:
	var result := Control.new()
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(result)
	result.position = box.position
	result.size = box.size
	return result

static func art(which: int) -> Texture2D:
	var atlas := AtlasTexture.new()
	atlas.atlas = SHEET
	atlas.region = RECTS[which]
	atlas.filter_clip = true
	return atlas

static func picture(parent: Node, image: Texture2D, box: Rect2) -> TextureRect:
	var result := TextureRect.new()
	result.texture = image
	result.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(result)
	result.position = box.position
	result.size = box.size
	result.pivot_offset = box.size * 0.5
	return result

static func prop(parent: Node, which: int, box: Rect2, shadow := true) -> TextureRect:
	var image := art(which)
	if shadow:
		var cast := picture(parent, image, Rect2(box.position + Vector2(1,4), box.size))
		cast.modulate = Color(0.09,0.05,0.03,0.4)
	return picture(parent, image, box)

static func caption(parent: Node, region: Rect2, copy: String, points: int, color := INK, outline := 0) -> Label:
	var result := Label.new()
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	result.text = copy
	result.add_theme_font_override("font", FACE)
	result.add_theme_color_override("font_color", color)
	result.add_theme_color_override("font_outline_color", Color("#302116"))
	result.add_theme_constant_override("outline_size", outline)
	result.add_theme_constant_override("shadow_offset_y", 1)
	result.add_theme_color_override("font_shadow_color", Color("#ffefb790") if color == INK else Color("#20151a80"))
	while points > 12 and FACE.get_string_size(copy, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > region.size.x - 4:
		points -= 1
	result.add_theme_font_size_override("font_size", points)
	result.clip_text = true
	result.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	parent.add_child(result)
	result.position = region.position
	result.size = region.size
	return result

static func hotspot(parent: Node, id: String, region: Rect2, tip: String, action: Callable) -> Button:
	var b := Button.new()
	b.name = id
	b.accessibility_name = tip
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	parent.add_child(b)
	b.position = region.position
	b.size = region.size
	b.pressed.connect(action)
	# Only move the artwork. Animating the hitbox causes flickering at its edges.
	var face := layer(b, Rect2(Vector2.ZERO, region.size))
	face.name = "Paint"
	face.pivot_offset = region.size * 0.5
	var motion := func() -> void:
		if not b.is_inside_tree(): return
		var old: Tween = face.get_meta("tween") if face.has_meta("tween") else null
		if old: old.kill()
		var hot := (b.is_hovered() or b.has_focus()) and not b.disabled
		var down := b.is_pressed()
		var tween := face.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		face.set_meta("tween", tween)
		tween.tween_property(face, "position:y", 2.0 if down else (-5.0 if hot else 0.0), 0.14)
		tween.tween_property(face, "rotation", -0.032 if hot else 0.0, 0.19)
		tween.tween_property(face, "scale", Vector2.ONE * (0.96 if down else (1.045 if hot else 1.0)), 0.15)
		tween.tween_property(face, "modulate", Color(1.15,1.12,1.06) if hot else Color.WHITE, 0.12)
	for event in [b.focus_entered, b.focus_exited, b.mouse_entered, b.mouse_exited, b.button_up, b.button_down]:
		event.connect(motion)
	return b

static func plaque(parent: Node, id: String, box: Rect2, title: String, action: Callable, wood := HONEY, points := 20) -> Button:
	var b := hotspot(parent, id, box, title, action)
	prop(b.get_node("Paint"), wood, Rect2(Vector2.ZERO, box.size))
	caption(b.get_node("Paint"), Rect2(box.size.x * 0.15, box.size.y * (0.07 if wood == RED else -0.025), box.size.x * 0.70, box.size.y), title, points)
	return b

static func backdrop(parent: Control, tint := Color.WHITE) -> TextureRect:
	var sky := picture(parent,YARD,Rect2(0,0,1000,600))
	var light := ShaderMaterial.new()
	light.shader = preload("res://ui/shaders/yard_light.gdshader")
	light.set_shader_parameter("tint",Vector3(tint.r,tint.g,tint.b))
	sky.material = light
	return sky

static func frame(canvas: Control, design: Control, sky: TextureRect) -> void:
	var zoom := minf(canvas.size.x / 1000.0, canvas.size.y / 600.0)
	design.scale = Vector2.ONE * zoom
	design.position = (canvas.size - design.size * zoom) * 0.5
	# Keep the central composition intact. Only the outer scenery expands on wide displays.
	var span := canvas.size / maxf(zoom, 0.01)
	if sky.material is ShaderMaterial:
		sky.size = Vector2(maxf(1067, span.x), maxf(600, span.y))
		sky.material.set_shader_parameter("span",sky.size / Vector2(1067,600))
	else:
		sky.size = span
	sky.position = (design.size - sky.size) * 0.5
