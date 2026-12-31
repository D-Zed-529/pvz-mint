extends SceneTree
const Rig := preload("res://scripts/ui/double_chomper_rig.gd")
const ID := "double_chomper"
const BADGE := "res://assets/ui/passive_badges/double_chomper.png"
var panel:SubViewport
var folder:String
var world:MintBattle
var battle
func _initialize()->void:
	root.hide()
	call_deferred("_run")
func _run()->void:
	folder=OS.get_cmdline_user_args()[0]
	if not Rig.available():return _fail("approved separate anatomical parts absent")
	panel=SubViewport.new()
	panel.size=Vector2i(1200,720)
	panel.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(panel)
	var run:=MintRun.new(MintCatalog.from_baseline(),432)
	run.passives={ID:"purple","plant_immortality":"purple"}
	run.plant_loadout=["peashooter","sunflower","wallnut","squash","cherry_bomb","potato_mine","chomper","jalapeno","starfruit","corn_thrower"]
	world=MintBattle.new(run)
	world.next_sky=100000.0
	world.sun=500
	world.waves.next_regular_ms=100000.0
	battle=load("res://scenes/battle.tscn").instantiate()
	battle.state=world
	battle.paused=true
	panel.add_child(battle)
	var p:=world.add_plant("chomper",Vector2i(4,2))
	var ordinary:=world.add_plant("wallnut",Vector2i(7,1))
	world.advance(.3)
	battle.art.update_views(.016)
	var v:Dictionary=battle.art.peeks[p.get_instance_id()]
	var pair:Array=v.pair
	if pair.size()!=2 or v.sprite.visible:return _fail("two live heads required")
	var front:Sprite2D=pair[0].sprite
	var rear:Sprite2D=pair[1].sprite
	var source:Texture2D=root.get_node("Library").plant_art("chomper")
	var single:=MintPlantCombatArt.pair_head(source)
	var leaves:Sprite2D=v.pair_root
	if not leaves.is_visible_in_tree() or leaves.position.x!=0.0 or leaves.texture!=MintPlantCombatArt.PAIR_LEAVES:return _fail("one centered leaf cluster")
	var roots:=0
	for child in v.node.find_children("*","Sprite2D",true,false):
		if child.is_visible_in_tree() and child.texture==leaves.texture:roots+=1
	if roots!=1 or single.get_size()!=source.get_size() or single.get_image().get_used_rect().end.y>source.get_height()*0.72:return _fail("heads without duplicate roots")
	if front.texture!=single or rear.texture!=single:return _fail("both sides use the live single head")
	var extent:Vector2=battle.art.plant_extent("chomper","chomper")
	var fit:=minf(extent.x/single.get_width(),extent.y/single.get_height())
	for side in pair:
		if not side.stem.is_visible_in_tree() or not leaves.get_rect().has_point(leaves.to_local(side.stem.global_position)):return _fail("both stems anchored in shared leaves")
		var matrix:Transform2D=v.node.global_transform.affine_inverse()*side.sprite.global_transform
		if not is_equal_approx(matrix.x.length(),fit*0.8) or not is_equal_approx(matrix.y.length(),fit*0.8):return _fail("80 percent on each axis")
		if (matrix.determinant()<0.0)!=(side.sprite==rear):return _fail("only rear is mirrored")
	if pair[0].foot.position.x<=0 or not pair[0].foot.position.is_equal_approx(-pair[1].foot.position):return _fail("symmetric heads")
	var portrait:Texture2D=root.get_node("Library").plant_art("chomper_double")
	if portrait.get_width()<=single.get_width() or portrait.get_height()!=single.get_height():return _fail("mirrored heads in preview")
	if battle.cards.chomper.figure.texture!=portrait:return _fail("actual seed card portrait")
	battle._select("chomper")
	if battle.preview.texture!=portrait:return _fail("actual mouse drag portrait")
	battle._cancel()
	var mat=load("res://scripts/ui/materials.gd")
	if mat.emblem("passive",ID).resource_path!=BADGE:return _fail("real badge route")
	var near_rear:=_enemy(p,-95)
	battle.art.update_views(.016)
	if not await _capture("01-idle-rear-enemy.png"):return _fail("idle image")
	world.advance(.001)
	world.advance(.063)
	battle.art.update_views(.016)
	if near_rear.life>0 or rear.texture!=MintPlantCombatArt.pair_head(MintPlantCombatArt.chomp_pose(0)) or front.texture!=single:return _fail("rear only jaw action/consume not independent")
	if not await _capture("02-rear-mouth-bite.png"):return _fail("rear bite image")
	world.advance(.3)
	battle.art.update_views(.016)
	if rear.texture!=MintPlantCombatArt.pair_head(MintPlantCombatArt.chomp_pose(2)) or front.texture!=single or not _holding(rear):return _fail("rear only digest bulge")
	if not await _capture("03-rear-digest.png"):return _fail("rear digest image")
	var near_front:=_enemy(p,95)
	battle.art.update_views(.016)
	world.advance(.001)
	world.advance(.063)
	battle.art.update_views(.016)
	if near_front.life>0 or front.texture!=MintPlantCombatArt.pair_head(MintPlantCombatArt.chomp_pose(0)) or not _holding(rear):return _fail("front independent jaw while rear digest")
	if not await _capture("04-front-bite-rear-digest.png"):return _fail("front bite image")
	world.advance(.35)
	battle.art.update_views(.016)
	if not _holding(front) or not _holding(rear):return _fail("both digest bulge")
	if not await _capture("05-both-digest.png"):return _fail("both digest image")
	p.destroy_by_enemy(world.now)
	world.advance(.001)
	world.advance(.81)
	battle.art.update_views(.016)
	if not p.immortality_used or not p.health>0.0:return _fail("actual dual resurrection")
	for piece:Sprite2D in [front,rear,leaves,pair[0].stem,pair[1].stem]:
		if piece.material==null or piece.material.get_shader_parameter("immortal_gray")!=1.0:return _fail("whole rig gray on revival: "+piece.name)
	if battle.art.peeks[ordinary.get_instance_id()].sprite.material!=null:return _fail("neighbor must keep color")
	if not await _capture("06-revived-gray.png"):return _fail("gray image")
	print("PASS native field, one shared base, two 80% single heads, one mirrored, independent rear/front bite/chew and belly, real card/drag/badge, whole rig grayscale")
	await preload("res://tests/scene_cleanup.gd").finish(self, panel)
	quit()

func _holding(sprite:Sprite2D)->bool:
	var hand:=sprite.get_node_or_null("Mouthful") as Sprite2D
	return sprite.texture==MintPlantCombatArt.pair_head(MintPlantCombatArt.chomp_pose(2)) and hand!=null and hand.is_visible_in_tree()

func _enemy(p:MintPlant,offset:float)->MintZombie:
	var z:=world.add_zombie(p.cell.y,"normal",false)
	z.x=p.bounds.get_center().x+offset-z.width*.5
	z.speed=0.0
	return z
func _capture(filename:String)->bool:
	await process_frame
	await process_frame
	RenderingServer.force_draw(false)
	var im:=panel.get_texture().get_image()
	return not im.is_empty() and im.save_png(folder.path_join(filename))==OK
func _fail(reason:String)->void:
	printerr("FAIL: ",reason)
	quit(1)