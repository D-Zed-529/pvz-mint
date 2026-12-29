extends Control
class_name MintBackyardTitle

const FRESH := "res://assets/ui/backyard_afterglow.jpg"
const LEGACY := preload("res://assets/ui/title_garden_no_mouth.png")
var audio_modal: Control
var closing := false

static func mural() -> Texture2D:
	if ResourceLoader.exists(FRESH):
		var picture := load(FRESH) as Texture2D
		if picture != null: return picture
	return LEGACY

func _ready() -> void:
	$Backdrop.texture = mural()
	var version: String = ProjectSettings.get_setting("application/config/version")
	$Build.text = "薄荷版  /  v%s" % version
	MintGardenFinish.primary($Stack/Play)
	MintGardenFinish.secondary($Stack/Continue)
	MintGardenFinish.secondary($Stack/Display)
	MintGardenFinish.secondary($Stack/Settings)
	MintGardenFinish.secondary($Stack/Quit)
	for button in [$Stack/Play, $Stack/Continue, $Stack/Display, $Stack/Settings, $Stack/Quit]:
		MintGardenFinish.focus_ring(button)
	_sync_display_caption()
	preload("res://scripts/ui/yard_finish.gd").bind_title(self)
	MintAudio.play_bgm("title")
	$Stack/Display.pressed.connect(_toggle_display)
	$Stack/Settings.pressed.connect(_toggle_settings)
	$Stack/Quit.pressed.connect(_close_game.bind(true))
	$Stack/Play.pressed.connect(_open_campaign)
	$Stack/Continue.pressed.connect(_open_campaign)
	var args := OS.get_cmdline_user_args()
	for index in args.size():
		if args[index] == "--capture-title" and index + 1 < args.size():
			_capture(args[index + 1])

func _close_game(with_cue: bool) -> void:
	if closing: return
	closing = true
	process_mode = Node.PROCESS_MODE_DISABLED
	var tree := get_tree()
	if with_cue: MintAudio.play_sfx("ui_back")
	MintAudio.stop_bgm(0.08)
	MintAudio.stop_ambient(0.08)
	await tree.create_timer(0.10, true, false, true).timeout
	await MintAudio.release_players(tree)
	tree.quit()

func _open_campaign() -> void:
	MintAudio.play_sfx("ui_click")
	var next_scene := load("res://scenes/campaign.tscn").instantiate() as MintCampaignView
	next_scene.entry_mode = "yards"
	var tree := get_tree()
	tree.root.add_child(next_scene)
	tree.current_scene = next_scene
	queue_free()

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_F11: _toggle_display()
			KEY_ESCAPE:
				if is_instance_valid(audio_modal): _close_settings()
				else: _close_game(false)

func _toggle_settings() -> void:
	MintAudio.play_sfx("ui_click")
	if is_instance_valid(audio_modal):
		_close_settings()
		return
	audio_modal = Control.new()
	audio_modal.name = "TitleAudioModal"
	audio_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(audio_modal)
	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.08, 0.06, 0.68)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_close_settings())
	audio_modal.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	audio_modal.add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(416, 0)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	var box := StyleBoxFlat.new()
	box.bg_color = Color("#1b291ff4")
	box.border_color = Color("#deb974d4")
	box.set_border_width_all(2)
	box.set_corner_radius_all(12)
	box.set_content_margin(SIDE_LEFT, 26)
	box.set_content_margin(SIDE_RIGHT, 26)
	box.set_content_margin(SIDE_TOP, 20)
	box.set_content_margin(SIDE_BOTTOM, 20)
	card.add_theme_stylebox_override("panel", box)
	center.add_child(card)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	card.add_child(vbox)
	var heading := Label.new()
	heading.text = "音量设置"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	MintGardenText.copy(heading, 24, Color("#fff0c6"))
	heading.add_theme_color_override("font_outline_color", Color("#141e15"))
	heading.add_theme_constant_override("outline_size", 3)
	vbox.add_child(heading)
	var knob := MintPausePage._brass_knob(false)
	var knob_hi := MintPausePage._brass_knob(true)
	for entry: Array in [["音乐", true], ["音效", false]]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		vbox.add_child(row)
		var is_music: bool = entry[1]
		var mute_btn := Button.new()
		mute_btn.text = String(entry[0])
		mute_btn.custom_minimum_size = Vector2(74, 30)
		mute_btn.tooltip_text = "点击静音或恢复" + String(entry[0])
		mute_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mute_btn.add_theme_font_size_override("font_size", 14)
		mute_btn.add_theme_color_override("font_outline_color", Color("#1e1a12"))
		mute_btn.add_theme_constant_override("outline_size", 1)
		row.add_child(mute_btn)
		var slider := HSlider.new()
		slider.min_value = 0.0
		slider.max_value = 100.0
		slider.step = 1.0
		slider.custom_minimum_size = Vector2(198, 22)
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		slider.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		MintPausePage._style_audio_slider(slider, knob, knob_hi)
		var val_lbl := Label.new()
		val_lbl.custom_minimum_size = Vector2(52, 24)
		val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		val_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		MintGardenText.copy(val_lbl, 14, Color("#e9cd8b"))
		var refresh := func() -> void:
			var muted := MintAudio.is_music_muted() if is_music else MintAudio.is_sfx_muted()
			var vol := MintAudio.get_music_volume() if is_music else MintAudio.get_sfx_volume()
			slider.set_value_no_signal(roundf(vol * 100.0))
			val_lbl.text = "静音" if muted else "%d%%" % roundi(vol * 100.0)
			val_lbl.add_theme_color_override("font_color", Color("#b4ba9c") if muted else Color("#e9cd8b"))
			slider.modulate = Color(0.68, 0.66, 0.58, 0.72) if muted else Color.WHITE
			MintPausePage._style_mute_pill(mute_btn, muted)
		slider.value_changed.connect(func(v: float) -> void:
			if is_music: MintAudio.apply_music_volume(v / 100.0, false)
			else: MintAudio.apply_sfx_volume(v / 100.0, false)
			refresh.call())
		slider.drag_ended.connect(func(_changed: bool) -> void:
			if is_music: MintAudio.apply_music_volume(slider.value / 100.0, true)
			else:
				MintAudio.apply_sfx_volume(slider.value / 100.0, true)
				MintAudio.play_sfx("ui_click")
			refresh.call())
		mute_btn.pressed.connect(func() -> void:
			if is_music: MintAudio.flip_music_mute()
			else: MintAudio.flip_sfx_mute()
			MintAudio.play_sfx("ui_click")
			refresh.call())
		row.add_child(slider)
		row.add_child(val_lbl)
		refresh.call()
	var close_btn := Button.new()
	close_btn.text = "完成"
	close_btn.custom_minimum_size = Vector2(148, 38)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	MintGardenFinish.primary(close_btn)
	MintGardenFinish.focus_ring(close_btn)
	close_btn.pressed.connect(_close_settings)
	vbox.add_child(close_btn)

func _close_settings() -> void:
	MintAudio.play_sfx("ui_back")
	if is_instance_valid(audio_modal):
		audio_modal.queue_free()
	audio_modal = null

func _toggle_display() -> void:
	MintAudio.play_sfx("ui_click")
	var window := get_window()
	window.mode = Window.MODE_WINDOWED if window.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
	_sync_display_caption()

func _sync_display_caption() -> void:
	$Stack/Display.text = ("窗口模式" if get_window().mode == Window.MODE_FULLSCREEN else "全屏模式") + "  F11"

func _capture(path: String) -> void:
	await RenderingServer.frame_post_draw
	var result := get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit(result)
