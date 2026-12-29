extends "res://tests/scroll_trim_qa.gd"
## Isolated title → backyard → real battle. Only a repeatable elite seed and a
## durable Wall-nut are fixtures. No import against the player's save folder.
const Dog := preload("res://scripts/ui/wild_dog_art.gd")

class Probe extends Node:
	signal rendered
	func _process(_delta: float) -> void: rendered.emit()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty(): quit(2); return
	folder = args[0].replace("\\", "/").simplify_path()
	if not OS.get_user_data_dir().replace("\\", "/").simplify_path().begins_with(folder + "/"):
		printerr("Refusing non-isolated save folder")
		quit(2)
		return
	create_timer(45.0).timeout.connect(func() -> void: printerr("Wild dog test timed out"); quit(2))
	root.size = Vector2i(800, 480) if args.has("small") else Vector2i(1200, 720)
	var probe := Probe.new()
	probe.process_priority = 100
	root.add_child(probe)
	if change_scene_to_file("res://scenes/title.tscn") != OK: quit(2); return
	await _frames(30)
	_click(current_scene.get_node("Stack/Continue"))
	await _frames(30)
	for label: String in ["Yard1", "NewCampaign", "Fill", "Start"]:
		var ctrl := _find(label)
		if ctrl == null:
			printerr("Missing game entry control: ", label)
			quit(2)
			return
		_click(ctrl)
		await _frames(31)
	var campaign = current_scene
	_expect(campaign.mode == "game", "real game entry")
	var run: MintRun = campaign.run
	run.level = 5
	for seed: int in range(20):
		run.rng.seed = seed + 40
		if run.elite_for_level() == "dog_pack": break
	run.elite_intro_seen = true
	campaign._new_battle(false)
	await _frames(8)
	var battle: MintBattle = campaign.battle
	var game = campaign.battle_view
	_expect(battle.elite_id == "dog_pack", "repeatable dog pack elite seed")
	battle.next_sky = 60000.0
	battle.waves.next_regular_ms = 60000.0
	battle.no_cooldown = true
	battle.sun = 500
	_click(game.cards["wallnut"])
	_expect(game.selected == "wallnut", "select actual Wall-nut card")
	var cell := Vector2i(5, 2)
	var point: Vector2 = game.projection.point(battle.lawn.cell_rect(cell).get_center())
	_button(point, true)
	_button(point, false)
	var target: MintPlant = battle.plants.get(cell)
	if target == null: printerr("Cannot plant Wall-nut"); quit(2); return
	target.health = 12000.0
	target.max_health = 12000.0
	battle._scheduled_zombie(cell.y, "normal")
	var dog: MintZombie = battle.zombies.back()
	dog.x = target.bounds.end.x + 58.0
	_expect(dog.id == "wild_dog", "spawn replaced by a dog")
	var base_hp := target.health
	var bite_times: Array[float] = []
	var walk_cels: Dictionary = {}
	var windup: Dictionary = {}
	var recover: Dictionary = {}
	var frozen_art := false
	var prefix := "small-" if args.has("small") else "wide-"
	var began := battle.now
	while battle.now - began < 9500.0 and bite_times.size() < 4:
		await probe.rendered
		var seen: Dictionary = game.art.peeks.get(dog.get_instance_id(), {})
		if seen.is_empty() or not seen.has("dog_cel"): continue
		var index := int(seen.dog_cel)
		var sprite: Sprite2D = seen.sprite
		_expect(sprite.texture == Dog.cel(index), "visible sprite contains the current dog cel")
		_expect(is_equal_approx(sprite.scale.x, sprite.scale.y), "no visual stretching on any cel")
		_expect(sprite.visible and is_zero_approx(sprite.rotation), "landed drawing")
		if index < 16: walk_cels[index] = true
		elif index >= 17 and index < Dog.CONTACT_INDEX: windup[index] = true
		elif index > Dog.CONTACT_INDEX: recover[index] = true
		if not frozen_art and walk_cels.size() >= 12 and DisplayServer.get_name() != "headless":
			frozen_art = true
			call_deferred("_shot", prefix + "walk")
		if target.health >= base_hp: continue
		_expect(dog.visual_bite_at == battle.now, "actual bite changes health")
		_expect(seen.get("bite_pose_at", -INF) == battle.now and index == Dog.CONTACT_INDEX,
			"closed jaw visible on the same frame as real damage")
		var planted: Dictionary = game.art.peeks.get(target.get_instance_id(), {})
		_expect(target.hit_until >= battle.now and not planted.is_empty(), "plant flash event is present")
		_expect(is_equal_approx(base_hp - target.health, dog.bite), "damage unchanged by rendering")
		base_hp = target.health
		bite_times.append(battle.now)
		if bite_times.size() == 2 and DisplayServer.get_name() != "headless":
			call_deferred("_shot", prefix + "bite")
	_expect(walk_cels.size() >= 12, "multi-pose grounded trot before contact")
	_expect(windup.size() >= 4 and recover.size() >= 5, "visible windup and recovery cels")
	_expect(bite_times.size() == 4, "four physical bites with cues")
	for i in range(1, bite_times.size()):
		_expect(absf(bite_times[i] - bite_times[i-1] - dog.bite_interval) <= 17.0, "unchanged gameplay interval")
	await probe.rendered
	var seen: Dictionary = game.art.peeks.get(dog.get_instance_id(), {})
	dog.freeze_until = battle.now + 420.0
	if not seen.has("dog_cel"): quit(2); return
	var held_cel := int(seen.dog_cel)
	var before := target.health
	await _frames(14)
	_expect(int(seen.dog_cel) == held_cel and target.health == before, "ice keeps the current pose")
	var saved_time := battle.now
	_key(KEY_ESCAPE)
	await _frames(10)
	_expect(battle.now <= saved_time + 17.1, "pause freezes the game-owned art clock")
	print("wild dog art ", root.size, " walk=", walk_cels.size(), " windup=", windup.size(),
		" recover=", recover.size(), " bites=", bite_times)
	await preload("res://tests/scene_cleanup.gd").finish(self, current_scene)
	quit(1 if errors else 0)
