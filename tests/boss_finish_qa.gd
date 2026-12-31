extends "res://tests/scroll_trim_qa.gd"
## Run with a disposable APPDATA and --headless. Optional "pixels" emits a CPU
## approximation of shader sampling; it is not an on-screen renderer capture.
const Finish := preload("res://scripts/ui/boss_finish.gd")
const LIME := Color("#557744")
const BOSS_SCREEN_HEIGHT := [122.0, 114.0, 106.0, 76.0, 157.0]

func _settle() -> void:
	await _frames(12)

func _bound(canvas: CanvasItem) -> bool:
	if canvas.material is ShaderMaterial and canvas.material.shader == Finish.CEL:
		var style := Finish.style_for(canvas.get("texture"))
		return style in [Finish.PAINT, Finish.SMALL] and (canvas.material.get_shader_parameter("small_cel") == true) == (style == Finish.SMALL)
	return canvas.material is ShaderMaterial and canvas.material.shader == Finish.FINISH and canvas.texture_filter == Finish.FILTER

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty(): quit(2); return
	folder = args[0].replace("\\", "/").simplify_path()
	if not OS.get_user_data_dir().replace("\\", "/").simplify_path().begins_with(folder + "/"):
		printerr("Refusing a non-isolated save profile")
		quit(2)
		return
	# Boss atlas crops and the two-tap filter depend on native dimensions and mipmaps.
	for sheet: String in Finish.SOURCE_STYLE:
		var cfg := ConfigFile.new()
		_expect(cfg.load("res://assets/combat/" + sheet + ".import") == OK and bool(cfg.get_value("params", "mipmaps/generate", false)), "mipmaps on " + sheet)
		_expect(int(cfg.get_value("params", "process/size_limit", -1)) == 0, "original atlas dimensions " + sheet)
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800, 480) if args.has("small") else Vector2i(1200, 720)
	if change_scene_to_file("res://scenes/title.tscn") != OK: quit(2); return
	await _settle()
	var campaign = current_scene
	_click(_find("Yard1"))
	await _settle()
	_click(_find("NewCampaign"))
	await _settle()
	_click(_find("Fill"))
	await _frames()
	_click(_find("Start"))
	await _settle()
	_expect(campaign.mode == "game", "real title/save/lineup reaches lawn")
	var game = campaign.battle_view
	var battle: MintBattle = campaign.battle
	battle.next_sky = 45000.0
	battle.waves.next_regular_ms = 45000.0
	var sample: Array[Texture2D] = []
	for id: String in Finish.BOSSES:
		campaign._developer_zombies()
		await _frames()
		var book = _find("DeveloperBrowser")
		var tile
		var ordinary
		for entry in book.tiles:
			if entry.entry.id == id: tile = entry
			if entry.entry.id == "normal": ordinary = entry
		_expect(tile != null, id + " appears in active developer bestiary")
		if tile == null: quit(2); return
		var folio_only := id in ["dancer", "winged"]
		_expect(_bound(tile.art) != folio_only and tile.art.texture == tile.entry.get("thumbnail", tile.entry.art), id + " uses the reviewed list texture and matching sampling")
		book._pick(tile)
		_expect(_bound(book.art) != folio_only and book.art.texture == tile.entry.art, id + " shows the reviewed folio texture and matching sampling")
		if folio_only:
			_expect(book.art.texture.resource_path.ends_with("_dossier.png"), id + " portrait is independent of the battle atlas")
		if id == "winged":
			_expect(tile.art.texture.resource_path.ends_with("_dossier_folded.png"), "winged list shows the folded portrait")
			_expect(book.boss_inset.texture == tile.entry.backdrop, "winged only uses its painted inset")
			if not DisplayServer.get_name() == "headless": await _shot("winged-folio")
		var surface: Material = book.art.material
		book._pick(ordinary)
		_expect(book.boss_inset.texture == book.default_boss_inset and not book.boss_inset.visible, "switching to normal clears custom boss inset")
		_expect(not _bound(book.art) and not _bound(ordinary.art), "switching to normal does not inherit the Boss finish")
		book._pick(tile)
		_expect(book.art.material == surface, id + " reuses its cached material")
		sample.append(book.art.texture)
		_click(book.action)
		await _frames()
		_expect(game.developer_spawn == id, "live placement tool for " + id)
		var land := Vector2(740, 292)
		game._held_preview(land, Rect2(0, 92, 1000, 495))
		_expect(_bound(game.hud.held), "cursor shows matching finish for " + id)
		_button(land, true)
		_button(land, false)
		# Find the actual actor spawned by the cursor (dancers add others).
		var boss: MintZombie
		for enemy: MintZombie in battle.zombies:
			if enemy.id == id: boss = enemy; break
		_expect(boss != null, id + " placed by real battle input")
		if boss == null: quit(2); return
		if id == "miner":
			# Sand ridges are gameplay VFX, deliberately not retouched.
			boss.mining = "burrowing"
			game.art.update_views(0.0)
			var ridge: Sprite2D = game.art.peeks[boss.get_instance_id()].sprite
			_expect(not _bound(ridge), "burrow soil remains intact")
			boss.mining = "surface"
		game.art.update_views(0.0)
		var body: Sprite2D = game.art.peeks[boss.get_instance_id()].sprite
		_expect(_bound(body) and body.texture is AtlasTexture and Finish.style_for(body.texture) != 0,
			id + " walking/flying body uses authored crop + finish")
		var pose := body.texture
		var geometry := body.transform
		var bound: Material = body.material
		game.art._finish_figure(body, 0.30)
		_expect(body.texture == pose and body.transform == geometry and _bound(body) and body.material != bound, id + " hit flash changes only material")
		_expect(is_equal_approx(float((body.material as ShaderMaterial).get_shader_parameter("flash")), 0.30), "same flash strength for " + id)
		game.art._finish_figure(body, 0.0)
		_expect(body.material == bound, id + " idle finish reuses material")
		var door = load("res://scripts/ui/breach_actor.gd").new()
		door.intruder = boss
		root.add_child(door)
		for start: float in [0.0, 12.0, 24.0]:
			door.walk(start)
			_expect(_bound(door.figure), id + " porch approach")
		for progress: float in [0.12, 0.32, 0.62, 0.78]:
			door.enter(progress)
			_expect(_bound(door.figure), id + " door transfer")
		door.queue_free()
		game._cancel()
		# Run the existing defeat signal and render the authored ground-contact frame.
		boss.life = 0.0
		battle._collect_deaths()
		game.art.update_views(0.0)
		battle.now += 310.0
		game.art.update_views(0.0)
		_expect(_bound(body) and body.texture != pose and Finish.style_for(body.texture) != 0,
			id + " keeps the finish and its original ground-contact cel")
	await _support_routes(campaign)
	if args.has("pixels"): _plate(sample, 1.0 if args.has("small") else 1.5)
	await preload("res://tests/scene_cleanup.gd").finish(self, campaign)
	if not errors: print("PASS: original atlas imports and 5 bosses through title/bestiary, cursor, lawn, shared material, hit flash, doorstep and defeat")
	quit(int(errors > 0))

func _support_routes(campaign: Control) -> void:
	var prior_errors := errors
	var small := Sprite2D.new()
	for sheet in Finish.SMALL_SOURCES:
		small.texture = load("res://assets/combat/" + sheet)
		_expect(Finish.style_for(small.texture) == Finish.SMALL, "small cel " + sheet)
		Finish.ink(small, small.texture, 0.30)
		_expect(_bound(small) and small.material == Finish.cel(0.30, Finish.SMALL), "small cel honors hit strength " + sheet)
		_expect(Finish.cel(0.30) != small.material, "other figures never share small-cel sharpening")
	Finish.clear(small)
	_expect(small.material == null, "palette released with the cursor")
	small.free()
	for sheet: String in Finish.SUPPORT_SOURCES:
		var asset := load("res://assets/combat/" + sheet) as Texture2D
		var redrawn := sheet in Finish.REDRAWN_SUPPORT
		_expect(asset != null and Finish.style_for(asset) == (Finish.PAINT if redrawn else Finish.SUPPORT_INK), "explicit costume route for " + sheet)
		if not redrawn:
			var cfg := ConfigFile.new()
			_expect(cfg.load("res://assets/combat/" + sheet + ".import") == OK and bool(cfg.get_value("params", "mipmaps/generate", false)),
				"older, sampled full-body costume has mipmaps " + sheet)
	campaign._developer_zombies()
	await _frames()
	var book = _find("DeveloperBrowser")
	for tile in book.tiles:
		var id: String = tile.entry.id
		if id not in Finish.SUPPORT_UNITS and not id.begins_with("worker_"): continue
		book._pick(tile)
		var preview := (Finish.style_for(book.art.texture) != 0)
		var tiny := (Finish.style_for(tile.art.texture) != 0)
		_expect(_bound(book.art) == preview and _bound(tile.art) == tiny, id + " exactly follows reviewed preview textures")
	campaign._close_overlay()
	var game = campaign.battle_view
	var model: MintBattle = campaign.battle
	var cases := ["newspaper", "football", "imp", "exploder", "pole_vault", "backup_dancer", "worker_normal", "worker_buckethead", "worker_conehead"]
	for id: String in cases:
		game.developer_spawn = id
		game._place_developer_group(745.0, 3)
		var unit: MintZombie = model.zombies[-1]
		if unit.worker: unit.mining = "surface"
		game.art.update_views(0.0)
		var track: Dictionary = game.art.peeks[unit.get_instance_id()]
		var figure: Sprite2D = track.rig.figure if track.rig != null else track.sprite
		_expect(_bound(figure) == (Finish.style_for(figure.texture) != 0), id + " costume render uses exact reviewed source, not actor blanket")
		var door = load("res://scripts/ui/breach_actor.gd").new()
		door.intruder = unit
		root.add_child(door)
		door.walk(0.0)
		_expect(_bound(door.figure) == (Finish.style_for(door.figure.texture) != 0), id + " porch matches its source")
		door.enter(0.45)
		_expect(_bound(door.figure) == (Finish.style_for(door.figure.texture) != 0), id + " door transfer follows exact reviewed source")
		door.queue_free()
	game._cancel()
	if errors == prior_errors: print("PASS: older vs redrawn full-body costume source gates, previews, nine placement roles and doorstep")

func _sample(image: Image, uv: Vector2) -> Color:
	var p := uv * Vector2(image.get_size()) - Vector2.ONE * 0.5
	var a := Vector2i(p.floor())
	var b := a + Vector2i.ONE
	var frac := p - p.floor()
	var limits := image.get_size() - Vector2i.ONE
	a = a.clamp(Vector2i.ZERO, limits)
	b = b.clamp(Vector2i.ZERO, limits)
	return image.get_pixel(a.x, a.y).lerp(image.get_pixel(b.x, a.y), frac.x).lerp(
		image.get_pixel(a.x, b.y).lerp(image.get_pixel(b.x, b.y), frac.x), frac.y)

func _levels(raw: Image, lod: float) -> Array:
	var low := clampi(floori(lod), 0, raw.get_mipmap_count())
	var high := mini(raw.get_mipmap_count(), low + 1)
	return [_level(raw, low), _level(raw, high), clampf(lod - low, 0.0, 1.0)]

func _level(raw: Image, lod: int) -> Image:
	var dims := Vector2i(maxi(1, raw.get_width() >> lod), maxi(1, raw.get_height() >> lod))
	var offset := raw.get_mipmap_offset(lod)
	return Image.create_from_data(dims.x, dims.y, false, Image.FORMAT_RGBA8, raw.get_data().slice(offset, offset + dims.x * dims.y * 4))

func _sample_mip(levels: Array, uv: Vector2) -> Color:
	return _sample(levels[0], uv).lerp(_sample(levels[1], uv), levels[2])

func _roughness(old: Color, new: Color, coarse: Color, measure: Array) -> void:
	if new.a < 0.99 or old.a < 0.99 or coarse.a < 0.99: return
	var base_delta := absf(old.r - coarse.r) + absf(old.g - coarse.g) + absf(old.b - coarse.b)
	if base_delta > 0.19: return  # distinct folds and outline excluded from the texture metric
	measure[0] += base_delta
	measure[1] += absf(new.r - coarse.r) + absf(new.g - coarse.g) + absf(new.b - coarse.b)

func _place(dst: Image, center: Vector2i, region: Rect2, art: Image, zoom: float, profile: int, proof: bool) -> void:
	var dims := Vector2i((region.size * zoom).round())
	var origin := center - Vector2i(dims.x / 2, dims.y)
	var lod := maxf(0.0, -log(zoom) / log(2.0))
	var neutral := _levels(art, lod - 0.70)
	var one_octave := _levels(art, lod + 0.44)
	var cutoff := 0.19 if profile == Finish.WASH else 0.11
	var surface_delta := [0.0, 0.0]
	var bounds_coincide := 0
	var bounds_union := 0
	for y in dims.y:
		for x in dims.x:
			var p := origin + Vector2i(x, y)
			if not Rect2i(Vector2i.ZERO, dst.get_size()).has_point(p): continue
			var uv := (region.position + (Vector2(x, y) + Vector2.ONE * 0.5) / zoom) / Vector2(art.get_size())
			var raw := _sample(art, uv)
			var ink := _sample_mip(neutral, uv)
			var tone := _sample_mip(one_octave, uv)
			var delta := maxf(absf(ink.r - tone.r), maxf(absf(ink.g - tone.g), absf(ink.b - tone.b)))
			var inside := smoothstep(0.73, 0.98, ink.a) * smoothstep(0.70, 0.96, tone.a)
			var color := ink.lerp(tone, (1.0 - smoothstep(0.038, 0.150, delta)) * inside * 0.72)
			var chroma := maxf(color.r, maxf(color.g, color.b)) - minf(color.r, minf(color.g, color.b))
			var fringe := smoothstep(0.30, 0.62, chroma) * (1.0 - smoothstep(0.34, 0.87, ink.a))
			var lum := color.r * 0.299 + color.g * 0.587 + color.b * 0.114
			color = color.lerp(Color(lum * 0.85, lum * 0.81, lum * 0.80), 0.77 * fringe)
			color.a = smoothstep(cutoff, 1.0 - cutoff, ink.a)
			_roughness(raw, color, tone, surface_delta)
			if raw.a >= .5 or color.a >= .5: bounds_union += 1
			if raw.a >= .5 and color.a >= .5: bounds_coincide += 1
			dst.set_pixelv(p, dst.get_pixelv(p).blend(color if proof else raw))
	if proof:
		print("CPU pixel comparison: character coverage IoU %0.3f, mild surface delta %0.2f%% of old" % [
			float(bounds_coincide) / maxi(1, bounds_union), 100.0 * surface_delta[1] / maxf(0.0001, surface_delta[0])])
		_expect(float(bounds_coincide) / maxi(1, bounds_union) >= 0.965, "source and new sampled contour agree")

func _plate(samples: Array[Texture2D], scale_to: float) -> void:
	var w := roundi(220 * scale_to)
	var h := roundi(204 * scale_to)
	var plate := Image.create(w * 5, h * 2, false, Image.FORMAT_RGBA8)
	plate.fill(Color("#293332"))
	for k in samples.size():
		var tex := samples[k] as AtlasTexture
		var art := Image.new()
		var path := ProjectSettings.globalize_path(tex.atlas.resource_path)
		if art.load(path) != OK: _expect(false, "preview source " + path); continue
		art.convert(Image.FORMAT_RGBA8)
		art.fix_alpha_edges()
		art.generate_mipmaps()
		var zoom: float = BOSS_SCREEN_HEIGHT[k] * scale_to / tex.region.size.y
		for row: int in [0, 1]:
			plate.fill_rect(Rect2i(k * w + 2, row * h + 2, w - 4, h - 4), LIME)
			_place(plate, Vector2i(k * w + w / 2, row * h + h - roundi(21 * scale_to)), tex.region, art, zoom, Finish.style_for(tex), row == 1)
	_expect(plate.save_png(folder.path_join("boss-fringe-battle-ab.png")) == OK, "saved the CPU sampling plate")
