extends "res://tests/badge_aperture.gd"
## Compare a few eligible editions in both real award densities and the shop.
## The optical probe is r202's same-position bare-frame comparison, gold only.
const GOLD_GROUP := ["piercing_pea","emergency_repair","fire_spread"]
const ORNAMENT := ["tough_nut","butter_time","pea_pod"]
const MIXED := ["piercing_pea","emergency_repair","fire_spread","tough_nut","butter_time","pea_pod","pea_critical"]
const RANKS := ["gold","gold","blue","gold","gold","purple","blue"]

func _test() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	baseline = args.has("baseline")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800,480) if args.has("small") else Vector2i(1200,720)
	var catalog := MintCatalog.from_baseline()
	# Use a small, eligible mix of dense-language cards when sampling lower
	# grades. These are display fixtures, not generated drops or live prices.
	var rims := args.has("rims")
	var sampler := args.has("sampler") or rims
	var scenes := ["shelf","seven"] if sampler else ["shelf","three","control","seven"]
	for section in scenes:
		var dense: bool = section=="seven"
		var shop: bool = section=="shelf"
		var run := MintRun.new(catalog,631)
		run.level = 8 if shop else (9 if dense else 10)
		if not run.acquire_passive("fire_pea","gold"): return _fail("fire eligibility")
		if dense and not (run.acquire_passive("prepared_choice","gold") and run.acquire_passive("choice_problem","gold")): return _fail("expanded choice")
		var keys: Array = MIXED if dense else (ORNAMENT if section=="control" else GOLD_GROUP)
		if shop: keys = keys+["butter_time"]
		var grades := []
		if rims:
			# Shelf price clearance and blue-on-blue / purple-on-purple reward motifs.
			if shop:
				keys = ["fast_chomper_card","fast_starfruit_card","fast_sunflower_card","strategist"]
				grades = ["gold","gold","blue","blue"]
			else:
				keys = ["split_pea","tough_nut","fire_spread","dissatisfied","princess_knight","orderly_garden","pea_critical"]
				grades = ["blue","blue","purple","blue","blue","purple","gold"]
		elif sampler:
			if shop:
				keys = ["fast_cherry_card","fast_wallnut_card","fast_corn_card","sun_blessing"]
				grades = ["gold","blue","purple","blue"]
			else:
				keys = ["princess_knight","morning_light","slow_chew","piercing_pea","super_wallnut","pea_critical","sun_savings"]
				grades = ["gold","purple","white","blue","blue","purple","purple"]
		var picks := []
		for i in keys.size():
			var rank: String = grades[i] if sampler else (RANKS[i] if dense else "gold")
			if not run.can_offer_passive(keys[i],rank): return _fail("not eligible "+keys[i])
			picks.append({"id":keys[i],"rarity":rank})
		var page
		var cards: Array
		if shop:
			run.coins = 460
			var market := MintIntermission.new(run)
			for offer in picks: offer.merge({"kind":"passive","base_price":220,"price":220})
			market.offers.passives = picks
			page = load("res://scenes/shop.tscn").instantiate()
			page.state = market
			root.add_child(page)
			cards = page.market_cards.passives.map(func(pair):return pair[0])
		else:
			var reward := MintReward.new(run,not dense)
			if reward.offers.size()!=picks.size() or reward.limit!=(3 if dense else 1): return _fail("choice capacity")
			reward.offers = picks
			page = load("res://scenes/reward.tscn").instantiate()
			page.state = reward
			root.add_child(page)
			cards = page.cards
		await _wait(0.72)
		if not await _optics(section,cards,picks): return _fail("bounds or bright edge: "+section)
		var before := run.passives.duplicate()
		if shop:
			_move(cards[0].get_global_rect().get_center())
			_click(cards[0],MOUSE_BUTTON_RIGHT)
			await _wait(0.28)
			if not cards[0].locked or not cards[0].seal.visible or not page.tip.visible or page.tip.source!=cards[0]: return _fail("lock")
			if sampler: _shot("shelf-locked")
			_click(cards[0],MOUSE_BUTTON_RIGHT)
			_move(Vector2(7,440))
			await _wait(0.22)
			if cards[0].locked or page.tip.visible or run.coins!=460: return _fail("unlock or wallet")
		else:
			var limit: int = page.state.limit
			for i in limit:
				_move(cards[i].get_global_rect().get_center())
				_click(cards[i],MOUSE_BUTTON_LEFT)
				await _wait(0.13)
			var title: String = page.get_node("DetailTitle").text
			var body: String = page.get_node("Description").text
			_move(cards[limit].get_global_rect().get_center())
			await _wait(0.13)
			if page.preview_index!=limit or page.get_node("Description").text==body: return _fail("preview")
			if sampler: _shot("seven-preview")
			_move(Vector2(9,442))
			cards[limit].grab_focus()
			await _wait(0.13)
			if page.preview_index!=limit: return _fail("focus")
			page.get_node("Actions/Confirm").grab_focus()
			await _wait(0.25)
			if page.get_node("DetailTitle").text!=title or page.get_node("Description").text!=body or page.state.chosen!=range(limit): return _fail("restore preview")
			for i in limit:
				if not cards[i].seal.visible: return _fail("selected")
			_shot(section+"-chosen")
		if before!=run.passives: return _fail("unclaimed ability changed")
		page.queue_free()
		await process_frame
		await process_frame
	var report := FileAccess.open(out.path_join("groups.json"),FileAccess.WRITE)
	report.store_string(JSON.stringify(data))
	report.close()
	var suite := " mixed shelf / 7 choose 3" if sampler else " shelf / 3 choose 1 / 7 choose 3"
	print("PASS: ",root.get_texture().get_image().get_size(),suite,", focus, preview, lock, price, bounds; baseline=",baseline)
	quit()

func _optics(section: String,cards: Array,picks: Array) -> bool:
	_shot(section)
	var painted := root.get_texture().get_image()
	var dims := {}
	for i in cards.size():
		var c: MintCard = cards[i]
		if c.id!=picks[i].id or c.visual!=picks[i].rarity or c.portrait.stretch_mode!=TextureRect.STRETCH_KEEP_ASPECT_CENTERED: return false
		var label: Label = c.caption
		var width := label.get_theme_font("font").get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,label.get_theme_font_size("font_size")).x
		if width>label.size.x or label.get_visible_line_count()!=1 or label.get_line_count()!=1: return false
		if c.market_listing and (not c.coin_mark.visible or c.footer.text!="220"): return false
		var img := c.portrait.texture as AtlasTexture
		if img==null: return false
		var box := c.portrait.get_rect()
		var tex := img.get_size()
		var fit := tex*minf(box.size.x/tex.x,box.size.y/tex.y)
		var shape := Rect2(box.get_center()-fit*0.5,fit)
		if shape.end.y>label.position.y: return false
		dims[c.id]=[img.atlas.resource_path,_r(img.region),c.visual,c.surface.texture.resource_path,_r(c.get_global_rect()),_r(shape),_r(label.get_rect()),width]
		c.portrait.hide()
	await RenderingServer.frame_post_draw
	_shot(section+"-bare")
	var bare := root.get_texture().get_image()
	var counts := {}
	for c: MintCard in cards:
		if c.visual=="gold": counts[c.id]=_covered(c,painted,bare)
		c.portrait.show()
	await RenderingServer.frame_post_draw
	print("MOTION ",section," bright gold covered ",counts)
	data[section]=[dims,counts]
	return baseline or counts.values().max()==0
