extends SceneTree
## Exercise both approach directions, a late target switch and a retained
## homebound actor in a real battle. No timers between ticks are required.
var failed := false

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, why: String) -> void:
	if not ok and not failed:
		failed = true
		printerr("FAIL: ",why)

func _run() -> void:
	for variant in ["left","right","switch","spent"]:
		_jump(variant)
	await preload("res://tests/scene_cleanup.gd").finish(self)
	if not failed: print("PASS: squash tracking, retarget, skeletal turn, pause, mint, single impact and recovery")
	quit(int(failed))

func _jump(mode: String) -> void:
	var run := MintRun.new(MintCatalog.from_baseline(),874)
	if mode != "spent": run.passives.homing_squash = "gold"
	var world := MintBattle.new(run)
	world.next_sky = INF
	world.waves.next_regular_ms = 60000
	var art = load("res://scripts/ui/battle_art.gd").new()
	root.add_child(art)
	art.connect_model(world,MintLawnProjection.new(world.lawn))
	var p := world.add_plant("squash",Vector2i(3,2))
	p.born = -1000
	p.mint_until = 3500
	art.update_views(0)
	var v: Dictionary = art.peeks[p.get_instance_id()]
	var start: Texture2D = v.sprite.texture
	var home: Vector2 = v.node.position
	var previous := home
	var enemy := world.add_zombie(2,"normal",false)
	enemy.x = p.bounds.get_center().x+( -84 if mode == "left" else 84)-enemy.width*0.5
	enemy.speed = 42
	var impact := -1
	var previous_stalk := 0.0
	var moved := false
	for i in 64:
		if mode == "switch" and i == 15:
			enemy.x = p.bounds.get_center().x-76.0-enemy.width*0.5
		world.advance(1.0/60.0)
		var rng := run.rng.state
		art.update_views(1.0/60.0)
		_check(run.rng.state == rng,"aim consumed random state")
		if impact < 0 and not art.plant_strikes.active.is_empty():
			impact = i
			var hit: Dictionary = art.plant_strikes.active[0]
			_check(enemy.life <= 0 and hit.has("spent") == (mode == "spent"),"duplicate or missing landing body")
		if mode == "spent" and impact >= 0:
			_check(not world.plants.has(p.cell),"one-shot squash was retained")
			continue
		var rig = v.squash_rig
		var step: float = previous.distance_to(v.node.position)
		_check(step <= (24.0 if mode == "switch" else 12.0),"teleport in "+mode+" at "+str(i))
		previous = v.node.position
		_check(v.sprite.visible and not v.sprite.flip_h and v.sprite.texture == start,"whole-body flip, hide or atlas substitution")
		if rig.visible:
			_check(v.sprite.self_modulate.a == 0 and rig.mesh.visible and rig.rim.visible and not v.mint_rim.visible,"duplicate body or detached mint rim")
			var stalk: float = rig.joints[3].rotation
			if absf(stalk) > 0.12: moved = true
			_check(absf(stalk-previous_stalk)<0.42,"abrupt stalk rotation")
			previous_stalk = stalk
			var before := [rig.joints[5].global_transform,rig.joints[4].global_transform,v.node.position]
			art.update_views(0.0)
			_check(before == [rig.joints[5].global_transform,rig.joints[4].global_transform,v.node.position],"pause advanced pose")
		if impact >= 0 and i == impact+4:
			_check(absf(art.plant_strikes.active[0].ground.x-v.node.position.x)<2.0,"landing missed the walker")
	_check(impact in [21,22] and moved and art.plant_strikes.active.is_empty(),"changed flight clock or unexpired impact")
	if mode != "spent":
		_check(home == v.node.position and not v.squash_rig.visible and v.sprite.self_modulate.a == 1 and v.mint_rim.visible,"did not fully reset")
	art.queue_free()
