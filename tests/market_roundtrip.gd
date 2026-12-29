extends SceneTree
## Cold start and continue via the real title and slots. Only the end-of-wave
## encounter and offer RNG are staged; no injected money, reward or save object.
var dest: String
var game # Load the view after Godot has installed the Library autoload.
var lineup: Array
var storage := MintSaveSlots.new()

func _initialize() -> void:
	call_deferred("_run")

func _isolated() -> bool:
	var temp := OS.get_environment("TEMP").replace("\\","/").simplify_path()
	var base := dest.replace("\\","/").simplify_path()
	var home := ProjectSettings.globalize_path("user://").simplify_path().trim_suffix("/")
	return (base.get_base_dir()==temp and base.get_file().begins_with("MintWalk-")
		and OS.get_environment("APPDATA").replace("\\","/").simplify_path()==base
		and home==base.path_join("PVZ Mint Godot")
		and ProjectSettings.globalize_path(storage.directory).simplify_path()==home.path_join("saves"))

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty(): return _fail("missing isolated folder")
	dest = args[0]
	if not _isolated(): return _fail("refused: user:// or slot is not disposable")
	for n in [1,2,3]:
		if FileAccess.file_exists(storage.path(n)): return _fail("refused: not a fresh slot")
	print("MOTION verified isolated user:// and empty slots before title")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800,480) if args.has("small") else Vector2i(1200,720)
	if change_scene_to_file("res://scenes/title.tscn")!=OK: return _fail("title")
	await _frames(5)
	_click(current_scene.get_node("Stack/Play"))
	await _frames(6)
	game = current_scene
	if game.mode!="slots" or game.storage.directory!=storage.directory: return _fail("slots")
	_click(_button(game,"档位 2"))
	await _frames(10)
	if game.mode!="seeds": return _fail("bench")
	var bench = game.get_node("Stage").get_child(0)
	_click(bench.get_node("Bottom/Fill"))
	_click(bench.slots[0])
	if not bench.get_node("Bottom/Start").disabled: return _fail("incomplete roster accepted")
	_click(bench.picked.peashooter)
	await _frames(10)
	lineup = bench.choices.duplicate()
	if lineup.size()!=10 or lineup.back()!="peashooter": return _fail("custom roster")
	_click(bench.get_node("Bottom/Start"))
	await _frames(10)
	if game.mode!="game" or game.battle_view.cards.keys()!=lineup: return _fail("first lawn")
	game.run.rng.seed = 610
	if not await _win("reward"): return _fail("level 1 settlement")
	var page = game.get_node("Stage").get_child(0)
	var grant: Dictionary = game.reward.offers[0]
	var other: Dictionary = game.reward.offers[1]
	var coins = game.run.coins
	_click(page.cards[0])
	await _frames(2)
	var chosen: String = page.get_node("DetailTitle").text
	if not page.cards[0].has_focus() or game.reward.chosen!=[0] or not chosen.begins_with(game.run.catalog.passives[grant.id].name): return _fail("selection/focus")
	_point(page.cards[1].get_global_rect().get_center())
	await _shot("preview")
	if page.preview_index!=1 or not page.get_node("DetailTitle").text.begins_with(game.run.catalog.passives[other.id].name): return _fail("preview")
	_point(Vector2(11,480))
	if page.get_node("DetailTitle").text!=chosen or page.preview_index!=-1 or game.reward.chosen!=[0]: return _fail("leave preview")
	if game.run.coins!=coins or not game.run.passives.is_empty(): return _fail("preview granted inventory")
	await _shot("reverted")
	_click(page.get_node("Actions/Confirm"))
	await _frames(10)
	if game.mode!="game" or game.run.level!=2 or game.run.passives.get(grant.id)!=grant.rarity or game.run.has_passive(other.id): return _fail("real claim")
	print("MOTION preview ",other.id," to ",grant.id," synchronous, claimed ",game.run.passives," coins ",coins," -> ",game.run.coins)
	if not await _win("shop"): return _fail("level 2 settlement")
	var shop = game.shop_view
	var bought := -1
	for i in shop.market_cards.items.size():
		var o: Dictionary = shop.market_cards.items[i][1]
		if game.run.shop_purchase_block(o)=="":
			bought = i
			break
	if bought<0: return _fail("no affordable offer at this seed")
	var offer: Dictionary = shop.market_cards.items[bought][1]
	var goods = shop.market_cards.items[bought][0]
	var key = game.run.item_key(offer.id,offer.rarity)
	var cost = game.run.shop_purchase_price(offer)
	coins = game.run.coins
	_point(goods.get_global_rect().get_center())
	await _frames(2)
	if not shop.tip.visible or shop.tip.source!=goods: return _fail("listing hover")
	_click(goods)
	await _frames(12)
	if not goods.sold or not goods.has_focus() or not shop.get_node("Hint").text.begins_with("已购入"): return _fail("sale stamp/focus")
	if game.run.coins!=coins-cost or shop.get_node("Wallet/Coins").text!=str(coins-cost) or game.run.active_items.get(key)!=1: return _fail("wallet/quantity")
	var keep = shop.market_cards.passives[0][0]
	_click(keep,MOUSE_BUTTON_RIGHT)
	await _frames(7)
	if not keep.locked or not shop.get_node("Hint").text.begins_with("已锁定") or not game.run.same_offer(game.run.locked_shop_offer,shop.market_cards.passives[0][1]): return _fail("lock/seal")
	await _shot("locked")
	var bag = shop.get_node("Bag/Inventory/Slots").get_child(0)
	_click(bag)
	if bag.pocket_count!=1 or game.shop.selected_key!=key: return _fail("owned")
	_point(Vector2(13,530))
	await _frames(3)
	var before := MintCheckpoint.pack(game.battle,game.shop).duplicate(true)
	print("MOTION ",key," cost ",cost," wallet ",coins," -> ",game.run.coins," lock ",keep.id," qty ",bag.pocket_count," rng ",game.run.rng.state)
	var prior = game.get_instance_id()
	_escape()
	await _frames(4)
	if not shop.suspended or shop.tip.visible or game.modal==null: return _fail("modal")
	if not _isolated() or game.storage.directory!=storage.directory or game.slot!=2 or FileAccess.file_exists(storage.path(2)): return _fail("save guard")
	_click(_button(game.modal,"保存并退出"))
	await _frames(6)
	if is_instance_id_valid(prior) or current_scene.scene_file_path!="res://scenes/title.tscn": return _fail("old page alive")
	var disk := storage.read(2)
	if disk!=before: return _fail("stored fields differ from pre-save shop")
	var signature := FileAccess.get_sha256(storage.path(2))
	_click(current_scene.get_node("Stack/Continue"))
	await _frames(6)
	game = current_scene
	if game.mode!="slots" or game.entry_mode!="continue" or not _button(game,"档位 1").disabled or _button(game,"档位 2").disabled: return _fail("mixed slots")
	await _shot("continue")
	_click(_button(game,"档位 2"))
	await _frames(3)
	if game.mode!="shop" or not _revealing(): return _fail("shop reveal")
	await _frames(9)
	shop = game.shop_view
	if game.dissolve.texture!=null or MintCheckpoint.pack(game.battle,game.shop)!=disk: return _fail("continued fields")
	if not shop.market_cards.passives[0][0].locked or not shop.market_cards.items[bought][0].sold: return _fail("restored marks")
	if shop.get_node("Wallet/Coins").text!=str(coins-cost) or shop.get_node("Build/List/Owned").get_child_count()!=game.run.passives.size(): return _fail("restored readouts")
	bag = shop.get_node("Bag/Inventory/Slots").get_child(0)
	if game.shop.selected_key!=key or bag.pocket_count!=1 or shop.tip.visible or shop.get_node("Hint").text!=shop._default_hint(): return _fail("stale UI")
	await _shot("restore")
	print("MOTION disk=prior=continued, old scene freed; wallet ",game.run.coins," lock ",game.run.locked_shop_offer.id," qty ",bag.pocket_count," rng ",game.run.rng.state)
	_click(shop.get_node("Buttons/Next"))
	await _frames(11)
	if game.mode!="game" or game.run.level!=3 or game.battle_view.cards.keys()!=lineup or game.battle.now<=0.0: return _fail("roster not carried into level 3")
	var stage = game.battle_view
	if stage.hud.tool_keys!=[key] or stage.hud.bag_slots[0].previous_qty!=1 or game.run.passives!=disk.run_state.passives or game.run.coins!=coins-cost: return _fail("HUD continuity")
	var cell := Vector2i(2,2)
	var initial = game.battle.sun
	var price = game.battle.card_cost("sunflower")
	_click(stage.cards.sunflower)
	_press(stage.projection.point(game.battle.lawn.cell_rect(cell).get_center()),MOUSE_BUTTON_LEFT)
	await _frames(12)
	if stage.hud.sun.text!=str(initial-price) or stage.hud.wallet.total.text!=str(coins-cost): return _fail("new lawn readouts did not settle")
	if not game.battle.plants.has(cell) or game.battle.sun!=initial-price or not stage.cards.sunflower.mask.visible: return _fail("next lawn card/cooldown")
	if signature!=FileAccess.get_sha256(storage.path(2)) or FileAccess.file_exists(storage.path(1)) or FileAccess.file_exists(storage.path(3)): return _fail("unexpected slot mutation")
	await _shot("next")
	print("MOTION ",root.get_texture().get_image().get_size()," level 3 ",lineup," sun ",initial," -> ",game.battle.sun," save unchanged")
	print("PASS: title, roster, two staged last waves, claim, buy, lock, save exit, continue, same shop, next playable lawn")
	quit()

func _win(next: String) -> bool:
	# A buckethead is a staged target, not an assertion about early-wave spawns.
	var battle = game.battle
	var enemy = battle.add_zombie(2,"buckethead",false)
	var cell := Vector2i(3,2)
	var center: Vector2 = battle.lawn.cell_rect(cell).get_center()
	enemy.x = center.x + 40.0 - enemy.width*0.5
	battle.waves.finished = true
	var initial: int = battle.sun
	_click(game.battle_view.cards.squash)
	_press(game.battle_view.projection.point(center),MOUSE_BUTTON_LEFT)
	if not battle.plants.has(cell) or battle.sun!=initial-battle.card_cost("squash"): return false
	var reward = game.run.kill_coin_reward(enemy.coin)
	var settlement = game.run.calculate_level_settlement(battle.sun)
	var earned = game.run.coins+reward+int(settlement.sun_coins)+int(settlement.finance_coins)
	for frame in 31:
		if battle.done: break
		await process_frame
	if not battle.done or battle.zombies_defeated!=1 or game.battle_view.hud.notice.text!="守住了庭院！": return false
	await _shot("win-"+next)
	for i in 80:
		if game.mode==next: break
		await process_frame
	if game.mode!=next or game.run.coins!=earned: return false
	await _frames(2)
	if not _revealing(): return false
	await _frames(9)
	print("MOTION level ",game.run.level," squash ",reward," settlement ",settlement," coins ",game.run.coins," next ",next)
	return game.dissolve.texture==null and not game.dissolve.visible

func _revealing() -> bool:
	var glass = game.dissolve
	var reveal: float = glass.material.get_shader_parameter("reveal")
	return glass.visible and glass.texture!=null and glass.mouse_filter==Control.MOUSE_FILTER_IGNORE and reveal>0.0 and reveal<1.0

func _button(page: Node, prefix: String) -> Button:
	for button: Button in page.find_children("*","Button",true,false):
		if button.text.begins_with(prefix): return button
	return null

func _click(node: Control, button := MOUSE_BUTTON_LEFT) -> void:
	var pos := node.get_global_rect().get_center()
	_point(pos)
	_press(pos,button)

func _point(pos: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = pos
	root.push_input(ev,true)

func _press(pos: Vector2, button: MouseButton) -> void:
	for down in [true,false]:
		var ev := InputEventMouseButton.new()
		ev.position = pos
		ev.button_index = button
		ev.pressed = down
		root.push_input(ev,true)

func _escape() -> void:
	for down in [true,false]:
		var key := InputEventKey.new()
		key.keycode = KEY_ESCAPE
		key.pressed = down
		root.push_input(key,true)

func _frames(count: int) -> void:
	for i in count: await process_frame

func _shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	print("MOTION frame ",Engine.get_frames_drawn()," ",label)
	if root.get_texture().get_image().save_png(dest.path_join(label+".png"))!=OK: _fail(label)

func _fail(reason: String) -> void:
	printerr("FAIL: ",reason)
	quit(1)
