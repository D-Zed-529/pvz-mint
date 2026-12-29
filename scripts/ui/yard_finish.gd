extends RefCounted
## A repeatable mint sprig and inlaid brass motif for the yard, seed bench and
## moonlit journal. Ink sits behind the writing; never replace input controls.

const BRASS := Color("#e7bc73")
const CREAM := Color("#fff0c5")

static func _ink(host: Control, below: Node = null) -> Control:
	var art := Control.new()
	art.name = "YardEngraving"
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.add_child(art)
	if below != null: host.move_child(art, below.get_index())
	return art

static func _diamond(c: Control, p: Vector2, r: float, tone: Color) -> void:
	c.draw_colored_polygon(PackedVector2Array([p+Vector2(-r,0),p+Vector2(0,-1.24*r),p+Vector2(r,0),p+Vector2(0,1.24*r)]),tone)

static func _leaf(c: Control, base: Vector2, axis: Vector2, body: Color, edge: Color) -> void:
	var n := Vector2(-axis.y,axis.x)
	var shape := PackedVector2Array([base, base+.19*axis-.14*n, base+.39*axis-.20*n,
		base+.65*axis-.16*n,base+axis,base+.77*axis+.18*n,base+.47*axis+.24*n,
		base+.22*axis+.17*n,base])
	c.draw_colored_polygon(shape,body.darkened(.25))
	c.draw_colored_polygon(PackedVector2Array([base,shape[1],shape[2],shape[3],shape[4],base+.55*axis+.015*n]),body)
	c.draw_polyline(shape,edge,1.15,true)
	c.draw_line(base,base+axis*.84,edge,.9,true)
	if axis.length()>20:
		for t: float in [.28,.49]:
			c.draw_line(base+axis*t,base+axis*(t+.18)+n*.14,edge,.75,true)

static func sprig(c: Control, anchor: Vector2, scale: Vector2, dark := false) -> void:
	var gold := Color("#725235") if dark else BRASS
	var stem := PackedVector2Array()
	for i in 13:
		var x := i*3.0
		stem.append(anchor+scale*Vector2(x,-.08*x-.011*x*x))
	c.draw_polyline(stem,gold,1.65,true)
	_leaf(c,stem[2],scale*Vector2(9,-15),Color("#95ac51"),gold)
	_leaf(c,stem[5],scale*Vector2(18,3),Color("#86ad5b"),gold)
	_leaf(c,stem[7],scale*Vector2(7,-16),Color("#bad471"),gold)
	_leaf(c,stem[10],scale*Vector2(18,-10),Color("#91bb57"),gold)
	c.draw_circle(stem[0],1.9,gold,true,-1,true)

static func _rule(c: Control, center: Vector2, half: float, tint: Color) -> void:
	for d: int in [-1,1]:
		c.draw_line(center+Vector2(9*d,0),center+Vector2(half*d,0),tint,1.2,true)
		_diamond(c,center+Vector2(half*d,0),2.3,tint)
	_diamond(c,center,4.3,tint)

static func bind_title(view: Control) -> void:
	var stack := view.get_node("Stack") as Control
	stack.get_node("Rule").hide()
	var art := _ink(stack)
	art.draw.connect(func() -> void:
		_rule(art,Vector2(168,326),101,Color("#cbab6e"))
		sprig(art,Vector2(194,295),Vector2(1.37,1.18))
		_diamond(art,Vector2(248,266),3.05,BRASS)
		_diamond(art,Vector2(265,277),1.95,CREAM)
	)

## Local oval shadows stay dark through the falloff (not transparent white).
static func wash(tint: Color) -> GradientTexture2D:
	var ramp := Gradient.new()
	ramp.offsets=PackedFloat32Array([0.0,.53,1.0])
	ramp.colors=PackedColorArray([tint,Color(tint,tint.a*.84),Color(tint,0.0)])
	ramp.interpolation_mode=Gradient.GRADIENT_INTERPOLATE_CUBIC
	var shade := GradientTexture2D.new()
	shade.width=192
	shade.height=96
	shade.gradient=ramp
	shade.fill=GradientTexture2D.FILL_RADIAL
	shade.fill_from=Vector2(.5,.5)
	shade.fill_to=Vector2(1,.5)
	return shade

static func _banner(view: Control) -> void:
	var eyebrow := view.get_node("Eyebrow") as Label
	eyebrow.position.x = 101
	var heading := view.get_node("Heading") as Label
	fit(heading,45,26,858)
	var art := _ink(view,eyebrow)
	var span := heading.get_theme_font("font").get_string_size(heading.text,HORIZONTAL_ALIGNMENT_LEFT,-1,heading.get_theme_font_size("font_size")).x
	var wash_map := wash(Color("#132215d9")) if span>355 else null
	art.draw.connect(func() -> void:
		if wash_map!=null:
			art.draw_texture_rect(wash_map,Rect2(140,-22,span+90,248),false)
		sprig(art,Vector2(52,56),Vector2(.81,.86))
		art.draw_line(Vector2(285,49),Vector2(348,49),Color("#e0b568ba"),1.2,true)
		_diamond(art,Vector2(348,49),3,BRASS)
	)

## Keep the full number/name. Measure with the actual UI face, since fallback
## glyphs, full-width names, and the Georgia counters have different advances.
static func fit(label: Label, maximum: int, minimum: int, span: float) -> void:
	var face := label.get_theme_font("font")
	for px in range(maximum,minimum-1,-1):
		if px == minimum or face.get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x <= span:
			label.add_theme_font_size_override("font_size",px)
			break

static func _center(label: Label, area: Rect2, px: int, tint: Color) -> void:
	label.position=area.position
	label.size=area.size
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	MintGardenText.copy(label,px,tint)
	label.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	label.add_theme_color_override("font_outline_color", Color("#321e18"))
	label.add_theme_constant_override("outline_size",3)

static func _crest(c: Control, i: int) -> void:
	var p := Vector2(146,123)
	var shade: Color = [Color("#556126"),Color("#235c3f"),Color("#485675")][i-1]
	for ring: Array in [[42.5,Color("#30190e")],[40.8,Color("#e2ad57")],[39.4,Color("#714221")],[37.8,shade.darkened(.39)],[35.4,shade]]:
		c.draw_circle(p,float(ring[0]),ring[1],true,-1,true)
	c.draw_arc(p,35.5,PI+.3,TAU-.3,32,Color("#fff2a77e"),1.6,true)
	for d: int in [-1,1]:
		sprig(c,p+Vector2(d*46,8),Vector2(.72*d,.81))
		_diamond(c,p+Vector2(87*d,-11),2.2,BRASS)

static func _bind_card(card: Button, n: int) -> void:
	var front := card.get_node("Index") as Label
	var art := _ink(card,front)
	art.draw.connect(_crest.bind(art,n))
	_center(front,Rect2(40,29,212,21),13,Color("#fbd08c"))
	var name_label := card.get_node("Name") as Label
	_center(name_label,Rect2(29,49,234,31),21,CREAM)
	fit(name_label,21,13,228)
	for child in card.get_children():
		if child is TextureRect and child.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_CENTERED:
			child.position=Vector2(114,91)
			child.size=Vector2(64,64)
	_center(card.get_node("State"),Rect2(31,166,230,26),17,CREAM)
	var points := card.get_node("Points") as Label
	points.text=points.text.replace("局外成长点","肥料")
	_center(points,Rect2(31,194,230,22),15,Color("#f9d587"))
	fit(points,15,11,226)
	var action := card.get_node("Action") as Label
	_center(action,Rect2(58,220,176,25),16,Color("#d8efaa"))

static func bind_yards(view: Control) -> void:
	_banner(view)
	view.get_node("Subtitle").text = "每座后院分开保存战役进度、肥料与智慧树。"
	for n in range(1,4):
		_bind_card(view.get_node("Yard%d" % n),n)

static func _book_trim(c: Control) -> void:
	for x in [270,733]:
		_rule(c,Vector2(x,261),146,Color("#e5b168bd"))
		for side in [-1,1]:
			sprig(c,Vector2(x+side*66,246),Vector2(side*.80,.85))

static func bind_yard(view: Control) -> void:
	_banner(view)
	var heading := view.get_node("GrowthHeading") as Label
	var art := _ink(view,heading)
	art.draw.connect(_book_trim.bind(art))
	_center(heading,Rect2(175,212,190,43),25,CREAM)
	_center(view.get_node("RunHeading"),Rect2(638,212,190,43),25,CREAM)
	if view.has_node("Unreadable"):
		_center(view.get_node("Unreadable"),Rect2(97,282,346,56),16,CREAM)
		return
	var points := view.get_node("Points") as Label
	_center(points,Rect2(109,268,322,50),32,Color("#ffe197"))
	fit(points,32,13,316)
	view.get_node("GrowthNote").hide()
	var history := view.get_node("History") as Label
	_center(history,Rect2(109,319,322,26),16,CREAM)
	fit(history,16,12,314)
	var pending := view.has_node("ResumeCampaign")
	_center(view.get_node("Progress"),Rect2(572,270,322,46),25 if pending else 20,Color("#ffe197"))
	_center(view.get_node("SaveState"),Rect2(568,319,330,26),15,CREAM)
	for name: String in ["OpenGrowth","Rename","ResumeCampaign","AbandonCampaign","NewCampaign"]:
		var button := view.get_node_or_null(name) as Button
		if button == null: continue
		var x := 270 if name in ["OpenGrowth","Rename"] else 733
		var y := 399 if name in ["Rename","AbandonCampaign"] else 349
		button.position=Vector2(x-111,y)
		button.size=Vector2(222,43)

static func bind_seeds(view: Control) -> void:
	var subtitle := view.get_node("Subtitle") as Label
	subtitle.position = Vector2(57,85)
	subtitle.size = Vector2(580,25)
	subtitle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var dossier := view.get_node("Detail") as Control
	var description := view.get_node("Detail/Role") as Label
	description.position=Vector2(17,284)
	description.size=Vector2(200,47)
	description.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	description.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	var art := _ink(dossier)
	art.draw.connect(func() -> void:
		for side: int in [-1,1]:
			sprig(art, Vector2(117+42*side,26),Vector2(.49*side,.47),true)
		_rule(art, Vector2(117,257),70,Color("#9c713aa8"))
	)
