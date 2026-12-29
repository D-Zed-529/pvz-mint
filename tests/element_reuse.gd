extends SceneTree
## Exercise scene-owned presentation records and immutable shared palettes. No saves.
func _initialize() -> void:
	call_deferred("_check")

func _check() -> void:
	var world := MintBattle.new(MintRun.new(MintCatalog.from_baseline(),243))
	world.next_sky = 90000.0
	world.waves.next_regular_ms = 90000.0
	var stage = load("res://scenes/battle.tscn").instantiate()
	stage.state = world
	root.add_child(stage)
	stage.set_process(false)
	stage.set_physics_process(false)
	var a := world.add_zombie(2,"conehead",false)
	var b := world.add_zombie(2,"buckethead",false)
	a.x = 425.0
	b.x = 657.0
	for actor: MintZombie in [a,b]:
		actor.burn_until = 3400.0
		actor.burn_tick = 3600.0
	await process_frame
	stage._process(0.0)
	var left: Dictionary = stage.art.peeks[a.get_instance_id()].statuses
	var right: Dictionary = stage.art.peeks[b.get_instance_id()].statuses
	if left.flame == right.flame or left.flame.material == null or left.flame.material != right.flame.material:
		return _fail("shared fire palette or independent sprite")
	if is_equal_approx(left.flame.rotation,right.flame.rotation) and left.flame.scale == right.flame.scale:
		return _fail("same-row flames locked to the same phase")
	var original: Transform2D = right.flame.transform
	var held: Color = right.flame.self_modulate
	for actor: MintZombie in [a,b]:
		actor.slow_until = 2500.0
		actor.slow = 0.3
	a.freeze_until = 500.0
	a.cold_freeze_until = 500.0
	a.butter_until = 500.0
	stage._process(0.0)
	if left.flame.visible or right.flame.visible:
		return _fail("ice takes visual precedence over burning")
	if left.frost.material != right.slow.material or left.butter.material != null or left.flame.material == left.frost.material:
		return _fail("ice family or non-elemental butter")
	for repeat in 4:
		stage._process(0.0)
		if right.flame.transform != original or right.flame.self_modulate != held: return _fail("stationary simulation clock drift")
	a.burn_until = 0.0
	b.slow_until = 0.0
	stage._process(0.0)
	if left.flame.visible or right.slow.visible or not (right.flame.visible and left.frost.visible and left.slow.visible):
		return _fail("one expiration affected another target")
	if right.flame.transform != original or right.flame.self_modulate != held: return _fail("state leaked across targets")
	var fx: MintProjectileEffects = stage.art.projectile_fx
	for i in 1024:
		var kind := "star" if i % 4 < 2 else "pea"
		var element := "fire" if i % 2 else "ice"
		fx.contact(kind,element,Vector2(355,350),Vector2.RIGHT,100.0,false)
		fx.relay(element,Vector2(355,350),(b if i % 2 else a).get_instance_id(),100.0)
		fx.corn_contact("popcorn" if i % 2 else "normal",Vector2(502,350),100.0,true)
		if fx.bursts.size() > fx.MAX_CONTACTS or fx.corn_bursts.size() > fx.MAX_CORN: return _fail("unbounded records")
	fx.follow_relays(stage.art.peeks)
	if fx.relays.size() != fx.MAX_RELAYS or fx.bursts.size() != fx.MAX_CONTACTS or fx.corn_bursts.size() != fx.MAX_CORN:
		return _fail("transfer overload stole impact slots")
	var counts := {}
	for burst: Dictionary in fx.bursts: counts[burst.art] = counts.get(burst.art,0)+1
	if not counts.has_all(["ice","fire","star_ice","star_fire"]) or fx.get_child_count() != 0: return _fail("shared producers or per-hit nodes")
	print("MOTION overflow 1024+1024+1024, active ",counts,", corn ",fx.corn_bursts.size(),", relays ",fx.relays.size(),", children ",fx.get_child_count())
	left.slow.hide()
	fx.follow_relays(stage.art.peeks)
	if fx.relays.size() != fx.MAX_RELAYS/2 or not fx.relays.all(func(link): return link.target == b.get_instance_id()):
		return _fail("stale destination or lost neighbor")
	fx.sync(280.0)
	fx.contact("star","ice",Vector2(811,390),Vector2.LEFT,280.0,false)
	fx.sync(290.0)
	if fx.bursts.size() != 1 or fx.bursts[0].born != 280.0: return _fail("old burst retained, or new one lost")
	fx.sync(330.0)
	if fx.corn_bursts.size() != fx.MAX_CORN/2: return _fail("corn lifetimes")
	fx.sync(701.0)
	if not fx.bursts.is_empty() or not fx.corn_bursts.is_empty(): return _fail("queue leak")
	if not fx.relays.is_empty(): return _fail("relay clock leak")
	fx.relay("fire",Vector2(290,270),b.get_instance_id(),701.0)
	fx.follow_relays({})
	if not fx.relays.is_empty(): return _fail("removed recipient")
	# Free an active receiver, not only an already-empty effects layer.
	fx.relay("fire",Vector2(290,270),b.get_instance_id(),701.0)
	fx.follow_relays(stage.art.peeks)
	if fx.relays.size() != 1: return _fail("no active cue at teardown")
	var flame_ref: WeakRef = weakref(right.flame)
	var fx_ref: WeakRef = weakref(fx)
	root.remove_child(stage)
	stage.queue_free()
	await process_frame
	await process_frame
	if flame_ref.get_ref() != null or fx_ref.get_ref() != null: return _fail("stage released but effect survived")
	print("PASS: two immutable palettes, independent phases, stasis, expiry, bounded records and scene teardown")
	quit()

func _fail(note: String) -> void:
	printerr("FAIL: "+note)
	quit(1)
