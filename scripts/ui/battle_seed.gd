extends Button
class_name MintBattleSeed

const Kit := preload("res://scripts/ui/field_kit.gd")

const SUN_ICON := preload("res://assets/effects/sunshine.png")
const COOLDOWN_SHADER := preload("res://ui/shaders/seed_cooldown.gdshader")

var id := ""
var holder: Control
var packet: TextureRect
var figure: TextureRect
var price: Label
var sun: TextureRect
var wait: Label
var ready_finish: Material
var mask: ColorRect
var completed_tone: ColorRect
var remaining_fraction := 0.0
var ready_flare: Panel
var selected_rim: Panel
var cooldown_shader := ShaderMaterial.new()
var selected := false
var hot := false
var available := true
const Gesture := preload("res://scripts/ui/card_gesture.gd")
var gesture := Gesture.new()
var feedback: Tween
var glow: Tween
var last_remaining := 0.0

func _ready() -> void:
	MintBattleMaterials.bare(self)
	holder = Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)
	packet = MintBattleMaterials.picture(holder, Kit.art("seed"), Rect2())
	packet.stretch_mode = TextureRect.STRETCH_SCALE
	figure = MintBattleMaterials.picture(holder, null, Rect2())

	sun = MintBattleMaterials.picture(holder, SUN_ICON, Rect2())
	price = MintBattleMaterials.label(holder, Rect2(), 13, Color("#fff6ca"), HORIZONTAL_ALIGNMENT_CENTER)
	price.add_theme_constant_override("outline_size", 2)
	# Both curtains are transparent: the actual portrait (including its
	# elemental shader) and the rest of the card keep their own palette.
	completed_tone = ColorRect.new()
	completed_tone.name = "CooldownCompletedTone"
	completed_tone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	completed_tone.color = Color(0.062, 0.075, 0.065, 0.11)
	holder.add_child(completed_tone)
	completed_tone.hide()
	mask = ColorRect.new()
	mask.name = "CooldownRemaining"
	mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mask.color = Color(0.051, 0.063, 0.055, 0.40)
	cooldown_shader.shader = COOLDOWN_SHADER
	mask.material = cooldown_shader
	holder.add_child(mask)
	mask.hide()
	wait = MintBattleMaterials.label(holder, Rect2(), 16, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	wait.add_theme_color_override("font_outline_color", Color("#26271e"))
	wait.add_theme_constant_override("outline_size", 2)
	wait.hide()
	ready_flare = _rim(holder, Color(0.89, 1.0, 0.53, 0.44), 0)
	selected_rim = _rim(holder, Color("#d5f282"), 2)
	ready_flare.hide()
	selected_rim.hide()
	resized.connect(_layout)
	mouse_entered.connect(func() -> void: hot = true; _motion())
	mouse_exited.connect(func() -> void: hot = false; _motion())
	button_down.connect(func() -> void: _motion(true))
	button_up.connect(func() -> void: _motion())
	_layout()

func configure(key: String, art: Texture2D) -> void:
	id = key
	figure.texture = art
	_layout()

func _rim(parent: Node, color: Color, width: int) -> Panel:
	var panel := Panel.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shape := StyleBoxFlat.new()
	shape.draw_center = width == 0
	shape.set_border_width_all(width)
	shape.border_color = color
	shape.bg_color = color
	shape.set_corner_radius_all(4)
	panel.add_theme_stylebox_override("panel", shape)
	parent.add_child(panel)
	return panel

func _layout() -> void:
	holder.size = size
	holder.pivot_offset = size * 0.5
	packet.size = size
	if id == "chomper":
		figure.position = Vector2(2, 4)
		figure.size = Vector2(size.x - 4, size.y - 23)
	else:
		figure.position = Vector2(5, 6)
		figure.size = Vector2(size.x - 10, size.y - 27)
	mask.position = Vector2(2, 2)
	completed_tone.position = mask.position
	completed_tone.size = (size - Vector2(4, 4)).max(Vector2.ZERO)
	_sync_cooldown_clip()
	sun.position = Vector2(size.x * 0.5 - 19, size.y - 18)
	sun.size = Vector2(13, 13)
	price.position = Vector2(size.x * 0.5 - 6, size.y - 20)
	price.size = Vector2(26, 16)
	wait.position = Vector2(4, figure.position.y + (figure.size.y - 20.0) * 0.5)
	wait.size = Vector2(size.x - 8, 20)
	ready_flare.position = Vector2(2, 2)
	ready_flare.size = size - Vector2(4, 4)
	selected_rim.size = size

func _sync_cooldown_clip() -> void:
	var inner := (size - Vector2(4, 4)).max(Vector2.ZERO)
	mask.size = Vector2(inner.x, inner.y * remaining_fraction)

func present(cost: int, remaining: float, cooldown: float, affordable: bool, permitted: bool, is_selected: bool, input_blocked: bool) -> void:
	# Eligibility and pause can change under a stationary pointer. Only retarget on a pose edge.
	var raised := _raised()
	var cancel_hold := input_blocked and not disabled and is_pressed()
	disabled = input_blocked
	available = permitted
	selected = is_selected
	if raised != _raised() or cancel_hold: _motion(is_pressed())
	selected_rim.visible = selected and not input_blocked
	var cooling := remaining > 0.0
	var dark := input_blocked or not affordable or (not permitted and not cooling)
	packet.modulate = Color("#beb69b") if dark else (Color("#fffedc") if hot or selected else Color.WHITE)
	figure.modulate = Color("#959785") if dark else Color.WHITE
	figure.material = ready_finish
	Kit.count_text(price, str(cost), 13)
	price.modulate = Color("#ffac93") if not affordable else Color.WHITE
	completed_tone.visible = cooling
	mask.visible = cooling
	wait.visible = cooling
	remaining_fraction = clampf(remaining / maxf(1.0, cooldown), 0.0, 1.0)
	_sync_cooldown_clip()
	cooldown_shader.set_shader_parameter("elapsed_fraction", remaining_fraction)
	if cooling:
		wait.text = "%.1f" % (ceili(remaining / 500.0) / 2.0)
	if last_remaining > 0.0 and remaining <= 0.0 and not input_blocked:
		_flash()
	last_remaining = remaining

func _raised() -> bool:
	return not disabled and (selected or (hot and available))

func _motion(held: bool = false) -> void:
	gesture.pose(holder,Gesture.PACKET,_raised(),held and not disabled)

func planted() -> void:
	holder.scale = Vector2(0.91, 0.91)
	_motion()

func rejected() -> void:
	if feedback != null: feedback.kill()
	feedback = create_tween()
	feedback.tween_property(holder, "position:x", -3.0, 0.04)
	feedback.tween_property(holder, "position:x", 3.0, 0.06)
	feedback.tween_property(holder, "position:x", 0.0, 0.08)

func _flash() -> void:
	if glow != null: glow.kill()
	ready_flare.show()
	ready_flare.modulate.a = 1.0
	glow = create_tween()
	glow.tween_property(ready_flare, "modulate:a", 0.0, 0.32)
	glow.tween_callback(ready_flare.hide)
