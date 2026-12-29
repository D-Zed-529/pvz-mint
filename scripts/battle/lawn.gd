extends RefCounted
class_name MintLawn

var origin: Vector2
var tile_size: Vector2
var shape: Vector2i
var rect: Rect2

func _init(tuning: Dictionary) -> void:
	origin = Vector2(tuning.GRID_X, tuning.GRID_Y)
	tile_size = Vector2(tuning.CELL_WIDTH, tuning.CELL_HEIGHT)
	shape = Vector2i(tuning.GRID_COLS, tuning.GRID_ROWS)
	rect = Rect2(origin, tile_size * Vector2(shape))

func cell_at(point: Vector2) -> Vector2i:
	return Vector2i(((point - origin) / tile_size).floor())

func contains(cell: Vector2i) -> bool:
	return Rect2i(Vector2i.ZERO, shape).has_point(cell)

func cell_rect(cell: Vector2i) -> Rect2:
	return Rect2(origin + Vector2(cell) * tile_size, tile_size)

func clipped_area(cell: Vector2i, radius: Vector2i) -> Rect2:
	var start := (cell - radius).clamp(Vector2i.ZERO, shape - Vector2i.ONE)
	var finish := (cell + radius).clamp(Vector2i.ZERO, shape - Vector2i.ONE)
	return Rect2(cell_rect(start).position, tile_size * Vector2(finish - start + Vector2i.ONE))

func nearby_rows(row: int) -> Array[int]:
	var rows: Array[int] = []
	for neighbor in range(maxi(0, row - 1), mini(shape.y, row + 2)):
		rows.append(neighbor)
	return rows

func hits_area(z, area: Rect2) -> bool:
	var row_mid_y: float = origin.y + (float(z.ground_lane()) + 0.5) * tile_size.y
	if row_mid_y < area.position.y or row_mid_y >= area.end.y:
		return false
	var box: Rect2 = z.bounds(self)
	return box.position.x < area.end.x and box.end.x > area.position.x
