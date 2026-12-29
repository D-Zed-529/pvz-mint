extends Node2D
class_name MintPlantLifecycle

const ART := preload("res://assets/combat/plant_lifecycle.png")
const SEED_SOIL := preload("res://assets/combat/seed_soil_contact.png")
const SEED_REGIONS := [Rect2(22, 265, 1194, 259), Rect2(1292, 236, 342, 282), Rect2(1766, 263, 370, 260)]
const SEED_FLECKS := [Vector3(-37, 20, 0.22), Vector3(30, 16, 0.26), Vector3(16, 23, 0.29), Vector3(-26, 12, 0.31)]
const SHOVEL := preload("res://assets/effects/shovel.png")
const MARKS := [Rect2(48, 184, 521, 343), Rect2(699, 369, 493, 171),
	Rect2(684, 184, 279, 193), Rect2(40, 926, 533, 223),
	Rect2(850, 815, 224, 167), Rect2(744, 959, 135, 146)]
const DURATIONS := {"placed": 380.0, "dug": 550.0, "eaten": 480.0, "revived": 780.0}
const EATEN_BODY_MS := 330.0
# Relative direction, rise, and release delay in the leafy snap.
const TEAR_ARCS := [Vector3(-29, 25, 0.04), Vector3(42, 35, 0.13), Vector3(-42, 17, 0.22)]

var projection: MintLawnProjection
var active := {}
var pieces: Array[AtlasTexture] = []
var seed_soil: Array[AtlasTexture] = []
var shovel: AtlasTexture
var clock := 0.0
var revival_light := Node2D.new()

func _ready() -> void:
	for region: Rect2 in MARKS: pieces.append(_crop(ART, region))
	for region: Rect2 in SEED_REGIONS: seed_soil.append(_crop(SEED_SOIL, region))
	shovel = _crop(SHOVEL, Rect2(81, 46, 1114, 1164))
	revival_light.z_as_relative = false
	revival_light.z_index = 103
	add_child(revival_light)
	revival_light.draw.connect(_draw_revival_light)

func _crop(source: Texture2D, region: Rect2) -> AtlasTexture:
	var piece := AtlasTexture.new()
	piece.atlas = source
	piece.region = region
	piece.filter_clip = true
	return piece

func play(kind: String, plant: MintPlant, time: float, direction: int = 1) -> void:
	var feet := Vector2(plant.bounds.get_center().x, plant.bounds.end.y + 3.0)
	active[plant.cell] = {"kind": kind, "ground": projection.point(feet), "at": time, "side": direction}
	if kind == "placed":
		active[plant.cell]["plot"] = projection.area(projection.lawn.cell_rect(plant.cell))
		active[plant.cell]["compact"] = plant.id == "spikeweed"
	clock = time
	queue_redraw()
	revival_light.queue_redraw()

func sync(time: float) -> void:
	if clock == time or active.is_empty(): return
	clock = time
	for cell in active.keys():
		var event: Dictionary = active[cell]
		if time - float(event.at) >= float(DURATIONS[event.kind]): active.erase(cell)
	queue_redraw()
	revival_light.queue_redraw()

func _draw() -> void:
	for event: Dictionary in active.values():
		var age := clampf((clock - float(event.at)) / float(DURATIONS[event.kind]), 0.0, 1.0)
		var ground: Vector2 = event.ground
		match event.kind:
			"placed":
				_seed_contact(ground, event.plot, event.compact, age)
			"dug":
				var open := smoothstep(0.01, 0.25, age)
				var close := smoothstep(0.63, 1.0, age)
				_stamp(pieces[1], ground + Vector2(0, 3), lerpf(57, 94, open) * lerpf(1.0, 0.87, close), Vector2(0.5, 0.86), open * (1.0 - close))
				var flick := sin(clampf(age / 0.58, 0.0, 1.0) * PI)
				_stamp(pieces[2], ground + Vector2(-21.0 - 49.0 * age, -23.0 * flick), lerpf(22, 52, open), Vector2(0.66, 0.94),
					open * (1.0 - smoothstep(0.37, 0.62, age)), -0.30 * age)
				var sink := smoothstep(0.0, 0.15, age)
				var lift := smoothstep(0.18, 0.66, age)
				_stamp(shovel, ground + Vector2(23.0 - 7.0 * sink + 26.0 * lift, -20.0 * (1.0 - sink) - 26.0 * lift),
					51, Vector2(0.14, 0.87), 1.0 - smoothstep(0.30, 0.69, age), -0.19 + 0.45 * lift)
			"eaten":
				var side := float(event.side)
				var open := smoothstep(0.07, 0.41, age)
				_stamp(pieces[3], ground + Vector2(side * 7.0, 3), lerpf(51, 82, open), Vector2(0.5, 0.91),
					open * (1.0 - smoothstep(0.69, 1.0, age)), 0, side < 0)
				_torn_leaves(ground, age, side)

# A local, soft ivory-gold shaft descends from just above the plant crown.
# Multiple faint tapered layers give the beam depth without covering the art;
# the silver plant beneath it remains opaque and readable the whole time.
func _draw_revival_light() -> void:
	for event: Dictionary in active.values():
		if event.kind != "revived": continue
		var phase := clampf((clock - float(event.at)) / float(DURATIONS.revived), 0.0, 1.0)
		var alpha := smoothstep(0.0, 0.10, phase) * (1.0 - smoothstep(0.42, 1.0, phase))
		if alpha <= 0.0: continue
		var foot: Vector2 = event.ground
		var top := Vector2(foot.x - 12.0, maxf(74.0, foot.y - 128.0))
		var base := foot + Vector2(2.0, -2.0)
		var reach := smoothstep(0.0, 0.27, phase)
		var end := top.lerp(base, reach)
		var beam_width := lerpf(0.74, 1.0, reach)
		for layer in 5:
			var outer := float(layer)
			var upper := (26.0 - outer * 4.4) * beam_width
			var lower := (42.0 - outer * 7.0) * beam_width
			var paint := Color(1.0, 0.92, lerpf(0.58, 0.90, outer / 4.0), alpha * (0.080 + outer * 0.035))
			revival_light.draw_polygon(PackedVector2Array([top + Vector2(-upper, 0), top + Vector2(upper, 0), end + Vector2(lower, 0), end + Vector2(-lower, 0)]),
				PackedColorArray([Color(paint, paint.a * 0.95), Color(paint, paint.a * 0.95), Color(paint, paint.a * 0.40), Color(paint, paint.a * 0.40)]))
		# Feathered source flare and narrow descending ivory core. The grass
		# and silhouette remain legible beneath the brief light.
		var source_glow := alpha * smoothstep(0.0, 0.11, phase)
		revival_light.draw_set_transform(top, 0.0, Vector2(1.0, 0.24))
		for radius in [34.0, 28.0, 21.0, 13.0, 6.0]:
			revival_light.draw_circle(Vector2.ZERO, radius, Color(1.0, 0.91, 0.62, source_glow * (0.045 + 0.085 * (1.0-radius/34.0))))
		revival_light.draw_set_transform(Vector2.ZERO)
		revival_light.draw_polygon(PackedVector2Array([top + Vector2(-4,0), top + Vector2(5,0), end + Vector2(13,0), end + Vector2(-11,0)]),
			PackedColorArray([Color(1.0,0.98,0.84,alpha*0.29), Color(1.0,0.98,0.84,alpha*0.29), Color(1.0,0.93,0.64,alpha*0.025), Color(1.0,0.93,0.64,alpha*0.025)]))
		var ring_alpha := alpha * smoothstep(0.15, 0.30, phase) * 0.46
		revival_light.draw_set_transform(foot, 0.0, Vector2(1.0, 0.24))
		revival_light.draw_arc(Vector2.ZERO, lerpf(20.0, 39.0, phase), 0.0, TAU, 64, Color(1.0, 0.91, 0.62, ring_alpha), 1.8, true)
		revival_light.draw_set_transform(Vector2.ZERO)
		for i in 7:
			var t := clampf((phase - 0.09 * float(i % 3)) / 0.82, 0.0, 1.0)
			var dot_alpha := alpha * smoothstep(0.0, 0.18, t) * (1.0 - smoothstep(0.65, 1.0, t))
			var side := 1.0 if i % 2 == 0 else -1.0
			var point := foot + Vector2(side * (18.0 + float(i % 4) * 7.0 + 6.0 * sin(t * PI)), -9.0 - t * (68.0 + float(i % 3) * 18.0))
			var radius := 1.4 + 0.45 * float(i % 3)
			revival_light.draw_circle(point, radius + 2.1, Color(1.0, 0.82, 0.43, dot_alpha * 0.15))
			revival_light.draw_circle(point, radius, Color(1.0, 0.96, 0.76, dot_alpha * 0.94))
			if i % 3 == 0:
				revival_light.draw_line(point - Vector2(radius * 2.0, 0), point + Vector2(radius * 2.0, 0), Color(1.0, 0.97, 0.78, dot_alpha * 0.65), 1.0, true)
				revival_light.draw_line(point - Vector2(0, radius * 2.6), point + Vector2(0, radius * 2.6), Color(1.0, 0.97, 0.78, dot_alpha * 0.65), 1.0, true)

func _seed_contact(at: Vector2, plot: Rect2, compact: bool, age: float) -> void:
	# The plant reaches the lawn at 95 ms; disturbed soil follows the contact, not the click.
	var open := smoothstep(0.20, 0.43, age)
	var fade := 1.0 - smoothstep(0.48, 1.0, age)
	var scale_factor := 0.69 if compact else 1.0
	var ground := Vector2(at.x, minf(at.y + 3.0, plot.end.y - 4.0))
	_stamp(seed_soil[0], ground, plot.size.x * scale_factor * lerpf(0.52, 0.96, open), Vector2(0.5, 0.86), open * fade)
	var inner := plot.grow(-7.0)
	for i in SEED_FLECKS.size():
		var arc: Vector3 = SEED_FLECKS[i]
		var phase := clampf((age - arc.z) / 0.60, 0.0, 1.0)
		if phase <= 0.0 or phase >= 1.0: continue
		var travel := 1.0 - (1.0 - phase) * (1.0 - phase)
		var lift := arc.y * scale_factor * 4.0 * phase * (1.0 - phase)
		var point := Vector2(clampf(at.x + travel * arc.x * scale_factor, inner.position.x, inner.end.x),
			clampf(ground.y - 4.0 - lift, inner.position.y, inner.end.y))
		var opacity := smoothstep(0.0, 0.14, phase) * (1.0 - smoothstep(0.57, 1.0, phase))
		_stamp(seed_soil[1 if i < 2 else 2], point, (12.0 if i < 2 else 15.0) * scale_factor,
			Vector2(0.5, 0.5), opacity * 0.91, signf(arc.x) * (0.35 + 2.25 * phase), arc.x < 0.0)

func _torn_leaves(at: Vector2, age: float, side: float) -> void:
	for i in TEAR_ARCS.size():
		var arc: Vector3 = TEAR_ARCS[i]
		var time := clampf((age - arc.z) / 0.62, 0.0, 1.0)
		var travel := 1.0 - (1.0 - time) * (1.0 - time)
		var y := lerpf(-21.0, -3.0, time) - arc.y * 4.0 * time * (1.0 - time)
		var alpha := smoothstep(0.0, 0.12, time) * (1.0 - smoothstep(0.68, 1.0, time))
		var drift := side * (5.0 + travel * arc.x)
		_stamp(pieces[4 + i % 2], at + Vector2(drift, y), 11.0 + 2.0 * i, Vector2(0.5, 0.5),
			alpha, side * signf(arc.x) * (0.4 + 2.6 * travel), drift < 0.0)

func _stamp(texture: Texture2D, at: Vector2, width: float, anchor: Vector2, alpha: float, turn := 0.0, flip := false) -> void:
	if alpha <= 0.0: return
	var size := texture.get_size() * (width / texture.get_width())
	draw_set_transform(at, turn, Vector2(-1.0 if flip else 1.0, 1.0))
	draw_texture_rect(texture, Rect2(-size * anchor, size), false, Color(1, 1, 1, alpha))
	draw_set_transform(Vector2.ZERO)
