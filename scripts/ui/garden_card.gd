extends Button
class_name MintCard

const PocketLabel := preload("res://scripts/ui/pocket_label.gd")
const PlantPigment := preload("res://scripts/ui/plant_pigment.gd")
const BADGE_LEAF_LIFT := {"split_pea:blue": 0.88, "fast_pea_card:blue": 0.78, "fast_corn_card:blue": 0.64}
const BADGE_SIDE_GLINT := {"fast_sunflower_card:blue": 0.84, "fast_sunflower_card:purple": 0.84, "fast_cherry_card:gold": 0.73,
	"fast_chomper_card:blue": 0.55, "fast_chomper_card:gold": 0.61, "membership_card:purple": -0.55,
	"big_stomach:gold": -0.70}
signal secondary_pressed
signal pointed(card: MintCard)
signal drag_requested(card: MintCard, point: Vector2)

const SHEET := preload("res://assets/ui/card_materials.png")
static var frames: Dictionary = {}
const NEUTRAL_REGIONS := {
	"seed": Rect2(573, 528, 386, 473),
	"slot": Rect2(1033, 522, 394, 484)
}

var id := ""
var visual := "seed"
var selected := false
var sold := false
var locked := false
var dragging_allowed := false
var surface: TextureRect
var portrait: TextureRect
var caption: Label
var footer: Label
var stamp: Label
var seal: TextureRect
var market_marks: Control
var mark_motion: Tween
var coin_mark: TextureRect
var market_price_plate: TextureRect
var coin_line := false
var market_listing := false
var banner_space := 0.0
var pocket_count := 0
var reward_listing := false
const Packet := preload("res://scripts/ui/reward_packet.gd")
var reward_glow: Panel
var packet: Packet
var order_number := -1
var inset := false
var paper_shadow: TextureRect
const Gesture := preload("res://scripts/ui/card_gesture.gd")
var gesture := Gesture.new()
var over := false
var held := false

func _ready() -> void:
	flat = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var border := StyleBoxEmpty.new()
	for key in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(key, border)
	surface = TextureRect.new()
	add_child(surface)
	surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	surface.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	surface.stretch_mode = TextureRect.STRETCH_SCALE
	surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if inset:
		paper_shadow = MintBattleMaterials.picture(self, MintBattleMaterials.art("packet"), Rect2())
		paper_shadow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		paper_shadow.stretch_mode = TextureRect.STRETCH_SCALE
		paper_shadow.modulate = Color(0.14, 0.09, 0.05, 0.38)
		move_child(paper_shadow, 0)
	portrait = TextureRect.new()
	surface.add_child(portrait)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption = _label(14, Color("#fff2cf"))
	footer = _label(12, Color("#fbe1a1"))
	stamp = _label(13, Color("#fff4c5"))
	coin_mark = MintBattleMaterials.picture(surface, preload("res://assets/combat/orchard_token.tres"), Rect2())
	seal = MintBattleMaterials.picture(surface, null, Rect2())
	surface.move_child(seal, stamp.get_index())
	if market_listing:
		market_price_plate = MintBattleMaterials.picture(surface, load("res://assets/ui/glasshouse/copper-price.svg"), Rect2())
		surface.move_child(market_price_plate, footer.get_index())
		market_marks = Control.new()
		market_marks.name = "MarketMarks"
		market_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
		surface.add_child(market_marks)
		seal.reparent(market_marks, false)
		stamp.reparent(market_marks, false)
	resized.connect(_layout_contents)
	mouse_entered.connect(_entered)
	mouse_exited.connect(_left)
	button_down.connect(_down)
	button_up.connect(_up)
	focus_entered.connect(func() -> void: _entered())
	focus_exited.connect(func() -> void: _left())
	_layout_contents()
	style()

func _label(font_size: int, color: Color) -> Label:
	var value := Label.new()
	surface.add_child(value)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	value.mouse_filter = Control.MOUSE_FILTER_IGNORE
	value.clip_text = true
	value.add_theme_font_size_override("font_size", font_size)
	value.add_theme_color_override("font_color", color)
	value.add_theme_color_override("font_outline_color", Color("#202619"))
	value.add_theme_constant_override("outline_size", 2)
	return value

func _layout_contents() -> void:
	surface.pivot_offset = size * 0.5
	var tight := size.y < 95.0
	portrait.position = size * Vector2(0.12, 0.1 if tight else 0.14)
	portrait.size = size * Vector2(0.76, 0.65 if tight else 0.54)
	caption.position = size * Vector2(0.075, 0.69)
	caption.size = Vector2(size.x * 0.85, size.y * 0.15)
	footer.position = size * Vector2(0.08, 0.62 if size.y < 47.0 else (0.80 if caption.text != "" else 0.69))
	footer.size = Vector2(size.x * 0.84, size.y * 0.17)
	if inset:
		# The seed packet has an enamelled lip above and a folded hem below.
		caption.position.y = size.y - 47.0
		caption.size.y = 18.0
		footer.position.y = size.y - 29.0
		footer.size.y = 17.0
		portrait.position.y = 18.0
		portrait.size.y = caption.position.y - portrait.position.y - 3.0
	elif visual == "seed" and tight:
		portrait.position.y = 9.0
		portrait.size.y = size.y - 34.0
	stamp.position = size * Vector2(0.08, 0.04)
	stamp.size = Vector2(size.x * 0.84, size.y * 0.17)
	coin_mark.position = Vector2(size.x * 0.5 - 24, size.y * 0.8 + 2)
	coin_mark.size = Vector2(13, 13)
	if pocket_count > 0: PocketLabel.fit(footer,portrait,size,pocket_count)
	if MintRarityFrame.ART.has(visual) and not caption.text.is_empty():
		_layout_nameplate()
	if coin_line:
		var font := footer.get_theme_font("font")
		var text_width := ceilf(font.get_string_size(footer.text, HORIZONTAL_ALIGNMENT_LEFT, -1, footer.get_theme_font_size("font_size")).x) + 2.0
		var start := (size.x - 18.0 - text_width) * 0.5
		var baseline := caption.get_rect().end.y + 1.0
		if market_price_plate != null:
			baseline = size.y - 26.0
			market_price_plate.position = Vector2(size.x * 0.15, baseline - 2.0)
			market_price_plate.size = Vector2(size.x * 0.70, 21.0)
		coin_mark.position = Vector2(start, baseline + 1.0)
		coin_mark.size = Vector2(14, 14)
		footer.position = Vector2(start + 18.0, baseline)
		footer.size = Vector2(text_width, 16.0)
	style()

func reserve_banner(height: float) -> void:
	banner_space = height
	if is_inside_tree() and not is_queued_for_deletion(): _layout_contents()

func _layout_nameplate() -> void:
	# The same portrait window and typesetting margins fit every tier.
	# Portraits are above the lettering; the price remains above the leaves.
	var width := size.x * 0.78
	var point := 14
	var face := caption.get_theme_font("font")
	while point > 11 and face.get_string_size(caption.text, HORIZONTAL_ALIGNMENT_LEFT, -1, point).x > width:
		point -= 1
	caption.add_theme_font_size_override("font_size", point)
	var name_line := size.y * (0.585 if market_listing else 0.643)
	if packet: name_line = size.y * 0.677
	caption.position = Vector2((size.x - width) * 0.5, name_line)
	caption.size = Vector2(width, 17.0 if market_listing else maxf(17.0, size.y * 0.108))
	# A narrower shop window leaves a clean pocket for the landed lock mark.
	var art_width := size.x * (0.59 if market_listing else 0.71)
	var art_y := size.y * (0.19 if packet else 0.153)
	if banner_space > 0.0 and not (locked or sold):
		art_y = maxf(art_y, banner_space + 1.0)
	portrait.position = Vector2((size.x - art_width) * 0.5, art_y)
	portrait.size = Vector2(art_width, maxf(1.0, name_line - art_y - (10.0 if packet else 3.0)))
	if not coin_line:
		footer.position = Vector2(size.x * 0.12, caption.get_rect().end.y + 2.0)
		footer.size = Vector2(size.x * 0.76, maxf(17.0, size.y * 0.095))

static func frame_texture(rarity: String) -> Texture2D:
	if MintRarityFrame.ART.has(rarity): return MintRarityFrame.texture(rarity)
	if not frames.has(rarity):
		# Plant packets and vacant pockets are neutral, not rarity frames.
		var tile := AtlasTexture.new()
		tile.atlas = SHEET
		tile.region = NEUTRAL_REGIONS[rarity]
		tile.filter_clip = true
		frames[rarity] = tile
	return frames[rarity]

func configure(key: String, rarity: String, image: Texture2D, title: String, line: String = "") -> void:
	id = key
	visual = rarity
	portrait.texture = image
	var leaf_lift := float(BADGE_LEAF_LIFT.get(key + ":" + rarity, 0.0))
	var side_glint := float(BADGE_SIDE_GLINT.get(key + ":" + rarity, 0.0))
	portrait.material = PlantPigment.badge_finish(image, leaf_lift, side_glint)
	caption.text = title
	footer.text = line
	if packet:
		surface.texture = Packet.frame(visual)
	else:
		surface.texture = MintBattleMaterials.art("packet") if inset and visual == "seed" else frame_texture(visual)
	_layout_contents()

func style() -> void:
	if surface == null: return
	stamp.text = ""
	stamp.add_theme_font_size_override("font_size", 13)
	coin_mark.visible = coin_line and not sold
	if market_price_plate != null: market_price_plate.visible = coin_mark.visible
	footer.visible = not sold
	seal.hide()
	seal.self_modulate = Color.WHITE
	if market_listing and (sold or locked):
		if sold:
			seal.texture = MintShopTrim.art("sold")
			seal.position = Vector2(size.x * 0.20, caption.get_rect().end.y + 2.0)
			seal.size = Vector2(size.x * 0.60, 17.0)
			seal.self_modulate = Color("#e9bfa4") if visual == "blue" else Color("#f4d5b9")
			stamp.position = seal.position
			stamp.size = seal.size
			stamp.add_theme_font_size_override("font_size", 13)
			stamp.text = "售罄"
		else:
			seal.texture = preload("res://assets/ui/market_lock_tab.svg")
			_corner_mark(Vector2(15, 17))
		seal.show()
	elif sold:
		seal.texture = preload("res://assets/ui/status_sold.svg")
		seal.position = size * Vector2(0.11, 0.40)
		seal.size = size * Vector2(0.78, 0.27)
		seal.show()
		stamp.position = size * Vector2(0.12, 0.455)
		stamp.size = size * Vector2(0.76, 0.16)
		stamp.text = "售罄"
	elif order_number >= 0:
		stamp.position = Vector2(0, size.y - 23)
		stamp.size = Vector2(size.x, 17)
		stamp.text = "%02d" % (order_number + 1)
	elif locked or selected:
		seal.texture = preload("res://assets/ui/status_lock.svg") if locked else preload("res://assets/ui/status_selected.svg")
		if pocket_count > 0:
			_corner_mark(Vector2(12, 12))
		elif selected and not locked and MintRarityFrame.ART.has(visual) and size.y >= 95.0:
			_corner_mark(Vector2(18, 18))
		else:
			var span := 20.0 if inset else minf(25.0, size.x * 0.33)
			seal.position = Vector2(size.x - span - 10, 10) if inset else Vector2(size.x - span - 8, 7)
			seal.size = Vector2.ONE * span
		seal.show()
	if pocket_count > 0:
		# The check and the item have separate space, including hover/press.
		portrait.position.x = 6.0
		portrait.size.x = size.x - (27.0 if selected else 12.0)
	var tint := Color.WHITE
	if sold or disabled: tint = Color(0.63, 0.66, 0.61)
	elif held: tint = Color(0.84, 0.80, 0.7)
	elif selected: tint = Color(1.03, 1.09, 0.93) if inset else Color(1.08, 1.06, 0.98)
	elif over: tint = Color(1.15, 1.12, 1.01)
	if packet:
		packet.size = size
		packet.choose(selected and not disabled and not sold)
	elif reward_listing:
		if reward_glow == null:
			reward_glow = Panel.new()
			reward_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var halo := StyleBoxFlat.new()
			halo.draw_center = false
			halo.border_color = Color("#ffd970")
			halo.set_border_width_all(3)
			halo.set_corner_radius_all(9)
			halo.shadow_color = Color(1.0, 0.84, 0.34, 0.58)
			halo.shadow_size = 7
			reward_glow.add_theme_stylebox_override("panel", halo)
			surface.add_child(reward_glow)
		reward_glow.position = Vector2(-2, -2)
		reward_glow.size = size + Vector2(4, 4)
		reward_glow.visible = selected and not disabled and not sold
	if market_listing:
		mouse_default_cursor_shape = Control.CURSOR_ARROW if sold or disabled else Control.CURSOR_POINTING_HAND
		surface.self_modulate = tint
		portrait.modulate = Color(0.71, 0.70, 0.65) if sold else Color.WHITE
	elif reward_listing or pocket_count > 0:
		# Lift and warm the frame, not the icon, label or check mark.
		surface.self_modulate = tint
	else:
		surface.modulate = tint

# Full-size rank cards reserve the upper-right corner, not an entire strip
# across the illustration. Tiny inventory and packet markers have other layouts.
func _corner_mark(span: Vector2) -> void:
	# The gilt rail is continuous at the shoulder. Keep its status mark in
	# the dark window, rather than having the frame stick out to hold it.
	var inset_mark := 11.0 if visual == "gold" and size.y >= 95.0 else 8.0
	seal.position = Vector2(size.x - span.x - inset_mark, inset_mark)
	seal.size = span

func _entered() -> void:
	over = true
	pointed.emit(self)
	_animate()

func _left() -> void:
	over = false
	held = false
	_animate()

func _down() -> void:
	if market_listing and sold: return
	held = true
	_animate()

func _up() -> void:
	held = false
	_animate()

func _animate() -> void:
	style()
	var raised := over and not disabled and not sold
	var held_now := held and not disabled and not sold
	var choice := selected and not inset and size.y >= 95.0 and not disabled and not sold
	var motion := gesture.pose(surface,Gesture.BENCH if inset else Gesture.DISPLAY,raised,held_now,choice)
	if inset:
		var lifted := raised and not held_now
		z_index = 1 if lifted else 0
		portrait.pivot_offset = portrait.size * 0.5
		motion.tween_property(portrait, "scale", Vector2.ONE * (1.085 if lifted else 1.0), 0.19)
		motion.tween_property(paper_shadow, "position:y", 2.0 if lifted else 0.0, 0.15)

func select_visual(active: bool, order := -1) -> void:
	var changed := selected != active
	selected = active
	order_number = order
	if changed: _animate()
	else: style()

func punch() -> void:
	surface.scale = Vector2(0.91, 0.91)
	_animate()

func punch_seal() -> void:
	if mark_motion != null: mark_motion.kill()
	market_marks.pivot_offset = seal.position + seal.size * Vector2(0.5, 0.5 if sold else 0.08)
	mark_motion = create_tween().set_parallel()
	if sold:
		market_marks.position = Vector2(0, -9)
		market_marks.rotation = -0.095
		market_marks.scale = Vector2(1.20, 1.10)
		market_marks.modulate.a = 0.0
		mark_motion.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		mark_motion.tween_property(market_marks, "position:y", 1.25, 0.093)
		mark_motion.tween_property(market_marks, "rotation", 0.0, 0.093)
		mark_motion.tween_property(market_marks, "scale", Vector2(1.045, 0.94), 0.093)
		mark_motion.tween_property(market_marks, "modulate:a", 1.0, 0.066).set_ease(Tween.EASE_OUT)
		mark_motion.chain().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		mark_motion.tween_property(market_marks, "position:y", 0.0, 0.115)
		mark_motion.tween_property(market_marks, "scale", Vector2.ONE, 0.115)
	else:
		market_marks.position = Vector2.ZERO
		market_marks.rotation = 0.22
		market_marks.scale = Vector2.ONE
		market_marks.modulate.a = 1.0
		mark_motion.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		mark_motion.tween_property(market_marks, "rotation", -0.043, 0.096)
		mark_motion.chain().tween_property(market_marks, "rotation", 0.0, 0.088)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		secondary_pressed.emit()
		accept_event()

func _get_drag_data(_position: Vector2) -> Variant:
	if not dragging_allowed or disabled: return null
	var ghost := TextureRect.new()
	ghost.texture = surface.texture
	ghost.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ghost.size = size
	var unit := TextureRect.new()
	unit.texture = portrait.texture
	unit.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	unit.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	unit.position = portrait.position
	unit.size = portrait.size
	ghost.add_child(unit)
	var carrier := Control.new()
	carrier.mouse_filter = Control.MOUSE_FILTER_IGNORE
	carrier.add_child(ghost)
	ghost.position = Vector2(-size.x * 0.5, -size.y * 0.63)
	ghost.scale = Vector2.ONE * 0.69
	ghost.pivot_offset = size * 0.5
	ghost.rotation = -0.075
	ghost.modulate.a = 0.94
	set_drag_preview(carrier)
	return {"plant": id, "ghost": ghost}

