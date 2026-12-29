extends Control
class_name MintSeedTable

signal accepted(ids: Array)
signal back_requested

const CARD := preload("res://scenes/components/garden_card.tscn")
const WOOD := preload("res://assets/ui/seed_bench_wood.png")
const DOSSIER := Rect2(15, 72, 605, 862)
const SIGN := Rect2(640, 179, 889, 187)
const FELT := Rect2(630, 476, 893, 391)
const ROLES := {
	"peashooter": "远程输出 · 发射直线豌豆，攻击本行前方。",
	"sunflower": "阳光生产 · 种下 3 秒后产出第一颗阳光。",
	"wallnut": "前排阻挡 · 挡住僵尸，保护同排植物。",
	"squash": "近身爆发 · 蓄力起跳，砸向同一行最近的敌人。",
	"cherry_bomb": "范围爆发 · 爆炸覆盖种植格周围 3×3 格。",
	"potato_mine": "伏击 · 8 秒出土，适合提前布防。",
	"chomper": "近身吞食 · 吞下前方非 Boss 敌人，然后消化。",
	"jalapeno": "全行爆发 · 对种植行的敌人造成伤害。",
	"starfruit": "交叉火力 · 向左、上、下和右侧两条斜线射击。",
	"corn_thrower": "抛物线攻击 · 把玉米粒投向目标附近。",
	"watermelon": "重型抛投 · 西瓜直击目标，碎瓜溅射落点周围 3×3 格。",
	"coffee_shroom": "叠种升级 · 同格重复种植可升级：小喷菇→胆小菇→大喷菇，获金能力升忧郁菇。"
}

var choices: Array = []
var default_choices: Array = []
var save_default_action: Callable
var page := 0
var picked: Dictionary = {}
var slots: Array[MintRosterSlot] = []
var focused := ""
var flight_layer: Control
var slot_hint: Label
var _last_ox := 0.0
const PAGE_SIZE := 12

func _ready() -> void:
	$Greenhouse.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var air := Node2D.new()
	add_child(air)
	move_child(air, 1)
	MintAtmosphere.drift(air, Vector2(12, 104), 4)
	MintAtmosphere.drift(air, Vector2(608, 676), 5)
	_bench_picture(SIGN, Rect2(29, 8, 273, 57), $Heading)
	_bench_picture(DOSSIER, Rect2(688, 32, 285, 405), $Detail)
	_felt(Rect2(28, 66, 638, 330), $Subtitle)
	_felt(Rect2(28, 435, 944, 106), $Tray)
	_bench_picture(SIGN, Rect2(30, 394, 194, 42), $Count)
	MintGardenText.carve($Heading, 25)
	MintGardenText.carve($Count, 16)
	MintGardenText.copy($Subtitle, 15)
	MintGardenText.copy($Detail/Kicker, 13, Color("#5d6841"))
	MintGardenText.copy($Detail/Name, 25, MintGardenText.INK)
	MintGardenText.copy($Detail/Stats, 15, Color("#784c22"))
	MintGardenText.copy($Detail/RoleTitle, 16, Color("#42613b"))
	MintGardenText.copy($Detail/Role, 14, MintGardenText.INK)
	slot_hint = MintBattleMaterials.label(self, Rect2(239, 397, 266, 38), 14, MintGardenText.PAPER)
	slot_hint.text = "空位 · 选择上方种子加入编队"
	slot_hint.hide()
	MintGardenFinish.primary($Bottom/Start)
	MintGardenFinish.legible_disabled($Bottom/Start)
	MintGardenFinish.secondary($Bottom/Back)
	MintGardenFinish.secondary($Bottom/Fill)
	MintGardenFinish.secondary($Bottom/SaveDefault)
	MintGardenFinish.focus_ring($Bottom/Back)
	MintGardenFinish.focus_ring($Bottom/Fill)
	MintGardenFinish.focus_ring($Bottom/SaveDefault)
	MintGardenText.copy($Bottom/Status, 13, Color("#382914"))
	$Bottom/SaveDefault.visible = save_default_action.is_valid()
	$Bottom/Back.pressed.connect(func() -> void:
		MintAudio.play_sfx("ui_back")
		back_requested.emit())
	$Bottom/Fill.pressed.connect(_fill)
	$Bottom/SaveDefault.pressed.connect(_save_default)
	$Bottom/Start.pressed.connect(func() -> void:
		MintAudio.play_sfx("ui_click")
		accepted.emit(choices.duplicate()))
	$Page/Prev.pressed.connect(_flip.bind(-1))
	$Page/Next.pressed.connect(_flip.bind(1))
	flight_layer = $Flights
	for index in Library.catalog.tuning.PLANT_LOADOUT_SIZE:
		var slot := MintRosterSlot.new()
		slot.custom_minimum_size = Vector2(81, 74)
		slot.index = index
		$Tray.add_child(slot)
		slot.pressed.connect(_remove.bind(index))
		slot.swapped.connect(_move)
		slot.pointed.connect(_detail)
		slot.mouse_entered.connect(func() -> void: slot_hint.visible = slot.id.is_empty() and not get_viewport().gui_is_dragging())
		slot.mouse_exited.connect(slot_hint.hide)
		slots.append(slot)
	preload("res://scripts/ui/yard_finish.gd").bind_seeds(self)
	resized.connect(_sync_widescreen)
	_sync_widescreen()
	_render_page()
	_update_tray()
	if not picked.is_empty(): _detail(picked.values()[0])

func _sync_widescreen() -> void:
	var vp := size.x if size.x > 0.0 else get_viewport_rect().size.x
	var ox := floorf(maxf(0.0, (vp - 1000.0) * 0.5))
	var dx := ox - _last_ox
	if is_zero_approx(dx): return
	_last_ox = ox
	for child in get_children():
		if child == $Greenhouse or child == $Flights: continue
		if child is Control: (child as Control).position.x += dx
		elif child is Node2D: (child as Node2D).position.x += dx

func _bench_picture(region: Rect2, area: Rect2, below: Control) -> void:
	var art := AtlasTexture.new()
	art.atlas = WOOD
	art.region = region
	art.filter_clip = true
	var picture := MintBattleMaterials.picture(self, art, area)
	move_child(picture, below.get_index())

func _felt(area: Rect2, below: Control) -> void:
	var frame := NinePatchRect.new()
	frame.texture = WOOD
	frame.region_rect = FELT
	frame.position = area.position
	frame.scale = Vector2.ONE * 0.52
	frame.size = area.size / frame.scale
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		frame.set_patch_margin(side, 43)
	add_child(frame)
	move_child(frame, below.get_index())

func _render_page() -> void:
	for child in $Candidates.get_children():
		$Candidates.remove_child(child)
		child.queue_free()
	picked.clear()
	var available := Library.catalog.plants.keys()
	# Keep the newcomer visible with the original roster, without changing tray capacity.
	var compact := available.size() > 10
	$Candidates.columns = 6 if compact else 5
	$Candidates.add_theme_constant_override("h_separation", 8 if compact else 9)
	var pages := maxi(1, ceili(available.size() / float(PAGE_SIZE)))
	$Page.visible = pages > 1
	$Page/Readout.text = "%d / %d" % [page + 1, pages]
	$Page/Prev.disabled = page <= 0
	$Page/Next.disabled = page + 1 >= pages
	for id: String in available.slice(page * PAGE_SIZE, (page + 1) * PAGE_SIZE):
		var card: MintCard = CARD.instantiate()
		card.custom_minimum_size = Vector2(92 if compact else 111, 123)
		card.inset = true
		$Candidates.add_child(card)
		_configure(card, id)
		card.pressed.connect(_toggle.bind(id))
		card.pointed.connect(_detail)
		picked[id] = card

func _configure(card: MintCard, id: String, show_label: bool = true) -> void:
	var def: Dictionary = Library.catalog.plants[id]
	card.configure(id, "seed", Library.plant_art(id), def.name if show_label else "", "%d 阳光" % def.cost if show_label else "")
	if show_label:
		for label: Label in [card.caption, card.footer]:
			label.add_theme_color_override("font_color", Color("#2e2716"))
			label.add_theme_color_override("font_outline_color", Color("#fff3c3a8"))
			label.add_theme_constant_override("outline_size", 1)

func _flip(direction: int) -> void:
	var last := maxi(0, ceili(Library.catalog.plants.size() / float(PAGE_SIZE)) - 1)
	var target := clampi(page + direction, 0, last)
	if target == page: return
	MintAudio.play_sfx("mystery_page")
	page = target
	_render_page()
	_update_tray()

func _update_tray() -> void:
	slot_hint.hide()
	for key: String in picked:
		picked[key].select_visual(key in choices)
	for index in slots.size():
		var slot := slots[index]
		var filled := index < choices.size()
		slot.portrait.modulate.a = 1.0
		slot.dragging_allowed = filled
		slot.place.text = "第 %d 位" % mini(index + 1, choices.size())
		if filled:
			_configure(slot, choices[index], false)
			slot.select_visual(false, index)
		else:
			slot.configure("", "slot", null, "", "")
			slot.select_visual(false)
	$Count.text = "编队   %d / %d" % [choices.size(), slots.size()]
	var missing := slots.size() - choices.size()
	$Bottom/Status.text = ""
	$Bottom/SaveDefault.disabled = missing > 0
	$Bottom/Start.disabled = missing > 0
	$Bottom/Start.text = "还需选 %d 株" % missing if missing > 0 else "进入草坪"

func _detail(card: MintCard) -> void:
	var id := card.id
	if id == "" or id == focused: return
	focused = id
	var def: Dictionary = Library.catalog.plants[id]
	$Detail/Art.texture = Library.plant_art(id)
	$Detail/Name.text = def.name
	$Detail/Stats.text = "%d 阳光  ·  %.1f 秒冷却" % [def.cost, float(def.cooldown) / 1000.0]
	var notes := String(ROLES.get(id, "")).split(" · ", true, 1)
	$Detail/RoleTitle.text = notes[0]
	var description := $Detail/Role as Label
	var copy := notes[1] if notes.size()>1 else ""
	if description.get_theme_font("font").get_string_size(copy,HORIZONTAL_ALIGNMENT_LEFT,-1,description.get_theme_font_size("font_size")).x>description.size.x-2:
		copy=copy.replace("，","，\n")
	description.text=copy

func _toggle(id: String) -> void:
	if id in choices:
		_remove(choices.find(id))
	elif choices.size() < slots.size():
		MintAudio.play_sfx("ui_select")
		var index := choices.size()
		choices.append(id)
		_update_tray()
		_fly(id, picked[id].get_global_rect().get_center(), slots[index])
		_detail(picked[id])
	else:
		MintAudio.play_sfx("ui_error")
		$Bottom/Status.text = "阵容已满，请先移除一张种子。"

func _fill() -> void:
	MintAudio.play_sfx("shop_reroll")
	var ids: Array = default_choices if MintBackyards.valid_default_loadout(default_choices, Library.catalog) else Library.catalog.tuning.DEFAULT_PLANT_LOADOUT
	choices = ids.duplicate()
	_update_tray()
	for slot in slots: slot.punch()
	$Bottom/Status.text = "已载入默认阵容"

func _save_default() -> void:
	if not save_default_action.is_valid() or not MintBackyards.valid_default_loadout(choices, Library.catalog): return
	var result: Error = save_default_action.call(choices.duplicate())
	if result != OK:
		MintAudio.play_sfx("ui_error")
		$Bottom/Status.text = "保存失败，原默认阵容未修改。"
		return
	MintAudio.play_sfx("ui_click")
	default_choices = choices.duplicate()
	$Bottom/Status.text = "已设为本后院的默认阵容"

func _move(id: String, index: int) -> void:
	var from := choices.find(id)
	if from < 0: return
	var target := mini(index, choices.size() - 1)
	var old_slots := choices.duplicate()
	choices.remove_at(from)
	choices.insert(target, id)
	_update_tray()
	for i in choices.size():
		var old := old_slots.find(choices[i])
		if old == i: continue
		var face := slots[i].surface
		if i == target:
			face.position.x = 0.0
			continue
		face.position.x = slots[old].global_position.x - slots[i].global_position.x
		face.create_tween().tween_property(face, "position:x", 0.0, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	slots[target].punch()

func _remove(index: int) -> void:
	if index >= choices.size(): return
	MintAudio.play_sfx("ui_back")
	choices.remove_at(index)
	_update_tray()

func _fly(id: String, from: Vector2, slot: MintRosterSlot) -> void:
	var dest := slot.get_global_rect().get_center()
	var card := MintBattleMaterials.picture(flight_layer, slot.surface.texture, Rect2(Vector2.ZERO, slot.size))
	card.stretch_mode = TextureRect.STRETCH_SCALE
	MintBattleMaterials.picture(card, slot.portrait.texture, slot.portrait.get_rect())
	card.pivot_offset = slot.size * 0.5
	card.global_position = from - card.pivot_offset
	slot.portrait.modulate.a = 0.22
	var arc := card.create_tween()
	arc.tween_method(func(t: float) -> void:
		var lift := sin(t * PI)
		card.global_position = from.lerp(dest, t) - card.pivot_offset - Vector2(0, 66.0 * lift)
		card.rotation = 0.16 * lift * signf(dest.x - from.x)
		card.scale = Vector2.ONE * (1.0 + 0.13 * lift), 0.0, 1.0, 0.31).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	arc.tween_callback(func() -> void:
		card.queue_free()
		if slot.id == id:
			slot.portrait.modulate.a = 1.0
			slot.punch())
