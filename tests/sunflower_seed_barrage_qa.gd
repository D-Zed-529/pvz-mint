extends SceneTree

const BARRAGE := "sunflower_seed_barrage"
const Wisdom := preload("res://scripts/campaign/wisdom.gd")
const Canopy := preload("res://scripts/ui/growth_canopy_sprays.gd")
const BADGE := "res://assets/ui/passive_badges/sunflower_seed_barrage.png"
const SEED := "res://assets/effects/sunflower_seed_projectile.png"
var catalog := MintCatalog.from_baseline()
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", label)

func field(rarity := "", level := 1, elite := "") -> MintBattle:
	var r := MintRun.new(catalog, 51)
	r.level = level
	if rarity != "": r.passives[BARRAGE] = rarity
	var w := MintBattle.new(r, elite)
	w.waves.next_regular_ms = 100000.0
	w.next_sky = 100000.0
	w.events = null
	return w

func actor(w: MintBattle, cell: Vector2i) -> MintZombie:
	var z := w.add_zombie(cell.y, "normal")
	z.x = w.lawn.cell_rect(cell).get_center().x - z.width * 0.5
	z.max_life = 500.0
	z.life = z.max_life
	z.speed = 0.0
	return z

func check_tiers() -> void:
	var base := field()
	var vanilla := base.add_plant("sunflower", Vector2i(2,2))
	actor(base, Vector2i(7,2))
	MintPlantActions.update(vanilla, base, 0.0)
	check(base.projectiles.is_empty() and vanilla.ready_at == 3000.0, "unmodified sunflower unchanged")
	var interval := float(catalog.tuning.PLANT_ATTACK_INTERVAL) / 3.0
	for i in catalog.rarities.size():
		var rarity: String = catalog.rarities[i]
		var w := field(rarity)
		var p := w.add_plant("sunflower", Vector2i(2,2))
		var victim := actor(w, Vector2i(7,2))
		var other := actor(w, Vector2i(7,1))
		var behind := actor(w, Vector2i(0,2))
		MintPlantActions.update(p, w, 0.0)
		check(w.projectiles.size() == 1, rarity + ": one seed per fire")
		if w.projectiles.is_empty(): continue
		var first := w.projectiles[0]
		var expected := float(catalog.tuning.BULLET_DAMAGE) * 0.2 * float(i + 1)
		check(first.type == "sunflower_seed" and first.heading == 1 and first.row == p.cell.y and first.source_plant == p and is_equal_approx(first.amount, expected) and first.pierce == 0, rarity + ": base projectile")
		w.now = interval - 0.1
		MintPlantActions.update(p, w, 0.0)
		check(w.projectiles.size() == 1, rarity + ": no premature firing")
		w.now = interval
		MintPlantActions.update(p, w, 0.0)
		check(w.projectiles.size() == 2, rarity + ": shot at exactly 1/3 base interval")
		w.projectiles.resize(1)
		w._update_projectiles(1.6)
		check(is_equal_approx(victim.life, 500.0 - expected) and other.life == 500.0 and behind.life == 500.0, rarity + ": actual one-lane front hit, no damage to other or rear")
		check(w.projectiles.is_empty(), rarity + ": nonpiercing")
		check(w.sunflower_rate() == 0.75 and p.ready_at == 4000.0, rarity + ": 75% rate and first sun at 4s")
		w.zombies.clear()
		w.now = 3999.0
		MintPlantActions.update(p,w,0.0)
		check(w.suns.is_empty(),rarity + ": no early sun")
		w.now = 4000.0
		MintPlantActions.update(p,w,0.0)
		check(w.suns.size() == 1 and w.suns[0].value == 25 and is_equal_approx(p.ready_at, 4000.0 + 10000.0 / 0.75),rarity + ": 75% frequency, normal-sized sun")
		w.now = p.ready_at
		MintPlantActions.update(p,w,0.0)
		check(w.suns.size() == 2 and is_equal_approx(p.ready_at - w.now, 10000.0 / 0.75),rarity + ": next interval")
		print(rarity, " seed=", expected, " interval=", interval, " first sun=4000 subsequent=13333.33")
	var w := field("white")
	var p := w.add_plant("sunflower",Vector2i(2,2))
	actor(w,Vector2i(0,2))
	actor(w,Vector2i(7,1))
	MintPlantActions.update(p,w,0.0)
	check(w.projectiles.is_empty(),"no rear or neighboring target trigger")
	w = field("gold")
	w.run.passives["twin_sunflower"] = "gold"
	w.run.passives["sun_blessing"] = "gold"
	w.run.passives["double_pea"] = "blue"
	w.run.passives["fire_pea"] = "gold"
	w.run.passives["gatling_pea"] = "gold"
	p = w.add_plant("sunflower",Vector2i(2,2))
	actor(w,Vector2i(7,2))
	MintPlantActions.update(p,w,0.0)
	check(w.projectiles.size()==1 and w.projectiles[0].element=="normal" and w.projectiles[0].amount==16,"twin and pea-only passives do not multiply seeds")
	w.now=4000.0
	MintPlantActions.update(p,w,0.0)
	check(w.suns.size()==2 and is_equal_approx(p.ready_at,4000.0+8000.0/0.75) and p.art=="sunflower_twin","twin two suns; flat interval reduction before rate modifier")
	w = field("blue",25,"overcast")
	p = w.add_plant("sunflower",Vector2i(2,2))
	check(w.sunflower_rate()==0.25 and p.ready_at==12000.0,"overcast and barrage leave 25% production")
	for i in 719: w.advance(1.0/60.0)
	check(w.suns.is_empty(),"overcast first drop is not early")
	w.advance(1.0/60.0)
	check(w.suns.size()==1 and p.ready_at==52000.0,"overcast first at 12s, next 40s later")
	w.run.level=30
	var endless := MintBattle.new(w.run,"",false,true)
	check(endless.sunflower_rate()==0.25 and endless.add_plant("sunflower",Vector2i.ZERO).ready_at==12000.0,"endless retains production")

func check_wisdom() -> void:
	var r := MintRun.new(catalog, 51)
	r.plant_loadout=["sunflower"]
	r.apply_wisdom({})
	check(r.can_offer_passive(BARRAGE,"white") and r.can_offer_passive(BARRAGE,"blue") and r.can_offer_passive(BARRAGE,"purple") and r.can_offer_passive(BARRAGE,"gold"),"all four tiers eligible without any tree unlock")
	check(r.acquire_passive(BARRAGE,"white") and r.acquire_passive(BARRAGE,"gold"),"ordinary gold upgrade works")
	r.passives.clear()
	r.plant_loadout=["peashooter"]
	check(not r.can_offer_passive(BARRAGE,"white") and not r.can_offer_passive(BARRAGE,"gold"),"sunflower loadout restriction")
	var leaf_index := Wisdom.nodes().find_custom(func(n:Dictionary)->bool:return n.id==BARRAGE)
	check(leaf_index<0 and not Wisdom.requires_upgrade(BARRAGE,"gold") and Canopy.contours().size()==Wisdom.nodes().size(),"multi-rarity ability has no paid tree leaf")

func check_scenes() -> void:
	var materials=load("res://scripts/ui/materials.gd")
	var regular:Texture2D=materials.emblem("passive",BARRAGE)
	var compact:Texture2D=materials.compact_emblem("passive",BARRAGE)
	check(regular!=null and regular.resource_path==BADGE and compact==regular and regular.get_size()==Vector2(256,256),"approved badge, regular/compact")
	var w:=field("gold")
	var r:=w.run
	var reward:=MintReward.new(r,false,false,[{"id":BARRAGE,"rarity":"gold"}])
	var card_view=load("res://scenes/reward.tscn").instantiate()
	card_view.state=reward
	root.add_child(card_view)
	await process_frame
	check(card_view.cards.size()==1 and card_view.cards[0].portrait.texture.resource_path==BADGE,"real reward uses approved PNG")
	card_view.queue_free()
	await process_frame
	var view=load("res://scenes/battle.tscn").instantiate()
	view.state=w
	view.paused=true
	root.add_child(view)
	await process_frame
	var p:=w.add_plant("sunflower",Vector2i(2,2))
	var pea:=w.add_plant("peashooter",Vector2i(2,1))
	actor(w,Vector2i(7,2))
	actor(w,Vector2i(7,1))
	MintPlantActions.update(p,w,0.0)
	MintPlantActions.update(pea,w,0.0)
	w.now=100.0
	view.art.update_views(0.016)
	check(w.projectiles.size()==2,"real field one seed and one pea")
	if w.projectiles.size()==2:
		var seed:=w.projectiles[0]
		var normal:=w.projectiles[1]
		var seed_view:Dictionary=view.art.peeks[seed.get_instance_id()]
		var pea_view:Dictionary=view.art.peeks[normal.get_instance_id()]
		var a:Sprite2D=seed_view.sprite
		var b:Sprite2D=pea_view.sprite
		var al:=a.texture.get_size()*a.scale
		var bl:=b.texture.get_size()*b.scale
		check(a.texture is AtlasTexture and a.texture.atlas.resource_path==SEED,"seed actual flight art uses approved PNG")
		check(is_equal_approx(al.x,25.0) and al.x<bl.x and al.y<bl.y,"seed 25px, shorter and narrower than pea")
		print("actual view sizes: seed ",al," pea ",bl)
		var restore:=MintCheckpoint.restore(catalog,MintCheckpoint.pack(w))
		var saved:MintBattle=restore.battle
		check(saved.projectiles.size()==2 and saved.projectiles[0].type=="sunflower_seed" and saved.projectiles[0].source_plant==saved.plants[p.cell] and saved.plants[p.cell].last_shot==p.last_shot,"save restores seed type, source, timer")
	w._update_projectiles(1.6)
	view.art.update_views(0.016)
	await process_frame
	check(view.art.projectile_fx.bursts.any(func(burst:Dictionary)->bool:return burst.art=="sunflower_seed"),"seed hit effect route")
	view.queue_free()
	await process_frame

func _run() -> void:
	var base:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	var temp:=OS.get_environment("TEMP").replace("\\","/").simplify_path()
	var data:=ProjectSettings.globalize_path("user://").replace("\\","/").simplify_path().trim_suffix("/")
	if base.get_base_dir()!=temp or not base.get_file().begins_with("MintSunflowerSeed-") or data!=base.path_join("PVZ Mint Godot"):
		printerr("FAIL: isolated profile required")
		quit(1)
		return
	check_tiers()
	check_wisdom()
	await check_scenes()
	if failures==0: print("PASS sunflower barrage tiers, targets, cadence, additive sun rates, twin, wisdom, actual art and checkpoint")
	quit(1 if failures else 0)
