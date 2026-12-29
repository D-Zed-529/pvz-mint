extends Control
signal continued
signal retry_requested

const GARDEN:=preload("res://assets/ui/growth/blue_hour_garden.png")
const FERTILIZER:=preload("res://assets/ui/growth/fertilizer.svg")
const CREAM:=Color("#fff1d6")
const BRASS:=Color("#efbd89")
const MUTED:=Color("#cbb7c9")
var battle: MintBattle
var defeated: Array
var balance:=0
var saved:=true
var won_campaign:=false
var acted:=false
var action: Button
var amount: Label
var dispatch_line: Label
var frame_art: Control
var display_art: TextureRect
var ambient:=0.0

func _ready() -> void:
	var scene:=_picture(GARDEN,Rect2(0,0,1000,600))
	scene.self_modulate=Color("#8a738d")
	frame_art=Control.new()
	frame_art.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(frame_art)
	frame_art.draw.connect(_paint)
	var gold:=_label(Rect2(55,49,390,27),"R U N   /   H A R V E S T",15,BRASS)
	gold.add_theme_font_override("font",_font(["Georgia"],700))
	_label(Rect2(55,86,405,88),"战后收成",60,CREAM,true)
	var outcome := "全部通关" if won_campaign else "庭院失守"
	var note:=_label(Rect2(59,177,373,37),"第 %02d 关  ·  %s" % [battle.run.level,outcome],21,MUTED)
	note.name="HarvestBoss"
	display_art=_picture(FERTILIZER,Rect2(76,228,149,149))
	amount=_label(Rect2(236,249,145,82),"",64,CREAM)
	amount.name="HarvestGain"
	amount.add_theme_font_override("font",_font(["Georgia","Microsoft YaHei"],700))
	_label(Rect2(241,323,163,32),"肥料",21,BRASS)
	dispatch_line=_label(Rect2(59,412,425,40),"",16,CREAM)
	dispatch_line.name="HarvestAccount"
	_label(Rect2(58,458,425,28),"把收成带回后院，为智慧树施肥。",14,MUTED)
	_label(Rect2(535,82,386,46),"本局战报",30,CREAM,true)
	for i in battle.run.catalog.tuning.BOSS_LEVELS.size():
		var level:=int(battle.run.catalog.tuning.BOSS_LEVELS[i])
		var y: float=154.0+i*62.0
		var won:=level in defeated
		var current:=level==battle.run.level
		var badge:=_label(Rect2(537,y,60,37),"%02d" % level,23,BRASS if won else MUTED)
		badge.add_theme_font_override("font",_font(["Georgia","Microsoft YaHei"],600))
		_label(Rect2(598,y,224,37),_boss_name(level) if won or current else ("已抵达" if level < battle.run.level else "尚未抵达"),17,CREAM if won else MUTED)
		_label(Rect2(824,y,103,37),("肥料  +1" if won else ("未击败" if current else "·")),14,BRASS if won else (Color("#e3a7a3") if current else MUTED),false,HORIZONTAL_ALIGNMENT_RIGHT)
	_label(Rect2(539,352,248,30),"本局累计收获",16,MUTED)
	_label(Rect2(812,342,116,43),"%d 袋" % defeated.size(),26,CREAM,false,HORIZONTAL_ALIGNMENT_RIGHT)
	_label(Rect2(539,407,383,34),"本关击退 %d    ·    种植 %d" % [battle.zombies_defeated,battle.plants_planted],15,MUTED)
	action=Button.new()
	action.name="HarvestContinue"
	action.position=Vector2(738,489)
	action.size=Vector2(193,50)
	action.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	for state in ["normal","hover","pressed","focus"]:
		var box:=StyleBoxFlat.new()
		box.bg_color=Color("#f2cca1") if state in ["hover","focus"] else Color("#c8946c")
		box.border_color=Color("#ffe6b8")
		box.set_border_width_all(1)
		box.set_corner_radius_all(4)
		action.add_theme_stylebox_override(state,box)
	for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		action.add_theme_color_override(state,Color("#2b2038"))
	action.add_theme_font_size_override("font_size",17)
	action.pressed.connect(_advance)
	add_child(action)
	action.grab_focus()
	_apply_status()
	var motion:=create_tween().set_parallel()
	var base:=display_art.position
	display_art.position.y+=14
	display_art.modulate.a=.18
	motion.tween_property(display_art,"position",base,.46).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	motion.tween_property(display_art,"modulate:a",1.0,.36)
	if saved and not defeated.is_empty():
		var chime:=AudioStreamPlayer.new()
		chime.bus=&"SFX"
		chime.stream=preload("res://assets/audio/victory_report.wav")
		chime.volume_db=-17
		add_child(chime)
		chime.play()

func _process(delta: float) -> void:
	ambient=fposmod(ambient+delta,16.0)
	frame_art.queue_redraw()

func _boss_name(level: int) -> String:
	var id:=battle.run.boss_for_level(level)
	return str(MintBattleHud.BOSS_NAMES.get(id,"关底首领"))

func _advance() -> void:
	if acted: return
	acted=true
	if saved: continued.emit()
	else: retry_requested.emit()

func _apply_status() -> void:
	amount.text=("+%d" % defeated.size()) if saved else "—"
	dispatch_line.text=("已送回后院  ·  肥料余额 %d" % balance) if saved else "结算尚未保存，请重试。"
	action.text="查看终局战报" if saved else "重新保存"

func _paint() -> void:
	var shape:=PackedVector2Array([Vector2(34,55),Vector2(50,34),Vector2(950,34),Vector2(966,51),Vector2(966,550),Vector2(950,562),Vector2(49,562),Vector2(34,548)])
	var field:=PackedColorArray()
	for point: Vector2 in shape:
		var opacity:=lerpf(.70,.96,smoothstep(34.0,850.0,point.x))
		field.append(Color(.105,.083,.161,opacity))
	frame_art.draw_polygon(shape,field)
	shape.append(shape[0])
	frame_art.draw_polyline(shape,Color("#dab297a1"),1.3,true)
	for yy in [128.0,202.0,264.0,326.0,390.0,464.0]:
		frame_art.draw_line(Vector2(536,yy),Vector2(929,yy),Color("#cfab9481"),1.0,true)
	frame_art.draw_line(Vector2(492,70),Vector2(492,525),Color("#ddaf8769"),1.0,true)
	frame_art.draw_line(Vector2(58,213),Vector2(415,213),Color("#ddaf8769"),1.0,true)
	for j in 5:
		frame_art.draw_arc(Vector2(150,299),62.0+6*j,-.24+float(j)*.12,TAU-.31-float(j)*.12,68,Color(1,.74,.46,.16-float(j)*.022),1.2,true)
	for j in 12:
		var seed:=j*2.39996
		var a:=seed+ambient*.12
		var v:=Vector2(150,298)+Vector2(cos(a),sin(a))*(70.0+7*sin(seed+ambient*.76))
		frame_art.draw_circle(v,1.5,Color(1,.81,.59,.24+sin(seed+ambient)*.19),true,-1.0,true)

func _font(names: PackedStringArray, weight: int) -> SystemFont:
	var f:=SystemFont.new()
	f.font_names=names
	f.font_weight=weight
	return f

func _picture(tex: Texture2D, at: Rect2) -> TextureRect:
	var part:=MintBattleMaterials.picture(self,tex,at)
	part.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return part

func _label(at: Rect2, copy: String, px: int, tone: Color, serif:=false, align:=HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var row:=MintBattleMaterials.label(self,at,px,tone,align)
	row.text=copy
	row.mouse_filter=Control.MOUSE_FILTER_IGNORE
	MintGardenText.copy(row,px,tone)
	if serif: row.add_theme_font_override("font",_font(["KaiTi","STKaiti","Noto Serif CJK SC","Microsoft YaHei"],650))
	return row

