extends SceneTree

const ID := "plant_immortality"
const CELL := Vector2i(4, 2)
var failures := 0

func _initialize() -> void:
	call_deferred("_test")

func _expect(ok: bool, label: String) -> void:
	if ok: return
	failures += 1
	printerr("FAIL: ", label)

func _battle(c: MintCatalog, buffs: Dictionary) -> MintBattle:
	var run := MintRun.new(c, 734)
	run.plant_loadout = c.tuning.DEFAULT_PLANT_LOADOUT.duplicate()
	run.passives = buffs.duplicate()
	var b := MintBattle.new(run)
	b.sun = 500
	b.waves.next_regular_ms = 100000.0
	b.next_sky = 100000.0
	return b

func _revivals(b: MintBattle) -> Array:
	var list := []
	b.plant_revived.connect(func(p: MintPlant) -> void: list.append(p))
	return list

func _eater(b: MintBattle,p: MintPlant) -> MintZombie:
	var z := b.add_zombie(p.cell.y,"normal",false)
	z.x = p.bounds.end.x - 1.0
	z.life = 10000.0
	z.max_life = 10000.0
	z.speed = 0.0
	z.last_bite = b.now - z.bite_interval
	return z

func _test() -> void:
	var c := MintCatalog.from_baseline()
	var criteria := _battle(c,{}).run
	criteria.wisdom_enabled = true
	_expect(c.passives[ID].rarities == ["purple","gold"] and criteria.wisdom_can_draw(ID,"purple") and criteria.wisdom_can_draw(ID,"gold"), "both tiers natural, no new wisdom leaf")
	_expect(criteria.can_offer_passive(ID,"purple") and criteria.can_offer_passive(ID,"gold"), "both tier offer eligibility")
	for quality in ["purple","gold"]:
		var b := _battle(c,{ID:quality,"master_gardener":"gold"})
		var revivals := _revivals(b)
		_expect(b.plant_seed("peashooter",CELL),"paid seed "+quality)
		var p: MintPlant = b.plants[CELL]
		var old_max := p.max_health
		var old_base := p.base_health
		var old_fixed := p.health_base_amount
		var old_born := p.born
		var old_sun := b.sun
		var old_cd: float = b.cooldowns["peashooter"]
		p.health = 1.0
		p.kill_attack_speed = 0.42
		var z := _eater(b,p)
		b.advance(0.001)
		var ratio := float(b.run.passive_value(ID))
		_expect(b.plants.get(CELL)==p and p.immortality_used and revivals==[p], "same instance revived on actual lethal bite "+quality)
		_expect(p.max_health == old_max*ratio and p.health==p.max_health and p.base_health==old_base*ratio and p.health_base_amount==old_fixed*ratio, "revival full HP from pre-death actual maximum "+quality)
		_expect(p.born==old_born and p.kill_attack_speed==0.42 and b.sun==old_sun and b.cooldowns["peashooter"]==old_cd and b.plants_planted==1, "no new card/cost/plant/event or instance resets "+quality)
		_expect(z.visual_bite_count==1,"actual enemy bite "+quality)
		# Persist both the one-use mark and the scaled bases. A second enemy death
		# after reloading must remove, not recreate, the plant.
		var packed := MintCheckpoint.pack(b)
		var w: MintBattle = MintCheckpoint.restore(c, packed).battle
		var copy: MintPlant = w.plants[CELL]
		var after := _revivals(w)
		_expect(copy.immortality_used and copy.max_health==p.max_health and copy.base_health==p.base_health, "saved one-revival flag and cap "+quality)
		copy.destroy_by_enemy(w.now)
		w.advance(0.001)
		_expect(not w.plants.has(CELL) and after.is_empty(), "no second revival after loading "+quality)
		# Old checkpoints lack the added properties. Living original plants
		# must remain eligible for their first resurrection.
		packed.battle.plants[0].erase("immortality_used")
		packed.battle.plants[0].erase("enemy_death")
		var old: MintBattle = MintCheckpoint.restore(c,packed).battle
		_expect(not old.plants[CELL].immortality_used, "old save defaults "+quality)
	# No passive and shovel exclusion.
	var plain := _battle(c,{})
	var plain_p := plain.add_plant("peashooter",CELL)
	plain_p.destroy_by_enemy(plain.now)
	plain.advance(0.001)
	_expect(not plain.plants.has(CELL), "no passive means normal death")
	var shoveled := _battle(c,{ID:"gold"})
	var sp := shoveled.add_plant("sunflower",CELL)
	var shovel_revives := _revivals(shoveled)
	_expect(shoveled.shovel(sp.bounds.get_center()), "normal shovel")
	shoveled.advance(0.001)
	_expect(not shoveled.plants.has(CELL) and shovel_revives.is_empty(), "shovel never revives")
	# Both ordinary and reusable variants are excluded at the original seed
	# classification. Test lethal enemy destruction before their next use.
	var variants := {"cherry_bomb":"second_blast","jalapeno":"calm_jalapeno","squash":"homing_squash","potato_mine":"potato_regrowth"}
	for id: String in variants:
		for equipped in [false,true]:
			var buffs := {ID:"gold"}
			if equipped: buffs[variants[id]] = c.passives[variants[id]].rarities[0]
			var w := _battle(c,buffs)
			var p := w.add_plant(id,CELL)
			var r := _revivals(w)
			p.destroy_by_enemy(w.now)
			w.advance(0.001)
			_expect(not w.plants.has(CELL) and r.is_empty(), "excluded seed identity "+id+" variant "+str(equipped))
	# Active disposal is unchanged, including ordinary cherry and jalapeno.
	for id in ["cherry_bomb","jalapeno"]:
		var w := _battle(c,{ID:"gold"})
		var r := _revivals(w)
		w.add_plant(id,CELL)
		w.advance(0.001)
		_expect(not w.plants.has(CELL) and r.is_empty(), "self-consuming plant does not revive "+id)
	# Ordinary old nonconsuming plant identities can revive.
	for id in ["sunflower","wallnut","chomper","starfruit","corn_thrower","watermelon","garlic",MintPlant.AIR_BARRIER_KIND]:
		var w := _battle(c,{ID:"purple"})
		var p := w.add_plant(id,CELL)
		var hp := p.max_health
		p.destroy_by_enemy(w.now)
		w.advance(0.001)
		_expect(w.plants.get(CELL)==p and p.health==hp*.5, "nonconsuming plant revives "+id)
	# Last bequest follows both genuine deaths, not the intervening revival.
	var sw := _battle(c,{ID:"purple","last_bequest":"purple"})
	var sunflower := sw.add_plant("sunflower",CELL)
	sunflower.destroy_by_enemy(sw.now)
	sw.advance(0.001)
	_expect(sw.suns.size()==1 and sw.suns[0].value==25 and sw.plants.has(CELL),"first true death triggers bequest")
	sunflower.destroy_by_enemy(sw.now)
	sw.advance(0.001)
	_expect(sw.suns.size()==2 and not sw.plants.has(CELL),"final death triggers bequest once again")
	var nw := _battle(c,{ID:"purple","explosive_wallnut":"gold","thorn_nut":"gold"})
	var nut := nw.add_plant("wallnut",CELL)
	var target := _eater(nw,nut)
	target.last_bite = 100000.0
	var blast := []
	nw.plant_impact.connect(func(kind:String,_p:MintPlant,_at:Vector2,areas:Array[Rect2],_duration:float)->void:
		if kind=="nut_blast": blast.append(areas))
	var damage := float(nw.t.ZOMBIE_MAX_HEALTH * nw.t.CHERRY_BOMB_DAMAGE_MULTIPLIER)
	nut.destroy_by_enemy(nw.now)
	nw.advance(0.001)
	_expect(blast.size()==1 and nw.plants.has(CELL) and target.life==10000.0-damage,"first wallnut death and normal explosion")
	nut.destroy_by_enemy(nw.now)
	nw.advance(0.001)
	_expect(blast.size()==2 and not nw.plants.has(CELL) and target.life==10000.0-2.0*damage,"second death only one final explosion")
	# Dynamic five-flora HP returns to its reduced base after losing species;
	# it can never jump to the original unreduced cap.
	var sy := _battle(c,{ID:"purple","five_flora":"gold"})
	var p5 := sy.add_plant("peashooter",CELL)
	for i in 4:
		sy.add_plant(["wallnut","sunflower","corn_thrower","starfruit"][i],Vector2i(i,0))
	sy.advance(0.001)
	var pre := p5.max_health
	p5.destroy_by_enemy(sy.now)
	sy.advance(0.001)
	_expect(p5.health==pre*.5 and p5.max_health==pre*.5,"exact conditional cap at death")
	var other: MintPlant = sy.plants[Vector2i(0,0)]
	sy.shovel(other.bounds.get_center())
	sy.advance(0.001)
	_expect(p5.max_health==p5.base_health and p5.max_health<pre*.5,"conditional loss maintains scaled base")
	# Writer prelude commits to the same real plant, triggering resurrection.
	var wh := _battle(c,{ID:"gold"})
	var writer_plant := wh.add_plant("peashooter",CELL)
	wh.run.level=10
	wh.next_writer_prelude=15000.0
	wh.writer_prelude = {"at":0.0,"row":CELL.y,"col":CELL.x,"born":writer_plant.born,"committed":false}
	wh.now=float(wh.t.WRITER_WRITE_TIME)+float(wh.t.WRITER_INK_TIME)-1.0
	wh.advance(0.001)
	_expect(writer_plant.immortality_used and wh.plants.get(CELL)==writer_plant and wh.writer_prelude.committed,"writer prelude actual death revives")
	# Actual view: gray plants share no mutable renderer material with their
	# unchanged colorful neighbor, and the light cue expires on the real clock.
	var visual := _battle(c,{ID:"purple","ice_pea":"gold"})
	var grey := visual.add_plant("peashooter",CELL)
	var colored := visual.add_plant("peashooter",CELL+Vector2i.LEFT)
	var wall := visual.add_plant("wallnut",CELL+Vector2i.UP)
	var view = load("res://scenes/battle.tscn").instantiate()
	view.state = visual
	view.paused = true
	root.add_child(view)
	view.art.update_views(0.016)
	grey.destroy_by_enemy(visual.now)
	wall.destroy_by_enemy(visual.now)
	visual.advance(0.001)
	view.art.update_views(0.016)
	var peeks: Dictionary = view.art.peeks
	for grey_plant in [grey,wall]:
		var mat: ShaderMaterial = peeks[grey_plant.get_instance_id()].sprite.material
		_expect(mat != null and mat.get_shader_parameter("immortal_gray") == 1.0, "actual desaturation material for "+grey_plant.id)
		_expect(view.art.plant_lifecycle.active[grey_plant.cell].kind=="revived","light cue attached to actual revive")
	var normal: ShaderMaterial = peeks[colored.get_instance_id()].sprite.material
	_expect(normal.get_shader_parameter("immortal_gray") in [null, 0.0],"normal neighbor still colorful")
	visual.advance(0.80)
	view.art.update_views(0.016)
	_expect(view.art.plant_lifecycle.active.is_empty() and grey.immortality_used and wall.immortality_used,"light expires, permanent silver remains")
	view.queue_free()
	await process_frame
	await preload("res://tests/scene_cleanup.gd").finish(self)
	if failures==0: print("PASS plant_immortality: tiers, health cap, paid planting, original exclusions, shovel, death effects, checkpoint/old save, conditional HP, writer, actual material and light")
	quit(failures)
