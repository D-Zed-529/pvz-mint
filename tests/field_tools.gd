extends "res://tests/current_cooldown.gd"
## Six live shortcuts and board clicks. No economy or character patches.
const TOOLS := ["time_hourglass|blue","ice_shroom|gold","garlic|blue","melon_meteor|white","spikeweed|white","wrench|gold"]

func _test() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	var folder := out.replace("\\","/").simplify_path()
	var home := ProjectSettings.globalize_path("user://").simplify_path().trim_suffix("/")
	if folder.get_base_dir()!=OS.get_environment("TEMP").replace("\\","/").simplify_path() or not folder.get_file().begins_with("MintWalk-") or home!=folder.path_join("PVZ Mint Godot"): return _fail("wrong user directory")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(800,480) if args.has("small") else Vector2i(1200,720)
	var run := MintRun.new(MintCatalog.from_baseline(),121)
	run.level = 10
	run.boss_order.assign(["winged","dancer","writer"])
	run.passives = {"prepared_bag":"gold"}
	for key in TOOLS: run.add_item(key.get_slice("|",0),key.get_slice("|",1))
	if run.active_items.size()!=6: return _fail("setup")
	world = MintBattle.new(run)
	world.waves.next_regular_ms = 30000
	world.next_sky = 30000
	var boss := world.add_boss("winged",4)
	boss.x = 825.0
	var target := world.add_zombie(2,"buckethead",false)
	target.x = world.lawn.cell_rect(Vector2i(3,2)).get_center().x
	var neighbor := world.add_zombie(0,"normal",false)
	neighbor.x = target.x
	await _open_field()
	if not _snapshot("loaded"): return _fail("full tray")
	var deadline := 0.0
	var balance := run.coins
	var held := 0.0
	var hit := 0
	var cart
	var victim: MintZombie
	for i in 84:
		if i==1 and not _item(TOOLS[4],_point(Vector2i(1,0))): return _fail("thorns")
		if i==5 and not _item(TOOLS[2],_point(Vector2i(3,4))): return _fail("garlic")
		if i==8:
			if not _item(TOOLS[5],_point(Vector2i(3,3))) or world.mowers.size()!=1: return _fail("wrench")
			cart=world.mowers[0]
		if i==10:
			var last := target.x
			var pilot := boss.x
			if not _item(TOOLS[0],_point(Vector2i(5,2))): return _fail("hourglass")
			if not is_equal_approx(target.x-last,2.0*world.lawn.tile_size.x) or boss.x!=pilot or target.released_until!=world.now+1000.0: return _fail("push")
		if i==14:
			if not _item(TOOLS[1],_point(Vector2i(5,2))): return _fail("frost")
			deadline = world.now+10000.0
			if target.freeze_until!=deadline or boss.freeze_until>=world.now: return _fail("frozen boss")
		if i==17:
			victim = world.add_zombie(3,"normal",false)
			victim.x = world.lawn.origin.x + 7.0
		if i==21:
			var life := target.life
			var other := neighbor.life
			if not _item(TOOLS[3],_point(Vector2i(5,2))): return _fail("meteor")
			hit = int(life-target.life)
			if hit!=1000 or other!=neighbor.life or not run.active_items.is_empty(): return _fail("blast")
		stage.paused=i>=24 and i<28
		if i==24: held=cart.x
		var start := world.now
		stage._physics_process(1.0/30.0)
		stage._process(1.0/30.0)
		await RenderingServer.frame_post_draw
		if stage.paused and (world.now!=start or cart.x!=held): return _fail("paused wheels")
		if i==17 and (not cart.active or victim.life>0 or neighbor.life<=0): return _fail("mower")
		if i==11 and not _snapshot("field"): return _fail("field")
		if i==23 and not _snapshot("cross"): return _fail("active")
		if i==34 and not _snapshot("turf"): return _fail("settle")
	if cart.active or not cart.used or not stage.art.mower_trails.is_empty() or not stage.art.lane_payloads.meteors.is_empty():
		return _fail("retirement")
	if world.plants_planted!=0 or world.plants.size()!=2 or not world.plants.has(Vector2i(1,0)) or not world.plants.has(Vector2i(3,4)):
		return _fail("field placement")
	print("MOTION actual 6->",run.active_items.size()," items; planted count ",world.plants_planted," clock ",world.now," ice until ",deadline," meteor ",hit," coins delta ",run.coins-balance," RNG ",run.rng.state)
	print("PASS: six item hotkeys and lawn clicks, 2 placed tools, push/freeze exempt the boss, regional meteor, one paused mower, no residual trail")
	quit()

func _snapshot(label: String) -> bool:
	return root.get_texture().get_image().save_png(out.path_join(label+".png"))==OK
