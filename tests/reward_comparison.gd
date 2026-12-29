extends SceneTree
## Drive the real reward controls; no writes to slots.
const THREE := ["slow_chew:white","membership_card:blue","triple_corn:gold"]
const SEVEN := ["pea_pod:blue","digestive_tablet:blue","fast_corn_card:purple","satellite_orbit:white",
	"orderly_garden:purple","plump_corn:purple","tough_nut:blue"]
var folder: String
var baseline: bool
var view
var model: MintReward
var body: Label
var heading: Label
var stale := 0
var shifted := 0

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var args := OS.get_cmdline_user_args()
	folder = args[0]
	baseline = args.has("baseline")
	if args.has("fixture"):
		var base := folder.replace("\\","/").simplify_path()
		var path := ProjectSettings.globalize_path("user://").simplify_path().trim_suffix("/")
		var slots := ProjectSettings.globalize_path(MintSaveSlots.new().directory).simplify_path()
		if not base.get_file().begins_with("MintWalk-") or path != base.path_join("PVZ Mint Godot") or slots != path.path_join("saves"):
			return _fail("user data not inside this disposable fixture")
		print("MOTION user:// = <fixture>/PVZ Mint Godot; slot directory = <fixture>/PVZ Mint Godot/saves")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1200,720) if args.has("wide") else Vector2i(800,480)
	var catalog := MintCatalog.from_baseline()
	if args.has("sweep"):
		await _sweep(catalog)
		return
	if args.has("shop"):
		await _shop(catalog)
		return
	for choices: Array in [THREE,SEVEN]:
		var packed := choices.size() > 3
		var run := MintRun.new(catalog,147)
		run.passives = {"prepared_choice":"gold","choice_problem":"gold","dissatisfied":"white"} if packed else {"dissatisfied":"white"}
		model = MintReward.new(run,false)
		if model.offers.size() != choices.size(): return _fail("real offer count")
		for i in choices.size():
			var pair: PackedStringArray = choices[i].split(":")
			if not run.can_offer_passive(pair[0],pair[1]): return _fail("not eligible: " + choices[i])
			model.offers[i] = {"id":pair[0],"rarity":pair[1]}
		view = load("res://scenes/reward.tscn").instantiate()
		view.state = model
		root.add_child(view)
		body = view.get_node("Description")
		heading = view.get_node("DetailTitle")
		await process_frame
		var count := model.limit
		var chosen_count := run.passives.size()
		var prefix := "seven-" if packed else "three-"
		_move(Vector2(20,390))
		await _frame(prefix+"idle")
		for i in count:
			_click(view.cards[i])
		_move(Vector2(20,390))
		await _frame(prefix+"chosen")
		if model.chosen.size() != count or not _matches(count-1) or run.passives.size() != chosen_count:
			return _fail("selection before comparison")
		for i in count:
			var picked: MintCard = view.cards[i]
			if not picked.selected or not picked.seal.visible: return _fail("missing choice")
			if not picked.surface.modulate.is_equal_approx(Color.WHITE): shifted += 1
		var first: String = catalog.passives[model.offers[0].id].name
		_move(view.cards[count].get_global_rect().get_center())
		await _frame(prefix+"preview")
		if not _matches(count) or model.chosen.size() != count or not 0 in model.chosen:
			return _fail("preview changed picked cards")
		if not baseline and not heading.text.contains(first): return _fail("missing replacement warning")
		_move(view.get_node("Actions/Confirm").get_global_rect().get_center())
		await _frame(prefix+"return")
		if not _matches(count-1): stale += 1
		_click(view.cards[count])
		_move(Vector2(20,390))
		await _frame(prefix+"swap")
		if 0 in model.chosen or model.chosen.back() != count or not _matches(count):
			return _fail("wrong replacement")
		view.cards[count+1].grab_focus()
		await process_frame
		if not _matches(count+1): return _fail("keyboard preview")
		view.get_node("Actions/Confirm").grab_focus()
		await process_frame
		if not _matches(count): stale += 1
		_click(view.cards[count])
		_move(Vector2(20,390))
		await _frame(prefix+"cancel")
		if packed:
			if model.chosen.size() != 2 or not _matches(count-1): stale += 1
		elif not model.chosen.is_empty() or not view.get_node("Actions/Confirm").disabled or _matches(count): stale += 1
		if packed:
			_click(view.get_node("Actions/Refresh"))
			await process_frame
			if model.refreshes != 0 or not model.chosen.is_empty() or not view.get_node("Actions/Confirm").disabled or run.passives.size() != chosen_count:
				return _fail("refresh changed claim")
		else:
			_click(view.cards[2])
			_click(view.get_node("Actions/Confirm"))
			if run.passives.get("triple_corn") != "gold" or run.passives.size() != chosen_count+1 or not model.chosen.is_empty():
				return _fail("claim mismatch")
		root.remove_child(view)
		view.queue_free()
	print("MOTION stale readout after mouse/key/cancel ",stale,"/6; inherited tint on selected art ",shifted,"/4")
	if not baseline and (stale > 0 or shifted > 0): return _fail("selected art or description mismatch")
	print("PASS: baseline measurement only" if baseline else "PASS: mouse, focus, preview, FIFO, cancel, refresh and claim in mixed 3/7-card offers")
	quit()

func _sweep(catalog: MintCatalog) -> void:
	var run := MintRun.new(catalog,952)
	model = MintReward.new(run,false)
	model.offers[0] = {"id":"auto_collect_sun","rarity":catalog.passives.auto_collect_sun.rarities[0]}
	model.toggle(0)
	view = load("res://scenes/reward.tscn").instantiate()
	view.state = model
	root.add_child(view)
	await process_frame
	heading = view.get_node("DetailTitle")
	body = view.get_node("Description")
	var font := heading.get_theme_font("font")
	var width := 0.0
	var count := 0
	var max_lines := 0
	for id: String in catalog.passives:
		var def: Dictionary = catalog.passives[id]
		for rarity: String in def.rarities:
			view._description({"id":id,"rarity":rarity})
			var span := font.get_string_size(heading.text, HORIZONTAL_ALIGNMENT_LEFT,-1,heading.get_theme_font_size("font_size")).x
			width = maxf(width,span)
			max_lines = maxi(max_lines,body.get_line_count())
			if span > heading.size.x or body.get_line_count() > body.get_visible_line_count() or body.text != catalog.description(def,rarity):
				return _fail("description clipped: "+id+":"+rarity)
			count += 1
	print("MOTION widest heading ",width," / ",heading.size.x,", body up to ",max_lines," lines")
	print("PASS: %d real descriptions and replacement headers" % count)
	quit()

func _shop(catalog: MintCatalog) -> void:
	var run := MintRun.new(catalog,148)
	run.level = 8
	run.coins = 420
	var market := MintIntermission.new(run)
	var shop = load("res://scenes/shop.tscn").instantiate()
	shop.state = market
	root.add_child(shop)
	var offers := THREE + SEVEN
	for first in range(0,offers.size(),4):
		market.offers.passives = []
		for code: String in offers.slice(first,first+4):
			var pair := code.split(":")
			market.offers.passives.append({"kind":"passive","id":pair[0],"rarity":pair[1],"price":42})
		shop.update_market(false)
		await process_frame
		for i in market.offers.passives.size():
			var card: MintCard = shop.market_cards.passives[i][0]
			_move(card.get_global_rect().get_center())
			card.secondary_pressed.emit()
			await _frame("shop-%d" % (first+i))
			if not card.locked or not card.coin_mark.visible or shop.tip.source != card or shop.tip.get_global_rect().intersects(shop.get_node("Rack/Upper").get_global_rect()):
				return _fail("shop state "+card.id)
			card.secondary_pressed.emit()
			_move(Vector2(20,390))
			if card.locked or shop.tip.visible or run.coins != 420: return _fail("shop recovery")
	print("PASS: same ten editions, lock, leave, visible prices, no purchases")
	quit()

func _matches(i: int) -> bool:
	var offer: Dictionary = model.offers[i]
	var def: Dictionary = model.run.catalog.passives[offer.id]
	return heading.text.begins_with(def.name) and body.text == model.run.catalog.description(def,offer.rarity) and body.get_line_count() == body.get_visible_line_count()

func _move(point: Vector2) -> void:
	var move := InputEventMouseMotion.new()
	move.position = point
	root.push_input(move,true)

func _click(control: Control) -> void:
	var point := control.get_global_rect().get_center()
	_move(point)
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event,true)

func _frame(label: String) -> void:
	await create_timer(0.31).timeout
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(folder.path_join(label+".png")) != OK: _fail("capture")

func _fail(note: String) -> void:
	printerr("FAIL: " + note)
	quit(1)
