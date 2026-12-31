extends RefCounted
class_name MintProjectile

var position: Vector2
var row: int
var amount: float
var type := "pea"
var element := "normal"
var slow := 0.0
var heading := 1
var speed_scale := 1.0
var goal_y := 0.0
var velocity := Vector2.ZERO
var hits: Dictionary = {}
var pierce := 0
var source_plant: MintPlant
var orbit_owner: MintPlant
var orbit_angle := 0.0
var orbit_slot := -1
const ORBIT_EDGE_PAD := 8.0  # Slightly outside the visible ring, not a full-size new circle.
const ORBIT_ANGLE_PAD := PI / 48.0
const ORBIT_UPPER_HALF_WIDTH := 36.0

var orbit_radius := 70.0
var orbit_speed := 3.2
var homing := 0.0
var split_enabled := false
var split_done := false
var split_ratio := 0.0
var small_star := false
var corn_variant := "normal"
var alloy_melon := false
var melon_hops_left := 0
var melon_hop_index := 0
var origin: Vector2
var landing: Vector2
# Frozen art offsets in lawn units. Never keep a live target or alter the collision point.
var crown_offset := Vector2.ZERO
var release_offset := Vector2.ZERO
var flight := 0.0
var arc := 0.0
var elapsed := 0.0
var max_distance := 0.0
var traveled := 0.0
var anti_air := false

func _init(at: Vector2, lane: int, damage: float, owner: MintPlant = null) -> void:
	source_plant = owner
	position = at
	row = lane
	amount = damage
	goal_y = at.y

func melon_color() -> String:
	return "alloy" if alloy_melon and element == "normal" else element

func advance(delta: float, tuning: Dictionary, actors: Array[MintZombie] = [], field: MintLawn = null) -> void:
	match type:
		"corn", "watermelon":
			elapsed += delta
			var t := minf(1.0, elapsed / flight)
			position = origin.lerp(landing, t)
			position.y -= 4.0 * arc * t * (1.0 - t)
		"thorn_burst":
			position += velocity * delta
		"star":
			if orbit_owner != null:
				orbit_angle = fposmod(orbit_angle + orbit_speed * delta, TAU)
				position = orbit_owner.bounds.get_center() + Vector2.from_angle(orbit_angle) * orbit_radius
			else:
				if homing > 0.0 and field != null and velocity.length_squared() > 0.0:
					var nearest := pow(float(tuning.STAR_BULLET_SPEED) * 1.25, 2)
					var point := Vector2.ZERO
					for z in actors:
						var desired := z.bounds(field).get_center() - position
						var distance := desired.length_squared()
						if distance <= nearest and distance > 0.0:
							nearest = distance
							point = desired
					if point != Vector2.ZERO:
						var heading_vector := velocity.lerp(point.normalized() * velocity.length(), minf(1.0, homing * delta * 5.0))
						if heading_vector.length_squared() > 0.0:
							velocity = heading_vector.normalized() * float(tuning.STAR_BULLET_SPEED)
				position += velocity * delta
		_:
			var step_x := heading * float(tuning.BULLET_SPEED) * speed_scale * delta
			position.x += step_x
			traveled += absf(step_x)
			position.y = move_toward(position.y, goal_y, float(tuning.BULLET_LANE_CHANGE_SPEED) * delta)

# Entry fraction of a real swept line segment into a hit box, rather than its
# enclosing AABB. This prevents phantom diagonal hits and selects the first
# actual legal contact independently of enemy-array order.
static func segment_entry(start: Vector2, finish: Vector2, box: Rect2) -> float:
	var travel := finish - start
	var earliest := 0.0
	var latest := 1.0
	for axis in 2:
		if absf(travel[axis]) < 0.000001:
			if start[axis] < box.position[axis] or start[axis] > box.end[axis]: return INF
			continue
		var a := (box.position[axis] - start[axis]) / travel[axis]
		var b := (box.end[axis] - start[axis]) / travel[axis]
		earliest = maxf(earliest, minf(a, b))
		latest = minf(latest, maxf(a, b))
		if earliest > latest: return INF
	return earliest

func sweeps_orbit_contact(box: Rect2, previous_angle: float, upper_lane := false) -> bool:
	if orbit_owner == null: return false
	var hub := orbit_owner.bounds.get_center()
	var reach := hub.clamp(box.position, box.end) - hub
	# Both directions use the same radius. The upper adjacent lane only
	# grazes the cap directly above the plant rather than the full sides.
	if upper_lane and absf(reach.x) > ORBIT_UPPER_HALF_WIDTH: return false
	if reach.length_squared() > (orbit_radius + ORBIT_EDGE_PAD) ** 2:
		return false
	if reach.is_zero_approx(): reach = box.get_center() - hub
	if reach.is_zero_approx(): return true
	var travelled := angle_difference(previous_angle, orbit_angle)
	var relative := angle_difference(previous_angle, reach.angle())
	return relative >= minf(0.0, travelled) - ORBIT_ANGLE_PAD and relative <= maxf(0.0, travelled) + ORBIT_ANGLE_PAD

func art() -> String:
	match type:
		"corn":
			match corn_variant:
				"butter": return "corn_butter"
				"popcorn": return "corn_popcorn"
				_: return "corn_kernel"
		"sunflower_seed": return "sunflower_seed_projectile"
		"spore_small": return "spore_small"
		"spore_long": return "spore_long"
		"thorn_burst": return "thorn_burst_projectile"
		"star": return "star_projectile"
		"watermelon": return "watermelon_projectile"
		_:
			match element:
				"fire": return "pea_fire"
				"ice": return "pea_ice"
				_: return "pea_projectile"


