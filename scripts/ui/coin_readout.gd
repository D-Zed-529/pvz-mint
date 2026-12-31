extends Control
class_name MintCoinReadout

const Kit := preload("res://scripts/ui/field_kit.gd")
const CurrencyDelta := preload("res://scripts/ui/currency_delta.gd")

const SHEET := preload("res://assets/combat/orchard_wallet.svg")
const TOKEN := preload("res://assets/combat/orchard_token.tres")
const RECEIPT := preload("res://assets/ui/coin_receipt.svg")
const FACE := Vector2.ZERO
const DOCK := Vector2(24, 23)
const TAB := Rect2(-11, -24, 36, 20)
const FLIGHT_MS := 432.0
const RECEIPT_MS := 760.0
const BUNDLE_LIMIT := 6

var base: TextureRect
var emblem: TextureRect
var total: Label
var panel: TextureRect
var receipt: Label
var flights: Array[Dictionary] = []
var receipt_at := -INF
var direct_deltas: Array[Dictionary] = []
var delta_fx := CurrencyDelta.new()
var empty_roll_at := -INF
var shown := 0.0
var shown_label := -1
var last_clock := 0.0

func _ink(box: Rect2) -> AtlasTexture:
	var tex := AtlasTexture.new()
	tex.atlas = SHEET
	tex.region = Rect2(box.position * 3, box.size * 3)
	tex.filter_clip = true
	return tex

func build(balance: int, now: float) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := Rect2(FACE, Vector2(120, 46))
	base = MintBattleMaterials.picture(self, _ink(box), box)
	base.name = "Field_coin"
	emblem = MintBattleMaterials.picture(self, TOKEN, Rect2(DOCK - Vector2(16, 16), Vector2(32, 32)))
	emblem.pivot_offset = emblem.size * 0.5
	total = MintBattleMaterials.label(self, Rect2(45, 6, 64, 32), 20, Color("#ffeb9c"), HORIZONTAL_ALIGNMENT_CENTER)
	total.add_theme_constant_override("outline_size", 2)
	panel = Kit.plate(self, "receipt", TAB.position)
	panel.size = TAB.size
	panel.stretch_mode = TextureRect.STRETCH_SCALE
	receipt = MintBattleMaterials.label(panel, Rect2(1, 0, 34, 20), 10, Color("#ffdf94"), HORIZONTAL_ALIGNMENT_CENTER)
	receipt.add_theme_constant_override("outline_size", 2)
	panel.hide()
	delta_fx.lanes = [Vector2.ZERO, Vector2(0, -20), Vector2(0, -40)]
	delta_fx.max_width = 36.0
	delta_fx.name = "BattleCoinDeltas"
	add_child(delta_fx)
	shown = balance
	last_clock = now
	_set_amount(balance)

func record_delta(amount: int) -> void:
	if amount != 0: direct_deltas.append({"amount": amount, "quiet": false})

func mark_defeat_delta(amount: int) -> void:
	# The model has already committed this precise gain via coins_changed.
	# Keep the same queue, but don't advertise routine defeats as pickups.
	if not direct_deltas.is_empty() and direct_deltas.back().amount == amount:
		direct_deltas.back().quiet = true

func credit(amount: int, origin: Vector2, now: float) -> void:
	if amount <= 0: return
	# The economy mutates first, then emits a flight cue synchronously. Only that
	# corresponding event waits for landing; unrelated spends still show immediately.
	var track: bool = not direct_deltas.is_empty() and not direct_deltas.back().quiet and direct_deltas.back().amount == amount
	if track: direct_deltas.pop_back()
	if flights.size() >= BUNDLE_LIMIT:
		# Bundle artwork, never the signed feedback for each actual mutation.
		flights.back().amount += amount
		if track: flights.back().deltas.append(amount)
		return
	# Clip in the same canvas as the drop, before undoing the compact wallet scale.
	var bounds := get_viewport_rect().size
	var start := get_global_transform().affine_inverse() * origin.clamp(Vector2(17, 90), bounds - Vector2(17, 20))
	var image := MintBattleMaterials.picture(self, TOKEN, Rect2(start - Vector2(12, 12), Vector2(24, 24)))
	image.pivot_offset = image.size * 0.5
	image.name = "CoinFlight"
	image.z_index = -1
	flights.append({"icon": image, "start": start, "at": now, "amount": amount,
		"deltas": [amount] if track else []})

func _burst(amount: int, quiet := false) -> void:
	delta_fx.burst(amount, Vector2(7, -3), CurrencyDelta.GOLD, 0.63 if quiet else 0.88)

func acknowledge_empty_roll(now: float) -> void:
	# A real item was used, but no coin should fly or enter the balance.
	empty_roll_at = now

func present(balance: int, now: float, finished: bool) -> void:
	var pending := 0
	var arrived: Array[Dictionary] = []
	for i in range(flights.size() - 1, -1, -1):
		var flight := flights[i]
		var age := now - float(flight.at)
		if age >= FLIGHT_MS or finished:
			arrived.push_front(flight)
			flight.icon.queue_free()
			flights.remove_at(i)
		else:
			pending += int(flight.amount)
			_place_flight(flight, age / FLIGHT_MS)
	for flight in arrived:
		for amount: int in flight.deltas:
			_burst(amount)
		receipt_at = now
		empty_roll_at = -INF
	for entry in direct_deltas:
		var amount: int = entry.amount
		_burst(amount, entry.quiet)
		if amount > 0 and not entry.quiet:
			receipt_at = now
			empty_roll_at = -INF
	direct_deltas.clear()
	var delta := maxf(0.0, (now - last_clock) * 0.001)
	last_clock = now
	var target := maxi(0, balance - pending)
	shown = float(target) if finished else move_toward(shown, target, maxf(23.0, absf(shown - target) * 13.0) * delta)
	_set_amount(roundi(shown))
	var bump := (1.0 - smoothstep(0.0, 180.0, now - receipt_at)) * 0.22
	emblem.scale = Vector2.ONE * (1.0 + bump)
	emblem.modulate = Color.WHITE.lerp(Color("#ffffd4"), bump * 2.8)
	# Preserve the special zero-luck item acknowledgement. It is not a delta.
	var empty_age := now - empty_roll_at
	panel.visible = empty_age < RECEIPT_MS
	if panel.visible:
		Kit.count_text(receipt, "0 金币", 10)
		panel.modulate.a = 1.0 - smoothstep(465.0, RECEIPT_MS, empty_age)

func _place_flight(flight: Dictionary, phase: float) -> void:
	var image: TextureRect = flight.icon
	var start: Vector2 = flight.start
	var sweep := clampf((DOCK.x - start.x) * 0.24, -92.0, 60.0)
	var lift := minf(70.0, 30.0 + absf(start.y - DOCK.y) * 0.14)
	var outward := Vector2(start.x + sweep, start.y - lift)
	var inward := DOCK + Vector2(-40.0, -107.0)
	# Approach from the lawn side, away from the spade and the right edge.
	if start.x > DOCK.x - 95.0:
		outward.x = minf(start.x - 39.0, DOCK.x - 30.0)
	var point := start.bezier_interpolate(outward, inward, DOCK, phase)
	var shrink := lerpf(1.07, 0.57, smoothstep(0.3, 1.0, phase))
	var turn := lerpf(0.14, TAU + 0.14, phase)
	image.scale = Vector2(0.53 + absf(cos(turn)) * 0.47, 1.0) * shrink
	image.rotation = 0.18 * sin(turn)
	image.position = point - image.pivot_offset
	image.modulate.a = 1.0 - smoothstep(0.71, 0.95, phase)

func _set_amount(amount: int) -> void:
	if shown_label == amount: return
	shown_label = amount
	Kit.count_text(total, str(amount), 20)
