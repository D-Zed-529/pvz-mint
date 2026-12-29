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
	var body := rig.family
	if body == null or not body.worker_body:
		valid = false
		return
	var near := body.whole
	if walker.hand_item.is_visible_in_tree() or not body.carries_pick or not near.is_visible_in_tree() or not rig.picking:
		valid = false
	if body.atlas_index != MintWalkerVisual.FamilyArt.outfit_index(true, rig.visual_crown):
		valid = false
	var marks:Array[Vector2] = [
		walker.to_local(body.to_global(Vector2(-35,-264) + body.upper.position)),
		walker.to_local(body.to_global(Vector2(16,-216) + body.upper.position)),
		walker.to_local(body.ground_marks[0].global_position),
		walker.to_local(body.ground_marks[1].global_position)]
	if last.has(id):
		var before: Dictionary = last[id]
		if before.rig!=rig or before.hand!=near or before.tool!=walker.hand_item:
			valid = false
		for i in marks.size():
			var distance: float=marks[i].distance_to(before.marks[i])
			maximum[id] = maxf(float(maximum.get(id,0.0)),distance)
			if distance>10.0: valid=false
	var phase := mini(3,floori(body.index * 4.0 / body.WALK_COUNT))
	spans[id]=int(spans.get(id,0)) | (1<<phase)
	last[id]={"rig":rig,"hand":near,"tool":walker.hand_item,"marks":marks}

func passed(count: int) -> bool:
	print("MOTION worker fit: quarter steps ",spans,"; maximum joint change per frame ",maximum)
	return valid and last.size()==count and spans.values().all(func(mask: int) -> bool: return (mask & (mask-1))!=0)
