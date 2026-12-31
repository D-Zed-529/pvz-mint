extends Control
## Selection tendrils follow the moving illustrated face. Never consume card input.
const PACKETS := preload("res://assets/ui/homestead/packets.png")
const BORDERS := {"white":Rect2(2,64,442,740), "blue":Rect2(447,48,440,751),
	"purple":Rect2(892,31,437,771), "gold":Rect2(1331,30,443,777)}
var growth := 0.0
var selected := false
var vine: Tween

static func frame(rank: String) -> AtlasTexture:
	var face := AtlasTexture.new()
	face.atlas = PACKETS
	face.region = BORDERS[rank]
	face.filter_clip = true
	return face

func choose(value: bool) -> void:
	if selected == value: return
	selected = value
	if vine: vine.kill()
	vine = create_tween().set_trans(Tween.TRANS_SINE)
	vine.tween_method(_grow, growth, 1.0 if value else 0.0, 0.29 if value else 0.15)

func _grow(amount: float) -> void:
	growth = amount
	queue_redraw()

func _draw() -> void:
	if growth < 0.03: return
	for side in [-1,1]:
		var trail := PackedVector2Array()
		for i in 28:
			var t := growth * i / 27.0
			trail.append(Vector2(size.x * 0.5 + side * (size.x * 0.485 + 4 * sin(15*t)), size.y * (0.94 - t * 0.79)))
		draw_polyline(trail,Color("#1c3915"),5,true)
		draw_polyline(trail,Color("#9aca44"),2.3,true)
		for i in 5:
			var k := 0.15 + i * 0.192
			if k >= growth: break
			var root := trail[roundi(k * 27 / growth)]
			var scale_leaf := smoothstep(k, k + 0.11, growth)
			var tip := root + Vector2(side * (9 if i % 2 else -8),-12) * scale_leaf
			var middle := root.lerp(tip,0.48)
			var width := (tip-root).orthogonal() * 0.28
			var points := PackedVector2Array([root,middle+width,tip,middle-width,root])
			draw_colored_polygon(points,Color("#86bb38"))
			draw_polyline(points,Color("#214017"),1.7,true)
			draw_line(root,tip,Color("#dcf176"),1.0,true)
