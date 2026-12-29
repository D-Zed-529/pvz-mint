extends RefCounted
const ART := preload("res://assets/combat/ordinary_exits.png")
const CELL := Vector2i(360, 376)

static func tile(i: int) -> Rect2:
	return Rect2(Vector2i(i % 8, i / 8) * CELL, CELL)

static func sprite(region: Rect2, zoom: float, offset: Vector2 = Vector2.ZERO) -> Sprite2D:
	var figure := Sprite2D.new()
	figure.texture = ART
	figure.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	figure.region_enabled = true
	figure.region_filter_clip_enabled = true
	figure.region_rect = region
	figure.offset = offset
	figure.scale = Vector2.ONE * zoom
	return figure

