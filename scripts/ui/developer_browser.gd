extends Control
class_name MintDeveloperBrowser

signal back_requested
signal action_requested(entry: Dictionary, amount: int)

const BossFinish := preload("res://scripts/ui/boss_finish.gd")
const Journal := preload("res://scripts/ui/journal_trim.gd")
const ZOMBIE_GROUPS := {"normal": "普通", "special": "特殊", "elite": "精英", "boss": "Boss"}
const PRODUCT_FILTERS := ["全部被动能力", "植物相关 Buff", "植物无关 Buff", "主动道具"]
const ZOMBIE_FILTERS := ["全部僵尸", "普通僵尸", "特殊僵尸", "精英僵尸", "Boss"]
const FOLIO := preload("res://assets/ui/field_folio.png")
const INDEX_ART := Rect2(28, 103, 1038, 733)
const ENTRY_ART := Rect2(1101, 104, 544, 732)
const PREVIEW_SHADOW := preload("res://assets/combat/ground_shadow.svg")
const BOSS_ART := preload("res://assets/ui/boss_folio_inset.png")
# Frame stitching and copper studs occupy the outer 26 design pixels.
const INDEX_PAGE := Rect2(30, 70, 620, 464)
const ENTRY_PAGE := Rect2(661, 70, 309, 464)
const ZOMBIE_PORTRAIT := Rect2(723, 106, 185, 117)

var is_zombies := false
var entries: Array[Dictionary]
var tiles: Array[MintLibraryTile] = []
var shown: Array[MintLibraryTile] = []
var selected: MintLibraryTile
var eligible: Callable
var search: LineEdit
var categories: OptionButton
var list: ScrollContainer
var grid: GridContainer
var tally: Label
var empty: Label
var empty_art: TextureRect
var empty_hint: Label
var reset_filters: Button
var empty_preview: AtlasTexture
var art: TextureRect
var boss_inset: TextureRect
var default_boss_inset: Texture2D
var preview_shadow: TextureRect
var item_title: Label
var kind: Label
var details_heading: Label
var description: Label
var information: ScrollContainer
var feedback: Label
var action: Button
var quantity: SpinBox

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_folio_panel(INDEX_ART, INDEX_PAGE)
	_folio_panel(ENTRY_ART, ENTRY_PAGE)
	MintMaterials.decorate(self, "sign", Rect2(34, 7, 317, 57))
	Journal.board(self, Rect2(661, 11, 309, 48), 0.28, "DeveloperChapter")
	var heading := _label(self, "僵尸图鉴" if is_zombies else "发放商品", Rect2(52, 15, 281, 40), 27, HORIZONTAL_ALIGNMENT_CENTER)
	MintGardenText.carve(heading, 26)
	Journal.signed(heading, Vector2(42, 25), Vector2(239, 25), 0.81)
	var context := _label(self, "开发者模式  /  " + ("放置工具" if is_zombies else "能力与道具"), Rect2(685, 21, 261, 28), 15, HORIZONTAL_ALIGNMENT_CENTER)
	MintGardenText.copy(context, 15, Color("#f1deb2"))
	search = LineEdit.new()
	search.name = "Search"
	search.placeholder_text = "按名称或 ID 搜索"
	search.clear_button_enabled = true
	search.position = Vector2(62, 102)
	search.size = Vector2(556, 36)
	_buffer_search()
	add_child(search)
	categories = OptionButton.new()
	categories.name = "Categories"
	categories.position = Vector2(62, 145)
	categories.size = Vector2(230, 45)
	categories.add_theme_font_size_override("font_size", 15)
	categories.add_theme_icon_override("arrow", preload("res://assets/ui/catalog_chevron.svg"))
	categories.add_theme_constant_override("arrow_margin", 17)
	add_child(categories)
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var finish := categories.get_theme_stylebox(state).duplicate() as StyleBox
		finish.set_content_margin(SIDE_LEFT, 23.0)
		categories.add_theme_stylebox_override(state, finish)
	_style_catalog_menu(categories.get_popup())
	for group: String in ZOMBIE_FILTERS if is_zombies else PRODUCT_FILTERS: categories.add_item(group)
	tally = _label(self, "", Rect2(476, 153, 136, 28), 15, HORIZONTAL_ALIGNMENT_RIGHT)
	MintGardenText.copy(tally, 15, Color("#efd29f"))
	tally.draw.connect(func() -> void: Journal.rule(tally, Vector2(-168, 14), Vector2(21, 14)))
	list = MintGardenText.scrolling(self, Rect2(62, 201, 556, 296))
	list.name = "Results"
	grid = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 9)
	grid.add_theme_constant_override("v_separation", 10)
	list.add_child(grid)
	empty_art = MintBattleMaterials.picture(self, MintMaterials.emblem("item", "shopping_catalog"), Rect2(288, 206, 92, 80))
	empty_art.modulate = Color(0.89, 0.84, 0.71, 0.87)
	empty = _label(self, "没有找到匹配的条目", Rect2(66, 287, 535, 36), 21, HORIZONTAL_ALIGNMENT_CENTER)
	empty_hint = _label(self, "试试名称中的几个字，或清除筛选查看全部。", Rect2(66, 325, 535, 30), 15, HORIZONTAL_ALIGNMENT_CENTER)
	MintGardenText.copy(empty_hint, 15, Color("#b9b38c"))
	reset_filters = Button.new()
	reset_filters.name = "ResetFilters"
	reset_filters.text = "清除筛选"
	reset_filters.position = Vector2(261, 365)
	reset_filters.size = Vector2(146, 41)
	add_child(reset_filters)
	reset_filters.pressed.connect(_reset_filters)
	empty_preview = MintCard.frame_texture("slot")

	if is_zombies:
		var inset := AtlasTexture.new()
		inset.atlas = BOSS_ART
		inset.region = Rect2(10, 123, 1687, 689)
		inset.filter_clip = true
		default_boss_inset = inset
		boss_inset = MintBattleMaterials.picture(self, inset, Rect2(693, 101, 245, 123))
		boss_inset.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		boss_inset.hide()
		preview_shadow = MintBattleMaterials.picture(self, PREVIEW_SHADOW, Rect2(756, 207, 120, 16))
		preview_shadow.stretch_mode = TextureRect.STRETCH_SCALE
		preview_shadow.modulate.a = 0.58
	art = MintBattleMaterials.picture(self, null, (ZOMBIE_PORTRAIT if is_zombies else Rect2(723, 106, 185, 113)))
	art.name = "Preview"
	item_title = _label(self, "", Rect2(696, 228, 239, 33), 22, HORIZONTAL_ALIGNMENT_CENTER)
	kind = _label(self, "", Rect2(696, 262, 239, 24), 13, HORIZONTAL_ALIGNMENT_CENTER)
	details_heading = _label(self, "图鉴记录" if is_zombies else "效果说明", Rect2(697, 290, 237, 20), 13)
	MintGardenText.copy(details_heading, 13, Color("#f0cc90"))
	details_heading.draw.connect(func() -> void: Journal.rule(details_heading, Vector2(70, 11), Vector2(232, 11)))
	information = MintGardenText.scrolling(self, Rect2(697, 315, 237, 106 if is_zombies else 137))
	var stack := VBoxContainer.new()
	stack.size_flags_horizontal = SIZE_EXPAND_FILL
	information.add_child(stack)
	description = Label.new()
	MintGardenText.copy(description, 15)
	MintGardenText.words(description)
	stack.add_child(description)
	# At rest both edges break between lines, even when the text scrolls.
	var line_gap := description.get_theme_constant("line_spacing")
	var line_step := description.get_line_height() + line_gap
	var rows := floori((information.size.y + line_gap) / line_step)
	information.size.y = rows * line_step - line_gap
	var controls := HBoxContainer.new()
	controls.position = Vector2(697, 458)
	controls.size = Vector2(237, 42)
	controls.add_theme_constant_override("separation", 8)
	add_child(controls)
	if is_zombies:
		_label(self, "每次放置", Rect2(697, 431, 106, 22), 12)
		quantity = SpinBox.new()
		quantity.name = "Quantity"
		quantity.min_value = 1
		quantity.max_value = 30
		quantity.value = 1
		quantity.custom_minimum_size.x = 94
		quantity.tooltip_text = "每次左键放置的数量"
		controls.add_child(quantity)
	action = Button.new()
	action.name = "Confirm"
	action.text = "开始放置" if is_zombies else "领取"
	action.custom_minimum_size.y = 39
	action.size_flags_horizontal = SIZE_EXPAND_FILL
	controls.add_child(action)
	MintGardenFinish.primary(action)
	MintGardenFinish.legible_disabled(action)
	action.pressed.connect(_activate)
	var back := Button.new()
	back.name = "Back"
	back.position = Vector2(36, 548)
	back.size = Vector2(176, 40)
	back.text = "返回开发者菜单"
	add_child(back)
	back.pressed.connect(back_requested.emit)
	Journal.board(self, Rect2(226, 545, 744, 46), 0.24, "DeveloperMessage")
	feedback = _label(self, "", Rect2(255, 552, 686, 31), 14)
	feedback.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_build_tiles()
	search.text_changed.connect(func(_text: String) -> void: _update())
	categories.item_selected.connect(func(_index: int) -> void: _update())
	_update()

func _build_tiles() -> void:
	for entry: Dictionary in entries:
		var tile := MintLibraryTile.new()
		tile.entry = entry
		grid.add_child(tile)
		tiles.append(tile)
		tile.pressed.connect(_pick.bind(tile))
		if not is_zombies: tile.double_pressed.connect(_take.bind(tile))

# Only used when a newly granted passive changes the currently eligible firing roles.
func replace_entries(updated: Array[Dictionary]) -> void:
	var prior: Dictionary = selected.entry if is_instance_valid(selected) else {}
	selected = null
	for tile: MintLibraryTile in tiles:
		grid.remove_child(tile)
		tile.queue_free()
	tiles.clear()
	shown.clear()
	entries = updated
	_build_tiles()
	_update()
	for tile: MintLibraryTile in shown:
		if tile.entry.get("id") == prior.get("id") and tile.entry.get("rarity") == prior.get("rarity"):
			_pick(tile)
			break

func _buffer_search() -> void:
	# The built-in clear button lives inside the style's content margins.
	for key: String in ["normal", "read_only", "focus"]:
		var rim := StyleBoxFlat.new()
		rim.set_corner_radius_all(6)
		rim.set_content_margin(SIDE_LEFT, 14)
		rim.set_content_margin(SIDE_RIGHT, 12)
		rim.set_border_width_all(1)
		rim.bg_color = Color("#1b271c")
		rim.border_color = Color("#917b4e")
		if key == "focus":
			rim.draw_center = false
			rim.border_color = Color("#f5cc84")
		search.add_theme_stylebox_override(key, rim)
	search.add_theme_color_override("font_placeholder_color", Color("#c8c7a0"))

func _style_catalog_menu(menu: PopupMenu) -> void:
	var wood := StyleBoxTexture.new()
	wood.texture = preload("res://assets/ui/catalog_surface.svg")
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		wood.set_texture_margin(side, 18.0)
		wood.set_content_margin(side, 17.0)
	menu.add_theme_stylebox_override("panel", wood)
	menu.add_theme_icon_override("radio_checked", preload("res://assets/ui/catalog_pin_selected.svg"))
	menu.add_theme_icon_override("radio_unchecked", preload("res://assets/ui/catalog_pin_recess.svg"))
	menu.add_theme_constant_override("h_separation", 9)
	menu.add_theme_constant_override("v_separation", 13)

func _folio_panel(region: Rect2, bounds: Rect2) -> void:
	var frame := NinePatchRect.new()
	frame.texture = FOLIO
	frame.region_rect = region
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.position = bounds.position
	frame.scale = Vector2.ONE * 0.53
	frame.size = bounds.size / frame.scale
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		frame.set_patch_margin(side, 49)
	add_child(frame)

func _label(parent: Node, value: String, rect: Rect2, points := 16, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var line := Label.new()
	line.position = rect.position
	line.size = rect.size
	line.text = value
	line.horizontal_alignment = align
	line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	MintGardenText.copy(line, points)
	parent.add_child(line)
	return line

func _update() -> void:
	var query := search.text.strip_edges().to_lower()
	var group := categories.selected
	shown.clear()
	for tile: MintLibraryTile in tiles:
		var entry: Dictionary = tile.entry
		var same: bool = group == int(entry.group) or (group == 0 and (is_zombies or int(entry.group) != 3))
		var matches := query.is_empty() or query in String(entry.name).to_lower() or query in String(entry.id).to_lower()
		tile.visible = same and matches
		if tile.visible: shown.append(tile)
	list.scroll_vertical = 0
	empty.visible = shown.is_empty()
	empty_art.visible = empty.visible
	empty_hint.visible = empty.visible
	reset_filters.visible = empty.visible
	tally.text = ("%d 种僵尸" if is_zombies else "%d 张卡片") % shown.size()
	feedback.text = "选好数量后，回草坪左键放置 · 右键取消" if is_zombies else "单击查看完整效果 · 双击领取"
	_pick(null if shown.is_empty() else shown[0])

func _pick(tile: MintLibraryTile) -> void:
	if is_instance_valid(selected): selected.set_chosen(false)
	selected = tile
	art.texture = empty_preview if tile == null else tile.entry.art
	if is_zombies and tile != null: BossFinish.ink(art, art.texture)
	else: BossFinish.clear(art)
	art.modulate = Color(0.87, 0.84, 0.71, 0.79) if tile == null else Color.WHITE
	if preview_shadow != null:
		var boss: bool = tile != null and tile.entry.group == 4
		boss_inset.visible = boss
		boss_inset.texture = tile.entry.get("backdrop", default_boss_inset) if boss else default_boss_inset
		var airborne: bool = boss and tile.entry.id == "winged"
		var box := Rect2(699, 106, 233, 103 if airborne else 114) if boss else ZOMBIE_PORTRAIT
		art.position = box.position
		art.size = box.size
		preview_shadow.visible = tile != null
		preview_shadow.modulate.a = 0.34 if airborne else 0.58
	details_heading.visible = tile != null
	item_title.text = "等待选择" if tile == null else tile.entry.name
	MintGardenText.copy(item_title, 22, Journal.NAME_INK.get(tile.entry.style, MintGardenText.PAPER) if tile != null else MintGardenText.MUTED)
	kind.text = "卡片详情会显示在这里" if tile == null else tile.entry.tag
	if tile == null: MintGardenText.copy(kind, 13)
	if tile != null:
		tile.set_chosen(true)
		MintGardenText.copy(kind, 13, MintLibraryTile.COLORS[tile.entry.style])
	description.text = "" if tile == null else tile.entry.details
	information.scroll_vertical = 0
	refresh_action()

func _reset_filters() -> void:
	search.text = ""
	categories.select(0)
	_update()
	search.grab_focus()

func refresh_action() -> void:
	var reason: String = eligible.call(selected.entry) if selected != null and eligible.is_valid() else ""
	action.disabled = selected == null or not reason.is_empty()
	action.tooltip_text = reason
	if not is_zombies:
		action.text = "已拥有" if reason.begins_with("已拥有") else ("暂不可领取" if not reason.is_empty() else "领取")
	if quantity != null: quantity.editable = selected != null

func report(message: String) -> void:
	feedback.text = message
	refresh_action()

func _take(tile: MintLibraryTile) -> void:
	if tile != selected: _pick(tile)
	_activate()

func _activate() -> void:
	if selected == null: return
	if action.disabled:
		if not action.tooltip_text.is_empty(): report(action.tooltip_text)
		return
	action_requested.emit(selected.entry, int(quantity.value) if quantity != null else 1)
