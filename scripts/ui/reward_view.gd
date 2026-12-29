extends Control
class_name MintRewardView

signal advanced
signal selection_changed

const Greenhouse := preload("res://scripts/ui/glasshouse.gd")

const CARD := preload("res://scenes/components/garden_card.tscn")

var state: MintReward
var cards: Array[MintCard] = []
var preview_index := -1

func _ready() -> void:
	if state == null: state = MintReward.new(MintRun.new(Library.catalog), false)
	Greenhouse.dress($Furniture,false)
	$Heading.text = "精英谢礼" if state.elite else ("金色能力" if state.gold else "庭院的谢礼")
	Greenhouse.ambient($Heading,32,Color("#e9caff") if state.elite else Greenhouse.CREAM,3)
	Greenhouse.ambient($Line,15,Greenhouse.MINT_LIGHT,2)
	$Cards.draw.connect(_paint_display_contacts)
	$Cards.sort_children.connect($Cards.queue_redraw)
	Greenhouse.button($Actions/Confirm,true)
	Greenhouse.button($Actions/Refresh,false)
	Greenhouse.button($Actions/Skip,false)
	MintGardenText.copy($DetailTitle,17,Greenhouse.PARCHMENT_INK)
	MintGardenText.copy($Description,16,Color("#483422"))
	$DetailTitle.show()
	_reset_description()
	$Actions/Confirm.pressed.connect(_claim)
	$Actions/Skip.pressed.connect(func() -> void:
		MintAudio.play_sfx("ui_back")
		advanced.emit())
	$Actions/Refresh.pressed.connect(_refresh)
	_draw_cards(state.gold or state.elite)

func _paint_display_contacts() -> void:
	# A few soft overlapping cels per card on the wood, not a full-screen backboard.
	for card: MintCard in cards:
		var box := card.get_rect()
		var toe := Vector2(box.get_center().x + 1.0, box.end.y - 1.0)
		for band in range(4):
			$Cards.draw_set_transform(toe, 0.0, Vector2(box.size.x * 0.51 - band * 3.0, 5.95 - band * 1.24))
			$Cards.draw_circle(Vector2.ZERO, 1.0, Color(0.11,0.07,0.043,0.15 + 0.035 * band), true, -1.0, true)
	$Cards.draw_set_transform(Vector2.ZERO)

func _draw_cards(motion: bool) -> void:
	preview_index = -1
	for card in cards:
		$Cards.remove_child(card)
		card.queue_free()
	cards.clear()
	var packed := not state.gold and state.offers.size() >= 7
	if not state.gold:
		$Cards.add_theme_constant_override("separation", 14 if packed else 18)
	for index in state.offers.size():
		var offer: Dictionary = state.offers[index]
		var data: Dictionary = state.run.catalog.passives[offer.id]
		var card: MintCard = CARD.instantiate()
		card.reward_listing = true
		card.custom_minimum_size = Vector2(120 if packed else 126, 191)
		card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		$Cards.add_child(card)
		cards.append(card)
		card.configure(offer.id, offer.rarity, MintMaterials.emblem("passive", offer.id), data.name, MintGardenFinish.RANK[offer.rarity])
		card.pressed.connect(_toggle.bind(index))
		card.pointed.connect(_preview.bind(index))
		card.mouse_exited.connect(_leave_preview.bind(index))
		card.focus_exited.connect(_leave_preview.bind(index))
		if motion:
			card.modulate.a = 0.0
			var enter := card.create_tween()
			var delay := index * (0.065 if offer.rarity == "gold" else 0.025)
			enter.tween_property(card, "modulate:a", 1.0, 0.32).set_delay(delay)
			card.gesture.arrive(card.surface, delay)
	_state_changed()

func _preview(_card: MintCard, index: int) -> void:
	preview_index = index
	_description(state.offers[index])

func _leave_preview(index: int) -> void:
	# An old keyboard focus-out must not erase a newer pointer preview.
	if preview_index != index: return
	preview_index = -1
	if state.gold:
		_gold_summary()
	elif not state.chosen.is_empty():
		_description(state.offers[state.chosen.back()])
	else:
		_reset_description()

func _reset_description() -> void:
	$DetailTitle.text = "能力效果"
	$Description.add_theme_font_size_override("font_size", 16)
	$Description.text = "移到卡牌上可查看完整效果。"

func _description(offer: Dictionary) -> void:
	var data: Dictionary = state.run.catalog.passives[offer.id]
	if state.gold:
		var picked: bool = not state.chosen.is_empty() and state.offers[state.chosen.front()] == offer
		$DetailTitle.text = ("已选 · " if picked else "预览 · ") + data.name
	else:
		var status := "预览"
		if state.offers.find(offer) in state.chosen:
			status = "已选"
		elif not state.chosen.is_empty() and state.chosen.size() == state.limit:
			var oldest: Dictionary = state.offers[state.chosen.front()]
			status = "选中将替换「%s」" % state.run.catalog.passives[oldest.id].name
		$DetailTitle.text = data.name + " · " + MintGardenFinish.RANK[offer.rarity] + " · " + status
	var copy: Label = $Description
	copy.text = state.run.catalog.description(data, offer.rarity)
	for font_size in [16, 15, 14]:
		copy.add_theme_font_size_override("font_size", font_size)
		if copy.get_line_count() <= 2: break
	copy.size.y = 66

func _gold_summary() -> void:
	if not state.chosen.is_empty():
		_description(state.offers[state.chosen.front()])
	elif not state.offers.is_empty():
		_description(state.offers.front())

func _toggle(index: int) -> void:
	MintAudio.play_sfx("ui_select")
	state.toggle(index)
	_state_changed()
	if not state.gold or state.chosen.is_empty(): _preview(cards[index], index)
	cards[index].punch()
	selection_changed.emit()

func _state_changed() -> void:
	var full := not state.chosen.is_empty() and state.chosen.size() >= state.limit
	for index in cards.size():
		var picked := index in state.chosen
		cards[index].select_visual(picked)
		cards[index].modulate = Color.WHITE if (picked or not full) else Color(0.76, 0.78, 0.76)
	$Line.text = "已选 %d / %d   ·   领取前可更换" % [state.chosen.size(), state.limit]
	if state.gold:
		$Line.text = "选择一项金色能力" if state.chosen.is_empty() else "已选 1 / 1   ·   领取前可更换"
		_gold_summary()
	elif state.elite and state.limit == 1:
		$Line.text = "选取一项紫色能力" if state.chosen.is_empty() else "已选 1 / 1   ·   领取前可更改"
	$Actions/Confirm.disabled = state.chosen.is_empty()
	$Actions/Refresh.visible = state.refreshes > 0
	$Actions/Refresh.text = "↻ 刷新 (剩 %d 次)" % state.refreshes

func _refresh() -> void:
	if state.reload():
		MintAudio.play_sfx("shop_reroll")
		_reset_description()
		_draw_cards(true)
		selection_changed.emit()

func _claim() -> void:
	if state.claim():
		MintAudio.play_sfx("shop_buy")
		advanced.emit()

