extends SceneTree
## Rebuild the developer/placement portraits whenever the shared StreetRig
## art changes. The pose is the real rig; this offscreen rasterizer only
## composites its existing layers and does not open a game window.

const SIZE := Vector2i(260,334)
const SS := 4
const KEYS := ["normal","conehead","buckethead","conehead_damaged","buckethead_damaged"]
var source_images := {}

func _initialize() -> void: call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=1: quit(1);return
	var dest := args[0]
	var pack := Image.create_empty(SIZE.x*KEYS.size(),SIZE.y,false,Image.FORMAT_RGBA8)
	var catalog := MintCatalog.from_baseline()
	for index in KEYS.size():
		var key: String = KEYS[index]
		var worker := MintZombie.new("worker_"+key.trim_suffix("_damaged"),2,MintRun.new(catalog,0))
		worker.x = 728.0
		worker.mining = ""
		if key.ends_with("_damaged"): worker.life = worker.max_life * (0.69 if worker.id=="conehead" else 0.44)
		var puppet := MintWalkerVisual.new()
		root.add_child(puppet)
		puppet.set_outfit(worker)
		puppet.prepare_contact(Vector2(-44,-55),INF,0.0)
		puppet.animate(worker,250.0,200.0,false,null)
		var grips := puppet.street.hands
		if puppet.hand_item.get_parent() != grips[1] or not puppet.hand_item.is_visible_in_tree():
			printerr("bad worker tool ",key);quit(2);return
		if grips[1].to_global(MintWalkerVisual.Profiles.TOOL.grip).distance_to(puppet.hand_item.to_global(MintWalkerVisual.Profiles.TOOL.pivot))>0.001:
			printerr("worker socket ",key);quit(3);return
		var layers: Array[Dictionary] = []
		_layers(puppet,Color.WHITE,layers)
		if layers.size()<10: quit(4);return
		var bounds: Rect2 = layers[0].ink
		for p in layers: bounds = bounds.merge(p.ink)
		var scale := minf(230.0/bounds.size.x,302.0/bounds.size.y)
		var fit := Transform2D(0.0,Vector2.ONE*scale*SS,0.0,SS*(Vector2(130,310) - Vector2(bounds.get_center().x,bounds.end.y)*scale))
		var crop := Image.create_empty(SIZE.x*SS,SIZE.y*SS,false,Image.FORMAT_RGBA8)
		for layer in layers: _paint(crop,layer,fit)
		crop.fix_alpha_edges()
		crop.resize(SIZE.x,SIZE.y,Image.INTERPOLATE_TRILINEAR)
		pack.blit_rect(crop,Rect2i(Vector2i.ZERO,SIZE),Vector2i(index*SIZE.x,0))
		print("WORKER ",key, " layers=",layers.size()," source_feet=",bounds.end.y," ink=",crop.get_used_rect())
		puppet.free()
	quit(pack.save_png(dest.path_join("worker_portraits_rig.png")))

func _layers(item: Node, tint: Color, out: Array[Dictionary]) -> void:
	if item is CanvasItem:
		if not item.is_visible_in_tree(): return
		tint *= item.modulate
	for child in item.get_children():
		if child is CanvasItem and child.show_behind_parent: _layers(child,tint,out)
	if item is Sprite2D and item.texture!=null:
		var art := _source(item.texture)
		if art != null:
			if item.region_enabled: art = art.get_region(Rect2i(item.region_rect))
			var stencil := art.get_used_rect()
			if stencil.size.x>0:
				var box: Rect2 = item.get_rect()
				var occupied := Rect2(box.position+Vector2(stencil.position),Vector2(stencil.size))
				out.append({"image":art,"affine":item.global_transform,"box":box,
					"ink":item.global_transform*occupied,"tint":tint*item.self_modulate})
	for child in item.get_children():
		if not child is CanvasItem or not child.show_behind_parent: _layers(child,tint,out)

func _source(tex: Texture2D) -> Image:
	if not source_images.has(tex):
		var image := tex.get_image()
		if image == null: return null
		if image.has_mipmaps(): image.clear_mipmaps()
		image.convert(Image.FORMAT_RGBA8)
		source_images[tex] = image
	return source_images[tex]

func _paint(canvas: Image, layer: Dictionary, fit: Transform2D) -> void:
	var box: Rect2 = layer.box
	var img: Image = layer.image
	var tint: Color = layer.tint
	var transform := fit * Transform2D(layer.affine)
	var inverse := transform.affine_inverse()
	var area: Rect2 = (fit * Rect2(layer.ink)).grow(1.0).intersection(Rect2(Vector2.ZERO,Vector2(SIZE)*SS))
	var w:=img.get_width()-1
	var h:=img.get_height()-1
	for y in range(floori(area.position.y),ceili(area.end.y)):
		for x in range(floori(area.position.x),ceili(area.end.x)):
			var p := inverse * Vector2(x+0.5,y+0.5)-box.position-Vector2(0.5,0.5)
			if p.x < 0.0 or p.y < 0.0 or p.x >= w or p.y >= h: continue
			var tx := floori(p.x)
			var ty := floori(p.y)
			var a := img.get_pixel(tx,ty).lerp(img.get_pixel(tx+1,ty),p.x-tx)
			var b := img.get_pixel(tx,ty+1).lerp(img.get_pixel(tx+1,ty+1),p.x-tx)
			var face := a.lerp(b,p.y-ty)*tint
			if face.a > 0.002: canvas.set_pixel(x,y,canvas.get_pixel(x,y).blend(face))
