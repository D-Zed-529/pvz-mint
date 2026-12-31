extends SceneTree

var errors := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, name: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL: ", name)

func _run() -> void:
	var run := MintRun.new(MintCatalog.from_baseline(), 47)
	var w := MintBattle.new(run)
	w.now = 1000.0
	var roster := ["conehead","buckethead","worker_conehead","worker_buckethead","football","worker_normal"]
	var actors: Array[MintZombie] = []
	for i in roster.size():
		var z := w.add_zombie(i % 5, roster[i], false)
		if z.worker: z.mining = "surface"
		z.x = 635.0 - 60.0 * (i/5)
		actors.append(z)
	var view = load("res://scenes/battle.tscn").instantiate()
	view.state = w
	root.add_child(view)
	view.set_process(false)
	view.set_physics_process(false)
	var art = view.art
	art.update_views(0.016)
	var football := actors[4]
	var fv: Dictionary = art.peeks[football.get_instance_id()]
	check(fv.source_pose.wear == 0 and not fv.source_pose.eat, "intact football walk")
	for i in 4:
		var z := actors[i]
		var rig = art.peeks[z.get_instance_id()].rig
		check(rig.active_gear == z.id, "initial head protection "+roster[i])
		check(w.hit(z, z.max_life * (0.30 if z.id == "conehead" else 0.55), "pea"), "actual damage")
	check(w.hit(football, football.max_life * 0.26, "pea"), "football actual damage")
	var bare = art.peeks[actors[5].get_instance_id()].rig
	check(bare.active_item == "pickaxe" and bare.active_gear.is_empty(), "basic worker only has a pickaxe")
	art.update_views(0.016)
	check(fv.source_pose.wear == 1 and fv.source_pose.texture.atlas.resource_path.ends_with("mint_football_walk_wear.png"), "light wear with real walk cels")
	check(art.helmet_falls.size() == 4 and art.football_chips.is_empty(), "each crown chipped once; no premature football fragment")
	for i in 4:
		var z := actors[i]
		var rig = art.peeks[z.get_instance_id()].rig
		check(rig.active_gear == z.id+"_damaged", "worn head protection "+roster[i])
		var rest := 0.60 if z.id == "conehead" else 0.35
		check(w.hit(z,z.life-z.max_life*rest,"pea"), "actual heavy armor threshold")
		z.freeze_until = w.now + 500.0
	var before: Dictionary = fv.source_pose
	football.freeze_until = w.now + 500.0
	check(w.hit(football,football.life-football.max_life*0.49,"pea"), "real football heavy wear threshold")
	art.update_views(0.016)
	check(fv.source_pose.wear == 2 and fv.source_pose.frame == before.frame and fv.source_pose.texture.region != before.texture.region, "wear changes while frozen, keeping exact animation frame")
	check(art.football_chips.size() == 1 and art.helmet_falls.size() == 8, "whole helmet and second four equipment fragments")
	if art.football_chips.size() == 1:
		check(art.football_chips[0].chip.texture.resource_path.ends_with("mint_football_loose_helmet.svg"), "the fallen gear is a full helmet")
	var breach_reel := preload("res://scripts/ui/source_cels.gd").football_bare_steps([0, 5, 3, 9])
	check(breach_reel.size() == 4 and breach_reel[2].wear == 2, "bare head is retained in breach frames")
	for i in 4:
		var z := actors[i]
		var rig = art.peeks[z.get_instance_id()].rig
		check(rig.active_gear == z.id+"_heavy", "heavy head protection "+roster[i])
		var puppet: MintWalkerPuppetRig = rig.street.puppet
		check(puppet.crown_key == z.id+"_heavy" and puppet.hat_sp.get_parent() == puppet.head_bone
				and puppet.hat_sp.is_visible_in_tree() and absf(puppet.hat_sp.rotation) > 0.15,
				"loose armor follows the frozen head " + roster[i])
		if z.id == "buckethead":
			check(puppet.bucket_back.is_visible_in_tree() and puppet.bucket_front.is_visible_in_tree()
					and puppet.hat_sp.z_index + puppet.bucket_back.z_index < puppet.head_sp.z_index
					and puppet.hat_sp.z_index + puppet.bucket_front.z_index > puppet.head_sp.z_index
					and puppet.hat_sp.self_modulate.a == 0.0 and puppet.bucket_front.texture == puppet.hat_sp.texture
					and puppet.bucket_back.texture == puppet.hat_sp.texture, "only the front lip covers the face " + roster[i])
		check(w.hit(z,z.life-z.max_life*0.20,"pea"), "actual armor drop threshold")
	art.update_views(0.016)
	check(art.helmet_falls.size() == 12, "four actual loose remnants")
	for i in 4:
		var z := actors[i]
		var rig = art.peeks[z.get_instance_id()].rig
		check(rig.active_gear.is_empty() and z.life > 0.0, "headgear falls without killing wearer "+roster[i])
		if z.id == "buckethead":
			var puppet: MintWalkerPuppetRig = rig.street.puppet
			check(not puppet.bucket_front.is_visible_in_tree() and not puppet.bucket_back.is_visible_in_tree(), "both rims released " + roster[i])
			var matched := false
			for gear: MintHelmetFall in art.helmet_falls:
				if not gear.chipped and gear.piece.texture == MintWalkerPuppetRig.hat_texture(z.id+"_heavy") and gear.piece.flip_h == z.worker:
					matched = is_equal_approx(gear.art_width, rig.gear_dropped_span)
			check(matched, "released bucket keeps worn scale and facing " + roster[i])
		if z.worker: check(rig.active_item == "pickaxe", "armored worker keeps pickaxe")
	art.update_views(0.016)
	check(art.helmet_falls.size() == 12 and art.football_chips.size() == 1, "redraws never duplicate debris")
	w.now += 550.0
	# Fresh heavily damaged examples reach an actual blocked state while retaining gear.
	for i in 4:
		var z := w.add_zombie(i, roster[i], false)
		if z.worker: z.mining = "surface"
		z.x = 600.0
		w.hit(z, z.max_life * (0.4 if z.id == "conehead" else 0.65), "pea")
		z.blocked = w.add_plant("wallnut",Vector2i(4,i))
		z.attacking = true
		art.update_views(0.05)
		var rig = art.peeks[z.get_instance_id()].rig
		check(rig.street.puppet.crown_key == z.id+"_heavy", "blocked actor keeps heavy crown "+roster[i])
	football.attacking = true
	var target := w.add_plant("wallnut",Vector2i(4,football.row))
	football.blocked = target
	art.update_views(0.016)
	check(fv.source_pose.wear == 2 and fv.source_pose.eat and fv.source_pose.texture.atlas.resource_path.ends_with("mint_football_eat_wear.png"), "heavy wear stays in bite animation")
	w.now += 2000.0
	art.update_views(0.016)
	check(art.helmet_falls.is_empty() and art.football_chips.is_empty(), "all fragments cleaned up")
	for kind in ["buckethead", "worker_buckethead"]:
		var z := w.add_zombie(2, kind, false)
		if z.worker: z.mining = "surface"
		z.x = 455.0
		art.update_views(0.016)
		var live: Dictionary = art.peeks[z.get_instance_id()]
		var puppet: MintWalkerPuppetRig = live.rig.street.puppet
		var worn := puppet.hat_sp.global_position
		z.butter_until = w.now + 90.0
		art.update_views(0.016)
		var contact: Vector2 = art._lob_crown(z, live.node.position)
		check(live.statuses.butter.z_index > 7 and live.statuses.butter.global_position.distance_to(art.to_global(contact)) < 0.1, "butter lands on worn bucket " + kind)
		check(w.hit(z, z.life+1.0, "watermelon"), "lethal watermelon " + kind)
		w._collect_deaths()
		art.update_views(0.016)
		check(live.has("melon_head") and puppet.hat_sp.get_parent() == live.melon_head.head
				and puppet.head_sp.get_parent() == live.melon_head.head and live.rig.get_parent() == live.melon_head.body
				and puppet.hat_sp.global_position.distance_to(worn) < 0.1, "rim follows captured pose " + kind)
		w.now += 200.0
		art.update_views(0.016)
		check(puppet.bucket_front.is_visible_in_tree() and puppet.hat_sp.global_position.distance_to(worn) > 5.0, "no floating rim " + kind)
	root.remove_child(view)
	view.queue_free()
	await process_frame
	if errors == 0: print("PASS: four armored types, bare helper, football stages, freeze, bite continuity, no duplicate debris")
	await preload("res://tests/scene_cleanup.gd").finish(self)
	quit(errors)
