extends SceneTree

const ID := "thorn_burst"
const APPROVED := "res://assets/ui/passive_badges/thorn_burst.png"

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var library := root.get_node("Library")
	var catalog: MintCatalog = library.catalog
	var materials = load("res://scripts/ui/materials.gd")
	var regular: Texture2D = materials.emblem("passive", ID)
	var compact: Texture2D = materials.compact_emblem("passive", ID)
	if regular == null or regular.resource_path != APPROVED or compact != regular:
		return _fail("full and compact badge must resolve the approved PNG")
	if regular.get_size() != Vector2(256, 256):
		return _fail("approved bitmap size changed")
	var run := MintRun.new(catalog, 51)
	run.plant_loadout = ["wallnut","peashooter"]
	run.coins = 450 
	run.passives = {"thorn_nut":"white"}
	run.apply_wisdom({ID:true})
	var reward := MintReward.new(run, false, false, [{"id":ID,"rarity":"gold"}])
	var view = load("res://scenes/reward.tscn").instantiate()
	view.state = reward
	root.add_child(view)
	await process_frame
	if view.cards.size() != 1 or view.cards[0].id != ID or view.cards[0].portrait.texture.resource_path != APPROVED:
		return _fail("actual reward card does not render approved PNG")
	view.queue_free()
	await process_frame
	var shop := MintIntermission.new(run)
	shop.offers.passives = [{"kind":"passive","id":ID,"rarity":"gold","price":100}]
	var market = load("res://scenes/shop.tscn").instantiate()
	market.state = shop
	root.add_child(market)
	await process_frame
	if market.market_cards.passives.size() != 1:
		return _fail("shop listing missing")
	var card = market.market_cards.passives[0][0]
	if card.id != ID or card.portrait.texture.resource_path != APPROVED:
		return _fail("actual shop listing uses another texture")
	card.mouse_entered.emit()
	await process_frame
	if not market.tip.visible or market.tip.description.text != catalog.description(catalog.passives[ID],"gold"):
		return _fail("shop tooltip mismatch")
	run.acquire_passive(ID,"gold")
	market._render_owned()
	await process_frame
	var list: Node = market.get_node("Build/List/Owned")
	if list.get_child_count() != 2 or not _has_texture(list,regular):
		return _fail("actual shop owned ability list missing approved compact badge")
	market.queue_free()
	await process_frame
	var pause = load("res://scripts/ui/pause_page.gd").new()
	root.add_child(pause)
	var callbacks: Array[Callable] = []
	for i in 5: callbacks.append(func() -> void: pass)
	pause.build(run,1,false,callbacks)
	await process_frame
	var row := _stock_row(pause.ability_list)
	if row == null or row.icon != regular or row.text != catalog.passives[ID].name:
		return _fail("actual paused ability list uses another icon")
	row.mouse_entered.emit()
	await process_frame
	if not pause.tip.visible or pause.tip.description.text != catalog.description(catalog.passives[ID],"gold"):
		return _fail("paused ability tooltip mismatch")
	pause.queue_free()
	await process_frame
	print("PASS thorn_burst: exact PNG in real reward, shop market, owned ability list and pause inventory; matching reuse tooltips")
	quit()

func _has_texture(node: Node, approved: Texture2D) -> bool:
	if node is TextureRect and node.texture == approved: return true
	for child in node.get_children():
		if _has_texture(child,approved): return true
	return false

func _stock_row(node: Node) -> Button:
	if node is Button and node.get_meta("stock_id","") == ID: return node
	for child in node.get_children():
		var row := _stock_row(child)
		if row != null: return row
	return null

func _fail(label: String) -> void:
	printerr("FAIL: ", label)
	quit(1)
