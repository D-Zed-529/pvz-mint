extends Control
## A compact result receipt: the same campaign frame, rarity cards, and
## floating parchment used on the shop and backpack pages.

const CARD := preload("res://scenes/components/garden_card.tscn")
const FRAME := preload("res://assets/ui/elite_notice_frame.svg")
const Greenhouse := preload("res://scripts/ui/glasshouse.gd")
const Journal := preload("res://scripts/ui/journal_trim.gd")
const CARD_SIZE := Vector2(114, 164)
const RANK_INK := {"white": Color("#68523b"), "blue": Color("#205675"), "purple": Color("#693f81"), "gold": Color("#75491d")}

var cards: Array[MintCard] = []
var tip: MintShopTooltip
var button: Button

func build(catalog: MintCatalog, abilities: Array[Dictionary], dismiss: Callable) -> void:
	name = "TrinityReceipt"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var empty := abilities.is_empty()
	var frame := NinePatchRect.new()
	frame.name = "EliteFrame"
	frame.texture = FRAME
	frame.position = Vector2(220, 124) if not empty else Vector2(281, 205)
	frame.scale = Vector2.ONE * 0.60
	frame.size = (Vector2(560, 352) if not empty else Vector2(438, 190)) / frame.scale
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		frame.set_patch_margin(side, 103)
	add_child(frame)

	var title := Label.new()
	title.name = "ReceiptTitle"
	title.position = Vector2(329, 146 if not empty else 232)
	title.size = Vector2(342, 54)
	title.text = "一气化三清"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Greenhouse.ambient(title, 34, Greenhouse.CREAM, 2)
	Journal.signed(title, Vector2(33, 37), Vector2(309, 37), 0.83)
	add_child(title)

	if not empty:
		var cards_row := HBoxContainer.new()
		cards_row.name = "GrantedAbilities"
		cards_row.position = Vector2(234, 208)
		cards_row.size = Vector2(532, 173)
		cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
		cards_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cards_row.add_theme_constant_override("separation", 22)
		add_child(cards_row)
		tip = MintShopTooltip.new()
		tip.name = "AbilityHover"
		add_child(tip)
		for grant: Dictionary in abilities:
			var item: Dictionary = catalog.passives[grant.id]
			var card := CARD.instantiate() as MintCard
			card.reward_listing = true
			card.custom_minimum_size = CARD_SIZE
			card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			cards_row.add_child(card)
			card.configure(grant.id, grant.rarity, MintMaterials.emblem("passive", grant.id),
				item.name, MintGardenFinish.RANK[grant.rarity])
			cards.append(card)
			card.pointed.connect(_show_details.bind(item.name, grant.rarity, catalog.description(item, grant.rarity)))
			card.mouse_exited.connect(tip.dismiss.bind(card))
			card.focus_exited.connect(tip.dismiss.bind(card))

	button = Button.new()
	button.name = "Confirm"
	button.position = Vector2(411, 397 if not empty else 314)
	button.size = Vector2(178, 36)
	button.text = "确定"
	button.add_theme_font_size_override("font_size", 17)
	Greenhouse.button(button, true)
	add_child(button)
	button.pressed.connect(dismiss)

func _show_details(card: MintCard, title: String, rarity: String, effect: String) -> void:
	tip.present(card, MintMaterials.compact_emblem("passive", card.id), title,
		MintGardenFinish.RANK[rarity], effect, RANK_INK[rarity])
	# Place the existing float beside the strip, not on top of adjacent cards.
	var relative := get_global_transform().affine_inverse()
	var first: Rect2 = relative * cards.front().get_global_rect()
	var last: Rect2 = relative * cards.back().get_global_rect()
	var current: Rect2 = relative * card.get_global_rect()
	var x := first.position.x - tip.size.x - 8.0 if current.get_center().x < size.x * 0.5 else last.end.x + 8.0
	tip.position.x = clampf(x, 8.0, size.x - tip.size.x - 8.0)
