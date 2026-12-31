extends Node2D
## Visual-only crack following actual watermelon_landed. Debris never applies damage.
const LobPath := preload("res://scripts/ui/lob_path.gd")
const FRUIT_SPAN := 46.8
const PALETTE := preload("res://scripts/ui/melon_element_art.gd")
const PIECES := preload("res://assets/combat/watermelon_crack_atlas.png")
const MAX_EVENTS := 20
const END_MS := 650.0
const SEEDED_AIM := [Vector2(-0.94, -0.23), Vector2(0.89, -0.35),
	Vector2(-0.73, 0.57), Vector2(0.80, 0.61), Vector2(-0.13, -0.88),
	Vector2(0.39, 0.84), Vector2(0.56, -0.74), Vector2(-0.48, 0.76)]

var events: Array[Dictionary] = []
static var parts: Array[ImageTexture] = []
static var variants: Dictionary = {}
const PIECE_PREFILTER := [96, 96, 64, 32, 48, 48, 48]
var floor_ink := Node2D.new()
var clock := -1.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if parts.is_empty():
		var atlas := PIECES.get_image()
		for index in PIECE_PREFILTER.size():
			# Isolate a tile before any resampling or mip generation. Tiny,
			# rotating seeds cannot pick up either a neighboring region or
			# the high-frequency glitter of a 256 px painted edge.
			var cell := Vector2i(index % 4, index / 4) * 256
			var tile := atlas.get_region(Rect2i(cell, Vector2i(256, 256)))
			tile.fix_alpha_edges()
			var span: int = PIECE_PREFILTER[index]
			tile.resize(span, span, Image.INTERPOLATE_LANCZOS)
			tile.fix_alpha_edges()
			tile.generate_mipmaps()
			parts.append(ImageTexture.create_from_image(tile))
	floor_ink.z_as_relative = false
	floor_ink.z_index = 7
	add_child(floor_ink)
	floor_ink.draw.connect(_draw_floor)

func _part(index: int, element: String) -> Texture2D:
	if element != "ice" and element != "fire": return parts[index]
	var key := "%s:%d" % [element, index]
	if not variants.has(key):
		var image := parts[index].get_image()
		variants[key] = PALETTE.grade(image, element)
	return variants[key]

func burst(contact: Vector2, ground: Vector2, footprint: Rect2, tile: Vector2, now: float, element := "normal", miss: LobPath = null) -> void:
	_start({"at": now, "contact": contact, "ground": ground, "area": footprint, "tile": tile, "element": element}, miss)

func thud(contact: Vector2, ground: Vector2, now: float, color: String, miss: LobPath = null) -> void:
	_start({"at": now, "contact": contact, "ground": ground, "element": color, "solid": true}, miss)

func _start(event: Dictionary, miss: LobPath) -> void:
	if events.size() >= MAX_EVENTS: events.pop_front()
	clock = event.at
	if miss != null:
		var drop := miss.fall_ms(event.ground.y - FRUIT_SPAN * 0.35)
		event.born = clock
		event.at += drop
		event.miss = miss
		event.contact = miss.point(1.0 + drop / miss.duration_ms)
		if event.has("area"):
			event.area.position.x += event.contact.x - event.ground.x
		event.ground.x = event.contact.x
	events.append(event)
	queue_redraw()
	floor_ink.queue_redraw()

func sync(now: float) -> void:
	if now == clock: return
	clock = now
	if events.is_empty(): return
	for i in range(events.size() - 1, -1, -1):
		if clock - float(events[i].at) >= END_MS: events.remove_at(i)
	queue_redraw()
	floor_ink.queue_redraw()

func _draw() -> void:
	for e in events:
		var age := clock - float(e.at)
		if age < 0.0:
			var path: LobPath = e.miss
			var phase := 1.0 + (clock - float(e.born)) / path.duration_ms
			_stamp(PALETTE.fruit(e.element), path.point(phase), FRUIT_SPAN, -1.7 * phase, 1.0)
			continue
		if e.get("solid", false):
			_metal_hit(e, age)
			continue
		_halves(e, age)
		_fruit_shards(e, age)
		_juice_threads(e, age)
		if e.element == "fire" and age < 470.0:
			var phase := clampf(age / 470.0, 0.0, 1.0)
			var center: Vector2 = e.ground
			var floor_rect: Rect2 = e.area
			for i in 6:
				var direction: Vector2 = SEEDED_AIM[i]
				var pt := _in_field(center + direction * lerpf(9.0, 47.0, phase), floor_rect)
				pt.y -= sin(phase * PI) * float(6 + i * 2)
				PALETTE.flame(self, pt, (0.8 + float(i % 3) * 0.17) * (1.0 - phase * 0.45), direction.x * phase * 0.6, (1.0 - phase) * 0.85)

func _metal_hit(e: Dictionary, age: float) -> void:
	var t := clampf(age / 195.0, 0.0, 1.0)
	if t >= 1.0: return
	var hue := Color("#ffe0a0")
	if e.element == "normal": hue = Color("#dbd09e")
	if e.element == "ice": hue = Color("#beeaff")
	elif e.element == "fire": hue = Color("#ff9c59")
	var center: Vector2 = e.contact
	for i in 5:
		var angle := -2.85 + float(i) * 0.64
		var direction := Vector2.from_angle(angle)
		var distance := lerpf(4.0, 22.0 + float(i % 2) * 4.0, sqrt(t))
		var end := center + direction * distance
		end.y += 10.0 * t * t
		draw_line(end - direction * lerpf(9.0, 2.0, t), end, Color(hue, (1.0 - t) * 0.95), lerpf(2.6, 0.7, t), true)
	if e.element == "fire":
		PALETTE.flame(self, center, 0.95, 0.08, 1.0 - t)
	elif e.element == "ice":
		draw_arc(center, lerpf(5.0, 15.0, t), -PI * 0.9, -PI * 0.1, 15, Color(hue, (1.0 - t) * 0.58), 1.5, true)

func _halves(e: Dictionary, age: float) -> void:
	# Show an actual fissure immediately at the damage tick, then let each
	# painted half travel and rotate independently before it reaches the turf.
	var t := clampf(age / 322.0, 0.0, 1.0)
	if t >= 1.0: return
	var origin: Vector2 = e.contact
	var ground: Vector2 = e.ground
	var field: Rect2 = e.area
	var separation := 1.0 - pow(1.0 - t, 2.3)
	var alpha := 1.0 - smoothstep(0.60, 1.0, t)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var reach := minf(float(e.tile.x) * (0.32 if i == 0 else 0.42), 39.0)
		var end := _in_field(ground + Vector2(side * (16.0 + reach), -7.0 + float(i) * 6.0), field)
		var motion := Vector2(lerpf(origin.x + side * 8.2, end.x, separation),
			lerpf(origin.y, end.y, t * t) - 16.0 * sin(t * PI))
		var angle := side * (0.03 + separation * (0.74 if i == 0 else 0.96))
		_stamp(_part(i, e.element), motion, lerpf(39.0, 33.0, t), angle, alpha)

func _fruit_shards(e: Dictionary, age: float) -> void:
	var tile: Vector2 = e.tile
	var field: Rect2 = e.area
	var origin: Vector2 = e.contact
	var floor: Vector2 = e.ground
	for i in 16:
		var delay := float((i * 7) % 8) * 8.0
		var life := 265.0 + float(i % 6) * 35.0
		var phase := (age - delay) / life
		if phase <= 0.0 or phase >= 1.0: continue
		var direction: Vector2 = SEEDED_AIM[i % SEEDED_AIM.size()]
		var reach := 0.48 + float((i * 3) % 7) * 0.115
		var end := _in_field(floor + direction * tile * reach, field)
		var ease := 1.0 - pow(1.0 - phase, 1.58)
		var lift := (15.0 + 5.0 * float(i % 6)) * 4.0 * phase * (1.0 - phase)
		var point := Vector2(lerpf(origin.x, end.x, ease), lerpf(origin.y, end.y, phase * phase) - lift)
		var art_index := 2 if i < 4 else ((4 + i % 3) if i < 10 else 3)
		var span := (19.0 - float(i % 4) * 2.3) if i < 4 else (12.5 - float(i % 4) * 1.45 if i < 10 else 7.5 - float(i % 4) * 0.78)
		var alpha := 1.0 - smoothstep(0.66, 1.0, phase)
		var spin := direction.x * phase * (2.05 + float(i % 3)) + float(i) * 0.76
		_stamp(_part(art_index, e.element), point, span * lerpf(0.98, 0.76, phase), spin, alpha,
			Color(0.62, 0.51, 0.42) if art_index == 3 and e.element == "normal" else Color.WHITE)

func _juice_threads(e: Dictionary, age: float) -> void:
	var tile: Vector2 = e.tile
	var contact: Vector2 = e.contact
	var ground: Vector2 = e.ground
	var field: Rect2 = e.area
	for i in SEEDED_AIM.size():
		var phase := (age - float(i % 3) * 10.0) / (168.0 + float(i % 4) * 17.0)
		if phase <= 0.0 or phase >= 1.0: continue
		var aim: Vector2 = SEEDED_AIM[i]
		var target := _in_field(ground + aim * tile * (0.57 + float(i % 3) * 0.15), field)
		var flight := 1.0 - pow(1.0 - phase, 2.0)
		var tip := contact.lerp(target, flight) + Vector2.UP * (30.0 * sin(PI * phase))
		var tail := contact.lerp(tip, 0.62 + 0.28 * flight) + Vector2.DOWN * (4.5 * sin(PI * phase))
		var alpha := (1.0 - smoothstep(0.23, 0.96, phase)) * 0.73
		var thread := Color("#438aba") if e.element == "ice" else (Color("#ff633a") if e.element == "fire" else Color(0.58, 0.15, 0.19))
		var bead := Color("#91dbfc") if e.element == "ice" else (Color("#ff9653") if e.element == "fire" else Color(0.93, 0.34, 0.33))
		var gleam := Color("#e7f9ff") if e.element == "ice" else (Color("#ffc77e") if e.element == "fire" else Color(0.98, 0.64, 0.57))
		draw_line(tail, tip, Color(thread, alpha), lerpf(2.7, 1.2, phase), true)
		draw_circle(tip, lerpf(3.3, 1.5, phase), Color(bead, alpha), true, -1.0, true)
		draw_circle(tip + Vector2(-0.7, -0.7), 0.86, Color(gleam, alpha), true, -1.0, true)

func _draw_floor() -> void:
	for e in events:
		var age := clock - float(e.at)
		if e.get("solid", false): continue
		var area: Rect2 = Rect2(e.area).grow(-5.0)
		var ground: Vector2 = e.ground
		var linger := clampf((age - 90.0) / 530.0, 0.0, 1.0)
		if age < 70.0 or linger >= 1.0: continue
		for i in SEEDED_AIM.size():
			var aim: Vector2 = SEEDED_AIM[i]
			var stain := _in_field(ground + aim * Vector2(17.0 + float(i % 3) * 12.0, 7.0 + float(i % 4) * 7.0), area)
			var spot := lerpf(5.0, 2.0, float(i % 4) / 3.0)
			floor_ink.draw_set_transform(stain, 0.24 * aim.x, Vector2(1.0, 0.42))
			var ink := Color("#47658b") if e.element == "ice" else (Color("#ab4725") if e.element == "fire" else Color(0.48, 0.13, 0.15))
			floor_ink.draw_circle(Vector2.ZERO, spot, Color(ink, (1.0 - linger) * 0.38), true, -1.0, true)
	floor_ink.draw_set_transform(Vector2.ZERO)

func _in_field(at: Vector2, area: Rect2) -> Vector2:
	return at.clamp(area.position + Vector2.ONE * 6.0, area.end - Vector2.ONE * 6.0)

func _stamp(texture: Texture2D, at: Vector2, span: float, rotation: float, alpha: float, tint := Color.WHITE) -> void:
	draw_set_transform(at, rotation)
	draw_texture_rect(texture, Rect2(-Vector2.ONE * span * 0.5, Vector2.ONE * span), false, Color(tint, alpha))
	draw_set_transform(Vector2.ZERO)

