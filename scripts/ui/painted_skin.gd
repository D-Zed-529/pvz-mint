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
			var values: Array[float] = []
			var total := 0.0
			for i in specs.size():
				var weight: float = exp(-4.3 * pow(_distance(specs[i],p),2.0)) if i in group else 0.0
				values.append(weight)
				total += weight
			for i in specs.size():
				weights[i].append(values[i] / maxf(total, 0.00000001))
			if x < width and y < height:
				var k := y * (width+1) + x
				cells.append(PackedInt32Array([k,k+1,k+width+2,k+width+1]))
	return {"vertices":coords, "uv":uv, "cells":cells, "weights":weights}


