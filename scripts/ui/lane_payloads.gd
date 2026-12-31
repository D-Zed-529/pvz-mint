extends Node2D
class_name MintLanePayloads

const PlantFace := preload("res://scripts/ui/plant_expression.gd")

const ATLAS := preload("res://assets/combat/lane_payloads.png")
const VARIANTS := preload("res://assets/combat/lane_payload_variants.png")
# Approved original stylized loop, 8 columns by 3 rows. Each frame tiles horizontally.
const AFTERHEAT_SHEET := preload("res://assets/combat/pepper_afterheat_loop.png")
const AFTERHEAT_FRAME := Vector2(320.0, 104.0)
const AFTERHEAT_COLUMNS := 8
const AFTERHEAT_FRAMES := 24
const AFTERHEAT_STEP_MS := 60.0
const AFTERHEAT_TILES := 3
const EMBER_ATLAS := preload("res://assets/combat/afterheat_turf.png")
const MELON := preload("res://assets/effects/melon_meteor.png")
const MELON_BREAK := preload("res://assets/combat/melon_impact_pieces.png")
const FLAKE := preload("res://assets/effects/status_snowflake.png")
const REGIONS := [Rect2(15, 239, 571, 260), Rect2(635, 285, 605, 220),
	Rect2(24, 931, 568, 114), Rect2(636, 836, 600, 210)]
const VARIANT_REGIONS := [Rect2(46, 346, 539, 135), Rect2(736, 264, 391, 221),
	Rect2(52, 931, 533, 123), Rect2(695, 831, 484, 228)]
const EMBER_REGIONS := [Rect2(626, 689, 140, 120), Rect2(968, 690, 199, 122)]
const ROW_MS := 850.0
const METEOR_MS := 800.0
const MELON_CONTACT := 0.166
const MELON_TRAILS := [Vector2(-51, -4), Vector2(35, -2), Vector2(-27, -15), Vector2(13, -12), Vector2(-45, 5)]
const CRESTS := [0.99, 0.79, 1.03, 0.88, 1.04]
const ROW_GAP := [0.0, -2.0, 2.5, -3.5, 0.0]

var projection: MintLawnProjection
var fire_rows: Dictionary
var sweeps: Array[Dictionary] = []
var meteors: Array[Dictionary] = []
var atlas: Array[AtlasTexture] = []
var variants: Array[AtlasTexture] = []
var embers: Array[AtlasTexture] = []
var afterheat_frames: Array[AtlasTexture] = []
var flight: AtlasTexture
var melon_pieces: Array[AtlasTexture] = []
var impact_layer := Node2D.new()
var ice_chip: AtlasTexture
var clock := -1.0
var fire_was_live := false

func _ready() -> void:
	for region: Rect2 in REGIONS: atlas.append(_piece(ATLAS, region))
	for region: Rect2 in VARIANT_REGIONS: variants.append(_piece(VARIANTS, region))
	for region: Rect2 in EMBER_REGIONS: embers.append(_piece(EMBER_ATLAS, region))
	for frame in AFTERHEAT_FRAMES:
		var index := Vector2(frame % AFTERHEAT_COLUMNS, floori(float(frame) / AFTERHEAT_COLUMNS))
		afterheat_frames.append(_piece(AFTERHEAT_SHEET, Rect2(index * AFTERHEAT_FRAME, AFTERHEAT_FRAME)))
	ice_chip = _piece(MintProjectileEffects.ICE_CRACK, MintProjectileEffects.ICE_BREAK[1])
	flight = _piece(MELON, Rect2(20, 25, 1199, 1145))
	for region: Rect2 in [Rect2(60, 94, 801, 527), Rect2(1123, 199, 293, 310), Rect2(1797, 265, 172, 195)]:
		melon_pieces.append(_piece(MELON_BREAK, region))
	impact_layer.z_as_relative = false
	impact_layer.z_index = 75
	add_child(impact_layer)
	impact_layer.draw.connect(_draw_impact)

func _piece(texture: Texture2D, region: Rect2) -> AtlasTexture:
	var piece := AtlasTexture.new()
	piece.atlas = texture
	piece.region = region
	piece.filter_clip = true
	return piece

func sweep(cell: Vector2i, rows: Array[int], cold: bool, at: float) -> void:
	var source := projection.lawn.cell_rect(cell).get_center()
	var body: Texture2D = get_node("/root/Library").plant_art("jalapeno_calm" if cold else "jalapeno")
	var pepper := PlantFace.release(impact_layer,"jalapeno_calm" if cold else "jalapeno",body)
	var cue := {"at": at, "x": projection.point(source).x, "row": cell.y, "rows": rows, "cold": cold, "body": body, "pepper":pepper}
	sweeps.append(cue)
	_pepper_face(cue,0.0)
	sync(at)
	queue_redraw()
	impact_layer.queue_redraw()

func meteor(cell: Vector2i, area: Rect2, at: float) -> void:
	var tile := projection.lawn.cell_rect(cell)
	var ground := projection.point(Vector2(tile.get_center().x, tile.end.y - 23.0))
	meteors.append({"at": at, "ground": ground, "area": projection.area(area)})
	sync(at)
	queue_redraw()
	impact_layer.queue_redraw()

func sync(time: float) -> void:
	if time == clock: return
	clock = time
	var live_fire := not fire_rows.is_empty()
	if live_fire or fire_was_live or not sweeps.is_empty() or not meteors.is_empty(): queue_redraw()
	if not meteors.is_empty() or not sweeps.is_empty(): impact_layer.queue_redraw()
	fire_was_live = live_fire
	for cue in sweeps:
		if cue.has("pepper"): _pepper_face(cue,(clock-float(cue.at))/ROW_MS)
	while not sweeps.is_empty() and clock - sweeps.front().at >= ROW_MS: sweeps.pop_front()
	while not meteors.is_empty() and clock - meteors.front().at >= METEOR_MS: meteors.pop_front()

func _draw() -> void:
	for row: int in fire_rows:
		_afterheat(row, float(fire_rows[row]) - clock)
	for cue in sweeps:
		var age := (clock - float(cue.at)) / ROW_MS
		for row: int in cue.rows: _sweep_row(row, cue, age)
	for cue in meteors:
		var phase := (clock - float(cue.at)) / METEOR_MS
		var tint := Color(1.0, 0.74, 0.39, 0.79 * (1.0 - smoothstep(0.26, 0.88, phase)))
		_footprint(cue.area, tint)
		_impact_ring(cue.ground, phase)

func _row_ground(row: int) -> Vector2:
	var cell := projection.lawn.cell_rect(Vector2i(0, row))
	return projection.point(Vector2(cell.position.x, cell.end.y - 12.0))

func afterheat_ribbon(row: int, remaining: float) -> Dictionary:
	var fade := smoothstep(0.0, 630.0, remaining)
	if fade <= 0.0: return {}
	var origin := _row_ground(row)
	# A logical clock keeps the frame fixed on pause and repeatable on resume.
	# Offset different rows; all three sections of the same row stay in phase.
	var frame := posmod(floori(clock / AFTERHEAT_STEP_MS) + row * 5, AFTERHEAT_FRAMES)
	var height := 76.0 * lerpf(0.72, 1.0, fade)
	var width := MintLawnProjection.SCREEN_RECT.size.x - 2.0
	var rect := Rect2(origin.x + 1.0, origin.y + 8.0 - height, width, height)
	return {"area": rect, "alpha": fade * 0.94, "frame": frame}

func afterheat_sections(area: Rect2) -> Array[Rect2]:
	var sections: Array[Rect2] = []
	var width := area.size.x / AFTERHEAT_TILES
	for index in AFTERHEAT_TILES:
		sections.append(Rect2(area.position + Vector2(width * index, 0.0), Vector2(width, area.size.y)))
	return sections

func _afterheat(row: int, remaining: float) -> void:
	var ribbon := afterheat_ribbon(row, remaining)
	if ribbon.is_empty(): return
	# Each crop has filter_clip and all sections use one frame, so neither
	# neighboring atlas frames nor seams can cut through the burning base.
	var frame: AtlasTexture = afterheat_frames[ribbon.frame]
	var ink := Color(1.0, 1.0, 1.0, ribbon.alpha)
	for section in afterheat_sections(ribbon.area):
		draw_texture_rect(frame, section, false, ink)

# Damage/freeze resolves the whole row in one tick. Mark its limits now,
# below actors; the moving crests are a wake, not a delayed hit test.
func _row_limits(origin: Vector2, span: float, cold: bool, age: float) -> void:
	var alpha := 1.0 - smoothstep(0.09, 0.27, age)
	if alpha <= 0.0: return
	var chip := ice_chip if cold else embers[0]
	var tint := Color(0.62, 0.96, 1.0, alpha) if cold else Color(1.0, 0.80, 0.32, alpha)
	var rim := Color(0.06, 0.29, 0.48, alpha * 0.86) if cold else Color(0.66, 0.16, 0.04, alpha * 0.86)
	for side: float in [-1.0, 1.0]:
		var toe := origin + Vector2(9.0 if side < 0.0 else span - 9.0, -2.0)
		var tip := toe + Vector2(0.0, -11.0)
		var mark := PackedVector2Array([tip, toe, toe - Vector2(side * 20.0, 0.0)])
		draw_polyline(mark, rim, 4.5, true)
		draw_polyline(mark, tint, 2.0, true)
		_stamp(self, chip, tip, 13.0, Vector2(0.5, 0.5), alpha, side < 0.0)

func _sweep_row(row: int, cue: Dictionary, age: float) -> void:
	var cold: bool = cue.cold
	var origin := _row_ground(row)
	var span := MintLawnProjection.SCREEN_RECT.size.x
	_row_limits(origin, span, cold, age)
	for index in CRESTS.size():
		var x := origin.x + (float(index) + 0.5) * span / CRESTS.size() + float(ROW_GAP[index]) + sin(row * 3.1 + index * 1.7) * 8.0
		var to_right: bool = x >= cue.x
		var delay := absf(x - float(cue.x)) / span * 0.19 + absf(row - int(cue.row)) * 0.026
		var local := age - delay
		if local < 0.0: continue
		var up := smoothstep(0.0, 0.21 - float(index % 3) * 0.016, local)
		var down := 1.0 - smoothstep(0.37 if cold else 0.31, 0.82, local)
		var alpha := up * down * (1.0 - smoothstep(0.77, 1.0, age))
		var crest := (index + row * 2) % 5
		var width := span / float(CRESTS.size()) * float(CRESTS[crest]) * lerpf(0.66, 1.12, up)
		var drift := sin(up * PI) * (4.0 if to_right else -4.0)
		var bottom := origin.y + float((index * 3 + row) % 8) - (6.0 if cold else 1.0)
		var variant := 2 if cold else 0
		var texture := atlas[1 if cold else 0]
		if crest == 0 or crest == 3: texture = variants[variant]
		elif crest == 1: texture = variants[variant + 1]
		if crest == 1: width *= 0.84
		width = minf(width, 2.0 * minf(x + drift - origin.x, origin.x + span - x - drift) + 5.0)
		_stamp(self, texture, Vector2(x + drift, bottom - (1.0 - down) * 4.0), width,
			Vector2(0.5, 0.90), alpha * (0.88 if row != cue.row else 1.0), not to_right)
		if cold:
			_stamp(self, FLAKE, Vector2(x + sin(local * 6.0 + index) * 12.0, bottom - 21.0 - local * 31.0),
				10.0 + float((index * 7 + row) % 5) * 1.3, Vector2(0.5, 0.5), alpha * 0.77)
		else:
			for ember in 2:
				var lift := smoothstep(0.08 + 0.09 * ember, 0.63, local)
				var flare := smoothstep(0.0, 0.30, lift) * (1.0 - smoothstep(0.62, 1.0, lift))
				var spark := Vector2(x + (18.0 + 14.0 * ember) * lift * (1.0 if to_right else -1.0),
					bottom - 17.0 - (23.0 + 15.0 * ember) * lift - 6.0 * sin(PI * lift))
				if spark.x < origin.x + 5.0 or spark.x > origin.x + span - 5.0: continue
				_stamp(self, embers[(index + ember) % 2], spark, lerpf(9.0 - 2.0 * ember, 4.0, lift),
					Vector2(0.5, 0.5), flare * down * (0.92 - ember * 0.16), not to_right, local * 3.5)

func _footprint(area: Rect2, tint: Color) -> void:
	var inset := area.grow(-2.0)
	draw_rect(inset, Color(tint, tint.a * 0.085))
	var top_right := Vector2(inset.end.x, inset.position.y)
	var bottom_left := Vector2(inset.position.x, inset.end.y)
	for mark in [[inset.position, Vector2.ONE], [top_right, Vector2(-1, 1)],
		[inset.end, -Vector2.ONE], [bottom_left, Vector2(1, -1)]]:
		var point: Vector2 = mark[0]
		var direction: Vector2 = mark[1]
		var corner := PackedVector2Array([point + Vector2(22.0 * direction.x, 0), point, point + Vector2(0, 16.0 * direction.y)])
		draw_polyline(corner, Color(0.30, 0.19, 0.12, tint.a * 0.55), 4.0, true)
		draw_polyline(corner, tint, 1.7, true)

func _impact_ring(at: Vector2, age: float) -> void:
	var alpha := smoothstep(0.05, 0.16, age) * (1.0 - smoothstep(0.26, 0.60, age))
	if alpha <= 0.0: return
	var field := projection.area(projection.lawn.rect).grow(-4.0)
	var radius := lerpf(14.0, 92.0, smoothstep(0.06, 0.56, age))
	var points: PackedVector2Array = []
	var previous := at + Vector2(radius, 0)
	for i in range(1, 33):
		var direction := Vector2.from_angle(TAU * i / 32.0)
		var next := at + direction * Vector2(radius, radius * 0.33)
		if field.has_point(previous) and field.has_point(next):
			points.append(previous)
			points.append(next)
		previous = next
	if not points.is_empty():
		draw_multiline(points, Color(0.64, 0.34, 0.19, alpha * 0.44), 7.0, true)
		draw_multiline(points, Color(1.0, 0.82, 0.47, alpha * 0.80), 2.5, true)

func _pepper_face(cue: Dictionary, phase: float) -> void:
	var sprite: Sprite2D = cue.pepper
	if phase >= 0.31:
		sprite.hide()
		sprite.queue_free()
		cue.erase("pepper")
		return
	var foot := Vector2(cue.x, _row_ground(cue.row).y + 6.0)
	var land := smoothstep(0.0, 0.094, phase)
	var spring := smoothstep(0.094, 0.216, phase)
	var release := smoothstep(0.20, 0.31, phase)
	var body: Texture2D = cue.body
	var height := minf(82.0 - 16.0 * land + 28.0 * spring, foot.y - 84.0) * (1.0 - release * 0.62)
	var tint := 1.0 - smoothstep(0.24, 0.31, phase)
	var pivot := foot - Vector2(0, minf(14.0 * (1.0 - land), maxf(0.0, foot.y - height - 82.0)))
	sprite.position = pivot
	sprite.rotation = -0.16 * land + 0.29 * spring
	sprite.scale = Vector2.ONE * height / body.get_height()
	sprite.modulate.a = tint
	PlantFace.squeeze(sprite,land*(1.0-spring))

func _pepper_burst(cue: Dictionary, phase: float) -> void:
	if phase >= 0.43: return
	var foot := Vector2(cue.x, _row_ground(cue.row).y + 6.0)
	var burst := smoothstep(0.09, 0.29, phase)
	var fade := 1.0 - smoothstep(0.25, 0.43, phase)
	var edge := projection.area(projection.lawn.rect)
	for side in [-1.0, 1.0]:
		var room := edge.end.x - foot.x if side > 0.0 else foot.x - edge.position.x
		var front := foot + Vector2(side * burst * minf(35.0, maxf(0.0, room - 51.0)), -2.0)
		_stamp(impact_layer, variants[3 if cue.cold else 1], front, 32.0 + 69.0 * burst,
			Vector2(0.5, 0.91), burst * fade, side < 0.0)
		for i in 3:
			var drift := smoothstep(0.06 + i * 0.04, 0.41, phase)
			var fleck := foot + Vector2(side * (10.0 + drift * minf(26 + i * 18, room - 16.0)), -21.0 - (35.0 + i * 7.0) * sin(drift * PI))
			_stamp(impact_layer, FLAKE if cue.cold else embers[i % 2], fleck, 11.0 - drift * 4.0,
				Vector2(0.5, 0.5), sin(drift * PI) * fade, false, side * drift * PI)

func _draw_impact() -> void:
	for cue in sweeps:
		var phase := (clock - float(cue.at)) / ROW_MS
		_pepper_burst(cue, phase)
		if cue.cold:
			for row: int in cue.rows: _cold_edge(row, cue, phase)
	for cue in meteors:
		var age := (clock - float(cue.at)) / METEOR_MS
		var at: Vector2 = cue.ground
		if age < MELON_CONTACT:
			var contact := pow(clampf(age / MELON_CONTACT, 0.0, 1.0), 1.65)
			var lift := minf(82.0, maxf(10.0, at.y - 151.0))
			var air := at + Vector2(-52.0, -lift) * (1.0 - contact)
			var room := (air.y - 81.0) * flight.get_width() / (0.82 * flight.get_height())
			_stamp(impact_layer, flight, air, minf(lerpf(67.0, 117.0, contact), room),
				Vector2(0.75, 0.82), (1.0 - smoothstep(0.86, 1.0, contact)) * lerpf(0.79, 1.0, contact))
		var onset := smoothstep(0.055, 0.26, age)
		var fade := 1.0 - smoothstep(0.42, 0.94, age)
		var lawn := projection.area(projection.lawn.rect)
		var edge := minf(at.x - lawn.position.x, lawn.end.x - at.x)
		var width := minf(172.0, 2.0 * edge + 22.0) * lerpf(0.57, 1.0, onset)
		_stamp(impact_layer, atlas[3], at + Vector2(0, -onset * 4.0), width, Vector2(0.5, 0.85), onset * fade * 0.82)
		_melon_break(at, age, edge)

func _cold_edge(row: int, cue: Dictionary, phase: float) -> void:
	var lawn := projection.area(projection.lawn.rect)
	var floor_y := _row_ground(row).y
	for edge: float in [-1.0, 1.0]:
		for index in 3:
			var border := lawn.end.x if edge > 0.0 else lawn.position.x
			# End each gust in the verge, rather than painting crystals on the walnut faces.
			var x := border - edge * ((14.0 + index * 4.0) if edge > 0.0 else (38.0 + index * 23.0))
			var delay := absf(x - float(cue.x)) / lawn.size.x * 0.19 + absf(row - int(cue.row)) * 0.026 + index * 0.035
			var t := clampf((phase - delay - 0.16) / 0.57, 0.0, 1.0)
			if t <= 0.0 or t >= 1.0: continue
			var puff := smoothstep(0.0, 0.21, t) * (1.0 - smoothstep(0.59, 1.0, t))
			var reach := 7.0 if edge > 0.0 else 22.0
			var at := Vector2(x + edge * t * reach, floor_y - 17.0 - sin(t * PI * 0.81) * (29.0 + index * 8.0 + row * 1.6))
			var shard: Texture2D = ice_chip if index != 1 else FLAKE
			_stamp(impact_layer, shard, at, lerpf(14.0 - index * 2.0, 5.0, t),
				Vector2(0.5, 0.5), puff * (0.90 if index != 1 else 0.68), edge < 0.0, -edge * (0.30 + t * 1.4))

func _melon_break(at: Vector2, age: float, edge: float) -> void:
	var hit := clampf((age - 0.139) / 0.42, 0.0, 1.0)
	if hit <= 0.0 or hit >= 1.0: return
	var burst := 1.0 - pow(1.0 - hit, 3.0)
	var split_width := minf(94.0, edge * 1.8) * lerpf(0.58, 1.0, burst)
	_stamp(impact_layer, melon_pieces[0], at + Vector2(0, -5.0 - 4.0 * burst), split_width,
		Vector2(0.5, 0.77), smoothstep(0.0, 0.09, hit) * (1.0 - smoothstep(0.19, 0.57, hit)))
	var field := projection.area(projection.lawn.rect).grow(-8.0)
	for i in MELON_TRAILS.size():
		var arc := clampf((hit - i * 0.035) / (1.0 - i * 0.035), 0.0, 1.0)
		if arc <= 0.0: continue
		var drift: Vector2 = MELON_TRAILS[i]
		var lift := (24.0 + i * 3.5) * 4.0 * arc * (1.0 - arc)
		var point := at + Vector2(drift.x * (1.0 - (1.0 - arc) * (1.0 - arc)), drift.y * arc - lift)
		if not field.has_point(point): continue
		var size := 18.0 - i * 0.9 if i < 2 else 8.0 - (i - 2) * 0.9
		_stamp(impact_layer, melon_pieces[1 if i < 2 else 2], point, size,
			Vector2(0.5, 0.55), 1.0 - smoothstep(0.56, 1.0, arc), i % 2 != 0, arc * (3.0 if i % 2 == 0 else -2.4))

func _stamp(target: CanvasItem, texture: Texture2D, at: Vector2, width: float, anchor: Vector2, alpha: float, flip := false, rotation := 0.0) -> void:
	if alpha <= 0.0 or width <= 0.0: return
	var size := texture.get_size() * (width / texture.get_width())
	target.draw_set_transform(at, rotation, Vector2(-1 if flip else 1, 1))
	target.draw_texture_rect(texture, Rect2(-size * anchor, size), false, Color(1, 1, 1, alpha))
	target.draw_set_transform(Vector2.ZERO)
