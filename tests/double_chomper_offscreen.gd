extends SceneTree
const Rig := preload("res://scripts/ui/double_chomper_rig.gd")
const ID := "double_chomper"
const PORTRAIT := "res://assets/portraits_v2/plants/chomper_double.png"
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
	var duel=v.get("double_chomper_rig")
	if duel==null or not duel is Node2D:return _fail("field must use skeletal figure")
	if duel.skeleton.get_bone_count()!=11 or duel.parts.size()!=8 or v.sprite.visible:return _fail("actual separate rigid parts and 11 bones required")
	if duel.heads[0].upper==duel.heads[1].upper or duel.heads[0].lower==duel.heads[1].lower:return _fail("mouth joints shared")
	if _source(battle.cards.chomper.figure.texture)!=PORTRAIT:return _fail("actual seed card portrait")
	battle._select("chomper")
	if _source(battle.preview.texture)!=PORTRAIT:return _fail("actual mouse drag portrait")
	battle._cancel()
	var mat=load("res://scripts/ui/materials.gd")
	if mat.emblem("passive",ID).resource_path!=BADGE:return _fail("real badge route")
	var front:=duel.heads[0] as Dictionary
	var rear:=duel.heads[1] as Dictionary
	var near_rear:=_enemy(p,-95)
	battle.art.update_views(.016)
	if not await _capture("01-idle-rear-enemy.png"):return _fail("idle image")
	world.advance(.001)
	world.advance(.063)
	battle.art.update_views(.016)
	if near_rear.life>0 or rear.lower.rotation-front.lower.rotation<0.20:return _fail("rear only jaw action/consume not independent")
	if not await _capture("02-rear-mouth-bite.png"):return _fail("rear bite image")
	world.advance(.3)
	battle.art.update_views(.016)
	if rear.head.scale.y<1.08 or front.head.scale.y>1.03:return _fail("rear only digest bulge")
	if not await _capture("03-rear-digest.png"):return _fail("rear digest image")
	var near_front:=_enemy(p,95)
	battle.art.update_views(.016)
	world.advance(.001)
	world.advance(.063)
	battle.art.update_views(.016)
	if near_front.life>0 or front.lower.rotation-rear.lower.rotation<0.45 or rear.head.scale.y<1.08:return _fail("front independent jaw while rear digest")
	if not await _capture("04-front-bite-rear-digest.png"):return _fail("front bite image")
	world.advance(.35)
	battle.art.update_views(.016)
	if front.head.scale.y<1.08 or rear.head.scale.y<1.08:return _fail("both digest bulge")
	if not await _capture("05-both-digest.png"):return _fail("both digest image")
	p.destroy_by_enemy(world.now)
	world.advance(.001)
	world.advance(.81)
	battle.art.update_views(.016)
	if not p.immortality_used or not p.health>0.0:return _fail("actual dual resurrection")
	for piece:Sprite2D in duel.parts:
		if piece.material==null or piece.material.get_shader_parameter("immortal_gray")!=1.0:return _fail("whole rig gray on revival: "+piece.name)
	if battle.art.peeks[ordinary.get_instance_id()].sprite.material!=null:return _fail("neighbor must keep color")
	if not await _capture("06-revived-gray.png"):return _fail("gray image")
	print("PASS native field, actual 11 bones/8 cutouts, independent rear/front bite/chew and belly, real card/drag/badge, whole rig grayscale")
	await preload("res://tests/scene_cleanup.gd").finish(self, panel)
	quit()

func _source(texture:Texture2D)->String:
	return texture.atlas.resource_path if texture is AtlasTexture else texture.resource_path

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