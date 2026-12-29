extends "res://tests/market_roundtrip.gd"
## Measure the actual painted area of each list icon, not the unclipped layout
## rectangle. The full pose must stay in the preview and placement ghost.
func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty(): return _fail("temporary directory")
	dest = args[0]
	if not _isolated(): return _fail("refused live profile")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800,480) if args.has("small") else Vector2i(1200,720)
	game = load("res://scenes/campaign.tscn").instantiate()
	game.storage = storage
	root.add_child(game)
	game._start_campaign(MintCatalog.from_baseline().tuning.DEFAULT_PLANT_LOADOUT)
	await _frames(9)
	var key := InputEventKey.new()
	key.keycode = KEY_K
	key.ctrl_pressed = true
	key.shift_pressed = true
	key.pressed = true
	root.push_input(key,true)
	await _frames(2)
	if not game.developer_menu_visible: return _fail("menu")
	var rng: int = game.run.rng.state
	_click(_button(game.panel,"放置僵尸"))
	await _frames(3)
	var page = game.modal.get_node("DeveloperBrowser")
	if not game.battle_view.suspended or page.shown.size()!=17: return _fail("catalog")
	var spans := {}
	var scale_px := root.get_final_transform().x.length()
	if not is_equal_approx(scale_px*1000.0,root.size.x): return _fail("root transform "+str(scale_px))
	for tile in page.shown:
		var art: TextureRect = tile.art
		var box := art.get_rect()
		var hovered := box.grow_individual(box.size.x*0.045,box.size.y*0.045,box.size.x*0.045,box.size.y*0.045)
		if not Rect2(Vector2.ZERO,tile.size).encloses(hovered) or hovered.intersects(tile.title.get_rect()): return _fail("fit "+tile.entry.id)
		if art.stretch_mode!=TextureRect.STRETCH_KEEP_ASPECT_CENTERED: return _fail("aspect")
		var source := art.texture.get_size()
		var ink := art.texture.get_image().get_used_rect()
		if ink.size==Vector2i.ZERO or not Rect2i(Vector2i.ZERO,Vector2i(source)).encloses(ink): return _fail("crop")
		var fit := minf(box.size.x/source.x,box.size.y/source.y)
		spans[tile.entry.id] = (Vector2(ink.size)*fit*scale_px).round()
	print("MOTION ",root.size," viewport scale ",scale_px," ink px before hover ",spans)
	if not args.has("baseline") and spans.winged.y<0.79*spans.normal.y: return _fail("undersized winged tile")
	page.categories.select(4)
	page.categories.item_selected.emit(4)
	await _frames(4)
	if page.shown.size()!=5: return _fail("boss entries")
	for tile in page.shown:
		if tile.entry.id not in ["winged","gargantuar"]: continue
		_click(tile)
		await _frames(6)
		if page.selected!=tile or page.art.texture!=tile.entry.art or page.description.text!=tile.entry.details: return _fail("identity")
		if not tile.ribbon.visible or absf(tile.art.scale.x-1.09)>0.001: return _fail("hover")
		if tile.entry.id=="winged":
			if page.art.texture!=MintWingedArt.beats()[0].texture: return _fail("preview switched")
			if not args.has("baseline") and tile.art.texture!=MintWingedArt.beats()[2].texture: return _fail("compact pose")
			await _shot("winged")
	_point(Vector2(11,480))
	await _frames(6)
	await _shot("group")
	page.categories.select(0)
	page.search.text = "铁桶"
	page.search.text_changed.emit("铁桶")
	await _frames(2)
	if page.shown.size()!=2 or page.shown[0].entry.id!="buckethead": return _fail("search")
	_click(page.shown[0])
	page.quantity.value = 3
	if game.run.rng.state!=rng: return _fail("RNG")
	_click(page.action)
	await _frames(2)
	var battle = game.battle_view
	battle.set_physics_process(false)
	_press(battle.projection.point(Vector2(697,361)),MOUSE_BUTTON_LEFT)
	var wave: Array[MintZombie] = game.battle.zombies
	if wave.size()!=3 or not wave.all(func(z: MintZombie): return z.id=="buckethead" and z.row==2): return _fail("selection")
	_press(Vector2(690,360),MOUSE_BUTTON_RIGHT)
	if not battle.developer_spawn.is_empty(): return _fail("cancel")
	print("PASS: isolated profile, 17 fitted entries, boss hover and preview, search, RNG, three placed and cancel")
	quit()
