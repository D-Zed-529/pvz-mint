extends SceneTree
## Real campaign controls on an empty, disposable user://. No save command.
## Default: one injected ice contact. 'systems': real loadout, item and attack flow.
var folder: String
var game
var cell := Vector2i(2,2)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	folder = args[0]
	var base := folder.replace("\\","/").simplify_path()
	var user_dir := ProjectSettings.globalize_path("user://").simplify_path().trim_suffix("/")
	var slots := ProjectSettings.globalize_path(MintSaveSlots.new().directory).simplify_path()
	if not base.get_file().begins_with("MintWalk-") or user_dir!=base.path_join("PVZ Mint Godot") or slots!=user_dir.path_join("saves"):
		return _fail("not isolated; did not open slots")
	print("MOTION verified disposable user:// and slot directory")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800,480) if args.has("small") else Vector2i(1200,720)
	game = load("res://scenes/campaign.tscn").instantiate()
	root.add_child(game)
	await _wait(0.32)
	var slot := _first(game.get_node("Stage"))
	if slot==null: return _fail("empty slot")
	_click(slot.get_global_rect().get_center())
	if not await _begin(): return _fail("first seed bench")
	var stage = game.battle_view
	var world: MintBattle = game.battle
	var initial := world.sun
	if args.has("systems"):
		await _systems(stage,world,initial)
		return
	var packet: MintBattleSeed = stage.cards.peashooter
	_click(packet.get_global_rect().get_center())
	_click(stage.projection.point(world.lawn.cell_rect(cell).get_center()))
	await _wait(0.36)
	if not world.plants.has(cell) or world.sun!=initial-world.card_cost("peashooter") or not packet.mask.visible: return _fail("cost or cooldown")
	var plant: MintPlant = world.plants[cell]
	var v: Dictionary = stage.art.peeks[plant.get_instance_id()]
	var spr: Sprite2D = v.sprite
	var group: Array[MintZombie] = []
	for id in ["normal","conehead","buckethead"]:
		var z := world.add_zombie(2+group.size(),id,false)
		z.x = world.lawn.cell_rect(Vector2i(5,z.row)).position.x
		group.append(z)
	var sway := 0.0
	var drift := 0.0
	var pin := Vector2(0.39,0.95)
	var atlas: Texture2D
	for frame in 78:
		await RenderingServer.frame_post_draw
		if not v.has("pea_body") or spr.material!=v.pea_body: return _fail("missing root shader")
		var bend: Vector4 = spr.material.get_shader_parameter("bend")
		var size := spr.texture.get_size()
		var uv := MintPeaMotion.port(pin,bend,false)
		var anchor: Vector2 = v.node.to_global((pin-Vector2(0.5,1))*size*spr.scale)
		drift = maxf(drift,spr.to_global((uv-Vector2.ONE*0.5)*size).distance_to(anchor))
		sway = maxf(sway,absf(bend.x))
		if frame == 12:
			for i in group.size():
				var rig: MintWalkerVisual = stage.art.peeks[group[i].get_instance_id()].rig
				if rig.street == null or not rig.street.visible or rig.gear.visible!=(i>0): return _fail("rig/hat")
				if atlas==null: atlas = rig.street.pieces[0].texture
				if rig.street.pieces[0].texture!=atlas: return _fail("atlas split")
		if frame>12 and group[0].life<group[0].max_life: break
	if drift>0.05 or sway<0.001 or group[0].life>=group[0].max_life: return _fail("root drift, motion or real pea contact")
	var target := group[1]
	var ice := MintProjectile.new(target.bounds(world.lawn).get_center(),target.row,1.0)
	ice.element = "ice"
	ice.slow = 0.2
	world.projectiles.append(ice)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var cue: Sprite2D = stage.art.peeks[target.get_instance_id()].statuses.slow
	var fx: MintProjectileEffects = stage.art.projectile_fx
	if not cue.visible or fx.bursts.is_empty(): return _fail("active ice")
	_shot("live")
	var clock := world.now
	var held: Vector4 = spr.material.get_shader_parameter("bend")
	var count := fx.bursts.size()
	_escape()
	await _wait(0.24)
	if not game.pause_menu_visible or not stage.suspended or world.now!=clock or fx.bursts.size()!=count or spr.material.get_shader_parameter("bend")!=held:
		return _fail("pause changed world or presentation")
	_escape()
	await _wait(0.23)
	if game.pause_menu_visible or stage.suspended or world.now<=clock or not cue.visible: return _fail("resume")
	var refs := [weakref(stage),weakref(packet),weakref(spr),weakref(cue),weakref(fx),weakref(stage.art.peeks[target.get_instance_id()].rig.street)]
	print("ROOT ",root.get_texture().get_image().get_size()," fixed UV drift ",drift," peak bend ",sway," shared atlas ",atlas.resource_path.get_file())
	await _finish(stage,world,initial,refs,false)

# Seed only the inventory and encounter. No injected projectile, hit, death,
# forced plant activation, reward or save. The enemies enter partly damaged.
func _systems(stage, world: MintBattle, initial: int) -> void:
	var run := world.run
	world.next_sky = 45000.0
	world.waves.next_regular_ms = 45000.0
	for pair in [["double_pea","blue"],["threepeater","purple"],["ice_pea","purple"],["ice_fire","gold"]]:
		if not run.acquire_passive(pair[0],pair[1]): return _fail("loadout "+pair[0])
	run.add_item("sun_battery","gold",2)
	run.add_item("watering_can","white")
	await _wait(0.14)
	for i in 2:
		_click(stage.hud.bag_slots[0].get_global_rect().get_center())
		_click(Vector2(190,180))
		if world.suns.size()!=8: return _fail("battery use")
		# Supply the same pointer sample as the normal physics loop without
		# relying on the OS cursor in an isolated desktop. Credit still animates.
		for sun in world.suns.duplicate(): world.advance(0.0,sun.position)
		for frame in 45:
			await RenderingServer.frame_post_draw
			if world.suns.is_empty(): break
		if world.sun!=initial+(i+1)*200: return _fail("pickup "+str(world.sun))
	var packet: MintBattleSeed = stage.cards.peashooter
	_sow(stage,world,"peashooter",cell)
	await _wait(0.23)
	var expiry: float = world.cooldowns.get("peashooter",0.0)
	_click(stage.hud.bag_slots[0].get_global_rect().get_center())
	_click(packet.get_global_rect().get_center())
	await _wait(0.13)
	if not packet.mask.visible or not run.active_items.is_empty() or world.cooldowns.get("peashooter")!=expiry-1000.0:
		return _fail("cooldown or can")
	var plant: MintPlant = world.plants[cell]
	var body: Sprite2D = stage.art.peeks[plant.get_instance_id()].sprite
	var targets: Array[MintZombie] = []
	var coins := run.coins
	for entry in [[1,"normal"],[2,"conehead"],[4,"buckethead"],[0,"normal"]]:
		var z := world.add_zombie(entry[0],entry[1],false)
		z.x = world.lawn.cell_rect(Vector2i(5,z.row)).position.x
		targets.append(z)
		coins += run.kill_coin_reward(z.coin)
	targets[0].life = 20.0
	targets[1].life = 230.0
	var contacts := []
	world.projectile_contact.connect(func(kind,element,_at,_heading,_small): contacts.append([kind,element]))
	await _wait(0.12)
	var views: Array[Dictionary] = []
	for z in targets: views.append(stage.art.peeks[z.get_instance_id()])
	var atlas: Texture2D = views[0].rig.street.pieces[0].texture
	for i in 3:
		var rig: MintWalkerVisual = views[i].rig
		if not rig.street.visible or rig.street.pieces[0].texture!=atlas or rig.gear.visible!=(i>0): return _fail("common rig")
	if views[1].rig.active_gear!="conehead_damaged": return _fail("worn cone")
	_shot("worn")
	var fx: MintProjectileEffects = stage.art.projectile_fx
	var tags: Dictionary = {}
	for frame in 75:
		await RenderingServer.frame_post_draw
		# The actor allocates individual status sprites lazily on first hit.
		tags = views[1].get("statuses",{})
		if tags.has("flame") and tags.has("slow") and not views[1].rig.gear.visible: break
	if not tags.has("flame") or not tags.has("slow") or not tags.flame.visible or not tags.slow.visible or fx.bursts.is_empty() or not contacts.has(["pea","fire"]) or not contacts.has(["pea","ice"]):
		return _fail("real ice/fire "+str(contacts))
	if stage.art.helmet_falls.size()!=1 or stage.art.helmet_falls[0].chipped or targets[0].lethal_source!="pea" or views[0].has("ash"):
		return _fail("ordinary fall or helmet")
	var helmet: MintHelmetFall = stage.art.helmet_falls[0]
	var held := helmet.piece.transform
	var now := world.now
	var count := fx.bursts.size()
	_shot("elements")
	_escape()
	await _wait(0.22)
	if not game.pause_menu_visible or world.now!=now or held!=helmet.piece.transform or count!=fx.bursts.size(): return _fail("pause")
	_escape()
	await _wait(0.1)
	if game.pause_menu_visible or world.now<=now or held==helmet.piece.transform: return _fail("resume")
	_sow(stage,world,"jalapeno",Vector2i(1,2))
	_sow(stage,world,"chomper",Vector2i(4,4))
	_sow(stage,world,"squash",Vector2i(4,0))
	await _wait(0.055)
	if not views[1].has("ash") or targets[1].lethal_source!="jalapeno" or not views[2].has("swallow_at") or stage.art.swallowed.size()!=1:
		return _fail("ash or swallow "+str([world.plants_planted,targets[1].lethal_source,stage.art.swallowed.size()]))
	if tags.flame.visible or tags.slow.visible or views[2].meter.visible or not views[2].rig.gear.is_visible_in_tree():
		return _fail("retired status or swallowed pail")
	_shot("swallow")
	await _wait(0.39)
	if targets[3].lethal_source!="squash" or is_instance_valid(views[3].node) or not stage.art.swallowed.is_empty(): return _fail("crush")
	_shot("impact")
	await _wait(1.12)
	if not stage.art.helmet_falls.is_empty() or not stage.art.retired_enemies.is_empty() or world.zombies_defeated!=4 or run.coins!=coins:
		return _fail("rewards/cleanup "+str([world.zombies_defeated,run.coins,coins]))
	if world.sun!=initial+400-425 or world.plants_planted!=4: return _fail("plant costs")
	var refs := [weakref(stage),weakref(packet),weakref(body),weakref(fx),weakref(stage.hud),weakref(stage.hud.bag_slots[0])]
	print("MOTION integrated ",root.get_texture().get_image().get_size()," shared ",atlas.resource_path.get_file()," real shots ",contacts," active impacts ",count," kills ",world.zombies_defeated," coins ",coins," sun ",world.sun)
	await _finish(stage,world,initial,refs,true)

func _sow(stage, world: MintBattle, id: String, at: Vector2i) -> void:
	_click(stage.cards[id].get_global_rect().get_center())
	_click(stage.projection.point(world.lawn.cell_rect(at).get_center()))

func _finish(stage, world: MintBattle, initial: int, refs: Array, integrated: bool) -> void:
	var intruder := world.add_zombie(0,"normal",false)
	intruder.x = world.lawn.origin.x
	await _wait(0.48)
	if world.intruder!=intruder or not is_instance_valid(stage.breach_scene): return _fail("no breach")
	_shot("breach")
	await _wait(3.65)
	if game.mode!="end": return _fail("missing report")
	for ref: WeakRef in refs:
		if ref.get_ref()!=null: return _fail("live gameplay visual survived defeat")
	_shot("lost")
	var report = game.get_node("Stage").get_child(0)
	_click(report.retry.get_global_rect().get_center())
	if not await _begin(): return _fail("retry seed bench")
	stage = game.battle_view
	if game.battle==world or game.battle.sun!=initial or not game.battle.plants.is_empty() or not game.battle.zombies.is_empty() or stage.selected!="" or stage.cards.peashooter.mask.visible:
		return _fail("second battle state leaked")
	if not stage.art.swallowed.is_empty() or not stage.art.retired_enemies.is_empty() or not stage.art.scatter_batches.is_empty() or not stage.art.projectile_fx.bursts.is_empty():
		return _fail("second battle effects leaked")
	_shot("reset")
	if integrated and (not stage.hud.mask_windows.is_empty() or not stage.hud.tool_keys.is_empty() or not stage.art.helmet_falls.is_empty()):
		return _fail("held tool, timer or hat crossed into new game")
	print("ROOT released ",refs.size()," scene references")
	print("PASS: seed bench, battery, watering, fire and ice, hat, pause, four exits, report and retry" if integrated else "PASS: slot, seed bench, paid pea, live shot and ice, pause/resume, breach, report, retry and fresh second battle")
	quit()

func _begin() -> bool:
	await _wait(0.36)
	if game.mode!="seeds": return false
	var table = game.get_node("Stage").get_child(0)
	_click(table.get_node("Bottom/Fill").get_global_rect().get_center())
	await _wait(0.24)
	if table.choices.size()!=10 or table.get_node("Bottom/Start").disabled: return false
	_click(table.get_node("Bottom/Start").get_global_rect().get_center())
	await _wait(0.38)
	return game.mode=="game" and game.battle_view.cards.size()==10

func _first(node: Node) -> Button:
	if node is Button and node.text.begins_with("档位 1"): return node
	for child in node.get_children():
		var result := _first(child)
		if result!=null: return result
	return null

func _click(at: Vector2) -> void:
	for down in [true,false]:
		var click := InputEventMouseButton.new()
		click.position = at
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		root.push_input(click,true)

func _escape() -> void:
	var ev := InputEventKey.new()
	ev.keycode = KEY_ESCAPE
	ev.pressed = true
	root.push_input(ev,true)

func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout
	await RenderingServer.frame_post_draw

func _shot(label: String) -> void:
	if root.get_texture().get_image().save_png(folder.path_join(label+".png"))!=OK: _fail(label)

func _fail(reason: String) -> void:
	printerr("FAIL: ",reason)
	quit(1)
