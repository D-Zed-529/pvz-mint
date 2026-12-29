extends Node2D
class_name MintLawnCanvas
## Draw only translucent mowing tones; the painted grass and paving stay in place.

var projection: MintLawnProjection
var tile := Vector2i(-1, -1)
var allowed := false

func show_tile(cell: Vector2i, valid: bool) -> void:
	if tile == cell and allowed == valid: return
	tile = cell
	allowed = valid
	queue_redraw()

func _draw() -> void:
	if projection == null: return
	var lawn := projection.lawn
	for row in lawn.shape.y:
		for col in lawn.shape.x:
			var shade := Color(0.20, 0.30, 0.08, 0.062) if (row + col) % 2 else Color(0.77, 0.84, 0.48, 0.022)
			draw_rect(projection.area(lawn.cell_rect(Vector2i(col, row))), shade)
	for row in range(1, lawn.shape.y):
		var y := lawn.origin.y + row * lawn.tile_size.y
		draw_line(projection.point(Vector2(lawn.origin.x + 1, y)), projection.point(Vector2(lawn.rect.end.x - 1, y)),
			Color(0.23, 0.37, 0.10, 0.18), 1.1, true)
	if not lawn.contains(tile): return
	var box := projection.area(lawn.cell_rect(tile)).grow(-2.0)
	var points := PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)])
	var accent := Color("#e4f8ad") if allowed else Color("#ffa891")
	var fill := accent
	fill.a = 0.20
	draw_rect(box, fill)
	for i in 4:
		var at := points[i]
		var previous := at.lerp(points[(i + 3) % 4], 0.25)
		var next := at.lerp(points[(i + 1) % 4], 0.24)
		draw_polyline(PackedVector2Array([previous, at, next]), Color(0.23, 0.29, 0.13, 0.60), 4.0, true)
		draw_polyline(PackedVector2Array([previous, at, next]), accent, 2.0, true)
