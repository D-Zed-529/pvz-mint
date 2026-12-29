extends SceneTree

const ROOT:="res://assets/portraits_v2/plants/"
const PATHS := ["wallnut_thorn.png","wallnut_thorn_wear_1.png","wallnut_thorn_wear_2.png"]
# Distal portions of the nine visible source spikes, not the shell rim where
# heavy bite damage may intentionally remove a small piece.
const SPIKE_TIPS := [Rect2i(565,5,165,150),Rect2i(175,155,180,135),Rect2i(900,160,170,130),
	Rect2i(62,475,145,150),Rect2i(1030,475,160,150),Rect2i(72,827,150,122),
	Rect2i(1025,822,155,130),Rect2i(212,1040,160,138),Rect2i(888,1030,165,132)]
var failures:=0

func _initialize()->void:
	call_deferred("_test")

func _expect(ok:bool,label:String)->void:
	if ok:return
	failures+=1
	printerr("FAIL: ",label)

func _source(texture:Texture2D)->String:
	return texture.atlas.resource_path if texture is AtlasTexture else texture.resource_path

func _world(c:MintCatalog,buffs:Dictionary)->MintBattle:
	var run:=MintRun.new(c,851)
	run.plant_loadout=["wallnut","peashooter"]
	run.passives=buffs.duplicate()
	var w:=MintBattle.new(run)
	w.sun=500
	w.next_sky=100000.0
	w.waves.next_regular_ms=100000.0
	return w

func _view(w:MintBattle):
	var b=load("res://scenes/battle.tscn").instantiate()
	b.state=w
	b.paused=true
	root.add_child(b)
	b.art.update_views(0.016)
	return b

func _sprite(view,p:MintPlant)->Sprite2D:
	return view.art.peeks[p.get_instance_id()].sprite

func _mask_stats(base:Image,others:Image)->Dictionary:
	var changed:=0
	var alpha_difference:=0
	var visible:=0
	for y in base.get_height():
		for x in base.get_width():
			var a:=base.get_pixel(x,y)
			var b:=others.get_pixel(x,y)
			if a.a>0.12: visible+=1
			if (a.a>0.12)!=(b.a>0.12):alpha_difference+=1
			if a.a>0.12 and b.a>0.12 and (absf(a.r-b.r)+absf(a.g-b.g)+absf(a.b-b.b))>0.09:changed+=1
	return {"changed":changed,"alpha_difference":alpha_difference,"visible":visible}

func _tip_overlap(base:Image,stage:Image,area:Rect2i)->float:
	var union:=0
	var shared:=0
	for y in range(area.position.y,area.end.y):
		for x in range(area.position.x,area.end.x):
			var a:=base.get_pixel(x,y).a>0.12
			var b:=stage.get_pixel(x,y).a>0.12
			if a or b:union+=1
			if a and b:shared+=1
	return float(shared)/float(maxi(1,union))

func _test()->void:
	var catalog:=MintCatalog.from_baseline()
	var library:=root.get_node("Library")
	var stages:Array[AtlasTexture]=[]
	var base:Image
	for i in 3:
		var t:=MintPlantCombatArt.guard_pose(1,i)
		stages.append(t)
		_expect(_source(t)==ROOT+PATHS[i],"actual stage %d uses original aligned high spike art"%i)
		_expect(t.region==stages[0].region and t.atlas.get_size()==stages[0].atlas.get_size(),"all stages identical source canvas, crop pivot")
		var image:=t.atlas.get_image()
		if image.is_compressed(): image.decompress()
		if i==0:base=image
		else:
			var stats:=_mask_stats(base,image)
			print("THORN MASK stage=",i," changed shell color pixels=",stats.changed," silhouette differences=",stats.alpha_difference," / ",stats.visible)
			var tip_scores:=[]
			for area:Rect2i in SPIKE_TIPS:
				tip_scores.append(_tip_overlap(base,image,area))
			print("THORN NINE TIP IoU stage=",i," ",tip_scores)
			_expect(tip_scores.all(func(score:float)->bool:return score>=0.90),"all nine protruding spike tips retained at stage "+str(i))
			_expect(stats.changed>100,"real separate injured artwork "+str(i))
	_expect(stages[0]!=stages[1] and stages[1]!=stages[2],"three distinct stage resources")
	_expect(library.plant_art("wallnut_thorn")==stages[0],"shared Library portrait points to original large thorn")
	_expect(_source(MintPlantCombatArt.guard_pose(0,0))=="res://assets/combat/wallnut_shell_stages.png","ordinary wallnut unchanged")
	# Same battle view owns the field, rack card, and actual selected/drag
	# preview. Half-HP trigger must not exchange a large-spike texture for
	# an old small-spike image or create shell-chip debris at the same stage.
	var b:=_world(catalog,{"thorn_nut":"gold","thorn_burst":"gold","plant_immortality":"purple"})
	var p:=b.add_plant("wallnut",Vector2i(4,2))
	var full:=p.max_health
	var view=_view(b)
	var sprite:=_sprite(view,p)
	_expect(sprite.texture==stages[0] and view.cards.wallnut.figure.texture==stages[0],"actual fresh field and seed rack exact same large spike art")
	view._select("wallnut")
	_expect(view.preview.texture==stages[0] and view.selected=="wallnut","real selected/drag preview original art")
	view._cancel()
	p.damage(full*.49,b.now,b.run)
	view.art.update_views(.016)
	b.advance(.40)
	view.art.update_views(.016)
	var before:=sprite.texture
	_expect(before==stages[1] and sprite.material==null and view.art.plant_strikes.shell_chips.is_empty(),"settled intermediate damage stage uses real art not UV anim")
	var eater:=b.add_zombie(2,"normal",false)
	eater.x=p.bounds.end.x-1.0
	eater.life=10000.0
	eater.max_life=10000.0
	eater.speed=0.0
	eater.bite=full*.02
	eater.last_bite=b.now-eater.bite_interval
	var old_z:=eater.life
	var old_health:=p.health
	b.advance(.001)
	view.art.update_views(.016)
	_expect(p.health<full*.5 and b.projectiles.size()==8 and sprite.texture==before,"real bite crosses half, same stage exact silhouette texture, eight new spikes")
	_expect(view.art.plant_strikes.shell_chips.is_empty(),"no spike or shell detachment caused by the burst itself")
	_expect(is_equal_approx(old_z-eater.life,(old_health-p.health)*0.5),"existing gold retaliation unchanged")
	eater.x=p.bounds.end.x+400.0
	eater.last_bite=100000.0
	p.damage(p.health-full*.25,b.now,b.run)
	view.art.update_views(.016)
	_expect(sprite.texture==stages[2],"critical stage retains large spike character")
	var saved:MintBattle=MintCheckpoint.restore(catalog,MintCheckpoint.pack(b)).battle
	var restored:MintPlant=saved.plants[p.cell]
	var restore_view=_view(saved)
	_expect(_sprite(restore_view,restored).texture==stages[2],"critical original texture after saved restore")
	restore_view.queue_free()
	await process_frame
	p.destroy_by_enemy(b.now)
	b.advance(.001)
	view.art.update_views(.016)
	sprite=_sprite(view,p)
	_expect(p.immortality_used and sprite.texture==stages[0] and sprite.material.get_shader_parameter("immortal_gray")==1.0,"revived same large spikes and full health-stage gray")
	view.queue_free()
	await process_frame
	# Same original passive artwork used in actual merchant listing, not the
	# stale old combat atlas. The gold accumulated-grudge icon stays different.
	var run:=MintRun.new(catalog,91)
	run.plant_loadout=["wallnut"]
	run.coins=450
	var shop:=MintIntermission.new(run)
	shop.offers.passives=[{"kind":"passive","id":"thorn_nut","rarity":"gold","price":100}]
	var market=load("res://scenes/shop.tscn").instantiate()
	market.state=shop
	root.add_child(market)
	await process_frame
	var card=market.market_cards.passives[0][0]
	_expect(_source(card.portrait.texture)==ROOT+PATHS[0],"actual thorn_nut merchant uses same original large-spike character")
	market.queue_free()
	await process_frame
	# Tall thorn and regular tall guards retain their existing separate art and
	# bounds; this restoration is deliberately limited to ordinary thorn.
	for passives in [{"tall_wallnut":"gold"},{"tall_wallnut":"gold","thorn_nut":"gold","thorn_burst":"gold"}]:
		var high:=_world(catalog,passives)
		var h:=high.add_plant("wallnut",Vector2i(4,2))
		var hv=_view(high)
		var stem: String="wallnut_tall_thorn" if passives.has("thorn_nut") else "wallnut_tall"
		var hp:=h.max_health
		var old_bounds:=h.bounds
		_expect(_source(_sprite(hv,h).texture)==ROOT+stem+".png","unchanged tall original "+stem)
		h.damage(h.max_health*.51,high.now,high.run)
		hv.art.update_views(.016)
		_expect(_source(_sprite(hv,h).texture)==ROOT+stem+"_wear_1.png","unchanged tall mid-stage "+stem)
		h.damage(h.max_health*.25,high.now,high.run)
		hv.art.update_views(.016)
		_expect(_source(_sprite(hv,h).texture)==ROOT+stem+"_wear_2.png","unchanged tall critical "+stem)
		_expect(h.max_health==hp and h.bounds==old_bounds and h.tall_wallnut,"tall HP/bounds unchanged")
		if passives.has("thorn_burst"):_expect(high.projectiles.size()==8,"tall spiked wallnut still triggers eight")
		hv.queue_free()
		await process_frame
	if failures==0:print("PASS large thorn source, aligned silhouettes, rack/drag/shop, same-stage burst, retaliation, critical restore, immortal gray, unchanged tall/normal")
	quit(failures)
