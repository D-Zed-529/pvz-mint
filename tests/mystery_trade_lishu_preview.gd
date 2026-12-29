extends SceneTree
## Actual title/yard reward path. Uses the same no-focus offscreen window
## arrangement as elite_campaign_capture.gd, leaving the user's desktop alone.

func _initialize() -> void:
	root.mode = Window.MODE_WINDOWED
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	root.position = Vector2i(-16000,-16000)
	call_deferred("_run")

func _run() -> void:
	var app := OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	if not app.get_file().begins_with("MintWalk-mystery-capture-") or FileAccess.file_exists(MintBackyards.new().yard_path(2)):
		printerr("Isolated APPDATA required")
		quit(1)
		return
	var folder := ProjectSettings.globalize_path("res://captures/art-review/mystery-trade-lishu-preview-" + OS.get_environment("MINT_LISHU_PREVIEW"))
	DirAccess.make_dir_recursive_absolute(folder)
	change_scene_to_file("res://scenes/title.tscn")
	await process_frame
	await process_frame
	current_scene.get_node("Stack/Play").pressed.emit()
	var game := current_scene
	game.get_node("Stage").get_child(0).get_node("Yard2").pressed.emit()
	game.get_node("Stage").get_child(0).get_node("NewCampaign").pressed.emit()
	game.get_node("Stage").get_child(0).get_node("Bottom/Fill").pressed.emit()
	game.get_node("Stage").get_child(0).get_node("Bottom/Start").pressed.emit()
	game.run.level = 29
	game.run.passives = {"coin_expert":"white","sun_collector":"blue","fast_pea_card":"purple"}
	game._new_battle(false)
	var picker := RandomNumberGenerator.new()
	for seed in range(10000):
		picker.seed = seed
		var before := picker.state
		if picker.randf() < 0.10:
			game.run.rng.state = before
			break
	game.battle.done = true
	game.battle.sun = 0
	game.battle_view.next_requested.emit(true)
	for i in range(100):
		if game.mode == "mystery": break
		await process_frame
	if game.mode != "mystery":
		printerr("Did not reach actual mystery reward")
		quit(1)
		return
	var view: Node = game.get_node("Stage").get_child(0)
	var candidate := _preview_face(view)
	if candidate == null or not _ledger_font_ok(view, candidate):
		quit(1)
		return
	for width in [800,1200]:
		root.size = Vector2i(width,int(width*0.6))
		root.position = Vector2i(-16000,-16000)
		await create_timer(0.35).timeout
		if not _page_geometry_ok(view, width, candidate):
			quit(1)
			return
		await _record(folder, width, "idle")
		# Select the middle AND bottom entries to verify the lower underline
		# stays safely inside the actual parchment.
		view.switches[1].pressed.emit()
		view.switches[2].pressed.emit()
		if not _page_geometry_ok(view, width, candidate):
			quit(1)
			return
		var button: Button = view.row_buttons[1][1]
		button.mouse_entered.emit()
		await create_timer(0.1).timeout
		await _record(folder, width, "selected-hover")
		button.mouse_exited.emit()
		await _record(folder, width, "selected")
		view.switches[1].pressed.emit()
		view.switches[2].pressed.emit()
	print("MYSTERY CAPTURES ",folder)
	quit(0)

func _preview_face(view: Node) -> Font:
	var face: Font
	if OS.get_environment("MINT_LISHU_PREVIEW") == "alimama":
		var candidate := FontFile.new()
		if candidate.load_dynamic_font(OS.get_environment("MINT_LISHU_FONT_FILE")) != OK:
			printerr("could not load original Alimama typeface")
			return null
		face = candidate
	else:
		var candidate := SystemFont.new()
		candidate.font_names = PackedStringArray(["LiSu"])
		candidate.font_weight = 400
		candidate.allow_system_fallback = false
		face = candidate
	print("Preview face name: ", face.get_font_name())
	for node_name in ["LeftPageTitle", "RightPageTitle"]:
		var heading := view.sheet.get_node(node_name) as Label
		heading.add_theme_font_override("font", face)
	for pair: Array in view.row_buttons:
		for button: Button in pair:
			var label := button.get_node_or_null("LedgerName") as Label
			if label != null:
				label.add_theme_font_override("font", face)
				var usable := label.size.x
				var points := label.get_theme_font_size("font_size")
				var measured := face.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
				while measured > usable and points > 20:
					points -= 1
					measured = face.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
				label.add_theme_font_size_override("font_size", points)
				var mark := button.get_node("InkUnderline") as Line2D
				var length := clampf(measured + 8.0, 48.0, usable)
				mark.position.x = (button.size.x - length) * 0.5
				mark.points = PackedVector2Array([Vector2(0,1),Vector2(length*0.26,0),Vector2(length*0.76,1),Vector2(length,0)])
	return face

func _ledger_font_ok(view: Node, face: Font) -> bool:
	var check: Array[String] = []
	for item: Dictionary in view.state.run.catalog.passives.values():
		check.append(item.name)
	for node_name in ["LeftPageTitle", "RightPageTitle"]:
		var heading := view.sheet.get_node(node_name) as Label
		if heading.get_theme_font("font") != face:
			printerr("heading missing calligraphic font: ", node_name)
			return false
		check.append(heading.text)
	var total := 0
	for value in check:
		for index in value.length():
			if not face.has_char(value.unicode_at(index)):
				printerr("embedded font missing ledger glyph: ", value[index], " in ", value)
				return false
			total += 1
	print("CLERICAL SCRIPT PREVIEW FONT: verified ", check.size(), " ability names and headings, ", total, " characters")
	return true

# The visible book image is a curved quadrilateral, not the 1000x600 screen.
# The coordinates below are its conservative inscribed page writing boxes,
# measured from the approved 768x512 collector illustration in the real view.
func _page_geometry_ok(view: Node, width: int, expected_face: Font) -> bool:
	var page_boxes := [Rect2(148,188,292,270), Rect2(560,188,292,270)]
	var book := view.sheet as Control
	var inverse := book.get_global_transform().affine_inverse()
	var status_label := view.status as Label
	var confirm_button := view.confirm as Button
	var expected_text := "已选 %d / %d 项" % [view.state.chosen.size(),view.state.rows.size()]
	if status_label.text != expected_text or not view.sheet.find_children("*", "Label", false, false).filter(func(node): return node.text == "以能力换能力").is_empty():
		printerr("unwanted explanatory text remains on the merchant screen")
		return false
	var button_rect := inverse * confirm_button.get_global_rect()
	var status_rect := inverse * status_label.get_global_rect()
	var button_face := confirm_button.get_theme_stylebox("normal")
	var button_font := confirm_button.get_theme_font("font")
	var button_font_size := confirm_button.get_theme_font_size("font_size")
	var center_space := button_rect.size.y - button_face.get_content_margin(SIDE_TOP) - button_face.get_content_margin(SIDE_BOTTOM)
	if button_rect.size.x < 210 or button_rect.size.y < 45 or button_rect.end.y > 600 or status_rect.end.y > button_rect.position.y or button_font.get_height(button_font_size) > center_space:
		printerr("confirmation caption not contained in the enlarged button: ",button_rect," status ",status_rect)
		return false
	var last_text_bottom := 0.0
	var marks := 0
	for index in view.row_buttons.size():
		for side in 2:
			var entry := view.row_buttons[index][side] as Button
			var label := entry.get_node("LedgerName") as Label
			var offer: Dictionary = view.state.rows[index].left if side == 0 else view.state.rows[index].right
			if offer.rarity == "white" and (not label.get_theme_color("font_color").is_equal_approx(Color("#fff8eb")) or label.get_theme_constant("outline_size") != 2):
				printerr("white rarity name is not legible warm white")
				return false
			if label.get_theme_font("font") != expected_face:
				printerr("ability label missing bundled ledger font")
				return false
			var rect: Rect2 = inverse * label.get_global_rect()
			if not page_boxes[side].encloses(rect) or not entry.find_children("*", "TextureRect", false, false).is_empty() or label.get_line_count() > 2:
				printerr("entry leaves safe parchment or mounts a badge: ", index, " ", side, " ", rect)
				return false
			var lines_height := float(label.get_line_count() * label.get_line_height())
			var text_bottom := rect.position.y + (rect.size.y + lines_height)*0.5
			last_text_bottom = maxf(last_text_bottom,text_bottom)
			if text_bottom > 435.0:
				printerr("actual centered text approaches lower paper edge: ", text_bottom)
				return false
			var underline := entry.get_node("InkUnderline") as Line2D
			if underline.visible:
				marks += 1
				for point: Vector2 in underline.points:
					var inside: Vector2 = inverse * (underline.get_global_transform() * point)
					if not page_boxes[side].has_point(inside):
						printerr("selected underline outside paper: ", inside)
						return false
		var arrow: TextureRect = view.connectors[index]
		if not arrow.modulate.is_equal_approx(Color.WHITE):
			printerr("available arrow ink differs by row or selection: ", index, " ", arrow.modulate)
			return false
		var connector_box: Rect2 = inverse * arrow.get_global_rect()
		if not Rect2(438,225,124,235).encloses(connector_box):
			printerr("connector outside central book region: ", connector_box)
			return false
	if marks != 2 * view.state.chosen.size():
		printerr("selection must only be marked by both name underlines; marks=", marks)
		return false
	print("UNIFIED GOLD ARROW INK: all three available connectors identical; selection=", view.state.chosen.size())
	print("PRINTED GEOMETRY ",width,": six text-only entries inside inset pages; last text bottom=",last_text_bottom,"; selected marks=",marks)
	return true
func _record(folder: String, width: int, stem: String) -> void:
	await RenderingServer.frame_post_draw
	var bitmap := root.get_texture().get_image()
	var status := bitmap.save_png(folder.path_join("%d-%s.png" % [width,stem]))
	print("capture ",width," ",stem,": ",bitmap.get_size()," status=",status)

