extends SceneTree
## Only exclusively gold passive families are permanent Wisdom abilities.
const WISDOM := preload("res://scripts/campaign/wisdom.gd")
const CANOPY := preload("res://scripts/ui/growth_canopy_sprays.gd")
const BARRAGE := "sunflower_seed_barrage"
const SPLASH := "butter_splash"
var c:=MintCatalog.from_baseline()
var failures:=0

func _initialize() -> void:
	call_deferred("_run")

func ck(ok:bool,label:String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL: ",label)

func is_only_gold(id:String) -> bool:
	return c.passives[id].rarities==["gold"]

func leaf_index(id:String) -> int:
	return WISDOM.nodes().find_custom(func(n:Dictionary)->bool:return n.id==id)

func make_run(seed:=15) -> MintRun:
	var r:=MintRun.new(c,seed)
	r.plant_loadout=c.plants.keys()
	r.apply_wisdom({})
	return r

func prepare_prerequisites(r:MintRun,id:String) -> void:
	var def:Dictionary=c.passives[id]
	if def.has("requires"): r.passives[def.requires]=c.passives[def.requires].rarities.front()
	if def.has("requires_any"):
		var key:String=def.requires_any[0]
		r.passives[key]=c.passives[key].rarities.front()

func tree_invariant() -> void:
	var nodes:=WISDOM.nodes()
	var all_gold:Array[String]=[]
	var found:Array[String]=[]
	for id:String in c.passives:
		if is_only_gold(id): all_gold.append(id)
	for leaf:Dictionary in nodes:
		if leaf.kind!="ability": continue
		ck(c.passives.has(leaf.ability) and is_only_gold(leaf.ability),"ability leaf is exclusively gold "+str(leaf.ability))
		ck(leaf.cost==3 and leaf.ability not in found,"gold leaf costs exactly 3 and unique "+str(leaf.ability))
		found.append(leaf.ability)
	all_gold.sort()
	found.sort()
	ck(all_gold==found and all_gold.size()==18,"leaf bijection for all 18 exclusively gold passive families")
	ck(nodes.size()==32 and CANOPY.contours().size()==nodes.size(),"32 interactive leaves; matching art geometry")
	ck(leaf_index(SPLASH)<0 and leaf_index(BARRAGE)<0,"wrong multi-rarity leaves removed")
	var r:=make_run()
	for id:String in c.passives:
		for rank:String in c.passives[id].rarities:
			ck(r.wisdom_can_draw(id,rank)==not is_only_gold(id),"only exclusively gold gate "+id+" "+rank)
			ck(WISDOM.requires_upgrade(id,rank)==is_only_gold(id),"wisdom node gate matches actual definition "+id+" "+rank)
	# Real purchase of every existing single-gold leaf, and normal offer after buying.
	var store:=MintBackyards.new("user://leaf-qa-legacy","user://leaf-qa-yards")
	for id:String in found:
		var index:=leaf_index(id)
		var leaf:Dictionary=nodes[index]
		var record:=store._blank(1)
		if int(leaf.parent)>=0: record.growth.unlocks[nodes[int(leaf.parent)].id]=true
		record.growth.points=2
		ck(store._persist(1,record)==OK and store.nourish_leaf(1,index)==ERR_UNAVAILABLE,"2 fertilizer insufficient "+id)
		r=make_run()
		prepare_prerequisites(r,id)
		ck(not r.can_offer_passive(id,"gold"),"locked from real pool "+id)
		record.growth.points=3
		ck(store._persist(1,record)==OK and store.nourish_leaf(1,index)==OK,"3 fertilizer buys "+id)
		var loaded:=store.load_yard(1)
		ck(loaded.growth.points==0 and MintBackyards.wisdom_flags(loaded).get(id,false),"real paid leaf persists "+id)
		r.apply_wisdom(MintBackyards.wisdom_flags(loaded))
		ck(r.can_offer_passive(id,"gold") and r.acquire_passive(id,"gold"),"gold leaf unlocks actual acquisition "+id)
	print("verified 18 exact gold-only leaves at 3 fertilizer, 32 contours")

func offer_in(offers:Array,id:String) -> bool:
	return offers.any(func(o:Dictionary)->bool:return o.id==id and o.rarity=="gold")

func forced_shop_offer(r:MintRun,id:String) -> Dictionary:
	var excluded:Dictionary={}
	for pid:String in c.passives:
		for rank:String in c.passives[pid].rarities:
			if pid!=id or rank!="gold": excluded[r.item_key(pid,rank)]=true
	return r.roll_shop_offer("passive",excluded)

func pools() -> void:
	# Normal reward RNG, shop purchase, and mystery exchanges with no tree unlocked.
	var seen:Dictionary={}
	for seed in [91,92,93]:
		var r:=make_run(seed)
		for item:Dictionary in r.generate_passive_offers(200,"gold"): seen[item.id]=true
	ck(seen.has(SPLASH) and seen.has(BARRAGE),"ordinary gold RNG reward pool includes both multi-tier families")
	var r:=make_run()
	for id:String in [SPLASH,BARRAGE]:
		var offer:=forced_shop_offer(r,id)
		ck(not offer.is_empty() and offer.id==id and offer.rarity=="gold","gold shop candidate without tree leaf "+id)
		if offer.is_empty(): continue
		r.coins=10000
		var shop:=MintIntermission.new(r,{"passives":[offer],"items":[]})
		ck(shop.buy(offer) and r.passives.get(id)=="gold","real shop buy normal gold "+id)
	for id:String in [SPLASH,BARRAGE]:
		r=make_run()
		r.passives[id]="purple"
		var trade:=MintMysteryTrade.new(r,{"rows":[{"left":{"id":id,"rarity":"purple"},"right":{"id":id,"rarity":"gold"}}]})
		trade.toggle(0)
		ck(trade.claim() and r.passives.get(id)=="gold","normal purple -> gold mystery exchange "+id)
		r=make_run()
		r.passives.sun_collector="purple"
		trade=MintMysteryTrade.new(r,{"rows":[{"left":{"id":"sun_collector","rarity":"purple"},"right":{"id":id,"rarity":"gold"}}]})
		trade.toggle(0)
		ck(trade.claim() and not r.has_passive("sun_collector") and r.has_passive(id) and r.passives[id]=="gold","different purple -> gold mystery replacement "+id)
		r=make_run()
		r.plant_loadout=["wallnut"]
		ck(not r.can_offer_passive(id,"gold"),"unchanged plant loadout eligibility "+id)
	ck(not make_run().wisdom_can_draw("fire_pea","gold"),"pure gold still gated")
	print("normal reward RNG, exact shop buy, same-family and cross-family mystery gold exchange")

func refund_profiles() -> void:
	var store:=MintBackyards.new()
	var r:=make_run()
	r.passives={SPLASH:"gold",BARRAGE:"gold"}
	r.coins=123
	var world:=MintBattle.new(r)
	var campaign:=MintCheckpoint.pack(world)
	for count in range(3):
		var index:=count+1
		var old:=store._blank(index)
		old.growth.points=7
		# A pre-existing actual paid gold leaf and a separate unrecognized future flag must survive.
		old.growth.unlocks={"xin_ya":true,"fire_pea":true,"future_legacy_marker":true}
		old.growth.extra_marker="keep"
		old.history.highest_level=10
		old.history.clears=2
		old.history.extra_marker="keep"
		old.campaign=campaign.duplicate(true)
		old.extra_marker="keep"
		if count==1: 
			old.growth.unlocks[SPLASH]=true
			old.growth.unlocks[BARRAGE]=false
		elif count==2:
			old.growth.unlocks[SPLASH]=true
			old.growth.unlocks[BARRAGE]=true
		ck(store._persist(index,old)==OK,"seed isolated legacy fixture "+str(count))
		var before_file:=FileAccess.get_file_as_string(store.yard_path(index))
		var loaded:=MintBackyards.new().load_yard(index)
		var expected:=7+count*3
		ck(loaded.growth.points==expected and not loaded.growth.unlocks.has(SPLASH) and not loaded.growth.unlocks.has(BARRAGE),"load returns refund and removes retired IDs "+str(count))
		ck(loaded.growth.unlocks.get("fire_pea",false) and loaded.growth.unlocks.get("future_legacy_marker",false) and loaded.growth.extra_marker=="keep" and loaded.history.extra_marker=="keep" and loaded.extra_marker=="keep" and loaded.history.highest_level==10 and loaded.history.clears==2,"unrelated fields untouched "+str(count))
		ck(loaded.campaign.run_state.passives==r.passives and loaded.campaign.run_state.coins==123 and loaded.campaign.seed==campaign.seed,"owned gold abilities and campaign retained "+str(count))
		var persisted:=store.read_path(store.yard_path(index))
		ck(persisted.growth.points==expected and not persisted.growth.unlocks.has(SPLASH) and not persisted.growth.unlocks.has(BARRAGE),"refund atomic disk state "+str(count))
		var after_file:=FileAccess.get_file_as_string(store.yard_path(index))
		if count==0: ck(before_file==after_file,"no unnecessary rewrite when nothing retired")
		var again:=MintBackyards.new().load_yard(index)
		ck(again.growth.points==expected and FileAccess.get_file_as_string(store.yard_path(index))==after_file,"repeat load does not repay or rewrite "+str(count))
		ck(store.nourish_leaf(index,leaf_index("market_1"))==OK,"ordinary purchase after refund")
		ck(store.load_yard(index).growth.points==expected-1,"normal save consumes exactly one once")
		var persisted_again:=MintBackyards.new().load_yard(index)
		ck(persisted_again.growth.points==expected-1 and persisted_again.campaign.run_state.passives==r.passives,"subsequent save/reload no repeated refund and gold retained")
		print("legacy ",count," paid incorrect leaves -> ",count*3," refunded once")
	# False and non-boolean markers (not a paid leaf) are removed without granting fertilizer.
	var unpaid:=store._blank(1)
	unpaid.growth.points=4
	unpaid.growth.unlocks={SPLASH:false,BARRAGE:1}
	ck(store._persist(1,unpaid)==OK and store.load_yard(1).growth.points==4 and not store.load_yard(1).growth.unlocks.has(BARRAGE),"unpaid or malformed markers do not refund")

func live_tree() -> void:
	change_scene_to_file("res://scenes/title.tscn")
	for i in 5: await process_frame
	current_scene.get_node("Stack/Play").pressed.emit()
	var game:=current_scene
	var stage:=game.get_node("Stage")
	stage.get_child(0).get_node("Yard2").pressed.emit()
	stage.get_child(0).get_node("OpenGrowth").pressed.emit()
	for i in 10: await process_frame
	var tree=stage.get_child(0)
	ck(game.mode=="growth" and tree.points==9 and tree.leaf_count==32 and tree.leaf_nodes.size()==32 and tree.mature_contours.size()==32,"real title/yard/Wisdom entry reflects refund and 32 nodes")
	ck(not tree.profile_flags.has(SPLASH) and not tree.profile_flags.has(BARRAGE),"real Wisdom UI receives cleaned flags")
	print("actual Wisdom Tree loaded with 32 interactive leaves")

func _run() -> void:
	var base:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	var temp:=OS.get_environment("TEMP").replace("\\","/").simplify_path()
	if base.get_base_dir()!=temp or not base.get_file().begins_with("MintWisdomGoldOnly-"):
		printerr("FAIL: isolated user profile required")
		quit(1)
		return
	tree_invariant()
	pools()
	refund_profiles()
	await live_tree()
	await preload("res://tests/scene_cleanup.gd").finish(self, current_scene)
	if failures==0: print("PASS gold-only Wisdom rule, pool routes, all 18 leaves, legacy 0/1/2 refunds and live tree")
	quit(1 if failures else 0)
