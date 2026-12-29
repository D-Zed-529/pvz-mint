extends SceneTree

var errors := 0
var folder := ""

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty(): quit(2); return
	folder = args[0]
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1200, 720)
	var campaign = load("res://scenes/campaign.tscn").instantiate()
	campaign.storage = MintSaveSlots.new(OS.get_environment("TEMP").path_join("pvz-writer-test-" + str(OS.get_process_id())))
	root.add_child(campaign)
	campaign._start_campaign(MintCatalog.from_baseline().tuning.DEFAULT_PLANT_LOADOUT)
	var view = campaign.battle_view
	view.set_physics_process(false)
	var world: MintBattle = campaign.battle
	world.sun = 500
	await create_timer(0.25).timeout
	var cards: Dictionary = view.cards
	var before: Texture2D = cards.peashooter.figure.texture
	_expect(campaign._grant_developer("gatling_pea", "purple", "passive"), "developer gatling grant")
	var cold: String = world.run.catalog.passives.cold_star.rarities[0]
	_expect(campaign._grant_developer("cold_star", cold, "passive"), "developer cold star grant")
	_expect(world.run.acquire_passive("twin_sunflower", world.run.catalog.passives.twin_sunflower.rarities[0]), "normal reward update")
	await process_frame
	await process_frame
	var gatling: Texture2D = root.get_node("Library").plant_art("peashooter_gatling")
	_expect(cards.peashooter.figure.texture != before and cards.peashooter.figure.texture == gatling, "gatling updates in the already-open seed tray")
	view._select("peashooter")
	var solo := world.add_plant("peashooter", Vector2i(3, 2))
	world.advance(0.016)
	await process_frame
	var solo_art: Sprite2D = view.art.peeks[solo.get_instance_id()].sprite
	var field_art := solo_art.texture
	_expect(field_art == view.preview.texture and (field_art == gatling or (field_art is AtlasTexture and field_art.atlas == gatling)),
		"the lone gatling is consistent in battle, preview and seed tray")
	view._cancel()
	await _capture("gatling-solo.png")
	world.add_zombie(2, "conehead", false).x = 790.0
	solo.last_shot = -100000.0
	world.advance(0.016)
	_expect(world.projectiles.size() == 4, "single lane still fires four peas")
	for shot: MintProjectile in world.projectiles:
		_expect(shot.heading == 1 and shot.row == 2 and shot.amount == float(world.t.BULLET_DAMAGE), "single-lane pea retains lane, direction and damage")
	await process_frame
	await _capture("gatling-solo-volley.png")
	world.plants.erase(solo.cell)
	world.projectiles.clear()
	world.zombies.clear()
	_expect(cards.starfruit.figure.material != null and "寒星" in cards.starfruit.tooltip_text, "cold star colors the card and labels the buff")
	_expect(cards.sunflower.figure.texture == root.get_node("Library").plant_art("sunflower_twin"), "ordinary reward updates portrait too")
	view._select("starfruit")
	_expect(view.preview.material == cards.starfruit.figure.material, "placement ghost and seed tray agree")
	view._cancel()
	await _capture("seed-upgrades.png")
	_expect(world.run.acquire_passive("threepeater", world.run.catalog.passives.threepeater.rarities[0]), "three lanes acquired")
	_expect(world.run.acquire_passive("split_pea", world.run.catalog.passives.split_pea.rarities[0]), "split peas acquired")
	await process_frame
	await process_frame
	_expect(cards.peashooter.figure.texture == root.get_node("Library").plant_art("peashooter_threepeater_gatling_split"), "combination preserves all three dimensions")
	view._select("peashooter")
	var peashooter := world.add_plant("peashooter", Vector2i(2, 2))
	world.advance(0.016)
	await process_frame
	await process_frame
	var placed: Sprite2D = view.art.peeks[peashooter.get_instance_id()].sprite
	_expect(placed.texture == cards.peashooter.figure.texture and view.preview.texture == placed.texture,
		"card, placement preview and planted unit use the same four-head portrait")
	view._cancel()
	await _capture("split-pea-battle.png")
	var resumed: MintBattle = MintCheckpoint.restore(world.run.catalog, MintCheckpoint.pack(world)).battle
	var restored = load("res://scenes/battle.tscn").instantiate()
	restored.state = resumed
	root.add_child(restored)
	restored.set_physics_process(false)
	await process_frame
	_expect(restored.cards.starfruit.figure.material != null and restored.cards.peashooter.figure.texture == cards.peashooter.figure.texture,
		"the updated cards build correctly from a saved run")
	root.remove_child(restored)
	restored.queue_free()

	campaign.run.level = 10
	campaign.run.boss_order.assign(["writer", "dancer", "winged"])
	campaign._new_battle()
	campaign.battle_view.set_physics_process(false)
	await create_timer(0.23).timeout
	await _row_edit(campaign)
	campaign._new_battle()
	campaign.battle_view.set_physics_process(false)
	await create_timer(0.23).timeout
	await _single_edit(campaign)
	if errors == 0: print("PASS: 开发者与普通被动更新种植栏、组合、续档；作家真实整排、随机单株、原有三个阶段与碎裂")
	quit(1 if errors else 0)

func _row_edit(campaign) -> void:
	var view = campaign.battle_view
	view.set_physics_process(false)
	var world: MintBattle = campaign.battle
	world.waves.next_regular_ms = 50000
	world.next_sky = 50000
	for index in 5:
		world.add_plant(["sunflower", "wallnut", "starfruit", "peashooter", "corn_thrower"][index], Vector2i(1 + index, 2))
	var survivor := world.add_plant("chomper", Vector2i(4, 3))
	var writer := world.add_boss("writer", 2, false)
	writer.x = world.plants[Vector2i(5, 2)].bounds.get_center().x
	world.advance(0.016)
	_expect(writer.action_col == -1 and writer.action_row == 2 and world.writer_busy() and not writer.targetable(), "first body contact starts a protected full-row edit")
	_expect(not world.can_plant("sunflower", Vector2i(0, 0)), "planting locked while the writer is editing")
	world.advance(0.20)
	await process_frame
	await _capture("writer-target.png")
	_expect(view.art.writer_effects.edits.size() == 1 and view.hud.notice.text.contains("暂停种植"), "target stage and HUD notice are visible")
	world.advance(1.00)
	await process_frame
	await _capture("writer-row.png")
	var cold_shot := false
	for shot: MintProjectile in world.projectiles:
		if shot.type == "star" and shot.element == "ice":
			cold_shot = view.art.peeks[shot.get_instance_id()].sprite.texture == MintProjectileEffects.star_texture("ice")
			break
	_expect(cold_shot, "cold stars keep their original ice coloration in flight too")
	_expect(world.plants.size() == 6 and view.art.writer_effects.fragments.is_empty(), "ink has not destroyed plants early")
	world.advance(0.69)
	await process_frame
	await _capture("writer-crumble.png")
	_expect(world.plants.size() == 1 and survivor.health > 0 and view.art.writer_effects.fragments.size() == 80, "only that row is destroyed, with 16 pieces per plant")
	world.advance(0.75)
	await process_frame
	await process_frame
	_expect(not world.writer_busy() and view.art.writer_effects.fragments.is_empty(), "2.6s edit ends and debris expires")

func _single_edit(campaign) -> void:
	var view = campaign.battle_view
	view.set_physics_process(false)
	var world: MintBattle = campaign.battle
	world.waves.next_regular_ms = 50000
	world.next_sky = 50000
	for cell: Vector2i in [Vector2i(4, 3), Vector2i(6, 3), Vector2i(7, 3)]:
		world.add_plant("wallnut", cell)
	var writer := world.add_boss("writer", 1, false)
	writer.next_write_col = 5
	writer.x = world.lawn.cell_rect(Vector2i(5, 1)).get_center().x - writer.width * 0.5 - 3.0
	world.advance(0.015)
	var chosen := Vector2i(writer.action_col, writer.action_row)
	_expect(world.plants.has(chosen) and writer.row != chosen.y and world.writer_busy() and not writer.row_edited, "crossing a grid midpoint selects one living plant, including other rows")
	for frame in 104:
		world.advance(0.016)
		view.art.update_views(0.016)
		if frame % 2 == 0: await process_frame
	await _capture("writer-single.png")
	_expect(world.plants.size() == 3, "single cut waits until both strokes finish")
	world.advance(0.45)
	await process_frame
	await process_frame
	await _capture("writer-single-crumble.png")
	_expect(not world.plants.has(chosen) and world.plants.size() == 2 and view.art.writer_effects.fragments.size() == 16,
		"exactly the chosen plant crumbles")
	var restored: MintBattle = MintCheckpoint.restore(world.run.catalog, MintCheckpoint.pack(world)).battle
	_expect(restored.writer_busy() and restored.zombies[0].writer_erased and restored.plants.size() == 2, "mid-crumble save keeps target and commit state without applying twice")

func _capture(name: String) -> void:
	await RenderingServer.frame_post_draw
	_expect(root.get_texture().get_image().save_png(folder.path_join(name)) == OK, "save " + name)

func _expect(condition: bool, message: String) -> void:
	if condition: return
	errors += 1
	printerr("FAIL: " + message)
