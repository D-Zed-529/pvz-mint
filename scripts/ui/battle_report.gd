extends Control
class_name MintBattleReport

signal retry_requested
signal title_requested
signal persist_requested
signal force_leave_requested
signal endless_requested

const Journal := preload("res://scripts/ui/journal_trim.gd")
const GARDEN := preload("res://assets/ui/growth/blue_hour_garden.png")
const FERTILIZER := preload("res://assets/ui/growth/fertilizer.svg")
const STING := preload("res://assets/audio/defeat_report.wav")
const CHIME := preload("res://assets/audio/victory_report.wav")
const WOOD_PAGERS := [
	preload("res://assets/ui/report_arrow_left.svg"),
	preload("res://assets/ui/report_arrow_right.svg"),
]
const INK := Color("#fff1d9")
const QUIET := Color("#cec1d8")
const GOLD := Color("#f8cc90")
const RULE := Color("#e4b79175")
const WIDTH := 439.0
const FLOOR_Y := 143.0
const RUN_Y := 231.0
const HARVEST_Y := 312.0

var battle: MintBattle
var won := false
var yard_flow := false
var endless_mode := false
var defeated_bosses: Array
var unlocked_achievements: Array[String] = []
var fertilizer_balance := 0
var record_error := false
var gain_label: Label
var balance_label: Label
var record_button: Button
var abandon_button: Button
var endless_button: Button
var retry: Button
var back: Button
var report: Control
var kicker_label: Label
var left_column: Control
var ach_panel: PanelContainer
var ach_tip: PanelContainer
var ach_tip_title: Label
var ach_tip_desc: Label
var badge_tip: MintShopTooltip
var _last_ox := 0.0
var display_face := SystemFont.new()
var body_face := SystemFont.new()
var number_face := SystemFont.new()

func _ready() -> void:
	display_face.font_names = ["KaiTi","STKaiti","Noto Serif CJK SC","Microsoft YaHei"]
	display_face.font_weight = 700
	body_face.font_names = ["Microsoft YaHei","Noto Sans CJK SC","DengXian"]
	body_face.font_weight = 500
	number_face.font_names = ["Cambria","Georgia","Noto Serif"]
	number_face.font_weight = 600
	_garden()
	report = Control.new()
	report.name = "Report"
	report.position = Vector2(509, 46 if yard_flow else 84)
	report.size = Vector2(WIDTH, 532 if yard_flow else 460)
	report.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(report)
	report.draw.connect(_ink)
	var kicker_text := ("无尽守夜战报    /    首领击破 %d" % battle.endless_bosses_defeated) if endless_mode else ("终局战报    /    第 %02d 关" % battle.run.level)
	var kicker := _line(report, Rect2(2, 0, 340, 26), kicker_text, 16, GOLD)
	kicker_label = kicker
	var heading_text := "无尽终章" if endless_mode else ("庭院守住了" if won else "庭院失守")
	var heading := _line(report, Rect2(-4, 27, 348, 71), heading_text, 54, INK)
	heading.name = "Heading"
	heading.add_theme_font_override("font", display_face)
	heading.add_theme_color_override("font_shadow_color", Color("#251326ab"))
	heading.add_theme_constant_override("shadow_offset_y", 3)
	heading.add_theme_constant_override("shadow_offset_x", 0)
	var seconds := floori(battle.now / 1000.0)
	var words := ("守夜 %d 分 %02d 秒，迎战无尽潮水直至天明。" % [floori(seconds / 60.0), seconds % 60]) if endless_mode else ("守过了全部 %d 关，天边泛起了晨光。" % battle.t.CAMPAIGN_LEVELS if won else "篱笆倒了，屋里的灯还亮着。")
	var summary := _line(report, Rect2(2, 95, WIDTH, 27), words, 16, QUIET)
	var floor_section := _section("FloorSummary", "无尽战绩" if endless_mode else "本关战斗", "本次守夜" if endless_mode else ("仅第 %02d 关" % battle.run.level), FLOOR_Y)
	var floor_stats := _metrics(floor_section, 4, 96.0)
	_stat(floor_stats, "用时", "%d:%02d" % [floori(seconds / 60.0), seconds % 60])
	_stat(floor_stats, "击败僵尸", str(battle.zombies_defeated))
	_stat(floor_stats, "种下植物", str(battle.plants_planted))
	_stat(floor_stats, "拾取阳光", str(battle.collected_sun))
	var run_section := _section("RunSummary", "整轮结算", "本轮结束时", RUN_Y)
	var run_stats := _metrics(run_section, 2, 200.0)
	_stat(run_stats, "剩余金币", str(battle.run.coins))
	_stat(run_stats, "持有被动", str(battle.run.passives.size()))
	if yard_flow: _add_harvest()
	var collection := _badges()
	collection.position = Vector2(0, 394 if yard_flow else 324)
	collection.size = Vector2(WIDTH, 67)
	var actions := HBoxContainer.new()
	actions.position = Vector2(-3, 476 if yard_flow else 408)
	actions.add_theme_constant_override("separation", 16)
	report.add_child(actions)
	retry = _button(actions, "返回后院" if yard_flow else "再开一局", Vector2(186, 53), retry_requested.emit)
	retry.name = "Retry"
	MintGardenFinish.primary(retry)
	retry.add_theme_font_size_override("font_size", 19)
	back = _button(actions, "返回标题", Vector2(124, 45), title_requested.emit)
	back.name = "Back"
	back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_quiet_button(back)
	MintGardenFinish.focus_ring(retry)
	MintGardenFinish.focus_ring(back)
	if yard_flow:
		record_button = _button(actions, "重试保存", Vector2(96, 45), persist_requested.emit)
		_quiet_button(record_button)
		MintGardenFinish.focus_ring(record_button)
		abandon_button = Button.new()
		abandon_button.name = "AbandonSave"
		abandon_button.text = "放弃入账并返回标题"
		abandon_button.position = Vector2(279, 524)
		abandon_button.size = Vector2(158, 28)
		abandon_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_quiet_button(abandon_button)
		abandon_button.add_theme_font_size_override("font_size", 13)
		MintGardenFinish.focus_ring(abandon_button)
		abandon_button.pressed.connect(force_leave_requested.emit)
		report.add_child(abandon_button)
	_build_left_showcase()
	if yard_flow: refresh_harvest()
	resized.connect(_sync_widescreen)
	_sync_widescreen()
	roll_in(kicker, heading, summary, floor_section, run_section, collection)

func _sync_widescreen() -> void:
	var vp := size.x if size.x > 0.0 else get_viewport_rect().size.x
	var ox := floorf(maxf(0.0, (vp - 1000.0) * 0.5))
	var dx := ox - _last_ox
	if is_zero_approx(dx): return
	_last_ox = ox
	if is_instance_valid(report): report.position.x += dx
	if is_instance_valid(left_column): left_column.position.x += dx

func _build_left_showcase() -> void:
	var has_endless := won and not endless_mode
	left_column = Control.new()
	left_column.name = "LeftShowcase"
	left_column.position = Vector2(36, 336)
	left_column.size = Vector2(436, 234)
	left_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(left_column)
	ach_panel = PanelContainer.new()
	ach_panel.name = "AchievementPanel"
	ach_panel.position = Vector2(0, 0 if has_endless else 62)
	ach_panel.size = Vector2(436, 166)
	var box := StyleBoxFlat.new()
	box.bg_color = Color("#1c172ee0")
	box.border_color = Color("#e2b97e75")
	box.set_border_width_all(1)
	box.set_corner_radius_all(10)
	box.set_content_margin_all(12)
	ach_panel.add_theme_stylebox_override("panel", box)
	left_column.add_child(ach_panel)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	ach_panel.add_child(vbox)
	var header := HBoxContainer.new()
	vbox.add_child(header)
	var heading := Label.new()
	heading.text = "本局解锁成就"
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_theme_font_override("font", body_face)
	heading.add_theme_font_size_override("font_size", 15)
	heading.add_theme_color_override("font_color", GOLD)
	header.add_child(heading)
	var dev_used := battle != null and battle.run != null and battle.run.used_developer
	var count_lbl := Label.new()
	if dev_used:
		count_lbl.text = "开发者模式不解锁成就"
	elif not unlocked_achievements.is_empty():
		count_lbl.text = "+%d 肥料" % unlocked_achievements.size()
	else:
		count_lbl.text = "后院图鉴可查看全部"
	count_lbl.add_theme_font_override("font", body_face)
	count_lbl.add_theme_font_size_override("font_size", 13)
	count_lbl.add_theme_color_override("font_color", Color("#ffdf9c") if (not unlocked_achievements.is_empty() and not dev_used) else QUIET)
	header.add_child(count_lbl)
	if dev_used:
		var dev_note := Label.new()
		dev_note.text = "本轮启用过开发者模式，成就与成就肥料不计入后院。"
		dev_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dev_note.add_theme_font_override("font", body_face)
		dev_note.add_theme_font_size_override("font_size", 13)
		dev_note.add_theme_color_override("font_color", QUIET)
		vbox.add_child(dev_note)
	elif unlocked_achievements.is_empty():
		var none := Label.new()
		none.text = "本局暂无新解锁成就，继续探索不同构筑与打法吧。"
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		none.add_theme_font_override("font", body_face)
		none.add_theme_font_size_override("font_size", 13)
		none.add_theme_color_override("font_color", QUIET)
		vbox.add_child(none)
	else:
		var scroll := ScrollContainer.new()
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		vbox.add_child(scroll)
		var flow := HFlowContainer.new()
		flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		flow.add_theme_constant_override("h_separation", 8)
		flow.add_theme_constant_override("v_separation", 8)
		scroll.add_child(flow)
		_build_ach_tooltip()
		for aid: String in unlocked_achievements:
			var spec := MintAchievements.by_id(aid)
			if spec.is_empty(): continue
			var badge := MintAchievementBadge.new()
			badge.name = "Ach_" + aid
			badge.setup(spec, true, true, 38.0)
			badge.badge_hovered.connect(_show_ach_tip)
			badge.badge_exited.connect(_hide_ach_tip)
			flow.add_child(badge)
	if has_endless:
		endless_button = Button.new()
		endless_button.name = "EnterEndless"
		endless_button.text = "继续守夜  ·  无尽模式  ›"
		endless_button.position = Vector2(0, 178)
		endless_button.size = Vector2(268, 50)
		endless_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		MintGardenFinish.primary(endless_button)
		endless_button.add_theme_font_size_override("font_size", 17)
		MintGardenFinish.focus_ring(endless_button)
		endless_button.pressed.connect(func() -> void:
			MintAudio.play_sfx("ui_click")
			endless_requested.emit())
		left_column.add_child(endless_button)

func _build_ach_tooltip() -> void:
	ach_tip = PanelContainer.new()
	ach_tip.name = "AchievementTip"
	ach_tip.z_index = 40
	ach_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = Color("#241c38f8")
	box.border_color = Color("#e8c17ed8")
	box.set_border_width_all(1)
	box.set_corner_radius_all(8)
	box.set_content_margin_all(10)
	ach_tip.add_theme_stylebox_override("panel", box)
	ach_tip.custom_minimum_size = Vector2(248, 0)
	ach_tip.hide()
	add_child(ach_tip)
	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 4)
	ach_tip.add_child(vb)
	ach_tip_title = Label.new()
	ach_tip_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ach_tip_title.add_theme_font_override("font", body_face)
	ach_tip_title.add_theme_font_size_override("font_size", 15)
	ach_tip_title.add_theme_color_override("font_color", GOLD)
	vb.add_child(ach_tip_title)
	ach_tip_desc = Label.new()
	ach_tip_desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ach_tip_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ach_tip_desc.custom_minimum_size = Vector2(228, 0)
	ach_tip_desc.add_theme_font_override("font", body_face)
	ach_tip_desc.add_theme_font_size_override("font_size", 13)
	ach_tip_desc.add_theme_color_override("font_color", INK)
	vb.add_child(ach_tip_desc)

func _show_ach_tip(badge: MintAchievementBadge, spec: Dictionary) -> void:
	if not is_instance_valid(ach_tip): return
	ach_tip_title.text = "%s   ·   +1 肥料" % String(spec.get("title", ""))
	ach_tip_desc.text = String(spec.get("desc", ""))
	ach_tip.reset_size()
	var inv := get_global_transform().affine_inverse()
	var rect := inv * badge.get_global_rect()
	var anchor_top := rect.position.y
	var min_x := 16.0
	var max_x := size.x - ach_tip.size.x - 16.0
	if is_instance_valid(ach_panel):
		var panel_rect := inv * ach_panel.get_global_rect()
		anchor_top = panel_rect.position.y
		min_x = panel_rect.position.x
		max_x = maxf(min_x, panel_rect.end.x - ach_tip.size.x)
	var pos := Vector2(clampf(rect.get_center().x - ach_tip.size.x * 0.5, min_x, max_x),
		maxf(14.0, anchor_top - ach_tip.size.y - 10.0))
	ach_tip.position = pos.round()
	ach_tip.show()

func _hide_ach_tip(_badge: MintAchievementBadge) -> void:
	if is_instance_valid(ach_tip): ach_tip.hide()

func _section(node_name: String, title: String, scope: String, at: float) -> Control:
	var section := Control.new()
	section.name = node_name
	section.position = Vector2(0, at)
	section.size = Vector2(WIDTH, 81)
	section.mouse_filter = Control.MOUSE_FILTER_IGNORE
	report.add_child(section)
	_line(section, Rect2(3, 0, 224, 23), title, 16, GOLD).name = "SectionHeading"
	var note := _line(section, Rect2(260, 0, 167, 23), scope, 13, QUIET)
	note.name = "SectionScope"
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return section

func _metrics(section: Control, columns: int, minimum_width: float) -> GridContainer:
	var grid := GridContainer.new()
	grid.name = "Metrics"
	grid.position = Vector2(3, 26)
	grid.size.x = WIDTH - 17.0
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", 12)
	grid.set_meta("metric_width", minimum_width)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	section.add_child(grid)
	return grid

func _garden() -> void:
	var art := TextureRect.new()
	art.name = "GardenBackdrop"
	art.texture = GARDEN
	art.self_modulate = Color("#ffeedc") if won else Color("#d8d5ed")
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(art)
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Fade the painted hills into the report area rather than boxing the painting in.
	var wash := GradientTexture2D.new()
	wash.width = 1024
	wash.height = 4
	wash.gradient = Gradient.new()
	wash.gradient.offsets = PackedFloat32Array([0, 0.25, 0.35, 0.46, 0.57, 0.82, 1.0])
	wash.gradient.colors = PackedColorArray([Color("#2019360b"), Color("#22183200"), Color("#22193335"),
		Color("#211933a1"), Color("#201932de"), Color("#1e192ff0"), Color("#19152ce2")])
	wash.fill_to = Vector2(1, 0)
	var shade := TextureRect.new()
	shade.texture = wash
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _quiet_button(button: Button) -> void:
	button.add_theme_font_override("font", body_face)
	button.add_theme_font_size_override("font_size", 17)
	button.add_theme_constant_override("outline_size", 0)
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var brush := StyleBoxFlat.new()
		brush.bg_color = Color("#ebc0851e") if state in ["hover", "pressed"] else Color.TRANSPARENT
		brush.border_color = Color("#ffd593") if state in ["hover", "pressed"] else Color("#eac69866")
		brush.border_width_bottom = 1
		button.add_theme_stylebox_override(state, brush)
	for tone in ["font_color", "font_focus_color", "font_pressed_color", "font_hover_color"]:
		button.add_theme_color_override(tone, GOLD if tone == "font_hover_color" else INK)

func _star(node: Control, at: Vector2, radius: float, tint: Color) -> void:
	var shape := PackedVector2Array()
	for i in 8:
		var v := Vector2.UP.rotated(i * PI / 4.0)
		shape.append(at + v * radius * (1.0 if i % 2 == 0 else 0.29) * Vector2(0.78, 1.0))
	node.draw_colored_polygon(shape, tint)

func _ink() -> void:
	var sprig_x := 218.0
	if is_instance_valid(kicker_label):
		var span := kicker_label.get_theme_font("font").get_string_size(kicker_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		sprig_x = clampf(kicker_label.position.x + span + 24.0, 140.0, 332.0)
	Journal.sprig(report, Vector2(sprig_x, 18), 0.93)
	var center := Vector2(395, 55)
	var tint := GOLD if won else Color("#edc2a9")
	# The emblem picks up the skyline: sunrise for a clear, a sliver of moon for a loss.
	if won:
		report.draw_arc(center + Vector2(0, 12), 18, PI, TAU, 36, tint, 2, true)
		for i in 9:
			var ray := Vector2.LEFT.rotated(i * PI / 8.0)
			report.draw_line(center + Vector2(0,12) + ray * 24, center + Vector2(0,12) + ray * (34 if i % 2 == 0 else 29), tint, 1.5, true)
	else:
		var crescent := PackedVector2Array()
		for i in 49:
			var theta := lerpf(-1.69, -5.91, float(i)/48)
			crescent.append(center + Vector2(0, -7) + Vector2.from_angle(theta) * 18)
		var a := crescent[-1]
		var b := crescent[0]
		for i in range(1, 26):
			crescent.append(a.bezier_interpolate(a + Vector2(-20, 4), b + Vector2(-8, 18), b, float(i)/26))
		report.draw_colored_polygon(crescent, tint)
		crescent.append(crescent[0])
		report.draw_polyline(crescent, tint, 1.0, true)
		_star(report, center + Vector2(13, -17), 6.0, GOLD)
		_star(report, center + Vector2(25, -5), 3.2, GOLD)
	for i in 3:
		var ridge := PackedVector2Array()
		for k in 37:
			var t := float(k)/36.0
			var w := 40.0 - i*8.0
			ridge.append(center + Vector2((t*2 - 1)*w, 15 + 5*i + 2.5*sin(PI*(2*t + i*.55))))
		report.draw_polyline(ridge, Color(tint,0.9-0.19*i), 1.45, true)
	for height in ([135, 224, HARVEST_Y, 384] if yard_flow else [135, 224, HARVEST_Y]):
		report.draw_line(Vector2(2, height), Vector2(WIDTH - 10, height), RULE, 1, true)
		_star(report, Vector2(WIDTH - 4, height), 4.5, GOLD)
	for x in [102.0, 210.0, 318.0]:
		report.draw_line(Vector2(x, FLOOR_Y + 28.0), Vector2(x, FLOOR_Y + 75.0), Color("#edd1b833"), 1, true)
	report.draw_line(Vector2(210, RUN_Y + 28.0), Vector2(210, RUN_Y + 75.0), Color("#edd1b833"), 1, true)

func _add_harvest() -> void:
	var band := Control.new()
	band.name = "HarvestCard"
	band.position = Vector2(0, HARVEST_Y)
	band.size = Vector2(WIDTH, 71)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	report.add_child(band)
	var bag := MintBattleMaterials.picture(band, FERTILIZER, Rect2(-2, 7, 57, 57))
	bag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line(band, Rect2(64, 9, 153, 21), "本轮肥料", 15, GOLD)
	gain_label = _line(band, Rect2(63, 27, 158, 38), "", 25, INK)
	gain_label.name = "HarvestGain"
	var history := "本局未击败首领"
	if not defeated_bosses.is_empty() and not unlocked_achievements.is_empty():
		history = "首领 +%d  ·  成就 +%d" % [defeated_bosses.size(), unlocked_achievements.size()]
	elif not defeated_bosses.is_empty():
		var levels := PackedStringArray()
		for stage: int in defeated_bosses: levels.append("%02d" % stage)
		history = "击破首领关  " + " / ".join(levels)
	elif not unlocked_achievements.is_empty():
		history = "解锁 %d 项新成就" % unlocked_achievements.size()
	elif endless_mode:
		history = "无尽守夜击破 %d 位首领" % battle.endless_bosses_defeated
	_line(band, Rect2(232, 12, 206, 21), history, 15, INK)
	balance_label = _line(band, Rect2(232, 38, 206, 21), "", 15, QUIET)
	balance_label.name = "HarvestBalance"
	balance_label.clip_text = true

func refresh_harvest() -> void:
	if not is_instance_valid(gain_label): return
	gain_label.text = "+%d 袋肥料" % (defeated_bosses.size() + unlocked_achievements.size())
	balance_label.text = "暂未到账，请重试保存" if record_error else "后院余额  %d 袋" % fertilizer_balance
	Journal.fit_number(balance_label, 200, 15)
	retry.disabled = record_error
	back.disabled = record_error
	record_button.visible = record_error
	if is_instance_valid(abandon_button): abandon_button.visible = record_error
	if is_instance_valid(endless_button): endless_button.disabled = record_error

func roll_in(kicker: Control, heading: Control, summary: Control, floor_section: Control, run_section: Control, collection: Control) -> void:
	var tween := create_tween().set_parallel()
	tween.tween_property(report, "position:y", report.position.y - 8.0, 0.43).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if won:
		report.modulate.a = 0.0
		tween.tween_property(report, "modulate:a", 1.0, 0.34).set_delay(0.10)
	else:
		_reveal(tween, kicker, 0.0, 0.0, 0.18)
		_reveal(tween, heading, 0.0, 0.031, 0.21)
		_reveal(tween, summary, 0.0, 0.072, 0.21)
		_reveal(tween, floor_section, 0.0, 0.113, 0.22)
		_reveal(tween, run_section, 0.0, 0.183, 0.22)
		_reveal(tween, collection, 0.0, 0.240, 0.23)
		# Leave a readable, immediately usable primary action while the figures appear.
		_reveal(tween, retry, 0.61, 0.095, 0.25)
		_reveal(tween, back, 0.37, 0.142, 0.28)
	var cue := AudioStreamPlayer.new()
	cue.bus = &"SFX"
	cue.stream = CHIME if won else STING
	cue.volume_db = -9.0
	add_child(cue)
	cue.play()

func _reveal(tween: Tween, part: Control, opacity: float, delay: float, duration: float) -> void:
	part.modulate.a = opacity
	tween.tween_property(part, "modulate:a", 1.0, duration).set_delay(delay).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _text(parent: Control, value: String, points: int, ink: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", body_face)
	label.add_theme_constant_override("outline_size", 0)
	label.add_theme_font_size_override("font_size", points)
	label.add_theme_color_override("font_color", ink)
	parent.add_child(label)
	return label

func _line(parent: Control, rect: Rect2, value: String, points: int, ink: Color) -> Label:
	var row := _text(parent, value, points, ink)
	row.position = rect.position
	row.size = rect.size
	row.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return row

func _stat(grid: GridContainer, title: String, value: String) -> void:
	var metric := VBoxContainer.new()
	var width := float(grid.get_meta("metric_width", 96.0))
	metric.custom_minimum_size.x = width
	metric.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	metric.add_theme_constant_override("separation", -4)
	grid.add_child(metric)
	_text(metric, title, 15, QUIET)
	var count := _text(metric, value, 27, INK)
	count.name = "Value"
	count.add_theme_font_override("font", number_face)
	count.clip_text = true
	count.custom_minimum_size.y = 32
	count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	Journal.fit_number(count, width - 8.0, 27)

func _badges() -> Control:
	if battle.run.passives.is_empty():
		var empty := _text(report, "本局尚未获得被动能力", 17, QUIET)
		empty.name = "EmptyBadges"
		empty.custom_minimum_size.y = 62.0
		empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		return empty
	var strip := ScrollContainer.new()
	strip.name = "Badges"
	strip.custom_minimum_size.y = 62.0
	strip.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var count := battle.run.passives.size()
	var card_width := 46.0 if won else 43.0
	var gap := 7.0 if won else 10.0
	var overflow := count * card_width + (count - 1) * gap > WIDTH
	var shelf := Control.new()
	shelf.name = "BadgeShelf"
	shelf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	report.add_child(shelf)
	# A six-card opening preserves the two carved end stops. Show whole cards
	# even at the last scroll position, never an edge of the seventh card.
	var visible_count := 6 if overflow else count
	var rack_width := visible_count * (card_width + gap) - gap
	if overflow:
		shelf.draw.connect(_draw_rail.bind(shelf))
	shelf.add_child(strip)
	strip.position = Vector2(floorf((WIDTH - rack_width) / 2.0) if overflow else 0, 1)
	strip.size = Vector2(rack_width if overflow else WIDTH, 64)
	if overflow:
		strip.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
		_badge_paging(shelf, strip, int((card_width + gap) * 5))
	var rack := HBoxContainer.new()
	rack.add_theme_constant_override("separation", int(gap))
	strip.add_child(rack)
	badge_tip = MintShopTooltip.new()
	add_child(badge_tip)
	strip.get_h_scroll_bar().value_changed.connect(func(_value: float) -> void: badge_tip.dismiss())
	for id: String in battle.run.passive_ids_by_quality():
		var rarity: String = battle.run.passives[id]
		var slot := Vector2(46, 51) if won else Vector2(43, 51)
		var card := MintBattleMaterials.picture(rack, MintRarityFrame.texture(rarity), Rect2(Vector2.ZERO, slot))
		card.stretch_mode = TextureRect.STRETCH_SCALE
		card.set_meta("passive_id", id)
		card.custom_minimum_size = slot
		var shade := Color("#e5ded3")
		card.self_modulate = shade
		card.mouse_filter = Control.MOUSE_FILTER_PASS
		var icon := MintMaterials.emblem("passive", id)
		MintBattleMaterials.picture(card, icon, Rect2(7, 8, slot.x - 14, 35))
		var data: Dictionary = battle.run.catalog.passives[id]
		card.mouse_entered.connect(func() -> void:
			card.self_modulate = Color.WHITE
			badge_tip.present(card, icon, data.name, MintGardenFinish.RANK[rarity] + " · 已获得",
				battle.run.catalog.description(data, rarity), MintGardenText.INK)
			var card_y := (get_global_transform().affine_inverse() * card.get_global_rect()).get_center().y
			badge_tip.position = Vector2(report.position.x - badge_tip.size.x - 14.0,
				clampf(card_y - badge_tip.size.y * 0.7, 12.0, size.y - badge_tip.size.y - 16.0)))
		card.mouse_exited.connect(func() -> void:
			card.self_modulate = shade
			badge_tip.dismiss(card))
	return shelf

func _draw_rail(shelf: Control) -> void:
	# The beveled lip and its two oak supports sit behind the navigation keys.
	for x in [20.0, WIDTH - 36.0]:
		shelf.draw_rect(Rect2(x, 30, 16, 23), Color("#342127"))
		shelf.draw_rect(Rect2(x + 2, 30, 12, 22), Color("#815036"))
		shelf.draw_line(Vector2(x + 4, 35), Vector2(x + 4, 51), Color("#bc8151"), 1.2, true)
	var lip := PackedVector2Array([Vector2(12, 51), Vector2(WIDTH - 12, 51), Vector2(WIDTH - 19, 59), Vector2(19, 59)])
	shelf.draw_colored_polygon(lip, Color("#241820"))
	for i in 3:
		var inset := 15.0 + 2 * i
		var y := 52.0 + 2 * i
		var tone := [Color("#cc9052"), Color("#865033"), Color("#4f302a")]
		shelf.draw_line(Vector2(inset, y), Vector2(WIDTH - inset, y), tone[i], 2.0, true)
	for x in [28.0, WIDTH - 28.0]:
		Journal.rivet(shelf, Vector2(x, 54), 1.95)

func _badge_paging(shelf: Control, strip: ScrollContainer, step: int) -> void:
	var bar := strip.get_h_scroll_bar()
	var page_buttons: Array[Button] = []
	for direction: int in [-1, 1]:
		var button := Button.new()
		button.name = "BadgePrevious" if direction < 0 else "BadgeNext"
		button.tooltip_text = "查看前面的被动能力" if direction < 0 else "查看更多被动能力"
		button.position = Vector2(0 if direction < 0 else WIDTH - 54, 0)
		button.size = Vector2(54, 54)
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.icon = WOOD_PAGERS[0 if direction < 0 else 1]
		button.expand_icon = true
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.add_theme_constant_override("icon_max_width", 54)
		for state: String in ["normal", "hover", "pressed", "disabled"]:
			button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		button.add_theme_color_override("icon_normal_color", Color.WHITE)
		button.add_theme_color_override("icon_hover_color", Color(1.20, 1.14, 1.04))
		button.add_theme_color_override("icon_pressed_color", Color("#d9ad83"))
		button.add_theme_color_override("icon_disabled_color", Color("#93817aee"))
		button.add_theme_color_override("icon_focus_color", Color(1.25, 1.22, 1.13))
		button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		button.pressed.connect(func() -> void:
			MintAudio.play_sfx("mystery_page")
			strip.scroll_horizontal = mini(maxi(0, strip.scroll_horizontal + direction * step), roundi(bar.max_value - bar.page)))
		shelf.add_child(button)
		page_buttons.append(button)
	var refresh := func() -> void:
		page_buttons[0].disabled = bar.value < 1
		page_buttons[1].disabled = bar.value >= bar.max_value - bar.page - 1
	bar.value_changed.connect(func(_value: float) -> void: refresh.call())
	bar.changed.connect(refresh)
	refresh.call_deferred()

func _button(parent: HBoxContainer, title: String, minimum: Vector2, action: Callable) -> Button:
	var button := Button.new()
	button.text = title
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.custom_minimum_size = minimum
	button.pressed.connect(func() -> void:
		MintAudio.play_sfx("ui_click")
		action.call())
	parent.add_child(button)
	return button
