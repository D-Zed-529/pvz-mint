extends SceneTree
## True Boss identity versus ordinary, elite and entourage enemies.
const TIERS := ["white","blue","purple","gold"]
const MULTS := [1.10,1.20,1.30,1.50]
const BOSSES := ["gargantuar","dancer","winged","miner","writer"]
var c := MintCatalog.from_baseline()
var failures:=0

func _initialize() -> void:
	call_deferred("_run")

func ck(ok:bool,label:String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL: ",label)

func field(rank:String,level:=10,elite:="",boss_kind:="gargantuar",extra:Dictionary={}) -> MintBattle:
	var r:=MintRun.new(c,512)
	r.level=level
	r.boss_order=[boss_kind,"dancer","writer"]
	r.passives=extra.duplicate()
	if rank!="": r.passives.boss_hunter=rank
	var w:=MintBattle.new(r,elite)
	w.events=null
	w.waves.next_regular_ms=100000.0
	w.next_sky=100000.0
	w.next_airdrop=100000.0
	return w

func sturdy(z:MintZombie,hp:=10000.0) -> void:
	z.max_life=hp
	z.life=hp

func check_identities() -> void:
	for i in TIERS.size():
		var rarity:String=TIERS[i]
		var factor:float=MULTS[i]
		ck(is_equal_approx(1.0+float(c.value(c.passives.boss_hunter,rarity)),factor),rarity+" original rarity value")
		var w:=field(rarity)
		for kind:String in ["normal","conehead","buckethead","football","imp","pole_vault","exploder","newspaper","worker_normal"]:
			var z:=w.add_zombie(2,kind,false)
			if z.worker: z.mining="surface"
			var hp:=z.life
			ck(not z.boss and w.hit(z,20.0,"pea") and is_equal_approx(hp-z.life,20.0),rarity+" ordinary at Boss stage "+kind)
		for level:int in [5,15,25]:
			var elite:=field(rarity,level,"dog_pack")
			elite._scheduled_zombie(2,"normal" if level==5 else ("conehead" if level==15 else "buckethead"))
			var dog:=elite.zombies.back() as MintZombie
			var hp:=dog.life
			ck(elite.elite_id=="dog_pack" and dog.id=="wild_dog" and not dog.boss and elite.hit(dog,20.0,"pea") and is_equal_approx(hp-dog.life,20.0),rarity+" elite dog stage "+str(level))
		for kind:String in BOSSES:
			var b:=field(rarity,10,"",kind)
			var z:=b.add_boss(kind,2,false)
			ck(z.id==kind and z.boss,rarity+" actual Boss identity "+kind)
			if kind=="miner":
				var initial:=z.life
				ck(not b.hit(z,20.0,"pea") and z.life==initial,"hidden miner retains immunity")
				z.mining="surface"
			elif kind=="writer":
				var initial:=z.life
				z.action_at=0.0
				ck(not b.hit(z,20.0,"pea") and z.life==initial,"writing retains immunity")
				z.action_at=-1.0
			var hp:=z.life
			ck(b.hit(z,20.0,"pea") and is_equal_approx(hp-z.life,20.0*factor),rarity+" true Boss +bonus "+kind)
			if kind=="dancer":
				for backing:MintZombie in z.followers.values():
					var before:=backing.life
					ck(backing.id=="backup_dancer" and backing.boss and b.hit(backing,20.0,"pea") and is_equal_approx(before-backing.life,20.0),rarity+" summoned entourage resistance flag unchanged, no Boss Hunter bonus")
				var random_backer:=b.add_zombie(2,"backup_dancer",false)
				sturdy(random_backer)
				ck(not random_backer.boss and b.hit(random_backer,20.0,"pea") and is_equal_approx(random_backer.life,9980.0),"other backup dancer also unaffected")
				var restored:=MintCheckpoint.restore(c,MintCheckpoint.pack(b))
				var loaded:MintBattle=restored.battle
				var lead:=loaded.zombies.filter(func(a:MintZombie)->bool:return a.id=="dancer")[0] as MintZombie
				var companion:=lead.followers.values()[0] as MintZombie
				var start_hp:=lead.life
				var companion_hp:=companion.life
				ck(companion.boss and loaded.hit(lead,20.0,"pea") and loaded.hit(companion,20.0,"pea") and is_equal_approx(start_hp-lead.life,20.0*factor) and is_equal_approx(companion_hp-companion.life,20.0),"save round-trip keeps true Boss and entourage separate")
		print(rarity,": ",int(roundf((factor-1.0)*100.0)),"% only actual Boss for 5 types, no regular/elite/entourage bonus")

func projectile_damage(rank:String,plant_id:String,kind:String) -> float:
	var w:=field(rank,10,"","winged",{"sunflower_seed_barrage":"gold"})
	var p:=w.add_plant(plant_id,Vector2i(1,2))
	var z:=w.add_boss("winged",2,false) if kind=="winged" else w.add_zombie(2,"normal",false)
	sturdy(z)
	z.x=w.lawn.cell_rect(Vector2i(7,2)).get_center().x-z.width*0.5
	MintPlantActions.update(p,w,0.0)
	ck(w.projectiles.size()==1 and w.projectiles[0].source_plant==p,rank+" actual projectile from "+plant_id)
	w._update_projectiles(1.7)
	return z.max_life-z.life

func check_projectiles() -> void:
	for i in TIERS.size():
		var rarity:String=TIERS[i]
		var factor:float=MULTS[i]
		for plant_id:String in ["peashooter","sunflower"]:
			var base:=20.0 if plant_id=="peashooter" else 16.0
			ck(is_equal_approx(projectile_damage(rarity,plant_id,"normal"),base),rarity+" actual "+plant_id+" ordinary target")
			ck(is_equal_approx(projectile_damage(rarity,plant_id,"winged"),base*factor),rarity+" actual "+plant_id+" flying Boss")
		var w:=field(rarity)
		var cell:=Vector2i(4,2)
		var cherry:=w.add_plant("cherry_bomb",cell)
		var common:=w.add_zombie(2,"normal",false)
		var boss_actor:=w.add_boss("gargantuar",3,false)
		for z:MintZombie in [common,boss_actor]:
			sturdy(z)
			z.x=w.lawn.cell_rect(cell).get_center().x-z.width*0.5
		var blast:=float(w.t.ZOMBIE_MAX_HEALTH*w.t.CHERRY_BOMB_DAMAGE_MULTIPLIER)
		MintPlantActions.update(cherry,w,0.0)
		ck(cherry.health<=0 and is_equal_approx(common.max_life-common.life,blast) and is_equal_approx(boss_actor.max_life-boss_actor.life,blast*factor),rarity+" genuine cherry blast same area normal vs Boss")

func check_sources() -> void:
	var w:=field("gold")
	var normal:=w.add_zombie(2,"normal",false)
	var boss_actor:=w.add_boss("gargantuar",3,false)
	sturdy(normal)
	sturdy(boss_actor)
	for reason:String in ["pea","corn","watermelon","popcorn","plant","squash","cherry_bomb","potato_mine","jalapeno","melon_meteor","spikeweed"]:
		var x:=normal.life
		var y:=boss_actor.life
		ck(w.hit(normal,20.0,reason) and w.hit(boss_actor,20.0,reason) and is_equal_approx(x-normal.life,20.0) and is_equal_approx(y-boss_actor.life,30.0),"unchanged original source coverage: "+reason)
	for reason:String in ["pea_fire","thorn","shovel","friendly_explosion"]:
		var x:=normal.life
		var y:=boss_actor.life
		ck(w.hit(normal,20.0,reason) and w.hit(boss_actor,20.0,reason) and is_equal_approx(x-normal.life,20.0) and is_equal_approx(y-boss_actor.life,20.0),"no new source coverage: "+reason)
	sturdy(normal,1000.0)
	sturdy(boss_actor,1000.0)
	w.now=1000.0
	w.burn(normal,1000.0)
	w.burn(boss_actor,1000.0)
	w.now=1500.0
	w._statuses()
	ck(is_equal_approx(normal.life,950.0) and is_equal_approx(boss_actor.life,990.0),"actual burn remains 5% ordinary and 1% Boss, original reason excluded")
	w.run.passives.overtime_refusal="gold"
	w.waves.finished=true
	var x:=normal.life
	var y:=boss_actor.life
	ck(w.hit(normal,20.0,"pea") and w.hit(boss_actor,20.0,"pea") and is_equal_approx(x-normal.life,36.0) and is_equal_approx(y-boss_actor.life,54.0),"overtime common factor independent of actual Boss Hunter factor")
	# A true flying Boss still rejects ground damage: bonus cannot bypass target immunity.
	var winged:=w.add_boss("winged",1,false)
	var before:=winged.life
	ck(not w.hit(winged,20.0,"cherry_bomb") and winged.life==before,"Boss Hunter never bypasses winged source immunity")

func _run() -> void:
	var base:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	var temp:=OS.get_environment("TEMP").replace("\\","/").simplify_path()
	if base.get_base_dir()!=temp or not base.get_file().begins_with("MintBossHunter-"):
		printerr("FAIL: isolated user profile required")
		quit(1)
		return
	check_identities()
	check_projectiles()
	check_sources()
	if failures==0: print("PASS Boss Hunter all four grades, actual five identities, elite/ordinary/entourage exclusion, plant sources, real projectiles/blast/burn and checkpoints")
	quit(1 if failures else 0)
