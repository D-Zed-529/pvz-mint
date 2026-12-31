extends Control

signal entered(number: int)
signal returned
signal settings
signal import_requested
signal quit
signal adventure(active: bool)
signal rename_requested
signal growth
signal almanac
signal tools

const Art := preload("res://scripts/ui/yard_art.gd")
const Players := preload("res://scripts/ui/yard_players.gd")
const Skirmish := preload("res://scripts/ui/yard_skirmish.gd")
const LOGO := preload("res://assets/ui/homestead/title.png")
const FENCE := preload("res://assets/ui/homestead/fence.png")
var design: Control
var camera: Control
var sky: TextureRect
var players: Players
var skirmish: Skirmish
var entry: Control
var railing: TextureRect
var logo: TextureRect
var home: Control
var notice: Label
var move: Tween
var slot := -1
var elapsed := 0.0
var progress := 0.0
var signs: Array[Button] = []

func _ready() -> void:
	design = Art.layer(self)
	camera = Art.layer(design)
	camera.pivot_offset = Vector2(500,280)
	sky = Art.backdrop(camera)
	players = Players.new()
	camera.add_child(players)
	skirmish = Skirmish.new()
	skirmish.scale = Vector2.ONE * 0.85
	skirmish.position = Vector2(133,345)-Vector2(39,394)*skirmish.scale
	camera.add_child(skirmish)
	entry = Art.layer(design)
	entry.z_index = 200
	railing = Art.picture(entry, FENCE, Rect2(-50,368,1100,271))
	logo = Art.picture(entry, LOGO, Rect2(238,-6,466,233))
	home = Art.layer(design)
	home.z_index = 200
	notice = Art.caption(design,Rect2(210,547,580,40),"",18,Art.PAPER,5)
	notice.name = "Notice"
	notice.z_index = 210
	resized.connect(_fit)
	_fit()

func _fit() -> void:
	Art.frame(self,design,sky)
	var width := maxf(1100,sky.size.x+88)
	railing.size.x = width
	railing.position.x = (1000 - width) / 2.0
	_pose(progress)

func _pose(amount: float) -> void:
	progress = amount
	sky.material.set_shader_parameter("gate",1.0 - amount)
	camera.scale = Vector2.ONE * (1.0 + amount * 0.13)
	# Keep the lawn actors in front of the pickets during the push.
	skirmish.modulate.a = 1.0 - smoothstep(0.0,0.52,amount)
	skirmish.visible = amount < 0.52
	skirmish.set_process(skirmish.visible)
	players.modulate.a = smoothstep(0.44,1.0,amount)
	players.visible = amount > 0.44
	players.set_process(players.visible)
	players.scale = Vector2.ONE * (1.19 + amount * 0.12)
	players.position = Vector2(441, 420+amount*50) - Vector2(358,394)*players.scale
	entry.position.y = amount * 295
	logo.position.y = -6 - amount * 594
	entry.modulate.a = 1.0 - smoothstep(0.38,0.82,amount)
	home.modulate.a = smoothstep(0.18,0.92,amount)
	home.position.y = 26 * (1.0 - amount)

func _process(delta: float) -> void:
	elapsed += delta
	logo.rotation = sin(elapsed * 1.26) * 0.011
	for i in signs.size():
		signs[i].rotation = [-0.047,0.026,-0.024][i] + sin(elapsed * 1.95 + i*2.1) * 0.009

func present(storage: MintBackyards, number: int) -> void:
	notice.text = ""
	players.cancel()
	var selecting := number == 0
	var previous := slot
	slot = number
	var active := entry if selecting else home
	var outgoing := home if selecting else entry
	if move: move.kill()
	outgoing.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	outgoing.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	active.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
	active.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
	active.show()
	if selecting:
		signs.clear()
		for child in entry.get_children():
			if child not in [railing,logo]:
				entry.remove_child(child)
				child.queue_free()
		for n in range(1, MintBackyards.COUNT + 1):
			_sign(n, storage.describe(n, false))
		_icon(entry,"Settings",Rect2(921,15,61,61),Art.GEAR,"设置",settings.emit)
		var mailbox := Art.hotspot(entry,"Import",Rect2(3,331,109,143),"导入旧存档",import_requested.emit)
		var paint := mailbox.get_node("Paint")
		Art.prop(paint,Art.MAIL,Rect2(7,0,95,111))
		Art.prop(paint,Art.HONEY,Rect2(0,98,109,45))
		Art.caption(paint,Rect2(11,104,87,31),"导入旧存档",14)
		Art.plaque(entry,"Quit",Rect2(886,507,106,62),"退出",quit.emit,Art.DAISY,19)
		Art.caption(entry,Rect2(2,562,122,32),"v%s" % ProjectSettings.get_setting("application/config/version"),15,Art.PAPER,4)
	else:
		for child in home.get_children():
			home.remove_child(child)
			child.queue_free()
		_inside(storage.describe(slot, false))
	var goal := 0.0 if selecting else 1.0
	if previous < 0 or previous == number:
		_pose(goal)
		outgoing.hide()
	else:
		move = create_tween()
		move.tween_method(_pose,progress,goal,0.60).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		move.tween_callback(outgoing.hide)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and move and move.is_running():
		move.custom_step(1.0)

func _icon(parent: Control, id: String, box: Rect2, which: int, label: String, action: Callable) -> Button:
	# Include the entire caption in the same stationary target as the icon.
	var button := Art.hotspot(parent,id,Rect2(box.position,box.size+Vector2(0,25)),label,action)
	Art.prop(button.get_node("Paint"),which,Rect2(Vector2.ZERO, box.size))
	Art.caption(button.get_node("Paint"),Rect2(-18,box.size.y-5,box.size.x+36,30),label,18,Art.PAPER,4)
	return button

func _progress(info: Dictionary) -> String:
	if info.unreadable: return "存档无法读取"
	if info.active:
		var phase: String = {"shop":"商店","reward":"奖励","battle":"战斗","game":"战斗"}.get(info.phase,"冒险")
		return "第 %02d 关 · %s" % [info.level, phase]
	if info.clears: return "已通关 %d 次" % info.clears
	return "尚未开垦" if info.highest == 0 else "最远第 %d 关" % info.highest

func _sign(number: int, info: Dictionary) -> void:
	var box := Rect2(112 + (number-1) * 264, [436,413,433][number-1],248,127)
	var b := Art.hotspot(entry,"Yard%d" % number,box,info.name+"的后院",func() -> void:
		MintAudio.play_sfx("ui_select")
		entered.emit(number))
	b.pivot_offset = Vector2(124,0)
	signs.append(b)
	var paint := b.get_node("Paint")
	paint.draw.connect(func() -> void:
		for x in [51,197]:
			var start := Vector2(x, 2)
			var end := Vector2(x + (-7 if x < 124 else 7), 32)
			paint.draw_line(start,end,Color("#472819"),7,true)
			paint.draw_line(start,end,Color("#b68452"),3,true)
			paint.draw_circle(start,5,Color("#43281b"),true,-1,true)
			paint.draw_circle(start - Vector2(1,1),2.5,Color("#dec398"),true,-1,true))
	Art.prop(paint,number-1,Rect2(Vector2.ZERO,box.size))
	var y := 4 if number == 2 else -2
	Art.caption(paint,Rect2(28,30+y,192,44),info.name+"的后院",26)
	var state := Art.caption(paint,Rect2(27,72+y,194,31),_progress(info),17)
	state.name = "State"
	var details := "原文件保留" if info.unreadable else "肥料 %d · 通关 %d 次" % [info.points,info.clears]
	var update := func() -> void:
		state.text = details if b.has_focus() or b.is_hovered() else _progress(info)
	for event in [b.focus_entered,b.focus_exited,b.mouse_entered,b.mouse_exited]: event.connect(update)

func _inside(info: Dictionary) -> void:
	if not info.unreadable:
		var title := "继续冒险" if info.active else "开始冒险"
		var door := Art.hotspot(home,"ResumeCampaign" if info.active else "NewCampaign",Rect2(760,223,205,201),title,adventure.emit.bind(info.active))
		var tag := door.get_node("Paint")
		Art.prop(tag,Art.RED,Rect2(0,110,205,92))
		Art.caption(tag,Rect2(24,127 if info.active else 137,157,44),title,27)
		if info.active: Art.caption(tag,Rect2(24,164,157,25),_progress(info),16)
		var tree := Art.hotspot(home,"OpenGrowth",Rect2(0,96,201,302),"智慧树",growth.emit)
		Art.prop(tree.get_node("Paint"),Art.HONEY,Rect2(3,171,156,79))
		Art.caption(tree.get_node("Paint"),Rect2(15,187,137,42),"智慧树",24)
		_icon(home,"Almanac",Rect2(677,457,91,99),Art.BOOK,"庭院图鉴",almanac.emit)
		var sign := Art.plaque(home,"Rename",Rect2(365,9,270,119),info.name+"的后院",rename_requested.emit,Art.DAISY,26)
		sign.get_node("Paint").get_child(-1).name = "Heading"
		sign.tooltip_text = "给后院改名"
		Art.prop(home,Art.BAG,Rect2(36,429,132,98))
		Art.caption(home,Rect2(21,523,162,34),"%d  肥料" % info.points,22,Art.PAPER,5).name = "Points"
		_icon(home,"Tools",Rect2(837,462,126,94),Art.TOOLS,"工具箱",tools.emit)
	else:
		Art.prop(home,Art.DAISY,Rect2(278,95,444,189))
		Art.caption(home,Rect2(310,136,380,47),info.name+"的后院",26)
		Art.caption(home,Rect2(311,182,378,42),"无法读取此后院。原文件保留，未覆盖。",17).name = "Unreadable"
	Art.plaque(home,"Back",Rect2(12,14,156,76),"回到院门",returned.emit,Art.HONEY)
