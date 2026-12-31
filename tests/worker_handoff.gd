extends RefCounted
## The three helpers no longer cross from a painted cel to a different rig.
## Independently sample actual frames, both ankles, hand/socket, and pose
## identity as they travel and brace. Then require the *same* running skeleton
## to complete the movement, rather than accepting a last-frame substitute.
var last := {}
var spans := {}
var maximum := {}
var valid := true

func sample(id: String, walker: MintWalkerVisual) -> void:
	var rig := walker.street
	if rig == null or not rig.is_visible_in_tree() or walker.figure.visible or not rig.clean_body:
		valid = false
		return
	var body := rig.puppet
	if body == null or not body.is_worker:
		valid = false
		return
	var near := body.hand_near_sp
	if walker.hand_item.is_visible_in_tree() or not body.pick_sp.is_visible_in_tree() or not near.is_visible_in_tree() or not rig.picking:
		valid = false
	if body.pick_sp.get_parent() != body.wrist_near or body.crown_key != rig.visual_crown:
		valid = false
	var marks: Array[Vector2] = [
		walker.to_local(body.head_bone.global_position),
		walker.to_local(body.wrist_near.global_position),
		walker.to_local(body.sole_world(0)),
		walker.to_local(body.sole_world(1))]
	if last.has(id):
		var before: Dictionary = last[id]
		if before.rig!=rig or before.hand!=near or before.tool!=body.pick_sp:
			valid = false
		for i in marks.size():
			var distance: float=marks[i].distance_to(before.marks[i])
			maximum[id] = maxf(float(maximum.get(id,0.0)),distance)
			if distance>10.0: valid=false
	# The normal exit is just six pixels short of the nearest plant. A
	# genuine partial step need not cross a discrete quarter-cycle boundary.
	if last.has(id):
		spans[id] = float(spans.get(id, 0.0)) + absf(rig.stride - float(last[id].stride))
	last[id]={"rig":rig,"stride":rig.stride,"hand":near,"tool":body.pick_sp,"marks":marks}

func passed(count: int) -> bool:
	print("MOTION worker fit: stride cycles ",spans,"; maximum joint change per frame ",maximum)
	return valid and spans.size()==count and spans.values().all(func(cycles: float) -> bool: return cycles > 0.05)
