extends Node2D
class_name MintPlantStrikes

const PlantFace := preload("res://scripts/ui/plant_expression.gd")

@onready var armed_mine: Texture2D = get_node("/root/Library").plant_art("potato_mine")

const SquashRig := preload("res://scripts/ui/squash_rig.gd")
const SQUASH_TURF := preload("res://assets/combat/squash_turf_stamp.png")
const SQUASH_TURF_CROP := Rect2(72, 92, 1098, 1060)
const DUST := preload("res://assets/combat/ground_strike.png")
const CHERRY := preload("res://assets/effects/cherry_blast.png")
const CHERRY_CORE := Rect2(76, 73, 1126, 1097)
const CHERRY_GROUND := preload("res://assets/combat/cherry_ground_embers.png")
const CHERRY_GROUND_REGION := Rect2(123, 480, 1934, 221)
const CHERRY_AFTERSHOCK := preload("res://assets/combat/cherry_aftershock.png")
const HEAT_ASH := preload("res://assets/combat/afterheat_turf.png")
const HEAT_ASH_REGIONS := [Rect2(626, 689, 140, 120), Rect2(968, 690, 199, 122)]
const ECHO_RIM := Rect2(24, 225, 1120, 275)
const ECHO_ASH := Rect2(1194, 292, 934, 185)
const WALNUT_BITS := preload("res://assets/combat/wallnut_offcuts.png")
const WALNUT_CROPS := [Rect2(190, 102, 626, 477), Rect2(1040, 238, 376, 306), Rect2(1664, 338, 244, 179)]
const SHELL_TIME := 355.0
const HAMMER_DUST_MS := 420.0
const MINE := preload("res://assets/effects/potato_blast.png")
const MINE_TURF := preload("res://assets/combat/mine_turf_debris.png")
const MINE_CLUTCH := [Rect2(228, 198, 504, 354), Rect2(1008, 237, 303, 255), Rect2(1625, 287, 261, 222)]
const MINE_SCATTER := [Vector3(-48, -2, 36), Vector3(46, 4, 25), Vector3(29, -19, 49),
	Vector3(-20, 9, 23), Vector3(-33, -23, 42), Vector3(21, 11, 20)]
const CHEW := preload("res://assets/combat/chomper_pressure.png")
const CHEW_JAW := Rect2(56, 174, 739, 553)
const CHEW_CONTACT := Rect2(1028, 148, 694, 562)
const CHEW_TIME := 218.0
const DUST_REGIONS := [Rect2(17, 232, 702, 276), Rect2(780, 323, 631, 171), Rect2(1483, 313, 655, 185)]
const COLORS := [Color("#dfcc77"), Color("#ffd38d"), Color("#e8c88f")]
const NEIGHBORS := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
static var cropped := {}

var projection: MintLawnProjection
var active: Array[Dictionary] = []
var pressure: Array[Dictionary] = []
var shell_chips: Array[Dictionary] = []
var hammer_marks: Array[Dictionary] = []
var clock := 0.0
var floor_layer := Node2D.new()
var pressure_layer: Node2D

func _ready() -> void:
	floor_layer.z_as_relative = false
	floor_layer.z_index = 6
	add_child(floor_layer)
	floor_layer.draw.connect(_draw_floor)

static func _crop(atlas: Texture2D, region: Rect2) -> AtlasTexture:
	var key := [atlas, region]
	if not cropped.has(key):
		var texture := AtlasTexture.new()
		texture.atlas = atlas
		texture.region = region
		texture.filter_clip = true
		cropped[key] = texture
	return cropped[key]

func play(kind: String, world_at: Vector2, areas: Array[Rect2], at: float, duration: float, echo: bool, left: bool, spent := {}) -> void:
	var style := 0 if kind == "squash" else (1 if kind == "cherry" else 2)
	var field := projection.lawn
	var all_lawn := not areas.is_empty() and areas[0].encloses(field.rect)
	var tiles := {}
	if not areas.is_empty():
		for row in field.shape.y:
			for col in field.shape.x:
				var cell := Vector2i(col, row)
				var rect := field.cell_rect(cell)
				if areas.any(func(area: Rect2) -> bool: return area.intersects(rect)):
					tiles[cell] = projection.area(rect)
	var edges: PackedVector2Array = []
	for cell: Vector2i in tiles:
		var tile: Rect2 = tiles[cell]
		var corners := [tile.position, Vector2(tile.end.x, tile.position.y), tile.end, Vector2(tile.position.x, tile.end.y)]
		for side in NEIGHBORS.size():
			if not tiles.has(cell + NEIGHBORS[side]):
				edges.append(corners[side])
				edges.append(corners[(side + 1) % 4])
	var event := {"style": style, "at": at, "duration": duration, "ground": projection.point(world_at),
		"tiles": tiles.values(), "edges": edges, "all": all_lawn, "echo": echo, "left": left, "nut": kind == "nut_blast"}
	if not spent.is_empty():
		# Only consumed plants leave a temporary body. Homing plants play
		# contact and recovery on their original skeleton without a stamp.
		var body := Sprite2D.new()
		body.texture = Library.plant_art("squash")
		body.scale = Vector2.ONE*(float(spent.height)/body.texture.get_height())
		body.self_modulate.a = 0.0
		add_child(body)
		var rig := SquashRig.new()
		body.add_child(rig)
		event.spent = spent
		spent.body = body
		spent.rig = rig
		_compress(event,0)
	if style == 2: event["mine_tips"] = _mine_tips(tiles)
	if style == 1 and not echo and not all_lawn:
		event.fruit = PlantFace.release(self,"cherry_bomb",Library.plant_art("cherry_bomb"))
		_cherry_face(event,0.0)
	active.append(event)
	clock = at
	queue_redraw()
	floor_layer.queue_redraw()

func _compress(event: Dictionary, age: float) -> void:
	var body: Sprite2D = event.spent.body
	if age >= 160:
		body.queue_free()
		event.erase("spent")
		return
	var point: Vector2 = event.spent.from
	var blend := SquashRig.contact(event.ground.x-point.x,age)
	body.position = point.lerp(event.ground,blend)-Vector2(0,event.spent.height*0.5)
	body.modulate.a = 1.0-smoothstep(52,160,age)
	event.spent.rig.land(age,event.spent.side,false)

func chew(root: Vector2, hits: Array[Vector2], at: float, facing := 1.0) -> void:
	# One shared canvas for contact accents only. The mouth, floor and other
	# strikes retain their normal depth, including when a giant is in front.
	if pressure_layer == null:
		pressure_layer = Node2D.new()
		pressure_layer.z_as_relative = false
		pressure_layer.z_index = 124
		add_child(pressure_layer)
		pressure_layer.draw.connect(_draw_contact_accents)
	pressure.append({"root": root, "hits": hits, "at": at, "facing": facing})
	pressure_layer.queue_redraw()
	clock = at
	queue_redraw()
	floor_layer.queue_redraw()

func sync(time: float) -> void:
	if (active.is_empty() and pressure.is_empty() and shell_chips.is_empty() and hammer_marks.is_empty()) or clock == time: return
	clock = time
	for index in range(active.size() - 1, -1, -1):
		var event := active[index]
		if event.has("spent"): _compress(event,clock-event.at)
		if event.has("fruit"): _cherry_face(event,_age(event))
		if clock - event.at >= event.duration: active.remove_at(index)
	if not pressure.is_empty(): pressure_layer.queue_redraw()
	for index in range(pressure.size() - 1, -1, -1):
		if clock - float(pressure[index].at) >= CHEW_TIME: pressure.remove_at(index)
	for index in range(shell_chips.size() - 1, -1, -1):
		if clock - float(shell_chips[index].at) >= SHELL_TIME: shell_chips.remove_at(index)
	for index in range(hammer_marks.size() - 1, -1, -1):
		if clock - float(hammer_marks[index].at) >= HAMMER_DUST_MS: hammer_marks.remove_at(index)
	queue_redraw()
	floor_layer.queue_redraw()

func shell_crack(origin: Vector2, ground_y: float, time: float, stage: int) -> void:
	shell_chips.append({"origin": origin, "ground_y": ground_y, "at": time, "stage": stage})
	clock = time
	queue_redraw()

func hammer_dust(ground: Vector2, time: float, destroyed: bool) -> void:
	hammer_marks.append({"ground": ground, "at": time, "force": 1.0 if destroyed else 0.58})
	clock = time
	floor_layer.queue_redraw()

func _age(event: Dictionary) -> float:
	return clampf((clock - float(event.at)) / float(event.duration), 0.0, 1.0)

func _draw_floor() -> void:
	for event: Dictionary in hammer_marks:
		var field := projection.area(projection.lawn.rect).grow(-2.0)
		var age := clampf((clock - float(event.at)) / HAMMER_DUST_MS, 0.0, 1.0)
		var burst := 1.0 - pow(1.0 - age, 2.4)
		var opacity := (1.0 - smoothstep(0.18, 1.0, age)) * float(event.force)
		var foot: Vector2 = event.ground
		_field_stamp(floor_layer, DUST, DUST_REGIONS[0], foot + Vector2(-5, 4),
			lerpf(27.0, 102.0, burst), 0.77, field, opacity * 0.89)
		_field_stamp(floor_layer, DUST, DUST_REGIONS[2], foot + Vector2(-27.0 * burst, -3.0),
			lerpf(14.0, 62.0, burst), 0.70, field, opacity * 0.71)
		_field_stamp(floor_layer, DUST, DUST_REGIONS[1], foot + Vector2(30.0 * burst, 0.0),
			lerpf(12.0, 54.0, burst), 0.73, field, opacity * 0.62)
	for event in active:
		var time := _age(event)
		var range_alpha := 0.82 * (1.0 - smoothstep(0.35, 1.0, time))
		var tint: Color = COLORS[event.style]
		if event.style == 0:
			var stamp := _crop(SQUASH_TURF, SQUASH_TURF_CROP)
			var opacity := smoothstep(0.0, 0.12, time) * (1.0 - smoothstep(0.42, 0.99, time))
			for tile: Rect2 in event.tiles:
				var imprint := tile.grow(-2.0)
				floor_layer.draw_rect(imprint, Color(Color("#5c482e"), opacity * 0.19))
				floor_layer.draw_rect(imprint, Color(Color("#594621"), opacity * 0.66), false, 2.0, true)
				var fit := minf((tile.size.x - 2.0) / stamp.get_width(), (tile.size.y - 2.0) / stamp.get_height())
				var span := stamp.get_size() * fit
				floor_layer.draw_texture_rect(stamp, Rect2(tile.get_center() - span * 0.5, span), false, Color(1, 1, 1, opacity))
		elif event.style == 2:
			continue # Mine contact dust travels with the clods, not under the actors.
		elif not event.all:
			_cherry_footprint(event, time)
		elif not event.edges.is_empty():
			for tile: Rect2 in event.tiles:
				floor_layer.draw_rect(tile, Color(tint, range_alpha * 0.025))
		if event.all and event.style == 1:
			_heat_front(event.ground, time, event.echo)
	for event: Dictionary in pressure:
		var age := clampf((clock - float(event.at)) / CHEW_TIME, 0.0, 1.0)
		var open := smoothstep(0.11, 0.60, age)
		var opacity := open * (1.0 - smoothstep(0.59, 1.0, age))
		var span := Vector2(33, 19) * lerpf(0.65, 1.45, open)
		for hit: Vector2 in event.hits:
			floor_layer.draw_texture_rect(_crop(CHEW, CHEW_CONTACT), Rect2(hit + Vector2(-10.0 * float(event.get("facing",1.0)), 4) - span * 0.5, span), false,
				Color(0.88, 0.75, 0.85, 0.74 * opacity))

func _draw() -> void:
	for event in active:
		var time := _age(event)
		var at: Vector2 = event.ground
		var swell := smoothstep(0.0, 0.46, time)
		var core := 1.0 - smoothstep(0.19, 0.63, time)
		var dust := 1.0 - smoothstep(0.37, 0.96, time)
		var drift := Vector2(0, -5.0 * swell)
		var low_art := _crop(DUST, DUST_REGIONS[event.style])
		match event.style:
			0:
				_stamp(low_art, at + drift, lerpf(76.0, 146.0, swell), 0.74, dust * 0.94)
			1:
				if event.echo:
					_cherry_echo(at, time)
					continue
				if event.all:
					_stamp(_crop(CHERRY, CHERRY_CORE), at + Vector2(0, 5), 196.0 * lerpf(0.62, 1.0, swell), 0.84, core, false, 83.0)
					_stamp(low_art, at + drift, 196.0 * lerpf(0.67, 1.42, swell), 0.72, dust * 0.90)
				else:
					_local_cherry(at, time)
			2:
				if time < 0.29 and not event.nut:
					_stamp(armed_mine, at + Vector2(0, -9.0 * swell), 83.0 + 15.0 * swell, 1.0,
						1.0 - smoothstep(0.11, 0.29, time), false, 83.0)
				_stamp(_crop(MINE, Rect2(65, 54, 1417, 899)), at + Vector2(0, 4) + drift, lerpf(68.0, 124.0, swell), 0.80, core * 0.89, false, 83.0)
				_stamp(low_art, at + drift, lerpf(74.0, 156.0, swell), 0.74, dust * 0.94)
				_mine_footprint(at, event.tiles, time)
				_mine_clods(at, event.tiles, time)
				_mine_reach(event.mine_tips, time)
				if event.nut: _nut_shell_burst(at, time)
	for event: Dictionary in pressure:
		var age := clampf((clock - float(event.at)) / CHEW_TIME, 0.0, 1.0)
		var release := smoothstep(0.0, 0.62, age)
		var origin: Vector2 = event.root
		var facing: float = event.get("facing",1.0)
		_stamp(_crop(CHEW, CHEW_JAW), origin + Vector2(lerpf(13.0, 32.0, release) * facing, -49),
			lerpf(39.0, 61.0, release), 0.51, 0.93 * (1.0 - smoothstep(0.25, 0.82, age)), facing < 0.0)
	for shell: Dictionary in shell_chips:
		_shell_offcuts(shell)

func _draw_contact_accents() -> void:
	var art := _crop(CHEW, CHEW_CONTACT)
	for event: Dictionary in pressure:
		var age := clampf((clock - float(event.at)) / CHEW_TIME, 0.0, 1.0)
		var contact := smoothstep(0.12, 0.51, age)
		var strength := contact * (1.0 - smoothstep(0.53, 1.0, age))
		var size := art.get_size() * (lerpf(20.0, 39.0, contact) / art.get_width())
		for hit: Vector2 in event.hits:
			var center := hit + Vector2(-4.0 * contact * float(event.get("facing",1.0)), -30.0 - 5.0 * contact)
			pressure_layer.draw_texture_rect(art, Rect2(center - size * 0.5, size), false,
				Color(1.0, 1.0, 1.0, 0.86 * strength))

static func _mine_tips(tiles: Dictionary) -> Array[Vector4]:
	var tips: Array[Vector4] = []
	if tiles.size() <= 1: return tips
	for cell: Vector2i in tiles:
		var inward := Vector2.ZERO
		var connections := 0
		for direction: Vector2i in NEIGHBORS:
			if tiles.has(cell + direction):
				inward = Vector2(direction)
				connections += 1
		if connections != 1: continue
		var room: Rect2 = tiles[cell].grow(-6.0)
		var tip := room.get_center() - inward * room.size * 0.5
		tips.append(Vector4(tip.x, tip.y, inward.x, inward.y))
	return tips

func _mine_reach(tips: Array[Vector4], phase: float) -> void:
	# Mark the actual outer hit tiles immediately; debris follows a beat later.
	var strength := 1.0 - smoothstep(0.08, 0.30, phase)
	if strength <= 0.0: return
	var rim := Color(0.29, 0.17, 0.09, 0.90 * strength)
	var light := Color(1.0, 0.72, 0.29, 0.93 * strength)
	for tip: Vector4 in tips:
		var at := Vector2(tip.x, tip.y)
		var inward := Vector2(tip.z, tip.w)
		var lateral := Vector2(-inward.y, inward.x) * 12.0
		var outline := PackedVector2Array([at - lateral + inward * 5.0, at - lateral, at + lateral, at + lateral + inward * 5.0])
		draw_polyline(outline, rim, 4.5, true)
		draw_polyline(outline, light, 2.0, true)

func _mine_footprint(origin: Vector2, tiles: Array, phase: float) -> void:
	# Retain one short plume per outer tile. Its foot stays within the
	# actual mask, on the clod layer so a packed row cannot bury it.
	var opacity := smoothstep(0.18, 0.36, phase) * (1.0 - smoothstep(0.59, 0.94, phase))
	if opacity <= 0.0: return
	var travel := smoothstep(0.14, 0.56, phase)
	var face := _crop(DUST, DUST_REGIONS[2])
	for tile: Rect2 in tiles:
		var loam := Vector2(tile.get_center().x, tile.end.y - 15.0)
		if loam.distance_to(origin) < 24.0: continue
		var ground := loam.lerp(tile.get_center(), 0.20 * (1.0 - travel))
		_stamp(face, ground, tile.size.x * lerpf(0.25, 0.69, travel), 0.78, opacity, loam.x < origin.x)

func _mine_clods(at: Vector2, tiles: Array, phase: float) -> void:
	for index in MINE_SCATTER.size():
		_mine_clod(at, MINE_SCATTER[index], (phase - 0.04 - index * 0.015) / 0.67, index, 17.0 - index * 1.45)
	for index in tiles.size():
		var tile: Rect2 = tiles[index]
		var offset := Vector2(tile.get_center().x, tile.end.y - 15.0) - at
		if offset.length() < 24.0: continue
		_mine_clod(at, Vector3(offset.x, offset.y, 24.0 if offset.y < 0.0 else 36.0),
			(phase - 0.10 - index * 0.022) / 0.52, index + 1, 11.0)
	draw_set_transform(Vector2.ZERO)

func _nut_shell_burst(at: Vector2, time: float) -> void:
	var arcs := [Vector3(-50, -8, 43), Vector3(48, -7, 49), Vector3(-29, 8, 31), Vector3(30, 10, 32), Vector3(4, -24, 70)]
	for i in arcs.size():
		var flight := clampf((time - 0.018 * i) / (0.93 - 0.018 * i), 0.0, 1.0)
		var arc: Vector3 = arcs[i]
		var flight_reach := 1.0 - pow(1.0 - flight, 2.0)
		var point := at + Vector2(arc.x * flight_reach, arc.y * flight_reach - 42.0 * (1.0 - flight) - arc.z * sin(flight * PI))
		var vp_rect := get_viewport_rect().grow(-4.0)
		if not vp_rect.has_point(point): continue
		var region: Rect2 = WALNUT_CROPS[i % WALNUT_CROPS.size()]
		var size := region.size * ((31.0 - float(i % 3) * 5.0) / region.size.x)
		var opacity := 1.0 - smoothstep(0.66, 1.0, flight)
		draw_set_transform(point, (-1.0 if arc.x < 0.0 else 1.0) * flight * 3.8)
		draw_texture_rect_region(WALNUT_BITS, Rect2(-size * 0.5, size), region, Color(1, 1, 1, opacity))
	draw_set_transform(Vector2.ZERO)

func _mine_clod(at: Vector2, arc: Vector3, flight: float, index: int, width: float) -> void:
	if flight <= 0.0 or flight >= 1.0: return
	var reach := 1.0 - (1.0 - flight) * (1.0 - flight)
	var lift := arc.z * 4.0 * flight * (1.0 - flight)
	var point := at + Vector2(arc.x * reach, arc.y * reach - lift)
	if not projection.area(projection.lawn.rect).grow(-8.0).has_point(point): return
	var opacity := smoothstep(0.0, 0.18, flight) * (1.0 - smoothstep(0.60, 1.0, flight))
	var region: Rect2 = MINE_CLUTCH[index % MINE_CLUTCH.size()]
	var size := region.size * (width / region.size.x)
	draw_set_transform(point, (-1.0 if arc.x < 0.0 else 1.0) * (0.15 + reach * 2.3))
	draw_texture_rect_region(MINE_TURF, Rect2(-size * 0.5, size), region, Color(1, 1, 1, opacity))

func _shell_offcuts(event: Dictionary) -> void:
	var phase := clampf((clock - float(event.at)) / SHELL_TIME, 0.0, 1.0)
	var origin: Vector2 = event.origin
	for i in range(0 if event.stage == 2 else 1, WALNUT_CROPS.size()):
		var t := clampf((phase - i * 0.035) / (1.0 - i * 0.035), 0.0, 1.0)
		var crop: Rect2 = WALNUT_CROPS[i]
		var size := crop.size * ((14.0 - i * 2.7) / crop.size.x)
		var x := (33.0 - i * 22.0) * t
		var y := lerpf(origin.y, float(event.ground_y) - 3.0, t * t) - sin(t * PI) * (18.0 - i * 3.0)
		draw_set_transform(Vector2(origin.x + x, y), t * (2.3 if i != 2 else -1.8))
		draw_texture_rect_region(WALNUT_BITS, Rect2(-size * 0.5, size), crop, Color(1, 1, 1, 1.0 - smoothstep(0.58, 1.0, t)))
	draw_set_transform(Vector2.ZERO)

func _cherry_echo(at: Vector2, time: float) -> void:
	var spread := 1.0 - pow(1.0 - time, 3.0)
	var rim := 1.0 - smoothstep(0.17, 0.71, time)
	_stamp(_crop(CHERRY_AFTERSHOCK, ECHO_RIM), at + Vector2(0, 6),
		lerpf(40.0, 154.0, spread), 0.76, rim, false, 83.0)
	var release := smoothstep(0.06, 0.62, time)
	var embers := smoothstep(0.03, 0.17, time) * (1.0 - smoothstep(0.48, 0.99, time))
	_stamp(_crop(CHERRY_AFTERSHOCK, ECHO_ASH), at + Vector2(0, 4 - 4.0 * release),
		lerpf(66.0, 149.0, release), 0.79, embers * 0.91, false, 83.0)

func _cherry_footprint(event: Dictionary, time: float) -> void:
	# A wash on the actual hit tiles, then a low, staggered rim underneath the feet.
	for tile: Rect2 in event.tiles:
		var foot := Vector2(tile.get_center().x, tile.end.y - 11.0)
		var distance := foot.distance_to(event.ground)
		var phase := time - minf(0.24, distance * 0.0015)
		var heat := (1.0 - smoothstep(0.23, 0.86, time)) * (0.09 if event.echo else 0.16)
		floor_layer.draw_rect(tile, Color(1.0, 0.54, 0.12, heat))
		if distance < 30.0 or phase <= 0.0: continue
		var opacity := smoothstep(0.0, 0.13, phase) * (1.0 - smoothstep(0.23, 0.69, phase))
		var width := tile.size.x * lerpf(0.36, 0.94, smoothstep(0.0, 0.42, phase))
		var region := ECHO_ASH if event.echo else ECHO_RIM
		_field_stamp(floor_layer, CHERRY_AFTERSHOCK, region, foot, width, 0.78, tile, opacity * 0.89)

# The seed has already done its damage. Its two faces clamp shut at
# slightly different times, then disappear into the existing flash.
func _cherry_face(event: Dictionary, time: float) -> void:
	var sprite: Sprite2D = event.fruit
	if time >= 0.25:
		sprite.hide()
		sprite.queue_free()
		event.erase("fruit")
		return
	var swell := smoothstep(0.0,0.17,time)
	var at: Vector2 = event.ground
	var tex := sprite.texture.get_size()
	var fit := minf(lerpf(68,91,swell)/tex.x,maxf(1.0,at.y-83.0)/(0.98*tex.y))
	sprite.position = at+Vector2(0,0.02*tex.y*fit)
	sprite.scale = Vector2.ONE*fit
	sprite.modulate.a = 1.0-smoothstep(0.14,0.25,time)
	PlantFace.squeeze(sprite,swell)

func _local_cherry(at: Vector2, time: float) -> void:
	var field := projection.area(projection.lawn.rect).grow(-1.0)
	var core := smoothstep(0.10, 0.21, time) * (1.0 - smoothstep(0.32, 0.71, time))
	var opening := smoothstep(0.10, 0.48, time)
	var ground_fade := smoothstep(0.12, 0.32, time) * (1.0 - smoothstep(0.47, 0.96, time))
	var ground_center := clampf(at.x, field.position.x + 78.0, field.end.x - 78.0)
	var ground := at + Vector2(lerpf(0.0, ground_center - at.x, opening), 4.0)
	var ground_room := 2.0 * minf(ground.x - field.position.x, field.end.x - ground.x) - 5.0
	_field_stamp(self, CHERRY_GROUND, CHERRY_GROUND_REGION, ground, minf(lerpf(72.0, 198.0, opening), ground_room), 0.78, field, ground_fade)
	var center := at + Vector2(0, 5)
	var height_room := maxf(1.0, center.y - 83.0) * CHERRY_CORE.size.x / (CHERRY_CORE.size.y * 0.84)
	var side_room := maxf(1.0, 2.0 * minf(center.x - field.position.x, field.end.x - center.x) - 4.0)
	_field_stamp(self, CHERRY, CHERRY_CORE, center, minf(168.0 * lerpf(0.36, 1.0, opening), minf(height_room, side_room)), 0.84, field, core)

func _field_stamp(canvas: CanvasItem, texture: Texture2D, region: Rect2, at: Vector2, width: float,
	anchor_y: float, field: Rect2, opacity: float) -> void:
	if opacity <= 0.0 or width <= 0.0: return
	var scale_factor := width / region.size.x
	var span := region.size * scale_factor
	var full := Rect2(at - span * Vector2(0.5, anchor_y), span)
	var visible := full.intersection(field)
	if not visible.has_area(): return
	var sample := Rect2(region.position + (visible.position - full.position) / scale_factor, visible.size / scale_factor)
	canvas.draw_texture_rect_region(texture, visible, sample, Color(1, 1, 1, opacity))

func _heat_front(at: Vector2, time: float, echo: bool) -> void:
	var field := projection.area(projection.lawn.rect).grow(-3)
	var reach := sqrt(pow(maxf(at.x - field.position.x, field.end.x - at.x), 2)
		+ pow(maxf(at.y - field.position.y, field.end.y - at.y) / 0.60, 2))
	var radius := lerpf(30.0, reach, 1.0 - pow(1.0 - time, 2.0))
	var fade := (1.0 - smoothstep(0.16, 0.83, time)) * (0.58 if echo else 1.0)
	var edge: PackedVector2Array = []
	var sparks: PackedVector2Array = []
	if echo:
		for index in 60:
			var first := _heat_point(at, index, radius)
			var next := _heat_point(at, index + 1, radius)
			if field.has_point(first) and field.has_point(next):
				edge.append(first)
				edge.append(next)
				if index % 5 in [0, 1]:
					sparks.append(first)
					sparks.append(next)
		if not edge.is_empty():
			floor_layer.draw_multiline(edge, Color(0.88, 0.24, 0.11, fade * 0.19), 13.0, true)
			floor_layer.draw_multiline(edge, Color(1.0, 0.58, 0.19, fade * 0.31), 5.0, true)
		if not sparks.is_empty():
			floor_layer.draw_multiline(sparks, Color(1.0, 0.82, 0.51, fade * 0.63), 2.3, true)
		return
	for index in range(0, 60, 2):
		var first := _heat_point(at, index, radius)
		var next := _heat_point(at, index + 2, radius)
		var delta := next - first
		var center := first.lerp(next, 0.5)
		var width := delta.length() * (0.83 + 0.20 * sin(index * 2.3))
		var size := Vector2(width, 6.0 + minf(12.0, width * 0.28))
		if not field.grow(-size.y * 0.5).encloses(Rect2(first.min(next), (next - first).abs())): continue
		floor_layer.draw_set_transform(center, delta.angle())
		floor_layer.draw_texture_rect_region(CHERRY_GROUND, Rect2(-size * Vector2(0.5, 0.67), size),
			CHERRY_GROUND_REGION, Color(1.22, 1.03, 0.74, fade * (0.87 + 0.11 * sin(index))))
	floor_layer.draw_set_transform(Vector2.ZERO)
	# Unequal shards briefly separate from the advancing floor wave, then fall back into the grass.
	for index in 24:
		var slot := (index * 23) % 60
		var phase := smoothstep(0.05 + 0.016 * float(index % 6), 0.43 + 0.048 * float(index % 5), time)
		var point := _heat_point(at, slot, radius - 19.0 * phase) + Vector2(0, -17.0 * sin(phase * PI))
		if not field.grow(-6.0).has_point(point): continue
		var region: Rect2 = HEAT_ASH_REGIONS[index % 2]
		var size := region.size * ((7.0 + float(index % 6) * 1.45) / region.size.x)
		var opacity := sin(phase * PI) * (1.0 - smoothstep(0.33, 0.81, time)) * (0.81 + float(index % 4) * 0.06)
		floor_layer.draw_set_transform(point, slot * 0.22 + phase * (1.5 if index % 2 == 0 else -1.2))
		floor_layer.draw_texture_rect_region(HEAT_ASH, Rect2(-size * 0.5, size), region, Color(1.25, 1.06, 0.80, opacity))
	floor_layer.draw_set_transform(Vector2.ZERO)

func _heat_point(at: Vector2, index: int, radius: float) -> Vector2:
	var turn := TAU * index / 60.0
	var ripple := radius * (1.0 + 0.022 * sin(turn * 7.0) + 0.028 * cos(turn * 5.0))
	return at + Vector2(cos(turn), sin(turn) * 0.60) * ripple

func _stamp(texture: Texture2D, at: Vector2, width: float, anchor_y: float, alpha: float, left := false, top := 0.0) -> void:
	if alpha <= 0.0: return
	var ratio := float(texture.get_height()) / texture.get_width()
	if top > 0.0: width = minf(width, maxf(1.0, (at.y - top) / (ratio * anchor_y)))
	var size := Vector2(width, width * ratio)
	if left:
		draw_set_transform(at, 0, Vector2(-1, 1))
		draw_texture_rect(texture, Rect2(-size * Vector2(0.5, anchor_y), size), false, Color(1, 1, 1, alpha))
		draw_set_transform(Vector2.ZERO)
	else:
		draw_texture_rect(texture, Rect2(at - size * Vector2(0.5, anchor_y), size), false, Color(1, 1, 1, alpha))
