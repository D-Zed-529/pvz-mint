extends RefCounted
## Preserve the painted rind's stripes, texture and alpha while grading it to frost or heat.
const FRUIT := preload("res://assets/combat/watermelon_painted_fruit.png")
const ICE_STOPS := [Color("#091632"), Color("#134383"), Color("#226eb9"), Color("#80d4ff")]
const FIRE_STOPS := [Color("#601019"), Color("#bd241f"), Color("#ff7224"), Color("#ffe572")]
const ALLOY_STOPS := [Color("#252830"), Color("#686d72"), Color("#b79c68"), Color("#fff0c2")]
static var fruits: Dictionary = {}

static func fruit(element: String) -> Texture2D:
	if element not in ["ice", "fire", "alloy"]: return FRUIT
	if not fruits.has(element):
		var image := FRUIT.get_image()
		image.decompress()
		image.clear_mipmaps()
		image.resize(220, 220, Image.INTERPOLATE_LANCZOS)
		fruits[element] = grade(image, element)
	return fruits[element]

static func grade(source: Image, element: String) -> ImageTexture:
	var image := source.duplicate() as Image
	image.decompress()
	image.clear_mipmaps()
	image.convert(Image.FORMAT_RGBA8)
	var stops: Array = ICE_STOPS if element == "ice" else (FIRE_STOPS if element == "fire" else ALLOY_STOPS)
	for y in image.get_height():
		for x in image.get_width():
			var pixel := image.get_pixel(x, y)
			if pixel.a < 0.001: continue
			var rank := clampf(pixel.get_luminance() * 3.28, 0.0, 3.0)
			if element == "fire":
				var radius := (Vector2(x, y) / Vector2(image.get_size()) - Vector2(0.47, 0.49)).length()
				rank = lerpf(minf(rank, 1.35), maxf(rank, 2.72), 1.0 - smoothstep(0.18, 0.48, radius))
			var k := mini(2, floori(rank))
			image.set_pixel(x, y, Color(stops[k].lerp(stops[k + 1], rank - float(k)), pixel.a))
	image.fix_alpha_edges()
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

static func flame(layer: Node2D, pos: Vector2, scale_factor: float, tilt: float, fade: float) -> void:
	if fade <= 0.0: return
	layer.draw_set_transform(pos, tilt, Vector2.ONE * scale_factor)
	layer.draw_colored_polygon(PackedVector2Array([Vector2(-4,4),Vector2(-7,0),Vector2(-6,-5),Vector2(-4,-10),Vector2(-3,-5),Vector2(0,-8),Vector2(1,-16),Vector2(5,-10),Vector2(7,-4),Vector2(7,1),Vector2(3,5),Vector2(0,6)]), Color(0.93,0.25,0.07,fade))
	layer.draw_colored_polygon(PackedVector2Array([Vector2(-3,4),Vector2(-4,0),Vector2(-1,-4),Vector2(1,-10),Vector2(2,-5),Vector2(5,0),Vector2(3,4),Vector2(0,5)]), Color(1.0,0.64,0.18,fade))
	layer.draw_colored_polygon(PackedVector2Array([Vector2(-2,3),Vector2(-1,0),Vector2(1,-4),Vector2(3,1),Vector2(2,4),Vector2.ZERO]), Color(1.0,0.88,0.48,fade))
	layer.draw_set_transform(Vector2.ZERO)
