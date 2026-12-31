extends SceneTree
## Sample the live rigs through a change of pace and a hard freeze.
const Rig := preload("res://scripts/ui/stride_skin.gd")
const CAST := ["newspaper", "newspaper_angry", "imp", "pole_vault", "pole_vault_no_pole",
	"exploder", "miner", "writer", "gargantuar", "dancer", "backup_dancer", "wild_dog", "winged"]
const DT := 1.0/60.0
var influences := {}
var cells := 0
var failures := {}

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, who: String, why: String) -> void:
	if ok or failures.has(who+" "+why): return
	failures[who+" "+why] = true
	printerr("FAIL ",who," ",why)

func _run() -> void:
	var battle := MintBattle.new(MintRun.new(MintCatalog.from_baseline(), 704))
	var list: Array[MintZombie] = []
	for kind: String in CAST:
		var family: String = {"newspaper_angry":"newspaper","pole_vault_no_pole":"pole_vault"}.get(kind,kind)
		var z := battle.add_zombie(2, family, false)
		z.upgraded = kind in ["newspaper_angry","pole_vault_no_pole"]
		if kind == "miner": z.mining = "surface"
		z.x = 490.0
		list.append(z)
	var stage = load("res://scenes/battle.tscn").instantiate()
	stage.state = battle
	root.add_child(stage)
	stage.set_process(false)
	stage.set_physics_process(false)
	await process_frame
	var last := {}
	var range_y := {}
	var footprints := {}
	var drift := {}
	var contacts := {}
	for t in 315:
		battle.now += DT * 1000.0
		var freeze := t >= 107 and t < 118
		for z in list:
			z.freeze_until = battle.now + 1.0 if freeze else 0.0
			if not freeze: z.x += DT * z.direction() * z.speed * (0.38 if t>=75 and t<135 else 1.0)
		stage._process(DT)
		for i in list.size():
			var z := list[i]
			var kind: String = CAST[i]
			var v: Dictionary = stage.art.peeks[z.get_instance_id()]
			var rig: Rig = v.get("stride_skin")
			if t < 2: continue
			check(rig!=null and rig.visible,kind,"missing walking rig")
			if rig == null: continue
			check(rig.body.self_modulate.a==0.0 and rig.modulate.a>0.0,kind,"missing or double paint")
			if kind == "gargantuar":
				check(v.giant_rider.self_modulate == rig.modulate and v.giant_rider.modulate == rig.body.modulate,kind,"rider tint drifted from carrier")
			if kind != "winged" and t == 2:
				var count := 4 if kind=="wild_dog" else 2
				check(rig.legs.size()==count and rig.pieces.size()>=count*3+2,kind,"missing cutouts")
				for part in rig.pieces:
					check(part.get_parent() is Bone2D and part.texture!=null,kind,"unbound part")
					check(Geometry2D.triangulate_polygon(part.polygon).size()==3*(part.polygon.size()-2),kind,"invalid cutout")
			var pose: Array[Transform2D] = []
			for joint in rig.joints: pose.append(joint.transform)
			if last.has(kind):
				if freeze: check(pose==last[kind],kind,"pose drifted in ice")
				if t == 76: check(pose!=last[kind],kind,"slow stopped the stride")
			last[kind] = pose
			var y := rig.joints[0].position.y
			var span: Vector2 = range_y.get(kind, Vector2(y,y))
			range_y[kind] = Vector2(minf(y,span.x),maxf(y,span.y))
			if kind == "winged":
				if t%2 == 0: _mesh(kind, rig)
				continue
			for side in rig.legs.size():
				for n in [4,5]:
					var joint := rig.joints[n+side*3]
					check(joint.position.is_equal_approx(joint.rest.origin),kind,"bone length changed")
				var stamp := kind+str(side)
				var at := rig.sole_world(side)
				var stance := fposmod(rig.phase+side*0.5+(0.57 if side>=2 else 0.0),1.0)<0.5
				if not stance:
					footprints.erase(stamp)
					continue
				check(absf(v.node.to_local(at).y)<0.01,kind,"support sole off lawn")
				if footprints.has(stamp):
					# Compare to the first planted position through every cel
					# cut and pace change, not just consecutive frame deltas.
					var slip := at.distance_to(footprints[stamp])
					check(slip < 0.01,kind,"loaded shoe sliding")
					drift[kind] = maxf(float(drift.get(kind,0.0)),slip)
				else:
					footprints[stamp] = at
					contacts[stamp] = true
		if t==66:
			stage._process(0.0)
			for i in list.size():
				var v: Dictionary = stage.art.peeks[list[i].get_instance_id()]
				var rig: Rig = v.get("stride_skin")
				if rig == null: continue
				for j in rig.joints.size(): check(rig.joints[j].transform == last[CAST[i]][j],CAST[i],"paused")
	for key: String in range_y:
		var span: Vector2 = range_y[key]
		if key!="winged": check(contacts.has(key+"0") and contacts.has(key+"1"),key,"did not alternate support")
		check(span.y-span.x > 3.0,key,"no weight transfer")
	for z in list:
		var v: Dictionary = stage.art.peeks[z.get_instance_id()]
		if not v.has("stride_skin"): continue
		var skin: Rig = v.stride_skin
		skin.release()
		check(not skin.visible and skin.body.self_modulate.a > 0.0,z.id,"action handoff")
	print("Mesh cells ",cells," max planted drift ",drift)
	await preload("res://tests/scene_cleanup.gd").finish(self,stage)
	if failures.is_empty(): print("PASS: ",CAST.size()," costumes, speed, freeze, pause, handoff and mesh winding")
	quit(int(not failures.is_empty()))

func _mesh(kind: String, rig: Rig) -> void:
	var verts := rig.mesh.polygon
	if not influences.has(kind):
		var bound := []
		for i in verts.size(): bound.append([])
		for i in rig.joints.size():
			var weights := rig.mesh.get_bone_weights(i)
			for j in weights.size():
				if weights[j]>0: bound[j].append(Vector2(i,weights[j]))
		for group: Array in bound:
			var total := 0.0
			for pair: Vector2 in group: total += pair.y
			check(group.size()<=4 and absf(total-1.0)<0.0001, kind, "weights")
		influences[kind]=bound
	var matrices := []
	for bone in rig.joints:
		matrices.append(rig.global_transform.affine_inverse()*bone.global_transform*bone.get_skeleton_rest().affine_inverse())
	for i in verts.size():
		var p := Vector2.ZERO
		for pair: Vector2 in influences[kind][i]: p += (matrices[int(pair.x)]*verts[i])*pair.y
		verts[i]=p
	for cell: PackedInt32Array in rig.mesh.polygons:
		var a := verts[cell[0]]
		var d := verts[cell[2]]-a
		check((verts[cell[1]]-a).cross(d)>0.0 and d.cross(verts[cell[3]]-a)>0.0,kind,"folded mesh")
		cells+=1
