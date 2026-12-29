extends SceneTree
## Render each active item and each source portrait on a neutral Godot canvas.

const COLS := 6
const ROWS := 4
const PAGE := COLS * ROWS
const THEME := preload("res://ui/garden_theme.tres")

var folder: String
var stage: Control
var manifest: Dictionary = {}
var card_script: GDScript

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("Expected an output directory")
		quit(2)
		return
	folder = args[0]
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1200, 720)
	if args.has("source-pairs"):
		await _source_pairs()
		return
	var library := root.get_node("Library")
	var materials := load("res://scripts/ui/materials.gd") as GDScript
	var developer_entries := load("res://scripts/ui/developer_entries.gd") as GDScript
	card_script = load("res://scripts/ui/garden_card.gd")
	var catalog: MintCatalog = library.catalog
	var run := MintRun.new(catalog, 38)
	var plates: Array[Dictionary] = []
	var editions: Array[Dictionary] = []
	for kind in ["passive", "item"]:
		for id: String in catalog.get("passives" if kind == "passive" else "items"):
			var entry: Dictionary = catalog.get("passives" if kind == "passive" else "items")[id]
			var icon: Texture2D = materials.emblem(kind, id)
			plates.append({"key": "%s:%s" % [kind, id], "name": entry.name, "art": icon})
			for grade: String in entry.rarities:
				editions.append({"key": "card:%s:%s:%s" % [kind, id, grade], "name": entry.name, "art": icon, "grade": grade})
	await _series("emblems", "被动徽章 · 主动道具", plates)
	await _series("cards", "稀有度卡面", editions)
	var plants := _texture_folder("res://assets/portraits_v2/plants", "plant-src")
	await _series("plants", "植物原画 · 基础与形态", plants)
	var zombies: Array[Dictionary] = []
	for row in developer_entries.zombies(run):
		zombies.append({"key": "zombie:%s" % row.id, "name": row.name, "art": row.art})
	var suits := ["conehead_damaged", "buckethead_damaged", "newspaper_angry", "newspaper_surprised", "pole_vault_no_pole", "football_damaged", "writer_writing"]
	for id in suits:
		var art: Texture2D
		if id.get_slice("_", 0) in ["conehead", "buckethead", "newspaper"]:
			var enemy := MintZombie.new(id.get_slice("_", 0), 2, run)
			enemy.life *= 0.42 if id.begins_with("buckethead") else 0.55
			enemy.upgraded = id == "newspaper_angry"
			if id == "newspaper_surprised": enemy.action_at = 0.0
			var panel := SubViewport.new()
			panel.size = Vector2i(160, 140)
			panel.transparent_bg = true
			panel.render_target_update_mode = SubViewport.UPDATE_ONCE
			root.add_child(panel)
			var walker := MintWalkerVisual.new()
			panel.add_child(walker)
			walker.position = Vector2(83, 132)
			walker.set_outfit(enemy)
			var asset_key := MintWalkerVisual.fitted_key(enemy)
			walker.animate(enemy, 10, minf(106.0, 127.0 / MintFittedWalkerArt.headroom(asset_key)), false, null)
			await RenderingServer.frame_post_draw
			art = ImageTexture.create_from_image(panel.get_texture().get_image())
			panel.queue_free()
		else:
			var steps := MintZombieVisuals.frames(id)
			art = steps[0] if not steps.is_empty() else library.zombie_art(id)
		zombies.append({"key": "zombie-state:%s" % id, "name": id, "art": art})
	await _series("zombies", "僵尸与 Boss · 实际预览与伤态", zombies)
	await _series("zombie-sources", "僵尸原画 · 来源图", _texture_folder("res://assets/portraits_v2/zombies", "zombie-src"))
	await _series("effects", "战斗特效与道具 · 纹理", _texture_folder("res://assets/effects", "effect-src"))
	var source := FileAccess.open(folder.path_join("index.json"), FileAccess.WRITE)
	source.store_string(JSON.stringify(manifest, "	"))
	print("ART GALLERY: %d entries" % manifest.size())
	quit()

func _source_pairs() -> void:
	var actors := {}
	for id in ["winged", "exploder", "imp", "gargantuar", "writer_writing", "pole_vault_no_pole"]:
		actors[id] = MintZombieVisuals.preview(id, id)
	var battle = load("res://scripts/ui/battle_art.gd")
	var strikes = load("res://scripts/ui/plant_strikes.gd")
	var materials = load("res://scripts/ui/materials.gd")
	var effects := {
		"lawn_mower": [battle.MOWER_ATLAS, battle.MOWER_REGION],
		"jalapeno_fire": [MintLanePayloads.ATLAS, MintLanePayloads.REGIONS[0]],
		"jalapeno_ice": [MintLanePayloads.ATLAS, MintLanePayloads.REGIONS[1]],
		"newspaper_shard": [MintNewspaperDebris.STOCK, MintNewspaperDebris.FRAMES[0]],
		"squash_impact": [strikes.SQUASH_TURF, strikes.SQUASH_TURF_CROP],
	}
	for id: String in effects:
		var crop := AtlasTexture.new()
		crop.atlas = effects[id][0]
		crop.region = effects[id][1]
		effects[id] = crop
	var tools := {}
	for id in ["coin_magnet", "copy_glove", "garlic", "ice_shroom", "lucky_coin", "shopping_catalog", "spikeweed", "sun_battery", "time_hourglass", "wrench"]:
		tools["item_" + id] = materials.emblem("item", id)
	for group in [actors, effects, tools]:
		var path := "res://assets/portraits_v2/zombies/" if group == actors else "res://assets/effects/"
		var pairs: Array[Dictionary] = []
		for id: String in group:
			var original: Texture2D = load(path + id + ".png")
			pairs.append({"key": id, "name": id, "art": original})
			pairs.append({"key": "now:" + id, "name": "现用", "art": group[id]})
		await _series(pairs[0].key, "同幅对照   ·   左为旧图，右为现用原画", pairs)
	# The legacy wordmark was composed for a wide banner, not a square icon.
	for child in stage.get_children(): child.queue_free()
	await process_frame
	var panel := ColorRect.new()
	panel.color = Color("#252922")
	stage.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for width in [740, 420, 107]:
		var sign := TextureRect.new()
		sign.texture = load("res://assets/effects/failure_brains.png")
		sign.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sign.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		sign.size = Vector2(width, width / 3.0)
		sign.position = Vector2(500 - width * 0.5, {740: 24, 420: 300, 107: 510}[width])
		stage.add_child(sign)
	await RenderingServer.frame_post_draw
	quit(root.get_texture().get_image().save_png(folder.path_join("wordmark.png")))

func _texture_folder(source: String, group: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var files := DirAccess.get_files_at(source)
	for filename in files:
		if not filename.ends_with(".png"): continue
		var id := filename.get_basename()
		var image = root.get_node("Library").plant_art(id) if group == "plant-src" else load(source.path_join(filename))
		result.append({"key": "%s:%s" % [group, id], "name": id, "art": image})
	return result

func _series(prefix: String, heading: String, entries: Array[Dictionary]) -> void:
	for begin in range(0, entries.size(), PAGE):
		if stage != null:
			root.remove_child(stage)
			stage.queue_free()
		stage = Control.new()
		stage.theme = THEME
		root.add_child(stage)
		stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var paper := ColorRect.new()
		paper.color = Color("#252922")
		stage.add_child(paper)
		paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_label(stage, "%s  ·  %02d / %02d" % [heading, begin / float(PAGE) + 1, ceilf(entries.size() / float(PAGE))], Rect2(23, 11, 950, 31), 21, HORIZONTAL_ALIGNMENT_LEFT)
		var filename := "%s-%02d.png" % [prefix, begin / float(PAGE) + 1]
		for index in range(begin, mini(begin + PAGE, entries.size())):
			var slot := index - begin
			var bounds := Rect2(20 + (slot % COLS) * 162, 50 + floori(slot / float(COLS)) * 135, 143, 125)
			_tile(entries[index], bounds)
			manifest[entries[index].key] = {"png": filename, "slot": slot + 1}
		await process_frame
		await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png(folder.path_join(filename)) != OK:
			printerr("Unable to save " + filename)
			quit(1)
			return

func _tile(entry: Dictionary, box: Rect2) -> void:
	if entry.has("grade"):
		var card = card_script.new()
		card.position = box.position + Vector2(19, 0)
		card.size = Vector2(105, 111)
		stage.add_child(card)
		card.configure(entry.key, entry.grade, entry.art, entry.name)
	else:
		var portrait := TextureRect.new()
		portrait.position = box.position + Vector2(18, 1)
		portrait.size = Vector2(107, 100)
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.texture = entry.art
		stage.add_child(portrait)
		_label(stage, entry.name, Rect2(box.position + Vector2(0, 100), Vector2(143, 23)), 13, HORIZONTAL_ALIGNMENT_CENTER)

func _label(parent: Control, value: String, bounds: Rect2, pixels: int, align: HorizontalAlignment) -> void:
	var label := Label.new()
	label.text = value
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.position = bounds.position
	label.size = bounds.size
	label.horizontal_alignment = align
	label.add_theme_font_size_override("font_size", pixels)
	label.add_theme_color_override("font_color", Color("#f3e8c4"))
	parent.add_child(label)
