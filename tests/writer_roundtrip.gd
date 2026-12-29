extends "res://tests/market_roundtrip.gd"
## One shortened level-10 encounter. The opening slot is the fixture, not
## recovery evidence. Both in-progress saves use the actual pause menu.
var world: MintBattle
var writer: MintZombie
var cuts: Array = []
var baseline := false
const TEST_CELL := Vector2i(5,2)
const ROW_CELLS := [Vector2i(1,2),Vector2i(3,2),TEST_CELL]
const EDGE_CELLS := [Vector2i(8,0),Vector2i(8,4)]

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty(): return _fail("missing fresh temp")
	dest = args[0]
	baseline = args.has("control")
	if not _isolated(): return _fail("user:// not isolated")
	for i in [1,2,3]:
		if FileAccess.file_exists(storage.path(i)): return _fail("not empty")
	print("MOTION verified isolated user:// and fresh slots; no-resume control=",baseline)
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800,480) if args.has("small") else Vector2i(1200,720)
	if not _fixture(): return _fail("fixture")
	if change_scene_to_file("res://scenes/title.tscn")!=OK: return _fail("title")
	await _frames(5)
	if not await _continue_slot(): return _fail("fixture load")
	if not await _edit(true): return _fail("row")
	if not await _edit(false): return _fail("single")
	if not await _victory(): return _fail("gold / shop / next")
	print("PASS: writer row and cell, no bites, one cut per target, paid victory, gold, shop, level 11")
	quit()

func _fixture() -> bool:
	var run := MintRun.new(MintCatalog.from_baseline(),531)
	run.level = 10
	run.boss_order.assign(["writer","dancer","winged"])
	var scene := MintBattle.new(run)
	scene.now = scene.waves.duration_ms
	scene.waves.elapsed_ms = scene.now
	scene.waves.finished = true
	scene.waves.started_waves.assign([1,2])
	scene.waves.completed_waves.assign([1,2])
	scene.next_sky = scene.now+30000.0
	for cell in ROW_CELLS+EDGE_CELLS: scene.add_plant("wallnut",cell)
	var actor := scene.add_boss("writer",2,false)
	actor.x = scene.lawn.cell_rect(TEST_CELL).get_center().x-actor.width*0.5+16.0
	actor.life = 1200.0 # Remaining HP of the staged final target, not a change to max HP.
	return storage.write(1,MintCheckpoint.pack(scene))==OK

func _continue_slot() -> bool:
	if not _isolated() or current_scene.scene_file_path!="res://scenes/title.tscn": return false
	_click(current_scene.get_node("Stack/Continue"))
	await _frames(5)
	game = current_scene
	if game.entry_mode!="continue" or game.storage.directory!=storage.directory: return false
	_click(_button(game,"档位 1"))
	if game.mode!="game" or game.slot!=1 or game.run.level!=10: return false
	world = game.battle
	if world.zombies.size()!=1 or world.waves.boss_kind!="writer": return false
	writer = world.zombies[0]
	world.writer_cut.connect(_cut)
	return writer.id=="writer" and game.battle_view.hud.boss_readout

func _fail(reason: String) -> void:
	if is_instance_valid(game) and is_instance_valid(writer):
		printerr("route=",game.mode," now=",world.now," start=",writer.action_at," attack=",[writer.action_col,writer.action_row]," committed=",writer.writer_erased," cuts=",cuts," money=",game.run.coins)
	super._fail(reason)

func _cut(plant: MintPlant, at: float) -> void:
	cuts.append([plant.cell,at,world.now,plant.bite_hits])

func _resume(tag: String) -> bool:
	var frozen := world.now
	var start := writer.action_at
	var target := Vector2i(writer.action_col,writer.action_row)
	var prior_id: int = game.get_instance_id()
	var state: int = game.run.rng.state
	var digest := FileAccess.get_sha256(storage.path(1))
	_escape()
	await _frames(5)
	if not game.pause_menu_visible or not game.battle_view.suspended or world.now!=frozen: return false
	var save := _button(game.modal,"保存并退出")
	if save==null or save.disabled or not _isolated() or game.storage.directory!=storage.directory: return false
	_click(save)
	await _frames(5)
	if is_instance_id_valid(prior_id) or FileAccess.get_sha256(storage.path(1))==digest: return false
	var disk := storage.read(1)
	if disk.scene!="game" or absf(disk.battle.now-frozen)>0.01 or absf(disk.battle.zombies[0].action_at-start)>0.01: return false
	if not await _continue_slot(): return false
	if absf(world.now-frozen)>0.01 or absf(writer.action_at-start)>0.01 or writer.writer_erased or game.run.rng.state!=state: return false
	if Vector2i(writer.action_col,writer.action_row)!=target or writer.targetable() or not world.writer_busy(): return false
	print("MOTION disk ",tag," target ",target," age ms ",snappedf(frozen-start,0.01)," -> ",snappedf(world.now-writer.action_at,0.01)," pause=still old scene freed")
	return true

func _edit(row: bool) -> bool:
	var tag := "row" if row else "single"
	for frame in 90:
		if world.writer_busy(): break
		await process_frame
	if not world.writer_busy() or not writer.row_edited: return false
	var cell := Vector2i(writer.action_col,writer.action_row)
	if (row and cell!=Vector2i(-1,2)) or (not row and cell not in EDGE_CELLS): return false
	var targets: Array = ROW_CELLS if row else [cell]
	var prior := cuts.size()
	var start := writer.action_at
	var commit := float(world.t.WRITER_WRITE_TIME+world.t.WRITER_INK_TIME)
	var stop := commit+float(world.t.WRITER_CRUMBLE_TIME)
	var save_age := 330.0 if row else 930.0
	var checkpointed := false
	var checked := false
	var shattered := false
	var max_delta := 0.0
	for frame in 125:
		await RenderingServer.frame_post_draw
		var age := world.now-start
		if writer.attacking or writer.blocked!=null: return false
		for plant: MintPlant in world.plants.values():
			if plant.bite_hits!=0: return false
		if not world.writer_busy(): break
		var layer = game.battle_view.art.writer_effects
		if writer.targetable() or not layer.visible or layer.edits!=[writer] or game.battle_view.hud.notice.text!="作家审稿中 · 暂停种植": return false
		if age<commit and (cuts.size()!=prior or writer.writer_erased): return false
		if age>=commit and (not writer.writer_erased or cuts.size()!=prior+targets.size()): return false
		if not checkpointed and age>=save_age:
			checkpointed = true
			if not baseline:
				await _shot(tag+"-before")
				if not await _resume(tag): return false
			continue
		if not checked and checkpointed and age>=save_age+370.0:
			checked = true
			var box: Rect2 = layer._target_box(writer)
			if not MintLawnProjection.SCREEN_RECT.encloses(box) or game.dissolve.visible: return false
			if (box.size.x>200.0)!=row: return false
			var at := Vector2i(1,1)
			var sun := world.sun
			if not world.can_select("squash") or world.can_plant("squash",at): return false
			_click(game.battle_view.cards.squash)
			_press(game.battle_view.projection.point(world.lawn.cell_rect(at).get_center()),MOUSE_BUTTON_LEFT)
			if world.sun!=sun or world.plants.has(at): return false
			_press(Vector2(10,300),MOUSE_BUTTON_RIGHT)
			if not baseline: await _shot(tag+"-resumed")
		if not shattered and age>=commit+100.0:
			shattered = not layer.fragments.is_empty()
			if not shattered: return false
			if not baseline: await _shot(tag+"-crumble")
	if world.writer_busy() or not writer.targetable() or not checked or not shattered: return false
	for p in targets:
		var n := 0
		for hit in cuts.slice(prior):
			if hit[0]!=p: continue
			n += 1
			if absf(hit[1]-start-commit)>0.01 or hit[3]!=0: return false
			max_delta = maxf(max_delta,absf(hit[2]-hit[1]))
		if n!=1 or world.plants.has(p): return false
	if max_delta>17.0 or absf(writer.last_bite-start-stop)>17.0 or world.plants.size()!=5-cuts.size(): return false
	if game.battle_view.art.writer_effects.visible or not world.can_plant("squash",TEST_CELL): return false
	print("MOTION phase ",tag," start ",snappedf(start,0.01)," cut ",cuts.slice(prior)," finish ",snappedf(writer.last_bite-start,0.01)," remaining ",world.plants.keys()," no bites, unlock")
	return true

func _victory() -> bool:
	var prior := FileAccess.get_sha256(storage.path(1))
	var balance: int = game.run.coins
	var award: int = game.run.kill_coin_reward(writer.coin)
	var sun := world.sun
	_click(game.battle_view.cards.squash)
	_press(game.battle_view.projection.point(world.lawn.cell_rect(TEST_CELL).get_center()),MOUSE_BUTTON_LEFT)
	if not world.plants.has(TEST_CELL) or world.sun!=sun-world.card_cost("squash"): return false
	var income: Dictionary = game.run.calculate_level_settlement(world.sun)
	for frame in 90:
		if game.mode=="reward": break
		await process_frame
	if game.mode!="reward" or not game.reward.gold or world.zombies_defeated!=1 or writer.lethal_source!="squash": return false
	if game.run.coins!=balance+award+int(income.sun_coins) or cuts.size()!=4: return false
	await _frames(16)
	var page = game.get_node("Stage").get_child(0)
	var grant: Dictionary = game.reward.offers[0]
	if grant.rarity!="gold": return false
	_click(page.cards[0])
	_point(page.cards[1].get_global_rect().get_center())
	_point(Vector2(9,475))
	if game.reward.chosen!=[0] or not game.run.passives.is_empty() or not page.get_node("DetailTitle").text.begins_with("已选 · "+game.run.catalog.passives[grant.id].name): return false
	if not baseline: await _shot("gold")
	_click(page.get_node("Actions/Confirm"))
	await _frames(12)
	if game.mode!="shop" or game.run.level!=10 or game.run.passives.get(grant.id)!="gold": return false
	if not baseline: await _shot("shop")
	_click(game.shop_view.get_node("Buttons/Next"))
	await _frames(11)
	if game.mode!="game" or game.run.level!=11 or game.battle_view.hud.boss_readout or game.battle.now<=0.0 or game.run.passives.get(grant.id)!="gold": return false
	if FileAccess.get_sha256(storage.path(1))!=prior: return false
	if not baseline: await _shot("eleven")
	print("MOTION ",root.get_texture().get_image().get_size()," squash boss ",award," settlement ",income.sun_coins," gold ",grant.id," -> shop -> 11 retained, balance ",game.run.coins)
	return true
