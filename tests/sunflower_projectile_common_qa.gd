extends SceneTree
## Conditional firing role and actual projectile regression. Isolated profile only.
const BARRAGE := "sunflower_seed_barrage"
const SHARED := ["bloodlust", "last_stand"]
const PURE := ["peashooter", "corn_thrower", "watermelon", "starfruit"]
const DT := 1.0/60.0
var c := MintCatalog.from_baseline()
var failed := 0

func _initialize() -> void:
	call_deferred("_run")

func ck(ok: bool, label: String) -> void:
	if not ok:
		failed += 1
		printerr("FAIL: ",label)

func loadout_run(enabled := false) -> MintRun:
	var r := MintRun.new(c,511)
	r.plant_loadout=["sunflower","wallnut"]
	r.coins=10000
	if enabled: r.passives[BARRAGE]="white"
	return r

func offer(id: String, rank := "white") -> Dictionary:
	return {"kind":"passive","id":id,"rarity":rank,"price":50,"base_price":50}

func offers_id(offers: Array, id: String) -> bool:
	return offers.any(func(a:Dictionary)->bool:return a.id==id)

func only_shop_id(r: MintRun, id: String) -> Dictionary:
	var exclude: Dictionary = {}
	for key: String in c.passives:
		if key==id: continue
		for rank: String in c.passives[key].rarities: exclude[r.item_key(key,rank)]=true
	return r.roll_shop_offer("passive",exclude)

func eligibility() -> void:
	var r:=loadout_run()
	ck(c.projectile_plant_classes.get("sunflower")=="lane_shot" and c.projectile_plant_requirements.get("sunflower")==BARRAGE and not c.is_projectile_plant("sunflower"),"conditional catalog entry, normal sunflower not shooting")
	for id: String in PURE:
		ck(c.is_projectile_plant(id),"normal class unchanged "+id)
	for id: String in SHARED:
		ck(not r.can_offer_passive(id,"white") and only_shop_id(r,id).is_empty() and not offers_id(load("res://scripts/ui/developer_entries.gd").products(r),id),"no offer without trait "+id)
		ck(not offers_id(r.generate_elite_passive_offers(100),id) and not offers_id(r.generate_passive_offers(100,"white"),id),"normal/elite reward excluded "+id)
		var o:=offer(id)
		ck(not r.toggle_shop_lock(o) and not r.buy_offer(o) and r.coins==10000 and not r.shop_purchase_block(o).is_empty(),"stale listing cannot buy or lock "+id)
	ck(r.acquire_passive(BARRAGE,"white") and r.is_projectile_plant("sunflower") and r.has_projectile_loadout(),"acquisition unlocks conditional class")
	for id: String in SHARED:
		var o:=only_shop_id(r,id)
		ck(r.can_offer_passive(id,"white") and not o.is_empty() and o.id==id and offers_id(load("res://scripts/ui/developer_entries.gd").products(r),id),"same trait enables normal shop/developer "+id)
		ck(offers_id(r.generate_elite_passive_offers(100),id) and offers_id(r.generate_passive_offers(100,"white"),id),"normal/elite reward included "+id)
		ck(c.passive_prices[o.rarity][0]<=o.base_price and c.passive_prices[o.rarity][1]>=o.base_price,"same rarity price range "+id)
	for id: String in ["sharpshooter","pea_critical","piercing_pea","pea_pod","charge_shot","supersonic_pea","corn_harvest","star_flow","watermelon_attack_speed","fire_pea","eight_way_star"]:
		ck(not r.can_offer_passive(id,c.passives[id].rarities[0]),"specific plant offers remain restricted "+id)
	ck(c.passives[BARRAGE].description.contains("翼人") and c.passives.last_stand.description.contains(c.passives[BARRAGE].name) and c.passives.bloodlust.description.contains(c.passives[BARRAGE].name),"ability descriptions reflect role")
	ck(load("res://scripts/campaign/boss_briefing.gd").BOSS_TIPS.winged.contains("空投"),"boss forecast describes flight mechanics")
	ck(c.passives[BARRAGE].name in load("res://scripts/ui/seed_looks.gd").tooltip("sunflower",r),"seed-card tooltip displays trait")
	var old_coins:=r.coins
	ck(r.buy_offer(offer("bloodlust")) and r.coins==old_coins-50 and r.has_passive("bloodlust"),"actual shop acquisition and coins")
	r.passives.last_stand="white"
	var reserved:=offer("bloodlust","blue")
	ck(r.toggle_shop_lock(reserved),"reservation with eligible role")
	# Trading the enabling trait out neither deletes held shared buffs nor lets them affect a non-shooting plant.
	var trade:=MintMysteryTrade.new(r,{"rows":[{"left":{"id":BARRAGE,"rarity":"white"},"right":{"id":"sun_collector","rarity":"blue"}}]})
	trade.toggle(0)
	ck(trade.claim() and not r.has_passive(BARRAGE) and r.has_passive("bloodlust") and r.has_passive("last_stand") and not r.has_projectile_loadout(),"mystery exchange leaves shared abilities dormant")
	ck(c.passives[BARRAGE].name not in load("res://scripts/ui/seed_looks.gd").tooltip("sunflower",r),"trait removal refreshes seed tooltip")
	ck(not r.can_offer_passive("bloodlust","blue") and not r.can_offer_passive("last_stand","blue") and not r.buy_offer(reserved),"shared upgrades unavailable after exchange")
	r.generate_shop()
	ck(not r.is_shop_offer_locked(reserved) and not r.toggle_shop_lock(reserved),"lost-role reservations removed and cannot be recreated")
	ck(r.acquire_passive(BARRAGE,"white") and r.has_projectile_loadout() and r.can_offer_passive("bloodlust","blue"),"reattain trait reactivates owned shared abilities")
	for id: String in PURE:
		r.plant_loadout=[id]
		r.passives.erase(BARRAGE)
		ck(r.has_projectile_loadout() and r.can_offer_passive("bloodlust","blue"),"other existing class remains eligible "+id)
	r=loadout_run(true)
	r.passives.trade_genius="gold"
	r.passives.bloodlust="white"
	r.shop_sale_available=true
	ck(r.sell_owned("passive",BARRAGE)>0 and not r.has_projectile_loadout() and r.has_passive("bloodlust"),"ordinary sale also leaves shared dormant")
	var copied:=MintRun.new(c,511)
	copied.load_dict(r.to_dict())
	ck(not copied.has_projectile_loadout() and copied.has_passive("bloodlust"),"restored run recalculates role, no stale cache")

func field(passives:Dictionary, winged := false) -> MintBattle:
	var r:=loadout_run()
	r.passives=passives.duplicate()
	if winged:
		r.level=10
		r.boss_order.assign(["winged","dancer","writer"])
	var w:=MintBattle.new(r)
	w.events=null
	w.next_sky=100000.0
	w.next_airdrop=100000.0
	w.waves.next_regular_ms=100000.0
	w.sun=1000
	return w

func actor(w: MintBattle, cell:Vector2i, kind:="normal", hp:=500.0) -> MintZombie:
	var z:=w.add_boss(kind,cell.y,false) if kind=="winged" else w.add_zombie(cell.y,kind,false)
	z.x=w.lawn.cell_rect(cell).get_center().x-z.width*0.5
	z.life=hp
	z.max_life=hp
	return z

func fires_at(w:MintBattle,p:MintPlant,interval:float,label:String) -> void:
	w.projectiles.clear()
	p.last_shot=1000.0
	w.now=1000.0+interval-0.1
	MintPlantActions.update(p,w,0.0)
	ck(w.projectiles.is_empty(),label+" not early")
	w.now=1000.0+interval+0.1
	MintPlantActions.update(p,w,0.0)
	ck(w.projectiles.size()==1,label+" ready")

func fight() -> void:
	var w:=field({BARRAGE:"gold","bloodlust":"gold","last_stand":"gold"})
	var p:=w.add_plant("sunflower",Vector2i(1,2))
	var other:=w.add_plant("sunflower",Vector2i(1,1))
	var z:=actor(w,Vector2i(7,2),"normal",1.0)
	MintPlantActions.update(p,w,0.0)
	ck(w.projectiles.size()==1 and w.projectiles[0].source_plant==p and w.projectiles[0].amount==16.0,"seeds retain base damage, true source")
	w._update_projectiles(1.7)
	ck(z.life<=0 and is_equal_approx(p.kill_attack_speed,0.04) and other.kill_attack_speed==0.0,"actual seed kill credits only its source")
	w._collect_deaths()
	ck(w.zombies_defeated==1 and w.run.coins==10001,"ordinary kill/coin route")
	actor(w,Vector2i(7,2))
	var base:=float(w.t.PLANT_ATTACK_INTERVAL)/3.0
	fires_at(w,p,base/1.04,"bloodlust +4% on sunflower base")
	w.waves.started_waves.append(1)
	ck(w.last_stand_active() and not w.can_select("sunflower"),"last stand locks valid selected shooter lineup only during final wave")
	fires_at(w,p,base/3.04,"last stand +200% and bloodlust +4% additive to sunflower base")
	var saved:=MintCheckpoint.restore(c,MintCheckpoint.pack(w))
	var restored:MintBattle=saved.battle
	var restored_p:MintPlant=restored.plants[p.cell]
	ck(restored.run.has_projectile_loadout() and is_equal_approx(restored_p.kill_attack_speed,0.04) and restored.projectiles[0].type=="sunflower_seed" and restored.projectiles[0].source_plant==restored_p,"restore recalculates role, preserves kill stack and projectile attribution")
	w.projectiles.clear()
	w.zombies.clear()
	p.kill_attack_speed=4.99
	z=actor(w,Vector2i(7,2),"normal",1.0)
	p.last_shot=-1100.0
	MintPlantActions.update(p,w,0.0)
	w._update_projectiles(1.7)
	ck(z.life<=0 and is_equal_approx(p.kill_attack_speed,5.0),"bloodlust existing 500% cap")
	w.run.passives.erase(BARRAGE)
	w.projectiles.clear()
	w.zombies.clear()
	actor(w,Vector2i(7,2))
	p.last_shot=-1100.0
	w.now=1000.0
	MintPlantActions.update(p,w,0.0)
	ck(w.projectiles.is_empty() and not w.last_stand_active() and w.can_select("sunflower"),"lost trait stops firing despite held last stand and earned stacks")
	p.kill_attack_speed=0.0
	var dummy:=w.zombies[0]
	w.hit(dummy,1000.0,"pea",p)
	ck(p.kill_attack_speed==0.0,"ordinary sunflower cannot receive projectile kill credit")
	w=field({BARRAGE:"gold","last_stand":"gold"})
	w.run.plant_loadout=["wallnut"]
	w.waves.started_waves.append(1)
	ck(not w.last_stand_active() and w.can_select("wallnut"),"trait owned but sunflower not selected and absent from field leaves no shooter")
	p=w.add_plant("sunflower",Vector2i(1,2))
	ck(w.last_stand_active() and not w.can_select("wallnut"),"unselected wild sunflower with trait is a real shooter and last stand then applies")

func winged_and_damage() -> void:
	# Moving airborne boss struck by actual collision, not direct hit injection.
	var w:=field({BARRAGE:"gold"},true)
	var p:=w.add_plant("sunflower",Vector2i(1,2))
	var pilot:=actor(w,Vector2i(7,2),"winged",5000.0)
	var untouched:=actor(w,Vector2i(7,1),"winged",5000.0)
	var contacts:Array[String]=[]
	w.projectile_contact.connect(func(kind:String,_element:String,_at:Vector2,_flight:Vector2,_small:bool)->void: contacts.append(kind))
	var x0:=pilot.x
	for i in 180: w.advance(DT)
	ck(pilot.x<x0 and pilot.life<5000.0 and untouched.life==5000.0 and "sunflower_seed" in contacts,"moving winged boss actually hit by seeds in same row only")
	print("winged collision delta: ",5000.0-pilot.life," hit cues: ",contacts.size())
	var negative:=field({"bloodlust":"gold","last_stand":"gold"},true)
	negative.add_plant("sunflower",Vector2i(1,2))
	var unhit:=actor(negative,Vector2i(7,2),"winged",5000.0)
	for i in 180: negative.advance(DT)
	ck(unhit.life==5000.0 and negative.projectiles.is_empty(),"normal sunflower cannot hit winged without trait")
	w=field({BARRAGE:"white"})
	p=w.add_plant("sunflower",Vector2i(1,2))
	var dropping:=actor(w,Vector2i(7,2))
	dropping.airdrop_until=1000.0
	MintPlantActions.update(p,w,0.0)
	ck(w.projectiles.is_empty(),"airdrop animation retains existing targetability rules")
	dropping.airdrop_until=-1.0
	MintPlantActions.update(p,w,0.0)
	ck(w.projectiles.size()==1,"landed airdrop target recognized")
	w=field({BARRAGE:"gold","five_flora":"white","boss_hunter":"gold","overtime_refusal":"gold"},true)
	p=w.add_plant("sunflower",Vector2i(1,2))
	for i in 4: w.add_plant(["wallnut","squash","potato_mine","jalapeno"][i],Vector2i(i,0))
	w._plant_synergy()
	ck(is_equal_approx(p.max_health,375.0) and is_equal_approx(p.damage_multiplier,1.25),"five flower common HP and damage modifier")
	pilot=actor(w,Vector2i(7,2),"winged",500.0)
	w.waves.finished=true
	MintPlantActions.update(p,w,0.0)
	ck(w.projectiles.size()==1 and is_equal_approx(w.projectiles[0].amount,20.0),"seed inherits five flower 16*1.25 exactly once")
	w._update_projectiles(1.7)
	ck(is_equal_approx(500.0-pilot.life,20.0*1.5*1.8),"existing shared boss hunter and overtime damage applied once to winged")
	# A seed that kills a status-marked zombie goes through ordinary kill effects.
	w=field({BARRAGE:"gold","fire_spread":"white","freeze_shatter":"white"})
	p=w.add_plant("sunflower",Vector2i(1,2))
	var fallen:=actor(w,Vector2i(7,2),"normal",1.0)
	fallen.burn_until=1000.0
	fallen.slow_until=1000.0
	fallen.slow=0.5
	var neighbor:=actor(w,Vector2i(7,2))
	neighbor.x+=8.0
	MintPlantActions.update(p,w,0.0)
	w._update_projectiles(1.7)
	w._collect_deaths()
	ck(fallen.life<=0.0 and neighbor.burn_until>0.0 and neighbor.slow_until>0.0 and neighbor.slow==0.5,"existing status-on-death common effects still work without granting seed elements")

func live_ui() -> void:
	# Real game entry point, then a deliberately narrow selected pool to exercise role changes.
	change_scene_to_file("res://scenes/title.tscn")
	for i in 5: await process_frame
	var game:=current_scene
	var stage:=game.get_node("Stage")
	stage.get_child(0).find_child("Yard2",true,false).pressed.emit()
	stage.get_child(0).find_child("NewCampaign",true,false).pressed.emit()
	var table:=stage.get_child(0)
	table.get_node("Bottom/Fill").pressed.emit()
	table.get_node("Bottom/Start").pressed.emit()
	await process_frame
	ck(game.mode=="game","real title to battle entry")
	game.run.plant_loadout=["sunflower","wallnut"]
	ck(not game._grant_developer("bloodlust","white","passive"),"developer grant cannot bypass absent class")
	game._developer_catalog()
	await process_frame
	var browser=game.modal.get_node("DeveloperBrowser")
	ck(not offers_id(browser.entries,"bloodlust"),"initial developer catalog omits shared passives")
	browser.search.text=BARRAGE
	browser.search.text_changed.emit(BARRAGE)
	await process_frame
	ck(browser.shown.size()==4 and browser.selected.entry.id==BARRAGE,"real developer seed barrage available")
	browser.action.pressed.emit()
	await process_frame
	ck(game.run.has_projectile_loadout() and offers_id(browser.entries,"bloodlust") and offers_id(browser.entries,"last_stand"),"same open developer catalog immediately refreshes conditional entries")
	ck(c.passives[BARRAGE].name in game.battle_view.hud._seed_hint("sunflower"),"real planting rack tooltip updates")
	browser.search.text="bloodlust"
	browser.search.text_changed.emit("bloodlust")
	await process_frame
	ck(browser.shown.size()==4 and browser.selected.entry.id=="bloodlust","new shared buff selectable")
	browser.action.pressed.emit()
	ck(game.run.has_passive("bloodlust"),"real developer grant works after trait")
	# Real shop tooltip carries the exact eligibility reason on a stale listing.
	var r:=loadout_run()
	var o:=offer("last_stand")
	var shop:=MintIntermission.new(r,{"passives":[o],"items":[]})
	var shop_view=load("res://scenes/shop.tscn").instantiate()
	shop_view.state=shop
	root.add_child(shop_view)
	await process_frame
	var card=shop_view.market_cards.passives[0][0]
	shop_view._show_listing(o,card)
	ck("当前阵容没有发射类植物" in shop_view.tip.details.text,"real shop disabled listing tooltip reason")
	r.acquire_passive(BARRAGE,"white")
	shop_view._show_listing(o,card)
	ck("当前阵容没有发射类植物" not in shop_view.tip.details.text and c.passives[BARRAGE].name in shop_view.tip.description.text,"real listing immediately eligible and explanation correct")
	shop_view.queue_free()
	await process_frame

func _run() -> void:
	var base:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	var temp:=OS.get_environment("TEMP").replace("\\","/").simplify_path()
	if base.get_base_dir()!=temp or not base.get_file().begins_with("MintSunflowerShared-"):
		printerr("FAIL: isolated profile required")
		quit(1)
		return
	eligibility()
	fight()
	winged_and_damage()
	await live_ui()
	await preload("res://tests/scene_cleanup.gd").finish(self, current_scene)
	if failed==0: print("PASS conditional shooter, reward/shop/dev/trade/save, actual winged hits, additive speed and shared damage")
	quit(1 if failed else 0)
