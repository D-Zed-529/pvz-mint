extends Node2D
class_name MintPlantLaunch
## Brief release marks follow the painted ports, independently of the collision origins.

const StemRig := preload("res://scripts/ui/plant_stem_rig.gd")
const ACCENTS := preload("res://assets/combat/plant_launch_accents.png")
const PATCHES := {
	"normal": Rect2(237, 226, 236, 213), "fire": Rect2(766, 229, 266, 215),
	"ice": Rect2(236, 806, 218, 183), "star": Rect2(774, 810, 237, 172),
}
const GATLING_WAKE := [Rect2(237, 226, 218, 151), Rect2(281, 367, 188, 74)]
const LIFE := 142.0
# Normalized marks on the crop. Triples use upper, center and lower order; the reverse port is last.
const PEA_PORTS := {
	"peashooter": [Vector2(0.91, 0.36)],
	"peashooter_double": [Vector2(0.91, 0.38)],
	"peashooter_gatling": [Vector2(0.88, 0.34)],
	"peashooter_split": [Vector2(0.93, 0.35), Vector2(0.075, 0.36)],
	"peashooter_double_split": [Vector2(0.94, 0.31), Vector2(0.064, 0.38)],
	"peashooter_gatling_split": [Vector2(0.92, 0.33), Vector2(0.060, 0.38)],
	"peashooter_threepeater": [Vector2(0.79, 0.257), Vector2(0.424, 0.553), Vector2(0.929, 0.576)],
	"peashooter_threepeater_double": [Vector2(0.783, 0.249), Vector2(0.424, 0.552), Vector2(0.909, 0.572)],
	"peashooter_threepeater_gatling": [Vector2(0.79, 0.28), Vector2(0.45, 0.59), Vector2(0.94, 0.59)],
	"peashooter_threepeater_split": [Vector2(0.82, 0.19), Vector2(0.93, 0.46), Vector2(0.89, 0.70), Vector2(0.071, 0.37)],
	"peashooter_threepeater_double_split": [Vector2(0.84, 0.182), Vector2(0.94, 0.437), Vector2(0.906, 0.678), Vector2(0.052, 0.366)],
	"peashooter_threepeater_gatling_split": [Vector2(0.83, 0.18), Vector2(0.95, 0.45), Vector2(0.90, 0.70), Vector2(0.064, 0.38)],
}
const STAR_PORTS := [Vector2(0.12, 0.46), Vector2(0.40, 0.15), Vector2(0.34, 0.84), Vector2(0.80, 0.28), Vector2(0.82, 0.65)]
const SUNFLOWER_PORTS := {
	"sunflower_barrage": [Vector2(0.66, 0.49)],
	"sunflower_twin_barrage": [Vector2(0.77, 0.46)],
}
const SHROOM_PORTS := {
	"coffee_shroom": [Vector2(0.88, 0.75)],
	"coffee_scaredy": [Vector2(0.90, 0.56)],
}

var volleys: Dictionary = {}
var seed_parity: Dictionary = {}
var packed_peas: Dictionary[int, Vector2] = {}
var double_pea_offsets: Dictionary[int, float] = {}
var double_pea_birth: Dictionary[int, float] = {}
var star_tips: Dictionary[int, Vector3] = {}
var muzzles: Dictionary[int, Vector3] = {}
var marks: Array[Dictionary] = []
var now := 0.0
var drew_marks := false
var gray_launch := Node2D.new()

func _ready() -> void:
	# One additional canvas shares the existing launch artwork and draw path.
	# Only owner-bound revived accents use the common silver finishing shader.
	var finish := ShaderMaterial.new()
	finish.shader = preload("res://ui/shaders/silhouette.gdshader")
	finish.set_shader_parameter("immortal_gray", 1.0)
	gray_launch.material = finish
	add_child(gray_launch)
	gray_launch.draw.connect(func() -> void: _draw_marks(gray_launch, true))

func record(plant: MintPlant, shots: Array[MintProjectile]) -> void:
	if shots.is_empty(): return
	if plant.id == "sunflower":
		var pid := plant.get_instance_id()
		var idx := int(seed_parity.get(pid, 0))
		seed_parity[pid] = idx + 1
		volleys[pid] = {
			"at": plant.last_shot,
			"seed_puff": true, "shot": shots[0].get_instance_id(),
			"ports": {0: {"slot": idx, "direction": Vector2.RIGHT, "element": "seed"}}
		}
		return
	if plant.id == "coffee_shroom":
		volleys[plant.get_instance_id()] = {
			"at": plant.last_shot,
			"spore_puff": true, "shot": shots[0].get_instance_id(),
			"ports": {0: {"slot": 0, "direction": Vector2.RIGHT, "element": "spore"}}
		}
		return
	var ports := {}
	var stars := plant.id == "starfruit"
	var triple := plant.art.begins_with("peashooter_threepeater")
	var double := not stars and plant.art.contains("_double")
	var lane_shots := {}
	for index in shots.size():
		var shot := shots[index]
		if shot.orbit_owner != null: continue
		if double and shot.heading > 0:
			var key := shot.get_instance_id()
			var first: bool = not lane_shots.has(shot.row)
			lane_shots[shot.row] = true
			double_pea_offsets[key] = 7.0 if first else -7.0
			double_pea_birth[key] = plant.last_shot
		if triple and shot.heading > 0:
			packed_peas[shot.get_instance_id()] = Vector2(plant.bounds.end.x, plant.last_shot)
		var slot := index if stars else (3 if shot.heading < 0 else shot.row - plant.cell.y + 1)
		if ports.has(slot):
			ports[slot].peas.append(shot.get_instance_id())
			if ports[slot].element != shot.element: ports[slot].element = "normal"
			continue
		var direction := shot.velocity.normalized() if stars else (Vector2.LEFT if slot == 3 else Vector2(1.0, float(slot - 1) * 0.24).normalized())
		ports[slot] = {"slot": slot, "direction": direction, "element": shot.element}
		# Fire and ice use the same painted points. Orbiting stars were excluded above.
		if stars: ports[slot]["shot"] = shot.get_instance_id()
		else: ports[slot]["peas"] = [shot.get_instance_id()]
	if not ports.is_empty(): volleys[plant.get_instance_id()] = {"at": plant.last_shot if stars else maxf(plant.last_shot, plant.last_rear), "ports": ports}

func begin_frame(clock: float) -> void:
	now = clock
	for key: int in double_pea_birth.keys():
		if now - double_pea_birth[key] < 8000.0: continue
		double_pea_birth.erase(key)
		double_pea_offsets.erase(key)
	marks.clear()
	star_tips.clear()
	muzzles.clear()
	for key: int in volleys.keys():
		if now - float(volleys[key].at) >= LIFE: volleys.erase(key)
	for key: int in packed_peas.keys():
		if now - packed_peas[key].y >= LIFE: packed_peas.erase(key)

# All forward three-lane tiers need space at the ports; only the four-shot
# tier stays compact in flight. The rear port has its own clear lane.
func pea_departure(shot: MintProjectile, initial := 0.56) -> float:
	var key := shot.get_instance_id()
	if not packed_peas.has(key): return 1.0
	var nozzle := packed_peas[key]
	var clearance := smoothstep(-9.0, 31.0, shot.position.x - nozzle.x)
	return lerpf(initial, 1.0, maxf(clearance, smoothstep(96.0, LIFE, now - nozzle.y)))

func pea_opacity(shot: MintProjectile) -> float:
	var nozzle: Vector2 = packed_peas.get(shot.get_instance_id(), Vector2.INF)
	if not nozzle.is_finite(): return 1.0
	# While the tight packet crosses the painted barrels, the nearer peas are already visible.
	var outside := smoothstep(-9.0, 29.0, shot.position.x - nozzle.x)
	var open := smoothstep(24.0, 93.0, now - nozzle.y)
	return lerpf(0.26, 1.0, maxf(outside, open))

# Only the first few rendered frames approach from the painted muzzle.
# Blend back to the real projectile position before the release mark expires.
func _muzzle(key: int, at: Vector2, elapsed: float) -> void:
	if elapsed < 96.0:
		muzzles[key] = Vector3(at.x, at.y, 1.0 - smoothstep(0.0, 96.0, elapsed))

static func depart(at: Vector2, tip: Vector3, heading: int) -> Vector2:
	var clearance := (at.x - tip.x) * heading
	at.x += heading * maxf(0.0, 7.0 - clearance) * tip.z
	at.y = lerpf(at.y, tip.y, tip.z)
	return at

func follow(plant: MintPlant, portrait: String, sprite: Sprite2D, rig: StemRig = null) -> void:
	var volley: Dictionary = volleys.get(plant.get_instance_id(), {})
	if volley.is_empty(): return
	if volley.get("seed_puff", false):
		var sp_anchors: Array = SUNFLOWER_PORTS.get(portrait, [])
		if sp_anchors.is_empty(): return
		var sp_age := clampf((now - float(volley.at)) / 128.0, 0.0, 1.0)
		if sp_age >= 1.0: return
		var mark0: Dictionary = volley.ports[0]
		var sp_port: Vector2 = sp_anchors[int(mark0.slot) % sp_anchors.size()]
		if rig: sp_port = rig.skin(sp_port)
		var sp_at := to_local(sprite.to_global((sp_port - Vector2.ONE * 0.5) * sprite.texture.get_size()))
		_muzzle(volley.shot, sp_at, now - float(volley.at))
		marks.append({"at": sp_at, "dir": Vector2.RIGHT, "age": sp_age, "seed_puff": true, "gray": plant.immortality_used})
		return
	if volley.get("spore_puff", false):
		var sh_anchors: Array = SHROOM_PORTS.get(portrait, [])
		if sh_anchors.is_empty(): return
		var sh_age := clampf((now - float(volley.at)) / 132.0, 0.0, 1.0)
		if sh_age >= 1.0: return
		var sh_port: Vector2 = sh_anchors[0]
		if rig: sh_port = rig.skin(sh_port)
		var sh_at := to_local(sprite.to_global((sh_port - Vector2.ONE * 0.5) * sprite.texture.get_size()))
		_muzzle(volley.shot, sh_at, now - float(volley.at))
		marks.append({"at": sh_at, "dir": Vector2.RIGHT, "age": sh_age, "spore_puff": true, "gray": plant.immortality_used})
		return
	var stars := plant.id == "starfruit"
	var anchors: Array = STAR_PORTS if stars else PEA_PORTS.get(portrait.trim_suffix("_spread"), [])
	if anchors.is_empty(): return
	var age := clampf((now - float(volley.at)) / LIFE, 0, 1)
	for mark: Dictionary in volley.ports.values():
		var slot: int = mark.slot
		var index := slot if stars or anchors.size() >= 3 else (1 if slot == 3 else 0)
		if index >= anchors.size(): continue
		var port: Vector2 = anchors[index]
		if rig: port = rig.skin(port)
		var at := to_local(sprite.to_global((port - Vector2.ONE * 0.5) * sprite.texture.get_size()))
		if mark.has("shot"):
			var weight := 1.0 - smoothstep(0.0, 0.79, age)
			var tip := at + Vector2(mark.direction) * (4.0 + 13.0 * age)
			star_tips[mark.shot] = Vector3(tip.x, tip.y, weight)
		else:
			for key: int in mark.peas: _muzzle(key, at, now - float(volley.at))
		var span := 15.0 if stars else (21.0 if anchors.size() >= 3 or slot == 3 else 23.0)
		var lane_wake: bool = not stars and anchors.size() >= 3 and slot < 3 and portrait.contains("gatling") and mark.element == "normal"
		marks.append({"at": at, "dir": mark.direction, "part": PATCHES[mark.element], "age": age, "span": span, "lane_wake": lane_wake, "gray": plant.immortality_used})

func end_frame() -> void:
	var active := not marks.is_empty()
	if active or drew_marks:
		queue_redraw()
		gray_launch.queue_redraw()
	drew_marks = active

func _draw() -> void:
	_draw_marks(self, false)

func _draw_marks(canvas: Node2D, gray: bool) -> void:
	for mark: Dictionary in marks:
		if bool(mark.gray) != gray: continue
		if mark.get("seed_puff", false):
			_draw_seed_puff(canvas, Vector2(mark.at), float(mark.age))
			continue
		if mark.get("spore_puff", false):
			_draw_spore_puff(canvas, Vector2(mark.at), float(mark.age))
			continue
		var p: float = mark.age
		var patch: Rect2 = mark.part
		var span := float(mark.span) * lerpf(0.55, 1.02, smoothstep(0.0, 0.58, p))
		var size := patch.size * (span / patch.size.x)
		var direction: Vector2 = mark.dir
		var at: Vector2 = mark.at
		if mark.lane_wake:
			_dense_wake(canvas, at, direction, p)
			continue
		canvas.draw_set_transform(at + direction * (1.4 + 6.5 * p), direction.angle())
		canvas.draw_texture_rect_region(ACCENTS, Rect2(-3.0, -size.y * 0.5, size.x, size.y), patch,
			Color(1, 1, 1, 0.91 * (1.0 - smoothstep(0.23, 1.0, p))), false, true)
	canvas.draw_set_transform(Vector2.ZERO)

func _dense_wake(canvas: Node2D, at: Vector2, direction: Vector2, age: float) -> void:
	var opening := smoothstep(0.0, 0.58, age)
	var alpha := 1.0 - smoothstep(0.25, 1.0, age)
	canvas.draw_set_transform(at + direction * (0.5 + age * 4.0), direction.angle())
	for i in GATLING_WAKE.size():
		var part: Rect2 = GATLING_WAKE[i]
		var span := lerpf(12.5, 21.0 - i * 2.5, opening)
		var size := part.size * span / part.size.x
		var y := (7.0 + 5.2 * opening) * (-1.0 if i == 0 else 1.0)
		canvas.draw_texture_rect_region(ACCENTS, Rect2(Vector2(-5.0 + i * 2.0, y - size.y * 0.5), size), part,
			Color(1.0, 1.0, 0.94, alpha * (0.88 - i * 0.10)), false, true)

func _draw_seed_puff(canvas: Node2D, at: Vector2, age: float) -> void:
	var fade := 1.0 - smoothstep(0.20, 1.0, age)
	var expand := smoothstep(0.0, 0.65, age)
	canvas.draw_set_transform(at + Vector2(2.0 + 10.0 * age, 0.0), 0.0)
	# Warm sunlit core flash right at the puckered lips during the initial release
	var core_a := (1.0 - smoothstep(0.0, 0.48, age)) * 0.85
	if core_a > 0.01:
		canvas.draw_circle(Vector2(-1.5, 0.0), lerpf(3.0, 7.2, expand), Color(1.0, 0.95, 0.72, core_a))
	# Crisp cream-gold puff ring expanding forward
	var ring_r := lerpf(3.5, 11.5, expand)
	canvas.draw_arc(Vector2(2.0 * expand, 0.0), ring_r, -1.05, 1.05, 12, Color(1.0, 0.96, 0.82, 0.72 * fade), lerpf(2.8, 1.1, age), true)
	# 3 lively golden speed streaks radiating forward like a rapid-fire 'PUFF!'
	for angle: float in [-0.36, 0.0, 0.36]:
		var dir := Vector2(cos(angle), sin(angle))
		var p0 := dir * lerpf(3.0, 10.5, age)
		var p1 := dir * lerpf(9.5, 20.5, expand)
		canvas.draw_line(p0, p1, Color(1.0, 0.87, 0.42, 0.90 * fade), lerpf(2.3, 1.0, age), true)
	# Two tiny golden pollen/husk flecks popping off
	for sign_y: float in [-1.0, 1.0]:
		var fleck := Vector2(lerpf(4.0, 16.0, expand), sign_y * lerpf(2.0, 8.5, expand))
		canvas.draw_circle(fleck, lerpf(2.1, 0.9, age), Color(0.99, 0.84, 0.36, 0.85 * fade))
	canvas.draw_set_transform(Vector2.ZERO)

func _draw_spore_puff(canvas: Node2D, at: Vector2, age: float) -> void:
	var fade := 1.0 - smoothstep(0.18, 1.0, age)
	var expand := smoothstep(0.0, 0.70, age)
	canvas.draw_set_transform(at + Vector2(2.0 + 9.0 * age, 0.0), 0.0)
	canvas.draw_circle(Vector2(0.0, 0.0), lerpf(3.2, 8.5, expand), Color(0.84, 0.56, 1.0, 0.55 * fade))
	canvas.draw_arc(Vector2(2.0 * expand, 0.0), lerpf(4.0, 12.0, expand), -1.1, 1.1, 10, Color(0.93, 0.78, 1.0, 0.72 * fade), lerpf(2.4, 0.9, age), true)
	for sign_y: float in [-1.0, 1.0]:
		canvas.draw_circle(Vector2(lerpf(4.0, 14.0, expand), sign_y * lerpf(2.0, 7.0, expand)), lerpf(2.2, 0.8, age), Color(0.76, 0.44, 0.98, 0.80 * fade))
	canvas.draw_set_transform(Vector2.ZERO)
