extends "res://tests/scroll_trim_qa.gd"
## Player entry, then expose the three installed portrait families in one lawn.
func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty(): quit(2); return
	folder = args[0].replace("\\","/").simplify_path()
	if not OS.get_user_data_dir().replace("\\","/").simplify_path().begins_with(folder + "/"):
		printerr("Refusing a non-isolated profile")
		quit(2)
		return
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800,480) if args.has("small") else Vector2i(1200,720)
	if change_scene_to_file("res://scenes/title.tscn") != OK: quit(2); return
	await _settle()
	_click(current_scene.get_node("Stack/Continue"))
	await _settle()
	var campaign = current_scene
	for label in ["Yard1","NewCampaign","Fill","Start"]:
		if _find(label) == null:
			printerr("Missing " + label)
			quit(2)
			return
		_click(_find(label))
		await _settle()
	_expect(campaign.mode == "game", "title / yard / seed tray / lawn")
	var model: MintBattle = campaign.battle
	var cast: Array[MintZombie] = []
	for id in ["normal","conehead","buckethead"]:
		var member := model.add_zombie(1+cast.size(), id, false)
		member.x = 480 + 80 * cast.size()
		cast.append(member)
		var tile := MintZombieVisuals.preview(id, member.portrait()) as AtlasTexture
		var source := "ordinary_ink.png" if id == "normal" else "street_portraits_clean.png"
		_expect(tile != null and tile.atlas.resource_path == "res://assets/combat/" + source,
			id + " uses actual clean bestiary art")
	await _settle()
	for member in cast:
		var asset: Dictionary = campaign.battle_view.art.peeks[member.get_instance_id()]
		var rig: MintWalkerVisual = asset.rig
		if member.id == "normal":
			_expect(rig.street.ordinary != null and rig.street.ordinary.is_visible_in_tree()
				and not rig.street.spine.is_visible_in_tree(), "bare walker uses one full cel")
		_expect(rig.street.clean_body and rig.street.face_art.get_parent() == rig.street.head and not rig.gear.visible,
			member.id + " uses the shared skeleton and fitted head")
	if not errors: print("PASS: all three families use cleaned combat and bestiary art from the normal title entry")
	quit(1 if errors else 0)

func _settle() -> void:
	await create_timer(0.56).timeout
	await _frames()
