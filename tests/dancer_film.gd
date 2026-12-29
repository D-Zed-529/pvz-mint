extends SceneTree

func _initialize() -> void:
	call_deferred("_film")

func _film() -> void:
	var args := OS.get_cmdline_user_args()
	var folder := args[0]
	var baseline := args.size() > 1 and args[1] == "before"
	var floor := args.has("floor")
	var edge := args.has("edge")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800, 480) if edge or args.has("small") else Vector2i(1200, 720)
	var run := MintRun.new(MintCatalog.from_baseline(), 42)
	run.level = 10
	run.boss_order.assign(["dancer", "gargantuar", "writer"])
	var world := MintBattle.new(run)
	world.t = world.t.duplicate()
	world.t.ZOMBIE_SPAWN_X = world.lawn.rect.end.x - 115.0 if edge else 735
	world.waves.next_regular_ms = 30000
	world.next_sky = 30000
	var stage = load("res://scenes/battle.tscn").instantiate()
	stage.state = world
	root.add_child(stage)
	for slot: Vector2i in [Vector2i(1, 1), Vector2i(1, 3), Vector2i(4, 0), Vector2i(4, 4)]:
		world.add_plant("wallnut" if slot.x == 4 else "sunflower", slot)
	await create_timer(0.25).timeout
	var lead := world.add_boss("dancer", 1 if edge else 2, false)
	if lead.followers.size() != 4 or world.zombies.size() != 5:
		return _fail("the boss spawns its four companions on the same update")
	for slot: String in MintZombieActions.DANCE_SLOTS:
		var crew: MintZombie = lead.followers[slot]
		var offset: Vector2i = MintZombieActions.DANCE_SLOTS[slot]
		if crew.x != lead.x + offset.x or crew.row != lead.row + offset.y or crew.max_life != floorf(lead.max_life * 0.5) or crew.bite != lead.bite:
			return _fail("companion spacing or stats changed")
	await create_timer(0.16).timeout
	if floor:
		var lamps := _lamps(stage.art)
		if lamps.size() != 5 or lamps[0].z_index != 5 or lamps[0].material.get_shader_parameter("rim_ink") == lamps[1].material.get_shader_parameter("rim_ink"):
			return _fail("one copper floor light and four distinct violet floor lights beneath the figures")
		var right_edge := MintLawnProjection.SCREEN_RECT.end.x
		if edge and (lamps[2].position.x <= right_edge - 42.0 or lamps[2].position.x >= right_edge):
			return _fail("the rear position near the street keeps a real anchored light")
	if not await _capture(folder, "dance-arrival"):
		return _fail("save arrival screenshot")
	var lead_sprite: Sprite2D = stage.art.peeks[lead.get_instance_id()].sprite
	var upper: ProgressBar = stage.art.peeks[lead.followers.up.get_instance_id()].meter
	if not baseline:
		if upper.global_position.y < 79.0 or upper.global_position.y >= lead_sprite.global_position.y - 65.0:
			return _fail("upper companion health bar must clear the seed tray and lead")
		if lead_sprite.texture != MintFittedWalkerArt.frames("dancing")[3].texture:
			return _fail("the summon uses the raised pointing arm")
	if not baseline and not stage.art.dance_cues.has(lead.get_instance_id()):
		return _fail("the initial cue should be visual and keyed to the same lead")
	if edge:
		var crew: MintZombie = lead.followers.up
		if not world.hit(crew, 1.0, "pea"): return _fail("edge damage must reveal the upper companion's bar")
		var original_x := crew.x
		var at_hit := world.now
		for x: float in [original_x, 968.0]:
			crew.x = x
			for age: float in [0.0, 18.33, 83.0]:
				world.now = at_hit + age
				stage.art.update_views(0.0)
				if not _clear_crew_meter(stage, lead, crew, x != original_x):
					return _fail("top-row companion bar clips HUD or covers a face at hit + %.2f ms" % age)
		crew.x = original_x
		world.now = at_hit
		await create_timer(0.65).timeout
		if not _lamps(stage.art).is_empty() or not await _capture(folder, "dance-edge-cleared"):
			return _fail("the small-window edge cue fades with no ground marks left behind")
		print("PASS: 路缘小窗舞台光的锚点及自然退场")
		await preload("res://tests/scene_cleanup.gd").finish(self, stage)
		quit()
		return
	var front: MintZombie = lead.followers.front
	var front_sprite: Sprite2D = stage.art.peeks[front.get_instance_id()].sprite
	var crew_steps := {}
	var lead_shift := -1.0
	var skeleton_seen := false
	var last_sole := Vector2.INF
	var last_support := -1
	var watch_until := world.now + 2150.0
	var walk_frame: Texture2D = null if baseline else MintFittedWalkerArt.frames("dancing")[1].texture
	while world.now < watch_until:
		crew_steps[front_sprite.texture] = true
		if not baseline and lead_sprite.texture == walk_frame and lead_shift < 0.0:
			var art: Dictionary = stage.art.peeks[lead.get_instance_id()]
			lead_shift = art.distance
			skeleton_seen = art.stride_skin.visible and lead_sprite.self_modulate.a==0.0
		if not baseline:
			var rig = stage.art.peeks[lead.get_instance_id()].get("stride_skin")
			if rig != null and rig.visible:
				var sole: Vector2 = rig.sole_world(rig.support)
				if last_support == rig.support and last_sole.distance_to(sole) > 0.01:
					return _fail("lead must keep the loaded shoe planted across cel changes")
				last_sole = sole
				last_support = rig.support
		await process_frame
	if not baseline and crew_steps.size() < 3:
		return _fail("companion walk must show three distinct silhouettes")
	if args.has("counterstep") and not crew_steps.has(MintFittedWalkerArt.crew_walk(2).texture):
		return _fail("the opposite-shoulder stride is shown during real movement")
	if not baseline and (absf(lead_shift - 26.0) > 1.4 or not skeleton_seen):
		return _fail("the lead must stay on the continuous rig at the 26-pixel pose boundary")
	if not await _capture(folder, "dance-walk"):
		return _fail("save walking screenshot")
	var walk_speed := lead.speed
	var original_row := lead.row
	var block_cell := world.lawn.cell_at(Vector2(lead.x + 4.0, lead.bounds(world.lawn).get_center().y))
	var wall := world.add_plant("wallnut", block_cell)
	var before := wall.health
	lead.last_bite = world.now - lead.bite_interval
	await create_timer(0.14).timeout
	if not lead.attacking or wall.health != before - lead.bite or lead.speed != walk_speed or lead.row != original_row:
		return _fail("lead real bite, movement and row must remain unchanged")
	var lead_drawn: Dictionary = stage.art.peeks[lead.get_instance_id()]
	var f := lead_sprite.texture as AtlasTexture
	if not baseline and (float(lead_drawn.get("bite_pose_at", -INF)) != lead.visual_bite_at
			or f == null or not f.atlas.resource_path.ends_with("dance_meal_lead.png")):
		return _fail("the real bite has the recorded mouthful frame, then the same feeding set follows through")
	if not await _capture(folder, "dance-bite"):
		return _fail("save bite screenshot")
	wall.health = 0
	var prior_time := world.now
	world.hit(front, front.max_life, "pea")
	await create_timer(0.10).timeout
	if not lead.resummons.has("front") or lead.followers.front != front:
		return _fail("companion comes back on the scheduled timer")
	var when: float = lead.resummons.front
	if when - prior_time > world.t.DANCER_RESUMMON_TIME + 50.0 or when - prior_time < world.t.DANCER_RESUMMON_TIME:
		return _fail("resummon delay drift")
	while world.now < when + 32.0:
		await physics_frame
	if lead.followers.front == front or lead.resummons.has("front") or world.zombies.size() != 5:
		return _fail("exactly one new companion fills the same slot")
	if not baseline and not stage.art.dance_cues.has(lead.get_instance_id()):
		return _fail("real resummon should cue the lead's art again")
	await create_timer(0.08).timeout
	if floor and _lamps(stage.art).size() != 2:
		return _fail("only the lead and its new companion light up on a refill")
	if not await _capture(folder, "dance-return"):
		return _fail("save resummon screenshot")
	await create_timer(0.63).timeout
	if floor and not _lamps(stage.art).is_empty(): return _fail("floor lamps clear naturally")
	if args.has("finale"):
		var painter: Dictionary = stage.art.peeks[lead.get_instance_id()]
		var hp := lead.life
		world.hit(lead, 20, "pea")
		await create_timer(0.05).timeout
		if lead_sprite.texture != MintFittedWalkerArt.frames("disco_finale")[1].texture or lead.life != hp - 20 or not await _capture(folder, "dance-recoil"):
			return _fail("a real hit breaks the beat")
		await create_timer(0.26).timeout
		var reward := run.kill_coin_reward(lead.coin)
		var balance := run.coins
		var upper_anchor := upper.position
		world.hit(lead, lead.life, "pea")
		await create_timer(0.105).timeout
		if painter.meter.visible or painter.lead_previous.visible or not await _capture(folder, "dance-fall"):
			return _fail("no residual crossfade or floating meter")
		await create_timer(0.12).timeout
		if lead_sprite.texture != MintFittedWalkerArt.frames("disco_finale")[2].texture or not await _capture(folder, "dance-bow"):
			return _fail("kneeling final bow")
		stage.paused = true
		var transform := lead_sprite.global_transform
		await create_timer(0.14).timeout
		if lead_sprite.global_transform != transform: return _fail("pause holds the final bow")
		stage.paused = false
		await create_timer(0.38).timeout
		if not stage.art.retired_enemies.is_empty() or world.zombies.size() != 4 or run.coins != balance + reward or not await _capture(folder, "dance-clear"):
			return _fail("one reward and four surviving companions")
		if upper.position != upper_anchor: return _fail("upper companion keeps its anchor through the bow")
		print("PASS: lead recoil, fall, pause, bow and exit")
	print("PASS: 舞王与四名伴舞同刻入场，原位置、咬伤、半血与补召时序")
	await preload("res://tests/scene_cleanup.gd").finish(self, stage)
	quit()

func _lamps(layer: Node) -> Array[Node]:
	return layer.get_children().filter(func(node: Node) -> bool:
		return node is Sprite2D and node.material is ShaderMaterial and node.material.shader.resource_path.ends_with("dance_floor.gdshader"))

func _clear_crew_meter(stage, lead: MintZombie, crew: MintZombie, right_edge: bool) -> bool:
	var track: Dictionary = stage.art.peeks[crew.get_instance_id()]
	var bar: ProgressBar = track.meter
	var inverse := bar.get_global_transform().affine_inverse()
	# Test the painted pill, not its transparent corners. The boss plate
	# ends at y=82.2 (including its outline). Brief hit lean is intentional.
	var mark := Rect2()
	for corner: Vector2 in [Vector2(2, 0.6), Vector2(bar.size.x - 2, 0.6),
			Vector2(1, bar.size.y - 1), Vector2(bar.size.x - 1, bar.size.y - 1)]:
		var spot := bar.get_global_transform() * corner
		mark = Rect2(spot, Vector2.ZERO) if not mark.has_area() and corner == Vector2(2, 0.6) else mark.expand(spot)
	print("TOP CREW METER ", mark, " right_edge=", right_edge, " tilt=", rad_to_deg(track.node.rotation))
	if not bar.visible or mark.position.y < 82.2 or mark.position.x < 0.0 or mark.end.x > 998.0:
		return false
	if (mark.get_center().x < track.node.position.x) != right_edge: return false
	var group := lead.followers.values() + [lead]
	var source_images := {}
	for zombie: MintZombie in group:
		var sprite: Sprite2D = stage.art.peeks[zombie.get_instance_id()].sprite
		if not sprite.visible or not sprite.texture is AtlasTexture: continue
		var texture: AtlasTexture = sprite.texture
		if not source_images.has(texture.atlas): source_images[texture.atlas] = texture.atlas.get_image()
		var sheet: Image = source_images[texture.atlas]
		if sheet == null or sheet.is_empty(): return false
		var box := sprite.get_rect()
		for px in range(floori(mark.position.x), ceili(mark.end.x)):
			for py in range(floori(mark.position.y), ceili(mark.end.y)):
				var point := Vector2(px + 0.5, py + 0.5)
				var meter_px := inverse * point
				if not Rect2(Vector2(1, 0.5), bar.size - Vector2(2, 1)).has_point(meter_px): continue
				var part := sprite.to_local(point) - box.position
				if not Rect2(Vector2.ZERO, box.size).has_point(part): continue
				var src := Vector2i(texture.region.position + part)
				if sheet.get_pixelv(src).a > 0.6: return false
	return true

func _capture(folder: String, name: String) -> bool:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().save_png(folder.path_join(name + ".png")) == OK

func _fail(message: String) -> void:
	printerr("FAIL: " + message)
	quit(1)
