extends SceneTree
## Exercise the real Polygon2D weights, visible cells, sole contacts and
## transition out of a partially completed stride. No gameplay clock changes.
const Rig := preload("res://scripts/ui/football_bare_rig.gd")
var opaque: Array[PackedInt32Array] = []
var influences: Array[Array] = []

func _initialize() -> void:
	_check.call_deferred()

func _check() -> void:
	var athlete := Rig.new()
	root.add_child(athlete)
	await process_frame
	var vertices := athlete.mesh.polygon
	for i in vertices.size(): influences.append([])
	for bone in athlete.joints.size():
		var weights := athlete.mesh.get_bone_weights(bone)
		for i in weights.size():
			if weights[i] > 0.0: influences[i].append(Vector2(bone, weights[i]))
	for items in influences:
		var total := 0.0
		for pair: Vector2 in items: total += pair.y
		if items.size() > 4 or absf(total - 1.0) > 0.0001: return _fail("invalid vertex weights")
	var full := Rig.HELMET_TEX.get_image()
	var bare := Rig.TEX.get_image()
	if full.is_compressed(): full.decompress()
	if bare.is_compressed(): bare.decompress()
	var uvs := athlete.mesh.uv
	for quad: PackedInt32Array in athlete.mesh.polygons:
		var mid := Vector2i((uvs[quad[0]] + uvs[quad[2]]) * 0.5)
		if maxf(full.get_pixelv(mid).a, bare.get_pixelv(mid).a) >= 0.75: opaque.append(quad)
	if opaque.size() < 300: return _fail("missing skin")
	var slip := 0.0
	var sink := 0.0
	var contacts := 0
	for height in [111.0, 118.0]:
		athlete.scale = Vector2.ONE * float(height) / Rig.ART_HEIGHT
		var planted := Vector2.INF
		var previous := -1
		for tick in 160:
			var travel := tick * 0.56
			athlete.position = Vector2(659.0 - travel, 428.0)
			athlete.draw_pose(travel, -1.0, false, 0, false, tick * 1000.0 / 60.0)
			var side := 0 if fposmod(athlete.stride, 1.0) < 0.5 else 1
			var contact := athlete.sole_world(side)
			if side != previous:
				previous = side
				planted = contact
				contacts += 1
			slip = maxf(slip, absf(contact.x - planted.x))
			sink = maxf(sink, absf(contact.y - athlete.global_position.y))
			if tick % 2 == 0 and not _check_mesh(athlete, vertices):
				return _fail("inverted stride cell at tick %d" % tick)
		for tick in 44:
			var age := tick * 1000.0 / 60.0
			var biting := age >= 410.0
			athlete.draw_pose(159.0 * 0.56, 0.0 if biting else 0.6 + age / 1025.0,
				biting and age < 536.0, 0, false, 2700 + age, 0.0, age - 410.0 if biting else INF)
			if not _check_mesh(athlete, vertices): return _fail("inverted bite cell at tick %d" % tick)
	if contacts < 10 or slip > 0.01 or sink > 0.01: return _fail("cleat missed ground")
	print("MOTION ", opaque.size(), " painted cells, ", contacts, " steps, max slip ", slip, " px, ground error ", sink)
	athlete.queue_free()
	await process_frame
	print("PASS: boots remain planted, visible triangle winding and normalized skin weights")
	quit()

func _check_mesh(rig: Rig, vertices: PackedVector2Array) -> bool:
	var poses: Array[Transform2D] = []
	for bone in rig.joints:
		poses.append(rig.skeleton.global_transform.affine_inverse() * bone.global_transform * bone.get_skeleton_rest().affine_inverse())
	var points := PackedVector2Array()
	for i in vertices.size():
		var p := Vector2.ZERO
		for pair: Vector2 in influences[i]: p += (poses[int(pair.x)] * vertices[i]) * pair.y
		points.append(p)
	for cell in opaque:
		var a := points[cell[0]]
		var diagonal := points[cell[2]] - a
		if (points[cell[1]] - a).cross(diagonal) <= 0.0 or diagonal.cross(points[cell[3]] - a) <= 0.0:
			printerr("cell ", vertices[cell[0]] + Rig.GROUND)
			return false
	return true

func _fail(reason: String) -> void:
	printerr("FAIL: " + reason)
	quit(1)
