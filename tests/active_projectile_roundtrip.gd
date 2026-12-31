extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func ok(value: bool, name: String) -> bool:
	if not value:
		printerr("FAIL: ", name)
		quit(1)
	return value

func _run() -> void:
	var base := OS.get_environment("APPDATA").replace("\\", "/").simplify_path()
	var temp := OS.get_environment("TEMP").replace("\\", "/").simplify_path()
	var data := ProjectSettings.globalize_path("user://").replace("\\", "/").simplify_path().trim_suffix("/")
	if not ok(base.get_base_dir() == temp and base.get_file().begins_with("MintNewGear-") and data == base.path_join("PVZ Mint Godot"), "isolated save path"): return
	change_scene_to_file("res://scenes/title.tscn")
	for i in 5: await process_frame
	var game := current_scene
	var stage := game.get_node("Stage")
	stage.get_child(0).find_child("Yard2",true,false).pressed.emit()
	stage.get_child(0).find_child("NewCampaign",true,false).pressed.emit()
	var table := stage.get_child(0)
	table.get_node("Bottom/Fill").pressed.emit()
	table._remove(0)
	if not ok(table.picked.has("watermelon"), "watermelon real card exists"): return
	table.picked["watermelon"].pressed.emit()
	if not ok("watermelon" in table.choices and not table.get_node("Bottom/Start").disabled, "watermelon selected"): return
	table.get_node("Bottom/Start").pressed.emit()
	await process_frame
	var run: MintRun = game.run
	var world: MintBattle = game.battle
	var def: Dictionary = run.catalog.plants.watermelon
	if not ok(def.cost == 300 and def.cooldown == run.catalog.plants.peashooter.cooldown, "watermelon price and card cooldown"): return
	if not ok(not run.wisdom_can_draw("eight_way_star", "gold"), "gold locked in new backyard"): return
	var flags := {"eight_way_star": true}
	run.apply_wisdom(flags)
	if not ok(run.wisdom_can_draw("eight_way_star", "gold") and run.can_offer_passive("eight_way_star", "gold") and not run.can_offer_passive("eight_way_star", "purple"), "wisdom opens only gold"): return
	run.passives = {"bloodlust": "gold", "tool_juggler": "gold", "eight_way_star": "gold"}
	world.now = 10000.0
	world.sun = 800
	if not ok(world.plant_seed("watermelon", Vector2i(1, 2)) and world.sun == 500 and world.remaining_cooldown("watermelon") == def.cooldown, "real battle planting charges 300"): return
	var melon: MintPlant = world.plants[Vector2i(1,2)]
	world.cooldowns.sunflower = world.now + 700.0
	run.active_items = {"sun_battery|white": 1, "coin_magnet|white": 1}
	var pos := world.lawn.cell_rect(Vector2i(1,2)).get_center()
	if not ok(MintItems.activate_in_battle(world, "sun_battery|white", pos), "existing sun battery usable"): return
	if not ok(world.remaining_cooldown("watermelon") == def.cooldown - 1000 and world.remaining_cooldown("sunflower") == 0.0, "juggler longest and zero clamping"): return
	if not ok(not MintItems.activate_in_battle(world, "coin_magnet|white", pos) and run.active_items.has("coin_magnet|white"), "shared cooldown blocks other item without consuming it"): return
	var impact := world.lawn.cell_rect(Vector2i(5, 2)).get_center()
	var direct := world.add_zombie(2, "normal", false)
	var splash := world.add_zombie(3, "normal", false)
	var distant := world.add_zombie(4, "normal", false)
	direct.x = impact.x - direct.width * 0.5
	splash.x = impact.x - splash.width * 0.5
	distant.x = impact.x - distant.width * 0.5
	var d0 := direct.life
	var s0 := splash.life
	var f0 := distant.life
	var shot := MintProjectile.new(melon.bounds.get_center(), 2, 80.0)
	shot.source_plant = melon
	shot.landing = impact
	var targets: Array[MintZombie] = [direct, splash, distant]
	world._watermelon_impact(shot, targets)
	if not ok(d0 - direct.life == 80.0 and s0 - splash.life == 20.0 and f0 == distant.life, "separate main hit/splash with correct boundaries"): return
	direct.life = 1.0
	splash.life = 1.0
	targets.assign([direct, splash])
	world._watermelon_impact(shot, targets)
	if not ok(is_equal_approx(melon.kill_attack_speed, 0.08) and direct.lethal_source == "watermelon" and splash.lethal_source == "watermelon", "both melon kills credit only their source plant"): return
	var saved: Dictionary = MintCheckpoint.restore(run.catalog, MintCheckpoint.pack(world))
	var reloaded: MintBattle = saved.battle
	var saved_melon: MintPlant = reloaded.plants[Vector2i(1,2)]
	if not ok(is_equal_approx(saved_melon.kill_attack_speed, 0.08) and MintItems.remaining_cooldown(reloaded) == 2000.0, "save and reload keeps plant streak and exact item cooldown"): return
	reloaded.now += 2000.0
	if not ok(MintItems.activate_in_battle(reloaded, "coin_magnet|white", pos), "second item works at exact two-second boundary"): return
	await preload("res://tests/scene_cleanup.gd").finish(self, game)
	print("PASS: title and seed page, real planting, wisdom gate, item CD and hot plant cooldown, splash kills and both save states")
	quit()

