extends SceneTree
## Observe the same sprites the battle renders, not just the logical plant rectangles.
const STEP := 1.0 / 60.0
const PLANTS := ["sunflower", "chomper", "corn_thrower", "starfruit", "potato_mine"]

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var run := MintRun.new(MintCatalog.from_baseline(), 419)
	run.passives = {"cold_star": "purple"}
	var world := MintBattle.new(run)
	world.next_sky = 45000.0
	world.waves.next_regular_ms = 45000.0
	var plants: Array[MintPlant] = []
	for row in PLANTS.size():
		plants.append(world.add_plant(PLANTS[row], Vector2i(3, row)))
	var corn := plants[2]
	var star := plants[3]
	corn.mint_until = 5000.0
	var stage = load("res://scenes/battle.tscn").instantiate()
	stage.state = world
	root.add_child(stage)
	stage.set_physics_process(false)
	stage.set_process(false)
	await process_frame
	var drift := PackedFloat32Array([0, 0, 0, 0, 0])
	var tips := 0
	var clearance := INF
	var rendered := 0
	var thrown := 0.0
	var returned := 0.0
	for frame in 90:
		if frame == 36:
			var actor := world.add_zombie(2, "buckethead", false)
			actor.x = 785.0
			corn.last_shot = -5000
			star.last_shot = -5000
		world.advance(STEP)
		stage._process(STEP)
		for row in plants.size():
			var view: Dictionary = stage.art.peeks[plants[row].get_instance_id()]
			var sprite: Sprite2D = view.sprite
			var pivot := sprite.to_global(sprite.offset + Vector2(0.0, 0.5 * sprite.texture.get_height()))
			drift[row] = maxf(drift[row], pivot.distance_to(view.node.global_position))
		var plant: Dictionary = stage.art.peeks[corn.get_instance_id()]
		var bend: Vector4 = plant.sprite.material.get_shader_parameter("bend")
		var arm: Vector4 = plant.sprite.material.get_shader_parameter("stem_limb")
		var scoop: Bone2D = plant.stem_rig.scoop
		if not is_equal_approx(arm.z, scoop.rotation) or plant.mint_rim.material.get_shader_parameter("stem_limb") != arm:
			return _fail("cup bone, ink and protective outline disagree")
		thrown = maxf(thrown, scoop.rotation)
		returned = minf(returned, scoop.rotation)
		if frame == 36:
			if corn.last_shot != world.now or bend.y >= bend.x or not plant.sprite.material.get_shader_parameter("forked"):
				return _fail("cup and body should recoil independently")
			if not plant.has("mint_rim") or plant.mint_rim.material.get_shader_parameter("bend") != bend:
				return _fail("the protective outline lost the moving cup")
			if MintPeaMotion.port(Vector2(0.2, 0.95), bend, true) != Vector2(0.2, 0.95):
				return _fail("shader moved the lower leaves")
			tips = stage.art.plant_launch.star_tips.size()
			var face: Sprite2D = stage.art.peeks[star.get_instance_id()].sprite
			for shot: MintProjectile in world.projectiles:
				if shot.type != "star": continue
				rendered += 1
				var body: Sprite2D = stage.art.peeks[shot.get_instance_id()].sprite
				var radius := body.texture.get_width() * body.scale.x * 0.5
				clearance = minf(clearance, face.global_position.distance_to(body.global_position) - radius)
	print("ROOT drift (flower, mouth, corn, star, mine) px: ", drift, "; live tips=", tips, "; center clearance=", snappedf(clearance, 0.1))
	for i in PLANTS.size():
		if drift[i] > 0.1: return _fail(PLANTS[i] + " slid across the soil")
	if thrown < 0.23 or returned > -0.08 or stage.art.peeks[corn.get_instance_id()].stem_rig.scoop.rotation != 0.0:
		return _fail("scoop did not throw, overshoot and settle")
	if tips != 5 or clearance < 10.0: return _fail("elemental stars obscured the center")
	if rendered != 5 or not stage.art.plant_launch.star_tips.is_empty():
		return _fail("five real shots and short-lived launch anchors")
	if OS.get_cmdline_user_args().has("sources"):
		# The ledger keys are old filenames, not necessarily the textures the player sees.
		var library := root.get_node("Library")
		var directory := "res://assets/portraits_v2/plants"
		var count := 0
		for file in DirAccess.get_files_at(directory):
			if file.get_extension() != "png": continue
			var key := file.get_basename()
			var art: Texture2D = library.plant_art(key)
			if art == null: return _fail("unresolved portrait: " + key)
			var path := art.resource_path
			var crop := "full"
			if art is AtlasTexture:
				path = art.atlas.resource_path
				crop = str(art.region)
			if path.is_empty(): return _fail("no source texture: " + key)
			print("SOURCE ", key, "\t", path, "\t", crop)
			count += 1
		if count == 0: return _fail("missing source directory")
		print("MAPPED ", count, " Library.plant_art keys")
	print("PASS: five live plant variants, real kernel and elemental launch, old release marks cleared")
	await preload("res://tests/scene_cleanup.gd").finish(self, stage)
	quit()

func _fail(reason: String) -> void:
	printerr("FAIL: " + reason)
	quit(1)
