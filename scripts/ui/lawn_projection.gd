extends RefCounted
class_name MintLawnProjection
## The battlefield is a flat rectangle. Use the inverse for every board input.

# The inner turf edge of the close lawn view in 1000 × 600 canvas pixels.
# Flush cleanly to the bottom (y=595) to remove the stretched bottom grass skirt
# while giving Row 0 generous breathing room below the top seed bar and boss plaque.
const SCREEN_RECT := Rect2(39, 120, 821, 475)

var lawn: MintLawn
var stretch: Vector2
var offset: Vector2
var shift_x := 0.0

func _init(field: MintLawn) -> void:
	lawn = field
	stretch = SCREEN_RECT.size / field.rect.size
	offset = SCREEN_RECT.position - field.origin * stretch

func set_shift_x(x: float) -> void:
	shift_x = x
	offset = (SCREEN_RECT.position + Vector2(shift_x, 0.0)) - lawn.origin * stretch

func point(world: Vector2) -> Vector2:
	return world * stretch + offset

func world_at(screen: Vector2) -> Vector2:
	return (screen - offset) / stretch

func area(world: Rect2) -> Rect2:
	return Rect2(point(world.position), world.size * stretch)

func cell_size() -> Vector2:
	return lawn.tile_size * stretch
