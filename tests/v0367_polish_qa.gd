extends SceneTree
## Targeted regression suite for v0.3.67 fixes (P0-1, P0-2, P1-1..P1-7, P2-1..P2-3).

var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _ok(cond: bool, label: String) -> void:
	if cond: return
	failures += 1
	printerr("FAIL: ", label)

func _run() -> void:
	var c := MintCatalog.from_baseline()
	_test_p0_1_no_swap_and_initial_loadout_guard(c)
	_test_p0_2_endless_writer_local_lock_and_cap(c)
	_test_p1_1_winged_flawless_airdrop_and_checkpoint(c)
	_test_p1_2_developer_mode_blocks_achievements(c)
	await _test_p1_3_and_p1_7_pause_page(c)
	await _test_p1_4_battle_report_layout(c)
	await _test_p1_5_title_volume_modal()
	_test_p1_6_achievement_badges_geometry()
	await _test_p2_1_almanac_portraits_and_backyard_mode(c)
	_test_p2_3_pea_speed_5x(c)
	await process_frame
	if failures == 0:
		print("PASS v0367_polish_qa: all P0/P1/P2 refinements verified")
	quit(1 if failures else 0)

func _test_p0_1_no_swap_and_initial_loadout_guard(c: MintCatalog) -> void:
	var r := MintRun.new(c, 201)
	r.level = 30
	r.initial_loadout = c.tuning.DEFAULT_PLANT_LOADOUT.duplicate()
	r.plant_loadout = c.tuning.DEFAULT_PLANT_LOADOUT.duplicate()
	r.plant_loadout[9] = "watermelon"
	var b := MintBattle.new(r)
	var earned := MintAchievements.evaluate(r, b, true, {})
	_ok("unused_watermelon" not in earned, "P0-1 initial_loadout blocks late-swapped unused plant achievement")
	_ok("unused_peashooter" in earned, "P0-1 genuine start-to-finish unused plant still unlocks")

func _test_p0_2_endless_writer_local_lock_and_cap(c: MintCatalog) -> void:
	# Campaign writer still locks whole lawn
	var rc := MintRun.new(c, 202)
	var bc := MintBattle.new(rc)
	bc.events = null
	bc.sun = 1000
	var pc := bc.add_plant("wallnut", Vector2i(4, 2))
	var wc := bc.add_boss("writer", 2, false)
	wc.x = pc.bounds.end.x - 6.0
	bc.advance(0.05)
	_ok(bc.writer_busy() and bc.writer_blocks_cell(Vector2i(0, 0)), "P0-2 regular campaign writer keeps full-board lock")

	# Endless writer only blocks targeted row/cell, never unrelated rows
	var re := MintRun.new(c, 203)
	re.level = 30
	var be := MintBattle.new(re, "", false, true)
	be.sun = 1000
	var pe := be.add_plant("wallnut", Vector2i(4, 2))
	var w1 := be.add_boss("writer", 2, false)
	w1.x = pe.bounds.end.x - 6.0
	be.advance(0.05)
	_ok(be.writer_busy(), "P0-2 endless writer enters edit state")
	_ok(be.writer_blocks_cell(Vector2i(1, 2)), "P0-2 endless writer blocks its targeted row")
	_ok(not be.writer_blocks_cell(Vector2i(1, 0)) and be.can_plant("peashooter", Vector2i(1, 0)),
		"P0-2 endless writer leaves other rows plantable")

	# Second writer on another row defers editing while first is busy
	var pe2 := be.add_plant("wallnut", Vector2i(4, 4))
	var w2 := be.add_boss("writer", 4, false)
	w2.x = pe2.bounds.end.x - 6.0
	be.advance(0.05)
	_ok(w2.action_at < 0.0, "P0-2 second endless writer defers editing while first writer is busy")

	# 3rd writer converts to non-writer Boss
	var w3 := be.add_boss("writer", -1, false)
	_ok(w3.id != "writer", "P0-2 endless writer cap converts 3rd writer to non-writer Boss")

func _test_p1_1_winged_flawless_airdrop_and_checkpoint(c: MintCatalog) -> void:
	var r := MintRun.new(c, 204)
	r.level = 10
	r.boss_order = ["winged", "gargantuar", "dancer"]
	var b := MintBattle.new(r)
	b.events = null
	b.waves.next_regular_ms = 999999.0
	var p := b.add_plant("sunflower", Vector2i(3, 2))
	p.health = 10.0
	var z := b.add_zombie(2, "normal", false)
	z.from_airdrop = true
	z.x = p.bounds.end.x - 4.0
	z.last_bite = -9999.0
	b.advance(0.05)
	_ok(b.winged_destroyed_plant, "P1-1 airdropped zombie eating plant sets winged_destroyed_plant")

	var z2 := b.add_zombie(1, "exploder", false)
	z2.from_airdrop = true
	var packed := MintCheckpoint.pack(b)
	var restored := MintCheckpoint.restore(c, packed)
	var b_res: MintBattle = restored.battle
	_ok(b_res.winged_destroyed_plant, "P1-1 checkpoint preserves winged_destroyed_plant across save/load")
	var found_airdrop := b_res.zombies.any(func(o: MintZombie) -> bool: return o.id == "exploder" and o.from_airdrop)
	_ok(found_airdrop, "P1-1 checkpoint preserves zombie.from_airdrop")

	var b2 := MintBattle.new(r)
	b2.events = null
	b2.waves.next_regular_ms = 999999.0
	var p2 := b2.add_plant("peashooter", Vector2i(4, 1))
	var ex := b2.add_zombie(1, "exploder", false)
	ex.from_airdrop = true
	ex.x = p2.bounds.end.x - 4.0
	b2.advance(0.05)
	_ok(b2.winged_destroyed_plant, "P1-1 airdropped exploder destroying plant sets winged_destroyed_plant")

	var b3 := MintBattle.new(r)
	b3.events = null
	b3.waves.next_regular_ms = 999999.0
	var p3 := b3.add_plant("sunflower", Vector2i(3, 2))
	p3.health = 10.0
	var zn := b3.add_zombie(2, "normal", false)
	zn.from_airdrop = false
	zn.x = p3.bounds.end.x - 4.0
	zn.last_bite = -9999.0
	b3.advance(0.05)
	_ok(not b3.winged_destroyed_plant, "P1-1 ordinary ground zombie does not falsely trigger winged_destroyed_plant")

func _test_p1_2_developer_mode_blocks_achievements(c: MintCatalog) -> void:
	var r := MintRun.new(c, 205)
	r.level = 30
	r.coins = 12000
	r.mark_developer_used()
	var packed := r.to_dict()
	var r2 := MintRun.new(c, 205)
	r2.load_dict(packed)
	_ok(r2.used_developer, "P1-2 used_developer persists across save/load")
	var b := MintBattle.new(r2)
	var earned := MintAchievements.evaluate(r2, b, true, {})
	_ok(earned.is_empty(), "P1-2 used_developer suppresses all achievement unlocks")

func _test_p1_3_and_p1_7_pause_page(c: MintCatalog) -> void:
	var r := MintRun.new(c, 206)
	var pause_script: Script = load("res://scripts/ui/pause_page.gd")
	var page: Control = pause_script.new()
	page.size = Vector2(1067, 600)
	root.add_child(page)
	var noop := func() -> void: pass
	var cbs: Array[Callable] = [noop, noop, noop, noop, noop, noop]
	page.call("build", r, 1, false, cbs, false)
	await process_frame
	var dev_btn: Button = page.find_child("DeveloperMode", true, false)
	_ok(dev_btn != null and dev_btn.disabled, "P1-3 PausePage disables DeveloperMode when can_developer=false")
	var acts: VBoxContainer = page.get("actions")
	var actions_bottom := acts.position.y + acts.get_combined_minimum_size().y
	_ok(actions_bottom <= 466.0, "P1-7 compact pause actions clear bottom Esc hint cleanly (bottom=%.1f)" % actions_bottom)
	page.queue_free()
	await process_frame

func _test_p1_4_battle_report_layout(c: MintCatalog) -> void:
	var r := MintRun.new(c, 207)
	r.level = 30
	var b := MintBattle.new(r)
	var report_script: Script = load("res://scripts/ui/battle_report.gd")
	var report: Control = report_script.new()
	report.size = Vector2(1067, 600)
	report.set("battle", b)
	report.set("won", true)
	report.set("yard_flow", true)
	report.set("defeated_bosses", [10, 20, 30])
	var unlocked: Array[String] = ["no_items", "no_shovel", "fire_trio", "pea_speed_7x"]
	report.set("unlocked_achievements", unlocked)
	root.add_child(report)
	await process_frame
	var badge: Control = report.find_child("Ach_no_items", true, false)
	var endless_btn: Button = report.get("endless_button")
	var ach_panel: PanelContainer = report.get("ach_panel")
	_ok(badge != null and endless_btn != null and ach_panel != null, "P1-4 report nodes created")
	if badge != null and endless_btn != null:
		report.call("_show_ach_tip", badge, MintAchievements.by_id("no_items"))
		var ach_tip: PanelContainer = report.get("ach_tip")
		var tip_rect := ach_tip.get_global_rect()
		var endless_rect := endless_btn.get_global_rect()
		var panel_rect := ach_panel.get_global_rect()
		_ok(not tip_rect.intersects(endless_rect), "P1-4 AchievementTip does not overlap EnterEndless button")
		_ok(tip_rect.end.y <= panel_rect.position.y + 1.0, "P1-4 AchievementTip sits cleanly above AchievementPanel")
	report.queue_free()
	await process_frame

func _test_p1_5_title_volume_modal() -> void:
	var scene: PackedScene = load("res://scenes/title.tscn")
	var title: Control = scene.instantiate()
	root.add_child(title)
	title.set_deferred("size", Vector2(1067, 600))
	await process_frame
	title.call("_toggle_settings")
	await process_frame
	var modal: Control = title.get("audio_modal")
	_ok(is_instance_valid(modal), "P1-5 TitleAudioModal opens")
	var card: PanelContainer = modal.find_children("*", "PanelContainer", true, false)[0]
	_ok(card.size.y < 235.0, "P1-5 TitleAudioModal fits content without bottom void (h=%.1f)" % card.size.y)
	title.call("_close_settings")
	title.queue_free()
	await process_frame

func _test_p1_6_achievement_badges_geometry() -> void:
	var badge_script: Script = load("res://scripts/ui/achievement_badge.gd")
	var all := MintAchievements.catalog()
	_ok(all.size() == 27, "P1-6 all 27 achievements present")
	for spec: Dictionary in all:
		var tex: Texture2D = badge_script.call("_resolve_icon", spec)
		_ok(tex != null, "P1-6 badge icon loads for " + String(spec.id))
		_ok(String(spec.get("tier", "")) in ["bronze", "silver", "gold"], "P1-6 valid metallic tier for " + String(spec.id))
		var shape := String(spec.get("shape", "hexagon"))
		var center := Vector2(19.0, 19.0)
		var r := 38.0 * 0.47
		var anchor: Vector2 = badge_script.call("_accent_anchor", shape, center, r)
		var badge: Control = badge_script.new()
		var inner_face: PackedVector2Array = badge.call("_polygon", shape, center, r * 0.79)
		_ok(Geometry2D.is_point_in_polygon(anchor, inner_face),
			"P1-6 accent anchor strictly inside inner face for %s (%s)" % [spec.id, shape])
		badge.free()

func _test_p2_1_almanac_portraits_and_backyard_mode(c: MintCatalog) -> void:
	var alm_script: Script = load("res://scripts/ui/almanac_overlay.gd")
	for bid: String in alm_script.get("BOSS_IDS"):
		_ok(alm_script.call("_zombie_portrait", bid) != null, "P2-1 Boss portrait loads: " + bid)
	for row: Array in alm_script.get("ZOMBIE_INFO"):
		var zid := String(row[0])
		_ok(alm_script.call("_zombie_portrait", zid) != null, "P2-1 Zombie portrait loads: " + zid)
	var overlay: Control = alm_script.new()
	overlay.size = Vector2(1067, 600)
	root.add_child(overlay)
	overlay.call("build", null, {"no_items": true}, {"xin_ya": true})
	for tab: String in ["plants", "zombies", "passives", "items", "achievements"]:
		overlay.call("_select_tab", tab)
		await process_frame
		var content_box: VBoxContainer = overlay.get("content_box")
		_ok(content_box.get_child_count() > 0, "P2-1 backyard almanac renders tab: " + tab)
	var line: String = alm_script.call("_tier_values_line", c, "sharpshooter", c.passives.sharpshooter)
	_ok(line.contains("10%") and line.contains("80%"), "P2-1 tier values summary formats correctly: " + line)
	var glove_line: String = alm_script.call("_tier_values_line", c, "copy_glove", c.items.copy_glove)
	_ok(glove_line.contains("可选品质") and not glove_line.contains("1 / 1"), "P2-1 copy_glove avoids raw 1/1/1/1: " + glove_line)
	overlay.queue_free()
	await process_frame

func _test_p2_3_pea_speed_5x(c: MintCatalog) -> void:
	var r := MintRun.new(c, 208)
	r.level = 15
	r.achievement_stats["peak_pea_rate"] = 4.95
	var b := MintBattle.new(r)
	_ok("pea_speed_7x" not in MintAchievements.evaluate(r, b, false, {}), "P2-3 4.95x does not unlock pea_speed_7x")
	r.achievement_stats["peak_pea_rate"] = 5.0
	_ok("pea_speed_7x" in MintAchievements.evaluate(r, b, false, {}), "P2-3 5.0x unlocks pea_speed_7x")
