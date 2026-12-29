extends SceneTree
const ID := "long_neck_chomper"
const CELL := Vector2i(4,2)
const GRADES := ["white","blue","purple","gold"]
const WISDOM := preload("res://scripts/campaign/wisdom.gd")
var c:=MintCatalog.from_baseline()
var failures:=0
var front:Array[Dictionary]=[]
var rear:Array[Dictionary]=[]
var f_pressure:Array[Dictionary]=[]
var r_pressure:Array[Dictionary]=[]
var fires:=0
func _initialize()->void:
	call_deferred("_test")
func ck(ok:bool,label:String)->void:
	if not ok:
		failures+=1
		printerr("FAIL "+label)
func field(quality:String,dual:=false,big:="",extra:Dictionary={}) -> MintBattle:
	var r:=MintRun.new(c,125)
	r.plant_loadout=["chomper","peashooter"]
	r.passives=extra.duplicate()
	if quality!="":r.passives[ID]=quality
	if dual:r.passives["double_chomper"]="purple"
	if big!="":r.passives["big_chomper"]=big
	var b:=MintBattle.new(r)
	b.events=null
	b.waves.next_regular_ms=100000.0
	b.next_sky=100000.0
	b.next_airdrop=100000.0
	return b
func enemy(b:MintBattle,p:MintPlant,offset:float,kind:="normal",lane:=2)->MintZombie:
	var z:=b.add_zombie(lane,kind,false)
	z.x=p.bounds.get_center().x+offset-z.width*.5
	z.speed=0.0
	z.freeze_until=100000.0
	return z
func watch(b:MintBattle)->void:
	front.clear();rear.clear();f_pressure.clear();r_pressure.clear();fires=0
	b.plant_fired.connect(func(_p:MintPlant)->void:fires+=1)
	b.chomper_bite.connect(func(p:MintPlant,z:MintZombie)->void:
		if z!=null:front.append({"z":z,"at":b.now,"mouth":p.front_chomp_sweep.get("mouth_x",0.0),"distance":z.center_x()-p.bounds.get_center().x}))
	b.rear_chomper_bite.connect(func(p:MintPlant,z:MintZombie)->void:
		if z!=null:rear.append({"z":z,"at":b.now,"mouth":p.rear_chomp_sweep.get("mouth_x",0.0),"distance":p.bounds.get_center().x-z.center_x()}))
	b.chomper_pressure.connect(func(p:MintPlant,targets:Array[MintZombie])->void:
		for z in targets:f_pressure.append({"z":z,"at":b.now,"distance":z.center_x()-p.bounds.get_center().x}))
	b.rear_chomper_pressure.connect(func(p:MintPlant,targets:Array[MintZombie])->void:
		for z in targets:r_pressure.append({"z":z,"at":b.now,"distance":p.bounds.get_center().x-z.center_x()}))
func step(b:MintBattle,n:int)->void:
	for i in n:b.advance(1.0/60.0)
func _catalog()->void:
	ck(c.passives.size()==140 and c.passives[ID].rarities==GRADES,"four ordinary grades/140 count")
	ck(not WISDOM.nodes().any(func(n:Dictionary)->bool:return n.id==ID),"no wisdom leaf")
	for i in 4:
		var r:=MintRun.new(c,2)
		r.apply_wisdom({})
		r.plant_loadout=["sunflower"]
		ck(not r.can_offer_passive(ID,GRADES[i]),"chomper-only eligibility")
		r.plant_loadout=["chomper"]
		ck(r.can_offer_passive(ID,GRADES[i]) and r.wisdom_can_draw(ID,GRADES[i]),"ordinary rank")
		ck(r.acquire_passive(ID,GRADES[i]) and r.passive_value(ID)==i+1,"tile count")
	var r:=MintRun.new(c,92)
	r.plant_loadout=["chomper"]
	r.apply_wisdom({})
	r.coins=500
	r.enter_shop()
	ck(r.buy_offer({"kind":"passive","id":ID,"rarity":"gold","price":60}) and r.has_passive(ID),"ordinary gold shop")
func _bounds()->void:
	for i in 4:
		for back in [false,true]:
			var b:=field(GRADES[i],back)
			var p:=b.add_plant("chomper",Vector2i(6 if back else 2,2))
			var reach:=float(b.t.CHOMPER_ATTACK_RANGE)+b.lawn.tile_size.x*(i+1)
			var facing: float = -1.0 if back else 1.0
			var target:=enemy(b,p,(reach-1)*facing)
			var outside:=enemy(b,p,(reach+1)*facing)
			var other:=enemy(b,p,(reach-1)*facing,"normal",1)
			watch(b)
			b.advance(.001)
			ck(target.life>0 and (not p.rear_chomp_sweep.is_empty() if back else not p.front_chomp_sweep.is_empty()),"not instantaneous at far edge")
			step(b,15)
			ck(target.life<=0 and outside.life>0 and other.life>0,"actual four grade mirrored tile edge "+GRADES[i])
			var recorded:Array[Dictionary]=rear if back else front
			ck(recorded.size()==1 and recorded[0].at<=251.0,"nearest actual outbound hit")
			var before:=b.zombies_defeated
			step(b,12)
			ck(b.zombies_defeated==before and p.front_chomp_sweep.is_empty() and p.rear_chomp_sweep.is_empty(),"retraction no attacks")
	# Any immediate adjacent target remains original plant pose and logic.
	var b:=field("gold")
	var p:=b.add_plant("chomper",CELL)
	var z:=enemy(b,p,60.0)
	b.advance(.001)
	ck(z.life<=0 and p.front_chomp_sweep.is_empty() and p.art=="chomper_full","adjacent original bite")
func _multi(big:String,dual:bool)->void:
	var b:=field("gold",dual,big,{"digestive_tablet":"gold"})
	var p:=b.add_plant("chomper",CELL)
	var zf:Array[MintZombie]=[]
	var zr:Array[MintZombie]=[]
	for distance in [65,135,205,275,345,400]:
		zf.append(enemy(b,p,float(distance)))
		if dual:zr.append(enemy(b,p,-float(distance)))
	var boss:=enemy(b,p,95,"gargantuar")
	var winged:=enemy(b,p,105,"winged")
	var another:=enemy(b,p,135,"normal",1)
	watch(b)
	b.advance(.001)
	var starts:float=b.now
	var expect_count:=1+int(b.run.passive_value("big_chomper"))
	step(b,4)
	ck(front.size()<expect_count and b.zombies_defeated<expect_count*(2 if dual else 1),"cannot instantly swallow all long targets")
	var new_target:=enemy(b,p,80,"normal")
	step(b,11)
	var selected_front:Array[MintZombie]=[]
	var selected_rear:Array[MintZombie]=[]
	var last:float=-1.0
	for item:Dictionary in front:
		ck(float(item.distance)>=last and item.at<=starts+257.0,"front near-to-far outbound")
		ck(absf(float(item.mouth)-item.z.center_x())<=37.0,"mouth reaches actual target")
		last=item.distance
		selected_front.append(item.z)
	last=-1.0
	for item:Dictionary in rear:
		ck(float(item.distance)>=last and item.at<=starts+257.0,"rear near-to-far outbound")
		last=item.distance
		selected_rear.append(item.z)
	ck(selected_front==zf.slice(0,expect_count) and selected_rear==(zr.slice(0,expect_count) if dual else []),"locked nearest exact count")
	ck(boss.life>0 and winged.life>0 and another.life>0 and new_target.life>0,"boss/winged/other row/new targets immune")
	var counted:=b.zombies_defeated
	var target_on_return:=enemy(b,p,90.0)
	step(b,12)
	ck(counted==expect_count*(2 if dual else 1) and b.zombies_defeated==counted and target_on_return.life>0,"no resurrection of target or return damage")
	ck(fires==(2 if dual else 1),"one initial swallow cue per mouth")
	ck(is_equal_approx(p.ready_at,starts+8000.0) and p.state=="digesting","single original reduced digest timer")
	if dual:ck(is_equal_approx(p.rear_chomp_ready_at,p.ready_at),"rear independent same original duration")
func _pressure()->void:
	var b:=field("gold",true,"gold",{"slow_chew":"blue","boss_hunter":"gold"})
	var p:=b.add_plant("chomper",CELL)
	var front_boss:=enemy(b,p,260.0,"gargantuar")
	var back_boss:=enemy(b,p,-260.0,"gargantuar")
	var wing:=enemy(b,p,140.0,"winged")
	var f0:=front_boss.life;var r0:=back_boss.life;var w0:=wing.life
	var middle:=enemy(b,p,0.0,"buckethead")
	var m0:=middle.life
	var far:=enemy(b,p,350.0,"buckethead")
	var far0:=far.life
	watch(b)
	b.advance(.001)
	step(b,26)
	ck(f_pressure.size()==3 and r_pressure.size()==1 and front.is_empty() and rear.is_empty(),"long pressure no swallow")
	ck(is_equal_approx(f0-front_boss.life,150.0) and is_equal_approx(r0-back_boss.life,150.0),"actual Boss Hunter damage both ways")
	ck(wing.life==w0 and is_equal_approx(m0-middle.life,100.0) and is_equal_approx(far0-far.life,100.0),"winged immune/center exact once")
	ck(b.zombies_defeated==0 and p.state=="" and p.rear_chomp_state=="","no consumption or digestion in pressure")
	ck(is_equal_approx(p.ready_at,2001.0) and is_equal_approx(p.rear_chomp_ready_at,2001.0),"original 2 second cadence")
func _restore_and_abort()->void:
	var b:=field("gold",true,"gold",{"plant_immortality":"purple"})
	var p:=b.add_plant("chomper",CELL)
	var early:=enemy(b,p,65)
	var late:=enemy(b,p,320)
	var gone:=enemy(b,p,250)
	var migrated:=enemy(b,p,280)
	var rear_late:=enemy(b,p,-320)
	watch(b)
	b.advance(.001)
	step(b,5)
	ck(early.life<=0 and late.life>0,"mid outbound partial consumption")
	# Another plant kills one locked target and another changes lanes.
	b.hit(gone,gone.life*2.0,"pea")
	migrated.row=1
	step(b,1)
	var original:=b.zombies_defeated
	ck(original==2,"other source counted only once")
	var saved:=MintCheckpoint.pack(b)
	var decoded:Dictionary=JSON.parse_string(JSON.stringify(saved))
	var restored:MintBattle=MintCheckpoint.restore(c,decoded).battle
	var q:MintPlant=restored.plants[CELL]
	ck(not q.front_chomp_sweep.is_empty() and not q.rear_chomp_sweep.is_empty() and q.ready_at==p.ready_at,"exact clocks through serialized restore")
	ck(q.front_chomp_sweep.targets.size()==2 and q.rear_chomp_sweep.targets.size()==1,"only existing pending targets in checkpoint")
	q.destroy_by_enemy(restored.now)
	step(restored,1)
	ck(q.immortality_used and q.health>0 and restored.plants[CELL]==q,"same restored plant resurrects during extend")
	watch(restored)
	step(restored,24)
	ck(restored.zombies_defeated==original+2 and front.size()==1 and rear.size()==1,"skipped dead/moved and no repeated prior kills")
	ck(q.front_chomp_sweep.is_empty() and q.rear_chomp_sweep.is_empty(),"action completed after restore")
	var previous:=field("")
	previous.add_plant("chomper",CELL)
	var old:=MintCheckpoint.restore(c,MintCheckpoint.pack(previous)).battle as MintBattle
	var op:MintPlant=old.plants[CELL]
	ck(op.front_chomp_sweep.is_empty() and op.rear_chomp_sweep.is_empty(),"legacy idle fields absent safely")
func _test()->void:
	_catalog()
	_bounds()
	_multi("blue",false)
	_multi("gold",true)
	_pressure()
	_restore_and_abort()
	if failures==0:print("PASS Long Neck Chomper: four exact tile boundaries, mirrored front/rear, actual outbound near-to-far/no return hits, selected nearest 3/5, Boss pressure, old behavior, timer and serialized mid-action resume/death safety")
	quit(1 if failures else 0)