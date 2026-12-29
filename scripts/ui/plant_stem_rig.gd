extends Skeleton2D
## One skeleton per living plant. Work in the painted crop's pixel space, so
## a round face stays round even on a very tall or wide atlas tile. The body,
## launch sockets and thin mint outline all read this same pose.
var root_bone: Bone2D
var stem: Bone2D
var head: Bone2D
var front: Bone2D
var rear: Bone2D
var scoop: Bone2D
var size := Vector2.ZERO
var pivot := Vector2.ZERO
var bend := Vector4.ZERO
var roll := Vector4.ZERO
var limb := Vector4.ZERO
var flex := Vector4.ZERO
var split := false
var active := false

func _joint(parent: Node, label: String, angle: float) -> Bone2D:
	var bone := Bone2D.new()
	bone.name = label
	bone.set_autocalculate_length_and_angle(false)
	bone.set_bone_angle(angle)
	parent.add_child(bone)
	return bone

func build(sprite: Sprite2D, corn: bool) -> void:
	name = "StemSkeleton"
	sprite.add_child(self)
	root_bone = _joint(self, "Root", -PI/2)
	stem = _joint(root_bone, "Stalk", -PI/2)
	head = _joint(stem, "Crown", -PI/2)
	front = _joint(head, "Front", 0.0)
	if corn:
		rear = _joint(head, "Rear", PI)
		scoop = _joint(rear, "Scoop", -2.75)

func _bind(bone: Bone2D, at: Vector2, length: float) -> void:
	bone.length = length
	bone.rest = Transform2D(0.0, at)
	bone.transform = bone.rest

func _bind_crop(sprite: Sprite2D, pin: Vector2, cup: Vector2) -> void:
	size = sprite.texture.get_size()
	position = sprite.get_rect().position
	pivot = pin
	_bind(root_bone, size * Vector2(0.5, 1.0), 0.12 * size.y)
	_bind(stem, Vector2(0.0, -root_bone.length), (0.88 - pin.y) * size.y)
	_bind(head, Vector2(0.0, -stem.length), size.y * 0.18)
	_bind(front, Vector2(0.19 * size.x, 0.0), size.x * 0.19)
	if rear:
		_bind(rear, Vector2(-0.19 * size.x, 0.0), size.x * 0.19)
	if scoop:
		_bind(scoop, (cup - pin) * size - rear.position, size.x * 0.34)

func pose(sprite: Sprite2D, spec: Dictionary, motion: Vector4, forked: bool,
		angle: float, cup: Vector4, swell: float, follow := Vector4(0, 0, 1, 1)) -> void:
	var pin := Vector2(0.5, float(spec.get("pivot_y", 0.37)))
	# The first display can precede the first action tick, which selects
	# the final portrait. Add the rear branch when it actually appears.
	if forked and rear == null:
		rear = _joint(head, "Rear", PI)
		size = Vector2.ZERO
	if sprite.texture.get_size() != size or pin != pivot:
		_bind_crop(sprite, pin, spec.get("limb_pivot", Vector2.ZERO))
	active = true
	split = forked
	# The stem inclines and shortens under pressure. The face follows a
	# little later, with a separate kick for each active shooting direction.
	var reach := head.rest.origin + Vector2(motion.w, motion.z) * size
	stem.rotation = atan2(reach.x, -reach.y)
	head.position = Vector2(0.0, -reach.length())
	head.rotation = angle - stem.rotation
	head.scale = Vector2(follow.z, follow.w) * swell
	var crown := root_bone.transform * stem.transform * head.transform
	var offset := crown.origin / size - pivot
	var to_head := crown.affine_inverse()
	front.position = front.rest.origin + to_head.basis_xform(Vector2(motion.x, follow.x) * size)
	var kick := crown.basis_xform(front.position - front.rest.origin) / size
	var back := Vector2.ZERO
	if rear:
		rear.position = rear.rest.origin + to_head.basis_xform(Vector2(motion.y, follow.y) * size)
		back = crown.basis_xform(rear.position - rear.rest.origin) / size
	bend = Vector4(kick.x, back.x, offset.y, offset.x)
	flex = Vector4(kick.y, back.y, -crown.y.x - crown.x.y, crown.y.y - crown.x.x)
	roll = Vector4(crown.x.x - 1.0, crown.x.y, size.x / size.y, pivot.y)
	limb = Vector4.ZERO
	if scoop:
		scoop.rotation = cup.z
		if cup.z != 0.0:
			var hinge := pivot + (rear.rest.origin + scoop.rest.origin) / size
			limb = Vector4(hinge.x, hinge.y, scoop.rotation, cup.w)

func skin(at: Vector2) -> Vector2:
	if not active: return at
	return MintPeaMotion.port(at, bend, split, limb, roll, flex)
