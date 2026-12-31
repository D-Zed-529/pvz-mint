extends RefCounted
class_name MintPlantCombatArt

# Two mirrored single heads, two articulated stems, one grounded leaf cluster.
const PAIR_LEAVES := preload("res://assets/combat/double_chomper_root.png")
const PAIR_NECK := preload("res://assets/combat/double_chomper_neck.png")
const PAIR_ROOT_WIDTH := 61.0
const PAIR_SCALE := 0.8
const PAIR_SPACING := 0.90 # centre separation in scaled portrait widths
const CHOMPER := preload("res://assets/combat/chomper_motion.png")
const CHOMPER_DIGEST := preload("res://assets/combat/chomper_supper.png")
const CHOMPER_CLOSE := preload("res://assets/combat/chomper_jaw_inbetween.png")
const WALNUT := preload("res://assets/combat/wallnut_shell_stages.png")
const THORN_BASE := preload("res://assets/portraits_v2/plants/wallnut_thorn.png")
const THORN_WEAR_PATHS := ["res://assets/portraits_v2/plants/wallnut_thorn_wear_1.png", "res://assets/portraits_v2/plants/wallnut_thorn_wear_2.png"]
const PUMPKIN := preload("res://assets/combat/pumpkin_shells.png")
const SUNFLOWER := preload("res://assets/combat/sunflower_bloom_poses.png")
const TWIN_SUNFLOWER := preload("res://assets/combat/twin_sunflower_bloom_poses.png")
const CHOMP := [Rect2(55, 8, 480, 539), Rect2(675, 81, 526, 466),
	Rect2(118, 16, 964, 1152), Rect2(675, 599, 490, 601), Rect2(207, 65, 826, 1061)]
const ROOTS := [Vector2(194, 531), Vector2(207, 458), Vector2(411, 1126), Vector2(203, 592), Vector2(374, 1039)]
const DIGEST_ART_SCALE := 532.0 / 1126.0
const CLOSE_ART_SCALE := 538.0 / 1039.0
const WALNUT_STAGES := [Rect2(34, 2, 650, 710), Rect2(758, 2, 650, 710), Rect2(1483, 2, 650, 710)]
const SHELL := [Rect2(11, 175, 703, 392), Rect2(735, 175, 703, 392), Rect2(1459, 175, 703, 392)]
const FLOWER_CELS := [
	[Rect2(61, 108, 566, 626), Vector2(381, 727)],
	[Rect2(695, 22, 575, 714), Vector2(1018, 727)],
	[Rect2(1364, 165, 631, 574), Vector2(1744, 729)],
]
const TWIN_CELS := [
	[Rect2(21, 67, 659, 606), Vector2(371, 666)],
	[Rect2(733, 19, 698, 653), Vector2(1066, 665)],
	[Rect2(1479, 148, 662, 525), Vector2(1803, 666)],
]
# Lower cheek contours for idle, then CHOMP order, in a 310-wide reference.
# Keep the original canvas so the jaw, wrist and animation pivots don't move.
const CHEEKS := [
	[Vector2(61,166), Vector2(69,188), Vector2(84,210), Vector2(113,235), Vector2(154,258), Vector2(183,263)],
	[Vector2(82,145), Vector2(90,175), Vector2(104,201), Vector2(139,230), Vector2(191,248)],
	[Vector2(78,112), Vector2(86,135), Vector2(107,153), Vector2(148,169)],
	[Vector2(58,165), Vector2(70,191), Vector2(90,218), Vector2(130,249)],
	[Vector2(97,156), Vector2(109,174), Vector2(128,189), Vector2(149,197), Vector2(170,200)],
	[Vector2(75,160), Vector2(87,185), Vector2(107,206), Vector2(138,222)]
]
static var pair_heads := {}
static var chomp_frames: Array[AtlasTexture] = []
static var walnut_frames: Array[AtlasTexture] = []
static var thorn_frames: Array[AtlasTexture] = []
static var pumpkin_frames: Array[AtlasTexture] = []
static var flower_frames := {}

# One local layer per equipped plant, never a separate particle tree. The
# four pieces share the final mask's UVs and stop when the sprite is re-used.
class PumpkinShell extends Sprite2D:
	const BREAK_MS := 240.0
	const WIDTH := 82.0
	# Outward travel, lift (logical pixels), turn. Two cheeks and two rim ends.
	const TOSS := [Vector3(-13,11,-1.43),Vector3(-5,3,-0.66),Vector3(5,7,0.82),Vector3(13,13,1.31)]
	static var pieces: Array[Dictionary] = []
	var phase := 0.0

	static func _cut_once() -> void:
		var tile: Rect2 = SHELL[2]
		# Adjacent pieces share a ragged edge. Preserve both eyes and the bite.
		var seams := [
			[Vector2.ZERO,Vector2(0,392)],
			[Vector2(147,0),Vector2(130,138),Vector2(159,194),Vector2(123,260),Vector2(162,392)],
			[Vector2(343,0),Vector2(366,145),Vector2(310,219),Vector2(370,277),Vector2(337,392)],
			[Vector2(553,0),Vector2(562,177),Vector2(602,262),Vector2(561,284),Vector2(529,392)],
			[Vector2(703,0),Vector2(703,392)]]
		for i in TOSS.size():
			var path: Array = seams[i].duplicate()
			path.reverse()
			path.append_array(seams[i+1])
			var center := Vector2((seams[i][0].x+seams[i+1][0].x)*0.5,tile.size.y*0.5)
			var xy := PackedVector2Array()
			var uv := PackedVector2Array()
			for point: Vector2 in path:
				xy.append(point-center)
				uv.append((point+tile.position)/PUMPKIN.get_size())
			pieces.append({"xy":xy,"uv":uv,"origin":center-tile.size*0.5})

	func split(t: float) -> void:
		if region_enabled and t==phase: return
		if pieces.is_empty(): _cut_once()
		# Hide the default quad with its empty region, not a null texture.
		# The writer may sample a new cover before the next UI redraw.
		region_enabled = true
		phase = t
		queue_redraw()

	func _draw() -> void:
		if not region_enabled: return
		var spread := 1.0-(1.0-phase)*(1.0-phase)
		var fade := Color(1,1,1,1.0-smoothstep(0.45,1.0,phase))
		for i in pieces.size():
			var v: Vector3 = TOSS[i]
			var rise := 14.0*phase*phase-v.y*sin(phase*PI)
			var piece := pieces[i]
			draw_set_transform(piece.origin+Vector2(v.x*spread,rise)/scale,v.z*phase,Vector2.ONE*(1.0-0.52*spread))
			draw_colored_polygon(piece.xy,fade,piece.uv,PUMPKIN)
		draw_set_transform(Vector2.ZERO)

static func stage(fraction: float) -> int:
	return 2 if fraction <= 1.0 / 3.0 else (1 if fraction <= 2.0 / 3.0 else 0)

# Pin the wrist behind the lip. Only the fingers and palm hang outside;
# the same local pose mirrors with the rear jaw.
const OLD_DIGEST := preload("res://assets/portraits_v2/plants/chomper_full.png")
static func mouthful(jaw: Node2D, active: bool, lip: Vector2, size_factor: float,
		clock: float, closed_for: float, gulp: float) -> void:
	var meal := jaw.get_node_or_null("Mouthful") as Sprite2D
	if not active or closed_for <= 0.0 or gulp >= 0.33:
		if meal: meal.hide()
		return
	if not meal:
		meal = Sprite2D.new()
		meal.name = "Mouthful"
		meal.texture = _crop(OLD_DIGEST, Rect2(420, 176, 82, 110))
		meal.show_behind_parent = true
		meal.centered = false
		meal.offset = -Vector2(0, 39)
		jaw.add_child(meal)
	var tug := sin(clampf(fposmod(clock, 1110.0) / 340.0, 0.0, 1.0) * TAU)
	var draw_in := 1.0 - smoothstep(0.0, 116.0, closed_for) + smoothstep(0.04, 0.33, gulp)
	meal.visible = true
	meal.position = lip - Vector2(5.0 * tug + 95.0 * draw_in, 12.0 * draw_in) * size_factor
	meal.rotation = 0.37 + 0.10 * tug - 0.20 * draw_in
	meal.scale = Vector2.ONE * size_factor * (1.0 - 0.64 * draw_in)

static func pair_head(source: Texture2D) -> Texture2D:
	if pair_heads.has(source): return pair_heads[source]
	var image: Image = source.get_image().duplicate()
	image.convert(Image.FORMAT_RGBA8)
	var scale := image.get_width() / 310.0
	var contour: Array = CHEEKS[chomp_frames.find(source) + 1]
	var start: Vector2 = contour[0] * scale
	for i in range(1, contour.size()):
		var end: Vector2 = contour[i] * scale
		for y in range(roundi(start.y), roundi(end.y)):
			var edge := remap(y, start.y, end.y, start.x, end.x)
			image.fill_rect(Rect2i(0, y, roundi(edge), 1), Color(0, 0, 0, 0))
		start = end
	var bottom := roundi(start.y)
	image.fill_rect(Rect2i(0, bottom, image.get_width(), image.get_height() - bottom), Color(0, 0, 0, 0))
	pair_heads[source] = ImageTexture.create_from_image(image)
	return pair_heads[source]

static func chomp_pose(index: int) -> AtlasTexture:
	if chomp_frames.is_empty():
		var sheets := [CHOMPER, CHOMPER, CHOMPER_DIGEST, CHOMPER, CHOMPER_CLOSE]
		for i in CHOMP.size(): chomp_frames.append(_crop(sheets[i], CHOMP[i]))
	return chomp_frames[index]

static func guard_pose(kind: int, wear: int) -> AtlasTexture:
	if kind == 1:
		if thorn_frames.is_empty():
			# All three are aligned on the original large-spike portrait's
			# unchanged canvas. Use its exact alpha crop for every stage so
			# cracks never make the silhouette, spikes or ground pivot jump.
			var region := Rect2(THORN_BASE.get_image().get_used_rect())
			thorn_frames.append(_crop(THORN_BASE, region))
			for path: String in THORN_WEAR_PATHS:
				var texture := load(path) as Texture2D if ResourceLoader.exists(path) else THORN_BASE
				if texture == null or texture.get_size() != THORN_BASE.get_size(): texture = THORN_BASE
				thorn_frames.append(_crop(texture, region))
		return thorn_frames[wear]
	if walnut_frames.is_empty():
		for region: Rect2 in WALNUT_STAGES: walnut_frames.append(_crop(WALNUT, region))
	return walnut_frames[wear]

static func pumpkin_pose(wear: int) -> AtlasTexture:
	if pumpkin_frames.is_empty():
		for region: Rect2 in SHELL: pumpkin_frames.append(_crop(PUMPKIN, region))
	return pumpkin_frames[wear]

static func flower_pose(twin: bool, phase: int) -> Dictionary:
	if not flower_frames.has(twin):
		var bank: Array[Dictionary] = []
		for cel: Array in TWIN_CELS if twin else FLOWER_CELS:
			bank.append({"texture": _crop(TWIN_SUNFLOWER if twin else SUNFLOWER, cel[0]), "root": cel[1] - cel[0].position})
		flower_frames[twin] = bank
	return flower_frames[twin][phase]

static func _crop(atlas: Texture2D, region: Rect2) -> AtlasTexture:
	var result := AtlasTexture.new()
	result.atlas = atlas
	result.region = region
	result.filter_clip = true
	return result
