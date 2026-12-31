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

static func fit(label: Label, maximum: int, minimum: int, span: float) -> void:
	var face := label.get_theme_font("font")
	for px in range(maximum,minimum-1,-1):
		if px == minimum or face.get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x <= span:
			label.add_theme_font_size_override("font_size",px)
			break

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
