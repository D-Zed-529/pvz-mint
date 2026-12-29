extends Button
class_name MintLibraryTile

signal double_pressed

const BossFinish := preload("res://scripts/ui/boss_finish.gd")
const Journal := preload("res://scripts/ui/journal_trim.gd")
const COLORS := {"white": Color("#bca477"), "blue": Color("#81b8c4"), "purple": Color("#c099ca"), "gold": Color("#efc378"),
	"normal": Color("#b8ba80"), "special": Color("#80b8a5"), "elite": Color("#d59769"), "boss": Color("#e2b875")}
const CLOTH := preload("res://assets/ui/field_folio_tile.png")
const CLOTH_RECT := Rect2(9, 61, 2131, 607)
static var styles: Dictionary = {}
static var cloth: AtlasTexture

var art: TextureRect
var title: Label
var kind: Label
var brief: Label
var entry: Dictionary
var lift: Tween
var ribbon: TextureRect

func _ready() -> void:
	custom_minimum_size = Vector2(263, 92)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var box := Rect2(10, 16, 60, 60) if entry.has("thumbnail") else Rect2(12, 16, 56, 60)
	art = MintBattleMaterials.picture(self, entry.get("thumbnail", entry.art), box)
	if entry.style in ["boss", "normal", "special", "elite"]: BossFinish.ink(art, art.texture)
	art.pivot_offset = art.size * 0.5
	title = _line(entry.name, Rect2(77, 9, 150, 22), 16, Journal.NAME_INK.get(entry.style, MintGardenText.PAPER))
	kind = _line(entry.tag, Rect2(78, 31, 171, 17), 12, COLORS[entry.style])
	brief = _line(entry.brief, Rect2(78, 49, 171, 33), 12, MintGardenText.MUTED)
	MintGardenText.words(brief)
	brief.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	brief.max_lines_visible = 2
	brief.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	brief.add_theme_constant_override("line_spacing", 0)
	ribbon = MintBattleMaterials.picture(self, preload("res://assets/ui/status_selected.svg"), Rect2(230, 11, 21, 21))
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	for points in [16, 15, 14, 13]:
		title.add_theme_font_size_override("font_size", points)
		if title.get_theme_font("font").get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x <= 150: break
	tooltip_text = entry.name + " · " + entry.tag
	mouse_entered.connect(_lift.bind(true))
	mouse_exited.connect(_lift.bind(false))
	set_chosen(false)

func _line(value: String, bounds: Rect2, points: int, color: Color) -> Label:
	var line := Label.new()
	line.position = bounds.position
	line.size = bounds.size
	line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	MintGardenText.copy(line, points, color)
	line.text = value
	add_child(line)
	return line

func set_chosen(active: bool) -> void:
	ribbon.visible = active
	var edge: Color = COLORS[entry.style]
	var key: String = String(entry.style) + ("_chosen" if active else "")
	if not styles.has(key):
		var accent := Color.WHITE.lerp(edge, 0.26)
		styles[key] = {
			"normal": _box(accent * (1.35 if active else 1.0)),
			"hover": _box(accent.lerp(Color("#fedd96"), 0.24) * (1.60 if active else 1.40)),
			"pressed": _box(accent * 0.81),
			"disabled": _box(Color(0.72, 0.72, 0.66)),
		}
	for style: String in styles[key]:
		add_theme_stylebox_override(style, styles[key][style])

static func _box(tint: Color) -> StyleBoxTexture:
	if cloth == null:
		cloth = AtlasTexture.new()
		cloth.atlas = CLOTH
		cloth.region = CLOTH_RECT
		cloth.filter_clip = true
	var panel := StyleBoxTexture.new()
	panel.texture = cloth
	panel.modulate_color = Color(tint.r, tint.g, tint.b)
	return panel

func _lift(over: bool) -> void:
	if lift != null: lift.kill()
	lift = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	lift.tween_property(art, "scale", Vector2.ONE * (1.09 if over else 1.0), 0.14)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.double_click and event.button_index == MOUSE_BUTTON_LEFT and not disabled:
		double_pressed.emit()
