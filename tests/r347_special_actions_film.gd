extends "res://tests/scroll_trim_qa.gd"
## Campaign entry and actual input. Developer fixture starts each scenario
## near the center of the lawn, then existing battle code drives the action.
const SCRIPTS := {
	"winged": "winged", "strike": "gargantuar", "scribe": "writer", "fuse": "exploder",
}
const WriterArt := preload("res://scripts/ui/writer_signature_art.gd")
const HammerArt := preload("res://scripts/ui/giant_swing_art.gd")
class FrameProbe extends Node:
	signal composed
	func _process(_dt: float) -> void: composed.emit()

var tick := FrameProbe.new()
var game
var battle: MintBattle
var lane := 2
var cast := ""
var subject: MintZombie
var striker_count := 0
var canvas := Vector2i(1200,720)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2 or not SCRIPTS.has(args[1]): quit(2); return
	folder = args[0].replace("\\","/").simplify_path()
	if not OS.get_user_data_dir().replace("\\","/").simplify_path().begins_with(folder + "/"):
		printerr("Refusing a non-isolated save profile")
		quit(2)
		return
	cast = args[1]
	if args.has("small"): canvas = Vector2i(800,480)
	root.mode = Window.MODE_WINDOWED
	root.size = canvas
	tick.process_priority = 100
	root.add_child(tick)
	if change_scene_to_file("res://scenes/title.tscn") != OK: quit(2); return
	await _frames(25)
	_click(current_scene.get_node("Stack/Continue"))
	await _frames(25)
	for label in ["Yard1","NewCampaign","Fill","Start"]:
		var ctrl := _find(label)
		if ctrl == null: _expect(false, "game entry " + label); quit(2); return
		_click(ctrl)
		await _frames(28)
	if current_scene.mode != "game": _expect(false,"campaign reaches lawn"); quit(2); return
	game = current_scene.battle_view
	battle = current_scene.battle
	battle.next_sky = 65000.0
	battle.waves.next_regular_ms = 65000
	battle.next_airdrop = 65000.0
	battle.no_cooldown = true
	battle.sun = 500
	match cast:
		"winged": await _overflight()
		"strike": await _giant()
		"scribe": await _scribe()
		"fuse": await _fuse()
	if errors == 0: print("PASS_R348 ",cast, " view=",canvas)
	quit(int(errors != 0))

func _tap(at: Vector2) -> void:
	_button(at,true)
	_button(at,false)

func _cell_click(cell: Vector2i) -> void:
	_tap(game.projection.point(battle.lawn.cell_rect(cell).get_center()))

func _plant(id: String, cell: Vector2i) -> MintPlant:
	_click(game.cards[id])
	_cell_click(cell)
	var plant: MintPlant = battle.plants.get(cell)
	_expect(plant != null and plant.id == id,"real HUD places "+id)
	return plant

func _sample() -> void:
	await tick.composed

func _image(name: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	_expect(root.get_texture().get_image().save_png(folder.path_join(name+".png"))==OK,"screenshot "+name)

func _cam(label: String) -> void:
	print("SHOT ",label," frame=",Engine.get_process_frames()," t=",battle.now)

func _showing() -> Sprite2D:
	return game.art.peeks.get(subject.get_instance_id(),{}).get("sprite")

func _overflight() -> void:
	var tall_cell := Vector2i(4,lane)
	var short_cell := Vector2i(5,lane)
	var short := _plant("wallnut",short_cell)
	current_scene._developer()
	await _frames(9)
	var test_button := _find("DeveloperTallnut")
	_expect(test_button != null,"test tallnut is reachable in the real developer menu")
	if test_button == null or short == null: return
	_click(test_button)
	await _frames(7)
	_expect(game.developer_tallnut and not battle.run.catalog.plants.has(MintPlant.AIR_BARRIER_KIND)
		and not game.cards.has(MintPlant.AIR_BARRIER_KIND),"isolated developer tool only, not a seed")
	_cell_click(short_cell)
	_expect(battle.plants.get(short_cell)==short and game.developer_tallnut,"occupied terrain is not overwritten")
	_cell_click(tall_cell)
	var tall: MintPlant = battle.plants.get(tall_cell)
	_expect(tall != null and tall.blocks_flight(),"real developer click places flight barrier")
	if tall == null: return
	_expect(not game.developer_tallnut and tall.bounds.size.y > short.bounds.size.y, "one-shot placement and taller body")
	await _frames(109)
	battle.run.level = 10
	subject = battle.add_boss("winged",lane,false)
	subject.x = short.bounds.end.x + 10.0
	_mouse(Vector2(18,416),Vector2.ONE)
	_cam("fly_start")
	var health := short.health
	var hp := tall.health
	var at := -1.0
	var stopped := INF
	var flight_read := {}
	var hold_read := {}
	while battle.now < 18500.0:
		await _sample()
		_expect(short.health==health and short.hit_until<=0,"ordinary nut stays untouched")
		var sprite := _showing()
		if subject.blocked == tall:
			if at < 0:
				at = battle.now
				stopped = subject.x
				_cam("held")
				await _image("real-hold")
			if sprite: hold_read[sprite.texture] = true
			_expect(subject.x==stopped and subject.attacking,"hovering in place eating the air barrier")
		elif sprite and at < 0:
			flight_read[sprite.texture] = true
			_expect(not subject.attacking and not is_finite(subject.visual_bite_at),"ordinary plants cannot trigger attack")
		if tall.health < hp:
			hp = tall.health
			_expect(subject.visual_bite_at == battle.now and game.art.peeks[subject.get_instance_id()].get("bite_pose_at",-INF) == battle.now, "real high barrier attack and cue agree")
			if subject.visual_bite_count == 1:
				_expect(absf(battle.now-at-subject.bite_interval) <= 17.0,"first bite after one full interval")
				_cam("air_bite")
				await _image("real-air-bite")
			if hp <= 0.0:
				_cam("air_cleared")
				break
	_expect(at >= 0 and flight_read.size()>=3 and hold_read.size()>=8,"ordinary plant overflight, whole active wing cycle")
	_expect(not battle.plants.has(tall_cell) and short.health==health,"only high barrier eaten")
	await _frames(54)
	_expect(subject.x < stopped - 4 and not subject.attacking and not subject.blocked, "movement after the actual final bite")
	_cam("fly_after")

func _giant() -> void:
	var target := _plant("wallnut",Vector2i(4,lane))
	var neighbor := _plant("wallnut",Vector2i(3,lane+1))
	if target == null or neighbor == null: return
	battle.hammer_contact.connect(func(_g:MintZombie,_p:MintPlant,did:bool)->void:
		striker_count += int(did))
	subject = battle.add_boss("gargantuar",lane,false)
	subject.x = target.bounds.end.x + 32.0
	_cam("giant_start")
	var started := -1.0
	var struck := -1.0
	var prep := {}
	var recovery := {}
	var start := battle.now
	while battle.now - start < 8300.0:
		await _sample()
		var sprite := _showing()
		if not sprite: continue
		if subject.action_at >= 0 and started < 0.0:
			started = subject.action_at
			_cam("giant_wind")
			await _image("windup")
		if started >= 0 and target.health > 0.0:
			var toe: float = game.art.peeks[subject.get_instance_id()].giant_toe
			_expect(absf(toe-game.projection.point(target.bounds.get_center()).x-33.0)<1.0,"toe stays at plant edge")
			prep[sprite.texture] = true
			_expect(striker_count==0,"windup moves arms but does not strike early")
		if target.health <= 0.0 and struck < 0.0:
			struck = battle.now
			_expect(striker_count==1 and sprite.texture==HammerArt.pose(HammerArt.Cue.CONTACT).texture,
				"original planted hammer cel at the only real contact")
			_expect(absf(struck-started-float(battle.t.GARGANTUAR_HAMMER_TIME))<=17.0,"original hammer deadline")
			_cam("giant_hit")
			await _image("real-impact")
		if struck>=0.0:
			recovery[sprite.texture] = true
			if battle.now-struck>1100.0: break
	_expect(prep.size()>=4 and recovery.size()>=3 and struck>0.0,"held hammer moves through separate whole arm poses in and out")
	_expect(neighbor.health==neighbor.max_health and not is_finite(subject.visual_bite_at),"neighbor unharmed and giant does not fake bite")
	_cam("giant_end")

func _scribe() -> void:
	var first := _plant("wallnut",Vector2i(5,lane))
	var other := _plant("sunflower",Vector2i(3,lane))
	var safe := _plant("sunflower",Vector2i(4,lane-1))
	if first==null or other==null or safe==null: return
	subject=battle.add_boss("writer",lane,false)
	subject.x=first.bounds.end.x + 13.0
	_cam("script_start")
	var wrote := -1.0
	var erased := -1.0
	var ink := {}
	var outside_hp := safe.health
	var beginning := battle.now
	while battle.now-beginning<5300.0:
		await _sample()
		if subject.action_at>=0 and wrote<0:
			wrote=subject.action_at
			_expect(subject.action_row==lane and subject.action_col==-1,"actual first row edit")
		var sprite := _showing()
		if sprite and sprite.texture is AtlasTexture and sprite.texture.atlas==WriterArt.ATLAS:
			ink[sprite.texture] = true
		if erased<0 and first.health<=0.0:
			erased=battle.now
			_expect(other.health<=0.0 and safe.health==outside_hp and not is_finite(subject.visual_bite_at),
				"one real writer edit takes the row and does not bite or affect other rows")
			_expect(absf(erased-wrote-float(battle.t.WRITER_WRITE_TIME+float(battle.t.WRITER_INK_TIME)))<=17.0,
				"nib pose reaches the real commit deadline")
			_cam("script_erase")
			await _image("real-ink")
		if erased>=0 and subject.targetable() and subject.x<first.bounds.end.x-8.0: break
	_expect(ink.size()>=12 and erased>=0.0 and subject.targetable(),"complete full-arm writing and actual return to walk")
	_cam("script_end")

func _fuse() -> void:
	var p := _plant("wallnut",Vector2i(4,lane))
	var safe := _plant("wallnut",Vector2i(3,lane+1))
	if p==null or safe==null: return
	subject=battle.add_zombie(lane,"exploder",false)
	subject.x=p.bounds.end.x+115.0
	_cam("fuse_approach")
	var exploded := -1.0
	var motion := {}
	var beginning := battle.now
	while battle.now-beginning<6200.0:
		await _sample()
		var sprite := _showing()
		_expect(not subject.attacking and subject.action_at < 0.0 and subject.visual_bite_count == 0, "no feeding phase or waiting fuse")
		if subject.life > 0.0:
			if sprite and sprite.texture: motion[sprite.texture]=true
			_expect(not subject.bounds(battle.lawn).intersects(p.bounds), "never sits inside target before detonation")
		else:
			exploded=battle.now
			_expect(p.health<=0.0 and safe.health==safe.max_health and not is_finite(subject.visual_bite_at),
				"only the real scripted explosion damages its cell")
			_expect(absf(subject.x-p.bounds.end.x)<=2.0, "right on the first contact")
			_cam("fuse_burst")
			await _frames(5)
			await _image("real-burst")
			break
	_expect(exploded>0 and motion.size()>=3,"runs directly to explosion")
	await _frames(52)
	_cam("fuse_end")
