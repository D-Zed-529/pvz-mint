extends Node2D
## One atlas-local hinge for the two-hand brace. The palm covers both ends of the moving shaft.
const PIVOT := Vector2(331,391)
const RAISED := [Vector2(0,0),Vector2(279,0),Vector2(279,294),Vector2(298,303),Vector2(326,350),Vector2(360,398),Vector2(312,427),Vector2(284,393),Vector2(200,404),Vector2(0,404)]
const BODY := [Vector2(280,0),Vector2(633,0),Vector2(633,701),Vector2(0,701),Vector2(0,448),Vector2(277,448),Vector2(284,378),Vector2(311,358),Vector2(325,350),Vector2(303,332),Vector2(295,304),Vector2(280,294)]
const PALM := [Vector2(287,371),Vector2(310,355),Vector2(340,347),Vector2(377,353),Vector2(448,324),Vector2(547,328),Vector2(521,438),Vector2(414,436),Vector2(375,429),Vector2(336,447),Vector2(310,445),Vector2(281,409)]
const END := [Vector2(321,411),Vector2(363,402),Vector2(410,471),Vector2(368,491)]
var atlas: AtlasTexture
var angle: float

func mount(sprite: Sprite2D) -> void:
	atlas = sprite.texture
	position = -atlas.get_size() * 0.5
	sprite.add_child(self)
	sprite.self_modulate.a = 0.0

func mark(p: Vector2) -> Vector2:
	return PIVOT + (p-PIVOT).rotated(angle)

func _part(points: Array, move: bool) -> void:
	var uv := PackedVector2Array()
	# Never move the source UVs in place. Redraws, paused frames and concurrent actors share these cuts.
	var drawn := PackedVector2Array()
	for i in points.size():
		uv.append((points[i]+atlas.region.position)/atlas.atlas.get_size())
		drawn.append(mark(points[i]) if move else points[i])
	draw_polygon(drawn,PackedColorArray([Color.WHITE]),uv,atlas.atlas)

func _draw() -> void:
	_part(RAISED,true)
	_part(BODY,false)
	# Reveal a strip of the adjacent vest/trousers where the handle used to be.
	draw_texture_rect_region(atlas.atlas,Rect2(345,428,65,68),Rect2(atlas.region.position+Vector2(422,428),Vector2(40,68)))
	_part(END,true)
	_part(PALM,false)
