extends SceneTree

const FX := preload("res://scripts/ui/lane_payloads.gd")
const LAWN := preload("res://assets/combat/lawn_close_view.tres")
const MOWN := preload("res://assets/combat/mown_lawn_surface.png")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", detail)

func _run() -> void:
	var profile := OS.get_environment("APPDATA").replace("\\", "/").simplify_path()
	var temp := OS.get_environment("TEMP").replace("\\", "/").simplify_path()
	if DisplayServer.get_name() != "headless" or profile.get_base_dir() != temp or not profile.get_file().begins_with("Mint-Afterheat-"):
		printerr("Run with --headless and a fresh Mint-Afterheat- APPDATA under TEMP.")
		quit(1)
		return
	change_scene_to_file("res://scenes/title.tscn")
	await process_frame
	await process_frame
	current_scene.get_node("Stack/Play").pressed.emit()
	var game = current_scene
	game.get_node("Stage").get_child(0).get_node("Yard2").pressed.emit()
	game.get_node("Stage").get_child(0).get_node("NewCampaign").pressed.emit()
	game.get_node("Stage").get_child(0).get_node("Bottom/Fill").pressed.emit()
	game.get_node("Stage").get_child(0).get_node("Bottom/Start").pressed.emit()
	check(game.mode == "game", "title to backyard, seed bench, and real battle")
	var w: MintBattle = game.battle
	var view = game.battle_view
	view.suspended = true
	var layer: MintLanePayloads = view.art.lane_payloads
	w.run.passives["pepper_afterheat"] = "white"
	check(w.run.has_passive("pepper_afterheat"), "existing afterheat passive")
	var at := Vector2i(3, 2)
	w.now = 2400.0
	var pepper := w.add_plant("jalapeno", at)
	MintPlantActions._jalapeno(pepper, w)
	var duration := float(w.run.passive_value("pepper_afterheat")) * 1000.0
	var deadline: float = w.fire_lanes.get(at.y, -1.0)
	check(deadline == w.now + duration and w.fire_lanes.size() == 1, "legal pepper still burns only the original row for the original duration")
	w.now += 1000.0
	view.art.update_views(0.0)
	check(layer.clock == w.now and layer.sweeps.is_empty() and layer.fire_rows.has(at.y), "continuous strip persists after initial sweep ends")
	var full := layer.afterheat_ribbon(at.y, deadline - w.now)
	var area: Rect2 = full.area
	var lawn: Rect2 = MintLawnProjection.SCREEN_RECT
	var row_rect: Rect2 = view.projection.area(w.lawn.cell_rect(Vector2i(0, at.y)))
	check(is_equal_approx(area.position.x, lawn.position.x + 1.0) and is_equal_approx(area.end.x, lawn.end.x - 1.0),
		"one ribbon spans the entire playable width")
	check(area.position.y > row_rect.position.y and area.end.y < row_rect.end.y, "ribbon stays in the selected row")
	var tail := layer.afterheat_ribbon(at.y, 120.0)
	var tail_area: Rect2 = tail.area
	check(tail.alpha < 0.15 and is_equal_approx(tail_area.end.y, area.end.y) and tail_area.size.y < area.size.y,
		"ribbon fades down while staying grounded")
	check(layer.afterheat_ribbon(at.y, 0.0).is_empty(), "visual clears at expiration")

	var sheet := FX.AFTERHEAT_SHEET.get_image()
	sheet.convert(Image.FORMAT_RGBA8)
	check(FX.AFTERHEAT_SHEET.resource_path == "res://assets/combat/pepper_afterheat_loop.png" and sheet.get_size() == Vector2i(2560, 312),
		"approved RGBA flipbook, 8 by 3 frames")
	var frame: AtlasTexture = layer.afterheat_frames[full.frame]
	var flame := sheet.get_region(Rect2i(frame.region))
	var final_frame: AtlasTexture = layer.afterheat_frames.back()
	check(layer.afterheat_frames.size() == 24 and frame.filter_clip and final_frame.filter_clip
		and final_frame.region == Rect2(2240, 208, 320, 104),
		"all 24 frames are isolated from neighboring atlas regions")
	var start_clock := w.now
	await process_frame
	await process_frame
	check(w.now == start_clock and layer.afterheat_ribbon(at.y, deadline - w.now).frame == full.frame,
		"paused battle holds the animation frame")
	layer.sync(start_clock + 60.0)
	var next: Dictionary = layer.afterheat_ribbon(at.y, deadline - start_clock - 60.0)
	var next_frame := layer.afterheat_frames[next.frame]
	var later_flame := sheet.get_region(Rect2i(next_frame.region))
	check(int(next.frame) == (int(full.frame) + 1) % 24 and flame.get_data() != later_flame.get_data(),
		"a 60 ms step advances to a visibly distinct frame")
	layer.sync(start_clock + 1440.0)
	check(layer.afterheat_ribbon(at.y, deadline - start_clock - 1440.0).frame == full.frame,
		"1.44-second loop")
	layer.sync(start_clock)
	var sections := layer.afterheat_sections(area)
	check(sections.size() == 3 and sections[0].position == area.position and sections.back().end == area.end
		and sections[0].end.x == sections[1].position.x and sections[1].end.x == sections[2].position.x,
		"exact adjacent crops, matching both edges of the lane")
	var hot_coverage := 0
	for size: Vector2 in [Vector2(800,480),Vector2(1280,720)]:
		for row in w.lawn.shape.y:
			var tile: Rect2 = view.projection.area(w.lawn.cell_rect(Vector2i(0, row)))
			var row_art: Rect2 = layer.afterheat_ribbon(row, 1000.0).area
			var stretch := size / Vector2(1000,600)
			check(row_art.position.y * stretch.y > tile.position.y * stretch.y and row_art.end.y * stretch.y < tile.end.y * stretch.y,
				"rescaled art stays within its own lane")
		var first: Rect2 = sections.front()
		var sample := flame.duplicate() as Image
		sample.resize(roundi(first.size.x * size.x / 1000.0), roundi(first.size.y * size.y / 600.0), Image.INTERPOLATE_LANCZOS)
		hot_coverage = count_hot_columns(sample)
		check(hot_coverage == sample.get_width(), "the joined tiles cover the full row after scaling")

	var kept := w.add_zombie(at.y, "normal", false)
	var other := w.add_zombie(at.y + 1, "normal", false)
	var flyer := w.add_zombie(at.y, "winged", false)
	var before := kept.life
	w._statuses()
	w.now += 500.0
	w._statuses()
	check(is_equal_approx(kept.life, before - kept.max_life * 0.05) and other.burn_until == 0.0 and flyer.burn_until == 0.0,
		"same normal damage cadence; neighboring row and air remain excluded")
	var saved := MintCheckpoint.pack(w)
	var copy: MintBattle = MintCheckpoint.restore(w.run.catalog, saved).battle
	check(copy.fire_lanes.get(at.y, -1.0) == deadline and copy.now == w.now,
		"checkpoint preserves the same expiry and exact animation clock")
	layer.sync(w.now)
	var resumed := layer.afterheat_ribbon(at.y, deadline - w.now)
	layer.sync(copy.now)
	check(layer.afterheat_ribbon(at.y, deadline - copy.now).frame == resumed.frame,
		"restored world resumes the same animation phase")
	copy.now = deadline
	copy._statuses()
	check(copy.fire_lanes.is_empty(), "restored fire expires at the original deadline")

	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		write_proof(flame, full, sections, args[0].path_join("approved-chili-afterheat.png"))
	if failures == 0: print("PASS: title, approved flipbook, UV-safe bounded tiles, logical pause/loop/resume, damage and expiry")
	quit(failures)

func count_hot_columns(im: Image) -> int:
	var count := 0
	for x in im.get_width():
		for y in range(im.get_height()):
			var ink := im.get_pixel(x, y)
			if ink.a > 0.63 and ink.r > 0.65 and ink.r > ink.b + 0.2:
				count += 1
				break
	return count

func write_proof(source: Image, spec: Dictionary, sections: Array[Rect2], output: String) -> void:
	# Exact ribbon art and layout composited on the source lawn without starting a graphics window.
	var lawn_art := LAWN.atlas.get_image().get_region(Rect2i(LAWN.region))
	lawn_art.convert(Image.FORMAT_RGBA8)
	lawn_art.resize(1000, 600, Image.INTERPOLATE_LANCZOS)
	var turf := MOWN.get_image()
	turf.convert(Image.FORMAT_RGBA8)
	turf.resize(900, 600, Image.INTERPOLATE_LANCZOS)
	lawn_art.blend_rect(turf, Rect2i(54, 90, 820, 475), Vector2i(39, 90))
	var strip := source.duplicate() as Image
	strip.resize(roundi(sections[0].size.x), roundi(sections[0].size.y), Image.INTERPOLATE_LANCZOS)
	for y in strip.get_height():
		for x in strip.get_width():
			var ink := strip.get_pixel(x, y)
			ink.a *= float(spec.alpha)
			strip.set_pixel(x, y, ink)
	for section in sections:
		lawn_art.blend_rect(strip, Rect2i(Vector2i.ZERO, strip.get_size()), Vector2i(section.position.round()))
	lawn_art.get_region(Rect2i(20, 208, 860, 186)).save_png(output)

