extends "res://tests/scroll_trim_qa.gd"
## Measure the real actor transforms and opaque source coverage on the shared lawn.
## No screenshots/GPU required. Use a disposable user:// and -- <profile> small|large [audit].
const AIR_EYES := [Vector2(334, 140), Vector2(1102, 139), Vector2(335, 647), Vector2(1103, 650), Vector2(661, 212)]
const ACTORS := ["normal", "conehead", "buckethead", "newspaper", "pole_vault", "football",
	"exploder", "worker_normal", "worker_conehead", "worker_buckethead", "backup_dancer",
	"writer", "miner", "dancer", "winged", "gargantuar", "imp"]
var images := {}
var ink_edges := {}
var crown_spans := {}
var scale_to_window := 0.8

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty(): quit(2); return
	folder = args[0].replace("\\", "/").simplify_path()
	if not OS.get_user_data_dir().replace("\\", "/").simplify_path().begins_with(folder + "/"):
		printerr("Refusing a non-isolated save profile")
		quit(2)
		return
	scale_to_window = 0.8 if args.has("small") else 1.2
	root.size = Vector2i(800, 480) if args.has("small") else Vector2i(1200, 720)
	if change_scene_to_file("res://scenes/title.tscn") != OK: quit(2); return
	await _frames(10)
	_click(current_scene.get_node("Stack/Continue"))
	await _frames(10)
	var campaign = current_scene
	_click(_find("Yard1"))
	await _frames(10)
	_click(_find("NewCampaign"))
	await _frames(10)
	_click(_find("Fill"))
	await _frames()
	_click(_find("Start"))
	await _frames(10)
	_expect(campaign.mode == "game", "real title/save/seed selection reaches the lawn")
	var game = campaign.battle_view
	var battle: MintBattle = campaign.battle
	game.paused = true
	battle.next_sky = 45000.0
	battle.waves.next_regular_ms = 45000.0
	for row: int in [0, 1, 2, 4]:
		crown_spans.clear()
		var heights := {}
		for id: String in ACTORS:
			var size := _measure_stance(game, battle, id, row)
			heights[id] = size
		var values := PackedStringArray()
		for id: String in ACTORS: values.append("%s %.1f" % [id, heights[id].y * scale_to_window])
		print("LANE %d BASE px: %s" % [row + 1, " | ".join(values)])
		var normal: float = heights.normal.y
		print("RATIOS %.3f writer / %.3f giant / %.3f imp (feet seed tray %0.1f px logical)" % [
			float(heights.writer.y) / normal, float(heights.gargantuar.y) / normal,
			float(heights.imp.y) / normal, _feet(game, battle, row).y])
		if not args.has("audit"): _hierarchy(heights, row, crown_spans)
	var porch := {}
	for id: String in ACTORS:
		porch[id] = _measure_porch(game, battle, id)
	var lineup := PackedStringArray()
	for id: String in ACTORS: lineup.append("%s %.1f" % [id, porch[id].y * scale_to_window])
	print("PORCH px: %s" % " | ".join(lineup))
	if not args.has("audit"):
		_hierarchy(porch, -1)
		_action_checks(game, battle)
	if args.has("lineup") and DisplayServer.get_name() != "headless": await _lineup(campaign)
	campaign.queue_free()
	await _frames(3)
	if not errors: print("PASS: title, grass body scale and doorway silhouette")
	quit(int(errors > 0))

func _lineup(campaign: Control) -> void:
	# Optional capture from the actual campaign scene, not a composited preview.
	campaign._new_battle(false)
	await _frames(8)
	var game = campaign.battle_view
	var battle: MintBattle = campaign.battle
	game.paused = true
	battle.next_sky = 45000.0
	battle.waves.next_regular_ms = 45000.0
	for fixture: Array in [["imp", 174.0], ["normal", 336.0], ["writer", 516.0], ["gargantuar", 747.0]]:
		game.developer_spawn = fixture[0]
		var ground: Vector2 = game.projection.world_at(Vector2(fixture[1], 0.0))
		game._place_developer_group(ground.x, 2)
	game._cancel()
	game.art.update_views(0.0)
	await _frames()
	await _shot("zombie-proportions-lineup")

func _feet(game, battle: MintBattle, row: int) -> Vector2:
	var unit := MintZombie.new("normal", row, battle.run)
	var box := unit.bounds(battle.lawn)
	return game.projection.point(Vector2(box.get_center().x, box.end.y))

func _spawn(game, battle: MintBattle, id: String, row: int) -> MintZombie:
	battle.zombies.clear()
	game.developer_spawn = id
	game._place_developer_group(700.0, row)
	for unit in battle.zombies:
		if unit.id == id or (id.begins_with("worker_") and unit.worker):
			return unit
	return null

func _measure_stance(game, battle: MintBattle, id: String, row: int) -> Vector2:
	var unit := _spawn(game, battle, id, row)
	if unit == null: _expect(false, "spawn " + id); return Vector2.ONE
	if unit.worker or id == "miner": unit.mining = "surface"
	var collision := unit.bounds(battle.lawn)
	game.art.update_views(0.0)
	_expect(unit.bounds(battle.lawn) == collision, id + " keeps its simulation bounds")
	var track: Dictionary = game.art.peeks[unit.get_instance_id()]
	var body := _body_bounds(track, id)
	_expect(body.size.y >= 15.0, "has an opaque standing silhouette " + id)
	if id in ["normal", "writer"]:
		var head: Sprite2D = track.rig.street.ordinary.upper if id == "normal" else track.sprite
		var crown := _solid_crown(head, body.position.y + body.size.y / 3.0)
		crown_spans[id] = track.node.position.y - crown
	return body.size

func _measure_porch(game, battle: MintBattle, id: String) -> Vector2:
	var unit := _spawn(game, battle, id, 2)
	if unit == null: _expect(false, "porch spawn " + id); return Vector2.ONE
	var porch = load("res://scripts/ui/breach_actor.gd").new()
	porch.intruder = unit
	root.add_child(porch)
	porch.walk(0.0)
	var body: Rect2
	if unit.worker or id in ["normal","conehead","buckethead"]:
		var walker = porch.porch_worker if unit.worker else porch.porch_street
		_expect(walker != null and walker.street != null and walker.street.is_visible_in_tree(), id + " porch uses visible skeleton")
		body = _street_ink(walker.street) if walker != null and walker.street != null else Rect2()
		porch.enter(0.45)
		_expect(walker != null and walker.street != null and _street_ink(walker.street).has_area(), id + " shows real limbs on the threshold")
	else:
		body = _sprite_ink(porch.figure, id)
	_expect(body.size.y > 15.0, id + " doorway silhouette measured")
	porch.queue_free()
	return body.size

func _hierarchy(heights: Dictionary, row: int, crowns: Dictionary = {}) -> void:
	var where := "porch" if row < 0 else "lane %d" % (row + 1)
	var ordinary: float = heights.normal.y
	var author: float = heights.writer.y
	var giant: float = heights.gargantuar.y
	var imp: float = heights.imp.y
	var crew: float = heights.backup_dancer.y / ordinary
	var vaulter: float = heights.pole_vault.y / ordinary
	var athlete: float = heights.football.y / ordinary
	var pilot: float = heights.winged.y / ordinary
	# The bare ordinary walker now keeps its full standing height under the rack.
	# The first-row caps for every other actor are deliberately unchanged.
	# Test the stock constrained lineup against its peers, not the bare crown.
	if row == 0:
		for id: String in ACTORS:
			if id not in ["normal", "gargantuar", "dancer"]:
				_expect(giant > float(heights[id].y), where + " giant exceeds capped " + id)
			if id != "imp":
				_expect(imp < float(heights[id].y), where + " imp smaller than " + id)
		return
	_expect(crew >= 0.91 and crew <= 1.17, where + " backup dancer matches the ordinary scale with its afro: %.3f" % crew)
	_expect(vaulter >= 0.91 and vaulter <= 1.14, where + " vaulter remains ordinary-sized even counting the carried pole: %.3f" % vaulter)
	_expect(athlete >= 1.04 and athlete <= 1.18, where + " armored athlete is slightly, not massively, bigger: %.3f" % athlete)
	# Opaque walk-cell bounds vary by at most a few image texels at the cuffs.
	# Compare the pilot body with half a logical pixel of raster tolerance.
	_expect(float(heights.winged.y) + 0.5 >= ordinary * 0.90 and pilot <= 1.10,
		where + " pilot body without wings: %.3f" % pilot)
	print("SCALE %s: backup %.3f / vaulter %.3f / football %.3f / wing-pilot %.3f" % [where, crew, vaulter, athlete, pilot])
	var stature := float(crowns.get("writer", author)) / float(crowns.get("normal", ordinary))
	_expect(is_finite(stature) and stature >= 0.95 and stature <= 1.10, where + " writer crown-to-sole proportion: %.3f" % stature)
	if crowns.is_empty(): print("STATURE %s: %.3fx across the whole opaque body" % [where, stature])
	else: print("STATURE %s: %.3fx at the structural crown, %.3fx with hat/hair tips" % [where, stature, author / ordinary])
	_expect(giant >= ordinary * 1.18, where + " giant is visibly bigger than an ordinary body")
	_expect(imp >= ordinary * 0.44 and imp <= ordinary * 0.58, where + " retained tiny Imp scale, not a further drastic cut")
	for id: String in ACTORS:
		if id != "gargantuar":
			var margin := 1.07 if row < 0 else 1.14
			_expect(giant > float(heights[id].y) * margin, where + " giant clearly exceeds " + id)
		if id != "imp": _expect(imp < float(heights[id].y), where + " imp smaller than " + id)

func _action_checks(game, battle: MintBattle) -> void:
	var visuals = load("res://scripts/ui/zombie_visuals.gd")
	var prop = load("res://scripts/ui/boss_story_art.gd")
	var rulers = load("res://scripts/ui/zombie_proportions.gd")
	var author := _spawn(game, battle, "writer", 2)
	var original := battle.now + 3.0
	for elapsed: float in [25.0, 160.0, float(battle.t.WRITER_WRITE_TIME) + 120.0]:
		battle.now = original + elapsed
		author.action_at = original
		author.action_col = 5
		author.action_row = 2
		game.art.update_views(0.0)
		var view: Dictionary = game.art.peeks[author.get_instance_id()]
		var sprite: Sprite2D = view.sprite
		var pose: Dictionary = prop.writer_reaction(0) if elapsed < 110.0 else prop.writer_mark(elapsed >= float(battle.t.WRITER_WRITE_TIME))
		_expect(sprite.texture == pose.texture and float(view.visual_height) == 114.0, "author pose and scale during write beats")
		var sole := sprite.to_global(sprite.get_rect().position + Vector2(pose.origin))
		_expect(absf(sole.y - view.node.position.y) <= 5.0, "writing pose keeps its original planted shoe")
		_expect(is_equal_approx(float(view.shadow.position.y), float(view.node.position.y) + 2.0), "author shadow follows turf")
	for lane: int in [0, 2]:
		var giant := _spawn(game, battle, "gargantuar", lane)
		game.art.update_views(0.0)
		var track: Dictionary = game.art.peeks[giant.get_instance_id()]
		var sprite: Sprite2D = track.sprite
		for stride: float in [0.12, 1.21, 2.18]:
			track.distance = stride * 6.5
			game.art.update_views(0.0)
			var step := posmod(floori(stride) + 2, 3)
			var contact := sprite.to_global(sprite.get_rect().position + Vector2(visuals.GIANT_ROOTS[step]))
			var body := _body_bounds(track, "gargantuar")
			_expect(sprite.texture == visuals.giant_step(step), "giant original stride atlas")
			var stock_zoom: float = rulers.giant_zoom(lane, track.node.position.y, 0.274, rulers.GIANT_STRIDE_CROWN[step])
			_expect(sprite.scale.is_equal_approx(Vector2.ONE * stock_zoom), "retained giant scale at the original lane cap")
			_expect(absf(contact.y - track.node.position.y) <= 3.0, "giant stride remains planted")
			_expect(lane > 0 or body.position.y >= 68.0, "first-lane scalp not buried in the seed rack")
		var target := battle.add_plant("wallnut", Vector2i(5, lane))
		giant.x = target.bounds.end.x + 2.0
		giant.attacking = true
		giant.blocked = target
		giant.action_at = battle.now
		battle.hammer_contact.emit(giant, target, false)
		game.art.update_views(0.0)
		var mark := game.projection.point(Vector2(target.bounds.position.x + 7.0, target.bounds.end.y + 3.0)) as Vector2
		var ink := sprite.to_global(sprite.get_rect().position + Vector2(100, 479))
		_expect(sprite.texture == visuals.hammer_pose(1), "unchanged impact-frame route")
		print("HAMMER lane %d: ground socket delta %.1f x %.1f y logical px" % [lane + 1, ink.x - mark.x, ink.y - mark.y])
		var former_lane := 0.64 if lane == 0 else 1.0
		var old_swing := 0.283 * former_lane
		var old_shift := clampf(mark.x - track.node.position.x + 72.0 * former_lane, -29.0 if lane == 0 else -16.0, 28.0)
		var old_ink_x: float = track.node.position.x + (100.0 - float(visuals.HAMMER_ROOTS[1].x)) * old_swing + old_shift
		_expect(absf(ink.x - old_ink_x) < 0.25 and absf(ink.y - mark.y) <= 8.0, "resize preserves the old contact socket and ground plane")
	var imp := _spawn(game, battle, "imp", 2)
	var plant: MintPlant = battle.plants[Vector2i(5, 2)]
	imp.x = plant.bounds.end.x - 1.0
	imp.attacking = true
	imp.blocked = plant
	imp.last_bite = battle.now
	game.art.update_views(0.0)
	var small: Dictionary = game.art.peeks[imp.get_instance_id()]
	var figure: Sprite2D = small.sprite
	_expect(small.has("meal") and small.meal.visible and is_equal_approx(figure.scale.y, 55.0 / 465.0), "small imp bite grip follows new scale")
	_expect(is_equal_approx(float(small.shadow.position.y), float(small.node.position.y) + 2.0), "imp shadow follows turf")
	var sole := figure.to_global(figure.get_rect().position + Vector2(visuals.IMP_CONTACT_ROOTS[1]))
	_expect(absf(sole.y - small.node.position.y) <= 2.5, "imp biting sole remains planted")
	print("ACTION: writer poses, 6 giant planted steps & contact, imp bite/shadow")
	_winged_checks(game, battle)

func _winged_checks(game, battle: MintBattle) -> void:
	var art = load("res://scripts/ui/winged_art.gd")
	for lane: int in [0, 2]:
		var pilot := _spawn(game, battle, "winged", lane)
		var physical := pilot.bounds(battle.lawn)
		var normalized := -1.0
		for phase: float in [0.08, 0.24, 0.39, 0.51, 0.64, 0.96]:
			var stamp := "Wing row %d, flight %.2f: " % [lane + 1, phase]
			battle.now = (8.0 + phase - lane * 0.21) * 1050.0
			game.art.update_views(0.0)
			var view: Dictionary = game.art.peeks[pilot.get_instance_id()]
			var figure: Sprite2D = view.sprite
			var shadow: Sprite2D = view.shadow
			var index: int = art.battle_beat(phase)
			var pose: Dictionary = art.beats()[index]
			var foot: Vector2 = view.node.position
			var at := figure.to_global(figure.get_rect().position + Vector2(pose.origin))
			var lift := foot.y - at.y
			var shadow_span := Vector2(88, 25) * lerpf(1.0, 0.66, clampf(lift / 110.0, 0.0, 1.0))
			_expect(figure.texture == pose.texture and pilot.bounds(battle.lawn) == physical, "wing beat atlas and hitbox unchanged")
			var size := figure.scale.y * float(pose.span)
			if normalized < 0.0: normalized = size
			_expect(absf(size - normalized) < 0.01, stamp + "painted size does not pulse with the wings")
			_expect(absf(at.x - foot.x) <= 0.3, stamp + "flight pivots around the same foot socket")
			_expect(lift >= (31.9 if lane == 0 else 59.9) and lift <= (37.1 if lane == 0 else 71.1),
				stamp + "clearly airborne on every beat, %.1f" % lift)
			var eyes := figure.to_global(figure.get_rect().position + AIR_EYES[index] - Vector2(pose.texture.region.position))
			_expect(eyes.y >= 82.0, stamp + "visible eyes clear the rack and boss clock, %.1f" % eyes.y)
			_expect(shadow.position.is_equal_approx(foot + Vector2(4, 2)) and
				shadow.scale.is_equal_approx(shadow_span / shadow.texture.get_size()), "flight shadow stays grounded, diffusing with height")
			print(stamp + "gap %.1f; upper eye %.1f; core %.1f px" % [lift, eyes.y, _body_bounds(view, "winged").size.y * scale_to_window])
		var blocker: MintPlant = battle.plants[Vector2i(5, lane)]
		pilot.attacking = true
		pilot.blocked = blocker
		pilot.last_bite = battle.now
		game.art.update_views(0.0)
		var melee: Dictionary = game.art.peeks[pilot.get_instance_id()]
		_expect(melee.sprite.texture == art.beats()[3].texture, "same forward reach when the flying boss bites")
		var porch = load("res://scripts/ui/breach_actor.gd").new()
		porch.intruder = pilot
		root.add_child(porch)
		_expect(is_equal_approx(porch.height, 206.0 * 1.12), "same 12% scale on the porch")
		for distance: float in [0.0, 34.0, 57.0, 79.0, 82.0]:
			porch.walk(distance)
			var approach: Dictionary = art.doorstep()[porch.pose_index - 3] if porch.pose_index >= 3 else art.beats()[porch.pose_index]
			var sole: Vector2 = porch.figure.get_rect().position + Vector2(approach.origin)
			var y: float = porch.figure.to_global(sole).y
			_expect(absf(y + 61.0 * (1.0 - smoothstep(50.0, 82.0, distance))) < 0.3, "porch glides down from a visible airborne height to the same step")
		for turn: float in [0.08, 0.29, 0.47, 0.68]:
			porch.enter(turn)
			var step: Dictionary = porch.entering_poses[porch.threshold_pose]
			var sole: Vector2 = porch.figure.get_rect().position + Vector2(step.origin)
			_expect(absf(porch.figure.to_global(sole).y) < 0.3, "porch threshold heel has the old anchor")
		porch.queue_free()
		var span: float = melee.visual_height
		var airborne: float = melee.wing_lift
		var last_pixel_y := -INF
		var shadow_alpha: float = melee.shadow.modulate.a
		pilot.life = 0.0
		battle._collect_deaths()
		game.art.update_views(0.0)
		var landed: float = melee.defeat_at
		_expect(absf(float(melee.shadow.modulate.a) - shadow_alpha) < 0.02, "no shadow flash at start of the fall")
		for age: float in [0.0, 35.0, 64.9, 65.1, 105.0, 215.0, 315.0]:
			battle.now = landed + age
			game.art.update_views(0.0)
			var pose: Dictionary = art.beats()[3] if age < 65.0 else (art.doorstep()[1] if age < 170.0 else art.grounded(age >= 287.0))
			var frame: Sprite2D = melee.sprite
			_expect(frame.texture == pose.texture and is_equal_approx(frame.scale.y, span / float(pose.span)),
				"higher flight keeps the original take-down and landed cels at one scale")
			var at := frame.to_global(frame.get_rect().position + Vector2(pose.origin))
			var local_heel: Vector2 = melee.node.to_local(at)
			var expected := -airborne * (1.0 - smoothstep(0.0, 175.0, age))
			_expect(absf(local_heel.y - expected) < 0.3, "defeat interpolates the same foot from sky to turf %.2f (got %.2f expected %.2f)" % [age, local_heel.y, expected])
			if age == 65.1:
				_expect(absf(local_heel.y - last_pixel_y) < 0.3, "no height pop at the handoff to the tucked wing cel")
			last_pixel_y = local_heel.y
	print("ACTION: 12 checked flight beats, original hitbox, same ground shadow, bite and continuous ground/porch landing")

func _body_bounds(track: Dictionary, id: String) -> Rect2:
	if track.rig != null and track.rig.street != null and track.rig.street.visible:
		return _street_ink(track.rig.street)
	if track.rig != null and track.rig.figure.visible: return _sprite_ink(track.rig.figure, id)
	return _sprite_ink(track.sprite, id)

func _street_ink(street: Node2D) -> Rect2:
	var rect := Rect2()
	for part: Sprite2D in street.pieces:
		if not part.is_visible_in_tree(): continue
		var painted := _sprite_ink(part, "")
		if painted.has_area(): rect = painted if not rect.has_area() else rect.merge(painted)
	if is_instance_valid(street.ordinary) and street.ordinary.upper.is_visible_in_tree():
		var upper: Sprite2D = street.ordinary.upper
		rect = rect.merge(_sprite_ink(upper, ""))
	return rect

func _mask_raw(sprite: Sprite2D) -> Dictionary:
	var tex := sprite.texture
	if tex == null: return {}
	var crop := Rect2i(Vector2i.ZERO, Vector2i(tex.get_size()))
	if tex is AtlasTexture:
		crop = Rect2i(tex.region)
		tex = tex.atlas
	if sprite.region_enabled: crop = Rect2i(sprite.region_rect)
	var path := tex.resource_path
	if path.is_empty(): return {}
	if not images.has(path):
		var bitmap := Image.new()
		if bitmap.load(ProjectSettings.globalize_path(path)) != OK: return {}
		bitmap.convert(Image.FORMAT_RGBA8)
		images[path] = {"data":bitmap.get_data(), "dims":bitmap.get_size()}
	return {"name": path, "rect": crop, "image": images[path]}

func _solid_crown(sprite: Sprite2D, max_y: float) -> float:
	var mask := _mask_raw(sprite)
	if mask.is_empty(): return INF
	var crop: Rect2i = mask.rect
	var pixels: PackedByteArray = mask.image.data
	var dims: Vector2i = mask.image.dims
	var desk := sprite.get_rect()
	var bounds := _sprite_ink(sprite, "")
	var inv := sprite.global_transform.affine_inverse()
	var consecutive := 0
	for y in range(floori(bounds.position.y), ceili(minf(bounds.end.y, max_y))):
		var band := 0
		var wide := false
		for x in range(floori(bounds.position.x), ceili(bounds.end.x)):
			var uv := (inv * Vector2(x + 0.5, y + 0.5) - desk.position) / desk.size
			if sprite.flip_h: uv.x = 1.0 - uv.x
			if sprite.flip_v: uv.y = 1.0 - uv.y
			if uv.x < 0.0 or uv.x >= 1.0 or uv.y < 0.0 or uv.y >= 1.0:
				band = 0
				continue
			var pos := crop.position + Vector2i(uv * Vector2(crop.size))
			band = band + 1 if pixels[(pos.y * dims.x + pos.x) * 4 + 3] >= 150 else 0
			if band >= 12:
				wide = true
				break
		consecutive = consecutive + 1 if wide else 0
		if consecutive >= 2: return float(y) - 0.5
	return INF

func _sprite_ink(sprite: Sprite2D, id: String) -> Rect2:
	var mask := _mask_raw(sprite)
	if mask.is_empty(): return Rect2()
	var crop: Rect2i = mask.rect
	var core := Vector2(0.0, 1.0)
	if id == "gargantuar": core = Vector2(0.43, 1.0)
	if id == "winged": core = Vector2(0.43, 0.57)
	var key := String(mask.name) + str(crop) + str(core)
	if not ink_edges.has(key): ink_edges[key] = _scan(mask.image, crop, core)
	var edges: PackedVector2Array = ink_edges[key]
	var plane := sprite.get_rect()
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	var frame := sprite.global_transform
	for raw: Vector2 in edges:
		var p := raw
		if sprite.flip_h: p.x = plane.size.x - p.x
		if sprite.flip_v: p.y = plane.size.y - p.y
		p = frame * (plane.position + p)
		lo = lo.min(p)
		hi = hi.max(p)
	return Rect2(lo, hi - lo) if lo.is_finite() and hi.is_finite() else Rect2()

func _scan(src: Dictionary, crop: Rect2i, core: Vector2) -> PackedVector2Array:
	var shape := PackedVector2Array()
	var sheet: Vector2i = src.dims
	var bytes: PackedByteArray = src.data
	var left := clampi(crop.position.x + floori(crop.size.x * core.x), 0, sheet.x)
	var right := clampi(crop.position.x + ceili(crop.size.x * core.y), 0, sheet.x)
	for y in range(maxi(crop.position.y, 0), mini(crop.end.y, sheet.y)):
		var offset := (y * sheet.x) * 4 + 3
		for x in range(left, right):
			if bytes[offset + x * 4] < 150: continue
			shape.append(Vector2(x + 0.5 - crop.position.x, y + 0.5 - crop.position.y))
			break
		for x in range(right - 1, left - 1, -1):
			if bytes[offset + x * 4] < 150: continue
			shape.append(Vector2(x + 0.5 - crop.position.x, y + 0.5 - crop.position.y))
			break
	return shape
