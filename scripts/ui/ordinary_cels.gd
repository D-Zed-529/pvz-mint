extends Sprite2D
## The lower cels keep their sole/hip origin. A separate painted upper pose
## lets the arms reach and recover without resetting the planted leg.
## During the planted part of each step the shoe is painted one texel farther
## back for each texel of real travel to the left. No runtime body warping.
# Keep these shared atlas properties for the portrait and legacy cel callers.
# A live puppet never needs the arm, bite or recovery sheets.
static var ATLAS: Texture2D:
	get:
		if ATLAS == null: ATLAS = load("res://assets/combat/ordinary_ink.png")
		return ATLAS
static var UPPER_ATLAS: Texture2D:
	get:
		if UPPER_ATLAS == null: UPPER_ATLAS = load("res://assets/combat/ordinary_arms.png")
		return UPPER_ATLAS
static var FEED_ATLAS: Texture2D:
	get:
		if FEED_ATLAS == null: FEED_ATLAS = load("res://assets/combat/ordinary_overlap.png")
		return FEED_ATLAS
static var RETURN_ATLAS: Texture2D:
	get:
		if RETURN_ATLAS == null: RETURN_ATLAS = load("res://assets/combat/ordinary_overlap_return.png")
		return RETURN_ATLAS
const CONTACT_SHADE := preload("res://assets/combat/ordinary_sole_shade.svg")
const Feeding := preload("res://scripts/ui/ordinary_overlap_points.gd")
const UPPER_CELL := Vector2i(268, 280)
const UPPER_AT := Vector2(26, 12)
const ELEVATIONS := 8
const POSES_PER_ROW := 8
const CYCLE_CELS := 32
const INTRO_CELS := 8
const RETURN_CELS := 3
const RETURN_CELL := Vector2i(184, 192)
const CHEW_MS := 1280.0
const REACH_MS := 320.0
const RETURN_MS := 200.0
const RETURN_LIFT := [0.83, 0.46, 0.14]
enum FeedingState { REST, REACH, CYCLE, RETURN }
const CELL := Vector2i(360, 376)
const SOLE := Vector2(179, 348)
const PAINTED_HEIGHT := 320.0
const STEP_CELS := 16
const WALK_COUNT := STEP_CELS * 2
const LONG_STEP := 52.0
const SHORT_STEP := 44.0
const CYCLE := LONG_STEP + SHORT_STEP
const EAT := WALK_COUNT
const FALL := EAT + 8
const PORTRAIT_ROW := 6
const AIR_STILL := PORTRAIT_ROW * 8 + 1
const LANDING_MS := [0.0, 42.0, 85.0, 130.0, 174.0, 222.0, 268.0, 315.0]
var index := -1
var step_distance := 0.0
var upper := Sprite2D.new()
var lift_weight := 0.0
var curl_weight := 0.0
var upper_index := -1
var jaw_cel := 0
var ground_marks: Array[Sprite2D] = []
var feeding_frame := -1
var feeding_state := FeedingState.REST
var feeding_ms := 0.0
var release_frame := -1

static func palm_points(frame: int) -> Vector4:
	return Feeding.PALMS[frame]
static var icon: AtlasTexture

static func portrait() -> AtlasTexture:
	if icon == null:
		icon = AtlasTexture.new()
		icon.atlas = ATLAS
		icon.region = Rect2(49, PORTRAIT_ROW * CELL.y + 28, 215, 327)
		icon.filter_clip = true
	return icon

func _init() -> void:
	texture = ATLAS
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	region_enabled = true
	region_filter_clip_enabled = true
	offset = Vector2(CELL) * 0.5 - SOLE
	scale = Vector2.ONE * (1000.0 / PAINTED_HEIGHT)
	_select(0)
	upper.texture = UPPER_ATLAS
	upper.texture_filter = texture_filter
	upper.region_enabled = true
	upper.region_filter_clip_enabled = true
	upper.offset = Vector2(UPPER_CELL) * 0.5 + UPPER_AT - SOLE
	upper.use_parent_material = true
	add_child(upper)
	_arm_cel(0)
	for i in 2:
		var mark := Sprite2D.new()
		mark.texture = CONTACT_SHADE
		mark.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		mark.show_behind_parent = true
		add_child(mark)
		ground_marks.append(mark)
	_ground_contact()

func _select(cel: int) -> void:
	if cel == index: return
	index = cel
	region_rect = Rect2(Vector2i(cel % 8, cel / 8) * CELL, CELL)

func seed_walk(initial_phase: float) -> void:
	step_distance = fposmod(initial_phase, 1.0) * CYCLE

func _walking_cel() -> int:
	if step_distance < LONG_STEP:
		return mini(STEP_CELS - 1, floori(step_distance / LONG_STEP * STEP_CELS))
	return STEP_CELS + mini(STEP_CELS - 1, floori((step_distance - LONG_STEP) / SHORT_STEP * STEP_CELS))

func _arm_cel(cel: int, sheet: Texture2D = null, tile := UPPER_CELL) -> void:
	if sheet == null: sheet = UPPER_ATLAS
	if upper.texture == sheet and cel == upper_index: return
	upper_index = cel
	if upper.texture != sheet:
		upper.texture = sheet
		upper.scale = Vector2(UPPER_CELL) / Vector2(tile)
		upper.offset = Vector2(tile) * 0.5 + (UPPER_AT - SOLE) / upper.scale
	var col := cel % POSES_PER_ROW
	var row := floori(cel / float(POSES_PER_ROW))
	upper.region_rect = Rect2(Vector2i(col, row) * tile, tile)

func _clear_feed() -> void:
	feeding_frame = -1
	feeding_state = FeedingState.REST
	feeding_ms = 0.0
	release_frame = -1
	lift_weight = 0.0
	curl_weight = 0.0
	jaw_cel = 0

# One closed visual path includes BOTH hands. They are already changing in
# opposite directions on the same cel, not taking turns starting a clip.
func _feed_cycle(biting: bool, elapsed: float) -> void:
	if feeding_state == FeedingState.RETURN:
		feeding_ms += elapsed
		if feeding_ms >= RETURN_MS: _clear_feed()
		return
	if not biting:
		if feeding_state != FeedingState.REST:
			release_frame = feeding_frame
			feeding_state = FeedingState.RETURN
			feeding_ms = 0.0
		return
	match feeding_state:
		FeedingState.REST:
			feeding_state = FeedingState.REACH
			feeding_ms = 0.0
		FeedingState.REACH:
			feeding_ms += elapsed
			if feeding_ms >= REACH_MS:
				feeding_ms -= REACH_MS
				feeding_state = FeedingState.CYCLE
		FeedingState.CYCLE:
			feeding_ms = fposmod(feeding_ms + elapsed, CHEW_MS)

func _feed_art(biting: bool, leaf: Sprite2D) -> void:
	leaf.hide()
	var take := feeding_state != FeedingState.RETURN
	match feeding_state:
		FeedingState.REST:
			var walk_col := posmod(floori(index * POSES_PER_ROW / float(WALK_COUNT)), POSES_PER_ROW)
			_arm_cel(walk_col)
			return
		FeedingState.REACH:
			feeding_frame = CYCLE_CELS + mini(INTRO_CELS - 1, floori(feeding_ms / REACH_MS * INTRO_CELS))
		FeedingState.CYCLE:
			feeding_frame = mini(CYCLE_CELS - 1, floori(feeding_ms / CHEW_MS * CYCLE_CELS))
		FeedingState.RETURN:
			var bank := floori(feeding_ms / RETURN_MS * (RETURN_CELS + 1))
			if bank > 0:
				jaw_cel = 1 if bank == 1 and Feeding.JAW[release_frame] > 0 else 0
				lift_weight = float(Feeding.LIFT[release_frame]) * float(RETURN_LIFT[bank - 1])
				curl_weight = 0.0
				_arm_cel(release_frame * RETURN_CELS + bank - 1, RETURN_ATLAS, RETURN_CELL)
				return
			feeding_frame = release_frame
	jaw_cel = Feeding.JAW[feeding_frame]
	lift_weight = Feeding.LIFT[feeding_frame]
	curl_weight = float(jaw_cel) * 0.5
	_arm_cel(feeding_frame, FEED_ATLAS)
	var food: int = Feeding.FOOD[feeding_frame]
	if take and biting and food >= 0:
		var points := palm_points(feeding_frame)
		var grip := Vector2(points.x, points.y) if food == 0 else Vector2(points.z, points.w)
		leaf.position = (grip + upper.position - SOLE).rotated(rotation) * scale.x
		leaf.rotation = -0.29 if food == 0 else -0.89
		leaf.scale = Vector2.ONE * (1.08 if food == 0 else 0.93)
		leaf.show()

# Read the shoe centers from the same spacing as the 32 painted stride cels.
# Each shadow remains on the grass in depth; only its softness follows lift.
func sole_sample(foot: int) -> Vector3:
	var near := foot == 0
	var left_step := index < STEP_CELS
	var supporting := near == left_step
	var phase := (float(posmod(index, STEP_CELS)) + 0.5) / STEP_CELS
	var span := LONG_STEP if left_step else SHORT_STEP
	var initial := 159.0 if near else 158.0
	var swing := clampf(inverse_lerp(0.16 if near else 0.24, 0.87 if near else 0.90, phase), 0.0, 1.0)
	var x := initial + span * phase
	var lift := 0.0
	if not supporting:
		x += lerpf(LONG_STEP if near else SHORT_STEP, -span, smoothstep(0.0, 1.0, swing))
		lift = pow(maxf(0.0, sin(PI * swing)), 1.25) * (10.5 if near else 6.5)
	# The bottom edge of the painted boot trails its pivot; the back shoe is
	# four pixels higher in depth. Put the darkest bit at the actual sole edge.
	return Vector3(x - SOLE.x - (13.0 if near else 11.0), (348.0 if near else 344.0) - SOLE.y + 0.8, lift)

func _ground_contact() -> void:
	for leg in ground_marks.size():
		var shade := ground_marks[leg]
		var boot := sole_sample(leg)
		var air := boot.z / 11.0
		shade.position = Vector2(boot.x, boot.y)
		shade.rotation = -rotation
		shade.scale = (Vector2(68, 15) if leg == 0 else Vector2(62, 14)) * lerpf(1.0, 1.09, air) / CONTACT_SHADE.get_size()
		shade.self_modulate.a = lerpf(0.92 if leg == 0 else 0.78, 0.20, air)
		shade.show()

func pose(travel_in_rig_units: float, leaf: Sprite2D, biting: bool,
		hit: float, air: float, sway: float, dt: float) -> void:
	rotation = 0.042 * hit
	if air > 0.01:
		upper.hide()
		for mark in ground_marks: mark.hide()
		_clear_feed()
		leaf.hide()
		_select(AIR_STILL if sway > 0.0 else AIR_STILL + 1)
		rotation += 0.0015 * sway * air
		return
	step_distance = fposmod(step_distance + travel_in_rig_units * PAINTED_HEIGHT / 1000.0, CYCLE)
	_select(_walking_cel())
	_ground_contact()
	var step := fposmod(step_distance / CYCLE * 2.0, 1.0)
	upper.position.y = roundf(1.4 * pow(sin(PI * step), 2.0))
	upper.show()
	_feed_cycle(biting, clampf(dt, 0.0, 33.34))
	_feed_art(biting, leaf)

func fall(age: float) -> void:
	upper.hide()
	_clear_feed()
	for mark in ground_marks: mark.hide()
	rotation = 0.0
	var step := 0
	while step < 7 and age >= LANDING_MS[step + 1]: step += 1
	_select(FALL + step)
