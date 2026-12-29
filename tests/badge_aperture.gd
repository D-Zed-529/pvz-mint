extends SceneTree
## Gold folio vs ornate controls in the actual market and reward. Do not
## substitute a standalone card: both scenes own their title and mark layout.
const IDS := ["triple_corn","fast_corn_card","plump_corn","fast_wallnut_card"]
var baseline := false
var out: String
var data := {}

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	baseline = args.has("baseline")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800,480) if args.has("small") else Vector2i(1200,720)
	var catalog := MintCatalog.from_baseline()
	var run := MintRun.new(catalog,607)
	run.level = 8
	run.coins = 450
	var shop := MintIntermission.new(run)
	shop.offers.passives = []
	for id in IDS:
		if not run.can_offer_passive(id,"gold"): return _fail("not eligible "+id)
		shop.offers.passives.append({"kind":"passive","id":id,"rarity":"gold","price":42})
	var market = load("res://scenes/shop.tscn").instantiate()
	market.state = shop
	root.add_child(market)
	await _wait(0.45)
	var offers: Array = market.market_cards.passives.map(func(pair): return pair[0])
	if offers.size()!=4 or not await _bounds("shop",offers): return _fail("market layout")
	var tip: String = catalog.description(catalog.passives[IDS[0]],"gold")
	_move(offers[0].get_global_rect().get_center())
	_click(offers[0],MOUSE_BUTTON_RIGHT)
	await _wait(0.27)
	if not offers[0].locked or not offers[0].seal.visible or not market.tip.visible or market.tip.description.text!=tip:
		return _fail("market lock and tooltip")
	_move(Vector2(24,400))
	await _wait(0.22)
	_shot("locked")
	if market.tip.visible or run.coins!=450: return _fail("tooltip exit or price")
	market.queue_free()
	await process_frame
	await process_frame
	var reward := MintReward.new(MintRun.new(catalog,608),true)
	if reward.offers.size()!=3: return _fail("gold offer count")
	for i in 3: reward.offers[i] = {"id":IDS[i],"rarity":"gold"}
	var view = load("res://scenes/reward.tscn").instantiate()
	view.state = reward
	root.add_child(view)
	await _wait(0.75)
	if not await _bounds("reward",view.cards): return _fail("reward layout")
	var point: Vector2 = view.cards[0].get_global_rect().get_center()
	_move(point)
	_click(view.cards[0],MOUSE_BUTTON_LEFT)
	await _wait(0.3)
	_move(view.cards[1].get_global_rect().get_center())
	await _wait(0.25)
	if view.get_node("Description").text!=catalog.description(catalog.passives[IDS[1]],"gold"): return _fail("hover")
	_move(Vector2(20,420))
	view.cards[1].grab_focus()
	await _wait(0.25)
	if view.get_node("Description").text!=catalog.description(catalog.passives[IDS[1]],"gold"): return _fail("keyboard")
	view.get_node("Actions/Confirm").grab_focus()
	await _wait(0.25)
	if reward.chosen!=[0] or not view.cards[0].seal.visible or view.get_node("Description").text!=tip or not reward.run.passives.is_empty():
		return _fail("chosen state or preview restore")
	_shot("chosen")
	view.queue_free()
	await process_frame
	await process_frame
	# Separate control: same tall foil, no diagonal projection into the rim.
	var check := MintReward.new(MintRun.new(catalog,609),true)
	for i in 3: check.offers[i] = {"id":IDS[3-i],"rarity":"gold"}
	var control = load("res://scenes/reward.tscn").instantiate()
	control.state = check
	root.add_child(control)
	await _wait(0.8)
	if not await _bounds("control",control.cards): return _fail("control layout")
	var record := FileAccess.open(out.path_join("aperture.json"),FileAccess.WRITE)
	record.store_string(JSON.stringify(data))
	record.close()
	print("PASS: ",root.get_texture().get_image().get_size()," shop and reward portraits, text, lock, hover, focus and return")
	quit()

func _bounds(kind: String,cards: Array) -> bool:
	var results := {}
	_shot(kind)
	var painted := root.get_texture().get_image()
	for i in cards.size():
		var c: MintCard = cards[i]
		var img := c.portrait.texture
		if c.id!=IDS[3-i if kind=="control" else i] or c.visual!="gold" or c.portrait.stretch_mode!=TextureRect.STRETCH_KEEP_ASPECT_CENTERED: return false
		var label := c.caption
		var font := label.get_theme_font("font")
		var title := font.get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,label.get_theme_font_size("font_size"))
		var box := c.portrait.get_rect()
		var tex := img.get_size()
		var scale := minf(box.size.x/tex.x,box.size.y/tex.y)
		var pixels := img.get_image()
		if pixels.is_compressed(): pixels.decompress()
		var ink := Rect2(pixels.get_used_rect())
		var shape := Rect2(box.get_center()+(ink.position-tex*0.5)*scale,ink.size*scale)
		if not box.grow(0.01).encloses(shape) or shape.end.y>label.position.y or title.x>label.size.x or label.get_line_count()!=1 or label.get_visible_line_count()!=1: return false
		results[c.id]=[c.surface.texture.resource_path,_r(c.get_global_rect()),_r(box),_r(shape),_r(label.get_rect()),[title.x,title.y],label.text]
		c.portrait.hide()
	await RenderingServer.frame_post_draw
	_shot(kind+"-frame")
	var bare := root.get_texture().get_image()
	var measured := {}
	for c in cards:
		measured[c.id] = _covered(c,painted,bare)
	print("MOTION gilding ",kind," ",measured)
	if not baseline and measured.values().max()>0: return false
	for c in cards:
		c.portrait.show()
		c.caption.clip_text = false
	await RenderingServer.frame_post_draw
	_shot(kind+"-unclipped")
	for c in cards: c.caption.clip_text = true
	data[kind]=results
	await RenderingServer.frame_post_draw
	return true

# Native-pixel optical check. Require a visible change over bright gold
# on the bare frame; ignore the low-amplitude foil sweep between draws.
func _covered(card: MintCard, painted: Image, bare: Image) -> int:
	var factor := float(painted.get_width()) / 1000.0
	var box := card.portrait.get_global_rect()
	var hits := 0
	for row in range(roundi(box.position.y*factor),roundi(box.end.y*factor)):
		for col in range(roundi(box.position.x*factor),roundi(box.end.x*factor)):
			var base := bare.get_pixel(col,row)
			if base.r8<135 or base.g8<80 or base.r8<=1.4*base.b8: continue
			var ink := painted.get_pixel(col,row)
			if maxi(abs(ink.r8-base.r8),maxi(abs(ink.g8-base.g8),abs(ink.b8-base.b8)))>28: hits+=1
	return hits

func _r(r: Rect2) -> Array:
	return [r.position.x,r.position.y,r.size.x,r.size.y]

func _move(at: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = at
	root.push_input(event,true)

func _click(card: MintCard,button: MouseButton) -> void:
	for down in [true,false]:
		var ev := InputEventMouseButton.new()
		ev.position = card.get_global_rect().get_center()
		ev.button_index = button
		ev.pressed = down
		root.push_input(ev,true)

func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout
	await RenderingServer.frame_post_draw

func _shot(label: String) -> void:
	if root.get_texture().get_image().save_png(out.path_join(label+".png"))!=OK: _fail("save "+label)

func _fail(reason: String) -> void:
	printerr("FAIL: ",reason)
	quit(1)
