extends Button
class_name MintTacticalSlot

const Kit := preload("res://scripts/ui/field_kit.gd")

const PocketLabel := preload("res://scripts/ui/pocket_label.gd")

const EXTENT := Vector2(49, 34)
const SELECTED := Color("#e1ed9e")

# A clockwise hand clears the dimmed sector from noon; the remaining wedge
# reads at full HUD scale without placing text on top of item quantities.
class RecoveryDial extends Control:
	var fraction := 0.0

	func _draw() -> void:
		if fraction <= 0.0: return
		var center := size * 0.5
		var radius := minf(center.x, center.y) - 1.0
		if radius <= 1.0: return
		var angle := -PI * 0.5 + TAU * (1.0 - fraction)
		var edge := -PI * 0.5 + TAU
		var steps := maxi(2, ceili(fraction * 38.0))
		var wedge := PackedVector2Array([center])
		for i in range(steps + 1):
			wedge.append(center + Vector2.from_angle(lerpf(angle, edge, float(i) / steps)) * radius)
		draw_colored_polygon(wedge, Color("#20241bc9"))
		draw_arc(center, radius, 0.0, TAU, 44, Color("#221e17"), 2.2, true)
		draw_arc(center, radius, angle, edge, steps, Color("#dcc384"), 1.1, true)
		draw_line(center, center + Vector2.from_angle(angle) * (radius - 0.8), Color("#ffe6a0"), 1.35, true)
		draw_circle(center, 1.35, Color("#f4d68c"), true, -1.0, true)

var recovery_dial: RecoveryDial
var face: NinePatchRect
var selection: Panel
var emblem: TextureRect
var count: Label
var occupied := false
var previous_qty := 0

func build(key: String) -> void:
	custom_minimum_size = EXTENT
	MintBattleMaterials.bare(self)
	occupied = not key.is_empty()
	if not occupied:
		var pocket := Kit.plate(self, "empty", Vector2.ZERO)
		pocket.stretch_mode = TextureRect.STRETCH_SCALE
		pocket.size = EXTENT
		disabled = true
		mouse_default_cursor_shape = Control.CURSOR_ARROW
		return
	face = MintRarityFrame.tool_well(key.get_slice("|", 1), Rect2(Vector2.ONE * 2, EXTENT - Vector2.ONE * 4))
	add_child(face)
	selection = Panel.new()
	selection.position = Vector2.ONE
	selection.size = EXTENT - Vector2.ONE * 2
	selection.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rim := StyleBoxFlat.new()
	rim.draw_center = false
	rim.set_corner_radius_all(5)
	rim.set_border_width_all(2)
	rim.border_color = SELECTED
	selection.add_theme_stylebox_override("panel", rim)
	selection.hide()
	add_child(selection)
	emblem = MintBattleMaterials.picture(self, MintMaterials.compact_emblem("item", key.get_slice("|", 0)), Rect2(7, 1, 32, 32))
	emblem.pivot_offset = emblem.size * 0.5
	recovery_dial = RecoveryDial.new()
	recovery_dial.name = "ActiveRecoveryDial"
	recovery_dial.mouse_filter = Control.MOUSE_FILTER_IGNORE
	recovery_dial.hide()
	add_child(recovery_dial)
	var badge := Panel.new()
	badge.name = "QuantityBadge"
	badge.position = Vector2(32, 17)
	badge.size = Vector2(16, 16)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var coin := StyleBoxFlat.new()
	coin.bg_color = Color("#2e241e")
	coin.border_color = Color("#e3b774")
	coin.set_corner_radius_all(8)
	coin.set_border_width_all(1)
	badge.add_theme_stylebox_override("panel", coin)
	add_child(badge)
	count = MintBattleMaterials.label(badge, Rect2(-3, -3.5, 22, 12), 11, Color("#fff0c9"), HORIZONTAL_ALIGNMENT_CENTER)
	count.add_theme_constant_override("outline_size", 1)

func present(selected: bool, blocked: bool, quantity: int, cooldown_ms: float = 0.0) -> void:
	if not occupied: return
	var cooling := cooldown_ms > 0.0
	disabled = blocked or cooling
	var hovered := not disabled and is_hovered()
	var is_down := not disabled and is_pressed()
	selection.visible = selected and not disabled
	face.modulate = Color("#a8a38b") if blocked else (Color(1.16, 1.10, 1.02) if hovered else Color.WHITE)
	if previous_qty != quantity:
		count.text = PocketLabel.amount(quantity, true)
		count.add_theme_font_size_override("font_size", 8 if quantity >= 100 else (10 if quantity >= 10 else 11))
	emblem.position.y = (EXTENT.y-emblem.size.y)*0.5 + (1.0 if is_down else (-1.0 if hovered or selected else 0.0))
	emblem.modulate = Color("#9b9280") if blocked else (Color("#fff3c4") if is_down else Color.WHITE)
	recovery_dial.visible = cooling
	if cooling:
		recovery_dial.position = emblem.position
		recovery_dial.size = emblem.size
		recovery_dial.fraction = clampf(cooldown_ms / MintItems.ACTIVE_COOLDOWN_MS, 0.0, 1.0)
		recovery_dial.queue_redraw()
	if previous_qty == quantity: return
	if previous_qty > 0:
		emblem.scale = Vector2.ONE * 0.84
		emblem.create_tween().tween_property(emblem, "scale", Vector2.ONE, 0.21).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	previous_qty = quantity
