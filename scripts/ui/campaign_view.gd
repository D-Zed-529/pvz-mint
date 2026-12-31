extends Control
class_name MintCampaignView

const TITLE := "res://scenes/title.tscn"
const SEED_STAGE := preload("res://scenes/seed_table.tscn")
const BATTLE_STAGE := preload("res://scenes/battle.tscn")
const SHOP_STAGE := preload("res://scenes/shop.tscn")
const REWARD_STAGE := preload("res://scenes/reward.tscn")
const ELITE := preload("res://scripts/campaign/elite_levels.gd")
const ELITE_INTRO := preload("res://scripts/ui/elite_intro.gd")
const ELITE_COINS := preload("res://scripts/ui/elite_coins.gd")
const LAWN_ART := preload("res://assets/combat/lawn_close_view.tres")

var entry_mode := "new"
var storage := MintBackyards.new()
var run: MintRun
var battle: MintBattle
var shop: MintIntermission
var reward: MintReward
var slot := 1
var mode := ""
var settlement: Dictionary = {}
var dev_cooldown := false
var modal: Control
var focus_before_overlay: Control
var pause_menu_visible := false
var developer_menu_visible := false
var panel: VBoxContainer
var battle_view: MintBattleView
var shop_view: MintShopView
var growth_view: Control
var notice: Label
var settling := false
var elite_intro_active := false
var boss_intro_active := false
# A reward may resolve on the same frame as the next mandatory warning.
var pending_trinity_result: Variant = null
var dissolve_motion: Tween
var overlay_closed_frame := -1
var _elite_coin_combo := 0
var _last_elite_coin_ms := 0
@onready var dissolve: TextureRect = $Dissolve/Previous

func _ready() -> void:
	if entry_mode == "yards": _show_yards()
	else: _show_slots(entry_mode)

func _switch(node: Control, next: String) -> void:
	var previous: Image
	if ($Stage.get_child_count() > 0 and modal == null and overlay_closed_frame != Engine.get_frames_drawn()
		and DisplayServer.get_name() != "headless"):
		previous = get_viewport().get_texture().get_image()
	for child in $Stage.get_children():
		$Stage.remove_child(child)
		child.queue_free()
	mode = next
	$Stage.add_child(node)
	_sync_bgm(next)
	if dissolve_motion != null: dissolve_motion.kill()
	dissolve.hide()
	dissolve.texture = null
	if previous == null or previous.is_empty(): return
	# Preserve the full rendered page, including an outgoing battle's CanvasLayer.
	var material := dissolve.material as ShaderMaterial
	material.set_shader_parameter("reveal", 0.0)
	# Shield the new shop until the last part of the previous scene is gone.
	# The overlay stays above this layer, so pause and its controls still work.
	dissolve.mouse_filter = Control.MOUSE_FILTER_STOP if next == "shop" else Control.MOUSE_FILTER_IGNORE
	dissolve.texture = ImageTexture.create_from_image(previous)
	dissolve.show()
	dissolve_motion = dissolve.create_tween()
	dissolve_motion.tween_property(material, "shader_parameter/reveal", 1.0, 0.24).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	dissolve_motion.tween_callback(func() -> void:
		dissolve.hide()
		dissolve.texture = null)

func _sync_bgm(next: String) -> void:
	MintAudio.set_paused_duck(false)
	match next:
		"yards", "yard", "growth", "slots", "seeds":
			MintAudio.stop_ambient(0.40)
			MintAudio.set_bgm_intensity(1.0, 0.0, 0.25)
			MintAudio.play_bgm("title")
		"game":
			# BattleView._init_battle_audio() chooses exact calm/tense/boss + overcast rain phase.
			pass
		"reward", "elite_coins":
			MintAudio.stop_ambient(0.40)
			MintAudio.set_bgm_intensity(1.0, 0.0, 0.25)
			MintAudio.play_bgm("calm", 0.75)
		"shop":
			MintAudio.stop_ambient(0.40)
			MintAudio.set_bgm_intensity(1.0, 0.0, 0.25)
			MintAudio.play_bgm("shop", 0.65)
		"mystery":
			MintAudio.stop_ambient(0.40)
			MintAudio.set_bgm_intensity(1.0, 0.0, 0.25)
			MintAudio.play_sfx("mystery_enter")
			MintAudio.play_bgm("mystery", 0.75)
		"end":
			MintAudio.stop_ambient(0.45)
			MintAudio.set_bgm_intensity(1.0, 0.0, 0.25)
			var end_report := $Stage.get_child(0) as MintBattleReport if $Stage.get_child_count() > 0 else null
			if end_report != null and end_report.won:
				MintAudio.play_bgm("calm", 0.90)
			else:
				MintAudio.stop_bgm(0.45)

func _screen() -> Control:
	var node := Control.new()
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node

func _shade(destination: Control, opacity: float) -> ColorRect:
	var canvas := ColorRect.new()
	canvas.color = Color(0.075, 0.12, 0.08, opacity)
	destination.add_child(canvas)
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	return canvas

func _background(destination: Control) -> void:
	var backdrop := TextureRect.new()
	backdrop.texture = LAWN_ART
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	destination.add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade(destination, 0.42).mouse_filter = Control.MOUSE_FILTER_IGNORE

func _label(content: Node, text_value: String, size_value: int = 16) -> Label:
	var label := Label.new()
	label.text = text_value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size_value)
	label.add_theme_constant_override("outline_size", 2)
	label.add_theme_constant_override("line_spacing", 3)
	content.add_child(label)
	return label

func _button(content: Node, label: String, callback: Callable, minimum: Vector2 = Vector2(166, 43)) -> Button:
	var button := Button.new()
	button.text = label
	button.custom_minimum_size = minimum
	var is_back := label in ["取消", "返回标题", "返回主界面", "返回三个后院", "返回游戏", "返回智慧树"]
	button.pressed.connect(func() -> void:
		MintAudio.play_sfx("ui_back" if is_back else "ui_click")
		if callback.is_valid(): callback.call())
	content.add_child(button)
	return button

func _yard_backdrop(view: Control) -> Array:
	var mural := TextureRect.new()
	mural.texture = MintBackyardTitle.mural()
	mural.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mural.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	mural.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.add_child(mural)
	mural.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := _shade(view, 0.64)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return [mural, shade]

func _attach_widescreen_center(view: Control, skip: Array) -> void:
	var state := {"ox": 0.0}
	var sync := func() -> void:
		var vp := view.size.x if view.size.x > 0.0 else view.get_viewport_rect().size.x
		var ox := floorf(maxf(0.0, (vp - 1000.0) * 0.5))
		var dx: float = ox - float(state.ox)
		if is_zero_approx(dx): return
		state.ox = ox
		for child in view.get_children():
			if child in skip: continue
			if child is Control: (child as Control).position.x += dx
			elif child is Node2D: (child as Node2D).position.x += dx
	view.resized.connect(sync)
	sync.call()

func _yard_text(parent: Control, node_name: String, region: Rect2, text_value: String, points: int,
		tint: Color, aligned: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, carved := false) -> Label:
	var label := MintBattleMaterials.label(parent, region, points, tint, aligned)
	label.name = node_name
	if carved: MintGardenText.carve(label, points)
	else: MintGardenText.copy(label, points, tint)
	label.text = text_value
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return label

func _yard_wood(parent: Control, region: Rect2) -> TextureRect:
	var wood := MintBattleMaterials.picture(parent, preload("res://assets/ui/backyard_plaque.svg"), region)
	wood.stretch_mode = TextureRect.STRETCH_SCALE
	return wood

func _yard_button(parent: Control, node_name: String, region: Rect2, title: String, cb: Callable, primary: bool = false) -> Button:
	var button := _button(parent, title, cb, Vector2.ZERO)
	button.name = node_name
	button.position = region.position
	button.size = region.size
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if primary: MintGardenFinish.primary(button)
	else: MintGardenFinish.secondary(button)
	MintGardenFinish.focus_ring(button)
	return button

func _yard_heading(view: Control, heading: String, sub: String) -> void:
	_yard_text(view, "Eyebrow", Rect2(50, 35, 580, 27), "薄 荷 版    /    庭 院 日 志", 15, Color("#ecd3a4"))
	_yard_text(view, "Heading", Rect2(50, 68, 900, 68), heading, 45, Color("#fff0cb"), HORIZONTAL_ALIGNMENT_LEFT)
	_yard_text(view, "Subtitle", Rect2(53, 139, 894, 33), sub, 16, Color("#e7ddbe"))

func _show_yards() -> void:
	_close_overlay()
	var view := _screen()
	_switch(view, "yards")
	var bg := _yard_backdrop(view)
	_yard_heading(view, "选择你的后院", "三座独立的院子。每座院子有自己的成长点与战役进度。")
	var portraits: Array[Texture2D] = [preload("res://assets/plants/sunflower.png"),
		preload("res://assets/plants/peashooter.png"), preload("res://assets/plants/starfruit.png")]
	for number in range(1, MintBackyards.COUNT + 1):
		var data := storage.describe(number)
		var x := 49 + (number - 1) * 305
		var card := Button.new()
		card.name = "Yard%d" % number
		card.position = Vector2(x, 190)
		card.size = Vector2(292, 292)
		card.tooltip_text = data.name + "的后院"
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var no_fill := StyleBoxEmpty.new()
		for state in ["normal", "hover", "pressed", "disabled", "focus"]:
			card.add_theme_stylebox_override(state, no_fill)
		view.add_child(card)
		var wood := _yard_wood(card, Rect2(Vector2.ZERO, card.size))
		var warm := Color("#fff2c9")
		_yard_text(card, "Index", Rect2(42, 30, 208, 23), "后 院   /   %02d" % number, 13, Color("#efca8e"), HORIZONTAL_ALIGNMENT_CENTER)
		var yard_name := _yard_text(card, "Name", Rect2(29, 54, 234, 39), data.name + "的后院", 21, warm, HORIZONTAL_ALIGNMENT_CENTER, true)
		var face := yard_name.get_theme_font("font")
		for point in range(21, 13, -1):
			yard_name.add_theme_font_size_override("font_size", point)
			if face.get_string_size(yard_name.text, HORIZONTAL_ALIGNMENT_LEFT, -1, point).x <= 230: break
		var medallion := MintBattleMaterials.picture(card, portraits[number - 1], Rect2(93, 96, 106, 73))
		medallion.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var state := "新院子 · 待开垦"
		if data.unreadable: state = "存档无法读取"
		elif data.active: state = "第 %02d 关 · %s" % [data.level, "商店" if data.phase == "shop" else "战斗"]
		elif data.clears > 0: state = "已通关 · %d 次" % data.clears
		elif data.highest > 0: state = "暂无进行中的战役"
		_yard_text(card, "State", Rect2(29, 174, 234, 27), state, 18, warm, HORIZONTAL_ALIGNMENT_CENTER)
		_yard_text(card, "Points", Rect2(29, 205, 234, 25),
			"原文件未改动" if data.unreadable else "局外成长点   %d" % data.points, 15, Color("#e4cd9c"), HORIZONTAL_ALIGNMENT_CENTER)
		_yard_text(card, "Action", Rect2(32, 235, 228, 23), "进入后院  ›", 16, Color("#e2e49c"), HORIZONTAL_ALIGNMENT_CENTER)
		MintGardenFinish.focus_ring(card)
		var light_on := func() -> void: wood.modulate = Color(1.16, 1.09, 0.98)
		var light_off := func() -> void:
			if not card.has_focus() and not card.is_hovered(): wood.modulate = Color.WHITE
		card.mouse_entered.connect(light_on)
		card.focus_entered.connect(light_on)
		card.mouse_exited.connect(light_off)
		card.focus_exited.connect(light_off)
		card.pressed.connect(func() -> void:
			MintAudio.play_sfx("ui_select")
			_show_yard(number))
	_yard_button(view, "Back", Rect2(52, 516, 152, 43), "返回主界面", _go_title)
	_yard_button(view, "Import", Rect2(793, 516, 153, 43), "导入旧存档", _pick_import_slot)
	notice = _yard_text(view, "Notice", Rect2(218, 509, 567, 54), "", 15, Color("#ebddb5"), HORIZONTAL_ALIGNMENT_CENTER)
	preload("res://scripts/ui/yard_finish.gd").bind_yards(view)
	_attach_widescreen_center(view, bg)

func _show_yard(number: int) -> void:
	_close_overlay()
	slot = number
	var info := storage.describe(slot)
	var view := _screen()
	_switch(view, "yard")
	var bg := _yard_backdrop(view)
	_yard_heading(view, info.name + "的后院", "后院档位  %02d  ·  战役与后院成长独立保存" % slot)
	_yard_wood(view, Rect2(42, 182, 456, 307))
	_yard_wood(view, Rect2(505, 182, 455, 307))
	_yard_text(view, "GrowthHeading", Rect2(117, 218, 304, 37), "后院成长", 25, Color("#fff1cb"), HORIZONTAL_ALIGNMENT_LEFT, true)
	_yard_text(view, "RunHeading", Rect2(580, 218, 304, 37), "本轮战役", 25, Color("#fff1cb"), HORIZONTAL_ALIGNMENT_LEFT, true)
	_yard_button(view, "Back", Rect2(52, 516, 152, 43), "返回三个后院", _show_yards)
	_yard_button(view, "Almanac", Rect2(793, 516, 153, 43), "庭院图鉴", _open_yard_almanac)
	notice = _yard_text(view, "Notice", Rect2(227, 508, 550, 56), "", 15, Color("#f9dfb5"))
	if info.unreadable:
		_yard_text(view, "Unreadable", Rect2(101, 274, 346, 54), "无法读取此后院。原文件保留，未覆盖。", 16, Color("#fbd8b0"))
		preload("res://scripts/ui/yard_finish.gd").bind_yard(view)
		_attach_widescreen_center(view, bg)
		return
	_yard_text(view, "Points", Rect2(117, 261, 320, 60), "%d  肥料" % info.points, 34, Color("#f3eba1"))
	_yard_button(view, "OpenGrowth", Rect2(115, 322, 215, 44), "查看智慧树  ›", _show_growth, true)
	_yard_text(view, "GrowthNote", Rect2(344, 326, 105, 31), "后院天赋", 14, Color("#e5d3aa"))
	var best := "尚未进入战役" if info.highest == 0 else "最远第 %d 关   ·   通关 %d 次" % [info.highest, info.clears]
	_yard_text(view, "History", Rect2(117, 368, 320, 32), best, 17, Color("#eaddb8"))
	_yard_button(view, "Rename", Rect2(115, 399, 196, 44), "给后院改名", _rename_yard)
	if info.active:
		_yard_text(view, "Progress", Rect2(580, 261, 319, 46), "第 %02d 关  ·  %s" % [info.level, "商店" if info.phase == "shop" else "战斗"], 25, Color("#fff0c6"))
		_yard_text(view, "SaveState", Rect2(580, 307, 319, 29), "兼容旧战役档，原文件保留" if info.legacy else "战役进度已保存", 15, Color("#e6d4a9"))
		_yard_button(view, "ResumeCampaign", Rect2(578, 348, 224, 45), "继续上次战役", _resume_yard, true)
		_yard_button(view, "AbandonCampaign", Rect2(578, 399, 224, 44), "放弃这一轮…", _ask_abandon)
	else:
		_yard_text(view, "Progress", Rect2(580, 265, 320, 42), "暂无进行中的战役", 20, Color("#fff0c8"))
		_yard_text(view, "SaveState", Rect2(580, 313, 320, 31), "开新战役不会重置成长或通关记录", 15, Color("#e6d4a9"))
		_yard_button(view, "NewCampaign", Rect2(578, 366, 226, 49), "开始新战役", _open_seed, true)
	preload("res://scripts/ui/yard_finish.gd").bind_yard(view)
	_attach_widescreen_center(view, bg)

func _show_growth() -> void:
	_close_overlay()
	var info := storage.describe(slot)
	if info.unreadable: return
	var view: Control = preload("res://scripts/ui/nursery.gd").new()
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.set("points", int(info.points))
	view.set("profile_flags", MintBackyards.wisdom_flags(storage.load_yard(slot)))
	view.set("persist_leaf", func(leaf: int) -> Error: return storage.nourish_leaf(slot, leaf))
	view.connect("back_requested", _show_yard.bind(slot))
	growth_view = view
	_switch(view, "growth")

func _resume_yard() -> void:
	var saved := storage.read(slot)
	if saved.is_empty():
		notice.text = "没有可继续的战役，原文件未修改。"
		return
	_restore(saved)

func _ask_abandon() -> void:
	_confirm("放弃当前战役？", "将移除这轮战役的续玩进度。\n后院名字、成长点和通关记录不变。", "确认放弃", _abandon_yard)

func _abandon_yard() -> void:
	var status := storage.abandon(slot)
	_close_overlay()
	if status != OK:
		notice.text = "没有放弃战役：保存失败。"
		return
	_show_yard(slot)
	notice.text = "已放弃本轮战役。后院成长和通关记录保留。"

func _rename_yard() -> void:
	var initial := storage.describe(slot)
	_open_overlay("给后院改名", 310)
	var field := LineEdit.new()
	field.name = "YardNameInput"
	field.text = initial.name
	field.max_length = 12
	field.placeholder_text = "最多 12 个字"
	field.custom_minimum_size = Vector2(320, 45)
	field.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.add_child(field)
	var hint := _label(panel, "会自动加上「的后院」。")
	var save_name := func() -> void:
		var code := storage.rename_yard(slot, field.text)
		if code == OK: _show_yard(slot)
		elif code == ERR_ALREADY_EXISTS: hint.text = "这个名字已被另一座后院使用。"
		elif code == ERR_INVALID_PARAMETER: hint.text = "请输入 1～12 个字，只写名字。"
		else: hint.text = "保存失败，原名字未修改。"
	field.text_submitted.connect(func(_value: String) -> void: save_name.call())
	var save_button := _button(panel, "保存名字", save_name, Vector2(160, 43))
	save_button.name = "SaveYardName"
	save_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	MintGardenFinish.primary(save_button)
	var cancel := _button(panel, "取消", _close_overlay, Vector2(160, 43))
	cancel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	field.grab_focus()
	field.select_all()

func _seed_back() -> void:
	if entry_mode == "yards": _show_yard(slot)
	else: _show_slots(entry_mode)

func _report_retry() -> void:
	if entry_mode == "yards": _show_yard(slot)
	else: _open_seed()



func _show_slots(choice: String) -> void:
	var view := _screen()
	_switch(view, "slots")
	_background(view)
	var starting := choice == "new"
	MintMaterials.decorate(view, "sign", Rect2(323, 56, 354, 72))
	var heading := MintBattleMaterials.label(view, Rect2(330, 69, 340, 44), 28, MintGardenText.INK,
		HORIZONTAL_ALIGNMENT_CENTER)
	heading.text = "开始新战役" if starting else "继续战役"
	MintGardenText.carve(heading, 28)
	var subtitle := MintBattleMaterials.label(view, Rect2(220, 131, 560, 34), 16, MintGardenText.PAPER,
		HORIZONTAL_ALIGNMENT_CENTER)
	subtitle.text = "选一个档位，开启新的庭院日志" if starting else "选一份庭院日志，接着上次的进度玩"
	var slots: Array[Dictionary] = []
	for number in range(1, MintSaveSlots.COUNT + 1):
		slots.append(storage.summary(number))
	var no_continue := not starting and not slots.any(func(info: Dictionary) -> bool: return info.status == "ready")
	if no_continue:
		subtitle.text = "没有可继续的存档，可以开始新战役。"
	for number in range(1, MintSaveSlots.COUNT + 1):
		var info := slots[number - 1]
		var card := MintSaveCard.new()
		card.position = Vector2(143 + (number - 1) * 246, 178)
		card.size = Vector2(222, 263)
		view.add_child(card)
		card.build(number, info, starting)
		card.pressed.connect(func() -> void:
			MintAudio.play_sfx("ui_select")
			_pick_slot(number, choice, info.status))
	var tools := HBoxContainer.new()
	tools.position = Vector2(265, 477)
	tools.size = Vector2(470, 44)
	tools.alignment = BoxContainer.ALIGNMENT_CENTER
	tools.add_theme_constant_override("separation", 17)
	view.add_child(tools)
	if no_continue:
		var start_new := _button(tools, "开始新战役", _show_new_slots)
		start_new.name = "StartNewCampaign"
		MintGardenFinish.primary(start_new)
	_button(tools, "返回标题", _go_title)
	_button(tools, "导入旧版存档", _pick_import_slot)
	notice = MintBattleMaterials.label(view, Rect2(166, 531, 668, 29), 15, MintGardenText.PAPER,
		HORIZONTAL_ALIGNMENT_CENTER)

func _show_new_slots() -> void:
	entry_mode = "new"
	_show_slots("new")

func _pick_slot(number: int, choice: String, status: String) -> void:
	slot = number
	if choice == "continue":
		_restore(storage.read(slot))
	elif status != "empty":
		_confirm("为档位 %d 开始新战役？" % slot,
			"选择「保存并退出」时，\n新战役才会写入这个档位。", "开始新战役", _open_seed)
	else:
		_open_seed()

func _pick_import_slot() -> void:
	_open_overlay("导入旧版存档", 374)
	MintGardenText.copy(_label(panel, "选择要写入的档位，然后打开旧版 JSON 存档。"), 16)
	for index in range(1, MintSaveSlots.COUNT + 1):
		var status := storage.summary(index)
		var slot := _button(panel, "档位 %d    ·    %s" % [index, "将覆盖原存档" if status.status != "empty" else "空档位"],
			_open_import_dialog.bind(index), Vector2(338, 46))
		slot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		MintGardenFinish.focus_ring(slot)
	var cancel := _button(panel, "取消", _close_overlay)
	cancel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	MintGardenFinish.focus_ring(cancel)
	cancel.grab_focus()

func _open_import_dialog(destination: int) -> void:
	var file := FileDialog.new()
	file.title = "选择旧版存档  ·  导入档位 %d" % destination
	file.display_mode = FileDialog.DISPLAY_LIST
	file.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	file.access = FileDialog.ACCESS_FILESYSTEM
	file.filters = PackedStringArray(["*.json ; 存档"])
	file.file_selected.connect(func(source: String) -> void:
		file.queue_free()
		_import(source, destination))
	file.canceled.connect(file.queue_free)
	add_child(file)
	_style_import_dialog(file)
	file.popup_centered_ratio(0.88)

func _style_import_dialog(file: FileDialog) -> void:
	# Keep the directory toolbar compact; the campaign's wide buttons are for text actions.
	var skin := theme.duplicate() as Theme
	var native := ThemeDB.get_default_theme()
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		skin.set_stylebox(state, "Button", native.get_stylebox(state, "Button"))
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color"]:
		skin.set_color(key, "Button", MintGardenText.PAPER if key != "font_disabled_color" else MintGardenText.MUTED)
	skin.set_constant("outline_size", "Button", 0)
	var frame := StyleBoxTexture.new()
	frame.texture = MintGardenText.WOOD_FRAME
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		frame.set_texture_margin(side, 17)
		frame.set_content_margin(side, 21)
	skin.set_stylebox("panel", "FileDialog", frame)
	for kind in ["ItemList", "Tree"]:
		skin.set_stylebox("panel", kind, theme.get_stylebox("normal", "LineEdit"))
		skin.set_color("font_color", kind, MintGardenText.PAPER)
	var selected := StyleBoxFlat.new()
	selected.bg_color = Color("#475e34")
	selected.border_color = Color("#efd08b")
	selected.border_width_left = 4
	selected.expand_margin_left = 5
	selected.set_corner_radius_all(4)
	skin.set_stylebox("selected", "ItemList", selected)
	skin.set_stylebox("selected_focus", "ItemList", selected)
	skin.set_color("font_selected_color", "ItemList", Color("#fff3ce"))
	skin.set_color("folder_icon_color", "FileDialog", Color("#ebbf77"))
	skin.set_constant("v_separation", "ItemList", 9)
	skin.set_constant("icon_margin", "ItemList", 8)
	skin.default_font_size = 15
	file.theme = skin
	var words := {"Path:": "路径", "Favorites:": "收藏", "Recent:": "最近访问", "Directories & Files:": "文件夹与存档", "File:": "文件名"}
	for label in file.get_vbox().find_children("*", "Label", true, false):
		if words.has(label.text): label.text = words[label.text]
	var cancel := file.get_cancel_button()
	cancel.text = "取消"
	cancel.theme = theme
	var accept := file.get_ok_button()
	accept.text = "打开"
	MintGardenFinish.primary(accept)
	for action in [cancel, accept]:
		for state in ["normal", "hover", "pressed", "disabled"]:
			var wood: StyleBoxTexture = action.get_theme_stylebox(state).duplicate()
			wood.set_content_margin(SIDE_LEFT, 46)
			wood.set_content_margin(SIDE_RIGHT, 46)
			wood.set_content_margin(SIDE_TOP, 10)
			wood.set_content_margin(SIDE_BOTTOM, 10)
			action.add_theme_stylebox_override(state, wood)
		MintGardenFinish.focus_ring(action)

func _import(path: String, destination: int) -> void:
	_close_overlay()
	var data := MintSaveSlots.read_path(path)
	var result := MintLegacyImport.convert(Library.catalog, data)
	if result.is_empty():
		notice.text = "无法读取这份 Pygame 存档。原文件未更改。"
		return
	if entry_mode == "yards" and storage.summary(destination).status == "ready":
		_confirm("替换本轮战役？", "导入只会替换此后院的战役进度。\n成长和通关记录保留。", "确认导入",
			_commit_import.bind(destination, result))
		return
	_commit_import(destination, result)

func _commit_import(destination: int, result: Dictionary) -> void:
	_close_overlay()
	var status := storage.write(destination, result)
	if status != OK:
		notice.text = "导入未完成，写入档位失败。原文件未修改。"
		return
	if entry_mode == "yards": _show_yard(destination)
	else: _show_slots("continue")
	notice.text = "已导入旧存档，原文件仍留在原处。"

func _open_seed() -> void:
	_close_overlay()
	var view: MintSeedTable = SEED_STAGE.instantiate()
	view.default_choices = storage.default_loadout(slot, Library.catalog)
	view.save_default_action = func(ids: Array) -> Error:
		return storage.save_default_loadout(slot, ids, Library.catalog)
	view.back_requested.connect(_seed_back)
	view.accepted.connect(_start_campaign)
	_switch(view, "seeds")

func _start_campaign(ids: Array) -> void:
	run = MintRun.new(Library.catalog)
	run.trinity_granted.connect(_show_trinity_result, CONNECT_DEFERRED)
	if entry_mode == "yards": run.apply_wisdom(MintBackyards.wisdom_flags(storage.load_yard(slot)))
	if not run.has_valid_loadout(ids): return
	run.plant_loadout = ids.duplicate()
	run.initial_loadout = ids.duplicate()
	dev_cooldown = false
	_new_battle()

func _new_battle(auto_save: bool = true) -> void:
	settlement.clear()
	battle = MintBattle.new(run, run.elite_for_level())
	battle.no_cooldown = dev_cooldown
	_open_battle()
	if entry_mode == "yards" and auto_save:
		if storage.write(slot, MintCheckpoint.pack(battle)) != OK:
			battle_view._notice("自动保存失败。请在暂停菜单中重试。", 4000.0)

func _open_battle() -> void:
	battle_view = BATTLE_STAGE.instantiate()
	battle_view.state = battle
	battle_view.pause_requested.connect(_pause)
	battle_view.developer_requested.connect(_developer)
	battle_view.next_requested.connect(_battle_ended)
	_switch(battle_view, "game")
	var seen_elite := run.level in run.elite_levels_seen or (run.level == 5 and run.elite_intro_seen) \
		or (battle.elite_id == ELITE.FATE and run.fate_intro_seen)
	if not battle.elite_id.is_empty() and not seen_elite and not battle.done and settlement.is_empty() and is_zero_approx(battle.now):
		_show_elite_intro()
	elif (run.level not in run.boss_intros_seen and not battle.done and settlement.is_empty()
			and is_zero_approx(battle.now) and not battle.waves.boss_kind.is_empty()):
		# Older saves already part way through a boss encounter do not get interrupted.
		_show_boss_intro()

func _show_boss_intro() -> void:
	MintAudio.play_sfx("boss_arrive")
	_begin_overlay(0.68)
	var backdrop := modal.get_child(0) as ColorRect
	backdrop.color = Color(0.115, 0.042, 0.063, 0.68)
	boss_intro_active = true
	var intro := ELITE_INTRO.new()
	intro.name = "BossIntro"
	intro.boss_id = battle.waves.boss_kind
	intro.stage_number = run.level
	intro.accepted.connect(_accept_boss_intro)
	modal.add_child(intro)

func _accept_boss_intro() -> void:
	if not boss_intro_active: return
	MintAudio.play_sfx("ui_click")
	boss_intro_active = false
	if run.level not in run.boss_intros_seen: run.boss_intros_seen.append(run.level)
	_close_overlay()
	_save_intro_state()
	_show_waiting_trinity()

func _show_elite_intro() -> void:
	MintAudio.play_sfx("huge_wave")
	_begin_overlay(0.62)
	elite_intro_active = true
	var intro := ELITE_INTRO.new()
	intro.name = "EliteIntro"
	intro.elite_id = battle.elite_id
	intro.sunflower_rate = battle.sunflower_rate()
	intro.stage_number = run.level
	intro.accepted.connect(_accept_elite_intro)
	modal.add_child(intro)

func _accept_elite_intro() -> void:
	if not elite_intro_active: return
	MintAudio.play_sfx("ui_click")
	elite_intro_active = false
	if run.level not in run.elite_levels_seen: run.elite_levels_seen.append(run.level)
	if run.level == 5: run.elite_intro_seen = true
	if battle.elite_id == ELITE.FATE: run.fate_intro_seen = true
	_close_overlay()
	_save_intro_state()
	_show_waiting_trinity()

func _save_intro_state() -> void:
	if entry_mode == "yards" and storage.write(slot, MintCheckpoint.pack(battle)) != OK:
		battle_view._notice("自动保存失败。可稍后从暂停菜单重试。", 4000.0)

func _battle_ended(won: bool) -> void:
	if mode != "game": return
	if not won:
		_end(false)
	else:
		_begin_settlement()

func _begin_settlement() -> void:
	if settlement.is_empty():
		var rate: int = battle.t.SUN_TO_COIN_RATE
		var pending := floori(battle.sun / float(rate)) * rate
		var bonuses := run.calculate_level_settlement(battle.sun)
		settlement = {"pending": pending, "batch": maxi(rate, floori(pending * 0.10 / rate) * rate),
			"credited": 0, "in_flight": 0, "finance": bonuses.finance_coins, "collector": bonuses.collector_coins}
	_settle()

func _settle() -> void:
	if settling: return
	settling = true
	var rate: int = battle.t.SUN_TO_COIN_RATE
	var settle_step := 0
	while settlement.pending > 0 or settlement.in_flight > 0:
		if settlement.in_flight <= 0:
			settlement.in_flight = mini(settlement.pending, settlement.batch)
			settlement.pending -= settlement.in_flight
			battle.sun -= settlement.in_flight
		# A capped grant is credited at arrival; consuming surplus sun still animates.
		await battle_view.hud.settle_sun_token()
		var credit_left := maxi(0, run.sun_coin_reward_cap() - int(settlement.credited))
		var credit := mini(floori(settlement.in_flight / float(rate)), credit_left)
		run.coins += credit
		if credit > 0:
			MintAudio.play_sfx("coin_collect", -1.5, 1.0 + mini(settle_step, 10) * 0.045)
			settle_step += 1
		settlement.credited += credit
		settlement.in_flight = 0
		while modal != null:
			await get_tree().process_frame
	var finance := int(settlement.get("finance", 0))
	var collector := int(settlement.get("collector", 0))
	if finance != 0 or collector != 0:
		# Clear each receipt before yielding so a save during the animation cannot pay twice.
		settlement.finance = 0
		settlement.collector = 0
		run.coins += finance + collector
		MintAudio.play_sfx("item_coin_roll")
		await get_tree().create_timer(0.32).timeout
		while modal != null:
			await get_tree().process_frame
	settlement.clear()
	settling = false
	var boss_level := run.boss_for_level() != ""
	if boss_level and run.level not in run.boss_victories:
		run.boss_victories.append(run.level)
	if run.level == int(battle.t.CAMPAIGN_LEVELS):
		_end(true)
	elif boss_level:
		settlement = {"boss_reward_pending": true}
		_persist_elite()
		_open_reward(true)
	elif not battle.elite_id.is_empty():
		@warning_ignore("integer_division")
		var piles: int = ELITE.coins(run.level) / ELITE.COIN_PILE_VALUE
		settlement = {"elite_reward_pending": true, "elite_coins_left": piles}
		_persist_elite()
		_resume_elite_reward()
	elif run.level % 2 == 1:
		_open_odd_reward()
	else:
		_open_shop()

func _resume_elite_reward() -> void:
	if int(settlement.get("elite_coins_left", 0)) > 0:
		var view := ELITE_COINS.new()
		view.name = "EliteCoins"
		view.campaign = run
		view.pile_count = int(settlement.elite_coins_left)
		view.credit = _credit_elite_coin
		view.advanced.connect(_resume_elite_reward)
		_switch(view, "elite_coins")
		return
	_open_reward(false, true)

func _credit_elite_coin() -> bool:
	if mode != "elite_coins" or int(settlement.get("elite_coins_left", 0)) <= 0: return false
	settlement.elite_coins_left -= 1
	run.coins += ELITE.COIN_PILE_VALUE
	var now_ms := Time.get_ticks_msec()
	_elite_coin_combo = mini(_elite_coin_combo + 1, 9) if now_ms - _last_elite_coin_ms <= 1250 else 0
	_last_elite_coin_ms = now_ms
	MintAudio.play_sfx("coin_collect", 0.0, 1.0 + _elite_coin_combo * 0.045)
	return _persist_elite()

func _persist_elite() -> bool:
	if entry_mode != "yards": return true
	return storage.write(slot, MintCheckpoint.pack(battle, null, settlement)) == OK

func _open_odd_reward() -> void:
	# Persist the roll even when it misses. Reloading either reward screen
	# cannot reroll the chance or the candidates.
	if not settlement.get("odd_reward_pending", false):
		settlement = {"odd_reward_pending": true}
		if MintMysteryTrade.rolls(run, battle.elite_id):
			var trade := MintMysteryTrade.new(run)
			if not trade.rows.is_empty():
				_open_mystery(trade)
				return
	elif settlement.get("mystery_trade") is Dictionary:
		var restored_trade := MintMysteryTrade.new(run, settlement.mystery_trade)
		if not restored_trade.rows.is_empty() and not restored_trade.committed:
			_open_mystery(restored_trade)
			return
	_open_reward(false)

func _open_mystery(trade: MintMysteryTrade) -> void:
	settlement.mystery_trade = trade.to_dict()
	_persist_elite()
	var view := MintMysteryTradeView.new()
	view.state = trade
	view.selection_changed.connect(func() -> void:
		settlement.mystery_trade = trade.to_dict()
		_persist_elite())
	view.advanced.connect(_next)
	_switch(view, "mystery")

func _persist_odd_reward() -> void:
	settlement.ordinary_reward = reward.to_dict()
	_persist_elite()

func _persist_boss_reward() -> void:
	settlement.boss_reward = reward.to_dict()
	_persist_elite()

func _persist_elite_reward() -> void:
	settlement.elite_offers = reward.to_dict()
	_persist_elite()

func _open_reward(gold: bool, elite: bool = false) -> void:
	var remembered: Variant = settlement.get("elite_offers") if elite else (
		settlement.get("boss_reward") if gold else settlement.get("ordinary_reward"))
	reward = MintReward.new(run, gold, elite, remembered)
	if elite and reward.offers.is_empty():
		_next()
		return
	var view: MintRewardView = REWARD_STAGE.instantiate()
	view.state = reward
	if elite:
		_persist_elite_reward()
		view.selection_changed.connect(_persist_elite_reward)
	elif gold and settlement.get("boss_reward_pending", false):
		_persist_boss_reward()
		view.selection_changed.connect(_persist_boss_reward)
	elif not gold and not elite and settlement.get("odd_reward_pending", false):
		_persist_odd_reward()
		view.selection_changed.connect(_persist_odd_reward)
	view.advanced.connect(_open_shop if gold else _next)
	_switch(view, "reward")

func _open_shop() -> void:
	_show_shop(MintIntermission.new(run))
	if entry_mode == "yards" and storage.write(slot, MintCheckpoint.pack(battle, shop)) != OK:
		shop_view._feedback("自动保存失败。请在暂停菜单中重试。")

func _show_shop(store: MintIntermission) -> void:
	shop = store
	shop_view = SHOP_STAGE.instantiate()
	shop_view.state = shop
	shop_view.next_requested.connect(_next)
	shop_view.pause_requested.connect(_pause)
	_switch(shop_view, "shop")

func _next() -> void:
	run.level += 1
	_new_battle()

func _end(won: bool) -> void:
	var report := MintBattleReport.new()
	report.yard_flow = entry_mode == "yards"
	report.endless_mode = battle != null and battle.endless
	report.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	report.battle = battle
	report.won = won
	var existing_ach := storage.achievements(slot) if report.yard_flow else {}
	report.unlocked_achievements = MintAchievements.evaluate(run, battle, won, existing_ach)
	if report.yard_flow:
		if report.endless_mode:
			report.defeated_bosses = []
			var persist_endless := func() -> void:
				var secs := floori(battle.now / 1000.0)
				report.record_error = storage.settle_endless(slot, report.unlocked_achievements, secs, battle.endless_bosses_defeated) != OK
				report.refresh_harvest()
			persist_endless.call()
			report.persist_requested.connect(persist_endless)
		else:
			var token := run.harvest_token()
			report.defeated_bosses = storage.harvest(slot, token)
			for milestone in run.boss_victories:
				if milestone not in report.defeated_bosses: report.defeated_bosses.append(milestone)
			report.defeated_bosses.sort()
			var persist := func() -> void:
				report.record_error = storage.settle_run(slot, token, run.level, won, report.defeated_bosses, report.unlocked_achievements) != OK
				report.refresh_harvest()
			persist.call()
			report.persist_requested.connect(persist)
	report.retry_requested.connect(_report_retry)
	report.title_requested.connect(_go_title)
	report.endless_requested.connect(_start_endless)
	report.force_leave_requested.connect(func() -> void:
		_confirm("放弃入账并返回标题？", "本轮肥料暂未能写入磁盘，放弃后将直接返回标题。", "放弃并返回", _go_title))
	_switch(report, "end")

func _start_endless() -> void:
	if run == null or mode != "end": return
	var report := $Stage.get_child(0) as MintBattleReport
	if report.record_error or not report.won or report.endless_mode: return
	settlement.clear()
	settling = false
	battle = MintBattle.new(run, "", false, true)
	battle.no_cooldown = dev_cooldown
	_open_battle()
	if run.has_passive("sunflower_seed_barrage"):
		battle_view._notice("阴天叠加瓜子机关枪，向日葵产速为正常的 %d%%" % roundi(100 * battle.sunflower_rate()), 4000.0)

func _restore(data: Dictionary) -> void:
	if data.is_empty(): return
	var restored := MintCheckpoint.restore(Library.catalog, data)
	run = restored.run
	run.trinity_granted.connect(_show_trinity_result, CONNECT_DEFERRED)
	if entry_mode == "yards": run.apply_wisdom(MintBackyards.wisdom_flags(storage.load_yard(slot)))
	if restored.has("shop"):
		battle = null
		dev_cooldown = false
		settling = false
		settlement = restored.get("settlement", {})
		run.reprice_shop_offers(restored.shop.offers)
		_show_shop(restored.shop)
	else:
		battle = restored.battle
		dev_cooldown = battle.no_cooldown
		settlement = restored.settlement
		if settlement.get("odd_reward_pending", false) and run.level % 2 == 1 and battle.elite_id.is_empty() and run.boss_for_level().is_empty():
			_open_odd_reward()
		elif settlement.get("elite_reward_pending", false) and not battle.elite_id.is_empty():
			_resume_elite_reward()
		elif (settlement.get("boss_reward_pending", false) or settlement.get("harvest_pending", false)) \
				and entry_mode == "yards" and run.boss_for_level() != "":
			if run.level not in run.boss_victories: run.boss_victories.append(run.level)
			if run.level == int(battle.t.CAMPAIGN_LEVELS):
				settlement.clear()
				_end(true)
			else:
				settlement.boss_reward_pending = true
				_open_reward(true)
		else:
			_open_battle()
			if not settlement.is_empty():
				_settle()
			elif battle.done and run.level == int(battle.t.CAMPAIGN_LEVELS) and battle.waves.finished \
					and not battle.zombies.any(func(z: MintZombie) -> bool: return not z.hypnotized):
				# Older v5 saves could interrupt the final sunrise before any payout.
				_begin_settlement()

func _pause() -> void:
	if (elite_intro_active or boss_intro_active) or modal != null or mode not in ["game", "shop", "reward", "mystery", "elite_coins"] or (mode == "game" and battle.intruder != null): return
	# The sunrise is transient; once the settlement exists it can be resumed.
	if mode == "game" and battle.done and settlement.is_empty(): return
	MintAudio.set_paused_duck(true)
	MintAudio.play_sfx("book_open")
	_begin_overlay(0.74)
	pause_menu_visible = true
	$Stage.process_mode = Node.PROCESS_MODE_DISABLED
	var page := MintPausePage.new()
	page.name = "PausePage"
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	modal.add_child(page)
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var leave := func() -> void:
		if battle != null and battle.endless:
			_confirm("结束无尽守夜并结算？", "将立即结束本次无尽模式并结算本局成就。", "结束并结算", func() -> void:
				_close_overlay()
				battle.done = true
				_end(false))
		else:
			_confirm("返回标题？", "本次游玩的进度不会写入档位。", "返回标题", _go_title)
	var save_cb: Callable = _save_and_exit
	if battle != null and battle.endless:
		save_cb = func() -> void:
			_confirm("结束无尽守夜并结算？", "无尽模式不保存中途档位，结束将直接结算本次战绩与成就。", "结束并结算", func() -> void:
				_close_overlay()
				battle.done = true
				_end(false))
	page.build(run, slot, mode == "shop", [_close_overlay, save_cb, _developer, _toggle_fullscreen, leave, _open_almanac], mode in ["game", "shop"])
	if battle != null and battle.endless:
		var save_btn := page.actions.get_child(1) as Button
		if save_btn != null: save_btn.text = "结束无尽并结算"
	panel = page.actions

func _open_yard_almanac() -> void:
	if modal != null: return
	_begin_overlay(0.74)
	var overlay := MintAlmanacOverlay.new()
	var earned := storage.achievements(slot)
	var flags := MintBackyards.wisdom_flags(storage.load_yard(slot))
	overlay.build(null, earned, flags)
	overlay.closed.connect(_close_overlay)
	modal.add_child(overlay)

func _open_almanac() -> void:
	if modal == null: return
	var existing := modal.get_node_or_null("AlmanacOverlay")
	if is_instance_valid(existing): return
	var page: MintPausePage = modal.get_node_or_null("PausePage")
	if page != null: page.tip.dismiss()
	var overlay := MintAlmanacOverlay.new()
	var earned := storage.achievements(slot) if entry_mode == "yards" else {}
	var flags := MintBackyards.wisdom_flags(storage.load_yard(slot)) if entry_mode == "yards" else {}
	overlay.build(run, earned, flags)
	overlay.closed.connect(func() -> void:
		if is_instance_valid(overlay): overlay.queue_free())
	modal.add_child(overlay)

func _save_and_exit() -> void:
	var data := MintCheckpoint.pack(battle, shop if mode == "shop" else null, settlement)
	var status := storage.write(slot, data)
	if status == OK:
		_go_title()
	else:
		var error := _label(panel, "保存失败，游戏仍处于暂停状态。", 14)
		MintGardenText.copy(error, 14, Color("#ffd3a8"))
		MintGardenText.words(error)

func _go_title() -> void:
	MintAudio.set_paused_duck(false)
	get_tree().change_scene_to_file(TITLE)

func _show_waiting_trinity() -> void:
	if pending_trinity_result == null: return
	var abilities: Array[Dictionary] = pending_trinity_result
	pending_trinity_result = null
	_show_trinity_result(abilities)

func _show_trinity_result(abilities: Array[Dictionary]) -> void:
	if run == null or mode in ["yards", "yard", "slots", "end"]: return
	if boss_intro_active or elite_intro_active:
		pending_trinity_result = abilities
		return
	MintAudio.play_sfx("trinity_grant")
	_begin_overlay(0.70)
	var receipt := preload("res://scripts/ui/trinity_receipt.gd").new()
	modal.add_child(receipt)
	receipt.build(run.catalog, abilities, _close_overlay)

func _begin_overlay(opacity: float) -> void:
	_close_overlay()
	if mode == "game" and is_instance_valid(battle_view): battle_view.suspended = true
	if mode == "shop" and is_instance_valid(shop_view): shop_view.suspended = true
	if mode == "growth" and is_instance_valid(growth_view): growth_view.set("suspended", true)
	# A mouse shield does not stop Tab or an already focused button.
	focus_before_overlay = get_viewport().gui_get_focus_owner()
	$Stage.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	modal = _screen()
	modal.theme = theme
	$Overlay.add_child(modal)
	_shade(modal, opacity)

func _open_overlay(heading: String, height: float) -> void:
	_begin_overlay(0.66)
	var ox := floorf(maxf(0.0, (size.x - 1000.0) * 0.5))
	var top := (600.0 - height) * 0.5
	var board := NinePatchRect.new()
	board.name = "GardenDialogFrame"
	board.texture = preload("res://assets/ui/garden_dialog_frame.svg")
	board.position = Vector2(239 + ox, top + 22)
	board.size = Vector2(522, height - 22)
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		board.set_patch_margin(side, 34)
	modal.add_child(board)
	MintMaterials.decorate(modal, "sign", Rect2(341 + ox, top, 318, 63))
	var title := _label(modal, heading)
	title.name = "GardenDialogTitle"
	title.position = Vector2(361 + ox, top + 8)
	title.size = Vector2(278, 47)
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	MintGardenText.carve(title, 23)
	panel = VBoxContainer.new()
	panel.name = "GardenDialogContents"
	panel.position = Vector2(282 + ox, top + 76)
	panel.size.x = 436
	panel.add_theme_constant_override("separation", 11)
	modal.add_child(panel)

func _close_overlay() -> void:
	var was_paused := pause_menu_visible
	pause_menu_visible = false
	developer_menu_visible = false
	if was_paused:
		$Stage.process_mode = Node.PROCESS_MODE_INHERIT
		MintAudio.set_paused_duck(false)
		MintAudio.play_sfx("ui_back")
	if modal != null:
		$Overlay.remove_child(modal)
		modal.queue_free()
		modal = null
		overlay_closed_frame = Engine.get_frames_drawn()
		$Stage.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
		if is_instance_valid(focus_before_overlay) and focus_before_overlay.is_visible_in_tree():
			focus_before_overlay.grab_focus()
		focus_before_overlay = null
	if mode == "game" and is_instance_valid(battle_view): battle_view.suspended = false
	if mode == "shop" and is_instance_valid(shop_view): shop_view.suspended = false
	if mode == "growth" and is_instance_valid(growth_view): growth_view.set("suspended", false)

func _confirm(heading: String, body: String, action: String, yes: Callable) -> void:
	_begin_overlay(0.72)
	var ox := floorf(maxf(0.0, (size.x - 1000.0) * 0.5))
	var sheet := Control.new()
	sheet.name = "Confirmation"
	sheet.position = Vector2(254 + ox, 169)
	sheet.size = Vector2(492, 243)
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	modal.add_child(sheet)
	var paper := NinePatchRect.new()
	paper.texture = MintShopTrim.art("paper")
	paper.position = Vector2(0, 25)
	paper.size = Vector2(492, 218)
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		paper.set_patch_margin(side, 34)
	sheet.add_child(paper)
	MintMaterials.decorate(sheet, "sign", Rect2(70, 0, 352, 70))
	var title := _label(sheet, heading)
	title.position = Vector2(86, 11)
	title.size = Vector2(320, 49)
	MintGardenText.carve(title, 23)
	var message := _label(sheet, body)
	message.name = "ConfirmationCopy"
	message.position = Vector2(69, 80)
	message.size = Vector2(354, 70)
	message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	MintGardenText.copy(message, 17, MintGardenText.INK)
	MintGardenText.words(message)
	var actions := HBoxContainer.new()
	actions.name = "ConfirmationActions"
	actions.position = Vector2(49, 159)
	actions.size = Vector2(394, 44)
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 16)
	sheet.add_child(actions)
	var cancel := _button(actions, "取消", _close_overlay, Vector2(125, 43))
	MintGardenFinish.secondary(cancel)
	MintGardenFinish.primary(_button(actions, action, yes, Vector2(161, 43)))
	cancel.grab_focus()
	sheet.modulate.a = 0.0
	sheet.create_tween().tween_property(sheet, "modulate:a", 1.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _toggle_fullscreen() -> void:
	get_window().mode = Window.MODE_WINDOWED if get_window().mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN

func _developer() -> void:
	if (elite_intro_active or boss_intro_active) or mode not in ["game", "shop", "growth"] or (mode == "game" and battle.intruder != null): return
	if mode == "growth":
		_open_overlay("开发者模式", 252)
		developer_menu_visible = true
		var info := storage.describe(slot)
		var status_lbl := _label(panel, "", 15)
		MintGardenText.copy(status_lbl, 15, Color("#f2d08c"))
		if info.get("unreadable", false):
			status_lbl.text = "当前后院不可读，无法增加肥料。"
		else:
			status_lbl.text = "当前后院：%s的后院  ·  肥料：%d" % [str(info.get("name", "")), int(info.get("points", 0))]
		var fert_btn := _button(panel, "肥料 +10", Callable(), Vector2(240, 44))
		fert_btn.name = "DeveloperFertilizer"
		fert_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		fert_btn.disabled = bool(info.get("unreadable", false))
		fert_btn.pressed.connect(func() -> void: _grant_fertilizer(10, status_lbl, fert_btn))
		var back_growth := _button(panel, "返回智慧树", _close_overlay, Vector2(214, 46))
		back_growth.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		MintGardenFinish.primary(back_growth)
		return
	_open_overlay("开发者模式", 516 if mode == "game" else 364)
	developer_menu_visible = true
	var dev_warn := _label(panel, "提示：使用修改功能后，本轮将不会解锁庭院成就与成就肥料。", 13)
	MintGardenText.copy(dev_warn, 13, Color("#f2d08c"))
	var controls := HBoxContainer.new()
	panel.add_child(controls)
	controls.add_theme_constant_override("separation", 8)
	_button(controls, "金币 +10000", _grant_coins, Vector2(214, 42)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if mode == "game":
		_button(controls, "阳光 +10000", func() -> void:
			run.mark_developer_used()
			battle.sun += 10000, Vector2(214, 42))
	else:
		var shop_fert := _button(controls, "肥料 +10", Callable(), Vector2(214, 42))
		shop_fert.name = "DeveloperFertilizer"
		shop_fert.tooltip_text = "直接为当前后院增加 10 袋智慧树肥料"
		shop_fert.pressed.connect(func() -> void: _grant_fertilizer(10, dev_warn, shop_fert))
	var jump := HBoxContainer.new()
	jump.add_theme_constant_override("separation", 8)
	panel.add_child(jump)
	var level_select := SpinBox.new()
	level_select.prefix = "第"
	level_select.suffix = "关"
	level_select.custom_minimum_size.x = 214
	level_select.min_value = 1
	level_select.max_value = 30
	level_select.value = run.level
	jump.add_child(level_select)
	_button(jump, "跳到指定关卡", func() -> void:
		if settling: return
		run.mark_developer_used()
		run.level = int(level_select.value)
		_close_overlay()
		_new_battle(false), Vector2(214, 43))
	if mode == "game":
		var timing := HBoxContainer.new()
		timing.add_theme_constant_override("separation", 8)
		panel.add_child(timing)
		_button(timing, "快速通关", func() -> void:
			run.mark_developer_used()
			for z in battle.zombies: z.life = 0
			battle._collect_deaths()
			battle.waves.finished = true
			battle.collect_pending_sun()
			battle.done = true
			_close_overlay()
			_begin_settlement(), Vector2(214, 43))
		var simulate := _button(timing, "逐帧加速模拟 10 秒", _developer_fast_forward, Vector2(214, 43))
		simulate.tooltip_text = "按正常战斗帧率计算 10 秒，可连续点击。胜负已定时提前停止。"
		simulate.disabled = battle.done
		var toggle := _button(panel, "无种植冷却：%s" % ("开启" if dev_cooldown else "关闭"), func() -> void:
			dev_cooldown = not dev_cooldown
			if dev_cooldown: run.mark_developer_used()
			battle.no_cooldown = dev_cooldown
			if dev_cooldown: battle.cooldowns.clear()
			_developer())
		toggle.tooltip_text = "开关在本轮后续关卡中继续生效"
		var practice := HBoxContainer.new()
		practice.add_theme_constant_override("separation", 8)
		panel.add_child(practice)
		_button(practice, "布置僵尸", _developer_zombies, Vector2(214, 43))
		var fert_btn := _button(practice, "肥料 +10", Callable(), Vector2(214, 43))
		fert_btn.name = "DeveloperFertilizer"
		fert_btn.tooltip_text = "直接为当前后院增加 10 袋智慧树肥料"
		fert_btn.pressed.connect(func() -> void: _grant_fertilizer(10, dev_warn, fert_btn))
	var abilities := HBoxContainer.new()
	abilities.add_theme_constant_override("separation", 8)
	panel.add_child(abilities)
	_button(abilities, "打开被动与道具", _developer_catalog, Vector2(214, 43))
	_button(abilities, "删除单个被动", _developer_remove_passives, Vector2(214, 43))
	var back := _button(panel, "返回游戏", _close_overlay, Vector2(214, 46))
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	MintGardenFinish.primary(back)

func _grant_fertilizer(amount: int = 10, status_label: Label = null, btn: Button = null) -> void:
	if mode in ["game", "shop"] and run != null:
		run.mark_developer_used()
	var code := storage.add_fertilizer(slot, amount)
	var info := storage.describe(slot)
	var total := int(info.get("points", 0))
	if mode == "growth" and is_instance_valid(growth_view):
		growth_view.call("set_points", total)
	if is_instance_valid(btn) and code == OK:
		btn.text = "肥料 +10（%d）" % total
	if is_instance_valid(status_label):
		if code == OK:
			status_label.text = "当前后院：%s的后院  ·  肥料：%d（+%d）" % [str(info.get("name", "")), total, amount]
		else:
			status_label.text = "增加肥料失败：当前后院存档不可写"

func _developer_fast_forward() -> void:
	if battle.done: return
	run.mark_developer_used()
	var active := battle
	var menu := modal
	var hz := Engine.physics_ticks_per_second
	var step := 1.0 / hz
	# Keep the normal physics step: one large delta skips movement and attack cycles.
	for tick in range(10 * hz):
		active.advance(step)
		if active.done:
			# battle_finished may already have opened the next screen.
			if modal == menu: _close_overlay()
			return
	battle_view.art.update_views(0.0)

func _developer_remove_passives() -> void:
	_open_overlay("删除单个被动", 438)
	developer_menu_visible = true
	var scroll := ScrollContainer.new()
	scroll.name = "DeveloperOwnedPassives"
	scroll.custom_minimum_size = Vector2(436, 260)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	var empty := _label(rows, "当前没有已获得的被动。", 16)
	empty.visible = run.passives.is_empty()
	for id: String in run.passives:
		if not run.catalog.passives.has(id): continue
		var row := HBoxContainer.new()
		rows.add_child(row)
		var rarity: String = run.passives[id]
		var title := _label(row, "%s · %s" % [run.catalog.passives[id].name, MintGardenFinish.RANK[rarity]], 16)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var remove := _button(row, "删除", func() -> void:
			run.mark_developer_used()
			run.remove_passive(id)
			if id == "shovel_knight" and mode == "game": battle.shovel_until = 0.0
			rows.remove_child(row)
			row.queue_free()
			empty.visible = run.passives.is_empty()
			if mode == "shop":
				run.reprice_shop_offers(shop.offers)
				shop_view.update_market(false), Vector2(72, 38))
		remove.set_meta("passive_id", id)
	_button(panel, "返回开发者菜单", _developer, Vector2(214, 43))

func _grant_coins() -> void:
	run.mark_developer_used()
	run.coins += 10000
	if mode == "shop":
		shop_view._wallet_roll()
		shop_view._update_actions()

func _developer_catalog() -> void:
	var browser := _browser(MintDeveloperEntries.products(run), false)
	browser.action_requested.connect(func(entry: Dictionary, _count: int) -> void:
		var prior_projectile_loadout := run.has_projectile_loadout()
		var obtained := _grant_developer(entry.id, entry.rarity, entry.kind)
		if obtained and prior_projectile_loadout != run.has_projectile_loadout():
			browser.replace_entries(MintDeveloperEntries.products(run))
		browser.report("已领取 · %s（%s）" % [entry.name, entry.tag] if obtained else "当前无法领取这一档")
		if obtained and mode == "shop":
			run.reprice_shop_offers(shop.offers)
			shop_view.update_market(false))

func _developer_grant_block(entry: Dictionary) -> String:
	if entry.kind == "item": return ""
	var id: String = entry.id
	var rarity: String = entry.rarity
	if run.catalog.passives[id].get("requires_projectile_plant", false) and not run.has_projectile_loadout():
		return "当前阵容没有发射类植物"
	if id in ["trinity", "ice_fire"]:
		return "" if run.can_offer_passive(id, rarity) else "当前构筑不能领取这一档"
	if id == "jiangxi_jalapeno" and run.has_passive("calm_jalapeno"): return "与已获得的冷静辣椒冲突"
	var owned: String = run.passives.get(id, "")
	if owned != "" and run.catalog.rarities.find(owned) >= run.catalog.rarities.find(rarity):
		return "已拥有同级或更高品质"
	return ""

func _browser(entries: Array[Dictionary], zombies: bool) -> MintDeveloperBrowser:
	_begin_overlay(0.93)
	developer_menu_visible = true
	var browser := MintDeveloperBrowser.new()
	browser.name = "DeveloperBrowser"
	browser.entries = entries
	browser.is_zombies = zombies
	if not zombies: browser.eligible = _developer_grant_block
	browser.back_requested.connect(_developer)
	modal.add_child(browser)
	browser.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return browser

func _grant_developer(id: String, rarity: String, kind: String) -> bool:
	if kind == "item":
		var key := run.item_key(id, rarity)
		if not run.active_items.has(key) and run.active_items.size() >= run.item_slot_count():
			run.base_item_slots += 1
		var added := run.add_item(id, rarity)
		if added: run.mark_developer_used()
		return added
	if id in ["trinity", "ice_fire", "refresh_ticket", "free_purchase", "trade_genius"]:
		var got := run.acquire_passive(id, rarity)
		if got: run.mark_developer_used()
		return got
	if id == "jiangxi_jalapeno" and run.has_passive("calm_jalapeno"): return false
	var def: Dictionary = run.catalog.passives[id]
	if def.get("requires_projectile_plant", false) and not run.has_projectile_loadout(): return false
	var owned: String = run.passives.get(id, "")
	if owned != "" and run.catalog.rarities.find(owned) >= run.catalog.rarities.find(rarity): return false
	run.mark_developer_used()
	run.passives.erase(def.get("replaces", ""))
	for conflict in def.get("conflicts", []): run.passives.erase(conflict)
	run.passives[id] = rarity
	if id == "financial_expert" and owned == "":
		run.invested_coins += run.coins
		run.coins = 0
	return true

func _developer_zombies() -> void:
	var browser := _browser(MintDeveloperEntries.zombies(run), true)
	browser.action_requested.connect(func(entry: Dictionary, amount: int) -> void:
		run.mark_developer_used()
		battle_view._cancel()
		battle_view.paused = false
		battle_view.developer_spawn = entry.id
		battle_view.developer_spawn_count = amount
		_close_overlay()
		battle_view._notice("左键放置 %d 个%s · 右键取消" % [amount, entry.name]))

func _input(event: InputEvent) -> void:
	if mode == "shop" and modal == null and dissolve.visible and event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		return
	if not event is InputEventKey or not event.pressed or event.echo: return
	if (elite_intro_active or boss_intro_active) and (event.keycode == KEY_ESCAPE or
		(event.keycode == KEY_K and event.ctrl_pressed)):
		get_viewport().set_input_as_handled()
		return
	match event.keycode:
		KEY_ESCAPE:
			if modal != null:
				var alm := modal.get_node_or_null("AlmanacOverlay")
				if is_instance_valid(alm):
					MintAudio.play_sfx("ui_back")
					if pause_menu_visible:
						alm.queue_free()
					else:
						_close_overlay()
				else:
					_close_overlay()
			elif mode in ["slots", "yards"]:
				get_viewport().set_input_as_handled()
				_go_title()
				return
			elif mode == "yard": _show_yards()
			elif mode == "growth": _show_yard(slot)
			elif mode == "seeds": _seed_back()
			elif mode in ["shop", "reward", "mystery", "elite_coins"]: _pause()
			else: return
		KEY_F11: _toggle_fullscreen()
		KEY_R:
			if mode != "end": return
			var report := $Stage.get_child(0) as MintBattleReport
			if report.record_error: report.persist_requested.emit()
			else: _report_retry()
		KEY_P, KEY_SPACE:
			if pause_menu_visible and (event.keycode == KEY_P or mode == "game"): _close_overlay()
			else: return
		KEY_K:
			if mode in ["game", "shop", "growth"] and event.ctrl_pressed:
				if developer_menu_visible: _close_overlay()
				else: _developer()
			else: return
		_: return
	get_viewport().set_input_as_handled()



