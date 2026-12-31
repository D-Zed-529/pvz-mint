extends Control
class_name MintHoverNote

enum Edge { TOP_RAIL, BOTTOM_RAIL, RIGHT_RAIL }

const DELAY := 0.46
const WIDTH := 335.0
const PAD := Vector2(27, 32)

var source: Control
var content: Callable
var edge: Edge
var delay := Timer.new()
var title: Label
var body: Label
var paper: NinePatchRect

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 30
	paper = MintShopTrim.note()
	add_child(paper)
	title = _line(16)
	body = _line(15)
	body.add_theme_color_override("font_color", Color("#5a4028"))
	delay.one_shot = true
	add_child(delay)
	delay.timeout.connect(_present)
	hide()

func _line(points: int) -> Label:
	var text := Label.new()
	add_child(text)
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	MintGardenText.copy(text, points, MintGardenText.INK)
	MintGardenText.words(text)
	return text

func watch(anchor: Control, words: Callable, anchor_edge: Edge) -> void:
	anchor.mouse_entered.connect(_wait.bind(anchor, words, anchor_edge))
	anchor.mouse_exited.connect(dismiss.bind(anchor))
	anchor.tree_exiting.connect(dismiss.bind(anchor))
	anchor.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			dismiss(anchor))

func _wait(anchor: Control, words: Callable, anchor_edge: Edge) -> void:
	source = anchor
	content = words
	edge = anchor_edge
	hide()
	delay.start(DELAY)

func dismiss(anchor: Control = null) -> void:
	if anchor != null and source != anchor: return
	delay.stop()
	source = null
	content = Callable()
	hide()

func refresh(anchor: Control) -> void:
	if visible and source == anchor: _present()

func _present() -> void:
	if not is_instance_valid(source) or not source.is_visible_in_tree(): return
	var pieces := String(content.call()).split("\n", true, 1)
	title.text = pieces[0]
	body.text = pieces[1] if pieces.size() > 1 else ""
	body.visible = not body.text.is_empty()
	var widest := maxf(_natural_width(title), _natural_width(body))
	size.x = clampf(widest + PAD.x * 2.0, 160.0, WIDTH)
	title.position = PAD
	var height := title.position.y + _fit(title)
	if body.visible:
		body.position = Vector2(PAD.x, height + 4.0)
		height = body.position.y + _fit(body)
	size.y = height + 40.0
	paper.size = size / paper.scale
	var host := get_parent() as Control
	var box := host.get_global_transform().affine_inverse() * source.get_global_rect()
	var x := clampf(box.get_center().x - size.x * 0.5, 10.0, host.size.x - size.x - 10.0)
	var y := maxf(118.0, box.end.y + 8.0) if edge == Edge.TOP_RAIL else box.position.y - size.y - 8.0
	if edge == Edge.RIGHT_RAIL:
		x = box.position.x - size.x - 14.0
		y = clampf(box.get_center().y - size.y * 0.5, 100.0, host.size.y - size.y - 8.0)
	position = Vector2(x, y)
	show()

func _natural_width(label: Label) -> float:
	var line := label.get_theme_font("font")
	var points := label.get_theme_font_size("font_size")
	return ceilf(line.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x)

func _fit(label: Label) -> float:
	label.size = Vector2(size.x - PAD.x * 2.0, 0)
	var lines := label.get_line_count()
	var height := label.get_line_height() * lines + maxi(0, lines - 1) * label.get_theme_constant("line_spacing")
	label.size.y = height
	return height
