extends "res://scripts/ui/ordinary_cels.gd"
## Only the unarmored normal zombie uses the battle clock for its painted
## upper body. The family cels keep their separately authored timing.
static var TICK_INK: Texture2D:
	get:
		if TICK_INK == null: TICK_INK = load("res://assets/combat/ordinary_bite_clock.png")
		return TICK_INK
static var TICK_RETURN: Texture2D:
	get:
		if TICK_RETURN == null: TICK_RETURN = load("res://assets/combat/ordinary_bite_clock_return.png")
		return TICK_RETURN
const Marks := preload("res://scripts/ui/ordinary_bite_clock_points.gd")
const HALF_CELS := 32
const LOOP_CELS := HALF_CELS * 2
const FIRST_CELS := 32
const MOUTHFUL_MS := 130.0

var bite_cue_at := -INF
var bite_hand := -1
var _clock := 0.0
var _planned := INF
var _interval := 2000.0
var _last_model_bite := 0.0
var _commit := -INF
var _seen_commit := -INF
var _did_bite := false
var _last_hand := 0
var _reach_span := 0.0
var _reach_progress := 0.0

func pose_combat(z: MintZombie, now: float, lead_ms: float, travel: float, leaf: Sprite2D,
		biting: bool, hit: float, air: float, sway: float, dt: float) -> void:
	_clock = now
	_planned = lead_ms
	_interval = z.bite_interval
	_last_model_bite = z.last_bite
	_commit = z.visual_bite_at
	super.pose(travel, leaf, biting, hit, air, sway, dt)

func sampled_palms() -> Vector4:
	if feeding_frame >= 0 and feeding_frame < Marks.PALMS.size():
		return Marks.PALMS[feeding_frame]
	return Vector4.ZERO

func _clear_feed() -> void:
	super._clear_feed()
	_did_bite = false
	_reach_span = 0.0
	_reach_progress = 0.0
	bite_hand = -1

func _retract() -> void:
	if feeding_state in [FeedingState.REST, FeedingState.RETURN]: return
	release_frame = feeding_frame
	feeding_state = FeedingState.RETURN
	feeding_ms = 0.0

func _sample_pair() -> void:
	# The next hand rises while the striking hand descends. Clamp just before
	# the next pose at the mouth: only a fresh simulation bite advances it.
	var since := maxf(0.0, _clock - bite_cue_at)
	var part := mini(HALF_CELS - 1, floori(since / maxf(1.0, _interval) * HALF_CELS))
	feeding_state = FeedingState.CYCLE
	feeding_ms = since + _last_hand * _interval
	feeding_frame = _last_hand * HALF_CELS + part
	if since < MOUTHFUL_MS: bite_hand = _last_hand

func _feed_cycle(biting: bool, elapsed: float) -> void:
	var approaching := is_finite(_planned) and _planned >= 0.0
	var active := biting or approaching
	var fresh := _commit > _seen_commit
	if fresh: _seen_commit = _commit
	bite_hand = -1
	if fresh and active and _clock - _commit < MOUTHFUL_MS:
		_last_hand = 1 - _last_hand if _did_bite else 0
		_did_bite = true
		bite_cue_at = _commit
		_sample_pair()
		return
	if not active:
		_did_bite = false
		_retract()
	if feeding_state == FeedingState.RETURN:
		feeding_ms += elapsed
		if feeding_ms >= RETURN_MS: _clear_feed()
		if feeding_state == FeedingState.RETURN or not active: return
	if not active: return
	if _did_bite and _last_model_bite <= bite_cue_at + 0.1:
		_sample_pair()
		return
	if _did_bite:
		# Planting directly inside the walker resets the existing game cooldown
		# but isn't a bite. Put down the previous handful and start a new reach.
		_did_bite = false
		_retract()
		return
	var remaining := _planned if approaching and not biting else maxf(0.0, _last_model_bite + _interval - _clock)
	if feeding_state != FeedingState.REACH:
		feeding_state = FeedingState.REACH
		_reach_span = maxf(180.0, remaining)
		_reach_progress = 0.0
	# Retiming for a position/speed change may hold the hand briefly, but
	# never drags it backwards through a plant. Only the hit closes the jaw.
	_reach_span = maxf(_reach_span, remaining)
	_reach_progress = maxf(_reach_progress, clampf(1.0 - remaining / _reach_span, 0.0, 1.0))
	feeding_ms = _reach_progress * _reach_span
	feeding_frame = LOOP_CELS + mini(FIRST_CELS - 1, floori(_reach_progress * FIRST_CELS))

func _feed_art(biting: bool, leaf: Sprite2D) -> void:
	leaf.hide()
	match feeding_state:
		FeedingState.REST:
			_arm_cel(posmod(floori(index * POSES_PER_ROW / float(WALK_COUNT)), POSES_PER_ROW))
			return
		FeedingState.RETURN:
			var bank := floori(feeding_ms / RETURN_MS * (RETURN_CELS + 1))
			if bank > 0:
				jaw_cel = 1 if bank == 1 and Marks.JAW[release_frame] > 0 else 0
				lift_weight = RETURN_LIFT[bank - 1]
				curl_weight = 0.0
				_arm_cel(release_frame * RETURN_CELS + bank - 1, TICK_RETURN, RETURN_CELL)
				return
			feeding_frame = release_frame
	jaw_cel = Marks.JAW[feeding_frame]
	lift_weight = _reach_progress if feeding_state == FeedingState.REACH else 1.0
	curl_weight = float(jaw_cel) * 0.5
	_arm_cel(feeding_frame, TICK_INK)
	if feeding_state == FeedingState.RETURN: return
	var palm: int = bite_hand if bite_hand >= 0 else Marks.FOOD[feeding_frame]
	if palm < 0 or (not biting and _planned > 230.0): return
	var pins := sampled_palms()
	var grip := Vector2(pins.x, pins.y) if palm == 0 else Vector2(pins.z, pins.w)
	leaf.position = (grip + upper.position - SOLE).rotated(rotation) * scale.x
	leaf.rotation = -0.29 if palm == 0 else -0.89
	var size := 1.08 if palm == 0 else 0.93
	if bite_hand >= 0: size *= lerpf(1.12, 0.42, smoothstep(35.0, MOUTHFUL_MS, _clock - bite_cue_at))
	leaf.scale = Vector2.ONE * size
	leaf.show()
