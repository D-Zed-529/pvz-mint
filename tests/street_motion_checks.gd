extends SceneTree
## Sample the live battle path at simulation cadence; never infer contact from a pose index.
const DT := 1.0 / 60.0
# Displacement per 60 Hz tick in thousandths of standing height, not screen pixels.
const PARTS := ["tip", "elbow", "boot", "head"]
const LIMITS := [50.0, 60.0, 20.0, 20.0]

func _initialize() -> void:
	call_deferred("_check")

func _check() -> void:
	var world := MintBattle.new(MintRun.new(MintCatalog.from_baseline(), 375))
	world.next_sky = 45000.0
	world.waves.next_regular_ms = 45000.0
	var stage = load("res://scenes/battle.tscn").instantiate()
	stage.state = world
	root.add_child(stage)
	stage.set_physics_process(false)
	stage.set_process(false)
	var walkers: Array[MintZombie] = []
	var food: Array[MintPlant] = []
	for row in 5:
		var plant := world.add_plant("potato_mine" if row in [0, 4] else "wallnut", Vector2i(4, row))
		var actor := world.add_zombie(row, ["conehead", "buckethead", "normal", "conehead", "normal"][row], false)
		actor.x = plant.bounds.end.x + (8.0 if row == 4 else (66.0 if row in [2, 3] else 22.0))
		plant.health = actor.bite * (4.0 if row == 1 else 1.0)
		plant.last_shot = 5000.0
		walkers.append(actor)
		food.append(plant)
	await process_frame
	stage._process(0.0)
	var previous := {}
	var peaks := Vector4.ZERO
	var chewing := {}
	var starts := {}
	var bites := [0, 0, 0, 0, 0]
	for frame in 275:
		if frame == 205:
			# A plant placed under a moving walker restarts the clock; it is not a hit.
			world.sun = 500
			if not world.plant_seed("wallnut", Vector2i(4, 4)) or walkers[4].last_bite != world.now:
				return _fail("replacement plant did not reset cooldown")
		world.advance(DT)
		stage._process(DT)
		for row in 5:
			var actor := walkers[row]
			var rig: MintWalkerVisual = stage.art.peeks[actor.get_instance_id()].rig
			var body := rig.street
			var hat := rig.gear
			var jaw := _jaw_pose(rig)
			if jaw < 0:
				return _fail("row %d did not draw its expected head/crown cel at %.1f ms" % [row, world.now])
			if hat.visible or body.has_fitted_crown():
				var socket := Vector2(-40, -338 if actor.id == "buckethead" else -385)
				if hat.global_position.distance_to(body.head.to_global(socket)) > 0.05:
					return _fail("helmet uncoupled from head")
			# The bare walker now only lifts on contact, never during prediction.
			var to_interrupt: bool = body.leaf.visible if row != 4 else (
				actor.attacking and body.ordinary.lift_weight > 0.23)
			if row in [3, 4] and not starts.has(row) and to_interrupt:
				if not world.shovel(food[row].bounds.get_center()): return _fail("test shovel missed")
				starts[row] = world.now
			elif starts.has(row) and body.leaf.visible:
				return _fail("food persists after shovel")
			if body.meal.chew > 0.5:
				if bites[row] == 0: return _fail("chewing before the first bite")
				if jaw == 1: chewing[row] = true
			var hit := actor.last_bite == world.now
			if hit:
				bites[row] += 1
				if jaw != 0 or body.leaf.visible: return _fail("bite tick is not a clench")
			for i in 2:
				var tip := body.hands[i].to_global(body.FINGERS)
				if hit and tip.distance_to(body.to_global(body.mouth)) > 73.0 * body.scale.x:
					return _fail("fingers missed lip")
				var points := [tip, body.sleeves[i].global_position, body.boots[i].global_position, body.head.global_position]
				for k in 4:
					var key := Vector3i(row, i, k)
					var point: Vector2 = points[k]
					if frame > 1:
						var step := point.distance_to(previous[key]) / body.scale.x
						peaks[k] = maxf(peaks[k], step)
						if step > LIMITS[k]:
							return _fail("row %s %s jumped %.1f units at %.1f ms" % [row, PARTS[k], step, world.now])
					previous[key] = point
	print("MOTION peaks per 1/60 s (tip, elbow, boot, head): ", peaks)
	if not chewing.has_all([0, 1, 2]) or chewing.size() != 3: return _fail("wrong post-bite jaw recovery")
	if bites != [1, 2, 1, 0, 0] or starts.size() != 2 or food[1].health != walkers[1].bite * 2.0:
		return _fail("unexpected damage or interruption %s / %s" % [bites, starts])
	if not _armor_cycle(world, stage, [walkers[0], walkers[1]]): return
	print("PASS: live hand, matching open/closed cel, helmet socket and shedding, consecutive bites, two shovel interruptions and replant")
	quit()

# Return the visible pose rather than trusting the timing flag or the hidden
# legacy jaw. A texture swap to the wrong armor column/row must still fail.
func _jaw_pose(rig: MintWalkerVisual) -> int:
	var body := rig.street
	if not body.clean_body: return int(body.jaw.visible)
	if body.ordinary != null:
		var ink := body.ordinary
		if not ink.is_visible_in_tree() or body.spine.is_visible_in_tree() or ink.texture != body.OrdinaryCels.ATLAS:
			return -1
		var rect := Rect2(Vector2i(ink.index % 8, ink.index / 8) * ink.CELL, ink.CELL)
		if ink.region_rect != rect: return -1
		if not ink.upper.is_visible_in_tree() or ink.upper.texture != body.OrdinaryCels.UPPER_ATLAS:
			return -1
		return 0 if ink.meal_index == 6 else 1
	var face := body.face_art
	var kind := rig.active_gear
	if body.jaw.visible or body.neck.visible or rig.gear.visible or not face.visible or not face.region_enabled \
			or face.get_parent() != body.head or body.visual_crown != kind or face.texture != body.Finish.face_sheet(kind):
		return -1
	# Atlas layout is independently checked here to catch a bad registration.
	var column := ["","conehead","conehead_damaged","buckethead","buckethead_damaged"].find(kind)
	if column<0: return -1
	var at := Vector2(400*column,488 if not body.mouth_closed else 0)
	var tile := Rect2(at,Vector2(400,488)) if column>0 else Rect2(at+Vector2(32,132),Vector2(338,352))
	if face.region_rect != tile or not face.offset.is_equal_approx(tile.get_center() - (at+Vector2(269,426))): return -1
	return 1 if at.y == 488 else 0

func _armor_cycle(world: MintBattle, stage, armored: Array[MintZombie]) -> bool:
	var before: int = stage.art.helmet_falls.size()
	var kits := ["conehead_damaged", "buckethead_damaged"]
	for worn in [true, false]:
		for i in armored.size():
			var actor := armored[i]
			var target: float = actor.max_life * ([0.62, 0.40][i] if worn else 0.17)
			if actor.life <= target or not world.hit(actor, actor.life - target, "pea"):
				_fail("test hit did not cross the %s armor threshold" % actor.id)
				return false
		world.advance(DT)
		stage._process(DT)
		if stage.art.helmet_falls.size() != before + 2:
			_fail("each threshold must release exactly one piece")
			return false
		for i in armored.size():
			var actor := armored[i]
			var rig: MintWalkerVisual = stage.art.peeks[actor.get_instance_id()].rig
			var released: MintHelmetFall = stage.art.helmet_falls[before+i]
			var outfit: String = kits[i] if worn else ""
			if rig.active_gear != outfit or _jaw_pose(rig) < 0 or released.chipped != worn:
				_fail("wrong damage cel or loose armor on " + actor.id)
				return false
		before += 2
	for tick in 4:
		world.advance(DT)
		stage._process(DT)
		if stage.art.helmet_falls.size() != before:
			_fail("armor pieces were re-released without another hit")
			return false
	return true

func _fail(reason: String) -> void:
	printerr("FAIL: " + reason)
	quit(1)
