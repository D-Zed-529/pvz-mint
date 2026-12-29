extends Control
class_name MintPausePage

const SHEET := preload("res://assets/ui/pause_woodwork.png")
const SIGN := Rect2(99, 90, 1338, 229)
const BUTTON := Rect2(90, 386, 1353, 224)
const BOARD := Rect2(255, 670, 1023, 293)
const FELT := preload("res://assets/ui/field_folio_tile.png")
const Journal := preload("res://scripts/ui/journal_trim.gd")
const INK := Color("#f4e8bd")
const BRASS := Color("#d4b679")
const QUIET := Color("#c5c39b")
const STOCK_WIDTH := 224.0
const STOCK_INSET := Vector2(25, 23)
const STOCK_ROW := 45
const STOCK_GAP := 3
const TINTS := {"white": Color("#5d4631"), "blue": Color("#20536c"), "purple": Color("#63416a"), "gold": Color("#754710")}

const PASSIVE_NAME_TONES := Journal.NAME_INK

var stage: Control
var actions: VBoxContainer
var ability_list: ScrollContainer
var item_list: ScrollContainer
var tip: MintShopTooltip
var slot_caption: Label

func _center_stage() -> void:
	if is_instance_valid(stage):
		var vp := size if size.x > 0.0 and size.y > 0.0 else get_viewport_rect().size
		stage.position = ((vp - stage.size) * 0.5).floor()

func build(run: MintRun, slot_number: int, in_shop: bool, callbacks: Array[Callable], can_developer := true) -> void:
	stage = Control.new()
	stage.name = "PauseStage"
	stage.size = Vector2(1000, 600)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stage)
	resized.connect(_center_stage)
	_center_stage()
	var compact := run.passives.size() <= 2 and run.active_items.size() <= 2
	var tray_height := 464.0 if compact else 480.0
	_frame(BOARD, Rect2(83, 66, 834, tray_height), Journal.FRAME_TINT)
	var spine := Control.new()
	spine.name = "FolioSpine"
	spine.position = Vector2(388, 106)
	spine.size = Vector2(12, tray_height - 68)
	spine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(spine)
	spine.draw.connect(func() -> void:
		Journal.rule(spine, Vector2(6, 0), Vector2(6, spine.size.y))
		Journal.sprig(spine, Vector2(144, 21), 1.05)
		Journal.rule(spine, Vector2(190, 13), Vector2(479, 13)))
	MintBattleMaterials.picture(stage, _cut(SIGN), Rect2(116, 98, 260, 49))
	var title := _copy(Rect2(131, 99, 230, 48), "补给铺暂停" if in_shop else "游戏暂停", 26, INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	MintGardenText.carve(title, 24)
	Journal.signed(title, Vector2(23, 29), Vector2(207, 29), 0.78)
	slot_caption = _copy(Rect2(123, 155, 246, 26), "档位 %d   ·   第 %d 关" % [slot_number, run.level], 16, BRASS)
	slot_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_copy(Rect2(415, 104, 416, 31), "本轮携带", 24, INK)
	var empty := run.passives.is_empty() and run.active_items.is_empty()
	_copy(Rect2(415, 137, 445, 25), "本轮获得的能力和道具会列在这里" if empty else "在能力和道具上停留可查看效果", 14, QUIET)

	actions = VBoxContainer.new()
	actions.position = Vector2(122, 184)
	actions.size.x = 248
	actions.add_theme_constant_override("separation", 6)
	stage.add_child(actions)
	var resume := _action(actions, "返回商店" if in_shop else "继续游戏", callbacks[0], Vector2(248, 42))
	_primary(resume)
	resume.grab_focus()
	var save := _action(actions, "保存并退出", callbacks[1], Vector2(248, 36))
	_treatment(save, false)
	save.add_theme_font_size_override("font_size", 15)
	if callbacks.size() > 5 and callbacks[5].is_valid():
		var almanac := _action(actions, "庭院图鉴", callbacks[5], Vector2(248, 34))
		almanac.name = "OpenAlmanac"
		_treatment(almanac, false)
	var tools := HBoxContainer.new()
	tools.add_theme_constant_override("separation", 8)
	actions.add_child(tools)
	var dev_btn := _action(tools, "开发者模式", callbacks[2], Vector2(115, 34))
	dev_btn.name = "DeveloperMode"
	_treatment(dev_btn, false)
	if not can_developer:
		dev_btn.disabled = true
		dev_btn.mouse_default_cursor_shape = Control.CURSOR_ARROW
		dev_btn.tooltip_text = "仅战斗、商店与智慧树界面可用"
	else:
		dev_btn.tooltip_text = "快捷键：Ctrl + K"
	_treatment(_action(tools, "显示模式 · F11", callbacks[3], Vector2(125, 34)), false)
	var leave := _action(actions, "不保存，返回标题", callbacks[4], Vector2(248, 33))
	_treatment(leave, true)
	_build_audio_controls(actions)
	tip = MintShopTooltip.new()
	stage.add_child(tip)
	tip.visibility_changed.connect(func() -> void:
		# Keep keyboard navigation in the same order. Restore the left column
		# on mouse exit, focus exit, or a scroll that dismisses the note.
		actions.modulate.a = 0.0 if tip.visible else 1.0
		if not tip.visible: slot_caption.show())
	ability_list = _stock("被动能力", run.passives, false, run, Vector2(409, 174))
	item_list = _stock("主动道具", run.active_items, true, run, Vector2(650, 174))
	_copy(Rect2(123, 470, 245, 24), "Esc 或 P 继续", 14, BRASS).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _stock(heading: String, owned: Dictionary, items: bool, run: MintRun, origin: Vector2) -> ScrollContainer:
	var header := Rect2(origin + Vector2(6, 0), Vector2(STOCK_WIDTH - 14, 34))
	var caption := _copy(header, heading, 18, INK)
	var x1 := caption.get_combined_minimum_size().x + 12
	var x2 := header.size.x
	if not owned.is_empty():
		var count := _copy(header, "%d 项" % owned.size(), 14, BRASS)
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		x2 -= count.get_combined_minimum_size().x + 12
	if x2 > x1:
		var a := Vector2(x1, header.size.y * 0.5)
		var b := Vector2(x2, a.y)
		caption.draw.connect(func() -> void:
			caption.draw_line(a, b, Color("#e9c88380"), 1.3, true))

	# Both columns keep the same wooden trim, including an empty one-row tray.
	var visible_rows := clampi(owned.size(), 1, 4)
	var height := visible_rows * (STOCK_ROW + STOCK_GAP) - STOCK_GAP + STOCK_INSET.y * 2
	var tray := Rect2(origin + Vector2(0, 39), Vector2(STOCK_WIDTH, height))
	var frame := _frame(BOARD, tray, Color(0.76, 0.79, 0.73), 0.38, 54)
	frame.name = "PauseItemFrame" if items else "PausePassiveFrame"
	if owned.is_empty():
		var empty_note := _copy(tray, "暂无道具" if items else "暂无被动能力", 16, QUIET)
		empty_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_note.name = "PauseItemsEmpty" if items else "PausePassivesEmpty"
		return null

	var scroll := MintGardenText.scrolling(stage, Rect2(tray.position + STOCK_INSET, tray.size - STOCK_INSET * 2))
	scroll.name = "PauseItems" if items else "PausePassives"
	scroll.clip_contents = true
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.get_v_scroll_bar().value_changed.connect(func(_value: float) -> void: tip.dismiss())

	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", STOCK_GAP)
	scroll.add_child(list)
	var keys: Array = owned.keys() if items else run.passive_ids_by_quality()
	for key: String in keys:
		var id := key.get_slice("|", 0) if items else key
		var quality: String = key.get_slice("|", 1) if items else owned[key]
		var definition: Dictionary = run.catalog.items[id] if items else run.catalog.passives[id]
		var kind := "item" if items else "passive"
		var badge := MintMaterials.emblem(kind, id)
		var row := Button.new()
		row.set_meta("stock_id", key)
		row.custom_minimum_size.y = STOCK_ROW
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.text = definition.name
		row.icon = badge
		row.expand_icon = true
		row.clip_text = true
		row.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.add_theme_constant_override("icon_max_width", 33)
		row.add_theme_constant_override("h_separation", 7)
		list.add_child(row)
		_stock_ink(row, PASSIVE_NAME_TONES[quality], list.get_child_count() < keys.size())
		if items:
			var quantity := MintBattleMaterials.label(row, Rect2(), 14, BRASS, HORIZONTAL_ALIGNMENT_RIGHT)
			quantity.text = "×%d" % owned[key]
			MintGardenText.copy(quantity, 14, BRASS)
			quantity.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
			var reserve := quantity.get_combined_minimum_size().x + 11
			quantity.offset_left = -reserve
			quantity.offset_right = -5
			quantity.offset_top = 0
			quantity.offset_bottom = 0
			for state: String in ["normal", "hover", "pressed", "focus"]:
				row.get_theme_stylebox(state).set_content_margin(SIDE_RIGHT, reserve + 2)
		# Preserve the name and quantity as independent, measured spans. Keep a
		# second-state tooltip for unusually large developer-created stacks.
		var width := STOCK_WIDTH - STOCK_INSET.x * 2 - (14 if owned.size() > 4 else 0)
		var body_width := width - 33 - 7 - row.get_theme_stylebox("normal").get_minimum_size().x - 2
		for points in [16, 15, 14, 13]:
			row.add_theme_font_size_override("font_size", points)
			if row.get_theme_font("font").get_string_size(row.text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x <= body_width: break
		var quality_text: String = run.catalog.rarity_names[quality]
		var body := run.catalog.description(definition, quality)
		var present := func() -> void:
			tip.present(row, badge, definition.name, quality_text, body, TINTS[quality])
			# The note temporarily replaces the actions, never half an action
			# or the pause title. A long note can also use the slot-caption line.
			var focused := get_viewport().gui_get_focus_owner()
			if focused != null and actions.is_ancestor_of(focused): focused.release_focus()
			var floor_y := 462.0 if run.passives.size() <= 2 and run.active_items.size() <= 2 else 468.0
			var top := 190.0 if tip.size.y <= floor_y - 190.0 else 156.0
			slot_caption.visible = top >= 190.0
			tip.scale = Vector2.ONE * minf(1.0, (floor_y - top) / tip.size.y)
			tip.scale = Vector2.ONE * minf(tip.scale.x, 274.0 / tip.size.x)
			tip.position = Vector2(247.0 - tip.size.x * tip.scale.x * 0.5, top).round()
		row.mouse_entered.connect(present)
		row.focus_entered.connect(present)
		row.mouse_exited.connect(tip.dismiss.bind(row))
		row.focus_exited.connect(tip.dismiss.bind(row))
	return scroll

static func _stock_ink(row: Button, ink: Color, ruled: bool) -> void:
	row.add_theme_font_size_override("font_size", 16)
	row.add_theme_color_override("font_outline_color", Color("#202215"))
	row.add_theme_constant_override("outline_size", 1)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		row.add_theme_color_override(state, ink)
	for state: String in ["normal", "hover", "pressed", "focus"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color.TRANSPARENT if state == "normal" else Color("#edcf7829")
		box.set_corner_radius_all(6)
		box.set_content_margin_all(5)
		if state == "focus":
			box.set_border_width_all(1)
			box.border_color = Color("#e3c277")
		row.add_theme_stylebox_override(state, box)
	if ruled:
		row.draw.connect(func() -> void:
			var y := row.size.y + 1
			row.draw_line(Vector2(6, y), Vector2(row.size.x - 6, y), Color("#e9bc6b5e"), 1.15, true))

func _action(parent: Node, copy: String, callback: Callable, minimum: Vector2) -> Button:
	var control := Button.new()
	control.text = copy
	control.custom_minimum_size = minimum
	control.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	control.pressed.connect(func() -> void:
		if copy != "继续游戏":
			MintAudio.play_sfx("ui_click")
		callback.call())
	parent.add_child(control)
	return control

func _build_audio_controls(parent: VBoxContainer) -> void:
	var panel := VBoxContainer.new()
	panel.name = "AudioControls"
	panel.add_theme_constant_override("separation", 5)
	parent.add_child(panel)
	var divider := Control.new()
	divider.custom_minimum_size = Vector2(248, 8)
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	divider.draw.connect(func() -> void:
		divider.draw_line(Vector2(6, 5), Vector2(242, 5), Color("#d4b67968"), 1.2, true))
	panel.add_child(divider)
	var knob := _brass_knob(false)
	var knob_hi := _brass_knob(true)
	_audio_row(panel, "MusicRow", "音乐", true, knob, knob_hi)
	_audio_row(panel, "SfxRow", "音效", false, knob, knob_hi)

func _audio_row(parent: VBoxContainer, row_name: String, label_text: String, is_music: bool, knob: Texture2D, knob_hi: Texture2D) -> void:
	var row := HBoxContainer.new()
	row.name = row_name
	row.custom_minimum_size = Vector2(248, 24)
	row.add_theme_constant_override("separation", 7)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	parent.add_child(row)

	var mute_btn := Button.new()
	mute_btn.name = "Mute"
	mute_btn.text = label_text
	mute_btn.custom_minimum_size = Vector2(46, 22)
	mute_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mute_btn.tooltip_text = "点击静音或恢复" + label_text
	mute_btn.add_theme_font_size_override("font_size", 13)
	mute_btn.add_theme_color_override("font_outline_color", Color("#1e1a12"))
	mute_btn.add_theme_constant_override("outline_size", 1)
	row.add_child(mute_btn)

	var slider := HSlider.new()
	slider.name = "Slider"
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = 1.0
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.custom_minimum_size = Vector2(142, 20)
	slider.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_style_audio_slider(slider, knob, knob_hi)
	row.add_child(slider)

	var pct := Label.new()
	pct.name = "Percent"
	pct.custom_minimum_size = Vector2(38, 22)
	pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pct.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	MintGardenText.copy(pct, 13, BRASS)
	row.add_child(pct)

	var refresh := func() -> void:
		var muted := MintAudio.is_music_muted() if is_music else MintAudio.is_sfx_muted()
		var vol := MintAudio.get_music_volume() if is_music else MintAudio.get_sfx_volume()
		slider.set_value_no_signal(roundf(vol * 100.0))
		slider.modulate = Color(0.68, 0.66, 0.58, 0.72) if muted else Color.WHITE
		pct.text = "静音" if muted else "%d%%" % roundi(vol * 100.0)
		pct.add_theme_color_override("font_color", QUIET if muted else BRASS)
		_style_mute_pill(mute_btn, muted)

	slider.value_changed.connect(func(v: float) -> void:
		if is_music: MintAudio.apply_music_volume(v / 100.0, false)
		else: MintAudio.apply_sfx_volume(v / 100.0, false)
		refresh.call())
	slider.drag_ended.connect(func(_changed: bool) -> void:
		if is_music: MintAudio.apply_music_volume(slider.value / 100.0, true)
		else:
			MintAudio.apply_sfx_volume(slider.value / 100.0, true)
			MintAudio.play_sfx("ui_click")
		refresh.call())
	mute_btn.pressed.connect(func() -> void:
		if is_music: MintAudio.flip_music_mute()
		else: MintAudio.flip_sfx_mute()
		MintAudio.play_sfx("ui_click")
		refresh.call())
	refresh.call()

static func _style_mute_pill(button: Button, muted: bool) -> void:
	var ink := QUIET if muted else INK
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, ink)
	for state: String in ["normal", "hover", "pressed", "focus"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color("#241f18cc") if muted else (Color("#463925e0") if state == "hover" else Color("#33291bd8"))
		box.border_color = Color("#7f7862aa") if muted else Color("#d4b679cc")
		box.set_border_width_all(1)
		box.set_corner_radius_all(5)
		box.set_content_margin_all(2)
		button.add_theme_stylebox_override(state, box)

static func _style_audio_slider(slider: HSlider, knob: Texture2D, knob_hi: Texture2D) -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = Color("#1e1810e6")
	track.border_color = Color("#8f7850a8")
	track.set_border_width_all(1)
	track.set_corner_radius_all(4)
	track.content_margin_top = 3
	track.content_margin_bottom = 3
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("#cfa049")
	fill.border_color = Color("#f0d38b")
	fill.set_border_width_all(1)
	fill.set_corner_radius_all(4)
	fill.content_margin_top = 3
	fill.content_margin_bottom = 3
	var fill_hi := fill.duplicate() as StyleBoxFlat
	fill_hi.bg_color = Color("#e3b55a")
	slider.add_theme_stylebox_override("slider", track)
	slider.add_theme_stylebox_override("grabber_area", fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill_hi)
	slider.add_theme_icon_override("grabber", knob)
	slider.add_theme_icon_override("grabber_highlight", knob_hi)
	slider.add_theme_icon_override("grabber_disabled", knob)

static func _brass_knob(highlight: bool) -> ImageTexture:
	var sz := 14
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var center := Vector2(sz - 1, sz - 1) * 0.5
	for y in sz:
		for x in sz:
			var d := Vector2(x, y).distance_to(center)
			if d > 6.4:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
			elif d > 5.2:
				var a := clampf((6.4 - d) / 1.2, 0.0, 1.0)
				img.set_pixel(x, y, Color(0.18, 0.13, 0.07, a))
			elif d > 4.0:
				img.set_pixel(x, y, Color("#f2d68a") if highlight else Color("#d9b162"))
			else:
				var glint := clampf(1.0 - Vector2(x, y).distance_to(center - Vector2(1.4, 1.6)) / 4.2, 0.0, 1.0)
				var base := Color("#f5d98a") if highlight else Color("#d8a64c")
				img.set_pixel(x, y, base.lerp(Color("#fff8dd"), glint * 0.65))
	return ImageTexture.create_from_image(img)

func _copy(rect: Rect2, copy: String, points: int, tone: Color) -> Label:
	var line := MintBattleMaterials.label(stage, rect, points, tone)
	line.text = copy
	MintGardenText.copy(line, points, tone)
	return line

func _frame(region: Rect2, bounds: Rect2, tone := Color.WHITE, ratio := 0.55, margin := 37) -> NinePatchRect:
	var frame := NinePatchRect.new()
	frame.texture = SHEET
	frame.region_rect = region
	frame.position = bounds.position
	frame.scale = Vector2.ONE * ratio
	frame.size = bounds.size / frame.scale
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.modulate = tone
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		frame.set_patch_margin(side, margin)
	stage.add_child(frame)
	return frame

static func _cut(region: Rect2, texture: Texture2D = SHEET) -> AtlasTexture:
	var part := AtlasTexture.new()
	part.atlas = texture
	part.region = region
	part.filter_clip = true
	return part

static func _primary(button: Button) -> void:
	var artwork := _cut(BUTTON)
	_states(button, artwork, [Color(1.05, 1.12, 1.0), Color(1.16, 1.23, 1.07), Color("#c3bc83"), Color("#7f856c")])
	button.add_theme_font_size_override("font_size", 19)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(state, INK)
	button.add_theme_color_override("font_disabled_color", Color("#c5bd96"))
	button.add_theme_color_override("font_outline_color", Color("#23321c"))
	button.add_theme_constant_override("outline_size", 2)

static func _treatment(button: Button, subdued: bool) -> void:
	var colors := [Color(1.04, 1.07, 1.0), Color(1.31, 1.30, 1.10), Color("#aaa785"), Color("#777961")]
	if subdued:
		colors[0] = Color(0.72, 0.73, 0.62)
	_states(button, _cut(Rect2(10, 61, 2130, 610), FELT), colors)
	button.add_theme_font_size_override("font_size", 14)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(state, Color("#e4cfac") if subdued else INK)
	button.add_theme_color_override("font_disabled_color", QUIET)
	button.add_theme_color_override("font_outline_color", Color("#25291f"))
	button.add_theme_constant_override("outline_size", 1)

static func _states(button: Button, texture: Texture2D, colors: Array) -> void:
	var states := ["normal", "hover", "pressed", "disabled"]
	for i in states.size():
		var box := StyleBoxTexture.new()
		box.texture = texture
		for side: Side in [SIDE_LEFT, SIDE_RIGHT]:
			box.set_content_margin(side, 10)
		for side: Side in [SIDE_TOP, SIDE_BOTTOM]:
			box.set_content_margin(side, 5 + (1 if i == 2 and side == SIDE_TOP else 0))
		box.modulate_color = colors[i]
		button.add_theme_stylebox_override(states[i], box)
