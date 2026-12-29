extends Control
signal back_requested

class LeafButton:
	extends Button
	var blade:=PackedVector2Array()
	var restrict_hit:=false

	func _has_point(at: Vector2) -> bool:
		if not restrict_hit: return Rect2(Vector2.ZERO,size).has_point(at)
		if blade.size()<3: return false
		if Geometry2D.is_point_in_polygon(at,blade): return true
		for i in blade.size():
			var near:=Geometry2D.get_closest_point_to_segment(at,blade[i],blade[(i+1)%blade.size()])
			if near.distance_squared_to(at)<=12.25: return true
		return false



const YARD_INK:=preload("res://scripts/ui/yard_finish.gd")
const WISDOM:=preload("res://scripts/campaign/wisdom.gd")
const FERTILIZER:=preload("res://assets/ui/growth/fertilizer.svg")
var leaf_count:=WISDOM.nodes().size()
const FIELD:=preload("res://assets/ui/growth/blue_hour_garden.png")
const ATLAS:=preload("res://assets/ui/growth/tree_age_atlas.png")
const MATURE_ART:=preload("res://assets/ui/growth/connected_broadleaf.png")
const TREE_LIGHT:=Color("#d5bdb0")
const BASE:=Vector2(510,528)
const CELLS:=[Rect2(255,330,120,181),Rect2(824,176,186,335),Rect2(124,695,362,571),Rect2(0,0,1086,1448)]
const ROOTS:=[Vector2(302,501),Vector2(908,500),Vector2(295,1250),Vector2(522,1420)]
const SHAPES:=preload("res://scripts/ui/growth_leaf_contours.gd")
const MATURE_CONTOURS:=preload("res://scripts/ui/growth_canopy_sprays.gd")
const LEAF_SURFACE:=preload("res://scripts/ui/growth_leaf_surface.gdshader")
const SAP_HEIGHT:=146.0
const SHOOT_HEIGHT:=195.0
var points:=0
var first_leaf_unlocked:=false
var persist_leaf:=Callable()
var profile_flags: Dictionary = {}
var wallet: Label
var growth_count:=0
var early:=false
var busy:=false
var camera_offset:=0.0
var camera_limit:=0.0
var camera_target:=0.0
var art_stage:=0
var art_height:=SAP_HEIGHT
var leaf_nodes: Array[LeafButton]=[]
var leaf_faces: Array[Polygon2D]=[]
var contours: Array=SHAPES.contours()
var mature_contours: Array=MATURE_CONTOURS.contours()
var world_edges: Array[PackedVector2Array]=[]
var on_stage:=-1
var on_height:=-1.0
var unlocked: Array[bool]=[]
var textures: Array[AtlasTexture]=[]
var world: Control
var plate: TextureRect
var cloud: TextureRect
var cel: TextureRect
var incoming: TextureRect
var rims: Array[Line2D]=[]
var glows: Array[Line2D]=[]
var soft_glows: Array[Line2D]=[]
var breath_clock:=0.0
var flash_leaf:=-1
var tooltip: Panel
var tip_label: Label
var tip_body: Label
var tip_action: Label
var tip_kind: Label
var tip_bonus: Label
var tip_effect: Panel
var note_pin:=Vector2.ZERO
var ink_chrome: Control
var dusk_fx: Control
var ritual_fx: Control
var dusk_clock:=0.0
var ritual_time:=1.0
var ritual_origin:=Vector2.ZERO
var active_badge: Button
var phase: Label
var footer: Label
var meter: Label
var look_btn: Button
var growth: Tween
var camera_motion: Tween
var leaf_fade: Tween
var hiding_leaves_for_growth:=false
var hot:=-1
var keyboard:=false
var suspended:=false
var _last_ox:=0.0

func _ready() -> void:
	for rect: Rect2 in CELLS:
		var tex:=AtlasTexture.new()
		tex.atlas=MATURE_ART if textures.size()==3 else ATLAS
		tex.region=rect
		tex.filter_clip=true
		textures.append(tex)
	var sky:=AtlasTexture.new()
	sky.atlas=FIELD
	sky.region=Rect2(160,0,FIELD.get_width()-250.0,FIELD.get_height()*.48)
	sky.filter_clip=true
	cloud=_picture(self,sky,Rect2(0,0,1000,600),-3)
	cloud.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	plate=_picture(self,FIELD,Rect2(0,0,1000,600),-2)
	plate.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	plate.name="Meadow"
	dusk_fx=Control.new()
	dusk_fx.z_index=-1
	dusk_fx.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(dusk_fx)
	dusk_fx.draw.connect(_draw_dusk)
	world=Control.new()
	world.name="TreeWorld"
	world.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(world)
	var contact:=Control.new()
	contact.mouse_filter=Control.MOUSE_FILTER_IGNORE
	contact.z_index=-1
	contact.draw.connect(func():
		var width:=lerpf(33.0,275.0,clampf((art_height-146.0)/1000.0,0.0,1.0))
		for j in range(6):
			var ellipse:=PackedVector2Array()
			for k in range(48):
				var a:=TAU*float(k)/48.0
				ellipse.append(BASE+Vector2(0,3)+Vector2(cos(a)*width*(1.0-.10*j),sin(a)*(5.0+width*.065)*(1.0-.095*j)))
			contact.draw_colored_polygon(ellipse,Color(0.09,0.06,0.16,0.085)))
	world.add_child(contact)
	contact.name="GroundContact"
	cel=_picture(world,textures[0],Rect2(),-1)
	cel.name="GrowthIllustration"
	incoming=_picture(world,textures[0],Rect2(),-1)
	incoming.hide()
	cel.self_modulate=TREE_LIGHT
	incoming.self_modulate=TREE_LIGHT
	ritual_fx=Control.new()
	ritual_fx.z_index=2
	ritual_fx.mouse_filter=Control.MOUSE_FILTER_IGNORE
	world.add_child(ritual_fx)
	ritual_fx.draw.connect(_draw_ritual)
	for i in leaf_count:
		var face:=Polygon2D.new()
		face.name="LeafSurface%d" % (i+1)
		face.z_index=1 # Keep the painted leaf above the journal corner wash.
		face.texture=ATLAS
		face.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
		face.antialiased=true
		var coating:=ShaderMaterial.new()
		coating.shader=LEAF_SURFACE
		face.material=coating
		coating.set_shader_parameter("leaf_light",Vector3(TREE_LIGHT.r,TREE_LIGHT.g,TREE_LIGHT.b))
		world.add_child(face)
		leaf_faces.append(face)
		world_edges.append(PackedVector2Array())
	for i in leaf_count:
		soft_glows.append(_make_rim("LeafSoftGlow%d" % (i+1)))
		var glow:=_make_rim("LeafGlow%d" % (i+1))
		glows.append(glow)
		var rim:=_make_rim("LeafRim%d" % (i+1))
		rims.append(rim)
	_build_controls()
	for i in leaf_count:
		var node:=LeafButton.new()
		node.name="GrowthNode%d" % (i+1)
		node.size=Vector2(38,38)
		node.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		for state in ["normal","hover","pressed","focus","disabled"]: node.add_theme_stylebox_override(state,StyleBoxEmpty.new())
		node.pressed.connect(_activate.bind(i))
		node.mouse_entered.connect(_enter_tip.bind(i))
		node.gui_input.connect(_leaf_motion.bind(i))
		node.mouse_exited.connect(_exit_tip.bind(i))
		node.focus_entered.connect(_focus_tip.bind(i))
		node.focus_exited.connect(_blur_tip.bind(i))
		world.add_child(node)
		leaf_nodes.append(node)
	resized.connect(_sync_widescreen)
	_sync_widescreen()
	_reset()

func _sync_widescreen() -> void:
	var vp:=size if size.x>0.0 and size.y>0.0 else get_viewport_rect().size
	var full:=Vector2(maxf(1000.0,vp.x),maxf(600.0,vp.y))
	if is_instance_valid(cloud): cloud.size=full
	if is_instance_valid(plate): plate.size=full
	var ox:=floorf(maxf(0.0,(vp.x-1000.0)*0.5))
	var dx:=ox-_last_ox
	if not is_zero_approx(dx):
		_last_ox=ox
		for child in get_children():
			if child==cloud or child==plate: continue
			if child is Control: (child as Control).position.x+=dx

func _process(delta: float) -> void:
	dusk_clock=fposmod(dusk_clock+delta,20000.0)
	dusk_fx.queue_redraw()
	if ritual_time<1.0:
		ritual_time=minf(1.0,ritual_time+delta*.88)
		ritual_fx.queue_redraw()
	breath_clock=fposmod(breath_clock+delta,2.25)
	for i in glows.size():
		if glows[i].visible: _pulse_leaf(i)

func _pulse_leaf(i: int) -> void:
	var cycle:=TAU*breath_clock/2.25 + float(i)*.48
	var crest:=0.5-0.5*cos(cycle)
	var bloom:=crest*crest*(3.0-2.0*crest)
	var is_lit:=unlocked[i]
	var focus:=hot==i
	if focus: bloom=lerpf(bloom,1.0,.15)
	if flash_leaf==i: bloom=.96
	var rim:=rims[i]
	var halo:=glows[i]
	var mist:=soft_glows[i]
	if is_lit or flash_leaf==i:
		rim.self_modulate.a=lerpf(.84,1.0,bloom)
		halo.width=rim.width+lerpf(1.7,4.1,bloom)
		halo.default_color=Color(1.0,.995,.94,lerpf(.16,.42,bloom))
		mist.width=halo.width+lerpf(2.8,4.1,bloom)
		mist.default_color=Color(1.0,.99,.95,lerpf(.045,.12,bloom))
	elif focus:
		rim.self_modulate.a=lerpf(.80,.96,bloom)
		halo.width=rim.width+lerpf(1.3,2.8,bloom)
		halo.default_color=Color(.95,.96,1.0,lerpf(.10,.24,bloom))
		mist.width=halo.width+lerpf(1.8,2.8,bloom)
		mist.default_color=Color(.92,.95,1.0,lerpf(.025,.065,bloom))
	else:
		rim.self_modulate.a=lerpf(.62,.86,bloom)
		halo.width=rim.width+lerpf(0.6,1.5,bloom)
		halo.default_color=Color(.80,.84,.92,lerpf(.03,.09,bloom))
		mist.width=halo.width+lerpf(1.0,1.6,bloom)
		mist.default_color=Color(.80,.84,.92,lerpf(.008,.025,bloom))

func _set_leaf_overlays_alpha(a: float) -> void:
	for i in leaf_count:
		leaf_faces[i].modulate.a=a
		rims[i].modulate.a=a
		glows[i].modulate.a=a
		soft_glows[i].modulate.a=a


func set_points(value: int) -> void:
	points=maxi(0,value)
	if is_node_ready():
		_refresh()

func _input(event: InputEvent) -> void:
	if suspended: return
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and camera_limit>0 and not busy:
		_pan(camera_target+(105 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -105),.28)
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed:
		if event.keycode in [KEY_TAB,KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_ENTER,KEY_SPACE]:
			keyboard=true
		if event.keycode==KEY_PAGEUP and not busy: _pan(camera_target+140.0,.28)
		if event.keycode==KEY_PAGEDOWN and not busy: _pan(camera_target-140.0,.28)
	elif event is InputEventMouseMotion and event.relative.length_squared()>.01:
		keyboard=false

func _reset() -> void:
	if growth!=null: growth.kill()
	if camera_motion!=null: camera_motion.kill()
	if leaf_fade!=null: leaf_fade.kill()
	hiding_leaves_for_growth=false
	_set_leaf_overlays_alpha(1.0)
	unlocked.resize(leaf_count)
	unlocked.fill(false)
	for i in leaf_count:
		unlocked[i]=profile_flags.get(WISDOM.nodes()[i].id,false)==true
	first_leaf_unlocked=unlocked[0]
	growth_count=unlocked.count(true)
	var next:=_shape_for_growth()
	art_stage=int(next.x)
	art_height=next.y
	early=false
	busy=false
	flash_leaf=-1
	ritual_time=1.0
	ritual_fx.queue_redraw()
	keyboard=false
	camera_limit=_height_limit(art_stage,art_height)
	camera_target=0.0
	_set_camera(0.0)
	incoming.hide()
	cel.show()
	cel.modulate=Color.WHITE
	_layout_cel(cel,art_stage,art_height)
	_hide_tip()
	_refresh()
	for node in leaf_nodes:
		if node.visible:
			node.grab_focus()
			break

func _point(i: int) -> Vector2:
	var loop:=world_edges[i]
	if loop.is_empty(): return BASE
	return _bounds(loop).get_center()

func _bounds(loop: PackedVector2Array) -> Rect2:
	if loop.is_empty(): return Rect2()
	var rect:=Rect2(loop[0],Vector2.ZERO)
	for p in loop: rect=rect.expand(p)
	return rect

func _sync_leaf_art() -> void:
	if art_stage==on_stage and is_equal_approx(art_height,on_height): return
	on_stage=art_stage
	on_height=art_height
	var factor:=_factor(art_stage,art_height)
	var anchor:Vector2=ROOTS[art_stage]
	var stage_loops: Array=mature_contours if art_stage==3 else contours[art_stage]
	for i in leaf_count:
		var world_loop:=PackedVector2Array()
		if art_stage==1 and i==0:
			# Reuse the painted sprout leaf as a lit lower blade on the same shoot.
			var seed_leaf: PackedVector2Array=contours[0][0]
			for p in seed_leaf:
				var blade:=Vector2(906,389)+(p-Vector2(290,389))*Vector2(-0.59,0.72)
				world_loop.append(BASE+(blade-anchor)*factor)
			leaf_faces[i].polygon=world_loop
			leaf_faces[i].uv=seed_leaf
			leaf_faces[i].texture=ATLAS
		elif i<stage_loops.size():
			var leaf_loop:PackedVector2Array=stage_loops[i]
			for p in leaf_loop: world_loop.append(BASE+(p-anchor)*factor)
			leaf_faces[i].polygon=world_loop
			leaf_faces[i].uv=leaf_loop
			leaf_faces[i].texture=MATURE_ART if art_stage==3 else ATLAS
		world_edges[i]=world_loop
		rims[i].points=world_loop
		glows[i].points=world_loop
		soft_glows[i].points=world_loop

func _factor(stage: int,height: float) -> float:
	return height/(Vector2(ROOTS[stage]).y-Rect2(CELLS[stage]).position.y)

func _layout_cel(layer: TextureRect,stage: int,height: float) -> void:
	var factor:=_factor(stage,height)
	var dim:=Rect2(CELLS[stage])
	layer.texture=textures[stage]
	layer.position=BASE-(Vector2(ROOTS[stage])-dim.position)*factor
	layer.size=dim.size*factor
	layer.pivot_offset=BASE-layer.position
	layer.scale=Vector2.ONE

func _available(i: int) -> bool:
	var parent:=int(WISDOM.nodes()[i].parent)
	return parent<0 or unlocked[parent]

func _refresh() -> void:
	_sync_leaf_art()
	for i in leaf_count:
		var n:=leaf_nodes[i]
		var area:=_bounds(world_edges[i])
		var center:=area.get_center()
		n.size=Vector2(maxf(25,area.size.x+8),maxf(23,area.size.y+8))
		n.position=center-n.size*.5
		n.restrict_hit=art_stage==3
		n.blade=PackedVector2Array()
		if n.restrict_hit:
			for vertex in world_edges[i]: n.blade.append(vertex-n.position)
		var hit:=center.y+camera_offset
		var onscreen:=_available(i) and not world_edges[i].is_empty() and hit>=107 and hit<=529
		if onscreen and art_stage==3:
			# Let the full breathing outline clear the pinned journal controls
			# before enabling the matching mouse/keyboard target.
			var region:=area.grow(5.0)
			region.position.y+=camera_offset
			onscreen=not (region.intersects(Rect2(36,15,189,118)) or region.intersects(Rect2(774,20,193,134)) or
				region.intersects(Rect2(30,537,152,44)) or region.intersects(Rect2(376,539,248,40)) or region.intersects(Rect2(814,537,148,44)))
		n.visible=not busy and onscreen
		leaf_faces[i].visible=onscreen and not hiding_leaves_for_growth and (not busy or unlocked[i] or i==flash_leaf)
		var coating:=leaf_faces[i].material as ShaderMaterial
		coating.set_shader_parameter("gray_amount",0.0 if unlocked[i] else 1.0)
		if n.visible: n.focus_mode=Control.FOCUS_ALL
	phase.text=["壹  /  破土","贰  /  抽青","叁  /  盘根","肆  /  参天"][art_stage]
	if early: phase.text="贰  /  抽青"
	meter.text="已点亮  %02d / %02d" % [growth_count,leaf_count]
	wallet.text=str(points)
	YARD_INK.fit(wallet,34,10,102)
	ink_chrome.queue_redraw()
	active_badge.visible=first_leaf_unlocked and not busy
	look_btn.visible=camera_limit>1.0
	footer.text="滚轮 · 沿树干攀升" if camera_limit>1.0 else ("击败 Boss 获得肥料" if points==0 else "悬停查看 · 点击施肥")
	look_btn.text="回到地面" if camera_offset>camera_limit*.46 else "仰望树冠"
	if not busy: _link_focus()
	_style_edges()
	world.get_node("GroundContact").queue_redraw()

func _link_focus() -> void:
	for n in leaf_nodes:
		if not n.visible: continue
		for side in 4:
			var axis:Vector2=[Vector2.LEFT,Vector2.UP,Vector2.RIGHT,Vector2.DOWN][side]
			var score:=INF
			var pick: Button=n
			for other in leaf_nodes:
				if n==other or not other.visible: continue
				var d:=other.position-n.position
				if d.dot(axis)<6.0: continue
				var value:=d.length()+absf(d.cross(axis))*1.75
				if value<score:
					score=value
					pick=other
			if pick==n and look_btn.visible and (side==1 or side==3): pick=look_btn
			n.set_focus_neighbor(side as Side,n.get_path_to(pick))

func _activate(i: int) -> void:
	if busy or not leaf_nodes[i].visible or not _available(i) or unlocked[i]: return
	var entry: Dictionary=WISDOM.nodes()[i]
	var cost:=int(entry.cost)
	if cost>points:
		MintAudio.play_sfx("ui_error")
		_enter_tip(i)
		tip_action.text="肥料不足 · 击败 Boss 获得"
		return
	if not persist_leaf.is_valid() or int(persist_leaf.call(i))!=OK:
		MintAudio.play_sfx("ui_error")
		_enter_tip(i)
		tip_action.text="保存失败 · 请重试"
		return
	MintAudio.play_sfx("wisdom_grow")
	points-=cost
	profile_flags[entry.id]=true
	if i==0: first_leaf_unlocked=true
	unlocked[i]=true
	growth_count+=1
	if leaf_fade!=null: leaf_fade.kill()
	hiding_leaves_for_growth=false
	_set_leaf_overlays_alpha(1.0)
	busy=true
	_hide_tip()
	flash_leaf=i
	ritual_origin=_point(i)
	ritual_time=0.0
	ritual_fx.queue_redraw()
	_refresh()
	growth=create_tween()
	growth.tween_interval(.15)
	growth.tween_callback(_continue_growth)

func _continue_growth() -> void:
	flash_leaf=-1
	var target_stage: int
	var target_height: float
	var secs: float
	var follow: bool
	if growth_count==1:
		early=true
		target_stage=1
		target_height=SHOOT_HEIGHT
		secs=.66
		follow=false
	else:
		var next:=_shape_for_growth()
		target_stage=int(next.x)
		target_height=next.y
		secs=.74
		follow=true
	var shape_changes:=target_stage!=art_stage or not is_equal_approx(target_height,art_height)
	if not shape_changes:
		busy=false
		_refresh()
		return
	if leaf_fade!=null: leaf_fade.kill()
	leaf_fade=create_tween()
	leaf_fade.tween_method(_set_leaf_overlays_alpha,1.0,0.0,.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	leaf_fade.tween_callback(func() -> void:
		hiding_leaves_for_growth=true
		_refresh()
		_grow(target_stage,target_height,secs,follow))

func _shape_for_growth() -> Vector2:
	if growth_count==0: return Vector2(0,SAP_HEIGHT)
	var all_shoot_leaves:=unlocked[1] and unlocked[2] and unlocked[3]
	# Old profiles can already own a deeper branch. Keep it active and visible
	# rather than demoting their illustration to enforce the gate retroactively.
	var has_legacy_branch:=false
	for i in range(4,leaf_count):
		if unlocked[i]: has_legacy_branch=true
	if not all_shoot_leaves and not has_legacy_branch: return Vector2(1,252)
	# Give players two intermediate silhouettes; a deep branch can bring the crown sooner.
	var frontier_needs_crown:=false
	for i in range(10,leaf_count):
		if int(WISDOM.nodes()[i].parent) > 0 and _available(i): frontier_needs_crown=true
	if growth_count<6 and not frontier_needs_crown:
		return Vector2(2,minf(424.0,373.0+float(growth_count)*10.0))
	return Vector2(3,minf(1100.0,795.0+float(growth_count-4)*27.0))

func _height_limit(stage: int, height: float) -> float:
	return maxf(0.0,height-(420.0 if stage==3 else 400.0))

func _grow(st:int,height:float,secs:float,follow:bool) -> void:
	if camera_motion!=null: camera_motion.kill()
	_refresh()
	growth=create_tween().set_parallel(true)
	var old_h:=art_height
	var same:=st==art_stage
	if same:
		_layout_cel(cel,st,height)
		cel.scale=Vector2.ONE*(old_h/height)
		growth.tween_property(cel,"scale",Vector2.ONE,secs).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		_layout_cel(incoming,st,height)
		incoming.scale=Vector2(.95,.74)
		incoming.show()
		incoming.modulate.a=0.0
		growth.tween_property(incoming,"scale",Vector2.ONE,secs).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		growth.tween_property(incoming,"modulate:a",1.0,secs*.72).set_delay(.07)
		growth.tween_property(cel,"modulate:a",0.0,secs*.48).set_delay(.13)
	art_stage=st
	art_height=height
	camera_limit=_height_limit(st,height)
	camera_target=clampf(camera_offset,0.0,camera_limit)
	if follow and keyboard:
		var destination:=_frontier_camera()
		camera_target=destination
		growth.tween_method(_set_camera,camera_offset,destination,secs).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	growth.finished.connect(_finish_growth.bind(same))

func _finish_growth(same:bool) -> void:
	if not same:
		var old:=cel
		old.hide()
		cel=incoming
		incoming=old
		cel.modulate=Color.WHITE
	if early:
		early=false
		_grow(1,252.0,.48,false)
		return
	busy=false
	hiding_leaves_for_growth=false
	_set_leaf_overlays_alpha(0.0)
	_refresh()
	if leaf_fade!=null: leaf_fade.kill()
	leaf_fade=create_tween()
	leaf_fade.tween_method(_set_leaf_overlays_alpha,0.0,1.0,.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if keyboard:
		for i in leaf_count:
			if leaf_nodes[i].visible and not unlocked[i]:
				leaf_nodes[i].grab_focus()
				break

func _frontier_camera() -> float:
	var lowest:=0.0
	for i in range(1,leaf_count):
		if not world_edges[i].is_empty() and not unlocked[i] and _available(i): lowest=maxf(lowest,148.0-_point(i).y)
	if growth_count==leaf_count: return camera_limit*.77
	return clampf(lowest,0.0,camera_limit)

func _set_camera(v:float) -> void:
	camera_offset=clampf(v,0.0,camera_limit)
	world.position.y=camera_offset
	# The distant sky moves much less than the trunk; dissolve out the horizon as we climb.
	plate.position.y=minf(camera_offset*.29,148.0)
	plate.modulate.a=1.0-smoothstep(15.0,243.0,camera_offset)
	cloud.position.y=0.0
	_refresh()

func _pan(desired:float,secs:float) -> void:
	if busy: return
	if camera_motion!=null: camera_motion.kill()
	_hide_tip()
	camera_target=clampf(desired,0.0,camera_limit)
	camera_motion=create_tween()
	camera_motion.tween_method(_set_camera,camera_offset,camera_target,secs).set_trans(Tween.TRANS_SINE)
	
func _look() -> void:
	if busy: return
	_pan(0.0 if camera_offset>camera_limit*.46 else camera_limit,.58)

func _make_rim(label_name: String) -> Line2D:
	var l:=Line2D.new()
	l.name=label_name
	l.z_index=1
	l.closed=true
	l.joint_mode=Line2D.LINE_JOINT_ROUND
	l.antialiased=true
	world.add_child(l)
	return l

func _style_edges() -> void:
	for i in rims.size():
		var rim:=rims[i]
		var glow:=glows[i]
		rim.visible=leaf_faces[i].visible
		glow.visible=rim.visible
		soft_glows[i].visible=rim.visible
		var is_lit:=unlocked[i]
		var is_hot:=hot==i or flash_leaf==i
		var base_w: float=[1.65,1.55,1.25,1.05][art_stage] as float
		if is_lit or is_hot:
			rim.width=base_w+(.35 if is_hot else 0.0)
		else:
			rim.width=base_w*0.76
		if is_lit:
			rim.default_color=Color(1.0,.99,.92,.99)
		elif is_hot:
			rim.default_color=Color(.96,.95,.93,.86)
		else:
			rim.default_color=Color(.74,.77,.84,.42)
		_pulse_leaf(i)

func _enter_tip(i:int) -> void:
	if busy: return
	hot=i
	_show_leaf_tip(i,_point(i)+Vector2(0,camera_offset))
	_style_edges()

func _show_leaf_tip(i: int, at: Vector2) -> void:
	if busy: return
	var entry: Dictionary=WISDOM.nodes()[i]
	var has_amount:=not str(entry.effect_value).is_empty()
	var accent:=Color("#f0d6f4")
	var base_tint:=Color("#f3ddce")
	var right_side:=at.x<624.0
	var x:=(at.x+43.0 if right_side else at.x-355.0)+_last_ox
	tip_label.text=entry.title
	tip_kind.text=entry.branch
	tip_effect.visible=false
	tip_bonus.visible=has_amount
	tip_body.text=entry.copy
	var body_w:=194.0 if has_amount else 262.0
	var body_px:=15 if has_amount else (13 if entry.copy.length()>34 else 14)
	MintGardenText.copy(tip_body,body_px,accent if has_amount else base_tint)
	tip_bonus.text=str(entry.get("effect_value",""))
	if has_amount:
		YARD_INK.fit(tip_bonus,28,18,65)
		YARD_INK.fit(tip_body,15,12,191)
	var para:=TextParagraph.new()
	para.width=body_w
	para.break_flags=TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_GRAPHEME_BOUND
	para.add_string(tip_body.text,tip_body.get_theme_font("font"),tip_body.get_theme_font_size("font_size"))
	var measured_h:=maxf(32.0,ceilf(para.get_size().y)+6.0)
	tip_body.position=Vector2(24,75)
	tip_body.size=Vector2(body_w,measured_h)
	tip_body.vertical_alignment=VERTICAL_ALIGNMENT_CENTER if has_amount else VERTICAL_ALIGNMENT_TOP
	var sep_y:=75.0+measured_h+6.0
	tip_action.position=Vector2(24,sep_y+4.0)
	var total_h:=maxf(140.0,sep_y+33.0)
	tooltip.size=Vector2(310.0,total_h)
	tooltip.position=Vector2(clampf(x,34.0+_last_ox,654.0+_last_ox),clampf(at.y-62.0,126.0,590.0-total_h))
	var leaf_span:=_bounds(world_edges[i]).size.x*.35 if hot==i else 0.0
	note_pin=Vector2(at.x+_last_ox+(leaf_span if right_side else -leaf_span),at.y)-tooltip.position
	tooltip.queue_redraw()
	var cost:=int(entry.cost)
	var was_lit:=unlocked[i]
	tip_action.text="已点亮 · 本后院生效" if was_lit else ("%d 肥料 · 点击施肥" % cost if points>=cost else "需要 %d 肥料 · 击败 Boss 或解锁成就获得" % cost)
	tooltip.show()

func _show_first_leaf_status() -> void:
	_show_leaf_tip(0,Vector2(862,145))


func _leaf_motion(evt: InputEvent,i: int) -> void:
	if evt is InputEventMouseMotion and not busy and hot!=i:
		_enter_tip(i)

func _exit_tip(i:int) -> void:
	if hot==i and not keyboard: _hide_tip()

func _focus_tip(i:int) -> void:
	if keyboard: _enter_tip(i)

func _blur_tip(i:int) -> void:
	if keyboard and hot==i: _hide_tip()

func _hide_tip() -> void:
	hot=-1
	tooltip.hide()
	_style_edges()

func _draw_journal(mat:Control,wash:Texture2D) -> void:
	# Fade the sky under the lettering, not the playable branches. This stays
	# pinned to the corners while the tree itself moves behind the page.
	mat.draw_texture_rect(wash,Rect2(-142,-74,504,275),false)
	mat.draw_texture_rect(wash,Rect2(631,-86,494,278),false)
	# A narrow floating lozenge: readable even over the lit bark, without
	# covering the leaves (last accessible leaf centre is at y=529).
	var ribbon:=PackedVector2Array([Vector2(380,559),Vector2(390,544),Vector2(610,544),Vector2(620,559),Vector2(610,574),Vector2(390,574),Vector2(380,559)])
	mat.draw_colored_polygon(ribbon,Color("#1d1934ec"))
	mat.draw_polyline(ribbon,Color("#d4ab80b8"),1.2,true)
	for x in [397,603]: mat.draw_circle(Vector2(x,559),2.0,Color("#ffdd9f"),true,-1.0,true)

func _build_controls() -> void:
	var mat:=Control.new()
	mat.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(mat)
	mat.draw.connect(_draw_journal.bind(mat,YARD_INK.wash(Color("#181530d9"))))
	var title:=_text(self,"NurseryTitle",Rect2(40,43,235,58),"智慧树",49,Color("#fff0d5"))
	title.add_theme_font_override("font",_font(PackedStringArray(["KaiTi","STKaiti","Noto Serif CJK SC","Microsoft YaHei"]),600))
	title.add_theme_constant_override("outline_size",0)
	var latin:=_text(self,"Almanac",Rect2(43,24,200,22),"T H E   W I S D O M   T R E E",11,Color("#edc391"))
	latin.add_theme_font_override("font",_font(PackedStringArray(["Georgia"]),700))
	phase=_text(self,"GrowthPhase",Rect2(44,107,250,22),"壹  /  破土",14,Color("#f9d8ae"))
	var chrome:=Control.new()
	chrome.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(chrome)
	chrome.draw.connect(func():
		var brass:=Color("#edc39991")
		chrome.draw_line(Vector2(44,103),Vector2(219,103),brass,1.0,true)
		chrome.draw_line(Vector2(44,103),Vector2(76,103),Color("#ffe3a7"),2.0,true)
		chrome.draw_line(Vector2(785,90),Vector2(955,90),brass,1.0,true)
		var marks:=mini(leaf_count,20)
		var filled:=floori(float(marks)*float(growth_count)/float(maxi(1,leaf_count)))
		for j in marks:
			var fraction:=float(j)/float(maxi(1,marks-1))
			var x:=791.0+minf(160.0,10.25*float(marks-1))*fraction
			var y:=101.0-(2.2*sin(fraction*PI))
			var petal:=PackedVector2Array([Vector2(x-2,y+3),Vector2(x-1,y-1),Vector2(x+4,y-4),Vector2(x+3,y+1)])
			chrome.draw_colored_polygon(petal,Color("#f9d39c") if j<filled else Color("#f5cba355"))
		if camera_limit>0:
			chrome.draw_line(Vector2(970,198),Vector2(970,452),Color("#e6c5b254"),1.0,true)
			for j in [0,1,2]:
				chrome.draw_circle(Vector2(970,198+127*j),2.3,Color("#e6c5b2a3"),true,-1.0,true)
			var marker:=Vector2(970,lerpf(452,198,camera_offset/camera_limit))
			chrome.draw_colored_polygon(PackedVector2Array([marker+Vector2(-6,0),marker+Vector2(0,-7),marker+Vector2(6,0),marker+Vector2(0,7)]),Color("#ffddac")))
	ink_chrome=chrome
	_picture(self,FERTILIZER,Rect2(778,31,36,36),0)
	_text(self,"PointLabel",Rect2(818,39,36,25),"肥料",15,Color("#f3d4b8"))
	wallet=_text(self,"WalletPoints",Rect2(853,28,104,43),str(points),34,Color("#ffefce"),HORIZONTAL_ALIGNMENT_RIGHT)
	wallet.add_theme_font_override("font",_font(PackedStringArray(["Georgia","Microsoft YaHei"]),500))
	meter=_text(self,"GrowthCount",Rect2(785,65,165,20),"",12,Color("#e3c5b6"))

	_button("BackToYard",Rect2(37,541,139,34),"‹   返回后院",func(): back_requested.emit(),true)
	look_btn=_button("LookAtCrown",Rect2(818,541,141,34),"仰望树冠",_look,true)
	footer=_text(self,"FooterHint",Rect2(404,545,192,28),"",13,Color("#eedbc4"),HORIZONTAL_ALIGNMENT_CENTER)

	active_badge=_button("FirstTalentActive",Rect2(783,118,176,31),("%s · 已点亮" % str(WISDOM.nodes()[0].title)),_show_first_leaf_status)
	active_badge.add_theme_font_size_override("font_size",12)
	active_badge.mouse_entered.connect(_show_first_leaf_status)
	active_badge.mouse_exited.connect(_hide_tip)

	tooltip=Panel.new()
	tooltip.size=Vector2(310,140)
	tooltip.name="LeafTooltip"
	tooltip.mouse_filter=Control.MOUSE_FILTER_IGNORE
	tooltip.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	tooltip.z_index=4
	add_child(tooltip)
	tooltip.draw.connect(_draw_leaf_note)
	tip_label=_text(tooltip,"DetailName",Rect2(23,29,211,37),"",26,Color("#fff0dc"))
	tip_label.add_theme_font_override("font",_font(PackedStringArray(["KaiTi","STKaiti","Noto Serif CJK SC","Microsoft YaHei"]),650))
	tip_label.add_theme_constant_override("outline_size",0)
	tip_kind=_text(tooltip,"DetailKind",Rect2(24,10,191,19),"",12,Color("#efc9a6"))
	tip_effect=Panel.new()
	tip_effect.mouse_filter=Control.MOUSE_FILTER_IGNORE
	tip_effect.hide()
	tooltip.add_child(tip_effect)
	tip_body=_text(tooltip,"DetailCopy",Rect2(24,75,197,32),"",15,Color("#f1d9f6"))
	tip_body.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	tip_bonus=_text(tooltip,"DetailEffect",Rect2(219,71,67,36),"",31,Color("#e8bcff"),HORIZONTAL_ALIGNMENT_RIGHT)
	tip_bonus.add_theme_font_override("font",_font(PackedStringArray(["Georgia","Microsoft YaHei"]),600))
	tip_bonus.add_theme_constant_override("outline_size",0)
	tip_action=_text(tooltip,"DetailAction",Rect2(24,111,259,21),"",12,Color("#e5bea8"))
	tooltip.hide()

func _draw_leaf_note() -> void:
	var h:=maxf(140.0,tooltip.size.y)
	var sep_y:=maxf(107.0,tip_action.position.y-4.0)
	var edge:=PackedVector2Array([Vector2(2,20),Vector2(16,5),Vector2(292,5),Vector2(307,15),Vector2(307,h-19.0),Vector2(292,h-4.0),Vector2(13,h-4.0),Vector2(2,h-15.0)])
	var shadow:=PackedVector2Array()
	for v: Vector2 in edge: shadow.append(v+Vector2(3,4))
	tooltip.draw_colored_polygon(shadow,Color("#14102585"))
	var pin:=Vector2(2 if note_pin.x<0 else 307,clampf(note_pin.y,36.0,h-35.0))
	var kink:=Vector2(lerpf(note_pin.x,pin.x,.65),pin.y)
	if note_pin.x<0 or note_pin.x>307:
		tooltip.draw_polyline(PackedVector2Array([note_pin.lerp(kink,.14),kink,pin]),Color("#ffd8a3cf"),1.2,true)
	tooltip.draw_colored_polygon(edge,Color("#241d36fc"))
	edge.append(edge[0])
	tooltip.draw_polyline(edge,Color("#d7aa82b8"),1.3,true)
	tooltip.draw_line(Vector2(23,70),Vector2(287,70),Color("#ffd3b075"),1.0,true)
	tooltip.draw_line(Vector2(23,sep_y),Vector2(287,sep_y),Color("#ffd3b04c"),1.0,true)
	YARD_INK.sprig(tooltip,Vector2(246,48),Vector2(.89,.93))

func _draw_dusk() -> void:
	# Ambient movement belongs to the environment; it is never used to mark a skill.
	for j in 27:
		var phase_seed:=j*2.39996
		var p:=Vector2(fposmod(j*191.71+27.0,970.0)+15.0,315.0+fposmod(j*71.47,248.0))
		p+=Vector2(cos(dusk_clock*.29+phase_seed)*19.0,sin(dusk_clock*.42+phase_seed)*12.0)
		p.y+=minf(camera_offset*.19,84.0)
		if p.y>570.0: continue
		var alpha:=pow(.5+.5*sin(dusk_clock*.9+phase_seed),4.0)*.68
		dusk_fx.draw_circle(p,4.0,Color(1,.71,.4,alpha*.075),true,-1.0,true)
		dusk_fx.draw_circle(p,1.3,Color(1.0,.86,.58,alpha),true,-1.0,true)

func _draw_ritual() -> void:
	if ritual_time>=1.0: return
	var t:=ritual_time
	var edge:=Color("#fff2c5")
	edge.a=pow(1.0-t,1.6)*.74
	for j in 2:
		var r:=13.0+pow(minf(t*1.2,1.0),.52)*103.0-float(j)*12.0
		var loop:=PackedVector2Array()
		for k in range(65):
			var a:=TAU*k/64.0
			loop.append(BASE+Vector2(cos(a)*r,sin(a)*r*.23))
		var line_tint:=edge
		line_tint.a*=.42 if j else .76
		ritual_fx.draw_polyline(loop,line_tint,1.25,true)
	for j in 14:
		var a:=float(j)*2.39996
		var p:=ritual_origin+Vector2(cos(a)*(10.0+57.0*t),sin(a)*18.0*t-105.0*t)
		var length:=2.0+fposmod(j*2.73,5.0)
		ritual_fx.draw_line(p,p+Vector2(-cos(a)*length*.25,length),edge,1.45,true)

func _font(families: PackedStringArray,weight: int) -> SystemFont:
	var f:=SystemFont.new()
	f.font_names=families
	f.font_weight=weight
	return f

func _picture(host:Control,tex:Texture2D,a:Rect2,z:int) -> TextureRect:
	var t:=TextureRect.new()
	t.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode=TextureRect.STRETCH_SCALE
	t.position=a.position
	t.size=a.size
	t.texture=tex
	t.z_index=z
	t.mouse_filter=Control.MOUSE_FILTER_IGNORE
	host.add_child(t)
	return t

func _box(fill:String,border:String,radius:int=10) -> StyleBoxFlat:
	var b:=StyleBoxFlat.new()
	b.bg_color=Color(fill)
	b.border_color=Color(border)
	b.set_border_width_all(1)
	b.set_corner_radius_all(radius)
	b.shadow_color=Color("#18362845")
	b.shadow_size=4
	b.shadow_offset=Vector2(0,3)
	return b

func _button(id:String,area:Rect2,copy:String,action:Callable,primary:=false) -> Button:
	var b:=Button.new()
	b.name=id
	b.text=copy
	b.position=area.position
	b.size=area.size
	var base:=_box("#262335e3" if primary else "#252235be","#dfb68b9e" if primary else "#e3bba351",0)
	var hover:=_box("#48354c","#f1c49c",0)
	var pressed:=_box("#382c44","#f9d6a2",0)
	for box: StyleBoxFlat in [base,hover,pressed]:
		box.shadow_size=2
		box.shadow_offset=Vector2(0,2)
		box.shadow_color=Color("#0d0a1c91")
		box.corner_radius_top_left=9
		box.corner_radius_top_right=3
		box.corner_radius_bottom_left=3
		box.corner_radius_bottom_right=9
		box.set_content_margin_all(3.0)
	b.add_theme_stylebox_override("normal",base)
	b.add_theme_stylebox_override("hover",hover)
	b.add_theme_stylebox_override("pressed",pressed)
	b.add_theme_stylebox_override("focus",hover)
	for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		b.add_theme_color_override(state,Color("#ffebd2"))
	b.add_theme_font_size_override("font_size",15 if primary else 13)
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.pressed.connect(func() -> void:
		MintAudio.play_sfx("ui_back" if copy.contains("返回") else "ui_click")
		action.call())
	add_child(b)
	return b

func _text(host:Control,id:String,area:Rect2,copy:String,px:int,c:Color,align:=HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l:=MintBattleMaterials.label(host,area,px,c,align)
	l.name=id
	l.text=copy
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	MintGardenText.copy(l,px,c)
	return l
