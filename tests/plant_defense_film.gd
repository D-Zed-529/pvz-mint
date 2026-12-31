extends SceneTree

func _initialize() -> void:
	call_deferred("_film")

func _film() -> void:
	var args := OS.get_cmdline_user_args()
	var folder := args[0]
	var mode := args[1]
	var before := args.has("before")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800, 480) if mode == "guards" or args.has("small") else Vector2i(1200, 720)
	var run := MintRun.new(MintCatalog.from_baseline(), 54)
	if mode == "slow": run.passives = {"slow_chew": "white", "big_chomper": "white"}
	if mode == "thorn": run.passives = {"thorn_nut": "gold"}
	var world := MintBattle.new(run)
	world.waves.next_regular_ms = 75000.0
	world.next_sky = 75000.0
	var view = _show(world)
	if mode == "shell":
		await _shell(folder, world, view)
	elif mode == "guards":
		await _guards(folder, before, world, view)
	elif mode == "thorn":
		await _thorn(folder, before, world, view)
	elif mode == "mouth":
		await _mouth(folder, world, view)
	else:
		await _chomp(folder, mode, before, world, view)

func _shell(folder: String, world: MintBattle, view) -> void:
	var wall := world.add_plant("wallnut", Vector2i(4, 2))
	var walker := world.add_zombie(2, "normal", false)
	walker.x = wall.bounds.end.x - 1.0
	wall.health = walker.bite * 1.5
	walker.last_bite = 0.0
	await create_timer(0.40).timeout
	var sprite: Sprite2D = view.art.peeks[wall.get_instance_id()].sprite
	# The shell breathes continuously. Compare compression at equal
	# breathing scale, while still requiring the full rebound.
	var peek: Dictionary = view.art.peeks[wall.get_instance_id()]
	var rest = preload("res://scripts/ui/plant_spring.gd")
	var standing: float = sprite.scale.y / rest.rest(wall, peek, world.now, world.t.HIT_FLASH_DURATION).y
	if not await _capture(folder, "standing"): return _fail("standing")
	while wall.bite_hits == 0: await process_frame
	await create_timer(0.04).timeout
	if sprite.scale.y > standing * 0.94 or not await _capture(folder, "brace"): return _fail("shell compression")
	await create_timer(0.35).timeout
	var recovered: float = sprite.scale.y / rest.rest(wall, peek, world.now, world.t.HIT_FLASH_DURATION).y
	if not is_equal_approx(recovered, standing) or not await _capture(folder, "recover"): return _fail("rebound")
	while world.plants.has(wall.cell): await process_frame
	await create_timer(0.15).timeout
	if view.art.plant_strikes.shell_chips.is_empty() or sprite.get_parent().scale.y >= 0.9 or not await _capture(folder, "crumble"):
		return _fail("final shell drop")
	await create_timer(0.65).timeout
	if is_instance_valid(sprite) or not view.art.plant_strikes.shell_chips.is_empty(): return _fail("shell cleanup")
	print("PASS: two timed bites, shell compression, rebound, crumble and cleanup")
	await preload("res://tests/scene_cleanup.gd").finish(self,view)
	quit()

func _show(world: MintBattle):
	var view = load("res://scenes/battle.tscn").instantiate()
	view.state = world
	root.add_child(view)
	return view

func _thorn(folder: String, before: bool, world: MintBattle, view) -> void:
	var plant := world.add_plant("wallnut", Vector2i(3, 2))
	var zombie := world.add_zombie(2, "normal", false)
	zombie.x = plant.bounds.end.x + 130.0
	zombie.speed = 0.0
	await create_timer(0.35).timeout
	var actor: Sprite2D = view.art.peeks[plant.get_instance_id()].sprite
	var full := actor.texture
	var card: Texture2D = view.cards.wallnut.figure.texture
	view._select("wallnut")
	if (full != card and (not full is AtlasTexture or full.atlas != card)) or full != view.preview.texture:
		return _fail("same complete thorn in field, preview and card")
	view._cancel()
	if not await _capture(folder, "thorn-full"): return _fail("capture full thorn")
	var hp := zombie.life
	zombie.x = plant.bounds.end.x - 4.0
	zombie.last_bite = -10000.0
	await create_timer(0.12).timeout
	if plant.health >= plant.max_health or not is_equal_approx(hp - zombie.life, (plant.max_health - plant.health) * 0.5):
		return _fail("gold thorn reflects half the actual bite damage")
	zombie.x = plant.bounds.end.x + 130.0
	var frames: Array[Texture2D] = [full]
	for fraction: float in [0.55, 0.25]:
		plant.damage(plant.health - plant.max_health * fraction, world.now, world.run)
		await create_timer(0.13).timeout
		if actor.texture in frames or not await _capture(folder, "thorn-%d" % roundi(fraction * 100.0)):
			return _fail("same thresholds show two distinct wear states")
		frames.append(actor.texture)
	if not before:
		var sources := ["wallnut_thorn.png", "wallnut_thorn_wear_1.png", "wallnut_thorn_wear_2.png"]
		for i in frames.size():
			var frame: Texture2D = frames[i]
			if not frame is AtlasTexture or frame.atlas.resource_path.get_file() != sources[i] or frame.region != (frames[0] as AtlasTexture).region:
				return _fail("all three wear states use the aligned original large-spike character")
		var resume: MintBattle = MintCheckpoint.restore(world.run.catalog, MintCheckpoint.pack(world)).battle
		var restored: MintPlant = resume.plants[plant.cell]
		if restored.health != plant.health or restored.art != plant.art: return _fail("wear follows restored health")
		root.remove_child(view)
		view.queue_free()
		view = _show(resume)
		await process_frame
		await process_frame
		if view.art.peeks[restored.get_instance_id()].sprite.texture != frames[2]: return _fail("restore shows the true critical portrait")
	print("PASS: thorn seed, field, damage stages and real reflection")
	await preload("res://tests/scene_cleanup.gd").finish(self,view)
	quit()

func _chomp(folder: String, mode: String, before: bool, world: MintBattle, view) -> void:
	var slow := mode == "slow"
	var readouts := slow and OS.get_cmdline_user_args().has("readouts")
	var little := readouts and OS.get_cmdline_user_args().has("little")
	var lane := 0 if slow and OS.get_cmdline_user_args().has("top") else 2
	var p := world.add_plant("chomper", Vector2i(3, lane))
	var target := world.add_zombie(lane, "imp" if little else "buckethead", false)
	target.x = p.bounds.get_center().x + 190.0
	target.speed = 0.0
	var boss := world.add_boss("gargantuar", lane, false)
	boss.x = p.bounds.get_center().x + 260.0
	boss.speed = 0.0
	var adjacent := world.add_zombie(lane + 1, "normal", false)
	adjacent.x = p.bounds.position.x + 58.0
	adjacent.speed = 0.0
	var current := []
	var contacts := []
	if not before:
		world.connect("chomper_bite", func(_p: MintPlant, prey: MintZombie) -> void: current.append(prey))
		world.chomper_pressure.connect(func(_p: MintPlant, targets: Array[MintZombie]) -> void: contacts.append_array(targets))
	await create_timer(0.26).timeout
	if not await _capture(folder, mode + "-idle"): return _fail("idle screenshot")
	var portrait: Texture2D = view.art.peeks[p.get_instance_id()].sprite.texture
	if OS.get_cmdline_user_args().has("look"):
		world.sun = 200
		view._select("chomper")
		var card: Texture2D = view.cards.chomper.figure.texture
		if portrait != view.preview.texture or (portrait != card and portrait.atlas != card):
			return _fail("chomper card, preview and unit use the same idle image")
		view._cancel()
	var boss_hp := boss.life
	var initial := target.life
	var last_ready := p.ready_at
	var spaced := slow and OS.get_cmdline_user_args().has("spaced")
	target.x = p.bounds.get_center().x + (95.0 if spaced else 49.0)
	boss.x = p.bounds.get_center().x + (139.0 if spaced else 89.0)
	if little: target.x = boss.center_x() - target.width * 0.5
	if slow: world.now = last_ready - 1.0
	await physics_frame
	await physics_frame
	if not await _capture(folder, mode + "-bite"): return _fail("bite screenshot")
	if slow:
		var ordered := OS.get_cmdline_user_args().has("contact-order")
		var poses: Array[int] = []
		var drift := [0.0]
		var active: Dictionary = view.art.peeks[p.get_instance_id()]
		var inspect := func() -> void:
			var rig = active.double_chomper_rig
			var head: Dictionary = rig.heads[0]
			var opening: float = head.lower.rotation
			var step := 0 if opening > -0.08 else (1 if opening < -0.58 else 4)
			if poses.is_empty() or poses.back() != step: poses.append(step)
			drift[0] = maxf(drift[0], rig.root_bone.global_position.distance_to(active.node.global_position))
			drift[0] = maxf(drift[0], head.upper.global_position.distance_to(head.lower.global_position))
		if ordered:
			var layer: Node2D = view.art.plant_strikes.pressure_layer
			var giant: Node2D = view.art.peeks[boss.get_instance_id()].node
			var giant_z: int = giant.z_index + view.art.actors.z_index
			if layer == null or layer.z_as_relative or layer.z_index <= giant_z or giant.z_index <= active.node.z_index:
				return _fail("only the hit accents should rise above the giant")
			if view.art.plant_strikes.pressure[0].hits.size() != 2: return _fail("one marker per successful same-lane target")
			RenderingServer.frame_post_draw.connect(inspect)
		var strength := float(world.run.passive_value("slow_chew"))
		if p.state != "" or target.life != initial - strength or boss.life != boss_hp - strength or adjacent.life != adjacent.max_life or p.ready_at - world.now < 1950.0:
			return _fail("slow chew remains timed damage without a swallow")
		if not before and (current.size() <= 0 or current.back() != null): return _fail("slow chew has no claimed prey")
		if not before and (contacts.size() != 2 or target not in contacts or boss not in contacts or view.art.plant_strikes.pressure.size() != 1):
			return _fail("only successful same-lane hits get snap feedback")
		await create_timer(0.07).timeout
		if not await _capture(folder, "slow-snap"): return _fail("slow snap screenshot")
		await create_timer(0.24).timeout
		if not await _capture(folder, "slow-recovered") or (not before and view.art.peeks[p.get_instance_id()].sprite.texture != portrait):
			return _fail("slow chew closes then returns to idle without digestion")
		if not before and not view.art.plant_strikes.pressure.is_empty(): return _fail("snap layer clears at the end")
		if readouts:
			var companion: Dictionary = view.art.peeks[target.get_instance_id()]
			var large: Dictionary = view.art.peeks[boss.get_instance_id()]
			var meter: ProgressBar = companion.meter
			var main: ProgressBar = large.meter
			var coverage := meter.get_global_rect().intersection(main.get_global_rect()).get_area() / meter.size.x / meter.size.y
			print("READOUT ", target.id, " HP ", target.life, "/", target.max_life, "  Giant ", boss.life, "/", boss.max_life,
				"  covered=", snappedf(coverage, 0.01), "  origins=", meter.global_position, " / ", main.global_position)
			if not meter.visible or not main.visible or not is_equal_approx(meter.value, target.life / target.max_life) or not is_equal_approx(main.value, boss.life / boss.max_life):
				return _fail("independent live health, not an aggregate")
			if companion.node.z_index >= large.node.z_index or view.art.peeks[adjacent.get_instance_id()].meter.visible:
				return _fail("no body reordering or spill onto the adjacent lane")
			if coverage > 0.0 or meter.position.y >= main.position.y or meter.z_index <= large.node.z_index:
				return _fail("the giant still hides the independently damaged companion meter")
			if main.position.y != 2.0 or main.z_index != 0: return _fail("the boss retains its original foot meter")
			var held := meter.position
			view.paused = true
			await create_timer(0.08).timeout
			if held != meter.position: return _fail("meter offsets moved during pause")
			view.paused = false
			if OS.get_cmdline_user_args().has("trio"):
				var third := world.add_zombie(lane, "imp", false)
				third.x = boss.center_x() - third.width * 0.5 - 17.0
				third.speed = 0.0
				await create_timer(0.04).timeout
				var low: ProgressBar = view.art.peeks[third.get_instance_id()].meter
				if low.visible: return _fail("healthy imp must not gain a bar")
				world.hit(third, 25.0, "pea")
				await create_timer(0.18).timeout
				if not low.visible or not is_equal_approx(low.value, third.life / third.max_life):
					return _fail("third unit's bar must appear on damage")
				if low.get_global_rect().intersects(meter.get_global_rect()) or low.get_global_rect().intersects(main.get_global_rect()):
					return _fail("overlapping giant, walker and imp bars")
				if not await _capture(folder, "slow-trio"): return _fail("three-way overlap")
				print("READOUT trio y: ", main.position.y, ", ", meter.position.y, ", ", low.position.y)
				third.x += 235.0
			boss.x += 128.0
			await create_timer(0.14).timeout
			if not await _capture(folder, "slow-apart") or meter.position.y != 2.0 or meter.z_index != view.art.LawnMeter.NORMAL_Z:
				return _fail("separated units use the original foot meters")
		if ordered:
			RenderingServer.frame_post_draw.disconnect(inspect)
			print("JAW motion ", poses, " root drift ", drift[0])
			var opened := poses.find(0)
			if opened < 0 or poses.slice(opened, opened + 4) != [0,4,1,4] or drift[0] > 0.1: return _fail("open, half-close, closed, half-open without root slide")
	else:
		if p.state != "digesting" or target.life != 0.0 or boss.life != boss_hp or adjacent.life != adjacent.max_life:
			return _fail("nearest normal prey only, boss remains immune to a swallow")
		if not before and (current != [target] or view.art.peeks[p.get_instance_id()].sprite.texture == portrait):
			return _fail("real prey cue and separate lunge")
		if OS.get_cmdline_user_args().has("jaw-evidence"):
			await create_timer(0.078).timeout
			if not await _capture(folder, "chomp-close"): return _fail("record the jaw closure while the giant stays in front")
			if OS.get_cmdline_user_args().has("jaw-inbetween"):
				var jaw: Dictionary = view.art.peeks[p.get_instance_id()].double_chomper_rig.heads[0]
				if jaw.lower.rotation <= -0.69 or jaw.lower.rotation >= 0.24 or jaw.upper.global_position != jaw.lower.global_position or view.art.peeks[boss.get_instance_id()].node.z_index <= view.art.peeks[p.get_instance_id()].node.z_index:
					return _fail("a real bite uses a hinged jaw transition behind the giant")
		await create_timer(0.35).timeout
		if not await _capture(folder, "chomp-digest"): return _fail("digest screenshot")
		var restored: MintBattle = MintCheckpoint.restore(world.run.catalog, MintCheckpoint.pack(world)).battle
		var loaded: MintPlant = restored.plants[p.cell]
		if loaded.state != p.state or loaded.ready_at != p.ready_at: return _fail("digest state and deadline survive saving")
		root.remove_child(view)
		view.queue_free()
		view = _show(restored)
		await process_frame
		await process_frame
		if not await _capture(folder, "chomp-restored"): return _fail("restored digest screenshot")
		restored.now = loaded.ready_at - 1.0
		await create_timer(0.20).timeout
		if loaded.state != "swallowing" or not await _capture(folder, "chomp-gulp"): return _fail("existing swallowing phase")
		await create_timer(0.66).timeout
		if loaded.state != "" or not await _capture(folder, "chomp-recovered"): return _fail("original recovery and idle return")
	print("PASS: %s original bite, immunity and timing" % mode)
	await preload("res://tests/scene_cleanup.gd").finish(self,view)
	quit()

func _guards(folder: String, before: bool, world: MintBattle, view) -> void:
	var shell_art := OS.get_cmdline_user_args().has("shell-art")
	var nut := world.add_plant("wallnut", Vector2i(3, 1))
	var thorn := world.add_plant("wallnut", Vector2i(3, 2))
	var plant := world.add_plant("peashooter", Vector2i(3, 3))
	var attacker := world.add_zombie(1, "conehead", false)
	attacker.x = nut.bounds.end.x + 100.0
	attacker.speed = 0.0
	world.run.add_item("pumpkin", "gold")
	if not MintItems.activate_in_battle(world, "pumpkin|gold", plant.bounds.get_center()): return _fail("real shield placement")
	await create_timer(0.25).timeout
	var shield_cap := plant.shield_max
	var normal_texture: Texture2D = view.art.peeks[nut.get_instance_id()].sprite.texture
	var shield_texture: Texture2D = view.art.peeks[plant.get_instance_id()].overlay.texture
	if shell_art:
		view._select("wallnut")
		var intact := MintPlantCombatArt.guard_pose(0, 0)
		if normal_texture != intact or view.cards.wallnut.figure.texture != intact or view.preview.texture != intact:
			return _fail("intact shell uses the same original plant identity on tray, outline and field")
		if not await _capture(folder, "guards-seed-preview"): return _fail("record the same shell at three real scales")
		view._cancel()
	if shield_cap != 1200.0 or not await _capture(folder, "guards-full"): return _fail("gold shield maximum and intact art")
	nut.damage(nut.max_health * 0.47, world.now, world.run)
	thorn.damage(thorn.max_health * 0.47, world.now, world.run)
	plant.damage(560.0, world.now, world.run)
	if shell_art:
		await create_timer(0.065).timeout
		if view.art.plant_strikes.shell_chips.is_empty() or not await _capture(folder, "guards-shell-crack"):
			return _fail("crossing the real threshold drops the small shell pieces")
	await create_timer(0.25).timeout
	if plant.health != plant.max_health or plant.shield != 640.0 or not await _capture(folder, "guards-nut-worn"):
		return _fail("mid wear, shield absorbs first")
	if not before and view.art.peeks[plant.get_instance_id()].overlay.texture == shield_texture: return _fail("worn pumpkin silhouette")
	world.run.passives.thorn_nut = "gold"
	await create_timer(0.08).timeout
	if not await _capture(folder, "guards-worn"): return _fail("worn thorn silhouette")
	world.run.passives.erase("thorn_nut")
	nut.damage(nut.max_health * 0.31, world.now, world.run)
	thorn.damage(thorn.max_health * 0.31, world.now, world.run)
	plant.damage(440.0, world.now, world.run)
	if shell_art:
		await create_timer(0.09).timeout
		var shells: Array = view.art.plant_strikes.shell_chips
		if shells.is_empty() or shells.back().stage != 2 or not await _capture(folder, "guards-shell-chip"):
			return _fail("critical wear sheds its larger offcut")
	await create_timer(0.23).timeout
	if plant.shield != 200.0 or not await _capture(folder, "guards-critical"): return _fail("critical shield and walnut")
	if not before and view.art.peeks[nut.get_instance_id()].sprite.texture == normal_texture: return _fail("critical walnut silhouette")
	world.run.passives.thorn_nut = "gold"
	await process_frame
	if not await _capture(folder, "guards-thorn-critical"): return _fail("critical thorn silhouette")
	var restored: MintBattle = MintCheckpoint.restore(world.run.catalog, MintCheckpoint.pack(world)).battle
	var shielded: MintPlant = restored.plants[plant.cell]
	if shielded.shield != 200.0 or shielded.shield_max != 1200.0 or restored.plants[nut.cell].health != nut.health:
		return _fail("shield and nut current health survive saving")
	root.remove_child(view)
	view.queue_free()
	view = _show(restored)
	plant = shielded
	world = restored
	await process_frame
	await process_frame
	if shell_art and not view.art.plant_strikes.shell_chips.is_empty():
		return _fail("an already chipped plant does not replay the wear effect on restoring")
	if not before:
		var meter: ProgressBar = view.art.peeks[plant.get_instance_id()].shield_meter
		if not meter.visible or not is_equal_approx(meter.value, 1.0 / 6.0): return _fail("restored shield readout")
	if not await _capture(folder, "guards-restored"): return _fail("restored shield screenshot")
	var hp := plant.health
	plant.damage(240.0, world.now, world.run)
	if plant.shield != 0.0 or plant.health != hp - 40.0: return _fail("shield breaks and passes only excess damage")
	await create_timer(0.10).timeout
	if not await _capture(folder, "guards-breaking"): return _fail("breaking screenshot")
	if not before:
		var pieces: Dictionary = view.art.peeks[plant.get_instance_id()]
		if pieces.shield_meter.visible or not pieces.meter.visible or not pieces.overlay.visible:
			return _fail("shell may fade visually, but the shield meter clears on depletion")
	await create_timer(0.35).timeout
	if view.art.peeks[plant.get_instance_id()].overlay.visible or not await _capture(folder, "guards-gone"):
		return _fail("remaining plant visible, broken shield goes away")
	print("PASS: shield values, original bite allocation and checkpoint")
	await preload("res://tests/scene_cleanup.gd").finish(self,view)
	quit()

func _mouth(folder: String, world: MintBattle, view) -> void:
	var p := world.add_plant("chomper", Vector2i(3, 2))
	var z := world.add_zombie(2, "conehead", false)
	z.x = p.bounds.get_center().x + float(world.t.CHOMPER_ATTACK_RANGE) - z.width * 0.5 + 22.0
	z.speed = 57.0
	z.bite_interval = 40000.0
	while p.state.is_empty(): await physics_frame
	if not await _capture(folder, "mouth-lunge") or z.life != 0.0 or view.art.swallowed.size() != 1:
		return _fail("natural approach, clean lunge and single claimed victim")
	await create_timer(0.10).timeout
	if not await _capture(folder, "mouth-pull"): return _fail("pull screenshot")
	await create_timer(0.22).timeout
	if not await _capture(folder, "mouth-chew") or not view.art.swallowed.is_empty(): return _fail("prey must leave the visual layer after the bite")
	print("PASS: natural approach, swallowed sprite and cleanup")
	await preload("res://tests/scene_cleanup.gd").finish(self,view)
	quit()

func _capture(folder: String, file: String) -> bool:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().save_png(folder.path_join(file + ".png")) == OK

func _fail(reason: String) -> void:
	printerr("FAIL: " + reason)
	quit(1)
