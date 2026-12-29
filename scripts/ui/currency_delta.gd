extends Control
## Signed currency feedback lives near the actual counter, separate from count-up.
## All amounts get a lane of their own, including credits that land on one tick.
const GOLD := Color("#ffe58f")
const SUN := Color("#d8ffab")
const LIFETIME := 0.58
const LANE_GAP := 0.44

var rise := 13.0
var points := 15
var max_width := 0.0
var lanes: Array[Vector2] = [Vector2.ZERO, Vector2(33, -17), Vector2(-33, -17)]
var clock := 0.0
var _next: Array[float] = []
var _bursts: Array[Dictionary] = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 6
	set_process(not _bursts.is_empty())

func burst(amount: int, origin: Vector2, tint: Color, opacity := 0.98) -> void:
	if amount == 0: return
	if _next.size() != lanes.size():
		_next.resize(lanes.size())
	var lane := 0
	for i in _next.size():
		if _next[i] <= clock:
			lane = i
			break
		if _next[i] < _next[lane]:
			lane = i
	var start := maxf(clock, _next[lane])
	_next[lane] = start + LANE_GAP
	# The small outline keeps pale numerals legible over both turf and wood.
	var cap := MintBattleMaterials.label(self, Rect2(), points,
		tint if amount > 0 else tint.lerp(Color("#b9a68a"), 0.34), HORIZONTAL_ALIGNMENT_CENTER)
	cap.text = ("+%d" if amount > 0 else "%d") % amount
	cap.name = "CurrencyDelta"
	cap.set_meta("amount", amount)
	cap.add_theme_constant_override("outline_size", 3)
	cap.add_theme_color_override("font_outline_color", Color("#1b140df2"))
	var ink := cap.get_theme_font("font").get_string_size(cap.text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	cap.size = Vector2(ceilf(ink) + 6.0, cap.get_line_height() + 2.0)
	var width := cap.size.x
	if max_width > 0.0 and width > max_width:
		cap.scale.x = max_width / width
		width = max_width
	var anchor := origin + lanes[lane] - Vector2(width * 0.5, cap.size.y)
	cap.position = anchor
	cap.modulate.a = 0.0
	_bursts.append({"label": cap, "start": start, "anchor": anchor, "opacity": opacity})
	set_process(true)

## Useful when the page is about to leave: the last queued award must still show.
func remaining() -> float:
	var seconds := 0.0
	for item in _bursts:
		seconds = maxf(seconds, float(item.start) + LIFETIME - clock)
	return seconds

func _process(delta: float) -> void:
	clock += delta
	for i in range(_bursts.size() - 1, -1, -1):
		var item: Dictionary = _bursts[i]
		var cap: Label = item.label
		var life := clock - float(item.start)
		if life < 0.0: continue
		if life >= LIFETIME:
			cap.queue_free()
			_bursts.remove_at(i)
			continue
		var fraction := life / LIFETIME
		var anchor: Vector2 = item.anchor
		cap.position = anchor - Vector2(0.0, rise * (1.0 - pow(1.0 - fraction, 1.5)))
		cap.modulate.a = float(item.opacity) * smoothstep(0.0, 0.10, fraction) * (1.0 - smoothstep(0.36, 1.0, fraction))
	if _bursts.is_empty():
		set_process(false)
