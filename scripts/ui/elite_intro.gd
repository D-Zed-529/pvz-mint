extends Control
## Shared garden notice for elite conditions and boss challenges.
signal accepted

const ELITE := preload("res://scripts/campaign/elite_levels.gd")
const PANEL := preload("res://assets/ui/elite_notice_frame.svg")
const BOSS_BRIEFING := preload("res://scripts/campaign/boss_briefing.gd")
const BOSS_PANEL := preload("res://assets/ui/boss_notice_frame.svg")
const BOSS_ART_PATHS := {
	"gargantuar": "res://assets/ui/boss_notice_giant.svg",
	"writer": "res://assets/ui/boss_notice_writer.svg",
	"miner": "res://assets/ui/boss_notice_miner.svg",
	"dancer": "res://assets/ui/boss_notice_dancer.svg",
	"winged": "res://assets/ui/boss_notice_winged.svg",
}
const CONFIRM_ART := {
	"normal": preload("res://assets/ui/elite_confirm_normal.svg"),
	"hover": preload("res://assets/ui/elite_confirm_hover.svg"),
	"pressed": preload("res://assets/ui/elite_confirm_pressed.svg"),
	"hover_pressed": preload("res://assets/ui/elite_confirm_pressed.svg"),
	"disabled": preload("res://assets/ui/elite_confirm_disabled.svg"),
	"focus": preload("res://assets/ui/elite_confirm_focus.svg"),
}
const WALNUT_NOTICE := preload("res://assets/ui/elite_walnut_notice.svg")
const CONDITION_ART := {
	"chaos": preload("res://assets/ui/elite_notice_chaos.svg"),
	"dog_pack": preload("res://assets/ui/elite_notice_dog_pack.svg"),
	"overcast": preload("res://assets/ui/elite_notice_overcast.svg"),
}

var elite_id: String
var sunflower_rate := 1.0
var boss_id: String
var hover_title: String
var hover_body: String
var stage_number: int
var _last_ox := 0.0
var _note_ref: SideNote

class SideNote extends MintHoverNote:
	var x_offset := 0.0
	func _present() -> void:
		super()
		# Keep the condition, confirmation, and level label readable on hover.
		if visible: position = Vector2(649.0 + x_offset, 298.0 - size.y * 0.5)

class BossEdgeDrips extends Node2D:
	## Scene-local ink pass. The liquid runs over an illustrated metal surface and
	## the one detached drop leaves a mark on the lower frame. No replay/reset.
	const SPILL := preload("res://assets/ui/boss_notice_spill.svg")
	const SPILL_MASK := preload("res://assets/ui/boss_notice_spill.gdshader")
	const SOURCE := Vector2(54.0, 144.0)
	const LAND_Y := 252.0
	const RELEASE := 1.43
	const CONTACT := 2.15
	const STOP := 2.39
	var _age := 0.0
	var _mask: ShaderMaterial

	func _ready() -> void:
		var wash := TextureRect.new()
		wash.texture = SPILL
		wash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		wash.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		wash.size = Vector2(510, 286)
		wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_mask = ShaderMaterial.new()
		_mask.shader = SPILL_MASK
		wash.material = _mask
		add_child(wash)

	func _process(delta: float) -> void:
		_age = minf(STOP, _age + delta)
		var left := clampf((_age - 0.07) / 1.63, 0.0, 1.0)
		var right := clampf((_age - 0.37) / 1.04, 0.0, 1.0)
		_mask.set_shader_parameter("left_extent", lerpf(49.0, 187.0, pow(left, 1.24)))
		_mask.set_shader_parameter("right_extent", lerpf(104.0, 181.0, pow(right, 1.42)))
		queue_redraw()
		if _age >= STOP:
			set_process(false)

	func _draw() -> void:
		if _age < 1.03:
			return
		if _age < CONTACT:
			var free_time := clampf((_age - RELEASE) / (CONTACT - RELEASE), 0.0, 1.0)
			var elongation := smoothstep(1.03, RELEASE, _age)
			var fall := (LAND_Y - SOURCE.y) * free_time * (0.08 + 0.92 * free_time)
			var bullet := SOURCE + Vector2(-1.7 * free_time, fall)
			_drop(bullet, elongation, free_time)
		else:
			var settled := smoothstep(CONTACT, STOP, _age)
			_deposit(Vector2(SOURCE.x - 1.7, LAND_Y), settled)

	func _drop(at: Vector2, growth: float, flight: float) -> void:
		var stain := PackedVector2Array([Vector2(0, -3.5), Vector2(0.9, -1.7), Vector2(1.76, 0.12), Vector2(1.58, 1.8), Vector2(0.49, 2.61), Vector2(-0.82, 2.5), Vector2(-1.77, 1.56), Vector2(-1.68, 0.0), Vector2(-0.66, -1.72)])
		var squish := Vector2(lerpf(0.56, 1.08, growth), lerpf(0.65, 1.28, growth) + 0.36 * flight)
		for i in stain.size():
			stain[i] = at + stain[i] * squish
		draw_colored_polygon(stain, Color("#7d222a"))
		stain.append(stain[0])
		draw_polyline(stain, Color("#3d1118"), 0.72, true)
		draw_line(at + Vector2(-0.47, -1.19) * squish, at + Vector2(-1.04, 0.32) * squish, Color("#bb6152"), 0.67, true)

	func _deposit(at: Vector2, growth: float) -> void:
		var pigment := PackedVector2Array([Vector2(-6, 0.1), Vector2(-3.4, -0.25), Vector2(-1.05, -1.71), Vector2(0.03, -0.87), Vector2(2.45, -1.3), Vector2(3.79, -0.25), Vector2(5.62, 0.15), Vector2(4.19, 0.92), Vector2(1.17, 1.7), Vector2(-2.13, 1.58), Vector2(-4.25, 1.0)])
		for i in pigment.size():
			pigment[i] = at + pigment[i] * Vector2(lerpf(0.30, 1.0, growth), 1.0)
		draw_colored_polygon(pigment, Color("#441820"))
		draw_line(at + Vector2(-1.6, 0.17), at + Vector2(2.13, -0.16), Color("#803139"), 1.0, true)

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	var frame := TextureRect.new()
	frame.name = "BossIronFrame" if not boss_id.is_empty() else "DuskGardenFrame"
	frame.texture = BOSS_PANEL if not boss_id.is_empty() else PANEL
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	frame.position = Vector2(245, 161)
	frame.size = Vector2(510, 286)
	frame.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(frame)
	if not boss_id.is_empty():
		var edge_drips := BossEdgeDrips.new()
		edge_drips.name = "BossEdgeDrips"
		edge_drips.position = frame.position
		add_child(edge_drips)

	var heading := ("第 %02d 关 Boss 挑战" if not boss_id.is_empty() else "第 %02d 关   ·   精英挑战") % stage_number
	var brow := _label(self, Rect2(281, 188, 438, 35), heading, 19, Color("#edcfb7") if not boss_id.is_empty() else Color("#dfcca4"))
	brow.name = "Milestone"
	brow.add_theme_color_override("font_shadow_color", Color("#172420"))
	brow.add_theme_constant_override("shadow_offset_y", 1)

	var badge := Control.new()
	badge.name = "Condition"
	badge.position = Vector2(340, 226)
	badge.size = Vector2(320, 91)
	badge.mouse_filter = MOUSE_FILTER_STOP
	badge.mouse_default_cursor_shape = CURSOR_HELP
	add_child(badge)
	if not boss_id.is_empty() or elite_id != ELITE.MIGRATION:
		_place_art(badge, WALNUT_NOTICE)
	if not boss_id.is_empty():
		var path: String = BOSS_ART_PATHS.get(boss_id, "")
		if not path.is_empty() and ResourceLoader.exists(path, "Texture2D"):
			_place_art(badge, load(path) as Texture2D)
		else:
			_label(badge, Rect2(0, 0, 320, 91), BOSS_BRIEFING.BOSS_NAMES.get(boss_id, "Boss"), 45, Color("#ffa88d"))
		hover_title = BOSS_BRIEFING.headline(stage_number, boss_id)
		hover_body = BOSS_BRIEFING.BOSS_TIPS.get(boss_id, "")
	else:
		if elite_id == ELITE.FATE:
			const FATE_ART := "res://assets/ui/elite_notice_fate.svg"
			if ResourceLoader.exists(FATE_ART, "Texture2D"):
				_place_art(badge, load(FATE_ART) as Texture2D)
			else:
				_label(badge, Rect2(0, 0, 320, 91), ELITE.title(elite_id), 45, ELITE.tint(elite_id))
		elif elite_id == ELITE.MIGRATION:
			const MIGRATION_ART := "res://assets/ui/elite_notice_migration.svg"
			if ResourceLoader.exists(MIGRATION_ART, "Texture2D"):
				_place_art(badge, load(MIGRATION_ART) as Texture2D)
			else:
				_label(badge, Rect2(0, 0, 320, 91), ELITE.title(elite_id), 45, ELITE.tint(elite_id))
		elif elite_id == ELITE.VAULT_PARTY:
			const VAULT_PARTY_ART := "res://assets/ui/elite_notice_vault_party.png"
			if ResourceLoader.exists(VAULT_PARTY_ART, "Texture2D"):
				_place_art(badge, load(VAULT_PARTY_ART) as Texture2D)
			else:
				_label(badge, Rect2(0, 0, 320, 91), ELITE.title(elite_id), 45, ELITE.tint(elite_id))
		elif CONDITION_ART.has(elite_id):
			_place_art(badge, CONDITION_ART[elite_id])
		hover_title = ELITE.title(elite_id)
		hover_body = ELITE.detail(elite_id, stage_number)
		if elite_id == "overcast" and stage_number == 25 and sunflower_rate < 0.5:
			hover_body += "\n叠加瓜子机关枪后，产速为正常的 %d%%。" % roundi(100 * sunflower_rate)

	var hint := "悬停提示牌查看本关规则" if elite_id == ELITE.MIGRATION else "悬停木牌查看本关规则"
	if not boss_id.is_empty():
		hint = BOSS_BRIEFING.BOSS_HINTS.get(boss_id, "Boss 挑战") + "  ·  悬停木牌看详情"
	_label(self, Rect2(283, 318, 434, 25), hint, 15, Color("#d4bd90"))
	var confirm := Button.new()
	confirm.name = "Confirm"
	confirm.text = "确定"
	confirm.position = Vector2(417, 367)
	confirm.size = Vector2(166, 44)
	confirm.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	add_child(confirm)
	_style_confirm(confirm)
	confirm.pressed.connect(accepted.emit)

	var note := SideNote.new()
	note.name = "BossRuleNote" if not boss_id.is_empty() else "EliteRuleNote"
	add_child(note)
	_note_ref = note
	note.watch(badge, func() -> String: return "%s\n%s" % [hover_title, hover_body], MintHoverNote.Edge.BOTTOM_RAIL)
	resized.connect(_sync_widescreen)
	_sync_widescreen()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.16)
	var focus_when_ready := func() -> void:
		if is_instance_valid(confirm) and confirm.is_inside_tree(): confirm.grab_focus()
	focus_when_ready.call_deferred()

func _sync_widescreen() -> void:
	var vp := size.x if size.x > 0.0 else get_viewport_rect().size.x
	var ox := floorf(maxf(0.0, (vp - 1000.0) * 0.5))
	var dx := ox - _last_ox
	if not is_zero_approx(dx):
		_last_ox = ox
		for child in get_children():
			if child == _note_ref: continue
			if child is Control: (child as Control).position.x += dx
			elif child is Node2D: (child as Node2D).position.x += dx
	if is_instance_valid(_note_ref):
		_note_ref.x_offset = ox

func _style_confirm(button: Button) -> void:
	for state: String in CONFIRM_ART:
		var plate := StyleBoxTexture.new()
		plate.texture = CONFIRM_ART[state]
		for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			if state == "focus":
				plate.set_expand_margin(side, 2.0)
			else:
				var is_horizontal := side == SIDE_LEFT or side == SIDE_RIGHT
				var padding := 31.0 if is_horizontal else 5.0
				plate.set_content_margin(side, padding + (1.0 if side == SIDE_TOP and state in ["pressed", "hover_pressed"] else 0.0))
		button.add_theme_stylebox_override(state, plate)
	button.add_theme_font_size_override("font_size", 17)
	button.add_theme_color_override("font_color", Color("#ebd9b2"))
	button.add_theme_color_override("font_focus_color", Color("#f7e6be"))
	button.add_theme_color_override("font_hover_color", Color("#fff1cb"))
	button.add_theme_color_override("font_pressed_color", Color("#e6cd9b"))
	button.add_theme_color_override("font_hover_pressed_color", Color("#ead4a5"))
	button.add_theme_color_override("font_disabled_color", Color("#a2a493"))
	button.add_theme_color_override("font_outline_color", Color("#272922"))
	button.add_theme_constant_override("outline_size", 1)

func _label(parent: Control, region: Rect2, copy: String, font_size: int, tone: Color) -> Label:
	var page := MintBattleMaterials.label(parent, region, font_size, tone, HORIZONTAL_ALIGNMENT_CENTER)
	page.text = copy
	return page

func _place_art(parent: Control, art: Texture2D) -> void:
	var layer := TextureRect.new()
	layer.texture = art
	layer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	layer.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	layer.size = parent.size
	layer.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(layer)

