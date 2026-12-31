extends SceneTree
## A firing stem should affect the lower leaf fan without translating
## its root or the rigid inner patch that touches the soil.
const Rig := preload("res://scripts/ui/plant_stem_rig.gd")
const TYPES := ["peashooter", "sunflower", "corn_thrower", "watermelon"]

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var world := MintBattle.new(MintRun.new(MintCatalog.from_baseline(), 713))
	var art = load("res://scripts/ui/battle_art.gd").new()
	root.add_child(art)
	art.connect_model(world, MintLawnProjection.new(world.lawn))
	var travel := {}
	for row in TYPES.size():
		var p := world.add_plant(TYPES[row], Vector2i(3,row))
		p.mint_until = 2000.0
		p.ready_at = 6000.0
		p.last_shot = 200.0
		travel[p.id] = 0.0
	var failed := ""
	for tick in 66:
		world.now = tick * 1000.0 / 60.0
		art.update_views(1.0 / 60.0)
		for p: MintPlant in world.plants.values():
			var view: Dictionary = art.peeks[p.get_instance_id()]
			var rig: Rig = view.stem_rig
			if not rig.leaf_left or not rig.leaf_right:
				failed = "unbound blades"
				break
			if rig.leaf_left.get_parent() != rig.root_bone or rig.leaf_right.get_parent() != rig.root_bone:
				failed = "unrooted leaf"
			for field in ["leaf_bind","leaf_axes"]:
				var body: Variant = view.sprite.material.get_shader_parameter(field)
				if body != rig.get(field) or body != view.mint_rim.material.get_shader_parameter(field):
					failed = "disconnected blade paint"
			for pin in [Vector2(0.26,0.90),Vector2(0.82,0.92)]:
				if rig.skin(pin) != pin: failed = "sliding soil contact"
			# The far blade has weight 1.0. Its painted and skeletal points
			# must coincide even when the head and stem are in recoil.
			var tip := Vector2(0.06,0.86)
			var hinge := Vector2(rig.leaf_bind.x,rig.leaf_bind.y)
			var bone := rig.leaf_left.to_global((tip-hinge)*rig.size)
			var painted := rig.to_global(rig.skin(tip)*rig.size)
			if painted.distance_to(bone) > 0.005: failed = "detached leaf tip"
			travel[p.id] = maxf(travel[p.id],absf(rig.leaf_left.rotation + rig.leaf_right.rotation))
		if not failed.is_empty(): break
	for kind in travel:
		if failed.is_empty() and travel[kind] < 0.025: failed = "coupled leaves on " + kind
	art.queue_free()
	await process_frame
	if failed.is_empty(): print("PASS: rooted leaf pairs, tip skinning, mint silhouette and independent rotation ",travel)
	else: printerr("FAIL: ",failed)
	quit(int(not failed.is_empty()))
