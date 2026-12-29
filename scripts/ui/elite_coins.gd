extends Control
## Coins are credited only when they land, so a partial pickup can be resumed.
signal advanced

const ELITE := preload("res://scripts/campaign/elite_levels.gd")
const GREENHOUSE := preload("res://scripts/ui/glasshouse.gd")
const DELTA := preload("res://scripts/ui/currency_delta.gd")
const BACKDROP := preload("res://assets/ui/glasshouse/after-rain.jpg")
const GOLD_PILE_PATH := "res://assets/ui/glasshouse/elite_gold_stack.svg"
const GOLD_ICON_PATH := "res://assets/ui/glasshouse/elite_gold_medallion.svg"
const GOLD_FALLBACK := preload("res://assets/effects/coin.png")
const COIN_DOCK := Vector2(892, 56)

var campaign: MintRun
var pile_count: int
var credit: Callable
var on_table := 0
var airborne := 0
var pile := Control.new()
var balance: Label
var guide: Label
var info: Label
var delta_fx := DELTA.new()
var pile_texture: Texture2D
var coin_texture: Texture2D

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	var back := TextureRect.new()
	back.texture = BACKDROP
	back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	back.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(back)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var furniture := Control.new()
	furniture.mouse_filter = MOUSE_FILTER_IGNORE
	furniture.position.y = 6
	add_child(furniture)
	GREENHOUSE.dress(furniture, false)
	var heading := MintBattleMaterials.label(self, Rect2(280, 27, 440, 59), 32, GREENHOUSE.CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	GREENHOUSE.ambient(heading, 32, GREENHOUSE.CREAM, 3)
	heading.text = "精英战利品"
	heading.name = "Heading"

	var dial := MintBattleMaterials.rail(self, "readout", Rect2(841, 35, 136, 46))
	move_child(dial, 2)
	coin_texture = load(GOLD_ICON_PATH) as Texture2D
	if coin_texture == null: coin_texture = GOLD_FALLBACK
	MintBattleMaterials.picture(self, coin_texture, Rect2(851, 41, 29, 29))
	balance = MintBattleMaterials.label(self, Rect2(878, 38, 81, 37), 23, Color("#f4d482"), HORIZONTAL_ALIGNMENT_CENTER)
	balance.name = "Wallet"
	add_child(delta_fx)
	delta_fx.rise = 11
	delta_fx.lanes = [Vector2(0, 0), Vector2(-34, 1), Vector2(34, 1), Vector2(-18, -10), Vector2(18, -10)]

	info = _line(Rect2(181, 400, 638, 29), 20)
	guide = _line(Rect2(181, 435, 638, 50), 17)
	MintGardenText.words(guide)
	guide.text = "移过桌上的金币拾取，每堆 +20"
	var stamp := MintBattleMaterials.label(self, Rect2(320, 508, 360, 30), 15, GREENHOUSE.MINT_LIGHT, HORIZONTAL_ALIGNMENT_CENTER)
	GREENHOUSE.ambient(stamp, 15, GREENHOUSE.MINT_LIGHT, 2)
	stamp.text = "第 %02d 关   ·   精英挑战已通过" % campaign.level
	pile.name = "Pile"
	pile.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(pile)
	pile_texture = load(GOLD_PILE_PATH) as Texture2D
	on_table = pile_count
	_fill_table()
	_refresh_readout()

func _line(region: Rect2, font_size: int) -> Label:
	var text := MintBattleMaterials.label(self, region, font_size, GREENHOUSE.PARCHMENT_INK, HORIZONTAL_ALIGNMENT_CENTER)
	MintGardenText.copy(text, font_size, GREENHOUSE.PARCHMENT_INK)
	return text

func _fill_table() -> void:
	@warning_ignore("integer_division")
	var back_count := pile_count / 2 if pile_count > 6 else 0
	for index in pile_count:
		var rear := index < back_count
		var lane_count := back_count if rear else pile_count - back_count
		var lane_index := index if rear else index - back_count
		var width := 72.0 if pile_count > 10 else 88.0
		var step := (lane_index - float(lane_count - 1) * 0.5) * width
		var x := 500.0 + step + (5.0 if rear else -5.0) + float((index * 71) % 9 - 4)
		var y := (351.0 if rear else (365.0 if back_count == 0 else 374.0)) + float((index * 53) % 7 - 3)
		var button := Button.new()
		button.name = "Coins%d" % (index + 1)
		button.position = Vector2(x - 29, y - 13)
		button.size = Vector2(58, 26)
		MintBattleMaterials.bare(button)
		button.focus_mode = FOCUS_ALL
		pile.add_child(button)
		var art := MintBattleMaterials.picture(button, pile_texture if pile_texture != null else coin_texture, Rect2(-4, -7, 66, 36))
		art.pivot_offset = art.size * 0.5
		art.rotation_degrees = float((index * 29) % 11 - 5)
		art.scale = Vector2.ONE * (0.87 if rear else 0.98)
		button.focus_entered.connect(func() -> void: art.modulate = Color(1.24, 1.17, 1.0))
		button.focus_exited.connect(func() -> void: art.modulate = Color.WHITE)
		button.mouse_entered.connect(_lift.bind(button, false))
		button.pressed.connect(_lift.bind(button, true))

func _lift(button: Button, activated: bool) -> void:
	if not button.visible or not is_instance_valid(campaign): return
	var from := button.position + button.size * 0.5
	button.hide()
	on_table -= 1
	airborne += 1
	if activated:
		for other: Button in pile.get_children():
			if other.visible:
				other.grab_focus()
				break

	var flight := MintBattleMaterials.picture(self, coin_texture, Rect2(from - Vector2(19, 19), Vector2(38, 38)))
	flight.pivot_offset = Vector2(19, 19)
	flight.z_index = 4
	var arc := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	arc.tween_method(func(t: float) -> void:
		var start := from + Vector2(0, -18)
		var center := from.lerp(start, smoothstep(0.0, 0.18, t))
		flight.position = center.bezier_interpolate(from + Vector2(28, -158),
			COIN_DOCK + Vector2(-128, -64), COIN_DOCK, t) - flight.pivot_offset
		flight.scale = Vector2.ONE * lerpf(1.14, 0.50, t)
		flight.rotation = lerpf(-0.14, 0.35, t)
	, 0.0, 1.0, 0.46)
	arc.tween_callback(_land.bind(flight))

func _land(flight: TextureRect) -> void:
	flight.queue_free()
	airborne -= 1
	var saved: bool = credit.call()
	_refresh_readout()
	delta_fx.burst(ELITE.COIN_PILE_VALUE, Vector2(917, 45), DELTA.GOLD)
	if not saved: guide.text = "存档暂时不可用，本次拾取未写入。"
	if on_table == 0 and airborne == 0:
		if saved: guide.text = "金币已收齐"
		# Do not cut off queued +20s when the player sweeps a whole row rapidly.
		while delta_fx.is_processing():
			await get_tree().process_frame
		advanced.emit()

func _refresh_readout() -> void:
	balance.text = str(campaign.coins)
	info.text = "待收取   %d 金币" % ((on_table + airborne) * ELITE.COIN_PILE_VALUE)
