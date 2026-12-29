extends RefCounted
## Shared single-master skeletal skinning for 2D characters.
## Each drawing supplies the master-pixel joints and region groups; the mesh and
## skeleton mapping are independent from character-specific art and movement.
static func joints_for(skeleton: Skeleton2D, specs: Array, ground: Vector2) -> Array[Bone2D]:
	var joints: Array[Bone2D] = []
	for datum: Array in specs:
		var parent: Node = skeleton if int(datum[1]) < 0 else joints[datum[1]]
		var parent_at := Vector2.ZERO if int(datum[1]) < 0 else Vector2(specs[datum[1]][2]) - ground
		var joint := Bone2D.new()
		joint.name = datum[0]
		joint.set_autocalculate_length_and_angle(false)
		joint.position = Vector2(datum[2]) - ground - parent_at
		joint.rest = joint.transform
		joint.set_length(datum[2].distance_to(datum[3]))
		joint.set_bone_angle(datum[2].angle_to_point(datum[3]))
		parent.add_child(joint)
		joints.append(joint)
	return joints

static func attach(mesh: Polygon2D, skeleton: Skeleton2D, joints: Array[Bone2D], texture: Texture2D, binding: Dictionary) -> void:
	mesh.texture = texture
	mesh.skeleton = mesh.get_path_to(skeleton)
	mesh.polygon = binding.vertices
	mesh.uv = binding.uv
	mesh.polygons = binding.cells
	for i in joints.size():
		mesh.add_bone(skeleton.get_path_to(joints[i]), binding.weights[i])


static func _distance(joint: Array, p: Vector2) -> float:
	var a: Vector2 = joint[2]
	var b: Vector2 = joint[3]
	var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
	return p.distance_to(a.lerp(b, t)) / float(joint[4])

static func tessellate(specs: Array, pick_group: Callable, source: Vector2, ground: Vector2, pixel_span: Vector2, grid: Vector2i) -> Dictionary:
	var width := grid.x
	var height := grid.y
	var coords := PackedVector2Array()
	var uv := PackedVector2Array()
	var cells: Array[PackedInt32Array] = []
	var weights: Array[PackedFloat32Array] = []
	for i in specs.size():
		weights.append(PackedFloat32Array())
	for y in height + 1:
		for x in width + 1:
			var f := Vector2(float(x) / width, float(y) / height)
			var p := f * source
			coords.append(p - ground)
			uv.append(f * pixel_span)
			var group: Array = pick_group.call(p)
			# Normalize relative to the closest joint in the paint group. Far
			# corners must still have weights summing to one, never a zero pose.
			var distances := PackedFloat32Array()
			distances.resize(specs.size())
			var minimum := INF
			for i: int in group:
				distances[i] = pow(_distance(specs[i], p), 2.0)
				minimum = minf(minimum, distances[i])
			var total := 0.0
			for i: int in group:
				distances[i] = exp(-4.3 * (distances[i] - minimum))
				total += distances[i]
			for i in specs.size():
				weights[i].append(distances[i] / total)
			if x < width and y < height:
				var k := y * (width+1) + x
				cells.append(PackedInt32Array([k,k+1,k+width+2,k+width+1]))
	return {"vertices":coords, "uv":uv, "cells":cells, "weights":weights}

# Analytical 2-bone IK in master pixel space:
# bend_sign = +1 bends knee forward-left (-X); bend_sign = -1 bends elbow down-back (+Y/+X).
static func solve_joint(root_pos: Vector2, target: Vector2, l1: float, l2: float, bend_sign: float) -> Vector2:
	var d := target - root_pos
	var raw_len := d.length()
	if raw_len < 1.0:
		return root_pos + Vector2(0.0, l1)
	var max_reach := (l1 + l2) * 0.992
	var min_reach := absf(l1 - l2) + 2.0
	var dist := clampf(raw_len, min_reach, max_reach)
	var base_ang := d.angle()
	var cos_a := clampf((l1 * l1 + dist * dist - l2 * l2) / (2.0 * l1 * dist), -1.0, 1.0)
	var ang := base_ang + bend_sign * acos(cos_a)
	return root_pos + Vector2(cos(ang), sin(ang)) * l1
