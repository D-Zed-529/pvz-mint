extends Control
class_name MintAlmanacOverlay
## Practical in-game almanac (accessible from Esc pause menu):
## Plants, Zombies & Bosses, Passives, Active Items, and Yard Achievements.

signal closed

const Journal := preload("res://scripts/ui/journal_trim.gd")
const BOSS_BRIEFING := preload("res://scripts/campaign/boss_briefing.gd")
const ELITE := preload("res://scripts/campaign/elite_levels.gd")
const WISDOM := preload("res://scripts/campaign/wisdom.gd")
const PLANT_ROLES := preload("res://scripts/ui/seed_table.gd").ROLES
const SHORT_RARITY := {"white": "白", "blue": "蓝", "purple": "紫", "gold": "金"}

const ZOMBIE_INFO := [
	["normal", "普通僵尸", "常规基础僵尸，沿单行稳步逼近。"],
	["conehead", "路障僵尸", "头戴路障，生命值约为普通僵尸的两倍。"],
	["buckethead", "铁桶僵尸", "头戴铁桶，防御极高，前期需集中火力或用爆发植物处理。"],
	["imp", "小鬼僵尸", "体型小巧但移速极快、啃咬频率高，常由巨人掷向后排。"],
	["pole_vault", "撑杆僵尸", "快速助跑并跳过遇到的第一株普通植物，可被高坚果拦下。"],
	["exploder", "爆炸僵尸", "接触植物后自爆摧毁目标，同时波及同格其他僵尸。"],
	["newspaper", "读报僵尸", "报纸被打碎后短暂惊愕，随即狂暴大幅提升移速与咬速。"],
	["football", "橄榄球僵尸", "高血高移速的重装冲锋手，对单路防线压迫力极强。"],
	["wild_dog", "野狗", "「狗群」精英词缀与无尽模式登场，血量减半但移速与咬速翻倍。"],
	["backup_dancer", "伴舞僵尸", "由舞王召唤或舞阵事件结阵登场，步伐轻快。"],
]

const BOSS_IDS := ["gargantuar", "dancer", "winged", "miner", "writer"]

var run: MintRun
var earned_achievements: Dictionary = {}
var wisdom_abilities: Dictionary = {}
var current_tab := "plants"
var owned_only := false
var content_box: VBoxContainer
var tab_buttons: Dictionary = {}
var ach_tip: PanelContainer
var ach_tip_title: Label
var ach_tip_desc: Label

func build(campaign: MintRun, unlocked_ach: Dictionary = {}, wisdom_flags: Dictionary = {}) -> void:
	run = campaign
	earned_achievements = unlocked_ach.duplicate(true)
	if not wisdom_flags.is_empty():
		wisdom_abilities = WISDOM.effects(wisdom_flags).get("abilities", {}).duplicate()
	elif run != null and not run.wisdom.is_empty():
		wisdom_abilities = run.wisdom.get("abilities", {}).duplicate()
	else:
		wisdom_abilities = {}
	name = "AlmanacOverlay"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.08, 0.06, 0.78)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(884, 524)
	var box := StyleBoxFlat.new()
	box.bg_color = Color("#1a251ef8")
	box.border_color = Color("#dab673d0")
	box.set_border_width_all(2)
	box.set_corner_radius_all(12)
	box.set_content_margin_all(18)
	frame.add_theme_stylebox_override("panel", box)
	center.add_child(frame)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	frame.add_child(root)

	# Header bar
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	root.add_child(header)
	var title := Label.new()
	title.text = "庭院图鉴"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	MintGardenText.copy(title, 26, Color("#fff0c6"))
	title.add_theme_color_override("font_outline_color", Color("#192217"))
	title.add_theme_constant_override("outline_size", 3)
	header.add_child(title)
	var close_btn := Button.new()
	close_btn.text = "返回  Esc"
	close_btn.custom_minimum_size = Vector2(114, 34)
	close_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	MintGardenFinish.secondary(close_btn)
	MintGardenFinish.focus_ring(close_btn)
	close_btn.pressed.connect(func() -> void:
		MintAudio.play_sfx("ui_back")
		closed.emit())
	header.add_child(close_btn)

	# Tab strip
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	root.add_child(tabs)
	for spec: Array in [
		["plants", "植物档案"],
		["zombies", "僵尸与 Boss"],
		["passives", "被动能力"],
		["items", "主动道具"],
		["achievements", "庭院成就"],
	]:
		var btn := Button.new()
		btn.text = String(spec[1])
		btn.toggle_mode = true
		btn.custom_minimum_size = Vector2(126, 34)
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		MintGardenFinish.secondary(btn)
		var key := String(spec[0])
		btn.pressed.connect(func() -> void:
			MintAudio.play_sfx("ui_select")
			_select_tab(key))
		tabs.add_child(btn)
		tab_buttons[key] = btn

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)

	content_box = VBoxContainer.new()
	content_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_box.add_theme_constant_override("separation", 8)
	scroll.add_child(content_box)

	_build_ach_tip()
	_select_tab("plants")

func _select_tab(tab: String) -> void:
	current_tab = tab
	if is_instance_valid(ach_tip): ach_tip.hide()
	for k: String in tab_buttons:
		var b: Button = tab_buttons[k]
		var active := k == tab
		b.set_pressed_no_signal(active)
		var st := _card_style(Color("#3a4e32f0") if active else Color("#1f2c22e0"),
			Color("#f2cd7ee8") if active else Color("#8f866980"))
		st.set_content_margin_all(5)
		b.add_theme_stylebox_override("normal", st)
		b.add_theme_stylebox_override("pressed", st)
		b.add_theme_stylebox_override("hover", _card_style(Color("#465d3cf2"), Color("#ffe098f0")))
		b.add_theme_color_override("font_color", Color("#fff2c8") if active else Color("#c9cfb8"))
		b.add_theme_color_override("font_pressed_color", Color("#fff2c8"))
		b.add_theme_color_override("font_hover_color", Color("#fff7dc"))
	for child in content_box.get_children():
		content_box.remove_child(child)
		child.queue_free()
	match tab:
		"plants": _render_plants()
		"zombies": _render_zombies()
		"passives": _render_passives()
		"items": _render_items()
		"achievements": _render_achievements()

func _card_style(tint := Color("#233227e6"), border := Color("#b79a637a")) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = tint
	st.border_color = border
	st.set_border_width_all(1)
	st.set_corner_radius_all(8)
	st.set_content_margin_all(10)
	return st

func _render_plants() -> void:
	var catalog: MintCatalog = run.catalog if run != null else Library.catalog
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	content_box.add_child(grid)
	for pid: String in catalog.plants:
		var def: Dictionary = catalog.plants[pid]
		var in_loadout := run != null and pid in run.plant_loadout
		var panel := PanelContainer.new()
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		panel.add_theme_stylebox_override("panel", _card_style(
			Color("#273a2be8") if in_loadout else Color("#202c23d8"),
			Color("#d9b974a8") if in_loadout else Color("#8f866960")))
		grid.add_child(panel)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		panel.add_child(row)
		var pic := TextureRect.new()
		pic.texture = Library.plant_art(pid)
		pic.custom_minimum_size = Vector2(52, 52)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(pic)
		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.add_theme_constant_override("separation", 2)
		row.add_child(vb)
		var top := Label.new()
		top.text = "%s%s   ·   %d 阳光   ·   %.1f 秒冷却" % [
			def.name, "（已上阵）" if in_loadout else "", int(def.cost), float(def.cooldown) / 1000.0]
		MintGardenText.copy(top, 14, Color("#ffe8b6"))
		vb.add_child(top)
		var desc := Label.new()
		desc.text = String(PLANT_ROLES.get(pid, "基础防线植物"))
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		MintGardenText.copy(desc, 13, Color("#dde2cf"))
		vb.add_child(desc)

static func _zombie_portrait(id: String) -> Texture2D:
	var portrait := "zombie" if id == "normal" else ("dancing" if id == "dancer" else id)
	return MintZombieVisuals.preview(id, portrait)

func _render_zombies() -> void:
	var sec1 := Label.new()
	sec1.text = "五位首领（Boss）机制"
	MintGardenText.copy(sec1, 16, Color("#f7cc85"))
	content_box.add_child(sec1)
	for bid: String in BOSS_IDS:
		var panel := PanelContainer.new()
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		panel.add_theme_stylebox_override("panel", _card_style(Color("#32222ae6"), Color("#d68e7496")))
		content_box.add_child(panel)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		panel.add_child(row)
		var frame := PanelContainer.new()
		frame.custom_minimum_size = Vector2(64, 64)
		frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var fstyle := _card_style(Color("#20141be6"), Color("#c7856b80"))
		fstyle.set_content_margin_all(4)
		frame.add_theme_stylebox_override("panel", fstyle)
		row.add_child(frame)
		var pic := TextureRect.new()
		pic.texture = _zombie_portrait(bid)
		pic.custom_minimum_size = Vector2(54, 54)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		frame.add_child(pic)
		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		vb.add_theme_constant_override("separation", 3)
		row.add_child(vb)
		var head := Label.new()
		head.text = "%s僵尸" % String(BOSS_BRIEFING.BOSS_NAMES.get(bid, bid))
		MintGardenText.copy(head, 15, Color("#ffd4a8"))
		vb.add_child(head)
		var body := Label.new()
		body.text = String(BOSS_BRIEFING.BOSS_TIPS.get(bid, ""))
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		MintGardenText.copy(body, 13, Color("#e8dfd8"))
		vb.add_child(body)

	var sec2 := Label.new()
	sec2.text = "常规与特殊僵尸"
	MintGardenText.copy(sec2, 16, Color("#f7cc85"))
	content_box.add_child(sec2)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	content_box.add_child(grid)
	for item: Array in ZOMBIE_INFO:
		var zid := String(item[0])
		var panel := PanelContainer.new()
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		panel.add_theme_stylebox_override("panel", _card_style())
		grid.add_child(panel)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		panel.add_child(row)
		var frame := PanelContainer.new()
		frame.custom_minimum_size = Vector2(54, 54)
		frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var fstyle := _card_style(Color("#19241ce6"), Color("#8e997a70"))
		fstyle.set_content_margin_all(4)
		frame.add_theme_stylebox_override("panel", fstyle)
		row.add_child(frame)
		var pic := TextureRect.new()
		pic.texture = _zombie_portrait(zid)
		pic.custom_minimum_size = Vector2(44, 44)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		frame.add_child(pic)
		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		vb.add_theme_constant_override("separation", 2)
		row.add_child(vb)
		var head := Label.new()
		head.text = String(item[1])
		MintGardenText.copy(head, 14, Color("#ffe8b6"))
		vb.add_child(head)
		var desc := Label.new()
		desc.text = String(item[2])
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		MintGardenText.copy(desc, 13, Color("#d8dfcc"))
		vb.add_child(desc)

static func _tier_values_line(catalog: MintCatalog, id: String, def: Dictionary) -> String:
	var rarities: Array = def.get("rarities", [])
	if rarities.size() <= 1: return ""
	var labels := PackedStringArray()
	for r: String in rarities:
		labels.append(String(SHORT_RARITY.get(r, r)))
	if id == "explosive_wallnut":
		return "档位（白/蓝/紫/金）：减冷 1/2/3/4 秒 · 炸伤 25%/50%/75%/100%"
	if id == "dense_fog":
		return "档位（白/蓝/紫/金）：小喷/胆小穿透 +1/2/3/4 · 大喷/忧郁射程 +20%/40%/60%/100%"
	if id == "butter_splash":
		return "档位（紫/金）：同格控制 / 周围 3×3 格控制"
	var raw_desc := String(def.get("description", ""))
	var has_percent := raw_desc.contains("{percent}")
	var has_value := raw_desc.contains("{value}")
	if not has_percent and not has_value:
		return "可选品质：" + " / ".join(labels)
	var is_percent := has_percent and not has_value
	var vals := PackedStringArray()
	for r: String in rarities:
		var amount: Variant = catalog.value(def, r)
		if id == "shopping_catalog" and r == "gold":
			vals.append("全部")
		elif amount is Array:
			vals.append("%d～%d" % [int(amount[0]), int(amount[1])])
		elif is_percent:
			vals.append("%d%%" % int(roundf(float(amount) * 100.0)))
		elif amount is float and not is_equal_approx(amount, roundf(amount)):
			vals.append("%.2f" % amount if absf(amount * 10.0 - roundf(amount * 10.0)) > 0.01 else "%.1f" % amount)
		else:
			vals.append(str(amount))
	return "档位（%s）：%s" % ["/".join(labels), " / ".join(vals)]

func _render_passives() -> void:
	var catalog: MintCatalog = run.catalog if run != null else Library.catalog
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 10)
	content_box.add_child(bar)
	if run != null:
		var filter_btn := Button.new()
		filter_btn.text = "显示模式：仅本轮已持有 (%d)" % run.passives.size() if owned_only else "显示模式：全部被动 (%d)" % catalog.passives.size()
		filter_btn.custom_minimum_size = Vector2(238, 30)
		filter_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		MintGardenFinish.secondary(filter_btn)
		filter_btn.pressed.connect(func() -> void:
			MintAudio.play_sfx("ui_select")
			owned_only = not owned_only
			_select_tab("passives"))
		bar.add_child(filter_btn)
		var hint := Label.new()
		hint.text = "未持有项默认展示满级效果，附各品质档位数值"
		MintGardenText.copy(hint, 13, Color("#b8c2a8"))
		bar.add_child(hint)
	else:
		owned_only = false
		var summary := Label.new()
		summary.text = "共 %d 项被动能力（多品质项默认展示满级传说效果，附各档位数值）" % catalog.passives.size()
		MintGardenText.copy(summary, 13, Color("#d4c99e"))
		bar.add_child(summary)

	var ids: Array = run.passive_ids_by_quality() if (owned_only and run != null) else catalog.passives.keys()
	if not owned_only:
		ids.sort_custom(func(a: String, b: String) -> bool:
			var ra: Array = catalog.passives[a].rarities
			var rb: Array = catalog.passives[b].rarities
			var oa := run != null and run.has_passive(a)
			var ob := run != null and run.has_passive(b)
			if oa != ob: return oa
			var ga := ra == ["gold"]
			var gb := rb == ["gold"]
			if ga != gb: return ga
			return a < b)
	if ids.is_empty():
		var empty := Label.new()
		empty.text = "本轮暂未获得任何被动能力。"
		MintGardenText.copy(empty, 14, Color("#c7c7b2"))
		content_box.add_child(empty)
		return
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	content_box.add_child(grid)
	for id: String in ids:
		var def: Dictionary = catalog.passives[id]
		var has_it := run != null and run.has_passive(id)
		var rarity: String = run.passives[id] if has_it else String(def.rarities.back())
		var wisdom_gated := WISDOM.requires_upgrade(id, "gold")
		var wisdom_lit := bool(wisdom_abilities.get(id, false))
		var panel := PanelContainer.new()
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		panel.add_theme_stylebox_override("panel", _card_style(
			Color("#27392ae8") if has_it else Color("#1e2921d8"),
			Journal.NAME_INK.get(rarity, Color("#b79a63")) * Color(1, 1, 1, 0.65 if has_it else 0.35)))
		grid.add_child(panel)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		panel.add_child(row)
		var icon := TextureRect.new()
		icon.texture = MintMaterials.compact_emblem("passive", id)
		icon.custom_minimum_size = Vector2(36, 36)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(icon)
		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.add_theme_constant_override("separation", 2)
		row.add_child(vb)
		var head := Label.new()
		var rank_tag: String = str(MintGardenFinish.RANK.get(rarity, rarity))
		var status_tag := ""
		if has_it:
			status_tag = " · 已持有（%s）" % rank_tag
		elif wisdom_gated:
			status_tag = " · 智慧树已解锁" if wisdom_lit else " · 待智慧树点亮"
		elif def.rarities.size() == 1:
			status_tag = " · 仅%s" % rank_tag
		else:
			status_tag = " · 满级（%s）" % rank_tag
		head.text = "%s%s" % [def.name, status_tag]
		var head_col: Color = Journal.NAME_INK.get(rarity, Color("#f2e5be"))
		if wisdom_gated and not wisdom_lit and not has_it:
			head_col = Color("#b3a17a")
		MintGardenText.copy(head, 14, head_col)
		vb.add_child(head)
		var desc := Label.new()
		desc.text = catalog.description(def, rarity)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		MintGardenText.copy(desc, 12, Color("#d8dfcd"))
		vb.add_child(desc)
		var tiers := _tier_values_line(catalog, id, def)
		if not tiers.is_empty():
			var tier_lbl := Label.new()
			tier_lbl.text = tiers
			tier_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			MintGardenText.copy(tier_lbl, 11, Color("#b9c49f"))
			vb.add_child(tier_lbl)

func _render_items() -> void:
	var catalog: MintCatalog = run.catalog if run != null else Library.catalog
	var note := Label.new()
	note.text = "主动道具默认展示满级（传说）效果，下方列出白/蓝/紫/金各档位数值"
	MintGardenText.copy(note, 13, Color("#d4c99e"))
	content_box.add_child(note)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	content_box.add_child(grid)
	for id: String in catalog.items:
		var def: Dictionary = catalog.items[id]
		var top_rarity: String = String(def.rarities.back())
		var rank_tag: String = str(MintGardenFinish.RANK.get(top_rarity, top_rarity))
		var panel := PanelContainer.new()
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		panel.add_theme_stylebox_override("panel", _card_style())
		grid.add_child(panel)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		panel.add_child(row)
		var icon := TextureRect.new()
		icon.texture = MintMaterials.compact_emblem("item", id)
		icon.custom_minimum_size = Vector2(40, 40)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(icon)
		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.add_theme_constant_override("separation", 2)
		row.add_child(vb)
		var head := Label.new()
		head.text = "%s · %s" % [def.name, ("仅" + rank_tag) if def.rarities.size() == 1 else ("满级（%s）" % rank_tag)]
		MintGardenText.copy(head, 14, Color("#ffe8b6"))
		vb.add_child(head)
		var desc := Label.new()
		desc.text = catalog.description(def, top_rarity)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		MintGardenText.copy(desc, 13, Color("#d8dfcd"))
		vb.add_child(desc)
		var tiers := _tier_values_line(catalog, id, def)
		if not tiers.is_empty():
			var tier_lbl := Label.new()
			tier_lbl.text = tiers
			tier_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			MintGardenText.copy(tier_lbl, 11, Color("#b9c49f"))
			vb.add_child(tier_lbl)

func _render_achievements() -> void:
	var all := MintAchievements.catalog()
	var unlocked_count := 0
	for spec: Dictionary in all:
		if bool(earned_achievements.get(spec.id, false)): unlocked_count += 1
	var summary := Label.new()
	summary.text = "当前后院已解锁  %d / %d  项成就（每项首次解锁奖励 +1 袋肥料）" % [unlocked_count, all.size()]
	MintGardenText.copy(summary, 14, Color("#f7d594"))
	content_box.add_child(summary)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	content_box.add_child(grid)
	for spec: Dictionary in all:
		var is_lit := bool(earned_achievements.get(spec.id, false))
		var panel := PanelContainer.new()
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		panel.add_theme_stylebox_override("panel", _card_style(
			Color("#2a263de8") if is_lit else Color("#1c221fd4"),
			Color("#e9c272b0") if is_lit else Color("#6a706560")))
		grid.add_child(panel)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		panel.add_child(row)
		var badge := MintAchievementBadge.new()
		badge.setup(spec, is_lit, false, 40.0)
		badge.badge_hovered.connect(_show_ach_tip)
		badge.badge_exited.connect(_hide_ach_tip)
		row.add_child(badge)
		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.add_theme_constant_override("separation", 2)
		row.add_child(vb)
		var head := Label.new()
		head.text = "%s   ·   %s" % [String(spec.title), "已解锁 (+1 肥料)" if is_lit else "未解锁"]
		MintGardenText.copy(head, 14, Color("#ffdf94") if is_lit else Color("#9ba39a"))
		vb.add_child(head)
		var desc := Label.new()
		desc.text = String(spec.desc)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		MintGardenText.copy(desc, 12, Color("#e4dfd5") if is_lit else Color("#8f958f"))
		vb.add_child(desc)

func _build_ach_tip() -> void:
	ach_tip = PanelContainer.new()
	ach_tip.z_index = 60
	ach_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ach_tip.add_theme_stylebox_override("panel", _card_style(Color("#241c38fa"), Color("#e8c17ee0")))
	ach_tip.hide()
	add_child(ach_tip)
	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 3)
	ach_tip.add_child(vb)
	ach_tip_title = Label.new()
	ach_tip_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	MintGardenText.copy(ach_tip_title, 14, Color("#ffdf94"))
	vb.add_child(ach_tip_title)
	ach_tip_desc = Label.new()
	ach_tip_desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ach_tip_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ach_tip_desc.custom_minimum_size = Vector2(220, 0)
	MintGardenText.copy(ach_tip_desc, 12, Color("#efe8dc"))
	vb.add_child(ach_tip_desc)

func _show_ach_tip(badge: MintAchievementBadge, spec: Dictionary) -> void:
	if not is_instance_valid(ach_tip): return
	ach_tip_title.text = "%s · +1 肥料" % String(spec.get("title", ""))
	ach_tip_desc.text = String(spec.get("desc", ""))
	ach_tip.reset_size()
	var rect := get_global_transform().affine_inverse() * badge.get_global_rect()
	ach_tip.position = Vector2(
		clampf(rect.end.x + 8.0, 14.0, size.x - ach_tip.size.x - 14.0),
		clampf(rect.position.y - 6.0, 14.0, size.y - ach_tip.size.y - 14.0))
	ach_tip.show()

func _hide_ach_tip(_badge: MintAchievementBadge) -> void:
	if is_instance_valid(ach_tip): ach_tip.hide()
