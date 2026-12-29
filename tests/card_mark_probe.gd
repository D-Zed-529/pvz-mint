extends RefCounted

# Count solid seal pixels in the solid emblem, not transparent atlas padding.
static func solid_overlap(card: MintCard) -> int:
	var pictures := [card.portrait, card.seal]
	var images: Array[Image] = []
	var boxes: Array[Rect2] = []
	for picture: TextureRect in pictures:
		var image := picture.texture.get_image()
		if image.is_compressed() and image.decompress() != OK: return -1
		var ratio := picture.size / Vector2(image.get_size())
		var span := Vector2(image.get_size()) * minf(ratio.x, ratio.y)
		boxes.append(Rect2(picture.get_rect().get_center() - span * 0.5, span))
		images.append(image)
	var hits := 0
	var region := boxes[0].intersection(boxes[1])
	for y in range(ceili(region.position.y), floori(region.end.y)):
		for x in range(ceili(region.position.x), floori(region.end.x)):
			var overlap := true
			for i in 2:
				var uv := (Vector2(x,y) + Vector2(0.5,0.5) - boxes[i].position) / boxes[i].size
				var pixel := Vector2i(uv * Vector2(images[i].get_size()))
				if images[i].get_pixelv(pixel).a < 0.5: overlap = false
			if overlap: hits += 1
	return hits
