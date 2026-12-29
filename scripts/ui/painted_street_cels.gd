extends "res://scripts/ui/ordinary_cels.gd"
## Each cell is a complete painted actor, not a view with a cap, tool or
## hand drawn over it. The original full cels now sample the actual battle
## bite clock; a missed/blocked tick can never advance to the snap frame.
const Art := preload("res://scripts/ui/street_family_art.gd")
const Clock := preload("res://scripts/ui/zombie_bite_clock.gd")
const WorkerMarks := preload("res://scripts/ui/street_worker_pose_points.gd")
var bite_cue_at := -INF
var bite_hand := -1
var _clock := 0.0
var _since := INF
var _remaining := INF
var _lead := INF
var _interval := 2000.0
var _serial := 0
var _seen := 0
var _paired_hand := 0
var _from_first := true
var _reach_span := 0.0
var _reach_progress := 0.0

func sync_bite(z: MintZombie, now: float, lead_ms: float) -> void:
	_clock = now
	_since = Clock.since(z, now)
	_remaining = Clock.remaining(z, now)
	_lead = lead_ms
	_interval = z.bite_interval
	_serial = z.visual_bite_count
	_paired_hand = Clock.hand(z)
	_from_first = Clock.first(z)

func _clear_feed() -> void:
	super._clear_feed()
	_reach_span = 0.0
	_reach_progress = 0.0
	bite_hand = -1

func _feed_cycle(biting: bool, elapsed: float) -> void:
	# A complete cel can only brace its feet a few pixels early; long
	# anticipations must not slide the locked frame over the lawn.
	var approach := is_finite(_lead) and _lead <= 255.0
	var active := biting or approach
	bite_hand = -1
	var fresh := _serial > _seen and _since < Clock.CONTACT_MS
	_seen = _serial
	if fresh and biting:
		bite_cue_at = _clock - _since
		feeding_state = FeedingState.CYCLE
		_reach_span = 0.0
		_reach_progress = 0.0
	if not active and feeding_state not in [FeedingState.REST, FeedingState.RETURN]:
		release_frame = feeding_frame
		feeding_state = FeedingState.RETURN
		feeding_ms = 0.0
	if feeding_state == FeedingState.RETURN and not (fresh and biting):
		feeding_ms += elapsed
		if feeding_ms >= RETURN_MS: _clear_feed()
		if feeding_state == FeedingState.RETURN or not active: return
	if not active: return
	if biting and (fresh or (not _from_first and feeding_state == FeedingState.CYCLE)):
		var phase := clampf(_since / _interval, 0.0, 1.0)
		feeding_ms = _since
		if worker_body:
			# Only the free hand traces the arc; the thumb stays on the pick.
			feeding_frame = mini(28, floori(phase * CYCLE_CELS))
			if _since < Clock.CONTACT_MS: bite_hand = 1
		else:
			var frame_in_pass := mini(13, floori(phase * 16.0))
			feeding_frame = _paired_hand * 16 + frame_in_pass
			if _since < Clock.CONTACT_MS: bite_hand = _paired_hand
		return
	if feeding_state == FeedingState.CYCLE:
		# A new overlap-planting reset or a fully immune target interrupted
		# the old arc. Do not call a new bite until another confirmed tick.
		release_frame = feeding_frame
		feeding_state = FeedingState.RETURN
		feeding_ms = 0.0
		return
	var remaining := _lead if approach and not biting else _remaining
	if feeding_state != FeedingState.REACH:
		feeding_state = FeedingState.REACH
		_reach_span = maxf(255.0, remaining)
		_reach_progress = 0.0
	_reach_span = maxf(_reach_span, remaining)
	_reach_progress = maxf(_reach_progress, clampf(1.0 - remaining / _reach_span, 0.0, 1.0))
	feeding_ms = _reach_progress * _reach_span
	feeding_frame = CYCLE_CELS + mini(INTRO_CELS - 2, floori(_reach_progress * INTRO_CELS))

func _feed_art(biting: bool, leaf: Sprite2D) -> void:
	leaf.hide()
	if feeding_state == FeedingState.REST:
		return
	if feeding_state == FeedingState.RETURN:
		var bank := floori(feeding_ms / RETURN_MS * (RETURN_CELS + 1))
		if bank > 0:
			jaw_cel = 1 if bank == 1 and jaw_cel > 0 else 0
			_arm_cel(release_frame * RETURN_CELS + bank - 1, RETURN_ATLAS, RETURN_CELL)
			return
		feeding_frame = release_frame
	jaw_cel = int(WorkerMarks.JAW[feeding_frame]) if worker_body else int(Feeding.JAW[feeding_frame])
	lift_weight = float(Feeding.LIFT[feeding_frame])
	curl_weight = float(jaw_cel) * 0.5
	_arm_cel(feeding_frame, FEED_ATLAS)
	if feeding_state == FeedingState.RETURN: return
	var palm := Vector2.ZERO
	var hand := bite_hand
	if worker_body:
		var mark: Vector3 = WorkerMarks.HAND[feeding_frame]
		if hand < 0 and mark.z <= 0.0: return
		palm = Vector2(mark.x, mark.y)
		hand = 1
	else:
		if hand < 0: hand = int(Feeding.FOOD[feeding_frame])
		if hand < 0: return
		var marks := palm_points(feeding_frame)
		palm = Vector2(marks.x, marks.y) if hand == 0 else Vector2(marks.z, marks.w)
	if not biting and _lead > 210.0: return
	leaf.position = (palm + upper.position - SOLE).rotated(rotation) * scale.x
	leaf.rotation = -0.29 if hand == 0 else -0.89
	var size := 1.05 if hand == 0 else 0.94
	if bite_hand >= 0: size *= lerpf(1.08, 0.44, smoothstep(45.0, Clock.CONTACT_MS, _since))
	leaf.scale = Vector2.ONE * size
	leaf.show()
var whole := Sprite2D.new()
var worker_body := false
var carries_pick := false
var cap_key := ""
var atlas_band := ""
var atlas_index := -1
var whole_index := -1
var plant_stance := -1
var plant_leg := -1
var paint_bob := 0.0
var pick: Sprite2D
var started_fall := false
var first_angle := 0.0
var first_origin := Vector2.ZERO

func outfit(worker: bool) -> void:
	worker_body = worker
	carries_pick = worker
	self_modulate.a = 0.0
	upper.hide()
	whole.texture_filter = texture_filter
	whole.region_enabled = true
	whole.region_filter_clip_enabled = true
	whole.use_parent_material = true
	whole.scale = Art.RASTER_SCALE
	whole.offset = Vector2(Art.RASTER_CELL) * 0.5 + (Art.RASTER_ORIGIN - SOLE) / whole.scale
	add_child(whole)

func fit_helmet(key: String) -> void:
	if key == cap_key: return
	cap_key = key
	# A hit can change armor during freeze. Keep the clock and use the exact
	# same cel from the replacement outfit, never an overlaid or old portrait.
	if whole_index >= 0: _show_frame(atlas_band, whole_index)

func crown_pixel() -> Vector2:
	return Art.center(cap_key) + Vector2(0, paint_bob) - SOLE

func grip_pixel() -> Vector2:
	var drift := 0.0
	if atlas_band == "walk":
		drift = 4.0 * sin(TAU * float(floori(index / 4.0)) / 8.0)
	return Art.GRIP + Vector2(drift, paint_bob) - SOLE

func fit_pick(tool: Sprite2D) -> void:
	if not worker_body: return
	pick = tool
	pick.hide()

func tool_orientation() -> float:
	var angle := 22.0
	if atlas_band.begins_with("feed") or atlas_band.begins_with("ease"):
		var retracting := atlas_band.begins_with("ease")
		var cel := release_frame if retracting else feeding_frame
		if cel >= 0: angle = 109.0 if cel < CYCLE_CELS else lerpf(22.0, 109.0, smoothstep(0.0, 5.0, float(cel - CYCLE_CELS)))
		if retracting:
			var step := posmod(whole_index, RETURN_CELS)
			angle = lerpf(angle,22.0,[0.17,0.54,0.86][step])
	return deg_to_rad(angle - 3.6)


func drop_pick() -> void:
	if pick == null or not carries_pick: return
	var pin := grip_pixel()
	carries_pick = false
	pick.reparent(get_parent(), false)
	pick.texture = Art.PICK
	pick.rotation = rotation + tool_orientation()
	pick.scale = scale
	pick.position = transform * pin
	pick.offset = Art.PICK.get_size() * 0.5 - Art.PICK_PIVOT
	pick.show_behind_parent = true
	pick.show()
	_show_frame(atlas_band, whole_index)

func _show_frame(band: String, cel: int) -> void:
	var variant := Art.outfit_index(carries_pick, cap_key)
	if variant != atlas_index or band != atlas_band:
		whole.texture = Art.atlas(variant, band)
	if variant != atlas_index or band != atlas_band or cel != whole_index:
		atlas_index = variant
		atlas_band = band
		whole_index = cel
		whole.region_rect = Rect2(Vector2i(cel % 8, floori(cel / 8.0)) * Art.RASTER_CELL, Art.RASTER_CELL)

func _ink_bob(painted_leg: int) -> float:
	var travel := (float(painted_leg) + 0.5) / 16.0 * LONG_STEP
	if painted_leg >= 16: travel = LONG_STEP + (float(painted_leg) - 15.5) / 16.0 * SHORT_STEP
	return roundf(1.4 * pow(sin(PI * fposmod(travel / (CYCLE * 0.5), 1.0)), 2.0))

func _let_go() -> void:
	plant_stance = -1
	plant_leg = -1

func _pin_legs() -> void:
	# Lock once on the nearest painted low-lift stance. The same feet and
	# exactly the same sole anchor are then carried through reach/gnaw/retract.
	plant_stance = mini(3, floori(index / 8.0))
	plant_leg = Art.PLANTED_CELS[plant_stance]
	Art.warm(Art.outfit_index(carries_pick, cap_key), "ease%d" % plant_stance)

func sole_sample(foot: int) -> Vector3:
	if plant_leg < 0: return super.sole_sample(foot)
	var moving := index
	index = plant_leg
	var planted := super.sole_sample(foot)
	index = moving
	return planted

func pose_family(travel: float, leaf: Sprite2D, biting: bool, hit: float, air: float, sway: float,
		dt: float, _lower_pick: float) -> void:
	super.pose(travel if air <= 0.01 else 0.0, leaf, biting and air <= 0.01, hit, 0.0, sway, dt)
	upper.hide()
	if air > 0.01:
		rotation += sway * 0.0015 * air
		for mark in ground_marks: mark.hide()
	if feeding_state == FeedingState.REST:
		_let_go()
		paint_bob = _ink_bob(index)
		_show_frame("walk", index)
	else:
		if plant_stance < 0: _pin_legs()
		paint_bob = _ink_bob(plant_leg)
		if upper.texture == RETURN_ATLAS:
			_show_frame("ease%d" % plant_stance, upper_index)
		else:
			_show_frame("feed%d" % plant_stance, feeding_frame)
	if air <= 0.01: _ground_contact()
	if leaf.visible:
		leaf.position += Vector2(0, paint_bob - upper.position.y).rotated(rotation) * scale.x

func fall(age: float) -> void:
	if not started_fall:
		started_fall = true
		first_angle = rotation
		first_origin = position
	var collapse := smoothstep(8.0, 310.0, age)
	var roll := sin(PI * smoothstep(276.0, 418.0, age))
	rotation = lerpf(first_angle, 1.56, collapse) - 0.051 * roll
	position = first_origin + Vector2(96.0 * collapse, -4.0 - 11.0 * roll)
	for mark in ground_marks: mark.hide()

