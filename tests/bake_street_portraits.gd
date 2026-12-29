extends SceneTree
## Bake bestiary artwork from the same articulated bodies as the live scene.
## This needs no display server, renderer or user save.
const Finish := preload("res://scripts/ui/street_finish_art.gd")
const SS := 4
var images := {}

func _initialize() -> void:
	call_deferred("_bake")

func _bake() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty(): quit(2); return
	var pack := Image.create_empty(1300, 334, false, Image.FORMAT_RGBA8)
	var run := MintRun.new(MintCatalog.from_baseline(), 318)
	for index in Finish.BODIES.size():
		var key: String = Finish.BODIES[index]
		var id := key.trim_suffix("_damaged") if key != "zombie" else "normal"
		var z := MintZombie.new(id, 0, run)
		if key.ends_with("_damaged"):
			z.life = z.max_life * (0.38 if id == "buckethead" else 0.62)
		var rig = load("res://scripts/ui/walker_visual.gd").new()
		root.add_child(rig)
		rig.set_outfit(z)
		rig.animate(z, 300.0, 240.0, false, null)
		var pieces: Array[Sprite2D] = []
		_layers(rig.street, pieces)
		if pieces.size() != 12 or rig.street.thighs[0].texture != Finish.DENIM:
			printerr("Expected clean body and one head, found ", pieces.size())
			quit(1)
			return
		var union: Rect2 = _ink_bounds(pieces[0])
		for piece in pieces:
			union = union.merge(_ink_bounds(piece))
		var magnification := minf(235.0 / union.size.x, 308.0 / union.size.y)
		var shift := Vector2(130,318) - Vector2(union.get_center().x,union.end.y) * magnification
		var page := Image.create_empty(260*SS,334*SS,false,Image.FORMAT_RGBA8)
		for piece in pieces: _paint(page, piece, magnification*SS, shift*SS)
		page.fix_alpha_edges()
		page.resize(260,334,Image.INTERPOLATE_TRILINEAR)
		var tint_box := page.get_used_rect()
		if tint_box.size.y < 215 or tint_box.position.x < 1:
			printerr("Lost portrait content for ", key, ": ", tint_box)
			quit(1)
			return
		pack.blit_rect(page, Rect2i(0,0,260,334), Vector2i(index*260,0))
		rig.queue_free()
	var status := pack.save_png(args[0].path_join("street_portraits_clean.png"))
	if status == OK: print("PASS: five transparent bestiary illustrations from the actual live cels")
	quit(status)

func _ink_bounds(piece: Sprite2D) -> Rect2:
	if not images.has(piece.texture): images[piece.texture] = piece.texture.get_image()
	var tile: Image = images[piece.texture].get_region(Rect2i(piece.region_rect))
	var mask := tile.get_used_rect()
	return piece.global_transform * Rect2(piece.get_rect().position+Vector2(mask.position), Vector2(mask.size))

func _layers(node: CanvasItem, list: Array[Sprite2D]) -> void:
	if not node.visible: return
	for child in node.get_children():
		if child is CanvasItem and child.show_behind_parent: _layers(child,list)
	if node is Sprite2D and node.texture != null: list.append(node)
	for child in node.get_children():
		if child is CanvasItem and not child.show_behind_parent: _layers(child,list)

func _paint(page: Image, part: Sprite2D, magnification: float, shift: Vector2) -> void:
	var tr := Transform2D(0.0, Vector2.ONE*magnification, 0.0, shift) * part.global_transform
	var part_box := part.get_rect()
	var part_area := tr * part_box
	var area := Rect2i(part_area.position.floor(), part_area.end.ceil() - part_area.position.floor())
	area = area.intersection(Rect2i(Vector2i.ZERO, page.get_size()))
	var inverse := tr.affine_inverse()
	if not images.has(part.texture): images[part.texture] = part.texture.get_image()
	var src: Image = images[part.texture]
	var offset := part.region_rect.position if part.region_enabled else Vector2.ZERO
	var tint := part.self_modulate
	var node: CanvasItem = part
	while node != null:
		tint *= node.modulate
		node = node.get_parent() as CanvasItem
	for y in range(area.position.y,area.end.y):
		for x in range(area.position.x,area.end.x):
			var sample := inverse * Vector2(x+0.5,y+0.5) - part_box.position
			if not Rect2(Vector2.ZERO, part_box.size).has_point(sample): continue
			var uv := (offset + sample - Vector2(0.5,0.5)).clamp(offset, offset + part_box.size - Vector2(1.01,1.01))
			var px := Vector2i(uv.floor())
			var weight := uv - Vector2(px)
			var above := src.get_pixel(px.x,px.y).lerp(src.get_pixel(px.x+1,px.y),weight.x)
			var below := src.get_pixel(px.x,px.y+1).lerp(src.get_pixel(px.x+1,px.y+1),weight.x)
			var color := above.lerp(below,weight.y) * tint
			if color.a > 0.005:
				page.set_pixel(x,y,page.get_pixel(x,y).blend(color))
