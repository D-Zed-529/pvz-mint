extends SceneTree

const BADGES := ["threepeater", "penny_pincher", "bounty_mark", "digestive_tablet"]

var folder: String

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	folder = args[0]
	var before := args.has("before")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1200, 720)
	var library := root.get_node("Library")
	var catalog: MintCatalog = library.catalog
	var view = load("res://scenes/campaign.tscn").instantiate()
	view.storage = MintBackyards.new(folder.path_join("legacy-fixture"), folder.path_join("yard-fixture"))
	root.add_child(view)
	view._start_campaign(catalog.tuning.DEFAULT_PLANT_LOADOUT)
	await create_timer(0.24).timeout
	_key(KEY_ESCAPE)
	await process_frame
	if not view.pause_menu_visible or not view.battle_view.suspended: return _fail("Escape pauses battle")
	var entry: float = view.battle.now
	if not await _capture("pause-empty") or view.battle.now != entry: return _fail("empty pause and frozen clock")
	_key(KEY_ESCAPE)
	await process_frame
	if view.modal != null or view.battle_view.suspended: return _fail("Escape resumes battle")
	if args.has("sparse"):
		view.run.passives.threepeater = "purple"
		view.run.add_item("shopping_catalog", "purple")
		root.size = Vector2i(800, 480)
		_key(KEY_P)
		await process_frame
		var small = view.modal.get_node("PausePage")
		if small.ability_list.size.y > 95 or small.item_list.size.y > 95 or not await _capture("pause-one-row"):
			return _fail("one-row stock has compact, readable trays")
		_key(KEY_P)
		await process_frame
		view.run.active_items.clear()
		root.size = Vector2i(1200, 720)

	view.run.passives = {"threepeater": "purple", "penny_pincher": "blue", "bounty_mark": "gold", "digestive_tablet": "white"}
	for id: String in catalog.passives:
		if view.run.passives.size() >= 23: break
		if not view.run.passives.has(id): view.run.passives[id] = catalog.passives[id].rarities[0]
	view.run.add_item("spikeweed", "blue")
	view.run.add_item("shopping_catalog", "purple")
	_key(KEY_P)
	await process_frame
	var resume: Button = _button(view.modal, "继续游戏")
	if resume == null or not await _capture("pause-stocked"): return _fail("full pause")
	if not before:
		var page = view.modal.get_node("PausePage")
		if page == null or page.ability_list.get_v_scroll_bar().max_value <= page.ability_list.size.y:
			return _fail("independent ability list scrolls")
		page.ability_list.scroll_vertical = 180
		await process_frame
		if page.item_list.scroll_vertical != 0: return _fail("ability wheel leaves items in place")
		page.ability_list.scroll_vertical = 0
		await process_frame
		var first: Button = _button(page.ability_list, "三线射手")
		if first == null: return _fail("owned ability retains its name")
		first.mouse_entered.emit()
		await process_frame
		if not page.tip.visible or page.tip.description.text != catalog.description(catalog.passives.threepeater, "purple"):
			return _fail("hover reveals the original complete ability description")
		if not await _capture("pause-detail"): return _fail("ability tooltip")
		first.mouse_exited.emit()
		if page.tip.visible: return _fail("tooltip dismissed")
		resume.grab_focus()
		await process_frame
		if not await _capture("pause-keyboard"): return _fail("keyboard primary state")
	root.size = Vector2i(800, 480)
	await process_frame
	await process_frame
	if not await _capture("pause-small"): return _fail("small pause")

	var exit_button := _button(view.modal, "不保存，返回标题")
	if exit_button == null: return _fail("leave action")
	exit_button.pressed.emit()
	await process_frame
	var cancel := _button(view.modal, "取消")
	if cancel == null or not view.battle_view.suspended: return _fail("leave uses original confirmation")
	cancel.pressed.emit()
	_key(KEY_P)
	await process_frame
	_button(view.modal, "开发者模式").pressed.emit()
	await process_frame
	if not view.developer_menu_visible: return _fail("developer path retained")
	view._close_overlay()
	view.run.passives.clear()
	view.run.passives = {"gatling_pea": "purple", "split_pea": "gold"}
	var world: MintBattle = view.battle
	var pea := world.add_plant("peashooter", Vector2i(3, 2))
	world.advance(0.30)
	await process_frame
	await process_frame
	var pea_art: Texture2D = library.plant_art("peashooter_gatling_split")
	var actor: Sprite2D = view.battle_view.art.peeks[pea.get_instance_id()].sprite
	if pea.art != "peashooter_gatling_split" or view.battle_view.cards.peashooter.figure.texture != pea_art:
		return _fail("gatling split card state")
	view.battle_view._select("peashooter")
	if not before and (actor.texture != pea_art or view.battle_view.preview.texture != pea_art):
		return _fail("gatling split preview, card and battlefield art use the new crop")
	view.battle_view._cancel()
	if not await _capture("gatling-small"): return _fail("small gatling split capture")
	root.size = Vector2i(1200, 720)
	await process_frame
	await process_frame
	if not await _capture("gatling"): return _fail("gatling split capture")
	var front := world.add_zombie(2, "conehead", false)
	var rear := world.add_zombie(2, "normal", false)
	front.x = pea.bounds.end.x + 115.0
	rear.x = pea.bounds.position.x - 80.0
	pea.last_shot = -100000.0
	pea.last_rear = -100000.0
	MintPlantActions.update(pea, world, 0.016)
	var forwards := 0
	var backwards := 0
	for shot: MintProjectile in world.projectiles:
		if shot.row != pea.cell.y: return _fail("split is not a three-lane shot")
		if shot.heading > 0 and shot.amount == float(world.t.BULLET_DAMAGE): forwards += 1
		if shot.heading < 0 and shot.amount == 80.0: backwards += 1
	if forwards != 4 or backwards != 1: return _fail("four existing front shots and one rear shot")
	view._open_shop()
	await create_timer(0.24).timeout
	var shop = view.shop_view
	var specials: Array = []
	for id: String in BADGES:
		var rarity: String = catalog.passives[id].rarities.back()
		specials.append({"kind": "passive", "id": id, "rarity": rarity, "price": 37})
	shop.state.offers.passives = specials
	shop.update_market(false)
	await process_frame
	if not await _capture("badges-shop"): return _fail("badge shop")
	_key(KEY_ESCAPE)
	await process_frame
	if not view.pause_menu_visible or not view.shop_view.suspended or not await _capture("pause-shop"):
		return _fail("Escape pauses shop")
	_button(view.modal, "返回商店").pressed.emit()
	await process_frame
	if view.modal != null or view.shop_view.suspended: return _fail("return to shop")
	var bundle: MintSaveSlots = view.storage
	_key(KEY_ESCAPE)
	await process_frame
	_button(view.modal, "保存并退出").pressed.emit()
	await process_frame
	if bundle.summary(1).get("phase") != "商店": return _fail("original isolated shop save")
	print("PASS: pause screens, keyboard, stock, shop save, and gatling split mechanics")
	quit()

func _capture(stem: String) -> bool:
	await RenderingServer.frame_post_draw
	var result := root.get_texture().get_image().save_png(folder.path_join(stem + ".png"))
	await process_frame
	return result == OK

func _key(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	root.push_input(event)

func _button(parent: Node, copy: String) -> Button:
	for child in parent.find_children("*", "Button", true, false):
		if child.text == copy: return child
	return null

func _fail(reason: String) -> void:
	printerr("FAIL: " + reason)
	quit(1)
