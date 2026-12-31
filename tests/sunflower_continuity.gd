extends SceneTree
## Exercise the actual battle rig over both former cel boundaries, including
## when a friendly look is interrupted and the scene is redrawn while paused.
var failures := 0
var drift := 0.0
var step := 0.0
var steps_checked := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, message: String) -> void:
	if ok: return
	if failures < 8: printerr(message)
	failures += 1

func _run() -> void:
	for twin in [false,true]:
		var run := MintRun.new(MintCatalog.from_baseline(),7213)
		if twin: run.passives.twin_sunflower = "blue"
		var world := MintBattle.new(run)
		world.next_sky = INF
		world.waves.next_regular_ms = 60000.0
		var flower := world.add_plant("sunflower",Vector2i(3,2))
		flower.ready_at = 1000.0
		flower.born = -1200.0
		flower.mint_until = 6000.0
		var art = load("res://scripts/ui/battle_art.gd").new()
		root.add_child(art)
		art.connect_model(world,MintLawnProjection.new(world.lawn))
		art.update_views(0.0)
		var view: Dictionary = art.peeks[flower.get_instance_id()]
		var texture: Texture2D = view.sprite.texture
		var rig = view.stem_rig
		var last: Array[Vector2] = []
		var closed := false
		var rise := false
		var stagger := false
		for tick in 127:
			world.advance(1.0/60.0)
			if tick == 8: art.reactions.neighbors(flower.cell+Vector2i.LEFT,"hello")
			if tick == 27:
				var previous: Vector4 = view.pose
				var smile: float = view.expression.joy
				art.reactions.neighbors(flower.cell+Vector2i.RIGHT,"hammer")
				art.update_views(0.0)
				check(view.pose == previous,"event interrupted a turn with a snap")
				check(smile > 0.5 and view.expression.joy == smile,"face vanished on interruption")
			art.update_views(1.0/60.0)
			check(view.stem_rig == rig and rig.active and view.sprite.texture == texture,"changed rig or base drawing")
			check(rig.bloom.discs.size() == (2 if twin else 1),"missing disc")
			check(view.expression.visible and (not twin or view.secondary.visible),"missing face")
			drift = maxf(drift,rig.root_bone.global_position.distance_to(view.node.global_position))
			closed = closed or (world.suns.is_empty() and view.expression.blink > 0.99 and rig.bloom.bow > 0.045)
			rise = rise or (not world.suns.is_empty() and rig.bloom.bow < -0.045)
			if twin and absf(rig.bloom.age) < 120:
				stagger = stagger or absf(view.expression.blink-view.secondary.blink) > 0.3
			if tick in [47,58,62,77]:
				var held := [rig.bloom.turn,rig.head.global_transform,view.expression.blink,view.pose]
				art.update_views(0.25)
				check(held == [rig.bloom.turn,rig.head.global_transform,view.expression.blink,view.pose],"paused simulation advanced")
			for i in rig.bloom.discs.size():
				var pos: Vector2 = rig.bloom.discs[i].global_position
				if i == last.size(): last.append(pos)
				step = maxf(step,pos.distance_to(last[i]))
				last[i] = pos
				steps_checked += 1
		check(closed and rise and (not twin or stagger),"missing anticipation, release or twin delay")
		check(world.suns.size() == (2 if twin else 1),"production count")
		check(rig.bloom.turn.is_zero_approx() and rig.bloom.bow == 0.0,"undamped bloom")
		art.queue_free()
		await process_frame
	check(drift < 0.01 and step < 3.4,"jumping crown or sliding root")
	print("Flower motion at 60 Hz. Samples ",steps_checked,", peak disc step ",step," px, root drift ",drift," px, failures ",failures)
	await preload("res://tests/scene_cleanup.gd").finish(self)
	quit(int(failures > 0))
