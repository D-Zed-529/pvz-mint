extends Control
## Collector art is independent from interactive text and the shared tooltip.
class_name MintMysteryTradeView

signal advanced
signal selection_changed

const Greenhouse := preload("res://scripts/ui/glasshouse.gd")
const COLLECTOR := preload("res://assets/ui/passive_badges/sun_collector.png")
const BOOK := preload("res://assets/ui/mystery_book.svg")
const EXCHANGE_STROKES := preload("res://assets/ui/mystery_trade_arrow.svg")
const BACKDROP := preload("res://assets/ui/glasshouse/after-rain.jpg")
const PORTRAIT_PATH := "res://assets/ui/mystery_collector.png"
const NAME_COLORS := {"white": Color("#fff8eb"), "blue": Color("#184b73"), "purple": Color("#5d2670"), "gold": Color("#9a3d06")}
const INK_COLORS := {"white": Color("#5d4631"), "blue": Color("#20536c"), "purple": Color("#63416a"), "gold": Color("#8b3b09")}

var state: MintMysteryTrade
var sheet: Control
var tip: MintShopTooltip
var status: Label
var confirm: Button
var row_buttons: Array[Array] = []
var switches: Array[Button] = []
var connectors: Array[TextureRect] = []
# Original Alimama DaoLiTi, embedded under its own license; see assets/ui/fonts/AlimamaDaoLiTi-LICENSE.txt.
var ledger_font := preload("res://assets/ui/fonts/AlimamaDaoLiTi.ttf")

func _ready() -> void:
	name = "MysteryTrade"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = preload("res://ui/garden_theme.tres")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var backdrop := MintBattleMaterials.picture(self, BACKDROP, Rect2(Vector2.ZERO, size))
	backdrop.stretch_mode = TextureRect.STRETCH_SCALE
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.038, 0.054, 0.04, 0.83)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet = Control.new()
	sheet.name = "OpenBook"
	sheet.size = Vector2(1000,600)
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sheet)
	resized.connect(_center)
	_center()
	if ResourceLoader.exists(PORTRAIT_PATH):
		var painted := MintBattleMaterials.picture(sheet, load(PORTRAIT_PATH) as Texture2D, Rect2(60, 0, 880, 528))
		painted.name = "CollectorPainting"
		painted.stretch_mode = TextureRect.STRETCH_SCALE
	else:
		# The original actual Sun Collector asset is reused, not replaced by a
		# mismatched portrait. The vector book covers its old sun illustration.
		MintBattleMaterials.picture(sheet, COLLECTOR, Rect2(306, -12, 388, 388))
		MintBattleMaterials.picture(sheet, BOOK, Rect2(60, 166, 880, 366))
	var title := _label("神秘商店", Rect2(18, 28, 286, 66), 42, Greenhouse.CREAM)
	Greenhouse.ambient(title, 42, Greenhouse.CREAM, 3)
	# Conservative rectangular insets inside the photographed parchment
	# quadrilaterals (the painted cover and outer corners are not writing area).
	var give_heading := _label("交出能力", Rect2(148, 188, 292, 34), 24, MintGardenText.INK)
	var take_heading := _label("获得能力", Rect2(560, 188, 292, 34), 24, MintGardenText.INK)
	give_heading.name = "LeftPageTitle"
	take_heading.name = "RightPageTitle"
	for heading: Label in [give_heading, take_heading]:
		heading.add_theme_font_override("font", ledger_font)
		heading.add_theme_color_override("font_outline_color", MintGardenText.INK)
		heading.add_theme_constant_override("outline_size", 0)
	for index in 3:
		var y := 234.0 + index * 75.0
		var left := _entry(Rect2(148, y, 292, 64), index, true)
		var right := _entry(Rect2(560, y, 292, 64), index, false)
		row_buttons.append([left, right])
		var swap := Button.new()
		swap.name = "Exchange%d" % index
		# The arrows are painted ledger strokes spanning the binding, not a
		# separate modern button plate. The same stroke can be clicked.
		swap.position = Vector2(440,y+9)
		swap.size = Vector2(120,46)
		swap.disabled = index >= state.rows.size()
		MintBattleMaterials.bare(swap)
		swap.focus_mode = Control.FOCUS_ALL
		MintGardenFinish.focus_ring(swap)
		sheet.add_child(swap)
		var strokes := MintBattleMaterials.picture(swap, EXCHANGE_STROKES, Rect2(0,0,120,46))
		strokes.name = "LedgerConnector"
		connectors.append(strokes)
		swap.pressed.connect(_toggle.bind(index))
		switches.append(swap)
	status = _label("", Rect2(160, 523, 680, 25), 18, Greenhouse.CREAM)
	Greenhouse.ambient(status, 18, Greenhouse.CREAM, 2)
	confirm = Button.new()
	confirm.name = "Confirm"
	confirm.position = Vector2(391,549)
	confirm.size = Vector2(218,47)
	confirm.text = "确定"
	MintGardenFinish.primary(confirm)
	confirm.add_theme_font_size_override("font_size", 18)
	confirm.alignment = HORIZONTAL_ALIGNMENT_CENTER
	MintGardenFinish.focus_ring(confirm)
	sheet.add_child(confirm)
	confirm.pressed.connect(_claim)
	tip = MintShopTooltip.new()
	tip.name = "AbilityHover"
	add_child(tip)
	for index in state.rows.size():
		var left: Button = row_buttons[index][0]
		var right: Button = row_buttons[index][1]
		_bind_hover(left, state.rows[index].left, "交出")
		_bind_hover(right, state.rows[index].right, "获得")
	_update()

func _center() -> void:
	if sheet != null: sheet.position = (size - sheet.size) * 0.5

func _label(value: String, bounds: Rect2, points: int, tint: Color) -> Label:
	var label := MintBattleMaterials.label(sheet, bounds, points, tint, HORIZONTAL_ALIGNMENT_CENTER)
	label.text = value
	MintGardenText.copy(label, points, tint)
	return label


func _entry(bounds: Rect2, index: int, source: bool) -> Button:
	var button := Button.new()
	button.name = ("Give" if source else "Receive") + str(index)
	button.position = bounds.position
	button.size = bounds.size
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.disabled = index >= state.rows.size()
	sheet.add_child(button)
	# Names and icon treatments are printed directly on the old parchment;
	# the original invisible button rectangle remains available for input.
	MintBattleMaterials.bare(button)
	button.focus_mode = Control.FOCUS_ALL
	if button.disabled:
		var unavailable := MintBattleMaterials.label(button, Rect2(0,0,bounds.size.x,bounds.size.y), 18, Color("#cab695"), HORIZONTAL_ALIGNMENT_CENTER)
		unavailable.text = "无可交换能力"
		unavailable.add_theme_font_override("font", ledger_font)
		MintGardenText.copy(unavailable, 18, Color("#927344"))
		return button
	var offer: Dictionary = state.rows[index].left if source else state.rows[index].right
	var item: Dictionary = state.run.catalog.passives[offer.id]
	# Pure book-page calligraphy: no outer frame or checkbox, just icon + ink text directly on parchment.
	var icon_x := 14.0
	var badge := MintBattleMaterials.picture(button, MintMaterials.compact_emblem("passive", offer.id), Rect2(icon_x, 16, 30, 30))
	badge.name = "LedgerBadge"
	var text_left := icon_x + 36.0
	var usable := bounds.size.x - text_left - 12.0
	var points := 26
	var measured := ledger_font.get_string_size(item.name, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	while measured > usable and points > 18:
		points -= 1
		measured = ledger_font.get_string_size(item.name, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	var wrapped := measured > usable
	while wrapped and measured > usable * 1.82 and points > 16:
		points -= 1
		measured = ledger_font.get_string_size(item.name, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	var name_label := MintBattleMaterials.label(button, Rect2(text_left, 4, usable, 54), points, NAME_COLORS[offer.rarity], HORIZONTAL_ALIGNMENT_LEFT)
	name_label.text = item.name
	name_label.name = "LedgerName"
	name_label.set_meta("rarity", offer.rarity)
	if wrapped: name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.clip_text = true
	name_label.add_theme_font_override("font", ledger_font)
	MintGardenText.copy(name_label, points, NAME_COLORS[offer.rarity])
	var outline_col: Color = Color("#5b3d1a") if offer.rarity == "white" else (Color("#fff2c9") if offer.rarity == "gold" else Color(NAME_COLORS[offer.rarity]))
	name_label.add_theme_color_override("font_outline_color", outline_col)
	name_label.add_theme_constant_override("outline_size", 2 if offer.rarity == "white" else (1 if offer.rarity == "gold" else 0))
	name_label.add_theme_color_override("font_shadow_color", Color("#4c2c1428"))
	name_label.add_theme_constant_override("shadow_offset_x", 0)
	name_label.add_theme_constant_override("shadow_offset_y", 1)
	var length := clampf(measured + 6.0, 42.0, usable)
	var ink_mark := Line2D.new()
	ink_mark.name = "InkUnderline"
	ink_mark.position = Vector2(text_left, 53 if wrapped else 49)
	ink_mark.points = PackedVector2Array([Vector2(0,1), Vector2(length*0.26,0), Vector2(length*0.76,1), Vector2(length,0)])
	ink_mark.width = 2.0
	ink_mark.default_color = Color("#ffcf62")
	ink_mark.antialiased = true
	ink_mark.visible = false
	button.add_child(ink_mark)
	button.pressed.connect(_toggle.bind(index))
	return button

func _bind_hover(button: Button, offer: Dictionary, direction: String) -> void:
	button.mouse_entered.connect(_preview.bind(button, offer, direction))
	button.focus_entered.connect(_preview.bind(button, offer, direction))
	button.mouse_exited.connect(tip.dismiss.bind(button))
	button.focus_exited.connect(tip.dismiss.bind(button))

func _preview(button: Button, offer: Dictionary, direction: String) -> void:
	var item: Dictionary = state.run.catalog.passives[offer.id]
	tip.present(button, MintMaterials.compact_emblem("passive", offer.id), item.name,
		MintGardenFinish.RANK[offer.rarity] + " · " + direction,
		state.run.catalog.description(item, offer.rarity), INK_COLORS[offer.rarity])

func _toggle(index: int) -> void:
	MintAudio.play_sfx("mystery_glow")
	state.toggle(index)
	_update()
	selection_changed.emit()

func _update() -> void:
	for index in row_buttons.size():
		var selected := index in state.chosen
		for button: Button in row_buttons[index]:
			var mark := button.get_node_or_null("InkUnderline") as Line2D
			if mark != null: mark.visible = selected
			var badge := button.get_node_or_null("LedgerBadge") as TextureRect
			if badge != null:
				badge.modulate = Color(1.22, 1.16, 0.96) if selected else Color.WHITE
			var lbl := button.get_node_or_null("LedgerName") as Label
			if lbl != null and lbl.has_meta("rarity"):
				var rarity := str(lbl.get_meta("rarity"))
				if selected:
					# Selected book calligraphy glows warmly in luminous golden light.
					lbl.add_theme_color_override("font_color", Color("#fff6cc"))
					lbl.add_theme_color_override("font_outline_color", Color("#d48712"))
					lbl.add_theme_constant_override("outline_size", 6)
					lbl.add_theme_color_override("font_shadow_color", Color("#ffcb4ca8"))
					lbl.add_theme_constant_override("shadow_offset_x", 0)
					lbl.add_theme_constant_override("shadow_offset_y", 0)
				else:
					var base_col: Color = NAME_COLORS[rarity]
					var out_col: Color = Color("#5b3d1a") if rarity == "white" else (Color("#fff2c9") if rarity == "gold" else base_col)
					lbl.add_theme_color_override("font_color", base_col)
					lbl.add_theme_color_override("font_outline_color", out_col)
					lbl.add_theme_constant_override("outline_size", 2 if rarity == "white" else (1 if rarity == "gold" else 0))
					lbl.add_theme_color_override("font_shadow_color", Color("#4c2c1428"))
					lbl.add_theme_constant_override("shadow_offset_x", 0)
					lbl.add_theme_constant_override("shadow_offset_y", 1)
		connectors[index].modulate = Color(1.32, 1.18, 0.85) if selected else (Color.WHITE if not switches[index].disabled else Color(1,1,1,0.30))
	status.text = "点击任意文字选择交换 · 已选 %d / %d 项" % [state.chosen.size(), state.rows.size()]
	confirm.disabled = state.committed

func _claim() -> void:
	if state.claim():
		MintAudio.play_sfx("mystery_seal")
		confirm.disabled = true
		tip.dismiss()
		advanced.emit()
	else:
		MintAudio.play_sfx("ui_error")
		status.text = "能力状态已变化，无法确认交换。"

