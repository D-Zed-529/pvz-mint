extends SceneTree

const ID := "thorn_burst"
const CELL := Vector2i(4,2)
const WISDOM := preload("res://scripts/campaign/wisdom.gd")
const CANOPY := preload("res://scripts/ui/growth_canopy_sprays.gd")
const ART := "res://assets/effects/thorn_burst_projectile.png"
var failures := 0

func _initialize() -> void:
	call_deferred("_test")

func _expect(ok: bool,label: String) -> void:
	if ok: return
	failures += 1
	printerr("FAIL: ",label)

func _world(c: MintCatalog,buffs: Dictionary = {}) -> MintBattle:
	var r := MintRun.new(c,781)
	r.plant_loadout = c.plants.keys()
	r.passives = {ID:"gold","thorn_nut":"white"}
	for id in buffs: r.passives[id] = buffs[id]
	var w := MintBattle.new(r)
	w.next_sky=100000.0
	w.waves.next_regular_ms=100000.0
	return w

func _zombie(w:MintBattle,row:int,x:float,id:="normal") -> MintZombie:
	var z := w.add_zombie(row,id,false)
	z.x = x-z.width*0.5
	z.life=10000.0
	z.max_life=10000.0
	z.speed=0.0
	z.last_bite=100000.0
	return z

func _bursts(w:MintBattle) -> Array[MintProjectile]:
	return w.projectiles.filter(func(shot:MintProjectile)->bool:return shot.type==ID)

func _amounts(w:MintBattle,first:int,count:int,amount:float)->bool:
	var shots:=_bursts(w)
	if shots.size()<first+count:return false
	for i in range(first,first+count):
		if not is_equal_approx(shots[i].amount,amount):return false
	return true

func _test() -> void:
	var c:=MintCatalog.from_baseline()
	_expect(c.passives[ID].rarities==["gold"] and c.passives[ID].requires=="thorn_nut" and c.passive_plants[ID]==["wallnut"],"gold-only exact prerequisite and wallnut restriction")
	var run:=MintRun.new(c,1)
	run.plant_loadout=["wallnut"]
	run.apply_wisdom({})
	run.passives={"thorn_nut":"white"}
	_expect(not run.can_offer_passive(ID,"gold"),"wisdom lock applies despite prerequisite")
	run.apply_wisdom({ID:true})
	run.passives.clear()
	_expect(not run.can_offer_passive(ID,"gold"),"tree alone not enough")
	for tier in ["white","blue","purple","gold"]:
		run.passives["thorn_nut"]=tier
		_expect(run.can_offer_passive(ID,"gold"),"any rank of thorn walnut qualifies "+tier)
	run.plant_loadout=["peashooter"]
	_expect(not run.can_offer_passive(ID,"gold"),"requires selected wallnut")
	run.plant_loadout=["wallnut"]
	_expect(run.can_offer_passive(ID,"gold") and run.acquire_passive(ID,"gold"),"actual Gold acquisition")
	for tier in ["white","blue","purple"]: _expect(not run.can_offer_passive(ID,tier),"never appears at "+tier)
	# From full HP, approaching exactly half does not trigger. Falling below
	# triggers only once until healed back to at least half.
	var w:=_world(c)
	var p:=w.add_plant("wallnut",CELL)
	var initial:=p.max_health
	_expect(p.thorn_health_lost==0 and w.projectiles.is_empty(),"new plant begins with no lost HP")
	p.damage(initial*.5,w.now,w.run)
	_expect(p.health==initial*.5 and p.thorn_health_lost==initial*.5 and _bursts(w).is_empty(),"exactly half is not below")
	p.damage(1.0,w.now,w.run)
	_expect(_bursts(w).size()==8 and _amounts(w,0,8,initial*.5+1.0),"eight exact cumulative damage rays")
	var base:=p.bounds.get_center()
	for i in 8:
		var shot:=_bursts(w)[i]
		_expect(shot.position==base and shot.source_plant==p and shot.velocity.is_equal_approx(Vector2.from_angle(float(i)*TAU/8.0)*float(w.t.BULLET_SPEED)) and shot.pierce==0,"eight independent directions and nonpiercing "+str(i))
	p.damage(200.0,w.now,w.run)
	_expect(_bursts(w).size()==8 and p.thorn_health_lost==initial*.5+201.0,"further damage below half cannot retrigger")
	w._update_projectiles(0.05)
	for i in 8:
		var shot:=_bursts(w)[i]
		_expect(shot.position.is_equal_approx(base+shot.velocity*0.05),"all eight actually move without target "+str(i))
	# Real active first-aid uses the same HP field without changing lifetime
	# loss; force exact half as a separate strict threshold edge test.
	w.run.add_item("first_aid","gold")
	var cumulative := p.thorn_health_lost
	_expect(MintItems.activate_in_battle(w,"first_aid|gold",p.bounds.get_center()),"actual first-aid use")
	_expect(p.health>=initial*.5 and p.thorn_health_lost==cumulative and _bursts(w).size()==8,"healing neither triggers nor clears cumulative loss")
	p.health=initial*.5
	p.damage(1.0,w.now,w.run)
	_expect(_bursts(w).size()==16 and _amounts(w,8,8,cumulative+1.0),"healed to exactly half retriggers with lifetime total")
	p.damage(1.0,w.now,w.run)
	_expect(_bursts(w).size()==16,"no repeated below-line trigger")
	# Shield loss and maximum-HP changes never masquerade as real injury.
	var sw:=_world(c,{"tall_wallnut":"gold","explosive_wallnut":"gold","master_gardener":"gold","five_flora":"gold"})
	var tall:=sw.add_plant("wallnut",CELL)
	_expect(tall.tall_wallnut and tall.thorn_health_lost==0,"upgraded tall explosive HP initialization no loss")
	for i in 4: sw.add_plant(["sunflower","corn_thrower","peashooter","starfruit"][i],Vector2i(i,0))
	sw._plant_synergy()
	var other_plant:MintPlant=sw.plants[Vector2i(0,0)]
	sw.shovel(other_plant.bounds.get_center())
	sw._plant_synergy()
	_expect(tall.thorn_health_lost==0 and _bursts(sw).is_empty(),"maximum-HP synergy recalculation and removal not injury")
	tall.shield=100.0
	tall.damage(60.0,sw.now,sw.run)
	_expect(tall.thorn_health_lost==0.0,"pure shield absorption not HP loss")
	tall.damage(90.0,sw.now,sw.run)
	_expect(tall.thorn_health_lost==50.0,"only damage exceeding shield counts")
	var before_tall:=tall.health
	tall.damage(before_tall-tall.max_health*.5+1.0,sw.now,sw.run)
	_expect(_bursts(sw).size()==8 and _amounts(sw,0,8,tall.thorn_health_lost),"high thorn walnut shares exact mechanism")
	# Actual overkill is capped by remaining HP, even when a massive hit bypasses
	# zero. Immediate healing is not subtracted from initial damage.
	for destroy in [false,true]:
		var ow:=_world(c)
		var op:=ow.add_plant("wallnut",CELL)
		var maximum:=op.max_health
		if destroy: op.destroy_by_enemy(ow.now)
		else: op.damage(maximum*4.0,ow.now,ow.run)
		_expect(op.thorn_health_lost==maximum and _bursts(ow).size()==8 and _amounts(ow,0,8,maximum),"lethal cross counts actual HP once, destroy="+str(destroy))
	var ew:=_world(c,{"emergency_repair":"gold"})
	var emergency:=ew.add_plant("wallnut",CELL)
	var massive:=emergency.max_health*.75
	emergency.damage(massive,ew.now,ew.run)
	_expect(emergency.health>=emergency.max_health*.5 and emergency.thorn_health_lost==massive and _bursts(ew).size()==8 and _amounts(ew,0,8,massive),"instant emergency recovery does not erase prior crossing or damage")
	# No equipped prerequisite: still track real lost HP from planting, but no
	# ability invocation until the actual active passive is valid.
	var disabled:=_world(c)
	disabled.run.passives.erase("thorn_nut")
	var disabled_nut:=disabled.add_plant("wallnut",CELL)
	disabled_nut.damage(disabled_nut.max_health,disabled.now,disabled.run)
	_expect(disabled_nut.thorn_health_lost==disabled_nut.max_health and _bursts(disabled).is_empty(),"no thorn prerequisite means no volleys")
	# Actual source contact and revived original instance. Checkpoint roundtrip
	# retains accumulated total, current health, full eight projectile vectors
	# and source identity; old saves default to no fabricated accumulated loss.
	var rw:=_world(c,{"plant_immortality":"purple"})
	var rp:=rw.add_plant("wallnut",CELL)
	var prior:=rp.max_health
	rp.destroy_by_enemy(rw.now)
	rw.advance(0.001)
	_expect(rp.immortality_used and rp.thorn_health_lost==prior and rp.max_health==prior*.5 and _bursts(rw).size()==8,"lethal volley persists through actual revival")
	var data:=MintCheckpoint.pack(rw)
	var copy:MintBattle=MintCheckpoint.restore(c,data).battle
	var revived:MintPlant=copy.plants[CELL]
	_expect(revived.immortality_used and revived.thorn_health_lost==prior and _bursts(copy).size()==8,"same cumulative and flight count after restore")
	for i in 8:
		var shot:=_bursts(copy)[i]
		_expect(shot.velocity.is_equal_approx(_bursts(rw)[i].velocity) and shot.amount==prior and shot.source_plant==revived,"saved direction amount source "+str(i))
	revived.damage(revived.max_health*.5+1.0,copy.now,copy.run)
	_expect(_bursts(copy).size()==16 and _amounts(copy,8,8,prior+revived.max_health*.5+1.0),"restored revived plant crosses again with original history")
	data.battle.plants[0].erase("thorn_health_lost")
	var legacy:MintBattle=MintCheckpoint.restore(c,data).battle
	_expect(legacy.plants[CELL].thorn_health_lost==0,"old save doesn't invent lifetime injuries")
	# Each directional ray can hit a corresponding actual target. No AABB
	# shortcuts for diagonals; the near first legal target wins regardless
	# of insertion ordering, and a winged boss never absorbs the ground thorn.
	for i in 8:
		var flight:=_world(c)
		var nut:=flight.add_plant("wallnut",CELL)
		nut.damage(nut.max_health*.5+1.0,flight.now,flight.run)
		var shot:=_bursts(flight)[i]
		flight.projectiles.assign([shot])
		var vector:=shot.velocity.normalized()
		var enemy:=_zombie(flight,CELL.y+roundi(vector.y),nut.bounds.get_center().x+roundi(vector.x)*95.0)
		var far_x:=nut.bounds.get_center().x+roundi(vector.x)*190.0
		var far_row:=CELL.y+roundi(vector.y)*2
		var far:=_zombie(flight,far_row,far_x)
		flight._update_projectiles(0.62)
		_expect(is_equal_approx(enemy.life,10000.0-shot.amount) and far.life==10000.0 and _bursts(flight).is_empty(),"each ray hits nearest first and vanishes "+str(i))
	var f:=_world(c)
	var fn:=f.add_plant("wallnut",CELL)
	fn.damage(fn.max_health*.5+1.0,f.now,f.run)
	var right:=_bursts(f)[0]
	f.projectiles.assign([right])
	var far_enemy:=_zombie(f,CELL.y,fn.bounds.get_center().x+180.0)
	var near_enemy:=_zombie(f,CELL.y,fn.bounds.get_center().x+85.0)
	var winged:=_zombie(f,CELL.y,fn.bounds.get_center().x+15.0,"winged")
	f._update_projectiles(0.8)
	_expect(near_enemy.life==10000.0-right.amount and far_enemy.life==10000.0 and winged.life==10000.0 and f.projectiles.is_empty(),"nearest legal wins out of actor order; winged passes unharmed")
	_expect(is_inf(MintProjectile.segment_entry(Vector2(0,0),Vector2(100,100),Rect2(0,80,15,15))),"diagonal rejects its enclosing AABB false positive")
	var diagonals:=_world(c)
	var dn:=diagonals.add_plant("wallnut",CELL)
	dn.damage(dn.max_health*.5+1.0,diagonals.now,diagonals.run)
	var diagonal:=_bursts(diagonals)[1]
	diagonals.projectiles.assign([diagonal])
	var off:=_zombie(diagonals,CELL.y+1,dn.bounds.get_center().x-4.0)
	var on:=_zombie(diagonals,CELL.y+1,dn.bounds.get_center().x+90.0)
	diagonals._update_projectiles(0.65)
	_expect(off.life==10000.0 and on.life==10000.0-diagonal.amount,"actual diagonal misses off-ray body and hits on-ray body")
	var bw:=_world(c,{"boss_hunter":"gold","overtime_refusal":"gold"})
	var bn:=bw.add_plant("wallnut",CELL)
	bn.damage(bn.max_health*.5+1.0,bw.now,bw.run)
	var spike:=_bursts(bw)[0]
	bw.projectiles.assign([spike])
	var giant:=_zombie(bw,CELL.y,bn.bounds.get_center().x+150.0,"gargantuar")
	bw.waves.finished=true
	bw._update_projectiles(1.0)
	_expect(giant.life==10000.0-spike.amount,"literal cumulative damage even under boss and overtime multipliers")
	# Actual bite and actual battle renderer: fixed eight independent projectiles
	# use the approved PNG and their own direction, plus normal health/retaliation.
	var live:=_world(c)
	var live_nut:=live.add_plant("wallnut",CELL)
	var lv_enemy:=_zombie(live,CELL.y,live_nut.bounds.end.x+18.0)
	lv_enemy.last_bite=live.now-lv_enemy.bite_interval
	live_nut.health=live_nut.max_health*.5
	var battle=load("res://scenes/battle.tscn").instantiate()
	battle.state=live
	battle.paused=true
	root.add_child(battle)
	live.advance(0.001)
	battle.art.update_views(0.016)
	_expect(lv_enemy.visual_bite_count==1 and _bursts(live).size()==8,"real lethal-line bite emits eight, not a fake animation")
	for bullet in _bursts(live):
		var sprite:Sprite2D=battle.art.peeks[bullet.get_instance_id()].sprite
		var texture:=sprite.texture
		var path: String = texture.atlas.resource_path if texture is AtlasTexture else texture.resource_path
		_expect(path==ART and is_equal_approx(sprite.rotation,bullet.velocity.angle()),"actual approved sprite rotates with trajectory")
	battle.queue_free()
	await process_frame
	await wisdom_leaf(c)
	if failures==0: print("PASS thorn_burst: gold prerequisite and tree, lifetime capped damage, strict refill crossing, shields/max-HP, tall nut, revive/save, eight actual straight rays, first legal target, winged skip, no extra damage, real bite and PNG")
	quit(failures)

func wisdom_leaf(c:MintCatalog) -> void:
	var nodes:=WISDOM.nodes()
	var index:=nodes.find_custom(func(n:Dictionary)->bool:return n.id==ID)
	_expect(index>=0 and CANOPY.contours().size()==nodes.size() and nodes[index].cost==3 and WISDOM.requires_upgrade(ID,"gold"),"dedicated gold-only leaf with traced contour")
	if index<0:return
	var traced:=CANOPY.contours()
	for i in traced.size():
		if i!=index:_expect(Geometry2D.intersect_polygons(traced[index],traced[i]).is_empty(),"new leaf does not overlap old leaf "+str(i))
	var store:=MintBackyards.new("user://thorn-legacy","user://thorn-yards")
	var data:=store._blank(1)
	data.growth.points=3
	_expect(store._persist(1,data)==OK and store.nourish_leaf(1,index)==ERR_UNAUTHORIZED,"tree node requires its parent")
	data.growth.unlocks.xin_ya=true
	data.growth.points=2
	_expect(store._persist(1,data)==OK and store.nourish_leaf(1,index)==ERR_UNAVAILABLE,"two fertilizer not enough")
	data.growth.points=3
	_expect(store._persist(1,data)==OK and store.nourish_leaf(1,index)==OK,"three fertilizer purchases real leaf")
	_expect(MintBackyards.wisdom_flags(store.load_yard(1)).get(ID,false) and store.load_yard(1).growth.points==0,"paid leaf persists")
	var view:Variant=Control.new()
	view.set_script(load("res://scripts/ui/nursery.gd"))
	view.points=4
	view.profile_flags={"xin_ya":true,"market_1":true,"market_2":true,"sun_1":true,"sun_2":true,"sun_3":true}
	var bought:=[]
	view.persist_leaf=func(i:int)->int:bought.append(i);return OK
	root.add_child(view)
	await process_frame
	var center:Vector2=view.call("_point",index)
	view.call("_set_camera",clampf(338.0-center.y,0.0,view.get("camera_limit")))
	view.call("_refresh")
	view.call("_enter_tip",index)
	var button:Button=view.leaf_nodes[index]
	_expect(button.visible and button.call("_has_point",center-button.position) and view.rims[index].visible,"new real leaf visible, clickable, traced")
	_expect(view.tooltip.visible and view.tip_label.text==c.passives[ID].name and view.tip_action.text.contains("3"),"actual tree tooltip name and cost")
	view.call("_activate",index)
	_expect(bought==[index] and view.points==1,"actual UI spends exactly 3 fertilizer")
	view.queue_free()
	await process_frame
