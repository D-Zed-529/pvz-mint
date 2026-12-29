extends SceneTree
var failed := false
func check(ok: bool, id: String) -> void:
	if not ok:
		failed = true
		push_error(id)
func _initialize() -> void:
	call_deferred("exercise")
func exercise() -> void:
	var app := OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	var temp := OS.get_environment("TEMP").replace("\\","/").simplify_path()
	if app.get_base_dir() != temp or not app.get_file().begins_with("MintFootballMowerRun-"):
		push_error("Use isolated MintFootballMowerRun-* APPDATA")
		quit(1)
		return
	change_scene_to_file("res://scenes/title.tscn")
	await process_frame
	await process_frame
	current_scene.get_node("Stack/Play").pressed.emit()
	var stage = current_scene
	stage.get_node("Stage").get_child(0).get_node("Yard2").pressed.emit()
	stage.get_node("Stage").get_child(0).get_node("NewCampaign").pressed.emit()
	stage.get_node("Stage").get_child(0).get_node("Bottom/Fill").pressed.emit()
	stage.get_node("Stage").get_child(0).get_node("Bottom/Start").pressed.emit()
	var world: MintBattle = stage.battle
	var view = stage.get_node("Stage").get_child(0)
	world.waves.next_regular_ms = 90000.0
	world.next_sky = 90000.0
	world.run.passives["lawn_driver"] = "white"
	# This passive is normally read at construction; add the parked visual through the
	# same constructor where needed, without changing other lane rules.
	if world.mowers.is_empty():
		var test_world := MintBattle.new(world.run)
		world.mowers.assign(test_world.mowers)
	var z := world.add_zombie(2,"football",false)
	z.x = 690.0
	await process_frame
	await process_frame
	var a = view.art
	var v: Dictionary = a.peeks[z.get_instance_id()]
	var dressed = v.football_skin
	check(dressed.mesh.is_visible_in_tree() and dressed.mesh.texture == dressed.HELMET_TEX and not v.sprite.visible, "intact helmet uses the real rig")
	var before_life := z.max_life
	world.hit(z,z.max_life*0.78,"pea")
	await process_frame
	await process_frame
	v = a.peeks[z.get_instance_id()]
	check(v.football_skin == dressed and dressed.mesh.texture == dressed.TEX and not v.sprite.visible, "helmet loss keeps the same rig")
	if not v.has("football_skin"):
		quit(1)
		return
	var r = v.football_skin
	check(r.skeleton is Skeleton2D and r.skeleton.get_bone_count() == 17, "17 actual Godot bones")
	check(r.mesh.get_bone_count() == 17 and r.mesh.skeleton != NodePath(""), "skin bound to skeleton")
	check(r.joints[2].get_parent() == r.joints[1] and r.joints[3].get_parent() == r.joints[2], "torso-neck-head hierarchy")
	var texture: Texture2D = r.mesh.texture
	for k in 17:
		check(r.mesh.get_bone_weights(k).size() == r.mesh.polygon.size(), "bone weights cover all vertices")
	r.draw_pose(7.0,-1.0,false,0,false)
	var moved: float = r.joints[3].rotation
	check(not is_zero_approx(moved), "head turns in gait")
	r.draw_pose(0.0,-1.0,false,0,true)
	check(is_equal_approx(moved,r.joints[3].rotation), "freeze holds pose")
	r.draw_pose(0.0,0.8,true,1,false,100.0,0.0,0.0)
	check(r.joints[16].rotation > 0.0 and r.mesh.texture == texture, "jaw contact and same master texture")
	check(z.max_life == before_life, "stats are unchanged")
	var out := OS.get_environment("APPDATA")
	var pose_rows: Array = []
	for row: Array in r.JOINTS:
		var p: Vector2 = row[2]
		pose_rows.append({"name":row[0],"parent":row[1],"x":p.x,"y":p.y})
	var file := FileAccess.open(out.path_join("joints.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(pose_rows))
	file.close()
	check(not a.track_views.is_empty(), "mower is in the live title battle")
	if not a.track_views.is_empty():
		var m: Sprite2D = a.track_views[0]
		check(m.texture is AtlasTexture and m.texture.atlas.resource_path.ends_with("mower_pvz_refresh.png") and m.texture.get_size() == Vector2(280,234), "refreshed PVZ mower art wired in battle")
		check(m.visible and a.track_shadows[0].visible, "parked mover and shadow")
		world.mowers[0].used = true
		world.mowers[0].active = true
		await process_frame
		check(m.material is ShaderMaterial, "active mower wheels animate")
	print("FOOTBALL / MOWER QA ", "FAIL" if failed else "PASS")
	await preload("res://tests/scene_cleanup.gd").finish(self, stage)
	quit(int(failed))

