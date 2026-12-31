extends RefCounted
## One visual clock per actor. Input is observed combat time, never a damage timer.
## The same curves drive both hands, the tool-side exception, weight, mouth and fruit.
const LEAD_MS := 780.0
const READY_MS := 510.0
const RELEASE_MS := 265.0

var reach := 0.0
var pluck := 0.0
var lift := 0.0
var chew := 0.0
var clench := 0.0
var opening := 0.0
var morsel := 0.0
var pickup := Vector2.ZERO

func sample(dt: float, stance: float, target: Vector2, lead_ms: float, attacking: bool,
		finishing: bool, has_hit: bool, age: float, interval: float) -> void:
	var approaching := is_finite(lead_ms)
	var engaged := attacking or approaching
	# A predicted strike is not a past bite. Do not wrap an overdue cooldown into
	# a fictitious chew, especially on the first step into a plant.
	var after := has_hit and not approaching and age >= 0.0 and age < minf(680.0, interval * 0.5)
	var before := lead_ms if approaching else (maxf(0.0, interval - age) if attacking else INF)
	if engaged and not finishing:
		pickup = target.clamp(Vector2(-550, -715), Vector2(-298, -107))
		reach = maxf(stance, 1.0 - smoothstep(READY_MS, LEAD_MS, before))
		pluck = 1.0 - smoothstep(550.0, 960.0, before)
		lift = 1.0 - smoothstep(125.0, 530.0, before)
		opening = (1.0 - smoothstep(157.0, 570.0, before)) * smoothstep(0.0, 90.0, before)
		clench = 1.0 - smoothstep(0.0, 115.0, before)
	elif not finishing:
		# A target can disappear mid-reach. Retract from the previous pickup and
		# wrist angle, not from the caller's empty-cell fallback or a new walk pose.
		reach = move_toward(reach, 0.0, dt / RELEASE_MS)
		if reach <= 0.0:
			pluck = 0.0
			lift = 0.0
			opening = 0.0
			clench = 0.0
	morsel = 0.0
	if engaged and not finishing and before < 555.0:
		morsel = smoothstep(18.0, 119.0, before) * (1.0 - smoothstep(485.0, 555.0, before))
	chew = 0.0
	if after and (engaged or finishing or reach > 0.0):
		if finishing or (attacking and age < 240.0): reach = 1.0
		pluck = 0.0
		lift = 1.0 - smoothstep(315.0, 665.0, age)
		chew = (0.5 - 0.5 * cos(maxf(0.0, age - 86.0) * TAU / 159.0)) * (1.0 - smoothstep(240.0, 445.0, age))
		opening = chew * 0.68
		clench = 1.0 - smoothstep(0.0, 145.0, age)

func grip_at(mouth: Vector2) -> Vector2:
	var hold := Vector2(-355, -518).lerp(pickup, pluck)
	return hold.lerp(mouth + Vector2(-30, 10), lift) + Vector2(-42, -34) * sin(lift * PI)
