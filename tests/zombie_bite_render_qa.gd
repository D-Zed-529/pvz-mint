extends "res://tests/scroll_trim_qa.gd"
## Fixed-rate, actual title and lawn. Only the developer lineup and target
## toughness are fixtures. Never launch against the player's user directory.
const Dance := preload("res://scripts/ui/dance_meal_art.gd")
const Paper := preload("res://scripts/ui/newspaper_meal_art.gd")
const Families := {
	"ball":["football"], "pole":["pole_vault"], "imp":["imp"],
	"speed":["normal","imp"],
	"disco":["dancer","backup_dancer"], "paper":["newspaper","newspaper_rage"],
	"street": ["conehead", "buckethead", "worker_normal", "worker_conehead", "worker_buckethead"],
	"crew": ["football", "pole_vault", "dancer", "backup_dancer", "imp"],
	"boss": ["newspaper", "newspaper_rage", "miner", "normal"],
}
const TICK := 17.0
class CompositionProbe extends Node:
	signal rendered_state
	func _process(_delta: float) -> void: rendered_state.emit()

var sample := CompositionProbe.new()
var game
var battle: MintBattle
var size_box := Vector2i(1200,720)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2 or not Families.has(args[1]): quit(2); return
	folder = args[0].replace("\\", "/").simplify_path()
	if not OS.get_user_data_dir().replace("\\", "/").simplify_path().begins_with(folder + "/"):
		printerr("Refusing a non-isolated profile")
		quit(2)
		return
	var cast_key := args[1]
	if args.has("small"): size_box = Vector2i(800,480)
	root.mode = Window.MODE_WINDOWED
	root.size = size_box
	sample.process_priority = 100
	root.add_child(sample)
	if change_scene_to_file("res://scenes/title.tscn") != OK: quit(2); return
	await _frames(32)
	_click(current_scene.get_node("Stack/Continue"))
	await _frames(32)
	for label in ["Yard1","NewCampaign","Fill","Start"]:
		var ctrl := _find(label)
		if ctrl == null: _expect(false, "game entry " + label); quit(2); return
		_click(ctrl)
		await _frames(34)
	if current_scene.mode != "game": _expect(false, "title to real lawn"); quit(2); return
	game = current_scene.battle_view
	battle = current_scene.battle
	battle.next_sky = 60000.0
	battle.waves.next_regular_ms = 60000
	battle.no_cooldown = true
	battle.sun = 950
	var cast: Array = Families[cast_key]
	var actors: Array[MintZombie] = []
	var targets: Array[MintPlant] = []
	var viewport_states := [{},{},{},{},{}]
	var stamps: Array[Array] = []
	for _row in cast.size(): stamps.append([])
	var old_hp := [0.0,0.0,0.0,0.0,0.0]
	var over: MintPlant
	for row in cast.size():
		var id: String = cast[row]
		var col: int = [5,3,5,4,5][row] if cast_key == "crew" else ([4,5,2,4][row] if cast_key == "boss" else 4)
		var lane := row if cast.size()>=4 else (2 if cast.size()==1 else 1+row*2)
		if id=="pole_vault": col=3
		var wall := _plant(Vector2i(col,lane))
		if wall == null: _expect(false,"real card placement for " + id); quit(2); return
		wall.health = 12000.0
		wall.max_health = 12000.0
		targets.append(wall)
		old_hp[row] = wall.health
		var z := battle.add_zombie(lane,id.trim_suffix("_rage"),false)
		actors.append(z)
		z.x = wall.bounds.end.x + [54.0,57.0,42.0,29.0,42.0][row]
		if cast_key == "speed": z.x = wall.bounds.end.x + 13.0 * z.speed / 22.0
		if z.worker:
			z.x = wall.bounds.position.x - z.width - 12.0 - 6.0 * row
			z.mining = "emerging"
			z.mining_until = battle.now + 430.0 + 50.0 * row
		elif id == "miner":
			z.x = wall.bounds.position.x - z.width - 37.0
			z.mining = "surface"
			z.last_bite = battle.now
		elif id == "newspaper_rage":
			battle.hit(z,z.life - z.max_life * 0.20,"pea")
		elif id == "pole_vault":
			over = _plant(Vector2i(5,lane))
			z.x = over.bounds.end.x + 31.0
	_mouse(Vector2(17,413),Vector2.ONE)
	var movie_from := Engine.get_process_frames()
	print("FILM_START frame=",movie_from," clock=",battle.now, " layout=",cast_key)
	var began := battle.now
	var first_png := [false,false,false,false,false]
	var last_view_cue := [-INF,-INF,-INF,-INF,-INF]
	while battle.now - began < 17200.0 and stamps.any(func(ts:Array)->bool: return ts.size()<3):
		await sample.rendered_state
		var captures: Array[String] = []
		for i in actors.size():
			var z := actors[i]
			var p := targets[i]
			var painted: Dictionary = game.art.peeks.get(z.get_instance_id(),{})
			if painted.is_empty(): continue
			var view_cue := float(painted.get("bite_pose_at",-INF))
			if p.health < old_hp[i]:
				_expect(absf(old_hp[i] - p.health - z.bite) <= 0.001,cast[i]+": damage amount")
				_expect(z.last_bite == battle.now and z.visual_bite_at == battle.now,cast[i]+": genuine hit tick")
				_expect(view_cue == battle.now,cast[i]+": actual visible bite cel uses same tick")
				var planted: Dictionary = game.art.peeks.get(p.get_instance_id(),{})
				var tint: ShaderMaterial = planted.sprite.material as ShaderMaterial
				_expect(p.hit_until > battle.now and tint != null and float(tint.get_shader_parameter("flash")) > 0.0,
					cast[i]+": plant actually flashes on the rendered hit")
				_check_pose(z,painted,cast[i])
				stamps[i].append(battle.now)
				old_hp[i] = p.health
				print("REAL_BITE name=",cast[i]," row=",i," at=",battle.now," hp=",p.health," frame=",Engine.get_process_frames())
				if not first_png[i] and DisplayServer.get_name() != "headless":
					first_png[i] = true
					captures.append(cast[i])
			else:
				_expect(view_cue == last_view_cue[i],cast[i]+": no phantom mouth tick")
			last_view_cue[i] = view_cue
			if z.attacking: viewport_states[i][_pose_key(painted)] = true
		if not captures.is_empty():
			await RenderingServer.frame_post_draw
			var photo := root.get_texture().get_image()
			for id in captures:
				_expect(photo.save_png(folder.path_join("hit-%s.png" % id)) == OK, id+": actual rendered hit still")
	if over != null:
		_expect(over.health == over.max_health and actors[cast.find("pole_vault")].upgraded, "real jump clears first plant without a bite")
	for i in actors.size():
		var z := actors[i]
		var ts: Array = stamps[i]
		_expect(ts.size() >= 3,cast[i]+": at least three real strikes")
		if z.id == "miner":
			_expect(viewport_states[i].has(MintBossStoryArt.miner_swing(false).texture)
				and viewport_states[i].has(MintBossStoryArt.miner_swing(true).texture)
				and viewport_states[i].size() >= 3,"miner: original windup, hit and lowered pick draw at distinct steps")
		else:
			_expect(viewport_states[i].size() >= 4,cast[i]+": moving arm/wrist/cel at several distinct steps")
		for k in range(1,ts.size()):
			_expect(absf(float(ts[k]-ts[k-1])-z.bite_interval) <= TICK,cast[i]+": unchanged combat cadence")
		print("BITE_PROOF name=",cast[i]," cadence=",z.bite_interval," strikes=",ts.size()," rendered=",viewport_states[i].size())
	if args.has("states"):
		var t := battle.now
		var cues := actors.map(func(z:MintZombie)->float: return z.visual_bite_at)
		var poses := actors.map(func(z:MintZombie)->Variant: return _pose_key(game.art.peeks[z.get_instance_id()]))
		game.paused = true
		await _frames(12)
		_expect(t == battle.now,"actual pause stops the clock")
		for i in actors.size():
			var z := actors[i]
			_expect(_pose_key(game.art.peeks[z.get_instance_id()])==poses[i],cast[i]+": pause holds pose")
			z.freeze_until = battle.now + 380.0
		game.paused = false
		await _frames(12)
		for i in actors.size():
			var z := actors[i]
			_expect(z.visual_bite_at==cues[i],cast[i]+": freeze prevents all attacks")
			_expect(_pose_key(game.art.peeks[z.get_instance_id()])==poses[i],cast[i]+": freeze keeps selected pose")
	if cast_key=="speed":
		_expect(actors[0].bite == actors[1].bite and actors[0].bite_interval == 2000.0
			and actors[1].bite_interval == 1500.0,"same bite damage, real Imp attacks 1.5 s vs ordinary 2.0 s")
		print("SAME_YARD regular=",stamps[0],"; imp=",stamps[1])
	if cast_key == "imp" and args.has("death"):
		var imp := actors[0]
		var body: Dictionary = game.art.peeks[imp.get_instance_id()]
		battle.hit(imp,imp.life+50.0,"pea")
		var seen := {}
		for j in 90:
			await sample.rendered_state
			if body.has("imp_exit_frame"): seen[int(body.imp_exit_frame)] = true
		_expect(seen.size() == 13 and not body.has("ash"), "shot imp reaches all 13 complete supplied death poses")
		print("IMP_EXIT ", seen.size())
	if errors == 0: print("PASS_RENDER cast=",cast_key," size=",size_box)
	quit(int(errors != 0))

func _plant(cell: Vector2i) -> MintPlant:
	_click(game.cards["wallnut"])
	_expect(game.selected == "wallnut","real wallnut card selected")
	var at: Vector2 = game.projection.point(battle.lawn.cell_rect(cell).get_center())
	_button(at,true)
	_button(at,false)
	return battle.plants.get(cell)

func _pose_key(view: Dictionary) -> Variant:
	var rig: MintWalkerVisual = view.rig
	if rig != null and rig.is_visible_in_tree():
		if rig.street != null:
			var family := rig.street.family
			if family != null: return [family.whole.texture, family.whole.region_rect]
			return [rig.street.ordinary.upper.texture, rig.street.ordinary.upper.region_rect]
		return rig.figure.texture
	return view.sprite.texture

func _check_pose(z: MintZombie, view: Dictionary, id: String) -> void:
	if z.id in ["football","imp"]:
		var palm := (z.visual_bite_count-1) % 2
		var frames := [0,5] if z.id=="football" else [1,4]
		_expect(view.has("source_pose") and view.source_pose.eat and view.source_pose.frame == frames[palm] and view.sprite.texture == view.source_pose.texture and not view.has("meal"),id+": actual full cel at the mouth")
	elif z.id == "pole_vault":
		var frame := ((z.visual_bite_count-1) % 2) * 24
		var box := Rect2(Vector2(frame%8, floori(frame/8.0))*Vector2(320,360),Vector2(320,360))
		_expect(view.get("vaulter_hold",-1)==frame and view.sprite.texture.region==box and not view.has("meal"),id+": whole vaulter grip")
	elif z.id in ["dancer","backup_dancer"]:
		var pose := Dance.pose(z.id=="dancer",0.0,maxi(0,z.visual_bite_count-1)%2,false,true)
		_expect(view.sprite.texture == pose.texture,id+": same-render closed mouth paint")
	elif z.id == "newspaper":
		var pose := Paper.pose(z.upgraded,0.0,maxi(0,z.visual_bite_count-1)%2,false,true)
		_expect(view.rig.figure.texture==pose.texture,id+": paper kept in hand, same-render mouth paint")
	elif z.id == "miner":
		_expect(view.sprite.texture==MintBossStoryArt.miner_swing(true).texture,id+": pick fully landed at damage")
	else:
		var ink = view.rig.street.ordinary
		_expect(ink.jaw_cel==2 and ink.bite_hand>=0 and ink.bite_cue_at==battle.now and view.rig.street.leaf.visible,
			id+": registered palm and mouthful present on a true bite")

