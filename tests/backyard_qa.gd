extends SceneTree

var folder: String
var rendered := false

func _initialize() -> void: call_deferred("_run")

func _bad(reason: String) -> void:
	printerr("FAIL: "+reason)
	quit(1)

func _frames() -> void:
	for i in 10: await process_frame

func _click(c: Control) -> void:
	if c == null: return
	var xy := c.get_global_rect().get_center()
	for down: bool in [true,false]:
		var e := InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=down
		e.position=xy
		root.push_input(e,true)

func _esc() -> void:
	var e:=InputEventKey.new()
	e.pressed=true
	e.keycode=KEY_ESCAPE
	root.push_input(e,true)

func _at(parent: Node,path: String) -> Control:
	return parent.find_child(path,true,false) as Control

func _shot(name: String) -> void:
	if not rendered: return
	# A fixed frame count can capture the middle of the page wipe at high FPS.
	await create_timer(0.50).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder.path_join(name+".png"))

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	folder=args[0].replace("\\","/").simplify_path()
	rendered=args.has("render")
	if not OS.get_user_data_dir().replace("\\","/").simplify_path().begins_with(folder+"/"):
		return _bad("No disposable profile")
	var catalog: MintCatalog = root.get_node("Library").catalog
	var run := MintRun.new(catalog, 77)
	run.level=6
	run.coins=143
	var world := MintBattle.new(run)
	world.sun=148
	var old := MintSaveSlots.new()
	if args.has("old-live"):
		if not FileAccess.file_exists(old.path(2)): return _bad("older fixture not installed")
	else:
		if old.write(2, MintCheckpoint.pack(world))!=OK: return _bad("legacy v5 creation")
	var original := FileAccess.get_sha256(old.path(2))
	var old_data := old.read(2)
	var store := MintBackyards.new()
	var seeded := store.load_yard(2)
	if seeded.is_empty() or seeded.history.highest_level!=int(old_data.run_state.level) or FileAccess.file_exists(store.yard_path(2)): return _bad("old checkpoint lazy read")
	seeded.growth.points=17
	seeded.growth.unlocks={"fixture":true}
	seeded["future_field"]={"okay":[3,4]}
	if store._persist(2,seeded)!=OK: return _bad("growth fixture")
	if store.rename_yard(2,"薄荷")!=ERR_ALREADY_EXISTS: return _bad("duplicate name")
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(800,480) if args.has("small") else Vector2i(1200,720)
	if change_scene_to_file("res://scenes/title.tscn")!=OK: return _bad("title load")
	await _frames()
	if ProjectSettings.get_setting("application/config/version")!="0.3.52": return _bad("version")
	if not ResourceLoader.exists("res://assets/ui/backyard_afterglow.jpg") and args.has("art"): return _bad("mural not packaged")
	if not ResourceLoader.exists("res://assets/ui/growth/blue_hour_garden.png"): return _bad("wisdom art not packaged")
	if rendered: await _shot("title")
	_click(current_scene.get_node("Stack/Continue"))
	await _frames()
	var cn=current_scene
	if cn.mode!="yards": return _bad("left top save entry")
	if not _at(cn,"Yard1") or not _at(cn,"Yard2") or not _at(cn,"Yard3"): return _bad("three plaques")
	await _shot("three-yards")
	_click(_at(cn,"Yard2"))
	await _frames()
	if cn.mode!="yard" or cn.slot!=2 or _at(cn,"Points").text!="17  肥料": return _bad("growth shown correctly")
	await _shot("yard-active")
	_click(_at(cn,"Rename"))
	await _frames()
	var field:=_at(cn,"YardNameInput") as LineEdit
	if field==null: return _bad("rename dialog")
	await _shot("rename")
	field.text="棉花"
	_click(_at(cn,"SaveYardName"))
	await _frames()
	if _at(cn,"Heading").text!="棉花的后院": return _bad("rename date")
	_click(_at(cn,"AbandonCampaign"))
	await _frames()
	await _shot("abandon-confirm")
	_esc()
	await _frames()
	if not store.describe(2).active or cn.modal!=null: return _bad("cancel abandonment modified data")
	_click(_at(cn,"ResumeCampaign"))
	await _frames()
	var expected: String = "shop" if old_data.scene=="shop" else "game"
	if cn.mode!=expected or cn.run.level!=int(old_data.run_state.level) or cn.run.coins!=int(old_data.run_state.coins): return _bad("v5 continue")
	_esc()
	await _frames()
	if cn.modal==null: return _bad("pause")
	var buttons: Array[Node] = cn.modal.get_node("PausePage").actions.find_children("*","Button",true,false)
	_click(buttons[1] as Button)
	await _frames()
	_click(current_scene.get_node("Stack/Continue"))
	await _frames()
	cn=current_scene
	_click(_at(cn,"Yard2"))
	await _frames()
	_click(_at(cn,"AbandonCampaign"))
	await _frames()
	var confirm = cn.modal.get_node("Confirmation")
	var actions: Array[Node]=confirm.find_children("*","Button",true,false)
	if actions.size()!=2: return _bad("confirm abandon")
	_click(actions[1] as Button)
	await _frames()
	if store.describe(2).active or not store.describe(2).points==17 or store.describe(2).name!="棉花": return _bad("abandon changed profile")
	if not store.load_yard(2).growth.unlocks.fixture or not store.load_yard(2).future_field.okay==[3,4]: return _bad("future payload lost")
	if FileAccess.get_sha256(old.path(2))!=original: return _bad("legacy overwritten")
	if not store.read(1).is_empty() or not store.read(3).is_empty(): return _bad("slot cross-talk")
	await _shot("yard-no-run")
	_click(_at(cn,"NewCampaign"))
	await _frames()
	var seeds = cn.get_node("Stage").get_child(0)
	_click(seeds.get_node("Bottom/Fill"))
	await _frames()
	_click(seeds.get_node("Bottom/Start"))
	await _frames()
	if cn.mode!="game" or cn.run.level!=1 or not store.describe(2).active: return _bad("new run entry save")
	# Explicit fixture: enter the normal final report callback with a staged level 30 win.
	# This checks persistence and navigation, not a new 30-level balance run.
	cn.run.level=30
	cn._end(true)
	await _frames()
	if cn.mode!="end" or store.describe(2).clears!=1 or store.describe(2).points!=17 or store.describe(2).highest!=30 or store.describe(2).active: return _bad("win failed to persist exact profile")
	if store.finish_campaign(2,30)!=ERR_DOES_NOT_EXIST or store.describe(2).clears!=1: return _bad("victory not idempotent")
	await _shot("victory")
	_click(_at(cn,"Back"))
	await _frames()
	_click(current_scene.get_node("Stack/Continue"))
	await _frames()
	cn=current_scene
	_click(_at(cn,"Yard2"))
	await _frames()
	if cn.mode!="yard" or not _at(cn,"History").text.contains("通关 1 次") or _at(cn,"ResumeCampaign")!=null: return _bad("win after reopening")
	await _shot("yard-after-win")
	_esc()
	await _frames()
	if cn.mode!="yards": return _bad("Esc yard detail")
	_esc()
	await _frames()
	if current_scene.scene_file_path!="res://scenes/title.tscn": return _bad("Esc selector")
	print("PASS: title / 3 plaques / rename-won / 17 points / isolated old checkpoint / abandon cancel+confirm / one recorded final win / Escape / ",root.size)
	quit()

