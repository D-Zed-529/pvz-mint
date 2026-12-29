extends "res://tests/market_roundtrip.gd"
## Staged late-run stock. Real hover, right-click lock, keyboard focus,
## scrolling, multiline text and release; no purchases or slot writes.
func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty(): return _fail("temporary output")
	dest = args[0]
	if not _isolated(): return _fail("live profile")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800,480) if "small" in args else Vector2i(1200,720)
	var catalog := MintCatalog.from_baseline()
	var run := MintRun.new(catalog,313)
	run.level = 19
	run.coins = 11
	var blanks := ["satellite_orbit","high_risk_mine","thorn_nut","split_pea"]
	for id: String in catalog.passives:
		if id not in blanks and run.passives.size()<24: run.passives[id]=catalog.passives[id].rarities[0]
	run.add_item("watering_can","white")
	var shop := MintIntermission.new(run)
	shop.offers.passives.clear()
	shop.offers.items.clear()
	for id: String in blanks:
		shop.offers.passives.append({"kind":"passive","id":id,"rarity":"gold","price":220})
	for id: String in ["time_hourglass","sun_battery","shopping_catalog","mint"]:
		shop.offers.items.append({"kind":"item","id":id,"rarity":"gold","price":88})
	var v = load("res://scenes/shop.tscn").instantiate()
	v.state = shop
	root.add_child(v)
	await _frames(15)
	var list: ScrollContainer = v.get_node("Build/List")
	list.scroll_vertical = 57
	await _frames(3)
	var stored := list.scroll_vertical
	var height := list.size.y
	var rng: int = run.rng.state
	if stored!=57: return _fail("not scrolled")
	for trip in [["passives",0,"long"],["items",3,"short"],["passives",1,"mine"]]:
		var card: MintCard = v.market_cards[trip[0]][trip[1]][0]
		var desk = v.tip
		_click(card,MOUSE_BUTTON_RIGHT)
		await _frames(10)
		var body: Label = desk.description
		var data: Dictionary = catalog.get(trip[0])[card.id]
		if not desk.visible or desk.source!=card or not card.locked or body.text!=catalog.description(data,"gold"):
			return _fail("wrong tip or lock: "+card.id)
		var box: Rect2 = desk.get_global_rect()
		if not v.get_global_rect().encloses(box) or list.get_global_rect().intersects(box): return _fail("list covers tooltip")
		for label: Label in [body,desk.heading,desk.details]:
			if label.get_visible_line_count()<label.get_line_count() or not box.encloses(label.get_global_rect()): return _fail("truncated "+card.id)
		for section in ["passives","items"]:
			for offer in v.market_cards[section]:
				if offer[0].get_global_rect().intersects(box): return _fail("other offer obscured")
		for zone in ["Build/Title","Build/Count","Buttons","Bag"]:
			if box.intersects(v.get_node(zone).get_global_rect()): return _fail("covered "+zone)
		print("MOTION ",root.size," ",card.id," lines=",body.get_line_count()," tip=",box," list=",list.size," offset=",list.scroll_vertical)
		if trip[2]!="mine": await _shot(trip[2])
		_click(card,MOUSE_BUTTON_RIGHT)
		_point(Vector2(10,10))
		await _frames(5)
		if card.locked or desk.visible or list.scroll_vertical!=stored or list.size.y!=height: return _fail("did not dismiss/restore "+card.id)
	var other: MintCard = v.market_cards.passives[0][0]
	if other.focus_mode!=Control.FOCUS_NONE:
		other.grab_focus()
		await _frames(2)
		if not v.tip.visible or v.tip.source!=other: return _fail("keyboard")
		other.release_focus()
		await _frames(2)
		if v.tip.visible: return _fail("focus release")
		print("MOTION keyboard focus and release")
	if run.coins!=11 or rng!=run.rng.state or list.scroll_vertical!=stored: return _fail("wallet, RNG or scroll mutation")
	print("PASS: dense ledger, full long/short descriptions, real lock/unlock, unclipped stock, offset restored")
	quit()
