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
			var puppet := body.puppet
			if frame == 0:
				if not puppet or body.face_art != puppet.head_sp or body.boots != [puppet.shoe_back_sp, puppet.shoe_front_sp]:
					return _fail("street parts disconnected from puppet")
				for sprite in body.find_children("*","Sprite2D",true,false):
					if sprite != body.leaf and not puppet.is_ancestor_of(sprite):
						return _fail("duplicate body sprites on a puppet")
			var jaw := _jaw_pose(rig)
			if jaw < 0:
				return _fail("row %d did not draw its expected head/crown cel at %.1f ms" % [row, world.now])
			if puppet.hat_sp.visible:
				var socket := Vector2(-34, -140) if actor.id == "buckethead" else Vector2(-24, -210)
				if puppet.hat_sp.global_position.distance_to(puppet.head_bone.to_global(socket)) > 0.05:
					return _fail("helmet uncoupled from head")
				if rig.gear.global_position.distance_to(puppet.hat_global_position()) > 0.05:
					return _fail("release socket does not follow helmet")
			var to_interrupt := body.leaf.visible if row != 4 else actor.attacking and body.meal.lift > 0.23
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
				var wrist := puppet.wrist_near if i else puppet.wrist_far
				var hand := puppet.hand_near_sp if i else puppet.hand_far_sp
				var palm := puppet.PALM if i else puppet.GRAB
				var rest := puppet.HAND_WALK_NEAR_ANG if i else puppet.HAND_WALK_FAR_ANG
				if hand.texture in [puppet.TEX_HAND_WALK_NEAR, puppet.TEX_HAND_WALK_FAR]:
					palm = Vector2.from_angle(rest) * palm.length()
				var tip := wrist.to_global(palm)
				if i == 1 and hit and tip.distance_to(puppet.head_bone.to_global(puppet.LIP)) > 73.0 * body.scale.x:
					return _fail("fingers missed lip")
				if i == 1 and body.leaf.visible and tip.distance_to(body.leaf.global_position) > 0.05:
					return _fail("leaf detached from visible palm")
				var elbow := puppet.elbow_near if i else puppet.elbow_far
				var points := [tip, elbow.global_position, puppet.sole_world(i), puppet.head_bone.global_position]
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
	if not _fallback(world.run): return _fail("fallback worker missing body or hand tool")
	print("PASS: live hand, matching open/closed cel, helmet socket and shedding, consecutive bites, two shovel interruptions and replant")
	await preload("res://tests/scene_cleanup.gd").finish(self, stage)
	quit()

# Exercise the alternate renderer without adding an unsupported actor to battle.
func _fallback(run: MintRun) -> bool:
	var actor := MintZombie.new("worker_newspaper", 1, run)
	var walker := MintWalkerVisual.new()
	root.add_child(walker)
	walker.set_outfit(actor)
	walker.animate(actor, 0.0, 100.0, false, null)
	var body := walker.street
	var valid := body.puppet == null and body.boots.size() == 2 and body.hands.size() == 2 \
			and body.face_art.is_visible_in_tree() and walker.hand_item.get_parent() == body.hands[1]
	if valid:
		body.begin_fall()
		body.fall(120.0)
		valid = walker.hand_item.get_parent() == body
	walker.queue_free()
	return valid

# Inspect the visible head and fitted armor as well as the animation clock.
func _jaw_pose(rig: MintWalkerVisual) -> int:
	var body := rig.street
	var puppet := body.puppet
	if not puppet or not puppet.head_sp.is_visible_in_tree() or body.spine.is_visible_in_tree():
		return -1
	if puppet.head_sp.get_parent() != puppet.head_bone or puppet.hat_sp.get_parent() != puppet.head_bone:
		return -1
	if rig.gear.visible or puppet.hat_sp.visible != (rig.active_gear != ""):
		return -1
	if puppet.hat_sp.texture != puppet.hat_texture(rig.active_gear):
		return -1
	if puppet.head_sp.texture == puppet.TEX_HEAD_CLOSED: return 0
	if puppet.head_sp.texture in [puppet.TEX_HEAD_WALK, puppet.TEX_HEAD_BITE]: return 1
	return -1

func _armor_cycle(world: MintBattle, stage, armored: Array[MintZombie]) -> bool:
	var before: int = stage.art.helmet_falls.size()
	for wear in 3:
		var worn := wear < 2
		for i in armored.size():
			var actor := armored[i]
			var target: float = actor.max_life * [[0.70, 0.45], [0.62, 0.35], [0.17, 0.17]][wear][i]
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
			var outfit: String = actor.id + ("_damaged" if wear == 0 else "_heavy") if worn else ""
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
