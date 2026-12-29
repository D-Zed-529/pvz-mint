extends Control
class_name MintShopView

const Greenhouse := preload("res://scripts/ui/glasshouse.gd")
const CurrencyDelta := preload("res://scripts/ui/currency_delta.gd")
const Journal := preload("res://scripts/ui/journal_trim.gd")
const PocketLabel := preload("res://scripts/ui/pocket_label.gd")

signal next_requested
signal pause_requested

const CARD := preload("res://scenes/components/garden_card.tscn")
const COIN := preload("res://assets/effects/coin.png")
const FRESH_TAB := preload("res://assets/ui/market_new_tab.svg")
const PAGE_SIZE := 8
const SHELF_COLUMNS := [0, 1, 2, 4, 5, 6, 3, 7]
const STANDARD_STOCK := Vector2(117, 126)
const COMPACT_STOCK := Vector2(94, 113)
const SIDE_CABINET := preload("res://assets/ui/glasshouse/two-cabinets.svg")
const BAG_SLOT := Vector2(46, 52)
const DIVIDER := Color("#d3ae69a6")
const ARROWS := [preload("res://assets/ui/report_arrow_left.svg"), preload("res://assets/ui/report_arrow_right.svg")]
const DEFAULT_HINT := "右键锁定或解锁"

var state: MintIntermission
var pages := {"passives": 0, "items": 0}
var market_cards: Dictionary = {}
var wallet_tween: Tween
var hint_tween: Tween
var shown_coins := 0.0
var coin_delta_fx := CurrencyDelta.new()
var suspended := false:
	set(value):
		suspended = value
		if value and tip != null:
			tip.dismiss()
			_hide_owned_actions()
var tip: MintShopTooltip
var owned := []
var owned_actions: HBoxContainer
var owned_action_anchor: Control
var bag_note: Control
var bag_note_title: Label
var bag_note_detail: Label
var trade_ticket: NinePatchRect
var ticket_title: Label
var ticket_detail: Label
var catalog_count := 0
var catalog_replaced: Dictionary = {}
var catalog_tags: Array[TextureRect] = []
var catalog_tween: Tween
var _last_ox := 0.0

func _ready() -> void:
	if state == null: state = MintIntermission.new(MintRun.new(Library.catalog))
	$Backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	Greenhouse.dress($Furniture,true)
	$Furniture/GlasshouseCabinet.texture = SIDE_CABINET
	_layout_cabinets()
	Greenhouse.lettering($Heading,27)
	$Heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	Greenhouse.lettering($Hint,14,Greenhouse.MINT_LIGHT)
	Greenhouse.lettering($Wallet/Coins,26,Color("#ffdfa0"))
	for caption: Label in [$Rack/UpperTitle,$Rack/LowerTitle]:
		Greenhouse.lettering(caption,17)
		caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	for rack: Control in [$Rack/Upper,$Rack/PassiveBottom,$Rack/Lower,$Rack/ItemBottom]:
		rack.draw.connect(_paint_contacts.bind(rack))
		rack.sort_children.connect(rack.queue_redraw)
	MintGardenText.copy($Bag/Label, 19)
	MintGardenText.copy($Bag/BagCount, 15, Color("#e0c796"))
	MintGardenText.copy($Build/Title, 21)
	MintGardenText.copy($Build/Count, 16, Color("#e0c796"))
	tip = MintShopTooltip.new()
	add_child(tip)
	tip.visibility_changed.connect(func() -> void:
		if not tip.visible: _layout_ledger())
	for bar: ScrollBar in [$Build/List.get_v_scroll_bar(), $Bag/Inventory.get_h_scroll_bar()]:
		bar.value_changed.connect(func(_value: float) -> void:
			tip.dismiss()
			_hide_owned_actions())
	Greenhouse.button($Buttons/Next,true)
	for action in ["Refresh", "Sell", "Discard"]:
		var button: Button = $Buttons.get_node(action)
		Greenhouse.button(button,false)
	Greenhouse.button($Buttons/Catalog,false)
	_build_bag_note()
	_build_catalog_ticket()
	for shelf: String in pages:
		var page := $Rack/UpperNav if shelf == "passives" else $Rack/LowerNav
		for direction in [-1, 1]:
			var arrow: Button = page.get_node("Left" if direction < 0 else "Right")
			arrow.text = ""
			arrow.icon = ARROWS[0 if direction < 0 else 1]
			arrow.expand_icon = true
			arrow.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			arrow.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			for status: String in ["normal", "hover", "pressed", "disabled", "focus"]:
				arrow.add_theme_stylebox_override(status, StyleBoxEmpty.new())
			arrow.add_theme_color_override("icon_disabled_color", Color("#aa9178ed"))
			arrow.add_theme_color_override("icon_hover_color", Color(1.22, 1.14, 1.06))
			arrow.add_theme_color_override("icon_pressed_color", Color("#d9ad83"))
			arrow.tooltip_text = "上一页" if direction < 0 else "下一页"
			arrow.pressed.connect(_page.bind(shelf, direction))
		var page_badge: TextureRect = MintBattleMaterials.picture(page.get_node("Index"), MintShopTrim.art("index"), Rect2())
		page_badge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		page_badge.show_behind_parent = true
	$Buttons/Next.pressed.connect(func() -> void:
		MintAudio.play_sfx("ui_click")
		next_requested.emit())
	$Buttons/Refresh.pressed.connect(_refresh)
	$Buttons/Sell.pressed.connect(_sell)
	$Buttons/Discard.pressed.connect(_discard)
	$Buttons/Catalog.pressed.connect(_catalog)
	$Wallet/Icon.texture = COIN
	shown_coins = state.run.coins
	_show_coins(shown_coins)
	coin_delta_fx.name = "ShopCoinDeltas"
	coin_delta_fx.rise = 8.0
	coin_delta_fx.lanes = [Vector2.ZERO, Vector2(38, 2), Vector2(-38, 2)]
	$Wallet.add_child(coin_delta_fx)
	state.run.coins_changed.connect(_coin_delta)
	$Hint.text = _default_hint()
	resized.connect(_sync_widescreen)
	_sync_widescreen()
	update_market(false)

func _sync_widescreen() -> void:
	var vp := size.x if size.x > 0.0 else get_viewport_rect().size.x
	var ox := floorf(maxf(0.0, (vp - 1000.0) * 0.5))
	var dx := ox - _last_ox
	if is_zero_approx(dx): return
	_last_ox = ox
	for child in get_children():
		if child == $Backdrop or child == tip or child == owned_actions: continue
		if child is Control: (child as Control).position.x += dx
		elif child is Node2D: (child as Node2D).position.x += dx
	if is_instance_valid(owned_actions) and is_instance_valid(owned_action_anchor):
		_layout_owned_actions()

func _layout_cabinets() -> void:
	# The two original row names remain the tops of independent cabinets.
	$Rack/UpperTitle.position = Vector2(67, 74)
	$Rack/UpperTitle.text = "被动能力"
	$Rack/LowerTitle.position = Vector2(585, 74)
	$Rack/LowerTitle.text = "主动道具"
	for kind: String in pages:
		var top := $Rack/Upper if kind == "passives" else $Rack/Lower
		var bottom := HBoxContainer.new()
		bottom.name = "PassiveBottom" if kind == "passives" else "ItemBottom"
		bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top.position = Vector2(54 if kind == "passives" else 563, 106)
		top.size = Vector2(426 if kind == "passives" else 394, 126)
		bottom.position = top.position + Vector2(0, 144)
		bottom.size = top.size
		for row: HBoxContainer in [top, bottom]: row.add_theme_constant_override("separation", 8)
		$Rack.add_child(bottom)
		var nav := $Rack/UpperNav if kind == "passives" else $Rack/LowerNav
		nav.position = Vector2(285 if kind == "passives" else 762, 70)
	$Bag.position = Vector2(34, 405)
	$Bag.size = Vector2(282, 142)
	$Bag/Label.position = Vector2(18, 9)
	$Bag/Label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	$Bag/BagCount.position = Vector2(192, 10)
	$Bag/BagCount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	$Build.position = Vector2(329, 405)
	$Build.size = Vector2(643, 142)
	$Build/Title.position = Vector2(20, 8)
	$Build/Count.position = Vector2(551, 8)
	$Build/List.position = Vector2(16, 41)
	$Build/List.size = Vector2(610, 94)
	$Build/List.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	$Build/List.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	$Build/Empty.position = Vector2(18, 44)
	$Build/Empty.size = Vector2(607, 78)
	$Build/Empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	$Build/Empty/Ledger.hide()

func _paint_contacts(row: Control) -> void:
	# Cast shadow on the stall wall, then a short, dark contact on its plank.
	# Both are drawn behind the tiles; picking up an offer never moves the shelf.
	var shadows: Array[StyleBoxFlat] = []
	for radius: int in [7, 3]:
		var shadow := StyleBoxFlat.new()
		shadow.bg_color = Color("#26150d29")
		shadow.set_corner_radius_all(7 + radius)
		shadow.shadow_color = Color("#24120b52")
		shadow.shadow_size = radius
		shadows.append(shadow)
	for slot: Control in row.get_children():
		var foot := slot.get_rect()
		for shadow in shadows:
			row.draw_style_box(shadow, Rect2(foot.position + Vector2(4, 5), foot.size - Vector2(2, 10)))
		var center := Vector2(foot.get_center().x, foot.end.y - 1)
		for layer in range(4):
			row.draw_set_transform(center, 0.0, Vector2(foot.size.x * 0.57 - layer * 3, 5.3 - layer))
			row.draw_circle(Vector2.ZERO, 1.0, Color("#2814075c"), true, -1, true)
		row.draw_set_transform(Vector2.ZERO)

func update_market(animate: bool, restock := false, catalog_restock := false) -> void:
	for shelf: String in pages:
		_render_shelf(shelf, animate, restock, catalog_restock)
	_render_owned()
	_update_actions()

func _render_shelf(shelf: String, animate: bool, restock := false, catalog_restock := false) -> void:
	var row := $Rack/Upper if shelf == "passives" else $Rack/Lower
	var nav := $Rack/UpperNav if shelf == "passives" else $Rack/LowerNav
	var bottom := $Rack/PassiveBottom if shelf == "passives" else $Rack/ItemBottom
	_clear(row)
	_clear(bottom)
	market_cards[shelf] = []
	var offers: Array = state.offers[shelf]
	var count := _page_count(shelf)
	pages[shelf] = clampi(pages[shelf], 0, count - 1)
	var first: int = pages[shelf] * PAGE_SIZE
	nav.visible = count > 1
	nav.get_node("Left").disabled = pages[shelf] == 0
	nav.get_node("Right").disabled = pages[shelf] >= count - 1
	nav.get_node("Index").text = "%d / %d" % [pages[shelf] + 1, count]
	var visible_count := mini(PAGE_SIZE, offers.size() - first)
	var stock_size := COMPACT_STOCK if visible_count > 4 else STANDARD_STOCK
	# Shrink stock only after the first extra listing. Feet still sit on the same planks.
	row.position.y = 232.0 - stock_size.y
	bottom.position.y = 376.0 - stock_size.y
	for tier: HBoxContainer in [row, bottom]: tier.size.y = stock_size.y
	for index in visible_count:
		var slot: int = SHELF_COLUMNS[index]
		var target: HBoxContainer = row if slot < 4 else bottom
		var column := slot % 4
		var card: MintCard = CARD.instantiate()
		card.market_listing = true
		card.custom_minimum_size = stock_size
		target.add_child(card)
		target.move_child(card, column)
		var o: Dictionary = offers[first + index]
		_configure_listing(card, o)
		_tip_target(card, _show_listing.bind(o, card))
		card.pressed.connect(_buy.bind(o, card))
		card.secondary_pressed.connect(_lock.bind(o, card))
		market_cards[shelf].append([card, o])
		var replaced: bool = first + index in catalog_replaced.get(shelf, [])
		if replaced:
			_mark_replaced(card)
			if catalog_restock: _slide_stock(card, (0.06 if shelf == "items" else 0.0) + index * 0.025)
		elif restock and not card.locked:
			_slide_stock(card, (0.066 if shelf == "items" else 0.0) + index * 0.022)
		elif animate and not restock and not catalog_restock:
			card.modulate.a = 0.0
			card.create_tween().tween_property(card, "modulate:a", 1.0, 0.25).set_delay(index * 0.028).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _build_bag_note() -> void:
	bag_note = Control.new()
	bag_note.position = Vector2(16, 105)
	bag_note.size = Vector2(250, 25)
	bag_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$Bag.add_child(bag_note)
	bag_note_title = MintBattleMaterials.label(bag_note, Rect2(0, 0, 250, 25), 14, MintGardenText.PAPER, HORIZONTAL_ALIGNMENT_CENTER)
	bag_note_detail = MintBattleMaterials.label(bag_note, Rect2(0, 0, 250, 25), 14, MintGardenText.MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	bag_note_detail.hide()
func _update_bag_note() -> void:
	var capacity := state.run.item_slot_count()
	var occupied := state.run.active_items.size()
	var inventory := $Bag/Inventory as ScrollContainer
	inventory.position = Vector2(17, 42)
	inventory.size = Vector2(248, 60)
	bag_note.visible = not trade_ticket.visible
	if occupied == 0:
		bag_note_title.text = "背包暂无道具"
	elif occupied >= capacity:
		bag_note_title.text = "背包已满 · 同品质可叠放"
	else:
		bag_note_title.text = "还有 %d 个空位" % (capacity - occupied)

func _build_catalog_ticket() -> void:
	trade_ticket = NinePatchRect.new()
	trade_ticket.texture = MintShopTrim.art("paper")
	trade_ticket.position = Vector2(18, 98)
	trade_ticket.scale = Vector2(0.28, 0.27)
	trade_ticket.size = Vector2(246, 42) / trade_ticket.scale
	trade_ticket.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		trade_ticket.set_patch_margin(side, 60)
	$Bag.add_child(trade_ticket)
	var slip := Control.new()
	slip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slip.scale = Vector2.ONE / trade_ticket.scale
	trade_ticket.add_child(slip)
	ticket_title = MintBattleMaterials.label(slip, Rect2(10, 11, 90, 23), 13, MintGardenText.INK, HORIZONTAL_ALIGNMENT_CENTER)
	ticket_detail = MintBattleMaterials.label(slip, Rect2(100, 11, 134, 23), 12, Color("#60462b"), HORIZONTAL_ALIGNMENT_CENTER)
	for copy: Label in [ticket_title, ticket_detail]: copy.add_theme_constant_override("outline_size", 0)
	trade_ticket.hide()

func _mark_replaced(card: MintCard) -> void:
	var tab := MintBattleMaterials.picture(card.surface, FRESH_TAB, Rect2(12, 9, 42, 25))
	tab.name = "CatalogFresh"
	tab.visible = not (card.locked or card.sold)
	var word := MintBattleMaterials.label(tab, Rect2(0, 0, 42, 22), 12, Color("#fff0b8"), HORIZONTAL_ALIGNMENT_CENTER)
	word.add_theme_constant_override("outline_size", 2)
	word.text = "新货"
	catalog_tags.append(tab)
	card.reserve_banner(tab.get_rect().end.y)
	tab.tree_exiting.connect(card.reserve_banner.bind(0.0), CONNECT_ONE_SHOT)

func _clear_catalog_result() -> void:
	if catalog_tween != null: catalog_tween.kill()
	catalog_count = 0
	catalog_replaced.clear()
	for tab in catalog_tags:
		if is_instance_valid(tab): tab.queue_free()
	catalog_tags.clear()

func _slide_stock(card: MintCard, delay: float) -> void:
	card.modulate.a = 0.43
	# Slide the painted face only; its Button and the independent hover lift stay put.
	card.surface.position.x = 13.0
	var arrival := card.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	arrival.tween_property(card.surface, "position:x", 0.0, 0.225).set_delay(delay)
	arrival.tween_property(card, "modulate:a", 1.0, 0.18).set_delay(delay)

func _page_count(shelf: String) -> int:
	return maxi(1, ceili(state.offers[shelf].size() / float(PAGE_SIZE)))

func _configure_listing(card: MintCard, o: Dictionary) -> void:
	var definition: Dictionary = state.run.catalog.passives[o.id] if o.kind == "passive" else state.run.catalog.items[o.id]
	card.sold = o.get("sold", false)
	card.locked = state.run.is_shop_offer_locked(o)
	var fresh := card.surface.get_node_or_null("CatalogFresh")
	if fresh != null: fresh.visible = not (card.locked or card.sold)
	card.coin_line = not card.sold
	card.configure(o.id, o.rarity, MintMaterials.emblem(o.kind, o.id), definition.name,
		"" if card.sold else str(state.run.shop_purchase_price(o)))
	if state.run.shop_purchase_block(o) != "" and not card.sold:
		card.footer.modulate = Color("#f7ac8b")
	else:
		card.footer.modulate = Color.WHITE

func _show_listing(o: Dictionary, anchor: Control) -> void:
	var block := state.run.shop_purchase_block(o)
	var sold: bool = o.get("sold", false)
	var context := "售罄" if sold else "%d 金币" % state.run.shop_purchase_price(o)
	if not sold:
		if state.run.is_shop_offer_locked(o): context = "锁定 · " + context
		if block != "": context += " · " + block
	_details(anchor, o.kind, o.id, o.rarity, context)

func _details(anchor: Control, kind: String, id: String, quality: String, context: String, compact := false) -> void:
	if suspended: return
	var def: Dictionary = state.run.catalog.passives[id] if kind == "passive" else state.run.catalog.items[id]
	var ink: Color = {"white": Color("#5d4631"), "blue": Color("#20536c"), "purple": Color("#63416a"), "gold": Color("#754710")}[quality]
	var badge := MintMaterials.compact_emblem(kind, id) if compact else MintMaterials.emblem(kind, id)
	tip.present(anchor, badge, def.name, MintGardenFinish.RANK[quality] + " · " + context,
		state.run.catalog.description(def, quality), ink)
	_layout_ledger()

func _layout_ledger() -> void:
	$Build/Empty.visible = state.run.passives.is_empty()
	if not tip.visible or not is_instance_valid(tip.source): return
	var anchor: Rect2 = get_global_transform().affine_inverse() * tip.source.get_global_rect()
	if tip.source is MintCard and tip.source.market_listing:
		var other_x := 609.0 if anchor.get_center().x < 522.0 else 109.0
		tip.position = Vector2(other_x, clampf(anchor.get_center().y - tip.size.y * 0.5, 78.0, 434.0 - tip.size.y)).round()
	else:
		# Owned stock lives at the bottom. Keep its full strip clickable under the note.
		tip.position = Vector2(clampf(anchor.get_center().x - tip.size.x * 0.5, 22.0, 978.0 - tip.size.x),
			maxf(74.0, anchor.position.y - tip.size.y - 10.0)).round()

func _tip_target(anchor: Control, show_details: Callable) -> void:
	anchor.mouse_entered.connect(show_details)
	anchor.focus_entered.connect(show_details)
	anchor.mouse_exited.connect(tip.dismiss.bind(anchor))
	anchor.focus_exited.connect(tip.dismiss.bind(anchor))
	anchor.tree_exiting.connect(tip.dismiss.bind(anchor))

func _clear(box: Node) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()

func _render_owned() -> void:
	_hide_owned_actions()
	var list := $Build/List as ScrollContainer
	var bag := $Bag/Inventory as ScrollContainer
	var list_position := list.scroll_vertical
	var bag_position := bag.scroll_horizontal
	_clear($Build/List/Owned)
	_clear($Bag/Inventory/Slots)
	owned.clear()
	var ranks := state.run.catalog.rarities
	var abilities := state.run.passives.keys()
	abilities.sort_custom(func(a: String, b: String) -> bool:
		var first := ranks.find(state.run.passives[a])
		var second := ranks.find(state.run.passives[b])
		return first > second if first != second else a < b)
	for id: String in abilities:
		var rarity: String = state.run.passives[id]
		var inactive := id == "thorn_burst" and not state.run.has_passive("thorn_nut")
		var entry := _passive_tile(id, inactive)
		_bind_owned(entry, "passive", id, rarity, id, inactive)
	var keys := state.run.active_items.keys()
	var capacity := state.run.item_slot_count()
	for index in maxi(capacity, keys.size()):
		if index < keys.size():
			var key: String = keys[index]
			var id := key.get_slice("|", 0)
			var quality := key.get_slice("|", 1)
			var card: MintCard = CARD.instantiate()
			card.custom_minimum_size = BAG_SLOT
			$Bag/Inventory/Slots.add_child(card)
			card.pocket_count = state.run.active_items[key]
			card.configure(id, quality, MintMaterials.compact_emblem("item", id), "")
			_bind_owned(card, "item", id, quality, key)
		else:
			var card: MintCard = CARD.instantiate()
			card.custom_minimum_size = BAG_SLOT
			$Bag/Inventory/Slots.add_child(card)
			card.disabled = true
			card.configure("", "slot", null, "", "")
	$Bag/BagCount.text = "%d / %d" % [keys.size(), state.run.item_slot_count()]
	$Build/Count.text = "%d 项" % state.run.passives.size()
	_layout_ledger()
	list.set_deferred("scroll_vertical", list_position)
	bag.set_deferred("scroll_horizontal", bag_position)
	_update_owned_selection()

func _passive_tile(id: String, inactive := false) -> Button:
	var entry := Button.new()
	entry.custom_minimum_size = Vector2(142, 28)
	entry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	entry.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	entry.toggle_mode = true
	if inactive:
		entry.modulate = Color(0.68, 0.68, 0.68, 0.9)
	for name: String in ["normal", "hover", "pressed", "hover_pressed"]:
		var tint: Color = {"normal": Color.WHITE, "hover": Color(1.30, 1.38, 1.16),
			"pressed": Color(1.62, 1.38, 0.86), "hover_pressed": Color(1.82, 1.55, 1.07)}[name]
		entry.add_theme_stylebox_override(name, Greenhouse.slot(tint))
	$Build/List/Owned.add_child(entry)
	var rarity_bar := ColorRect.new()
	rarity_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rarity_bar.position = Vector2(3, 5)
	rarity_bar.size = Vector2(3, 18)
	rarity_bar.color = Journal.NAME_INK.get(state.run.passives[id], MintGardenText.PAPER)
	entry.add_child(rarity_bar)
	MintBattleMaterials.picture(entry, MintMaterials.compact_emblem("passive", id), Rect2(9, 3, 22, 22))
	var label := MintBattleMaterials.label(entry, Rect2(38, 0, 97, 28), 14, MintGardenText.PAPER)
	MintGardenText.copy(label, 14, Journal.NAME_INK.get(state.run.passives[id], MintGardenText.PAPER))
	label.clip_text = true
	label.text = state.run.catalog.passives[id].name
	var face := label.get_theme_font("font")
	for point in [14, 13, 12]:
		label.add_theme_font_size_override("font_size", point)
		if face.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, point).x <= label.size.x: break
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return entry

func _bind_owned(button: Button, kind: String, id: String, quality: String, key: String, inactive := false) -> void:
	owned.append([button, kind, key])
	var context := ("需搭配尖刺坚果" if inactive else "已生效") if kind == "passive" else "背包 · " + PocketLabel.amount(state.run.active_items[key])
	_tip_target(button, _details.bind(button, kind, id, quality, context, true))
	button.pressed.connect(func() -> void:
		if suspended: return
		var same := state.selected_kind == kind and state.selected_key == key and is_instance_valid(owned_actions)
		if same: state.clear_selection()
		else:
			state.clear_selection()
			state.pick(kind, key)
		state.catalog_selected = false
		_update_owned_selection()
		_update_actions()
		_hide_owned_actions()
		if not same: _show_owned_actions(button, kind, key))

func _hide_owned_actions() -> void:
	if is_instance_valid(owned_actions):
		owned_actions.hide()
		owned_actions.queue_free()
	owned_actions = null
	owned_action_anchor = null

func _owned_action(text: String, callback: Callable, unavailable := false) -> Button:
	var action := Button.new()
	action.text = text
	action.custom_minimum_size = Vector2(72, 35)
	action.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	Greenhouse.button(action, false)
	action.disabled = unavailable
	action.pressed.connect(callback)
	owned_actions.add_child(action)
	return action

func _show_owned_actions(anchor: Control, kind: String, key: String) -> void:
	var can_sell := state.run.shop_sale_available and state.run.has_passive("trade_genius") and key != "trade_genius"
	if kind == "passive" and not can_sell: return
	tip.dismiss()
	owned_action_anchor = anchor
	owned_actions = HBoxContainer.new()
	owned_actions.name = "OwnedWoodActions"
	owned_actions.z_index = 31
	owned_actions.add_theme_constant_override("separation", 5)
	add_child(owned_actions)
	if kind == "item":
		var use := _owned_action("使用", _use_selected_item, not state.can_use_item(key))
		if use.disabled: use.tooltip_text = "暂无可换商品" if key.begins_with("shopping_catalog|") else "只能在战斗中使用"
		_owned_action("丢弃", _discard)
	if can_sell:
		var sell_block := state.run.can_remove_passive(key) if kind == "passive" else ""
		var sell_btn := _owned_action("出售", _sell, not sell_block.is_empty())
		if not sell_block.is_empty(): sell_btn.tooltip_text = sell_block
	_layout_owned_actions()

func _layout_owned_actions() -> void:
	var bounds: Rect2 = get_global_transform().affine_inverse() * owned_action_anchor.get_global_rect()
	var width := owned_actions.get_combined_minimum_size().x
	owned_actions.position = Vector2(clampf(bounds.get_center().x - width * 0.5, 12.0, size.x - width - 12.0), bounds.position.y - 39.0)

func _use_selected_item() -> void:
	if not state.can_use_item(state.selected_key): return
	if state.selected_key.begins_with("shopping_catalog|"):
		state.catalog_selected = true
		_catalog()
		return
	var gained := state.use_selected_coin()
	if gained < 0: return
	MintAudio.play_sfx("item_coin_roll")
	update_market(false)
	_feedback("幸运硬币 · 获得 %d 金币" % gained)

func _input(event: InputEvent) -> void:
	if not is_instance_valid(owned_actions) or not event is InputEventMouseButton or not event.pressed: return
	if event.button_index != MOUSE_BUTTON_LEFT: return
	var cursor: Vector2 = get_canvas_transform().affine_inverse() * event.position
	if owned_actions.get_global_rect().has_point(cursor): return
	if is_instance_valid(owned_action_anchor) and owned_action_anchor.get_global_rect().has_point(cursor): return
	_hide_owned_actions()

func _update_owned_selection() -> void:
	for entry: Array in owned:
		var selected: bool = state.selected_kind == entry[1] and state.selected_key == entry[2]
		if entry[0] is MintCard: entry[0].select_visual(selected)
		else: entry[0].set_pressed_no_signal(selected)

func _page(shelf: String, direction: int) -> void:
	var target := clampi(int(pages[shelf]) + direction, 0, _page_count(shelf) - 1)
	if target == pages[shelf]: return
	MintAudio.play_sfx("mystery_page")
	pages[shelf] = target
	_render_shelf(shelf, true)

func _buy(offer: Dictionary, card: MintCard) -> void:
	if suspended or not state.has_offer(offer): return
	if state.catalog_selected:
		_catalog()
		return
	if state.buy(offer):
		MintAudio.play_sfx("shop_buy")
		for shelf: String in market_cards:
			for data: Array in market_cards[shelf]:
				_configure_listing(data[0], data[1])
		card.punch()
		card.punch_seal()
		_feedback("已购入 · " + card.caption.text)
		_render_owned()
		_update_actions()
	elif not offer.get("sold", false):
		MintAudio.play_sfx("ui_error")
		_feedback(state.run.shop_purchase_block(offer))
	_show_listing(offer, card)

func _lock(offer: Dictionary, card: MintCard) -> void:
	if suspended or offer.get("sold", false) or not state.has_offer(offer): return
	if state.catalog_selected:
		state.catalog_selected = false
		_update_actions()
		return
	# A pre-existing listing may be left behind after selling a conditional shooter.
	# Refuse a new reservation without reporting that a nonexistent lock was released.
	if offer.kind == "passive" and state.run.catalog.passives[offer.id].get("requires_projectile_plant", false) and not state.run.has_projectile_loadout() and not state.run.is_shop_offer_locked(offer):
		_feedback("当前阵容没有发射类植物")
		_show_listing(offer, card)
		return
	var replacing := not state.run.is_shop_offer_locked(offer) and state.run.locked_shop_offers.size() >= state.run.shop_lock_capacity()
	var locked := state.run.toggle_shop_lock(offer)
	MintAudio.play_sfx("ui_select" if locked else "ui_back")
	for shelf: String in market_cards:
		for data: Array in market_cards[shelf]:
			_configure_listing(data[0], data[1])
	if locked: card.punch_seal()
	var message := "已解锁" if not locked else ("已锁定 · 已替换最早锁货" if replacing else "已锁定 · 刷新和下次进店保留")
	_feedback("%s  %s" % [message, _lock_counter()])
	_show_listing(offer, card)

func _refresh() -> void:
	if state.catalog_selected:
		_catalog()
	elif state.refresh():
		MintAudio.play_sfx("shop_reroll")
		_clear_catalog_result()
		pages = {"passives": 0, "items": 0}
		update_market(true, true)
		_feedback("货架已刷新")

func _sell() -> void:
	var gained := state.sell()
	if gained > 0:
		MintAudio.play_sfx("coin_collect")
		update_market(false)
		_feedback("已出售 · +%d 金币" % gained)

func _discard() -> void:
	if state.discard():
		MintAudio.play_sfx("ui_back")
		update_market(false)
		_feedback("已丢弃道具")

func _catalog() -> void:
	var before := {}
	for shelf: String in pages: before[shelf] = state.offers[shelf].duplicate()
	if state.apply_catalog():
		MintAudio.play_sfx("shop_reroll")
		_clear_catalog_result()
		for shelf: String in pages:
			var indexes: Array[int] = []
			for index in state.offers[shelf].size():
				if state.offers[shelf][index] != before[shelf][index]: indexes.append(index)
			catalog_replaced[shelf] = indexes
			catalog_count += indexes.size()
		update_market(true, false, true)
		catalog_tween = create_tween()
		catalog_tween.tween_interval(2.2)
		catalog_tween.tween_callback(func() -> void:
			catalog_tween = null
			_clear_catalog_result()
			_update_catalog_ticket())
	elif state.catalog_selected:
		_update_catalog_ticket()

func _update_catalog_ticket() -> void:
	var armed := state.catalog_selected
	var eligible := state.catalog_target_count()
	trade_ticket.visible = armed or catalog_count > 0
	_update_bag_note()
	$Buttons/Catalog.visible = armed
	$Buttons/Catalog.disabled = eligible <= 0
	$Buttons/Catalog.text = "换货 · %d 件" % eligible if eligible > 0 else "暂无可换商品"
	if armed:
		$Buttons/Refresh.icon = null
		$Buttons/Refresh.text = "刷新 · 用目录"
		$Buttons/Refresh.disabled = eligible <= 0
		ticket_title.text = "购物目录"
		ticket_detail.text = "保留锁定和售罄品" if eligible > 0 else "当前无可换商品"
	elif catalog_count > 0:
		ticket_title.text = "已更换 %d 件" % catalog_count
		ticket_detail.text = "请看「新货」标签"

func _update_actions() -> void:
	var refresh := state.run.refresh_cost()
	if refresh == 0:
		$Buttons/Refresh.icon = null
		$Buttons/Refresh.text = "免费进货"
	else:
		$Buttons/Refresh.icon = preload("res://assets/effects/coin.png")
		$Buttons/Refresh.expand_icon = true
		$Buttons/Refresh.add_theme_constant_override("icon_max_width", 16)
		$Buttons/Refresh.text = "刷新 %d" % refresh
	$Buttons/Refresh.disabled = state.run.coins < refresh and not state.catalog_selected
	$Buttons/Sell.hide()
	$Buttons/Discard.hide()
	$Buttons/Sell.disabled = state.selected_key in ["", "trade_genius"]
	$Buttons/Sell.text = "选后出售" if $Buttons/Sell.disabled else "出售"
	$Buttons/Sell.tooltip_text = "贸易奇才 · 本店可出售一次"
	$Buttons/Discard.disabled = state.selected_kind != "item"
	_update_catalog_ticket()

func _coin_delta(amount: int) -> void:
	coin_delta_fx.burst(amount, Vector2(113, 23), CurrencyDelta.GOLD)
	_wallet_roll()

func _wallet_roll() -> void:
	if wallet_tween != null: wallet_tween.kill()
	wallet_tween = create_tween()
	wallet_tween.tween_method(_show_coins, shown_coins, float(state.run.coins), 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _show_coins(value: float) -> void:
	shown_coins = value
	var amount := str(roundi(value))
	var label := $Wallet/Coins as Label
	if label.text == amount: return
	label.text = amount
	Journal.fit_number(label, label.size.x - 6.0, 26)

func _lock_counter() -> String:
	return "%d/%d" % [state.run.locked_shop_offers.size(), state.run.shop_lock_capacity()]

func _default_hint() -> String:
	return "%s · 锁货 %s" % [DEFAULT_HINT, _lock_counter()]

func _feedback(message: String) -> void:
	if hint_tween != null: hint_tween.kill()
	$Hint.text = message
	hint_tween = create_tween()
	hint_tween.tween_interval(1.9)
	hint_tween.tween_callback(func() -> void: $Hint.text = _default_hint())

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE and not suspended:
		pause_requested.emit()
	elif event is InputEventMouseButton and event.pressed and not suspended:
		if event.button_index == MOUSE_BUTTON_RIGHT and state.catalog_selected:
			state.catalog_selected = false
			_update_actions()
		elif event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var pos := get_local_mouse_position()
			var local_x := pos.x - _last_ox
			if local_x >= 34 and local_x < 970 and pos.y >= 70 and pos.y < 430:
				_page("passives" if local_x < 522 else "items", -1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1)


