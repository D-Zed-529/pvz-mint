extends Control
class_name MintBattleHud

const Kit := preload("res://scripts/ui/field_kit.gd")
const CurrencyDelta := preload("res://scripts/ui/currency_delta.gd")


const PocketLabel := preload("res://scripts/ui/pocket_label.gd")

signal seed_chosen(id: String)
signal item_chosen(index: int)
signal shovel_chosen
signal help_requested
signal speed_cycled

const SUN_ICON := preload("res://assets/effects/sunshine.png")

const FLAG := preload("res://assets/combat/wave_pennant.svg")
const BOSS_PIN := preload("res://assets/combat/boss_wave_pin.svg")
const FORECAST_SIGN := preload("res://assets/combat/boss_forecast_sign.svg")
const SUN_FACE := Vector2(9, 3)
const SUN_CENTER := SUN_FACE + Vector2(23, 25)
const SEED_FACE := Vector2(99, 1)
const SEED_RACK_DEPTH := 0.90
const SEED_PACKET_HEIGHT := 54.0
const CLOCK_FACE := Vector2(699, 1)
const CLOCK_HEIGHT := 64
const PAUSE_FACE := Vector2(915, 1)
const COIN_CENTER := MintCoinReadout.DOCK
# The carved groove is centered at y=57 on the 80px timekeeper artwork.
const TRACK := Rect2(CLOCK_FACE + Vector2(23, 43), Vector2(163, 6))
const WRITER_BOX := Rect2(177, 566, 213, 28)
const NOTICE_BOX := Rect2(104, 83, 582, 27)
const FORECAST_BOX := Rect2(CLOCK_FACE + Vector2(1, CLOCK_HEIGHT + 2), Vector2(207, 28))
const BOSS_BRIEFING := preload("res://scripts/campaign/boss_briefing.gd")
const BOSS_NAMES := BOSS_BRIEFING.BOSS_NAMES
const BOSS_TIPS := BOSS_BRIEFING.BOSS_TIPS
const BAG_STEP := MintTacticalSlot.EXTENT.y + 2.0
const BAG_CORNER := Vector2(992, 549)
const BAG_BASE := 100.0
const WALLET_OFFSET := 120.0
const BAG_WIDTH := MintTacticalSlot.EXTENT.x + 16.0

var state: MintBattle
var cards: Dictionary = {}
var rack: HBoxContainer
var bag: VBoxContainer
var bag_group: Control
var bag_scroll: ScrollContainer
var bag_backdrop: Control
var drawer_clip: Control
var drawer: Control
var bag_toggle: Button
var pull_arrow: TextureRect
var slide: Tween
var openness := 1.0
var road_ink := ShaderMaterial.new()
var approach := PackedVector2Array()
var visibility_weights := PackedFloat32Array()
var shovel: Button
var shovel_texture: TextureRect
var shovel_cooldown: Label
var sun: Label
var sun_icon: TextureRect
var sun_at := -INF
var sun_delta_fx := CurrencyDelta.new()
var wallet := MintCoinReadout.new()
var crowd := preload("res://scripts/ui/crowd_readout.gd").new()
var counting_enemies := false
var last_stand_note: Label
var last_stand_until := 0.0
var stage: Label
var clock: Label
var notice: Label
var notice_plate: Panel
var held: TextureRect

var forecast: Control
var forecast_visual: Control

var pause_button: Button
var speed_button: Button
var speed_label: Label
var speed_panel: Panel
var bag_slots: Array[MintTacticalSlot] = []
var tool_keys: Array = []
var shown_sun := 0.0
var last_sun := 0
var last_card_passives: Dictionary
var track_fill: Panel
var flags: Array[TextureRect] = []
var wave_track := TRACK
var boss_readout := false
var hint := MintHoverNote.new()
var mask_windows := {}

func build(battle: MintBattle, rack_back: Control) -> void:
	state = battle
	state.seed_used.connect(_stamp_window)
	hint.name = "HoverNote"
	add_child(hint)
	add_child(crowd)
	_build_sun()
	_build_seed_frame(rack_back)
	# The -4px hover lift belongs inside the clip, not outside it.
	var seed_scroll := _scroll(Rect2(SEED_FACE + Vector2(11, 5), Vector2(572, SEED_PACKET_HEIGHT + 8.0)))
	var lift_space := MarginContainer.new()
	lift_space.add_theme_constant_override("margin_top", 6)
	lift_space.add_theme_constant_override("margin_left", 3)
	lift_space.add_theme_constant_override("margin_right", 3)
	lift_space.add_theme_constant_override("margin_bottom", 2)
	seed_scroll.add_child(lift_space)
	rack = HBoxContainer.new()
	rack.add_theme_constant_override("separation", 5)
	lift_space.add_child(rack)
	var count := state.run.plant_loadout.size()
	var span := clampf(floorf((seed_scroll.size.x - 6.0 - 5.0 * (count - 1)) / maxi(count, 1)), 47.0, 62.0)
	for key: String in state.run.plant_loadout:
		var seed := MintBattleSeed.new()
		seed.custom_minimum_size = Vector2(span, SEED_PACKET_HEIGHT)
		rack.add_child(seed)
		seed.configure(key, null)
		seed.pressed.connect(seed_chosen.emit.bind(key))
		cards[key] = seed
		hint.watch(seed, _seed_hint.bind(key), MintHoverNote.Edge.TOP_RAIL)
	_refresh_looks()
	add_child(wallet)
	wallet.build(state.run.coins, state.now)
	# The entire bottom row is plantable. Keep the purse on the road.
	wallet.position = BAG_CORNER + Vector2(-WALLET_OFFSET, 2)
	state.run.coins_changed.connect(wallet.record_delta)
	state.defeat_coins_credited.connect(wallet.mark_defeat_delta)
	_build_clock()
	_build_track()
	_build_boss_forecast(rack_back)
	_build_tools()
	_build_pause()
	_build_speed()
	notice_plate = Panel.new()
	notice_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pill := StyleBoxFlat.new()
	pill.bg_color = Color(0.08, 0.14, 0.09, 0.78)
	pill.border_color = Color(0.84, 0.72, 0.42, 0.85)
	pill.set_border_width_all(1)
	pill.set_corner_radius_all(8)
	# Keep the lock explanation off the planting grid. Like the forecast, it
	# shares the seed rack's horizontal offset and draws behind moving actors.
	var plaque: Vector2 = Kit.REGIONS.seed_lock.size
	var center := SEED_FACE.x + Kit.REGIONS.rack.size.x * 0.5
	last_stand_note = MintBattleMaterials.label(rack_back, Rect2(center - plaque.x * 0.5, 69, plaque.x, 28), 15, Color("#ffedbd"), HORIZONTAL_ALIGNMENT_CENTER)
	last_stand_note.add_theme_constant_override("outline_size", 2)
	var strip := Kit.plate(last_stand_note, "seed_lock", Vector2.ZERO)
	strip.show_behind_parent = true
	last_stand_note.hide()
	notice_plate.add_theme_stylebox_override("panel", pill)
	notice_plate.visible = false
	add_child(notice_plate)
	notice = MintBattleMaterials.label(self, NOTICE_BOX, 16, Color("#fff4bc"), HORIZONTAL_ALIGNMENT_CENTER)
	notice.add_theme_constant_override("outline_size", 4)
	held = _add_icon(null, Rect2(0, 0, 48, 48))
	held.z_index = 5
	held.hide()
	shown_sun = state.sun
	last_sun = state.sun
	_update_bag("", false)

# The road is also the entry path. Keep arrivals readable during the short
# crossing, except when the player is actually using the rack.
func reveal_road(lens: MintLawnProjection, pointer: Vector2, delta: float, using_tool: bool) -> void:
	var box := bag_backdrop.get_global_rect()
	var focused: bool = using_tool or box.grow(8).has_point(pointer) or (slide and slide.is_running())
	var lanes := 0
	if not focused:
		var edge := lens.world_at(box.position).x - 30.0
		var entry := box.grow(18.0)
		for z: MintZombie in state.zombies:
			if z.center_x() < edge or not z.targetable() or z.mining == "burrowing": continue
			var row := z.row
			if (lanes & (1 << row)) != 0: continue
			var head := lens.point(z.bounds(state.lawn).get_center()) - Vector2(5, minf(46.0, z.height * 0.65))
			if not entry.has_point(head): continue
			lanes |= 1 << row
			approach[row] = head
	var changed := lanes != 0
	for i in visibility_weights.size():
		var prior := visibility_weights[i]
		visibility_weights[i] = move_toward(prior, 1.0 if lanes & (1 << i) else 0.0, delta * (15.0 if focused else 7.0))
		changed = changed or prior != visibility_weights[i]
	if changed:
		road_ink.set_shader_parameter("canvas_size", get_viewport_rect().size)
		road_ink.set_shader_parameter("arrivals", approach)
		road_ink.set_shader_parameter("strength", visibility_weights)

func _build_tools() -> void:
	bag_group = Control.new()
	bag_group.name = "TacticalTote"
	bag_group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bag_group.position = BAG_CORNER
	var road_layer := CanvasGroup.new()
	road_ink.shader = preload("res://ui/shaders/road_window.gdshader")
	road_layer.material = road_ink
	approach.resize(state.lawn.shape.y)
	visibility_weights.resize(state.lawn.shape.y)
	add_child(road_layer)
	road_layer.add_child(bag_group)
	bag_backdrop = Control.new()
	bag_backdrop.name = "VerticalTote"
	bag_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	bag_group.add_child(bag_backdrop)
	drawer_clip = Control.new()
	drawer_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drawer_clip.clip_contents = true
	bag_backdrop.add_child(drawer_clip)
	drawer = Control.new()
	drawer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drawer_clip.add_child(drawer)
	var runners := NinePatchRect.new()
	runners.texture = MintTacticalSlot.ink(Rect2(0, 0, 94, 78))
	runners.scale = Vector2.ONE / 3.0
	runners.patch_margin_top = 60
	runners.axis_stretch_vertical = NinePatchRect.AXIS_STRETCH_MODE_TILE_FIT
	runners.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drawer.add_child(runners)
	drawer.resized.connect(func() -> void: runners.size = drawer.size * 3.0)
	bag_scroll = ScrollContainer.new()
	bag_scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	bag_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bag_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	bag_scroll.position = Vector2(8, 12)
	drawer.add_child(bag_scroll)
	bag = VBoxContainer.new()
	bag.add_theme_constant_override("separation", 2)
	bag_scroll.add_child(bag)

	shovel = Button.new()
	shovel.name = "Spade"
	shovel.position = Vector2(-BAG_WIDTH, -66)
	shovel.size = Vector2(BAG_WIDTH, 66)
	shovel.toggle_mode = true
	MintBattleMaterials.bare(shovel)
	bag_group.add_child(shovel)
	hint.watch(shovel, func() -> String: return "铲子 · Q 键切换 · 右键取消", MintHoverNote.Edge.RIGHT_RAIL)
	_add_tool_art(shovel, Rect2(100, 0, 94, 68), Rect2(0, -2, 94, 68))
	shovel_texture = MintBattleMaterials.picture(shovel, preload("res://assets/combat/orchard_spade.tres"), Rect2(17, 1, 60, 56))
	shovel_texture.pivot_offset = shovel_texture.size * 0.5
	shovel_cooldown = MintBattleMaterials.label(shovel, Rect2(53, 29, 29, 23), 18, Color("#fff4b8"), HORIZONTAL_ALIGNMENT_CENTER)
	shovel.pressed.connect(shovel_chosen.emit)
	bag_toggle = Button.new()
	bag_toggle.name = "DrawerPull"
	bag_toggle.position = Vector2(-BAG_WIDTH, -BAG_BASE)
	bag_toggle.size = Vector2(BAG_WIDTH, 34)
	MintBattleMaterials.bare(bag_toggle)
	bag_group.add_child(bag_toggle)
	_add_tool_art(bag_toggle, Rect2(0, 88, 94, 36), Rect2(0, 0, 94, 36))
	pull_arrow = _add_tool_art(bag_toggle, Rect2(102, 90, 34, 18), Rect2(30, 8, 34, 18))
	bag_toggle.pressed.connect(_toggle_tools)
	hint.watch(bag_toggle, func() -> String: return "展开道具" if state.run.tools_folded else "收起道具", MintHoverNote.Edge.RIGHT_RAIL)
	openness = 0.0 if state.run.tools_folded else 1.0
	pull_arrow.flip_v = not state.run.tools_folded

func _add_tool_art(parent: Control, region: Rect2, box: Rect2) -> TextureRect:
	return MintBattleMaterials.picture(parent, MintTacticalSlot.ink(region), box)

func _toggle_tools() -> void:
	state.run.tools_folded = not state.run.tools_folded
	hint.dismiss()
	pull_arrow.flip_v = not state.run.tools_folded
	MintAudio.play_sfx("ui_back" if state.run.tools_folded else "ui_select")
	if slide: slide.kill()
	var target := 0.0 if state.run.tools_folded else 1.0
	# Reversing mid-stroke starts from the actual position. Only exposed wood
	# captures input; moving pockets cannot consume a click.
	var duration := maxf(0.08, absf(target - openness) * (0.18 if target == 0 else 0.25))
	slide = create_tween()
	slide.tween_method(_slide_to, openness, target, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_slide_to(openness)

func _slide_to(amount: float) -> void:
	openness = amount
	var exposed := roundf((drawer.size.y - 4.0) * amount)
	bag_backdrop.position = Vector2(-BAG_WIDTH, -BAG_BASE - exposed)
	bag_backdrop.size = Vector2(BAG_WIDTH, BAG_BASE + exposed)
	drawer_clip.size = Vector2(BAG_WIDTH, exposed + 4.0)
	drawer.visible = exposed > 0
	bag_scroll.mouse_behavior_recursive = (Control.MOUSE_BEHAVIOR_ENABLED if amount == 1.0 and not state.run.tools_folded
		else Control.MOUSE_BEHAVIOR_DISABLED)

func _build_seed_frame(rack_back: Control) -> void:
	var well := Kit.plate(self, "rack", SEED_FACE)
	well.stretch_mode = TextureRect.STRETCH_SCALE
	well.size.y *= SEED_RACK_DEPTH
	var lip := Kit.plate(rack_back, "rack_lip", SEED_FACE + Vector2(0, well.size.y))
	lip.stretch_mode = TextureRect.STRETCH_SCALE
	lip.size.y *= SEED_RACK_DEPTH

func _build_sun() -> void:
	Kit.plate(self, "sun", SUN_FACE)
	sun_icon = _add_icon(SUN_ICON, Rect2(SUN_CENTER - Vector2(13, 13), Vector2(26, 26)))
	sun_icon.pivot_offset = sun_icon.size * 0.5
	sun = MintBattleMaterials.label(self, Rect2(SUN_FACE + Vector2(9, 41), Vector2(66, 25)),
		19, Color("#fff9cb"), HORIZONTAL_ALIGNMENT_CENTER)
	sun.add_theme_constant_override("outline_size", 2)
	sun_delta_fx.name = "BattleSunDeltas"
	sun_delta_fx.rise = 7.0
	sun_delta_fx.points = 14
	sun_delta_fx.max_width = 45.0
	sun_delta_fx.lanes = [Vector2.ZERO, Vector2(0, -16), Vector2(0, 43)]
	add_child(sun_delta_fx)
	state.sun_changed.connect(_sun_delta)

func _build_pause() -> void:
	pause_button = Button.new()
	pause_button.position = PAUSE_FACE
	pause_button.size = Vector2(76, 40)
	pause_button.name = "PauseButton"
	MintBattleMaterials.bare(pause_button)
	add_child(pause_button)
	hint.watch(pause_button, func() -> String: return "暂停游戏 · Esc\n滑过阳光拾取 · 右键取消 · 1～6 道具 · Q 铲子 · Tab 倍速",
		MintHoverNote.Edge.TOP_RAIL)
	var plate := Kit.plate(pause_button, "pause", Vector2.ZERO)
	plate.stretch_mode = TextureRect.STRETCH_SCALE
	plate.size = pause_button.size
	pause_button.mouse_entered.connect(func() -> void: plate.modulate = Color(1.18, 1.16, 1.04))
	pause_button.mouse_exited.connect(func() -> void: plate.modulate = Color.WHITE)
	# The pause glyph and divider occupy the left 28px of the plate.
	var caption := MintBattleMaterials.label(pause_button, Rect2(28, 0, 42, 38),
		16, Color("#fff1c8"), HORIZONTAL_ALIGNMENT_CENTER)
	caption.add_theme_constant_override("outline_size", 2)
	caption.text = "暂停"
	pause_button.pressed.connect(help_requested.emit)

func _build_speed() -> void:
	speed_button = Button.new()
	speed_button.name = "SpeedButton"
	speed_button.position = PAUSE_FACE + Vector2(0, pause_button.size.y + 2)
	speed_button.size = Vector2(76, 22)
	speed_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	MintBattleMaterials.bare(speed_button)
	add_child(speed_button)
	speed_panel = Panel.new()
	speed_panel.size = speed_button.size
	speed_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = Color("#2e2620e8")
	box.border_color = Color("#b37c42")
	box.set_border_width_all(2)
	box.set_corner_radius_all(8)
	box.shadow_color = Color("#18100a99")
	box.shadow_size = 2
	speed_panel.add_theme_stylebox_override("panel", box)
	speed_button.add_child(speed_panel)
	speed_label = MintBattleMaterials.label(speed_button, Rect2(Vector2.ZERO, speed_button.size), 14, Color("#fff2cc"), HORIZONTAL_ALIGNMENT_CENTER)
	speed_label.add_theme_constant_override("outline_size", 2)
	speed_button.mouse_entered.connect(func() -> void: speed_panel.modulate = Color(1.16, 1.14, 1.04))
	speed_button.mouse_exited.connect(func() -> void: speed_panel.modulate = Color.WHITE)
	speed_button.pressed.connect(speed_cycled.emit)
	hint.watch(speed_button, func() -> String: return "战斗倍速 · 点击或按 Tab 切换 1× / 1.5× / 2×", MintHoverNote.Edge.TOP_RAIL)
	set_speed_display(state.run.battle_speed if state != null and state.run != null else 1.0)

func set_speed_display(speed: float) -> void:
	if not is_instance_valid(speed_label): return
	var tag := "1×" if is_equal_approx(speed, 1.0) else ("1.5×" if is_equal_approx(speed, 1.5) else "2×")
	speed_label.text = ("» " if speed > 1.0 else "▸ ") + tag
	var fast := speed > 1.0
	speed_label.add_theme_color_override("font_color", Color("#ffe07d") if fast else Color("#fff2cc"))
	if is_instance_valid(speed_panel):
		var sb := speed_panel.get_theme_stylebox("panel") as StyleBoxFlat
		if sb != null:
			sb.bg_color = Color("#3f2e18f0") if fast else Color("#2e2620e8")
			sb.border_color = Color("#f0ba56") if fast else Color("#b37c42")

func _scroll(box: Rect2, parent: Control = null) -> ScrollContainer:
	var strip := ScrollContainer.new()
	strip.position = box.position
	strip.size = box.size
	strip.mouse_filter = Control.MOUSE_FILTER_PASS
	strip.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	strip.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	strip.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
				strip.scroll_horizontal += 58 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -58)
	(parent if parent != null else self).add_child(strip)
	return strip

func _build_clock() -> void:
	boss_readout = not state.waves.boss_kind.is_empty()
	var face := Kit.plate(self, "boss" if (boss_readout or state.endless) else "time", CLOCK_FACE)
	face.stretch_mode = TextureRect.STRETCH_SCALE
	face.size.y = CLOCK_HEIGHT
	stage = MintBattleMaterials.label(self, Rect2(CLOCK_FACE + Vector2(14, 8), Vector2(88, 28)), 16,
		Color("#ffe5b6") if (boss_readout or state.endless) else Color("#eaf3c9"), HORIZONTAL_ALIGNMENT_CENTER)
	clock = MintBattleMaterials.label(self, Rect2(CLOCK_FACE + Vector2(116, 7), Vector2(79, 30)), 22,
		Color("#fff2d2"), HORIZONTAL_ALIGNMENT_CENTER)
	stage.add_theme_constant_override("outline_size", 2)
	clock.add_theme_constant_override("outline_size", 2)
	if state.endless:
		stage.text = "无尽守夜"
		return
	if not boss_readout:
		stage.text = "第 %02d 关" % state.run.level
		return
	var boss_name: String = BOSS_NAMES[state.waves.boss_kind]
	stage.text = "%s · %02d关" % [boss_name, state.run.level]
	stage.mouse_filter = Control.MOUSE_FILTER_PASS
	hint.watch(stage, _boss_detail.bind(state.run.level, state.waves.boss_kind), MintHoverNote.Edge.TOP_RAIL)

func _build_boss_forecast(rack_back: Control) -> void:
	# On the boss stage itself the existing boss clock already identifies the encounter.
	if boss_readout or state.endless: return
	var upcoming := 0
	for milestone: int in state.t.BOSS_LEVELS:
		if milestone > state.run.level and (upcoming == 0 or milestone < upcoming):
			upcoming = milestone
	if upcoming == 0: return
	var kind := state.run.boss_for_level(upcoming)
	if not BOSS_TIPS.has(kind): return
	forecast = Control.new()
	forecast.name = "NextBossForecast"
	forecast.position = FORECAST_BOX.position
	forecast.size = FORECAST_BOX.size
	forecast.mouse_filter = Control.MOUSE_FILTER_PASS
	# Share the rack lip's lawn plane and widescreen offset. Actors pass in
	# front of the plaque; the clock and the hover note stay on the HUD.
	rack_back.add_child(forecast)
	forecast_visual = forecast
	MintBattleMaterials.picture(forecast, FORECAST_SIGN, Rect2(0, -14, 207, 44))
	var label := MintBattleMaterials.label(forecast, Rect2(12, 0, 183, 26), 15, Color("#f7dfae"), HORIZONTAL_ALIGNMENT_CENTER)
	label.add_theme_constant_override("outline_size", 2)
	label.name = "NextBossName"
	label.text = boss_headline(upcoming, kind)
	forecast.mouse_entered.connect(func() -> void: label.modulate = Color(1.1, 1.09, 1.05))
	forecast.mouse_exited.connect(func() -> void: label.modulate = Color.WHITE)
	hint.watch(forecast, _boss_detail.bind(upcoming, kind), MintHoverNote.Edge.TOP_RAIL)



static func boss_headline(level: int, kind: String) -> String:
	return BOSS_BRIEFING.headline(level, kind)

func _boss_detail(level: int, kind: String) -> String:
	return boss_headline(level, kind) + "\n" + BOSS_TIPS[kind]

func _build_track() -> void:
	# Both faces have this channel carved into their own artwork.
	track_fill = Panel.new()
	track_fill.position = wave_track.position
	track_fill.size = Vector2(0, wave_track.size.y)
	track_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shell := StyleBoxFlat.new()
	shell.bg_color = Color("#edb774") if (boss_readout or state.endless) else Color("#b4c777")
	shell.set_corner_radius_all(3)
	track_fill.add_theme_stylebox_override("panel", shell)
	add_child(track_fill)
	if state.endless: return
	var waves := 2 if boss_readout else 1
	for i in waves:
		var number := i + 1
		var seconds: int = state.waves.wave_settings(number).start_seconds
		var x := wave_track.position.x + wave_track.size.x * seconds * 1000.0 / state.waves.duration_ms
		var flag: TextureRect
		if boss_readout:
			flag = _add_icon(BOSS_PIN, Rect2(x - 10, wave_track.position.y - 8, 20, 20))
			var order := MintBattleMaterials.label(flag, Rect2(1, 0, 18, 16), 12, Color("#ffedc1"), HORIZONTAL_ALIGNMENT_CENTER)
			order.add_theme_constant_override("outline_size", 1)
			order.text = str(number)
			hint.watch(flag, _boss_wave_hint.bind(number, seconds), MintHoverNote.Edge.TOP_RAIL)
		else:
			flag = _add_icon(FLAG, Rect2(x - 5, wave_track.position.y - 9, 14, 18))
			var label := "第 %d 波 · %d 秒" % [number, seconds]
			hint.watch(flag, func() -> String: return label, MintHoverNote.Edge.TOP_RAIL)
		flag.modulate = Color("#aeb086")
		flag.mouse_filter = Control.MOUSE_FILTER_PASS
		flags.append(flag)

func _boss_wave_hint(number: int, seconds: int) -> String:
	return "第 %d 波 · %d 秒\n%s" % [number, seconds,
		["尚未集结", "即将进攻", "正在进攻", "该波次停止出怪"][_boss_wave_phase(number)]]

func _boss_wave_phase(number: int) -> int:
	if number in state.waves.completed_waves or state.waves.finished: return 3
	if number in state.waves.started_waves: return 2
	if number in state.waves.warned_waves: return 1
	return 0

func apply_widescreen(viewport_w: float, shift_x: float) -> void:
	position.x = shift_x
	# Keep pause button and vertical tool bag pinned to the far right edge in widescreen.
	if is_instance_valid(pause_button):
		pause_button.position.x = viewport_w - 85.0 - shift_x
	if is_instance_valid(speed_button):
		speed_button.position.x = viewport_w - 85.0 - shift_x
	if is_instance_valid(bag_group):
		bag_group.position = BAG_CORNER + Vector2(viewport_w - 1000.0 - shift_x, get_viewport_rect().size.y - 600.0)
	if is_instance_valid(wallet):
		wallet.position = bag_group.position + Vector2(-WALLET_OFFSET, 2)

func _add_icon(image: Texture2D, box: Rect2) -> TextureRect:
	return MintBattleMaterials.picture(self, image, box)

const FATE_MARK := preload("res://assets/ui/fate_seed_question.svg")

func _refresh_looks() -> void:
	last_card_passives = state.run.passives.duplicate()
	for key: String in cards:
		var card: MintBattleSeed = cards[key]
		if state.is_fate():
			card.figure.texture = FATE_MARK
			card.ready_finish = null
		else:
			card.figure.texture = MintSeedLooks.texture(key, state.run)
			card.ready_finish = MintSeedLooks.display_finish(key, state.run, card.figure.texture)

# Placement is emitted after the game has committed the real deadline.
# The duration of a future use can change when a full column is broken.
func _stamp_window(id: String) -> void:
	# Fate rings use the fixed span because plant ID need not be the spent slot.
	if not state.is_fate() and cards.has(id):
		mask_windows[id] = state.remaining_cooldown(id)

func _mask_span(key: String, left: float) -> float:
	if left <= 0.0:
		mask_windows.erase(key)
		return 0.0
	if not mask_windows.has(key):
		# Restored runs store the deadline, not the original duration. Estimate
		# once on first draw; never recalculate the span during this cooldown.
		mask_windows[key] = maxf(left, state.card_cooldown(key))
	return mask_windows[key]

func _seed_hint(key: String) -> String:
	if state.is_fate():
		return "命运种子 · %d 阳光\n种下后，从本局选定的植物中随机出现一株。" % state.card_cost(key)
	var headline := "%s · %d 阳光" % [state.run.catalog.plants[key].name, state.card_cost(key)]
	var extra := MintSeedLooks.tooltip(key, state.run)
	return headline if extra.is_empty() else headline + "\n" + extra

func show_seed_lock() -> void:
	last_stand_until = state.now + 1200.0

func update_readout(delta: float, selected: String, selected_item: String, digging: bool, blocked: bool) -> void:
	if (blocked or state.done) and hint.source != null: hint.dismiss()
	if last_card_passives != state.run.passives: _refresh_looks()
	var locked := state.last_stand_active()
	if locked and hint.source is MintBattleSeed: hint.dismiss()
	var show_lock := state.now < last_stand_until
	if state.sun != last_sun:
		_pulse(sun, Color("#fffaca"), Color("#fff1b2"))
		last_sun = state.sun
	if not blocked:
		shown_sun = move_toward(shown_sun, state.sun, maxf(90.0, absf(shown_sun - state.sun) * 9.0) * delta)
	var amount := str(roundi(shown_sun))
	Kit.count_text(sun, amount, 19)
	var pulse := 1.0 - smoothstep(0.0, 185.0, state.now - sun_at)
	sun_icon.scale = Vector2.ONE * (1.0 + 0.16 * pulse)
	sun_icon.rotation = 0.18 * pulse
	wallet.present(state.run.coins, state.now, state.done)
	var remaining := state.waves.remaining_seconds()
	var enemies := 0
	if not state.endless and remaining == 0 and state.waves.finished and not state.done:
		for z: MintZombie in state.zombies:
			if z.life > 0.0 and not z.hypnotized: enemies += 1
	if counting_enemies != (enemies > 0):
		counting_enemies = enemies > 0
		clock.add_theme_font_size_override("font_size", 18 if counting_enemies else 22)
	clock.text = (("剩 %d 只" if enemies < 100 else "剩%d只") % enemies if counting_enemies
			else "%02d:%02d" % [floori(remaining / 60.0), remaining % 60])
	var share := minf(1.0, state.now / state.waves.duration_ms)
	track_fill.size.x = wave_track.size.x * share
	track_fill.modulate = Color("#fadb8f") if share >= 0.90 and not boss_readout else Color.WHITE
	for i in flags.size():
		var flag := flags[i]
		if boss_readout:
			var phase := _boss_wave_phase(i + 1)
			var flare := 0.5 + 0.5 * sin(state.now * 0.009) if phase == 1 else 0.0
			flag.modulate = [Color("#baa38a"), Color("#e0ae80").lerp(Color("#fff6bf"), flare),
				Color("#ffe5a3"), Color("#bacba0")][phase]
			if flag.get_meta("wave_phase", -1) != phase:
				flag.set_meta("wave_phase", phase)
				hint.refresh(flag)
		else:
			flag.modulate = Color("#ffe7a4") if i + 1 in state.waves.started_waves else (
				Color("#ffc582") if i + 1 in state.waves.warned_waves else Color("#aeb086"))
	var waiting := maxf(0.0, state.shovel_until - state.now)
	shovel.disabled = waiting > 0.0 or blocked or state.done
	bag_toggle.disabled = blocked or state.done
	bag_toggle.modulate = Color("#ada58d") if bag_toggle.disabled else (Color(1.18, 1.14, 1.06) if bag_toggle.is_hovered() else Color.WHITE)
	pull_arrow.position.y = 10.0 if bag_toggle.is_pressed() else 8.0
	shovel_texture.rotation = -0.16 if digging else (-0.06 if shovel.is_hovered() else 0.0)
	shovel_texture.scale = Vector2.ONE * (1.10 if digging else (1.04 if shovel.is_hovered() else 1.0))
	shovel_texture.modulate = Color("#8c8871") if shovel.disabled else (
		Color("#fff5ae") if digging or shovel.is_hovered() else Color.WHITE)
	shovel_cooldown.text = str(ceili(waiting / 1000.0)) if waiting > 0.0 else ""
	for key: String in cards:
		var card: MintBattleSeed = cards[key]
		if card.hot: show_lock = true
		var cost := state.card_cost(key)
		var can_pick := state.can_select(key)
		var left := state.remaining_cooldown(key)
		card.present(cost, left, _mask_span(key, left), state.sun >= cost or can_pick,
			can_pick or selected_item.begins_with("watering_can|"), selected == key, blocked or state.done)
	last_stand_note.visible = locked and show_lock and not (blocked or state.done) and notice.text.is_empty()
	if last_stand_note.visible:
		var bonus := roundi(float(state.run.passive_value("last_stand")) * 100.0)
		last_stand_note.text = "背水一战 · 最后一波禁种 · 发射类攻速 +%d%%" % bonus
	_update_bag(selected_item, blocked or state.done)
	if notice_plate != null:
		var has_notice := not notice.text.is_empty()
		notice_plate.visible = has_notice
		if has_notice:
			var font := notice.get_theme_font("font")
			var text_w := font.get_string_size(notice.text, HORIZONTAL_ALIGNMENT_CENTER, -1, notice.get_theme_font_size("font_size")).x
			var plate_w := clampf(text_w + 30.0, 96.0, notice.size.x + 18.0)
			notice_plate.position = Vector2(notice.position.x + (notice.size.x - plate_w) * 0.5, notice.position.y - 1.0)
			notice_plate.size = Vector2(plate_w, notice.size.y + 2.0)

func _update_bag(selected_item: String, blocked: bool) -> void:
	var keys := state.run.active_items.keys()
	var capacity := maxi(state.run.item_slot_count(), keys.size())
	if keys != tool_keys or bag_slots.size() != capacity:
		_rebuild_bag(keys, capacity)
	var item_left := MintItems.remaining_cooldown(state)
	for i in mini(tool_keys.size(), bag_slots.size()):
		var key: String = tool_keys[i]
		var quantity: int = state.run.active_items[key]
		var slot: MintTacticalSlot = bag_slots[i]
		if slot.previous_qty != quantity: hint.refresh(slot)
		slot.present(key == selected_item, blocked, quantity, item_left)

func _rebuild_bag(keys: Array, capacity: int) -> void:
	for slot in bag_slots:
		bag.remove_child(slot)
		slot.queue_free()
	bag_slots.clear()
	var slot_height := BAG_STEP * mini(capacity, 6) - 2.0
	drawer.size = Vector2(BAG_WIDTH, slot_height + 20.0)
	bag_scroll.size = Vector2(MintTacticalSlot.EXTENT.x, slot_height)
	_slide_to(openness)
	tool_keys = keys
	for i in capacity:
		var slot := MintTacticalSlot.new()
		var key: String = keys[i] if i < keys.size() else ""
		slot.build(key)
		bag.add_child(slot)
		bag_slots.append(slot)
		if key.is_empty():
			hint.watch(slot, func() -> String: return "空余道具槽", MintHoverNote.Edge.RIGHT_RAIL)
			continue
		var id := key.get_slice("|", 0)
		var rarity := key.get_slice("|", 1)
		var definition: Dictionary = state.run.catalog.items[id]
		hint.watch(slot, func() -> String:
			var quantity: int = state.run.active_items.get(key, 0)
			var title := "%s · %s %s" % [MintGardenFinish.RANK[rarity], definition.name, PocketLabel.amount(quantity)]
			return "%s\n%s" % [title,
				state.run.catalog.description(definition, rarity)], MintHoverNote.Edge.RIGHT_RAIL)
		slot.pressed.connect(item_chosen.emit.bind(i))

# These actual surfaces sit over the playable canvas. The transparent lower
# part of the canvas remains interactive, but the wood never consumes a tool.
func preview_obstacles() -> Array[Rect2]:
	var plates: Array[Rect2] = [bag_backdrop.get_global_rect(), wallet.base.get_global_rect()]
	if is_instance_valid(forecast): plates.append(forecast.get_global_rect())
	if is_instance_valid(speed_button): plates.append(speed_button.get_global_rect())

	if wallet.panel.visible: plates.append(wallet.panel.get_global_rect())
	return plates

func settle_sun_token() -> void:
	var radius := Vector2(15, 15)
	var token := _add_icon(SUN_ICON, Rect2(SUN_CENTER - radius, radius * 2.0))
	token.z_index = -1
	token.pivot_offset = radius
	var motion := token.create_tween()
	motion.tween_method(func(fraction: float) -> void:
		var dock := wallet.get_transform() * COIN_CENTER
		token.position = SUN_CENTER.bezier_interpolate(SUN_CENTER + Vector2(120, 78),
			dock + Vector2(-95, -84), dock, fraction) - radius
		token.scale = Vector2.ONE * lerpf(1.0, 0.56, fraction)
		token.modulate.a = 1.0 - smoothstep(0.76, 1.0, fraction), 0.0, 1.0, 0.15)
	await motion.finished
	token.queue_free()

func _pulse(label: Label, tint: Color, settle: Color) -> void:
	label.modulate = tint
	label.create_tween().tween_property(label, "modulate", settle, 0.28)

func insufficient() -> void:
	_pulse(sun, Color("#ff866f"), Color.WHITE)

func credit(kind: String, amount: int, origin: Vector2 = Vector2.ZERO) -> void:
	if kind == "coin":
		wallet.credit(amount, origin, state.now)

func _sun_delta(amount: int) -> void:
	if amount > 0: sun_at = state.now
	sun_delta_fx.rise = -14.0
	sun_delta_fx.lanes = [Vector2.ZERO, Vector2(28, 14), Vector2(-24, 14)]
	sun_delta_fx.burst(amount, SUN_FACE + Vector2(46.0, 90.0), CurrencyDelta.SUN)


func tool_used(id: String) -> void:
	var index := tool_keys.find(id)
	if index < 0: return
	var box := bag_slots[index].emblem.get_global_rect() if openness == 1.0 else bag_toggle.get_global_rect()
	var icon := _add_icon(MintMaterials.compact_emblem("item", id.get_slice("|", 0)), Rect2(get_global_transform().affine_inverse() * box.get_center() - Vector2(12, 12), Vector2(24, 24)))
	var easing := icon.create_tween().set_parallel(true)
	easing.tween_property(icon, "position:y", icon.position.y - 18.0, 0.27).set_trans(Tween.TRANS_QUAD)
	easing.tween_property(icon, "modulate:a", 0.0, 0.27)
	easing.chain().tween_callback(icon.queue_free)
