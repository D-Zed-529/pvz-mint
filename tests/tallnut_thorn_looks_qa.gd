extends SceneTree
## Exercise live seed tray, field, placement ghost and battle reload.
const CELL := Vector2i(3, 2)
const ROOT := "res://assets/portraits_v2/plants/"
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func expect(value: bool, message: String) -> void:
	if value: return
	failures += 1
	printerr("FAIL: ", message)

func battle_scene(world: MintBattle):
	var view = load("res://scenes/battle.tscn").instantiate()
	view.state = world
	root.add_child(view)
	view.set_physics_process(false)
	return view

func asset(texture: Texture2D) -> String:
	if texture is AtlasTexture: texture = texture.atlas
	return texture.resource_path if texture else ""

func _run() -> void:
	for tall_first in [true, false]:
		var run := MintRun.new(MintCatalog.from_baseline(), 4251)
		var world := MintBattle.new(run)
		world.sun = 500
		var view = battle_scene(world)
		expect(world.plant_seed("wallnut", CELL), "plant from real seed card")
		var nut: MintPlant = world.plants[CELL]
		view._process(0.0)
		var base: Texture2D = view.cards.wallnut.figure.texture
		var first := "tall_wallnut" if tall_first else "thorn_nut"
		var second := "thorn_nut" if tall_first else "tall_wallnut"
		expect(run.acquire_passive(first, "white"), "first reward " + first)
		view._process(0.0)
		var single: Texture2D = view.cards.wallnut.figure.texture
		expect(single != base, "seed tray changes for either standalone reward")
		expect(run.acquire_passive(second, "white"), "second reward " + second)
		world.advance(0.016)
		view._process(0.0)
		var combo: Texture2D = view.cards.wallnut.figure.texture
		var sprite: Sprite2D = view.art.peeks[nut.get_instance_id()].sprite
		expect(combo != single and asset(combo) == ROOT + "wallnut_tall_thorn.png", "open seed tray changes to combination")
		expect(combo == sprite.texture and nut.blocks_vault() and nut.blocks_flight(), "already planted nut matches card and still blocks jumps")
		world.cooldowns.clear()
		view._select("wallnut")
		expect(asset(view.preview.texture) == asset(combo), "placement ghost matches combo")
		for wear in [1, 2]:
			nut.health = nut.max_health * (0.60 if wear == 1 else 0.31)
			view._process(0.0)
			expect(asset(sprite.texture) == ROOT + "wallnut_tall_thorn_wear_%d.png" % wear, "retains spikes at damage stage %d" % wear)
			expect(view.cards.wallnut.figure.texture == combo, "seed tray keeps healthy portrait")
		var restored: MintBattle = MintCheckpoint.restore(run.catalog, MintCheckpoint.pack(world)).battle
		var reload = battle_scene(restored)
		reload._process(0.0)
		var reloaded_nut: MintPlant = restored.plants[CELL]
		expect(reload.cards.wallnut.figure.texture == combo, "seed tray restored")
		expect(asset(reload.art.peeks[reloaded_nut.get_instance_id()].sprite.texture) == asset(sprite.texture), "damaged spiked portrait restored")
		nut.health = nut.max_health
		var z := world.add_zombie(CELL.y, "zombie", false)
		z.x = nut.bounds.end.x - 1.0
		z.last_bite = world.now - z.bite_interval
		var zombie_hp := z.life
		var plant_hp := nut.health
		MintZombieActions.update(z, world, 0.0)
		expect(nut.health < plant_hp and is_equal_approx(zombie_hp - z.life, (plant_hp - nut.health) * float(run.passive_value("thorn_nut"))), "bite still reflects damage")
		root.remove_child(reload)
		reload.queue_free()
		root.remove_child(view)
		view.queue_free()
		await process_frame
	if failures == 0: print("PASS: both tall/thorn acquisition orders, real battle seed tray and ghost, wear stages, resume, reflection")
	quit(1 if failures else 0)
