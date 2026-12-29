extends SceneTree
## Native HUD and market, same six stacks. Copy without moving the pointer;
## consume across digit boundaries, then sell an entire stack and check reflow.
const STACKS := [["garlic","white",1],["first_aid","blue",9],["mint","purple",10],
	["copy_glove","gold",99],["mint","gold",100],["time_hourglass","gold",888]]
var out: String
var baseline: bool
var notes := []
var geometry := []

func _initialize() -> void:
	call_deferred("_test")

func _run() -> MintRun:
	var run := MintRun.new(MintCatalog.from_baseline(),604)
	run.passives = {"prepared_bag":"gold","trade_genius":"gold"}
	return run

func _load_bag(run: MintRun) -> void:
	for stack in STACKS:
		run.add_item(stack[0],stack[1],stack[2])

func _test() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	baseline = args.has("baseline")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800,480) if args.has("small") else Vector2i(1200,720)
	var run := _run()
	var model := MintBattle.new(run)
	model.waves.next_regular_ms = 45000.0
	model.next_sky = 45000.0
	var field = load("res://scenes/battle.tscn").instantiate()
	field.state = model
	root.add_child(field)
	var hud = field.hud
	await _draw(3)
	if not hud.bag_slots[0].disabled: return _fail("empty")
	_load_bag(run)
	await _draw(3)
	if hud.bag_slots.size()!=6: return _fail("capacity")
	for i in 6:
		var slot = hud.bag_slots[i]
		if slot.count.text!=("99+" if STACKS[i][2]>=100 else str(STACKS[i][2])) or slot.keycap.text!=str(i+1):
			return _fail("count or hotkey")
		_measure(slot.count,slot.emblem,slot.size,false)
	_shot("rail")
	var slot = hud.bag_slots[4]
	_move(slot.get_global_rect().get_center())
	await create_timer(MintHoverNote.DELAY + 0.10).timeout
	await _draw(2)
	if not _inside(hud.hint,slot,field) or not hud.hint.title.text.contains("×100"): return _fail("real hover")
	_shot("hover")
	_key(KEY_4)
	_key(KEY_5)
	await _draw(5)
	if run.active_items["mint|gold"]!=101 or run.active_items["copy_glove|gold"]!=98 or slot.previous_qty!=101:
		return _fail("glove copy")
	if not _inside(hud.hint,slot,field) or not hud.hint.title.text.contains("×101"): notes.append("stale copy count")
	if not hud.hint.title.text.contains(MintGardenFinish.RANK.gold): notes.append("missing rank")
	if not baseline and hud.hint.title.position.y<24.0: return _fail("rank under tack")
	print("MOTION hover ",hud.hint.title.text," actual ",run.active_items["mint|gold"])
	_shot("copied")
	for index in [5,5,3]:
		_key(KEY_5 if index==5 else KEY_3)
		_click(Vector2(475,312))
		await _draw(4)
	if run.active_items["mint|gold"]!=99 or run.active_items["mint|purple"]!=9 or model.mint_until<=model.now:
		return _fail("actual use")
	if hud.bag_slots[4].count.text!="99" or hud.bag_slots[2].count.text!="9": return _fail("digit change")
	for i in [2,4]: _measure(hud.bag_slots[i].count,hud.bag_slots[i].emblem,hud.bag_slots[i].size,false)
	_shot("used")
	var last = hud.bag_slots[5]
	_move(last.get_global_rect().get_center())
	await create_timer(MintHoverNote.DELAY + 0.10).timeout
	await _draw(2)
	if not _inside(hud.hint,last,field) or not hud.hint.title.text.contains("×888") or hud.hint.body.text!=run.catalog.description(run.catalog.items.time_hourglass,"gold"):
		return _fail("long item")
	_shot("rail-long")
	field.suspended = true
	await _draw(2)
	if hud.hint.visible or not last.disabled: return _fail("pause")
	print("MOTION battle ",geometry," counts ",run.active_items.values()," mint ",model.mint_until)
	geometry.clear()
	root.remove_child(field)
	field.queue_free()
	run = _run()
	_load_bag(run)
	var shop := MintIntermission.new(run)
	var store = load("res://scenes/shop.tscn").instantiate()
	store.state = shop
	root.add_child(store)
	_move(Vector2(5,5))
	await _draw(11)
	var pockets := store.get_node("Bag/Inventory/Slots") as HBoxContainer
	for i in 6:
		var card: MintCard = pockets.get_child(i)
		if card.footer.text!="×%d"%STACKS[i][2] or card.visual!=STACKS[i][1]: return _fail("exact ledger")
		_measure(card.footer,card.portrait,card.size,true)
	print("MOTION market ",geometry)
	_shot("ledger")
	var long_card := pockets.get_child(5) as MintCard
	long_card.grab_focus()
	await _draw(5)
	if not long_card.has_focus() or not _inside(store.tip,long_card,store) or not store.tip.details.text.contains("×888") or not store.tip.details.text.contains(MintGardenFinish.RANK.gold):
		return _fail("shop focus")
	_shot("ledger-long")
	var first := pockets.get_child(0) as MintCard
	var spot := first.get_global_rect().get_center()
	_move(spot)
	await _draw(4)
	_click(spot)
	await _draw(4)
	if shop.selected_key!="garlic|white" or not _inside(store.tip,first,store) or not store.tip.details.text.contains("×1"): return _fail("select")
	var before := run.coins
	var sell := store.get_node("Buttons/Sell") as Button
	_move(sell.get_global_rect().get_center())
	_click(sell.get_global_rect().get_center())
	await _draw(6)
	if run.coins<=before or run.shop_sale_available or run.active_items.size()!=5 or run.active_items.has("garlic|white"):
		return _fail("sell one stack")
	var replacement := pockets.get_child(0) as MintCard
	_move(replacement.get_global_rect().get_center())
	await _draw(6)
	if not _inside(store.tip,replacement,store) or store.tip.heading.text!=run.catalog.items.first_aid.name or not store.tip.details.text.contains("×9") or not store.tip.details.text.contains(MintGardenFinish.RANK.blue):
		return _fail("shifted quantity")
	if replacement.footer.text!="×9" or not (pockets.get_child(5) as Button).disabled: return _fail("slot order")
	_shot("sold")
	print("MOTION ",root.get_texture().get_image().get_size()," missed ",notes," exact stack sale ",run.coins-before)
	if not baseline and not notes.is_empty(): return _fail(str(notes))
	print("PASS: observed baseline" if baseline else "PASS: live stack, copy, use, rank, focus, sale and reorder")
	quit()

func _measure(label: Label, icon: TextureRect, extent: Vector2, market: bool) -> void:
	var font := label.get_theme_font("font")
	var width := ceilf(font.get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,label.get_theme_font_size("font_size")).x)
	var box := label.get_rect()
	var ink := Rect2(box.end.x-width,box.position.y,width,box.size.y) if not market else Rect2(box.get_center().x-width*0.5,box.position.y,width,box.size.y)
	var overlap := ink.intersection(icon.get_rect()).size
	geometry.append([label.text,width,box,overlap])
	if overlap.x>0.1 and overlap.y>0.1: notes.append("overlap "+label.text)
	if width>box.size.x+0.1 or not Rect2(Vector2.ZERO,extent).grow(0.1).encloses(ink): notes.append("overrun "+label.text)

func _inside(paper: Control, anchor: Control, host: Control) -> bool:
	return paper.visible and paper.get("source")==anchor and Rect2(Vector2.ZERO,host.size).encloses(paper.get_global_rect()) and not paper.get_global_rect().intersects(anchor.get_global_rect())

func _move(point: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = point
	root.push_input(event,true)

func _key(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	root.push_input(event,true)

func _click(point: Vector2) -> void:
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event,true)

func _draw(frames: int) -> void:
	for i in frames: await RenderingServer.frame_post_draw

func _shot(key: String) -> void:
	if root.get_texture().get_image().save_png(out.path_join(key+".png"))!=OK: _fail(key)

func _fail(reason: String) -> void:
	printerr("FAIL: ",reason)
	quit(1)
