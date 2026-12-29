extends Button
class_name MintSaveCard

const FRAME := preload("res://assets/ui/field_folio_tile.png")
const JOURNAL := preload("res://assets/ui/shop_empty_ledger.png")
const ACTION_TAB := preload("res://assets/ui/engraved_primary.svg")
const FOCUS := Color("#ead58d")
const LIGHT := Color("#fff0c8")
const QUIET := Color("#dbcba4")

var shell: NinePatchRect
var finish := StyleBoxFlat.new()
var held := false

func build(number: int, info: Dictionary, starting: bool) -> void:
	var ready: bool = info.status == "ready"
	var empty: bool = info.status == "empty"
	disabled = not starting and not ready
	text = "档位 %d" % number
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_ARROW if disabled else Control.CURSOR_POINTING_HAND
	var clear := StyleBoxEmpty.new()
	for key: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(key, clear)
		add_theme_color_override("font_color" if key == "normal" else "font_" + key + "_color", Color.TRANSPARENT)
	add_theme_color_override("font_hover_pressed_color", Color.TRANSPARENT)
	add_theme_constant_override("outline_size", 0)

	shell = NinePatchRect.new()
	shell.texture = FRAME
	shell.region_rect = Rect2(10, 65, 2126, 602)
	shell.scale = Vector2.ONE * 0.40
	shell.size = Vector2(222, 263) / shell.scale
	shell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		shell.set_patch_margin(side, 91)
	add_child(shell)
	_line(Rect2(26, 19, 170, 29), text, 17, Color("#e7ce96"))

	if ready:
		MintBattleMaterials.picture(self, JOURNAL, Rect2(51, 56, 120, 107))
		_line(Rect2(14, 154, 194, 29), "第 %d 关 · %s" % [info.level, info.phase], 19, LIGHT)
		_line(Rect2(17, 184, 188, 24), "%d 金币" % info.coins, 14, QUIET)
	else:
		if empty:
			var pocket := MintCard.frame_texture("slot")
			MintBattleMaterials.picture(self, pocket, Rect2(72, 63, 78, 89))
		else:
			var unreadable := MintBattleMaterials.picture(self, JOURNAL, Rect2(51, 56, 120, 107))
			unreadable.modulate = Color("#a09080")
		_line(Rect2(17, 154, 188, 29), "空档位" if empty else "存档无法读取", 18, LIGHT)
		_line(Rect2(17, 184, 188, 24), "庭院日志尚未建立" if empty else "原档仍保留", 14, QUIET)

	if not disabled:
		var action := "开始新战役" if starting else "继续战役"
		var tab := NinePatchRect.new()
		tab.texture = ACTION_TAB
		tab.position = Vector2(35, 211)
		tab.size = Vector2(152, 37)
		tab.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for side: Side in [SIDE_LEFT, SIDE_RIGHT]: tab.set_patch_margin(side, 21)
		for side: Side in [SIDE_TOP, SIDE_BOTTOM]: tab.set_patch_margin(side, 13)
		add_child(tab)
		_line(Rect2(38, 212, 146, 33), action, 15, MintGardenText.INK)
	var highlight := Panel.new()
	highlight.mouse_filter = Control.MOUSE_FILTER_IGNORE
	highlight.position = Vector2(4, 4)
	highlight.size = Vector2(214, 255)
	finish.draw_center = false
	finish.set_border_width_all(2)
	finish.set_corner_radius_all(16)
	highlight.add_theme_stylebox_override("panel", finish)
	add_child(highlight)
	mouse_entered.connect(_refresh)
	mouse_exited.connect(_refresh)
	focus_entered.connect(_refresh)
	focus_exited.connect(_refresh)
	button_down.connect(func() -> void:
		held = true
		_refresh())
	button_up.connect(func() -> void:
		held = false
		_refresh())
	_refresh()

func _line(box: Rect2, value: String, points: int, tint: Color) -> void:
	var label := MintBattleMaterials.label(self, box, points, tint, HORIZONTAL_ALIGNMENT_CENTER)
	MintGardenText.copy(label, points, tint)
	label.text = value

func _refresh() -> void:
	finish.border_color = FOCUS if not disabled and (has_focus() or is_hovered()) else Color.TRANSPARENT
	shell.modulate = (Color("#aeaf99") if disabled else (Color("#cdc1a1") if held
		else Color("#ffefc0") if is_hovered() else Color.WHITE))
