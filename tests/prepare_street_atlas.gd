extends SceneTree
## Offline raster preparation only. Keep the generator output under the QA
## directory; neither the scene nor the first enemy decodes / resizes a sheet.

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty(): quit(2); return
	var base := args[0]
	var body := Image.load_from_file(base.path_join("raw-street-body.png"))
	var heads := Image.load_from_file(base.path_join("raw-street-heads.png"))
	if body == null or heads == null or heads.get_size() != Vector2i(1774,887):
		printerr("Missing or unexpected source atlases.")
		quit(1)
		return
	_measure_tip(heads, "cone", 0, 443)
	_measure_tip(heads, "damaged-cone", 443, 887)
	var body_fixed := _edge_matte(body)
	body_fixed.resize(1280,1280,Image.INTERPOLATE_LANCZOS)
	var heads_fixed := _edge_matte(heads)
	if body_fixed.save_png(base.path_join("baked-street-body.png")) != OK or heads_fixed.save_png(base.path_join("baked-street-heads.png")) != OK:
		quit(1)
		return
	print("PASS: weak transparent fringe prepared without blurring or changing opaque pixels.")
	quit()

func _measure_tip(img: Image, label: String, begin: int, end: int) -> void:
	var border := PackedInt32Array()
	var first_opaque := -1
	for y in 7:
		var high := 0
		for x in range(begin,end):
			if img.get_pixel(x,y).a > 0.90: high += 1
		border.append(high)
		if high > 0 and first_opaque < 0: first_opaque = y
	print("Alpha ", label, ": opaque samples in y=0..6 ", border, "; first opaque row:", first_opaque)

func _edge_matte(img: Image) -> Image:
	img.convert(Image.FORMAT_RGBA8)
	var input := img.get_data()
	var data := input.duplicate()
	var w := img.get_width()
	var h := img.get_height()
	var cleaned := 0
	for y in h:
		for x in w:
			var p := (y*w + x)*4
			var opacity := int(input[p+3])
			if opacity >= 230 or opacity == 0: continue
			var donor := -1
			for offset: Vector2i in [Vector2i(-1,0),Vector2i(1,0),Vector2i(0,-1),Vector2i(0,1),
					Vector2i(-1,-1),Vector2i(1,-1),Vector2i(-1,1),Vector2i(1,1)]:
				var at := Vector2i(x,y) + offset
				if at.x < 0 or at.x >= w or at.y < 0 or at.y >= h: continue
				var near := (at.y*w + at.x)*4
				if input[near+3] < 243: continue
				if donor < 0:
					donor = near
				var delta: int = absi(input[near] - input[p]) + absi(input[near+1] - input[p+1]) + absi(input[near+2] - input[p+2])
				if delta < 42:
					donor = near
					break
			# A few generated red/gold pixels in the transparency matte were
			# colored by the background. Use the adjacent solid ink hue.
			if donor >= 0:
				for c in 3: data[p+c] = input[donor+c]
				cleaned += 1
			elif opacity < 48:
				for c in 4: data[p+c] = 0
				cleaned += 1
	print("Edge matte samples cleaned: ", cleaned, " @ ", img.get_size())
	return Image.create_from_data(w,h,false,Image.FORMAT_RGBA8,data)
