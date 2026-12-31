extends Control
class_name MintBattleView

signal next_requested(won: bool)
signal pause_requested
signal developer_requested

const WRITER_NOTICE := "作家审稿中 · 暂停种植"
const WRITER_ENDLESS_NOTICE := "作家审稿中 · 避开标红区种植"
const FIRST_PLANT_NOTICE := "选择一格草坪种下植物"
const PICKUP_NOTICE := "鼠标移过阳光即可拾取"
const ITEM_CURSOR_TOP := 84.0
const SUN_ICON := preload("res://assets/effects/sunshine.png")
const COIN_ICON := preload("res://assets/effects/coin.png")
const BossFinish := preload("res://scripts/ui/boss_finish.gd")

var state: MintBattle
var projection: MintLawnProjection
var selected := ""
var item_key := ""
var digging := false
var paused := false
var suspended := false
var developer_spawn := ""
var developer_spawn_count := 1
var cards: Dictionary = {}
var notice_until := 0.0
var launch_standalone := false
var first_sun_tip := false
var breach_scene: MintBreachView
var tool_pointer := Vector2.INF
var _boss_audio_entered := false
var _boss_audio_enraged := false
var _boss_audio_cleared := false
var _endless_announced_bosses: Dictionary = {}
var _last_boss_arrive_ms := -999999
var _mower_fired_count := 0
var _last_dog_howl_ms := -999999
var _next_ambient_vocal_ms := 0
var _bound_window: Window
var _audio_connections: Array[Array] = []
var _finish_handled := false
var time_atmosphere: ColorRect

@onready var art: MintBattleArt = $Actors
@onready var preview: TextureRect = $Preview
@onready var board: MintLawnCanvas = $Board
@onready var hud: MintBattleHud = $Readout/HUD

func _ready() -> void:
	launch_standalone = state == null
	if state == null: state = MintBattle.new(MintRun.new(Library.catalog))
	projection = MintLawnProjection.new(state.lawn)
	board.projection = projection
	board.queue_redraw()
	hud.build(state, $SeedRackLip)
	_bound_window = get_window()
	if _bound_window != null and not _bound_window.mouse_exited.is_connected(_on_window_mouse_exited):
		_bound_window.mouse_exited.connect(_on_window_mouse_exited)
	cards = hud.cards
	hud.seed_chosen.connect(_select)
	hud.item_chosen.connect(_select_item)
	hud.shovel_chosen.connect(_toggle_shovel)
	hud.bag_toggle.pressed.connect(func() -> void:
		if state.run.tools_folded: item_key = "")
	hud.help_requested.connect(_open_pause)
	hud.speed_cycled.connect(_cycle_speed)
	MintFittedWalkerArt.warm_combat()
	art.connect_model(state, projection)
	_build_time_of_day_atmosphere()
	if state.has_modifier("overcast"):
		# Atmospheric overcast cloud shadows + fine rain above the lawn, below HUD.
		var cloud_shadow := ColorRect.new()
		cloud_shadow.name = "OvercastShade"
		cloud_shadow.color = Color.WHITE
		var weather := ShaderMaterial.new()
		weather.shader = preload("res://ui/shaders/overcast_weather.gdshader")
		cloud_shadow.material = weather
		cloud_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cloud_shadow.z_index = 300
		add_child(cloud_shadow)
		cloud_shadow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	state.wave_notice.connect(_notice)
	state.battle_finished.connect(_finished)
	state.sun_credited.connect(_sun_received)
	state.coin_credited.connect(_coin_received)
	_bind_audio()
	_init_battle_audio()
	resized.connect(_sync_widescreen)
	_sync_widescreen()
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--capture-battle" and i + 1 < args.size():
			_demo()
			_capture(args[i + 1])

func _build_time_of_day_atmosphere() -> void:
	time_atmosphere = ColorRect.new()
	time_atmosphere.name = "TimeOfDayAtmosphere"
	time_atmosphere.color = Color.WHITE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://ui/shaders/garden_time_of_day.gdshader")
	var lvl: int = state.run.level if state != null and state.run != null else 1
	var act := 0
	var prog := 0.0
	if state != null and state.endless:
		act = 3
		prog = 1.0
	elif lvl <= 10:
		act = 0
		prog = clampf(float(lvl - 1) / 9.0, 0.0, 1.0)
	elif lvl <= 20:
		act = 1
		prog = clampf(float(lvl - 11) / 9.0, 0.0, 1.0)
	else:
		act = 2
		prog = clampf(float(lvl - 21) / 9.0, 0.0, 1.0)
	mat.set_shader_parameter("act", act)
	mat.set_shader_parameter("progress", prog)
	mat.set_shader_parameter("sunrise_flash", 0.0)
	var backdrop: TextureRect = get_node_or_null("Backdrop")
	if backdrop != null and backdrop.material is ShaderMaterial:
		var bmat := backdrop.material as ShaderMaterial
		bmat.set_shader_parameter("act", act)
		bmat.set_shader_parameter("act_progress", prog)
	time_atmosphere.material = mat
	time_atmosphere.mouse_filter = Control.MOUSE_FILTER_IGNORE
	time_atmosphere.z_index = 295
	add_child(time_atmosphere)
	time_atmosphere.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _sync_widescreen() -> void:
	if projection == null or hud == null: return
	var vw := maxf(1000.0, get_viewport_rect().size.x)
	var shift_x := floorf((vw - 1000.0) * 0.5)
	projection.set_shift_x(shift_x)
	board.queue_redraw()
	var backdrop: TextureRect = get_node_or_null("Backdrop")
	if backdrop != null and backdrop.material is ShaderMaterial:
		(backdrop.material as ShaderMaterial).set_shader_parameter("lawn_shift_x", shift_x)
	$SeedRackLip.position.x = shift_x
	hud.apply_widescreen(vw, shift_x)

func _add_icon(texture: Texture2D, box: Rect2) -> TextureRect:
	return hud._add_icon(texture, box)

func _cycle_speed() -> void:
	if state == null or state.run == null or paused or suspended or state.done: return
	var cur := state.run.battle_speed
	var next_spd := 1.5 if is_equal_approx(cur, 1.0) else (2.0 if is_equal_approx(cur, 1.5) else 1.0)
	state.run.battle_speed = next_spd
	hud.set_speed_display(next_spd)
	var pitch := 1.0 if is_equal_approx(next_spd, 1.0) else (1.15 if is_equal_approx(next_spd, 1.5) else 1.32)
	MintAudio.play_sfx("speed_toggle", 0.0, pitch)

func _on_window_mouse_exited() -> void:
	tool_pointer = Vector2.INF

func _connect_audio(sig: Signal, cb: Callable) -> void:
	sig.connect(cb)
	_audio_connections.append([sig, cb])

func _unbind_audio() -> void:
	for pair: Array in _audio_connections:
		var sig: Signal = pair[0]
		var cb: Callable = pair[1]
		if is_instance_valid(sig.get_object()) and sig.is_connected(cb):
			sig.disconnect(cb)
	_audio_connections.clear()

func _exit_tree() -> void:
	if is_instance_valid(_bound_window) and _bound_window.mouse_exited.is_connected(_on_window_mouse_exited):
		_bound_window.mouse_exited.disconnect(_on_window_mouse_exited)
	_bound_window = null
	_unbind_audio()
	MintAudio.stop_ambient(0.35)
	MintAudio.set_bgm_intensity(1.0, 0.0, 0.25)

func _init_battle_audio() -> void:
	if state == null: return
	_boss_audio_entered = false
	_boss_audio_enraged = false
	_boss_audio_cleared = false
	_endless_announced_bosses.clear()
	_last_boss_arrive_ms = -999999
	_mower_fired_count = 0
	_last_dog_howl_ms = -999999
	_next_ambient_vocal_ms = Time.get_ticks_msec() + 5500
	for m: Dictionary in state.mowers:
		if bool(m.get("used", false)): _mower_fired_count += 1
	# Overcast stages are cloudy/gloomy without rain; keep amb_rain.ogg archived on disk.
	MintAudio.stop_ambient(0.4)
	if state.has_modifier("dog_pack"):
		_last_dog_howl_ms = Time.get_ticks_msec()
		MintAudio.play_sfx("dog_howl")
	# Determine starting phase BGM cleanly (also handles resumed mid-battle saves!).
	var live_boss := _find_live_boss()
	if live_boss != null:
		_boss_audio_entered = true
		MintAudio.play_bgm("boss", 0.55)
		if live_boss.max_life > 0.0 and live_boss.life <= live_boss.max_life * 0.50:
			_boss_audio_enraged = true
			MintAudio.set_bgm_intensity(1.055, 1.5, 0.6)
	elif state.endless or not state.waves.boss_kind.is_empty() or not state.elite_id.is_empty() or state.waves.final_wave_started():
		MintAudio.play_bgm("tense", 0.65)
	else:
		MintAudio.play_bgm("battle", 0.65)

func _find_live_boss() -> MintZombie:
	if state == null: return null
	for z: MintZombie in state.zombies:
		if z.boss and z.id in state.t.BOSS_TYPES and z.life > 0.0:
			return z
	return null

func _update_boss_music_tension() -> void:
	if state == null or state.done:
		return
	var used_mowers := 0
	for m: Dictionary in state.mowers:
		if bool(m.get("used", false)): used_mowers += 1
	if used_mowers > _mower_fired_count:
		_mower_fired_count = used_mowers
		MintAudio.play_sfx("item_wrench", 1.0)
		MintAudio.play_sfx("jalapeno_burn", -5.5, 1.38)
	if not _boss_audio_entered:
		_tick_ambient_zombie_vocals()
		return
	var boss := _find_live_boss()
	if boss != null:
		if not _boss_audio_enraged and boss.max_life > 0.0 and boss.life <= boss.max_life * 0.50:
			_boss_audio_enraged = true
			MintAudio.play_sfx("boss_phase")
			if boss.id == "gargantuar":
				MintAudio.play_sfx("giant_roar")
			MintAudio.set_bgm_intensity(1.055, 1.5, 1.1)
	elif not _boss_audio_cleared:
		_boss_audio_cleared = true
		MintAudio.set_bgm_intensity(1.0, 0.0, 0.9)
	_tick_ambient_zombie_vocals()

func _tick_ambient_zombie_vocals() -> void:
	if state == null or state.done or state.zombies.is_empty():
		return
	var now_ms := Time.get_ticks_msec()
	if now_ms < _next_ambient_vocal_ms:
		return
	var living: Array[MintZombie] = []
	for z: MintZombie in state.zombies:
		if z.life > 0.0 and z.targetable():
			living.append(z)
	if living.is_empty():
		_next_ambient_vocal_ms = now_ms + 3000
		return
	_next_ambient_vocal_ms = now_ms + randi_range(6800, 10800)
	var speaker := living[randi_range(0, living.size() - 1)]
	if speaker.id == "wild_dog":
		if now_ms - _last_dog_howl_ms >= 12000:
			_last_dog_howl_ms = now_ms
			MintAudio.play_sfx("dog_howl", -1.5)
		else:
			MintAudio.play_sfx("dog_bark", -1.0)
	else:
		MintAudio.play_zombie_groan(speaker.id)

func _bind_audio() -> void:
	_connect_audio(state.plant_placed, func(_p: MintPlant) -> void: MintAudio.play_sfx("plant_place"))
	_connect_audio(state.shroom_evolved, func(_p: MintPlant, stage: int) -> void:
		MintAudio.play_sfx("plant_revive", -1.0, 0.96 + float(stage) * 0.07))
	_connect_audio(state.shroom_fume, func(_p: MintPlant, stage: int, _r: float, _a: Rect2) -> void:
		MintAudio.play_sfx("ice_sweep" if stage >= 4 else "pea_shoot", -3.0, 0.72 if stage >= 4 else 0.65))
	_connect_audio(state.zombie_hypnotized, func(_z: MintZombie) -> void:
		MintAudio.play_sfx("mystery_glow", -1.0, 1.12))
	_connect_audio(state.plant_dug, func(_p: MintPlant) -> void: MintAudio.play_sfx("shovel_dig"))
	_connect_audio(state.plant_revived, func(_p: MintPlant) -> void: MintAudio.play_sfx("plant_revive"))
	_connect_audio(state.plant_release, func(p: MintPlant, shots: Array[MintProjectile]) -> void:
		if p.id == "sunflower":
			MintAudio.play_sfx("seed_spit")
		elif p.id == "starfruit":
			MintAudio.play_sfx("star_shoot")
		elif p.id == "coffee_shroom":
			MintAudio.play_sfx("seed_spit", -2.5, 0.88 if p.shroom_stage == 1 else 1.04)
		elif p.id == "peashooter":
			var elem := shots[0].element if not shots.is_empty() else "normal"
			if elem in ["fire", "ice_fire"]:
				MintAudio.play_sfx("pea_fire")
			elif elem == "ice":
				MintAudio.play_sfx("pea_ice")
			else:
				MintAudio.play_sfx("pea_shoot"))
	_connect_audio(state.plant_fired, func(p: MintPlant) -> void:
		if p.id in ["corn_thrower", "watermelon"]:
			MintAudio.play_sfx("lob_throw")
		elif p.id == "squash":
			MintAudio.play_sfx("squash_jump"))
	_connect_audio(state.potato_armed, func(_p: MintPlant) -> void: MintAudio.play_sfx("potato_arm"))
	_connect_audio(state.garlic_repel, func(_p: MintPlant, _z: MintZombie) -> void: MintAudio.play_sfx("garlic_yuck"))
	_connect_audio(state.spikeweed_hit, func(_p: MintPlant, _z: MintZombie) -> void: MintAudio.play_sfx("spikeweed_poke"))
	_connect_audio(state.gold_drop, func(_at: Vector2, _amount: int) -> void: MintAudio.play_sfx("coin_collect", 0.5, 1.08))
	_connect_audio(state.plant_impact, func(kind: String, _p: MintPlant, _g: Vector2, _a: Array[Rect2], _d: float) -> void:
		if kind == "squash":
			MintAudio.play_sfx("squash_slam")
		elif kind in ["cherry", "mine", "nut_blast"]:
			MintAudio.play_sfx("explosion")
		else:
			MintAudio.play_sfx("hit_heavy"))
	_connect_audio(state.pepper_sweep, func(_c: Vector2i, _r: Array[int], cold: bool) -> void:
		MintAudio.play_sfx("ice_sweep" if cold else "jalapeno_burn"))
	_connect_audio(state.melon_impact, func(_c: Vector2i, _a: Rect2) -> void:
		MintAudio.play_sfx("melon_splash", 1.5)
		MintAudio.play_sfx("explosion", -2.0))
	_connect_audio(state.projectile_contact, func(kind: String, elem: String, pos: Vector2, _dir: Vector2, _small: bool) -> void:
		if kind == "thorn_burst":
			MintAudio.play_sfx("thorn_burst")
			return
		var armor := _armor_near(pos)
		if armor == "metal":
			MintAudio.play_sfx("hit_metal")
		elif armor == "cone":
			MintAudio.play_sfx("hit_cone")
		elif armor == "paper":
			MintAudio.play_sfx("hit_paper")
		elif elem == "ice":
			MintAudio.play_sfx("hit_ice")
		elif elem in ["fire", "ice_fire"]:
			MintAudio.play_sfx("hit_fire")
		elif kind == "sunflower_seed":
			MintAudio.play_sfx("hit_seed")
		elif kind == "star":
			MintAudio.play_sfx("hit_star")
		else:
			MintAudio.play_sfx("hit_soft")
		if armor != "" and elem == "ice":
			MintAudio.play_sfx("hit_ice", -5.0)
		elif armor != "" and elem in ["fire", "ice_fire"]:
			MintAudio.play_sfx("hit_fire", -5.0))
	_connect_audio(state.corn_landed, func(variant: String, _pos: Vector2, _lane: int, target: MintZombie) -> void:
		if variant == "butter":
			MintAudio.play_sfx("butter_splat")
		elif variant == "popcorn":
			MintAudio.play_sfx("popcorn_pop")
		elif target == null:
			MintAudio.play_sfx("hit_corn", -6.5, 0.84)
		else:
			var armor := _armor_of(target)
			if armor == "metal":
				MintAudio.play_sfx("hit_metal", -1.5)
			elif armor == "cone":
				MintAudio.play_sfx("hit_cone", -1.5)
			elif armor == "paper":
				MintAudio.play_sfx("hit_paper", -1.5)
			else:
				MintAudio.play_sfx("hit_corn"))
	_connect_audio(state.watermelon_solid_landed, func(_pos: Vector2, _cell: Vector2i, color: String) -> void:
		if color == "alloy" or state.run.has_passive("alloy_watermelon"):
			MintAudio.play_sfx("melon_alloy")
		else:
			MintAudio.play_sfx("melon_splash", 0.0, 1.12)
		if color == "ice":
			MintAudio.play_sfx("hit_ice", -2.5)
		elif color in ["fire", "ice_fire"]:
			MintAudio.play_sfx("hit_fire", -2.5))
	_connect_audio(state.watermelon_element_landed, func(_pos: Vector2, _cell: Vector2i, elem: String) -> void:
		MintAudio.play_sfx("melon_splash")
		if elem == "ice":
			MintAudio.play_sfx("hit_ice", -2.5)
		elif elem in ["fire", "ice_fire"]:
			MintAudio.play_sfx("hit_fire", -2.5))
	_connect_audio(state.status_spread, func(family: String, _src: Vector2, _rid: int) -> void:
		if family == "fire":
			MintAudio.play_sfx("hit_fire", -4.5)
		elif family == "ice":
			MintAudio.play_sfx("hit_ice", -4.5))
	_connect_audio(state.hammer_contact, func(_g: MintZombie, _p: MintPlant, _d: bool) -> void:
		MintAudio.play_sfx("giant_smash"))
	_connect_audio(state.imp_thrown, func(_g: MintZombie, _imp: MintZombie) -> void:
		MintAudio.play_sfx("imp_throw"))
	_connect_audio(state.edge_imp_thrown, func(_imp: MintZombie, _origin: Vector2) -> void:
		MintAudio.play_sfx("imp_throw", -1.5))
	_connect_audio(state.dance_summon, func(_lead: MintZombie, _arriving: Array[MintZombie]) -> void:
		MintAudio.play_sfx("dancer_summon"))
	_connect_audio(state.writer_cut, func(_p: MintPlant, _commit: float) -> void:
		MintAudio.play_sfx("writer_cut"))
	_connect_audio(state.tombstone_spawn, func(_c: Vector2i, _z: MintZombie) -> void:
		MintAudio.play_sfx("tombstone_rise"))
	_connect_audio(state.effect, func(id: String, _center: Vector2, _sz: Vector2, _sec: float) -> void:
		if id == "airdrop_dust":
			MintAudio.play_sfx("airdrop_land")
		elif id == "newspaper_shard":
			MintAudio.play_sfx("paper_rip")
		elif id == "runner_soot":
			MintAudio.play_sfx("runner_boom"))
	_connect_audio(state.chomper_bite, func(_p: MintPlant, _prey: MintZombie) -> void:
		MintAudio.play_sfx("chomper_gulp"))
	_connect_audio(state.rear_chomper_bite, func(_p: MintPlant, _prey: MintZombie) -> void:
		MintAudio.play_sfx("chomper_gulp"))
	_connect_audio(state.plant_bitten, func(_p: MintPlant, eater: MintZombie) -> void:
		if eater != null and eater.id == "wild_dog":
			MintAudio.play_sfx("dog_bite")
		else:
			MintAudio.play_sfx("zombie_chomp"))
	_connect_audio(state.plant_eaten, func(_p: MintPlant, eater: MintZombie) -> void:
		if eater != null and eater.id == "wild_dog":
			MintAudio.play_sfx("zombie_gulp", -2.0, 1.12)
		else:
			MintAudio.play_sfx("zombie_gulp"))
	_connect_audio(state.zombie_spawned, func(z: MintZombie) -> void:
		if z == null: return
		if z.id == "wild_dog":
			var now_ms := Time.get_ticks_msec()
			if now_ms - _last_dog_howl_ms >= 9000:
				_last_dog_howl_ms = now_ms
				MintAudio.play_sfx("dog_howl")
			else:
				MintAudio.play_sfx("dog_bark")
		elif z.id == "gargantuar":
			MintAudio.play_sfx("giant_roar")
		elif z.id == "miner" and z.mining == "burrowing":
			MintAudio.play_sfx("miner_dig")
		else:
			MintAudio.play_zombie_groan(z.id))
	_connect_audio(state.zombie_defeated, func(fallen: MintZombie) -> void:
		if fallen == null: return
		if fallen.id == "wild_dog":
			MintAudio.play_sfx("dog_yelp")
		elif fallen.id == "gargantuar":
			MintAudio.play_sfx("giant_roar", -1.5, 0.78)
			MintAudio.play_sfx("zombie_fall", 2.0, 0.72)
		elif fallen.lethal_source not in ["cherry_bomb", "potato_mine", "jalapeno", "popcorn", "runner_soot", "friendly_explosion"]:
			MintAudio.play_sfx("zombie_fall", 0.0, 1.18 if fallen.id == "imp" else -1.0))
	_connect_audio(state.pole_vault_jumped, func(_z: MintZombie, barred: bool) -> void:
		MintAudio.play_sfx("pole_vault_jump", 0.0, 0.90 if barred else -1.0))
	_connect_audio(state.miner_phase, func(_z: MintZombie, phase: String) -> void:
		if phase == "emerge":
			MintAudio.play_sfx("miner_emerge")
		elif phase == "burrow":
			MintAudio.play_sfx("miner_dig"))
	_connect_audio(state.waves.wave_warning, func(_num: int) -> void:
		MintAudio.play_sfx("wave_bell"))
	_connect_audio(state.waves.wave_started, func(number: int) -> void:
		if state.waves.boss_kind.is_empty():
			MintAudio.play_sfx("huge_wave")
			MintAudio.play_bgm("tense", 0.85)
		elif number == 1:
			MintAudio.play_sfx("huge_wave"))
	_connect_audio(state.waves.boss_queued, func(kind: String) -> void:
		var was_entered := _boss_audio_entered
		_boss_audio_entered = true
		if state.endless:
			var now_ms := Time.get_ticks_msec()
			var first_seen := not bool(_endless_announced_bosses.get(kind, false))
			if first_seen:
				_endless_announced_bosses[kind] = true
				_last_boss_arrive_ms = now_ms
				MintAudio.play_sfx("boss_arrive")
			elif now_ms - _last_boss_arrive_ms >= 25000:
				_last_boss_arrive_ms = now_ms
				MintAudio.play_sfx("boss_arrive", -2.5)
			if not was_entered:
				MintAudio.play_bgm("boss", 0.55)
		else:
			MintAudio.play_sfx("boss_arrive")
			MintAudio.play_bgm("boss", 0.55))

func _armor_of(z: MintZombie) -> String:
	if z == null or z.life <= 0.0:
		return ""
	var p := z.portrait()
	if p in ["buckethead", "buckethead_damaged", "football"]:
		return "metal"
	if p in ["conehead", "conehead_damaged"]:
		return "cone"
	if p == "newspaper":
		return "paper"
	return ""

func _armor_near(world_pos: Vector2) -> String:
	for z: MintZombie in state.zombies:
		var armor := _armor_of(z)
		if armor.is_empty():
			continue
		if z.bounds(state.lawn).grow(26.0).has_point(world_pos):
			return armor
	return ""

func _physics_process(delta: float) -> void:
	if paused or suspended: return
	var pointer := projection.world_at(get_local_mouse_position())
	var speed := state.run.battle_speed if state != null and state.run != null else 1.0
	if speed <= 1.01:
		state.advance(delta, pointer)
	else:
		# Split accelerated ticks into two equal substeps so collision & projectile physics stay exact.
		var half := delta * speed * 0.5
		state.advance(half, pointer)
		if not state.done: state.advance(half, pointer)

func _process(delta: float) -> void:
	var speed := state.run.battle_speed if state != null and state.run != null else 1.0
	if not paused and not suspended:
		art.update_views(delta * speed)
		_update_boss_music_tension()
	var seed_locked := state.last_stand_active()
	if seed_locked and not state.done:
		if hud.notice.text in [PICKUP_NOTICE, FIRST_PLANT_NOTICE]: hud.notice.text = ""
		if not selected.is_empty():
			selected = ""
			hud.show_seed_lock()
	hud.update_readout(delta, selected, item_key, digging, paused or suspended)
	hud.crowd.sync(state, projection)
	if not seed_locked and not paused and not suspended and not first_sun_tip and state.run.level == 1 and state.collected_sun == 0:
		for drop: MintSun in state.suns:
			if drop.state == "waiting":
				first_sun_tip = true
				_notice(PICKUP_NOTICE, 3000.0)
				var spot := projection.point(drop.position)
				if spot.y < 125.0 and absf(spot.x - size.x * 0.5) < 160.0:
					# Give a central first-row flower and its pickup room on the same strip.
					hud.notice.size.x = 218.0
					hud.notice.position.x = 462.0 if spot.x < 405.0 else 99.0
				break
	var writer_msg := WRITER_ENDLESS_NOTICE if state.endless else WRITER_NOTICE
	if state.writer_busy():
		hud.notice.position = MintBattleHud.WRITER_BOX.position
		hud.notice.size = MintBattleHud.WRITER_BOX.size
		hud.notice.text = writer_msg
	elif not state.done and not paused and (state.now >= notice_until or hud.notice.text in [WRITER_NOTICE, WRITER_ENDLESS_NOTICE]):
		hud.notice.text = ""
		hud.notice.position = MintBattleHud.NOTICE_BOX.position
		hud.notice.size = MintBattleHud.NOTICE_BOX.size
	var mouse := get_local_mouse_position()
	var cell := state.lawn.cell_at(projection.world_at(mouse))
	var in_field := state.lawn.contains(cell)
	var active := not paused and not suspended and not state.done
	if active and state.run.level == 1 and state.plants_planted == 0:
		if selected != "" and hud.notice.text.is_empty():
			_notice(FIRST_PLANT_NOTICE, INF)
		elif selected == "" and hud.notice.text == FIRST_PLANT_NOTICE:
			_notice("", 0.0)
	var viable := active and in_field and selected != "" and state.can_plant(selected, cell)
	var fate_cursor := active and state.is_fate() and selected != ""
	preview.visible = viable or fate_cursor
	var marked := active and in_field and (selected != "" or digging)
	var empty := not state.plants.has(cell)
	var valid := (not empty) if digging else viable
	board.show_tile(cell if marked else Vector2i(-1, -1), marked and valid)
	if fate_cursor:
		_hold_fate_mark(mouse)
	elif preview.visible:
		var box := state.lawn.cell_rect(cell)
		var base := Vector2(floorf(box.get_center().x), box.end.y - 20.0)
		var look_key := MintSeedLooks.portrait(selected, state.run)
		if selected == "coffee_shroom" and state.can_evolve_shroom(cell):
			var existing: MintPlant = state.plants[cell]
			look_key = MintBattle.shroom_art_for(existing.shroom_stage + 1)
		_set_seed_preview(look_key)
		var limits := art.plant_extent(selected, look_key)
		var native_size := preview.texture.get_size()
		preview.size = native_size * minf(limits.x / native_size.x, limits.y / native_size.y)
		preview.position = projection.point(base) - Vector2(preview.size.x * 0.5, preview.size.y)
	# Keep the same safe play strip for tools, shovel and developer preview.
	var pointer_zone := Rect2(0.0, ITEM_CURSOR_TOP, size.x, MintLawnProjection.SCREEN_RECT.end.y - 1.0 - ITEM_CURSOR_TOP)
	var pointer := tool_pointer if tool_pointer.is_finite() else mouse
	hud.reveal_road(projection, pointer, delta, digging or item_key != "" or not active)
	hud.held.visible = false
	if active and (digging or item_key != "" or developer_spawn != "") and pointer_zone.has_point(pointer):
		_held_preview(pointer, pointer_zone)

func _held_preview(pointer: Vector2, play_strip: Rect2) -> void:
	var obstacles := hud.preview_obstacles()
	for plate: Rect2 in obstacles:
		if plate.has_point(pointer): return
	var extent := hud.held.size
	var offset := Vector2(12, 9)
	if pointer.x + offset.x + extent.x > play_strip.end.x: offset.x = -extent.x - 8.0
	if pointer.y + offset.y + extent.y > play_strip.end.y: offset.y = -extent.y - 8.0
	var box := Rect2((pointer + offset).clamp(play_strip.position, play_strip.end - extent), extent)
	for plate: Rect2 in obstacles:
		if not box.intersects(plate): continue
		if plate.position.x >= projection.area(state.lawn.rect).end.x:
			box.position.x = plate.position.x - extent.x - 3.0
		else:
			box.position.y = plate.end.y + 3.0 if plate.position.y < 150.0 else plate.position.y - extent.y - 3.0
	if hud.hint.visible and box.intersects(hud.hint.get_rect()): return
	hud.held.position = box.position - hud.position
	hud.held.texture = hud.shovel_texture.texture if digging else (MintMaterials.compact_emblem("item", item_key.get_slice("|", 0))
		if item_key != "" else MintZombieVisuals.preview(developer_spawn, _zombie_art_id(developer_spawn)))
	if not digging and item_key.is_empty() and not developer_spawn.is_empty():
		BossFinish.ink(hud.held, hud.held.texture)
	else:
		BossFinish.clear(hud.held)
	hud.held.show()


func _zombie_art_id(id: String) -> String:
	if id == "backup_dancer": return id
	for entry: Array in state.t.DEVELOPER_ZOMBIE_CHOICES:
		if entry[0] == id: return entry[2]
	return "zombie"

func _select_item(index: int) -> void:
	if suspended or paused or state.done: return
	if MintItems.remaining_cooldown(state) > 0.0:
		MintAudio.play_sfx("ui_error")
		return
	var keys := state.run.active_items.keys()
	if index < 0 or index >= keys.size(): return
	var key: String = keys[index]
	if item_key.begins_with("copy_glove|"):
		_use_item(Vector2.ZERO, "", key)
		return
	var previous := item_key
	_cancel()
	item_key = "" if previous == key else key
	MintAudio.play_sfx("ui_select" if item_key != "" else "ui_back")

func _select(id: String) -> void:
	if item_key.begins_with("watering_can|"):
		_use_item(Vector2.ZERO, id)
		return
	item_key = ""
	if not state.can_select(id):
		MintAudio.play_sfx("ui_error")
		cards[id].rejected()
		if state.last_stand_active(): hud.show_seed_lock()
		elif state.sun < state.card_cost(id) and state.remaining_cooldown(id) <= 0.0: hud.insufficient()
		return
	_clear_developer_spawn()
	selected = id if id != selected else ""
	digging = false
	hud.shovel.set_pressed_no_signal(false)
	MintAudio.play_sfx("ui_select" if selected != "" else "ui_back")
	if selected != "":
		_set_seed_preview()

func _hold_fate_mark(mouse: Vector2) -> void:
	_set_seed_preview()
	preview.size = Vector2(79, 79)
	preview.position = mouse - preview.size * 0.5

func _set_seed_preview(portrait_override: String = "") -> void:
	if state.is_fate():
		preview.texture = MintBattleHud.FATE_MARK
		preview.material = null
		return
	var key := portrait_override if not portrait_override.is_empty() else MintSeedLooks.portrait(selected, state.run)
	preview.texture = art._trimmed(MintBattleArt.PLANTS + key)
	preview.material = MintSeedLooks.display_finish(selected, state.run, preview.texture)

func _use_item(pos: Vector2, card: String = "", target: String = "") -> void:
	var before := state.run.coins
	var used_id := item_key.get_slice("|", 0)
	if MintItems.activate_in_battle(state, item_key, pos, card, target):
		match used_id:
			"ice_shroom": MintAudio.play_sfx("item_freeze")
			"time_hourglass": MintAudio.play_sfx("item_time")
			"wrench": MintAudio.play_sfx("item_wrench")
			"watering_can": MintAudio.play_sfx("item_water")
			"pumpkin": MintAudio.play_sfx("item_pumpkin")
			"lucky_coin", "coin_magnet": MintAudio.play_sfx("item_coin_roll")
			"sun_battery": MintAudio.play_sun_collect()
			"melon_meteor", "garlic", "spikeweed": pass
			_: MintAudio.play_sfx("item_buff")
		if item_key.begins_with("lucky_coin|") and state.run.coins == before:
			hud.wallet.acknowledge_empty_roll(state.now)
		hud.tool_used(item_key)
		item_key = ""
	else:
		MintAudio.play_sfx("ui_error")
		var cell := state.lawn.cell_at(pos)
		match used_id:
			"pumpkin":
				var plant: MintPlant = state.plants.get(cell)
				_notice("南瓜罩无法再加固" if plant != null and plant.is_live_plant() else "请选择一株植物")
			"fertilizer":
				var plant: MintPlant = state.plants.get(cell)
				if plant != null and plant.is_live_plant() and plant.id in ["sunflower", "peashooter"]:
					_notice("这份肥料不能延长效果")
				else:
					_notice("请选择向日葵或豌豆射手")
			"wrench":
				_notice("该行已有小推车" if state.lawn.contains(cell) else "请选择草坪上的一行")
			"watering_can":
				_notice("这张卡已经就绪" if card != "" else "请选择冷却中的植物卡")
			"first_aid":
				var plant: MintPlant = state.plants.get(cell)
				_notice("植物生命已满" if plant != null and plant.is_live_plant() else "请选择受伤的植物")
			"ice_shroom", "time_hourglass":
				_notice("当前没有可用目标")

func _toggle_shovel() -> void:
	item_key = ""
	_clear_developer_spawn()
	digging = hud.shovel.button_pressed
	selected = ""
	MintAudio.play_sfx("ui_select" if digging else "ui_back")

func _cancel() -> void:
	selected = ""
	digging = false
	item_key = ""
	_clear_developer_spawn()
	hud.shovel.set_pressed_no_signal(false)

func _clear_developer_spawn() -> void:
	developer_spawn = ""
	developer_spawn_count = 1

func _notice(value: String, duration := 1800.0) -> void:
	hud.notice.position = MintBattleHud.NOTICE_BOX.position
	hud.notice.size = MintBattleHud.NOTICE_BOX.size
	hud.notice.text = value
	notice_until = state.now + duration

func _finished(won: bool) -> void:
	if _finish_handled: return
	_finish_handled = true
	MintAudio.stop_ambient(0.50)
	MintAudio.set_bgm_intensity(1.0, 0.0, 0.30)
	if won:
		MintAudio.play_sfx("stage_clear")
		MintAudio.play_bgm("calm", 0.90)
		_notice("黎明破晓，守住了庭院！" if (not state.endless and state.run.level >= int(state.t.CAMPAIGN_LEVELS)) else "守住了庭院！")
		if not state.endless and state.run.level >= int(state.t.CAMPAIGN_LEVELS) and is_instance_valid(time_atmosphere) and time_atmosphere.material is ShaderMaterial:
			var mat := time_atmosphere.material as ShaderMaterial
			var tw := create_tween()
			tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("sunrise_flash", v), 0.0, 1.0, 0.55).set_trans(Tween.TRANS_SINE)
			await tw.finished
		next_requested.emit(true)
		return
	MintAudio.play_sfx("breach_alarm")
	MintAudio.stop_bgm(0.25)
	_cancel()
	var layer := CanvasLayer.new()
	layer.layer = 3
	add_child(layer)
	breach_scene = MintBreachView.new()
	breach_scene.intruder = state.intruder
	layer.add_child(breach_scene)
	breach_scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await breach_scene.finished
	breach_scene = null
	layer.queue_free()
	next_requested.emit(false)

func _sun_received(_value: int) -> void:
	MintAudio.play_sun_collect()
	if hud.notice.text == PICKUP_NOTICE: hud.notice.text = ""

func _coin_received(value: int, position: Vector2) -> void:
	MintAudio.play_sfx("coin_collect")
	hud.credit("coin", value, projection.point(position))

func _open_pause() -> void:
	if state.intruder != null: return
	if launch_standalone:
		paused = not paused
		_notice("已暂停" if paused else "", 0.0)
	else: pause_requested.emit()

func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		tool_pointer = get_global_transform_with_canvas().affine_inverse() * event.position
		# Buttons consume right clicks before _unhandled_input sees them.
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed \
				and not (paused or suspended or state.done):
			if selected != "" or digging or item_key != "": MintAudio.play_sfx("ui_back")
			_cancel()
			get_viewport().set_input_as_handled()
		return
	if suspended or not event is InputEventKey or not event.pressed or event.echo: return
	if is_instance_valid(breach_scene) and event.keycode != KEY_F11: return
	if event.keycode >= KEY_1 and event.keycode <= KEY_6:
		_select_item(event.keycode - KEY_1)
		get_viewport().set_input_as_handled()
		return
	match event.keycode:
		KEY_F11:
			if launch_standalone:
				get_window().mode = Window.MODE_WINDOWED if get_window().mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
			else: return
		KEY_ESCAPE:
			if launch_standalone: get_tree().change_scene_to_file("res://scenes/title.tscn")
			else: pause_requested.emit()
		KEY_K:
			if event.ctrl_pressed: developer_requested.emit()
			else: return
		KEY_Q:
			if paused or state.done or hud.shovel.disabled: return
			hud.shovel.set_pressed_no_signal(not digging)
			_toggle_shovel()
		KEY_TAB:
			if paused or state.done: return
			_cycle_speed()
		KEY_P, KEY_SPACE: _open_pause()
		_: return
	get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if suspended or paused or state.done or not event is InputEventMouseButton or not event.pressed: return
	if event.button_index == MOUSE_BUTTON_LEFT:
		var canvas_point := get_global_transform_with_canvas().affine_inverse() * (event as InputEventMouseButton).position
		if canvas_point.y < ITEM_CURSOR_TOP: return
		for plate: Rect2 in hud.preview_obstacles():
			if plate.has_point(canvas_point): return
		var point := projection.world_at(canvas_point)
		var cell := state.lawn.cell_at(point)
		if developer_spawn != "":
			if state.lawn.contains(cell):
				_place_developer_group(point.x, cell.y)
		elif item_key != "":
			_use_item(point)
		elif digging and state.shovel(point):
			_cancel()
		elif selected != "":
			if state.plant_seed(selected, cell):
				cards[selected].planted()
				if hud.notice.text == FIRST_PLANT_NOTICE: _notice("", 0.0)
				selected = ""
			elif state.lawn.contains(cell):
				MintAudio.play_sfx("ui_error")
				cards[selected].rejected()
				if state.sun < state.card_cost(selected): hud.insufficient()

func _place_developer_group(center_x: float, row: int) -> void:
	var start := 0.0
	var step := float(state.t.ZOMBIE_SPAWN_MIN_SPACING)
	for i in developer_spawn_count:
		var z: MintZombie
		if developer_spawn == "backup_dancer":
			var host := MintZombie.new("dancer", row, state.run)
			z = MintZombieActions.add_dancer(host, "front", state)
			state.waves.record_spawn()
		elif developer_spawn in state.t.BOSS_TYPES:
			z = state.add_boss(developer_spawn, row)
		else:
			z = state.add_zombie(row, developer_spawn)
		if i == 0:
			start = center_x - floorf(z.width * 0.5)
			var min_x := state.lawn.origin.x
			if developer_spawn in ["dancer", "backup_dancer"]:
				min_x = MintZombieActions.dancer_spawn_x(min_x, state)
				start = maxf(start, min_x)
			if developer_spawn_count > 1:
				var max_x := state.lawn.rect.end.x - z.width
				step = minf(step, (max_x - min_x) / (developer_spawn_count - 1))
				start = clampf(start, min_x, max_x - step * (developer_spawn_count - 1))
		var offset := start + step * i - z.x
		z.x += offset
		for follower: MintZombie in z.followers.values():
			follower.x = MintZombieActions.dancer_spawn_x(follower.x + offset, state)

func _demo() -> void:
	state.waves.next_regular_ms = 30000
	state.now = 23000
	state.next_sky = state.now + 3500.0
	state.sun = 125
	state.run.coins = 13
	state.run.add_item("mint", "blue")
	state.cooldowns.peashooter = state.now + 3200
	for order: Array in [["sunflower", 0, 0], ["sunflower", 0, 1], ["peashooter", 1, 1], ["peashooter", 2, 3], ["wallnut", 5, 1], ["corn_thrower", 2, 2], ["starfruit", 2, 4], ["potato_mine", 6, 0]]:
		state.add_plant(order[0], Vector2i(order[1], order[2]))
	for order: Array in [["conehead", 1, 622], ["normal", 1, 754], ["buckethead", 2, 733], ["normal", 3, 547], ["imp", 4, 806], ["pole_vault", 0, 842]]:
		var z := state.add_zombie(order[1], order[0])
		z.x = order[2]
	state.spawn_sun(Vector2(218, 197), 197)
	state.spawn_sun(Vector2(362, 459), 459)

func _capture(path: String) -> void:
	await get_tree().create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	var result := get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit(result)


