extends SceneTree
## Fixed model ticks, not real sleeps. Each case uses a newly seeded battle.
const BITERS := ["normal", "conehead", "buckethead", "football", "newspaper", "backup_dancer", "dancer", "imp", "miner", "worker_normal", "worker_conehead", "worker_buckethead"]
const DT := 1.0 / 60.0
var errors := 0

func _initialize() -> void:
	call_deferred("_run")

func _expect(ok: bool, label: String) -> void:
	if ok: return
	errors += 1
	printerr("FAIL: ", label)

func _world() -> MintBattle:
	var run := MintRun.new(MintCatalog.from_baseline(), 671)
	var battle := MintBattle.new(run)
	battle.next_sky = 60000.0
	battle.waves.next_regular_ms = 60000.0
	return battle

func _edge(z: MintZombie, world: MintBattle, plant: MintPlant) -> void:
	var body := z.bounds(world.lawn)
	z.x += plant.bounds.get_center().x - body.get_center().x

func _interval(z: MintZombie) -> float:
	if z.has_method("bite_interval_ms"): return float(z.call("bite_interval_ms"))
	return z.bite_interval

func _sample(z: MintZombie, w: MintBattle, p: MintPlant, label: String) -> bool:
	var hp := p.health
	var shield := p.shield
	var last := z.visual_bite_at
	w.advance(DT)
	var change := p.health < hp or p.shield < shield
	_expect((last != z.visual_bite_at) == change, label+" only actual HP/shield change marks bite")
	if change: _expect(is_equal_approx(z.visual_bite_at,w.now), label+" marker equals damage tick")
	return change

func _regular(id: String, row: int, rage := false) -> void:
	var w := _world()
	var z := w.add_zombie(row,id,false)
	if id == "miner" or z.worker: z.mining = "surface"
	var p := w.add_plant("wallnut", Vector2i(4,row))
	_edge(z,w,p)
	p.health = 12000.0
	p.shield = maxf(z.bite * 1.5, 200.0)
	if rage: z.life = z.max_life * 0.2
	var hits := PackedFloat64Array()
	var old_hp := p.health
	for j in 1000:
		if _sample(z,w,p,id):
			hits.append(w.now)
			if hits.size() == 1: _expect(p.health == old_hp and p.shield > 0.0,id+" first contact is full shield absorption")
			if hits.size() >= 3: break
	_expect(hits.size() == 3,id+" produced three real impacts")
	var interval := _interval(z)
	if z.worker: _expect(is_equal_approx(interval,4000.0),id+" native 4 second cooldown")
	elif id=="imp": _expect(is_equal_approx(interval, 1500.0) and z.bite == float(w.t.ZOMBIE_ATTACK_DAMAGE), "imp fast cadence and original per-bite damage")
	else:
		if not rage: _expect(is_equal_approx(interval,float(w.t.ZOMBIE_ATTACK_INTERVAL)),id+" original non-worker cooldown")
		else: _expect(z.upgraded and is_equal_approx(interval,floorf(float(w.t.ZOMBIE_ATTACK_INTERVAL)/float(w.t.NEWSPAPER_RAGE_MULTIPLIER))),"enraged newspaper preserves original rage cooldown")
	for j in range(1,hits.size()):
		_expect(absf(hits[j]-hits[j-1]-interval) <= 17.0,id+" real attack-to-attack interval")
	print("BITER ",id," rage=",rage," row=",row," interval=",interval," hits=",hits)

func _worker_wait() -> void:
	var w := _world()
	var z := w.add_zombie(1,"worker_normal",false)
	var cell := Vector2i(1,1)
	w.sun = 90000
	w.run.plant_loadout.assign(["wallnut"])
	# Choose the hitbox center then keep the worker underground through placement.
	var body := z.bounds(w.lawn)
	z.x += w.lawn.cell_rect(cell).get_center().x - body.get_center().x
	z.mining = "emerging"
	z.mining_until = 700.0
	_expect(w.plant_seed("wallnut",cell),"real plant_seed inserts plant above worker")
	var p: MintPlant = w.plants.get(cell)
	if p == null: return
	var surface := -1.0
	var impact := -1.0
	var seen := false
	for i in 420:
		seen = _sample(z,w,p,"worker emerge")
		if surface < 0.0 and z.mining == "surface": surface = w.now
		if seen:
			impact = w.now
			break
	_expect(surface >= 700.0 and impact >= surface+4000.0-0.1 and impact <= surface+4017.0, "emergence waits one fresh 4s cooldown")
	print("WORKER wait: surface=",surface," first hit=",impact)

func _worker_overlap() -> void:
	for kind in ["worker_normal","worker_conehead","worker_buckethead"]:
		var w := _world()
		while w.now < 4800.0: w.advance(DT)
		var z := w.add_zombie(2,kind,false)
		z.mining = "surface"
		var tile := Vector2i(4,2)
		z.x = w.lawn.cell_rect(tile).get_center().x - z.width * 0.5
		w.sun = 900
		w.run.plant_loadout.assign(["wallnut"])
		var planted := w.now
		_expect(w.plant_seed("wallnut",tile),kind+" on-surface plant placement")
		var p: MintPlant = w.plants.get(tile)
		if p == null: continue
		_expect(p.bounds.intersects(z.bounds(w.lawn)) and z.last_bite == planted,
			kind+" overlap starts a new cooldown, not a bite")
		var hit := -1.0
		for i in 300:
			if _sample(z,w,p,kind+" overlap surface"):
				hit = w.now
				break
		_expect(absf(hit-planted-4000.0) <= 17.0,kind+" plant inside body waits 4 seconds")
		print("OVERLAP ",kind," planted=",planted," first_hit=",hit)

func _not_bites(row: int) -> void:
	for id in ["writer","gargantuar","exploder"]:
		var w := _world()
		var p := w.add_plant("wallnut",Vector2i(4,row))
		var z := w.add_zombie(row,id,false)
		_edge(z,w,p)
		var mark := z.visual_bite_at
		for i in 600:
			w.advance(DT)
			_expect(z.visual_bite_at == mark,id+" special attack never emits bite marker")
			if p.health <= 0.0 or z.life <= 0.0: break
		_expect(p.health <= 0.0 or z.life <= 0.0,id+" actually exercised special attack")

func _vault() -> void:
	var w := _world()
	var z := w.add_zombie(0,"pole_vault",false)
	var over := w.add_plant("wallnut",Vector2i(5,0))
	var bite := w.add_plant("wallnut",Vector2i(2,0))
	z.x = over.bounds.end.x+54.0
	var safe_hp := over.health
	var hit := false
	for i in 900:
		_expect(over.health == safe_hp,"first vaulted plant is not bitten")
		hit = _sample(z,w,bite,"post-vault")
		if hit: break
	_expect(z.upgraded and z.action_at < 0.0 and hit,"pole vaulter landed and bit the actual next plant")

func _frozen() -> void:
	var w := _world()
	var z := w.add_zombie(3,"buckethead",false)
	var p := w.add_plant("wallnut",Vector2i(4,3))
	_edge(z,w,p)
	p.mint_until = 800.0
	z.freeze_until = 1000.0
	var after := false
	for i in 270:
		var bit := _sample(z,w,p,"frozen then resumed")
		if w.now < 1000.0: _expect(not bit,"freeze never deals bite damage")
		elif bit: after = true; break
	_expect(after,"resumes biting after thaw")
	var pause_hp := p.health
	var pause_at := z.visual_bite_at
	var t := w.now
	w.advance(0.0)
	_expect(w.now == t and p.health == pause_hp and z.visual_bite_at == pause_at,"zero simulation timestep does not advance bite")

func _immune() -> void:
	var w := _world()
	var z := w.add_zombie(2,"normal",false)
	var p := w.add_plant("wallnut",Vector2i(4,2))
	_edge(z,w,p)
	p.mint_until = 3200.0
	var attempted := false
	var start_hp := p.health
	var start_mark := z.visual_bite_at
	for i in 190:
		var cd := z.last_bite
		_expect(not _sample(z,w,p,"immune plant"),"immune plant takes no damage")
		if z.last_bite != cd: attempted = true
	_expect(attempted and z.attacking and p.health == start_hp and z.visual_bite_at == start_mark,
		"rejected damage advances attack cooldown but never produces a bite marker")
func _live_pause() -> void:
	var w := _world()
	var z := w.add_zombie(2,"normal",false)
	var p := w.add_plant("wallnut",Vector2i(4,2))
	_edge(z,w,p)
	while w.now < 1960.0: w.advance(DT)
	var view = load("res://scenes/battle.tscn").instantiate()
	view.state = w
	view.paused = true
	root.add_child(view)
	var hp := p.health
	var mark := z.visual_bite_at
	var t := w.now
	for i in 12: await physics_frame
	_expect(w.now == t and p.health == hp and z.visual_bite_at == mark,"battle-view pause holds the real clock and HP")
	view.paused = false
	for i in 10: await physics_frame
	_expect(w.now > t and p.health < hp and z.visual_bite_at > mark,"battle-view unpause restores real damage and cue")
	view.queue_free()
func _thrown_imp() -> void:
	var w := _world()
	var p := w.add_plant("wallnut",Vector2i(4,2))
	var g := w.add_boss("gargantuar",2,false)
	# Use game action (health gate, signal and placement), not a forged Imp.
	g.x = p.bounds.end.x + w.lawn.tile_size.x * w.t.GARGANTUAR_THROW_DISTANCE + 5.0
	g.life = g.max_life * 0.27
	var emitted: Array[MintZombie] = []
	w.imp_thrown.connect(func(_giant: MintZombie, from_throw: MintZombie) -> void: emitted.append(from_throw))
	w.advance(DT)
	_expect(emitted.size()==1,"giant rule emits an actual imp throw")
	if emitted.is_empty(): return
	var z := emitted[0]
	g.life = 0.0
	var marks: Array[float] = []
	for j in 470:
		var hp := p.health
		if _sample(z,w,p,"thrown imp"):
			_expect(hp-p.health==float(w.t.ZOMBIE_ATTACK_DAMAGE),"thrown imp damage stays unchanged")
			marks.append(w.now)
		if marks.size()>=3: break
	_expect(marks.size()==3,"thrown imp makes three real hits")
	for j in range(1, marks.size()):
		_expect(absf(marks[j]-marks[j-1]-1500.0)<=17.0,"thrown imp uses 1.5 seconds from construction")
	print("THROWN_IMP ",marks," ms interval=",z.bite_interval)

func _old_save() -> void:
	var w := _world()
	for id in ["worker_normal","worker_conehead","worker_buckethead","normal","newspaper","imp"]:
		var z := w.add_zombie(1,id,false)
		z.last_bite = 321.125
		z.bite_interval = 1000.0 if id == "newspaper" else 2000.0
		z.upgraded = id == "newspaper"
	w.now = 1321.125
	var serialized := MintCheckpoint.pack(w)
	var restored := MintCheckpoint.restore(w.run.catalog,serialized)
	var b: MintBattle = restored.get("battle")
	_expect(b != null and b.zombies.size() == 6,"in-memory old Godot checkpoint restores")
	if b == null: return
	for z in b.zombies:
		if z.id=="imp":
			_expect(z.bite_interval == 1500.0 and absf(b.now-z.last_bite-750.0)<0.01,"older live Imp keeps mid-bite progress at new interval")
			continue
		var desired := 4000.0 if z.worker else (1000.0 if z.id == "newspaper" else 2000.0)
		_expect(z.bite_interval == desired and z.last_bite == 321.125,z.id+" migration updates worker only, keeps last bite")
		if z.id == "newspaper": _expect(z.upgraded,"restored newspaper stays enraged")
func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var small := args.has("small")
	root.size = Vector2i(800,480) if small else Vector2i(1200,720)
	for id in BITERS: _regular(id,0 if small else 1)
	_regular("newspaper",0 if small else 1,true)
	_worker_wait()
	_worker_overlap()
	_vault()
	_frozen()
	_immune()
	_old_save()
	_thrown_imp()
	await _live_pause()
	_not_bites(0 if small else 1)
	print("bite_sync_qa errors=",errors," at ",root.size)
	quit(int(errors > 0))
