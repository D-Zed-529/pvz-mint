extends SceneTree

var failures := 0
const CELL := Vector2i(3,2)

func _initialize() -> void:
	call_deferred("_test")

func _expect(ok: bool,label: String) -> void:
	if ok: return
	failures += 1
	printerr("FAIL: ",label)

func _world(c: MintCatalog, buffs: Dictionary) -> MintBattle:
	var run := MintRun.new(c,731)
	run.passives = {"plant_immortality":"purple"}
	for id in buffs: run.passives[id] = buffs[id]
	var w := MintBattle.new(run)
	w.next_sky = 100000.0
	w.waves.next_regular_ms = 100000.0
	return w

func _view(w: MintBattle):
	var b = load("res://scenes/battle.tscn").instantiate()
	b.state = w
	b.paused = true
	root.add_child(b)
	b.art.update_views(0.016)
	return b

func _gray(sprite: Sprite2D) -> bool:
	var material := sprite.material as ShaderMaterial
	return material != null and material.get_shader_parameter("immortal_gray") == 1.0

func _test() -> void:
	var c := MintCatalog.from_baseline()
	# Every actual palette or upgraded portrait uses the one late grayscale
	# finish, with a colorful neighboring specimen from the same material cache.
	var cases := [
		["peashooter",{"ice_pea":"gold"}],
		["peashooter",{"fire_pea":"gold"}],
		["peashooter",{"ice_fire":"gold"}],
		["starfruit",{"cold_star":"gold"}],
		["starfruit",{"star_fire":"gold"}],
		["watermelon",{"ice_watermelon":"gold"}],
		["watermelon",{"hot_watermelon":"gold"}],
		["watermelon",{"alloy_watermelon":"gold"}],
		["wallnut",{"tall_wallnut":"gold","thorn_nut":"gold"}]
	]
	for case in cases:
		var w := _world(c,case[1])
		var revived := w.add_plant(case[0],CELL)
		var normal := w.add_plant(case[0],CELL+Vector2i.LEFT)
		revived.destroy_by_enemy(w.now)
		w.advance(0.001)
		var scene = _view(w)
		var art: Dictionary = scene.art.peeks
		_expect(_gray(art[revived.get_instance_id()].sprite), "revived final shader gray "+str(case))
		_expect(not _gray(art[normal.get_instance_id()].sprite), "normal adjacent sprite remains colored "+str(case))
		if case[0] == "peashooter":
			var material: ShaderMaterial = art[revived.get_instance_id()].sprite.material
			var expected := 3 if case[1].has("ice_fire") else (2 if case[1].has("fire_pea") else 1)
			_expect(material.get_shader_parameter("pea_element") == expected,"elemental trim remains real before composited gray")
		scene.queue_free()
		await process_frame
	# Instance-only icy/fire fusion must share exactly the same color path.
	var fusion := _world(c,{})
	var f := fusion.add_plant("peashooter",CELL)
	f.bonus_passives = ["ice_fire"]
	var fs = _view(fusion)
	var fm: ShaderMaterial = fs.art.peeks[f.get_instance_id()].sprite.material
	_expect(fm.get_shader_parameter("pea_element")==3 and not _gray(fs.art.peeks[f.get_instance_id()].sprite),"instance fusion visible in normal palette")
	f.destroy_by_enemy(fusion.now)
	fusion.advance(0.001)
	fs.art.update_views(0.016)
	fm = fs.art.peeks[f.get_instance_id()].sprite.material
	_expect(fm.get_shader_parameter("pea_element")==3 and _gray(fs.art.peeks[f.get_instance_id()].sprite),"instance fusion trim still present and neutralized")
	fs.queue_free()
	await process_frame
	# Real elemental shooters, one revived and one ordinary. Actual emitted
	# flight objects retain elemental identity, damage and colored textures.
	var b := _world(c,{"fire_pea":"gold"})
	var p := b.add_plant("peashooter",CELL)
	var n := b.add_plant("peashooter",CELL+Vector2i.DOWN)
	p.destroy_by_enemy(b.now)
	b.advance(0.001)
	var v = _view(b)
	var launch = v.art.plant_launch
	for lane in [p.cell.y,n.cell.y]:
		var z := b.add_zombie(lane,"normal",false)
		z.x = 700.0
		z.life = 10000.0
		z.max_life = 10000.0
		z.speed = 0.0
	b.advance(0.01)
	v.art.update_views(0.016)
	_expect(b.projectiles.size()==2,"actual volley from both shooters")
	if b.projectiles.size()==2:
		var a: MintProjectile = b.projectiles[0]
		var other: MintProjectile = b.projectiles[1]
		_expect(a.element=="fire" and other.element=="fire" and a.amount==other.amount,"revival does not change fire damage")
		_expect(not _gray(v.art.peeks[a.get_instance_id()].sprite) and not _gray(v.art.peeks[other.get_instance_id()].sprite),"actual detached fire projectiles remain colored")
	_expect(launch.marks.size()==2,"genuine attached muzzle flashes present")
	var gray_count := 0
	for mark: Dictionary in launch.marks:
		if mark.gray: gray_count += 1
	_expect(gray_count==1 and launch.gray_launch.material.get_shader_parameter("immortal_gray")==1.0,"only attached revived muzzle mark rendered on gray canvas")
	# Added shell and ward are local decoration, not the projectile or enemy
	# layer; their meters stay ordinary status HUD and materials stay isolated.
	for plant in [p,n]:
		plant.has_pumpkin_shell=true
		plant.pumpkin_max=100.0
		plant.shield=100.0
		plant.shield_max=100.0
		plant.mint_until=b.now+10000.0
	v.art.update_views(0.016)
	var pv: Dictionary = v.art.peeks[p.get_instance_id()]
	var nv: Dictionary = v.art.peeks[n.get_instance_id()]
	_expect(_gray(pv.overlay) and _gray(pv.mint_rim) and _gray(pv.mint_shell_rim),"attached shell and mint decoration on revived specimen")
	_expect(not _gray(nv.overlay) and not _gray(nv.mint_rim) and not _gray(nv.mint_shell_rim),"normal shield and rim remain colorful")
	v.queue_free()
	await process_frame
	# The orbit owner, not source_plant, identifies a still-attached star.
	# Detached stars of the very same owner and all downstream impact/status art
	# continue using their unaltered elemental palette and model damage.
	var stars := _world(c,{"star_fire":"gold"})
	var old := stars.add_plant("starfruit",CELL)
	var fresh := stars.add_plant("starfruit",CELL+Vector2i.UP)
	old.destroy_by_enemy(stars.now)
	stars.advance(0.001)
	for owner in [old,fresh]:
		for attached in [true,false]:
			var shot := MintProjectile.new(owner.bounds.get_center()+Vector2(45,0),owner.cell.y,50.0,owner)
			shot.type="star"
			shot.element="fire"
			shot.velocity=Vector2(100,0)
			if attached: shot.orbit_owner=owner
			stars.projectiles.append(shot)
	var sv = _view(stars)
	for shot: MintProjectile in stars.projectiles:
		var is_gray := _gray(sv.art.peeks[shot.get_instance_id()].sprite)
		_expect(is_gray == (shot.orbit_owner == old),"only anchored orbit on revived owner is gray")
		_expect(shot.element=="fire" and shot.amount==50.0,"palette code never changes simulation")
	var released: MintProjectile = stars.projectiles[0]
	released.orbit_owner=null
	sv.art.update_views(0.016)
	_expect(not _gray(sv.art.peeks[released.get_instance_id()].sprite),"orbit leaving plant immediately restores colored flight")
	sv.queue_free()
	await process_frame
	await preload("res://tests/scene_cleanup.gd").finish(self)
	if failures==0: print("PASS plant immortality all 9 palette variants, instance fusion, true fire shots and muzzle glints, attached shields/ward/orbits, detached shot color and damage")
	quit(failures)
