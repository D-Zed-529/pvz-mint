extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var folder := args[0]
	var before := args.has("before")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1200, 720)
	var run := MintRun.new(MintCatalog.from_baseline(), 176)
	var world := MintBattle.new(run)
	world.waves.next_regular_ms = 30000.0
	world.next_sky = 30000.0
	world.sun = 400
	var field = load("res://scenes/battle.tscn").instantiate()
	field.state = world
	root.add_child(field)
	field.set_physics_process(false)
	var pea := world.add_plant("peashooter", Vector2i(3, 1))
	var twin := world.add_plant("sunflower", Vector2i(5, 3))
	if not run.acquire_passive("twin_sunflower", "purple"):
		return _fail("existing twin sunflower reward")
	world.advance(0.016)
	await process_frame
	await process_frame
	var library := root.get_node("Library")
	var pea_card: Texture2D = field.cards.peashooter.figure.texture
	var twin_card: Texture2D = field.cards.sunflower.figure.texture
	var pea_actor: Sprite2D = field.art.peeks[pea.get_instance_id()].sprite
	var twin_actor: Sprite2D = field.art.peeks[twin.get_instance_id()].sprite
	if pea_card != library.plant_art("peashooter") or twin_card != library.plant_art("sunflower_twin"):
		return _fail("active seedbar uses each original art key")
	if not before and (not pea_card is AtlasTexture or not twin_card is AtlasTexture or pea_card.atlas != twin_card.atlas or pea_card == twin_card):
		return _fail("two distinct crops from the new plant sheet")
	field._select("peashooter")
	if field.preview.texture != pea_actor.texture or not _matches(pea_actor.texture, pea_card):
		return _fail("pea seed, preview and field share the look")
	field._cancel()
	field._select("sunflower")
	if field.preview.texture != twin_actor.texture or not _matches(twin_actor.texture, twin_card):
		return _fail("sunflower seed, preview and field share the look")
	field._cancel()
	if not await _see(folder, "field-idle"): return _fail("plant stills")
	var foe := world.add_zombie(pea.cell.y, "normal", false)
	foe.x = 760.0
	pea.last_shot = -100000.0
	twin.ready_at = world.now
	world.advance(0.016)
	if world.projectiles.size() != 1 or world.projectiles[0].row != pea.cell.y or world.projectiles[0].amount != float(world.t.BULLET_DAMAGE):
		return _fail("a base pea still shoots a single original projectile")
	if world.suns.size() != 2 or world.suns[0].position == world.suns[1].position:
		return _fail("the twins still produce two separate drops")
	if not await _see(folder, "field-action"): return _fail("plant and production screenshot")
	root.size = Vector2i(800, 480)
	await process_frame
	await process_frame
	if not await _see(folder, "field-small"): return _fail("small battle screenshot")
	print("PASS: base and twins share the seed, preview and planted art; one pea and two suns remain unchanged")
	quit()

func _matches(trimmed: Texture2D, icon: Texture2D) -> bool:
	return trimmed == icon or (trimmed is AtlasTexture and trimmed.atlas == icon)

func _see(folder: String, name: String) -> bool:
	await RenderingServer.frame_post_draw
	var result := root.get_texture().get_image().save_png(folder.path_join(name + ".png"))
	await process_frame
	return result == OK

func _fail(reason: String) -> void:
	printerr("FAIL: " + reason)
	quit(1)
