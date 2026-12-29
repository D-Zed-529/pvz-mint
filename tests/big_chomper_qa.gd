extends SceneTree
const ID := "big_chomper"
const DUAL := "double_chomper"
const GRADES := ["","white","blue","purple","gold"]
const CELL := Vector2i(4,2)
const WISDOM := preload("res://scripts/campaign/wisdom.gd")
var c:=MintCatalog.from_baseline()
var failures:=0
var fired:=0
var front: Array[MintZombie]=[]
var rear: Array[MintZombie]=[]
var f_chew: Array[MintZombie]=[]
var r_chew: Array[MintZombie]=[]
func _initialize()->void:
	call_deferred("_test")
func ck(ok:bool,label:String)->void:
	if not ok:
		failures+=1
		printerr("FAIL ",label)
func field(quality:String,dual:bool,chew:bool)->MintBattle:
	var run:=MintRun.new(c,111)
	run.plant_loadout=["chomper","peashooter"]
	if quality!="": run.passives[ID]=quality
	if dual:run.passives[DUAL]="purple"
	if chew:run.passives["slow_chew"]="blue"
	else:run.passives["digestive_tablet"]="gold"
	var b:=MintBattle.new(run)
	b.events=null
	b.waves.next_regular_ms=100000.0
	b.next_sky=100000.0
	b.next_airdrop=100000.0
	return b
func enemy(b:MintBattle,p:MintPlant,offset:float,id:="normal",lane:=2)->MintZombie:
	var z:=b.add_zombie(lane,id,false)
	z.x=p.bounds.get_center().x+offset-z.width*.5
	z.freeze_until=100000.0
	z.speed=0.0
	return z
func watch(b:MintBattle)->void:
	fired=0
	front.clear()
	rear.clear()
	f_chew.clear()
	r_chew.clear()
	b.plant_fired.connect(func(_p:MintPlant)->void:fired+=1)
	b.chomper_bite.connect(func(_p:MintPlant,z:MintZombie)->void:
		if z!=null:front.append(z))
	b.rear_chomper_bite.connect(func(_p:MintPlant,z:MintZombie)->void:
		if z!=null:rear.append(z))
	b.chomper_pressure.connect(func(_p:MintPlant,z:Array[MintZombie])->void:f_chew.append_array(z))
	b.rear_chomper_pressure.connect(func(_p:MintPlant,z:Array[MintZombie])->void:r_chew.append_array(z))

func check_catalog()->void:
	ck(c.passives.size()==119,"119 abilities")
	ck(c.passives[ID].rarities==["white","blue","purple","gold"],"four regular grades")
	ck(not WISDOM.nodes().any(func(n:Dictionary)->bool:return n.id==ID),"no tree leaf")
	for i in range(1,5):
		var r:=MintRun.new(c,11)
		r.apply_wisdom({})
		r.plant_loadout=["sunflower"]
		ck(not r.can_offer_passive(ID,GRADES[i]),"not eligible without chomper")
		r.plant_loadout=["chomper"]
		ck(r.can_offer_passive(ID,GRADES[i]) and r.wisdom_can_draw(ID,GRADES[i]),"ordinary pool all ranks")
		ck(r.acquire_passive(ID,GRADES[i]) and r.passive_value(ID)==i,"acquisition value "+GRADES[i])
		ck(c.description(c.passives[ID],GRADES[i]).contains(str(i)),"real description reflects extra count")
	var q:=MintRun.new(c,15)
	q.plant_loadout=["chomper"]
	q.coins=1000
	q.apply_wisdom({})
	q.enter_shop()
	var market:=MintIntermission.new(q)
	market.offers.passives=[{"kind":"passive","id":ID,"rarity":"gold","price":50}]
	ck(q.buy_offer(market.offers.passives[0]) and q.has_passive(ID),"normal gold shop purchase no tree")
	ck(MintRun.new(c,15).wisdom_can_draw(ID,"gold"),"new gold tier never gated")

func check_swallow(rank:int,dual:bool)->void:
	var b:=field(GRADES[rank],dual,false)
	var p:=b.add_plant("chomper",CELL)
	var f: Array[MintZombie]=[]
	var r: Array[MintZombie]=[]
	# Reverse spawn ordering to demonstrate distance rather than insertion.
	for offset in [170,150,125,100,70,35]:
		f.push_front(enemy(b,p,float(offset)))
		r.push_front(enemy(b,p,-float(offset+30)))
	var boss:=enemy(b,p,10,"gargantuar")
	var rear_boss:=enemy(b,p,-10,"miner")
	var wing:=enemy(b,p,5,"winged")
	var boss_summon:=enemy(b,p,15,"backup_dancer")
	boss_summon.boss=true # Existing explicitly protected entourage flag.
	var another_lane:=enemy(b,p,20,"normal",1)
	var far:=enemy(b,p,205)
	var far_rear:=enemy(b,p,-205)
	var starting_gold:=b.run.coins
	var expected_gold:=0
	var expected:=rank+1
	for i in expected:
		expected_gold+=b.run.kill_coin_reward(f[i].coin)*f[i].reward_multiplier
		if dual:expected_gold+=b.run.kill_coin_reward(r[i].coin)*r[i].reward_multiplier
	watch(b)
	b.advance(.017)
	var label:String=GRADES[rank]+" dual="+str(dual)
	ck(front==f.slice(0,expected) and rear==(r.slice(0,expected) if dual else []),"distance ordering/caps "+label)
	for i in 6:
		ck((f[i].life<=0)==(i<expected),"front exact cap "+label)
		ck((r[i].life<=0)==(dual and i<expected),"rear exact cap "+label)
	ck(boss.life>0 and rear_boss.life>0 and wing.life>0 and boss_summon.life>0,"immune bosses/entourage "+label)
	ck(another_lane.life>0 and far.life>0 and far_rear.life>0,"other row/outside unaffected "+label)
	ck(fired==(2 if dual else 1),"single fired cue per active mouth "+label)
	ck(b.zombies_defeated==expected*(2 if dual else 1) and b.run.coins-starting_gold==expected_gold,"exact kills and coins "+label)
	var deadline:=b.now+float(b.t.CHOMPER_DIGEST_TIME)-float(b.run.passive_value("digestive_tablet"))*1000.0
	ck(is_equal_approx(p.ready_at,deadline) and p.state=="digesting","single deadline no extra digestion "+label)
	if dual:
		ck(is_equal_approx(p.rear_chomp_ready_at,deadline) and p.rear_chomp_state=="digesting","rear deadline "+label)
	else:ck(p.art=="chomper_full","ordinary filled sprite "+label)
	var saved:=MintCheckpoint.pack(b)
	var restored:MintBattle=MintCheckpoint.restore(c,saved).battle
	var q:MintPlant=restored.plants[CELL]
	ck(q.state==p.state and q.ready_at==p.ready_at and q.rear_chomp_state==p.rear_chomp_state and q.rear_chomp_ready_at==p.rear_chomp_ready_at and restored.run.passive_value(ID)==rank,"restored independent deadline and tier "+label)
	var previous:=b.zombies_defeated
	b.advance(.10)
	ck(b.zombies_defeated==previous,"no extra same-digestion swallow "+label)

func check_pressure(rank:int,dual:bool)->void:
	var b:=field(GRADES[rank],dual,true)
	b.run.passives["boss_hunter"]="gold"
	var p:=b.add_plant("chomper",CELL)
	var f: Array[MintZombie]=[]
	var r: Array[MintZombie]=[]
	for offset in [170,150,125,100,70,35]:
		f.push_front(enemy(b,p,float(offset),"buckethead"))
		r.push_front(enemy(b,p,-float(offset),"buckethead"))
	var center:=enemy(b,p,0,"buckethead")
	f.push_front(center)
	var wing:=enemy(b,p,5,"winged")
	var boss:=enemy(b,p,26,"gargantuar")
	# Wide Boss front edge is closest: legal in pressure mode and consumes
	# one slot, unlike swallowing. Record candidate order from real bounds.
	f.push_front(boss)
	f.sort_custom(func(a:MintZombie,bb:MintZombie)->bool:return a.x<bb.x)
	var rear_boss:=enemy(b,p,-28,"gargantuar")
	r.push_front(rear_boss)
	r.sort_custom(func(a:MintZombie,bb:MintZombie)->bool:return a.x+a.width>bb.x+bb.width)
	var adjacent:=enemy(b,p,5,"normal",1)
	var outside:=enemy(b,p,205,"normal")
	var old:Dictionary={}
	for z in b.targets():old[z.get_instance_id()]=z.life
	watch(b)
	b.advance(.017)
	var expected:=rank+1
	var label:String=GRADES[rank]+" dual="+str(dual)
	ck(f_chew==f.slice(0,expected),"front pressure priority/cap "+label)
	ck(r_chew==(r.slice(0,expected) if dual else []),"rear pressure priority/cap "+label)
	for z in f:
		var hp:float=old[z.get_instance_id()]
		var delta:=100.0*(1.5 if z.id=="gargantuar" else 1.0) if z in f_chew else 0.0
		ck(is_equal_approx(hp-z.life,delta),"actual front chew "+label)
	for z in r:
		var hp:float=old[z.get_instance_id()]
		var delta:=100.0*(1.5 if z.id=="gargantuar" else 1.0) if z in r_chew else 0.0
		ck(is_equal_approx(hp-z.life,delta),"actual rear chew "+label)
	ck(wing.life==old[wing.get_instance_id()] and adjacent.life==old[adjacent.get_instance_id()] and outside.life==old[outside.get_instance_id()],"immune and adjacent/excess "+label)
	ck(not (center in r_chew) and p.state=="" and p.rear_chomp_state=="","center once and no swallowing "+label)
	ck(is_equal_approx(p.ready_at-b.now,2000.0),"front exact old pressure interval "+label)
	if dual:ck(is_equal_approx(p.rear_chomp_ready_at-b.now,2000.0),"rear exact old pressure interval "+label)
	var n:=f_chew.size()+r_chew.size()
	b.advance(.10)
	ck(n==f_chew.size()+r_chew.size(),"no early extra damage "+label)

func _test()->void:
	check_catalog()
	for i in GRADES.size():
		for dual in [false,true]:
			check_swallow(i,dual)
			check_pressure(i,dual)
	if failures==0:print("PASS Big Chomper: all 5 caps incl baseline × single and dual × swallow / chew, nearest legal target priority, Boss/winged/summon exclusions, lane, damage, exact kill gold, one digestion timer, save, market and normal rarity")
	quit(1 if failures else 0)