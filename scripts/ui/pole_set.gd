extends Node2D
## Two empty sprint cels, two original fists and the same shaft used on release.
## Sprite-local pixels. The model alone decides when the cap actually plants.
const RUN := MintVaulterArt.RUN
const LEAD := 14.0 # one step, in lawn units
const CARRY := -2.237
const CUT := [
	[0,0, 408,0, 408,139, 214,140, 217,177, 243,191, 271,212, 288,293, 408,299, 408,465, 0,465, 0,247, 167,242, 173,205, 159,184, 156,166, 130,180, 50,176, 50,156, 0,156],
	[0,0, 287,0, 287,133, 174,134, 186,172, 206,184, 217,210, 222,238, 215,293, 287,316, 287,469, 0,469, 0,226, 123,225, 133,198, 121,177, 118,155, 96,177, 0,167]
]
const FACE := [
	[0,0, 318,0, 318,138, 192,138, 143,177, 62,177, 62,143, 0,143],
	[0,0, 264,0, 264,135, 148,134, 108,169, 45,169, 44,127, 0,127]
]
const FISTS := [
	[12,19, 31,12, 44,11, 54,20, 59,45, 47,41, 37,50, 40,61, 28,63, 11,47, 7,33],
	[64,93, 70,85, 91,75, 115,78, 123,94, 118,106, 106,112, 100,113, 90,125, 78,122, 63,102]
]
const PALMS := [Vector2(31,36), Vector2(87,99)]
const INK := Color("#403125")
var phase := 0.0
var angle := CARRY
var tip := Vector2.ZERO
var tail := Vector2.ZERO
var near := Vector2.ZERO
var far := Vector2.ZERO
var cel := 0

static func sample(view: Dictionary, z: MintZombie, model: MintBattle, frozen: bool) -> float:
	var old := float(view.get("set_phase",0.0))
	var dt := maxf(0.0,model.now - float(view.get("set_time",model.now)))
	view["set_time"] = model.now
	if frozen: return old
	var gap := LEAD
	if z.targetable() and z.released_until <= model.now:
		for p: MintPlant in model.plants_in_row(z.row):
			if p.bounds.get_center().x < z.center_x():
				gap = minf(gap,z.x - p.bounds.end.x - 21.0)
	# If a target is dug up during preparation, lower the hands back into the run.
	var value := maxf(1.0 - maxf(0.0,gap) / LEAD, old - dt / 210.0)
	view["set_phase"] = value
	return value

func pose(body: Dictionary, t: float, zoom: float, headroom: float, top: bool, planted_zoom: float, end_angle: float, length: float) -> void:
	cel = int(body.texture.region.position.x > 500.0)
	# Match the existing planted layer while the lower end crosses the plant.
	z_index = 2 if t > 0.45 else 0
	position = -body.texture.get_size() * 0.5
	phase = t
	var f := lerpf(t,smoothstep(0.0,1.0,t),0.6)
	var root: Vector2 = body.origin
	var unit := planted_zoom / zoom
	var goal := root + Vector2(-82,-4)/zoom + Vector2.from_angle(end_angle) * 309.0 * unit
	angle = lerpf(CARRY,end_angle,f)
	var axis := Vector2.from_angle(angle)
	near = (root + Vector2(-58,-189)).lerp(goal,f) + Vector2(0.0,21.0*sin(PI*f))
	far = near + axis * lerpf(81.0,65.0 * unit,f)
	# The tip foreshortens in the vertical pass. Don't sweep under the lawn
	# or draw the opposite cap across the seed tray on the top lane.
	var clearance := 4.0 + 9.0*sin(PI*f)
	var lower := minf(lerpf(141.0,309.0*unit,f),(root.y-clearance/zoom-near.y)/-axis.y)
	var upper := lerpf(322.0,length/zoom - 309.0*unit,f)
	if top: upper = minf(upper,(near.y-root.y+headroom/zoom)/-axis.y)
	tip = near - axis * lower
	tail = near + axis * upper
	queue_redraw()

func _patch(points: Array, origin: Vector2, offset := Vector2.ZERO, pivot := Vector2.ZERO, turn := 0.0) -> void:
	var vertices := PackedVector2Array()
	var uv := PackedVector2Array()
	for i in range(0,points.size(),2):
		var p := Vector2(points[i],points[i+1])
		vertices.append((p-pivot).rotated(turn)+offset)
		uv.append((p+origin)/RUN.get_size())
	draw_polygon(vertices,PackedColorArray([Color.WHITE]),uv,RUN)

func _arm(shoulder: Vector2, elbow: Vector2, wrist: Vector2, shade: float) -> void:
	var tint := Color.WHITE.darkened(shade)
	for joint in [shoulder,elbow,wrist]: draw_circle(joint,12.0,INK)
	draw_polyline(PackedVector2Array([shoulder,elbow,wrist]),INK,23.0)
	for joint in [shoulder,elbow,wrist]: draw_circle(joint,9.4,Color("#bca779").darkened(shade))
	var uv := PackedVector2Array([Vector2(281,698),Vector2(330,708),Vector2(330,722),Vector2(281,712)])
	for i in 4: uv[i] /= RUN.get_size()
	for a: Vector2 in [shoulder,wrist]:
		var n := (elbow-a).normalized().orthogonal()*9.5
		draw_polygon(PackedVector2Array([a+n,elbow+n,elbow-n,a-n]),PackedColorArray([tint]),uv,RUN)

func _draw() -> void:
	var origin: Vector2 = MintVaulterArt.RUN_POSES[3+cel][0].position
	var shoulder := Vector2(157,175) if cel == 0 else Vector2(123,165)
	var front := Vector2(207,161) if cel == 0 else Vector2(172,153)
	var turn := angle-CARRY
	var back := far + Vector2(18,6).rotated(turn*0.32)
	var wrist := near + Vector2(16,-5).rotated(turn*0.40)
	_arm(shoulder,shoulder.lerp(back,0.46)+Vector2(12,36),back,0.15)
	_patch(CUT[cel],origin)
	var rod := MintVaulterArt.dropped_pole()
	var scale_rod := tip.distance_to(tail)/(rod.get_size().length()*0.94)
	draw_set_transform((tip+tail)*0.5,angle+0.82,Vector2.ONE*scale_rod)
	draw_texture(rod,-rod.get_size()*0.5)
	draw_set_transform(Vector2.ZERO)
	_patch(FISTS[0],Vector2(1174,193),far,PALMS[0],turn)
	# Pass behind the face, not across the eyes.
	_patch(FACE[cel],origin)
	_arm(front,front.lerp(wrist,0.5)+Vector2(50,17),wrist,0.0)
	_patch(FISTS[1],Vector2(1174,193),near,PALMS[1],turn)
