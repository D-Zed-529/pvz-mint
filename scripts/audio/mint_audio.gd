extends Node
class_name MintAudio

static var instance: MintAudio

const SETTINGS_PATH := "user://audio_settings.json"
const BUS_MUSIC := &"Music"
const BUS_SFX := &"SFX"
const SFX_VOICES := 20
const BGM_BASE_DB := -4.5
const BGM_PAUSE_DUCK_DB := -5.5
const AMB_BASE_DB := -13.5
const AMB_PAUSE_DUCK_DB := -6.5

const BGM_TRACKS := {
	"title":   "res://assets/audio/bgm/bgm_title.ogg",
	"battle":  "res://assets/audio/bgm/bgm_battle.ogg",
	"tense":   "res://assets/audio/bgm/bgm_tense.ogg",
	"boss":    "res://assets/audio/bgm/bgm_boss.ogg",
	"calm":    "res://assets/audio/bgm/bgm_calm.ogg",
	"shop":    "res://assets/audio/bgm/bgm_shop.ogg",
	"mystery": "res://assets/audio/bgm/bgm_mystery.ogg",
}

const AMBIENT_TRACKS := {
	"rain": "res://assets/audio/amb/amb_rain.ogg",
}

const SFX_SPECS := {
	# UI & Navigation
	"ui_click":       {"path": "res://assets/audio/sfx/ui_click.ogg",       "db": -6.0,  "cd": 35,   "pmin": 0.97, "pmax": 1.03},
	"ui_select":      {"path": "res://assets/audio/sfx/ui_select.ogg",      "db": -5.0,  "cd": 40,   "pmin": 0.96, "pmax": 1.05},
	"ui_back":        {"path": "res://assets/audio/sfx/ui_back.ogg",        "db": -6.5,  "cd": 45,   "pmin": 0.97, "pmax": 1.03},
	"ui_error":       {"path": "res://assets/audio/sfx/ui_error.ogg",       "db": -5.5,  "cd": 120,  "pmin": 0.98, "pmax": 1.02},
	"book_open":      {"path": "res://assets/audio/sfx/book_open.ogg",      "db": -5.5,  "cd": 80,   "pmin": 0.96, "pmax": 1.04},
	"speed_toggle":   {"path": "res://assets/audio/sfx/speed_toggle.ogg",   "db": -5.5,  "cd": 40,   "pmin": 1.00, "pmax": 1.00},
	# Planting, Economy & Shop
	"plant_place":    {"path": "res://assets/audio/sfx/plant_place.ogg",    "db": -3.0,  "cd": 55,   "pmin": 0.93, "pmax": 1.08},
	"shovel_dig":     {"path": "res://assets/audio/sfx/shovel_dig.ogg",     "db": -3.5,  "cd": 80,   "pmin": 0.94, "pmax": 1.06},
	"sun_collect":    {"path": "res://assets/audio/sfx/sun_collect.ogg",    "db": -4.0,  "cd": 35,   "pmin": 1.00, "pmax": 1.00},
	"coin_collect":   {"path": "res://assets/audio/sfx/coin_collect.ogg",   "db": -4.5,  "cd": 55,   "pmin": 0.96, "pmax": 1.08},
	"shop_buy":       {"path": "res://assets/audio/sfx/shop_buy.ogg",       "db": -3.5,  "cd": 60,   "pmin": 0.97, "pmax": 1.04},
	"shop_reroll":    {"path": "res://assets/audio/sfx/shop_reroll.ogg",    "db": -4.0,  "cd": 120,  "pmin": 0.96, "pmax": 1.04},
	"mystery_page":   {"path": "res://assets/audio/sfx/mystery_page.ogg",   "db": -3.5,  "cd": 55,   "pmin": 0.95, "pmax": 1.06},
	"mystery_enter":  {"path": "res://assets/audio/sfx/mystery_enter.ogg",  "db": -2.5,  "cd": 300,  "pmin": 0.99, "pmax": 1.01},
	"mystery_glow":   {"path": "res://assets/audio/sfx/mystery_glow.ogg",   "db": -4.0,  "cd": 55,   "pmin": 0.96, "pmax": 1.06},
	"mystery_seal":   {"path": "res://assets/audio/sfx/mystery_seal.ogg",   "db": -2.5,  "cd": 250,  "pmin": 0.98, "pmax": 1.02},
	"wisdom_grow":    {"path": "res://assets/audio/sfx/wisdom_grow.ogg",    "db": -2.5,  "cd": 250,  "pmin": 0.98, "pmax": 1.03},
	"trinity_grant":  {"path": "res://assets/audio/sfx/trinity_grant.ogg",  "db": -2.0,  "cd": 400,  "pmin": 0.99, "pmax": 1.01},
	# Projectiles & Elemental Shots
	"pea_shoot":      {"path": "res://assets/audio/sfx/pea_shoot.ogg",      "db": -12.0, "cd": 68,   "pmin": 0.92, "pmax": 1.10},
	"pea_fire":       {"path": "res://assets/audio/sfx/pea_fire.ogg",       "db": -10.5, "cd": 78,   "pmin": 0.93, "pmax": 1.08},
	"pea_ice":        {"path": "res://assets/audio/sfx/pea_ice.ogg",        "db": -10.5, "cd": 78,   "pmin": 0.94, "pmax": 1.08},
	"star_shoot":     {"path": "res://assets/audio/sfx/star_shoot.ogg",     "db": -11.5, "cd": 85,   "pmin": 0.92, "pmax": 1.12},
	"seed_spit":      {"path": "res://assets/audio/sfx/seed_spit.ogg",      "db": -13.5, "cd": 72,   "pmin": 0.92, "pmax": 1.14},
	"lob_throw":      {"path": "res://assets/audio/sfx/lob_throw.ogg",      "db": -8.5,  "cd": 85,   "pmin": 0.92, "pmax": 1.08},
	# Impacts, Elements & Special Plants
	"hit_soft":       {"path": "res://assets/audio/sfx/hit_soft.ogg",       "db": -7.2,  "cd": 58,   "pmin": 0.90, "pmax": 1.12},
	"hit_cone":       {"path": "res://assets/audio/sfx/hit_cone.ogg",       "db": -7.5,  "cd": 62,   "pmin": 0.92, "pmax": 1.10},
	"hit_metal":      {"path": "res://assets/audio/sfx/hit_metal.ogg",      "db": -7.0,  "cd": 62,   "pmin": 0.92, "pmax": 1.10},
	"hit_paper":      {"path": "res://assets/audio/sfx/hit_paper.ogg",      "db": -7.5,  "cd": 62,   "pmin": 0.92, "pmax": 1.10},
	"hit_seed":       {"path": "res://assets/audio/sfx/hit_seed.ogg",       "db": -9.5,  "cd": 58,   "pmin": 0.92, "pmax": 1.14},
	"hit_star":       {"path": "res://assets/audio/sfx/hit_star.ogg",       "db": -8.2,  "cd": 65,   "pmin": 0.92, "pmax": 1.10},
	"hit_corn":       {"path": "res://assets/audio/sfx/hit_corn.ogg",       "db": -8.0,  "cd": 62,   "pmin": 0.92, "pmax": 1.10},
	"hit_ice":        {"path": "res://assets/audio/sfx/hit_ice.ogg",        "db": -8.2,  "cd": 75,   "pmin": 0.94, "pmax": 1.10},
	"hit_fire":       {"path": "res://assets/audio/sfx/hit_fire.ogg",       "db": -8.0,  "cd": 75,   "pmin": 0.93, "pmax": 1.08},
	"hit_heavy":      {"path": "res://assets/audio/sfx/hit_heavy.ogg",      "db": -4.5,  "cd": 80,   "pmin": 0.92, "pmax": 1.06},
	"butter_splat":   {"path": "res://assets/audio/sfx/butter_splat.ogg",   "db": -6.0,  "cd": 95,   "pmin": 0.92, "pmax": 1.08},
	"popcorn_pop":    {"path": "res://assets/audio/sfx/popcorn_pop.ogg",    "db": -4.5,  "cd": 85,   "pmin": 0.92, "pmax": 1.10},
	"melon_splash":   {"path": "res://assets/audio/sfx/melon_splash.ogg",   "db": -5.0,  "cd": 85,   "pmin": 0.92, "pmax": 1.08},
	"melon_alloy":    {"path": "res://assets/audio/sfx/melon_alloy.ogg",    "db": -3.5,  "cd": 85,   "pmin": 0.93, "pmax": 1.08},
	"thorn_burst":    {"path": "res://assets/audio/sfx/thorn_burst.ogg",    "db": -6.5,  "cd": 100,  "pmin": 0.94, "pmax": 1.08},
	"spikeweed_poke": {"path": "res://assets/audio/sfx/spikeweed_poke.ogg", "db": -8.5,  "cd": 220,  "pmin": 0.92, "pmax": 1.12},
	"explosion":      {"path": "res://assets/audio/sfx/explosion.ogg",      "db": -2.0,  "cd": 90,   "pmin": 0.93, "pmax": 1.05},
	"jalapeno_burn":  {"path": "res://assets/audio/sfx/jalapeno_burn.ogg",  "db": -2.0,  "cd": 140,  "pmin": 0.95, "pmax": 1.05},
	"ice_sweep":      {"path": "res://assets/audio/sfx/ice_sweep.ogg",      "db": -2.5,  "cd": 140,  "pmin": 0.96, "pmax": 1.04},
	"squash_jump":    {"path": "res://assets/audio/sfx/squash_jump.ogg",    "db": -4.5,  "cd": 120,  "pmin": 0.94, "pmax": 1.08},
	"squash_slam":    {"path": "res://assets/audio/sfx/squash_slam.ogg",    "db": -2.5,  "cd": 110,  "pmin": 0.93, "pmax": 1.06},
	"potato_arm":     {"path": "res://assets/audio/sfx/potato_arm.ogg",     "db": -4.5,  "cd": 120,  "pmin": 0.94, "pmax": 1.08},
	"garlic_yuck":    {"path": "res://assets/audio/sfx/garlic_yuck.ogg",    "db": -4.5,  "cd": 240,  "pmin": 0.92, "pmax": 1.08},
	"chomper_gulp":   {"path": "res://assets/audio/sfx/chomper_gulp.ogg",   "db": -4.0,  "cd": 140,  "pmin": 0.92, "pmax": 1.08},
	"plant_revive":   {"path": "res://assets/audio/sfx/plant_revive.ogg",   "db": -3.5,  "cd": 180,  "pmin": 0.97, "pmax": 1.04},
	# Active Items
	"item_freeze":    {"path": "res://assets/audio/sfx/item_freeze.ogg",    "db": -3.0,  "cd": 160,  "pmin": 0.97, "pmax": 1.04},
	"item_time":      {"path": "res://assets/audio/sfx/item_time.ogg",      "db": -3.0,  "cd": 160,  "pmin": 0.97, "pmax": 1.04},
	"item_buff":      {"path": "res://assets/audio/sfx/item_buff.ogg",      "db": -3.5,  "cd": 120,  "pmin": 0.96, "pmax": 1.06},
	"item_water":     {"path": "res://assets/audio/sfx/item_water.ogg",     "db": -3.5,  "cd": 140,  "pmin": 0.94, "pmax": 1.06},
	"item_pumpkin":   {"path": "res://assets/audio/sfx/item_pumpkin.ogg",   "db": -3.5,  "cd": 140,  "pmin": 0.94, "pmax": 1.06},
	"item_wrench":    {"path": "res://assets/audio/sfx/item_wrench.ogg",    "db": -3.5,  "cd": 140,  "pmin": 0.95, "pmax": 1.05},
	"item_coin_roll": {"path": "res://assets/audio/sfx/item_coin_roll.ogg", "db": -3.5,  "cd": 140,  "pmin": 0.95, "pmax": 1.06},
	# Zombies, Wild Dogs, Bosses & Events
	"zombie_chomp":    {"path": "res://assets/audio/sfx/zombie_chomp.ogg",    "db": -8.0,  "cd": 180,  "pmin": 0.90, "pmax": 1.10},
	"zombie_gulp":     {"path": "res://assets/audio/sfx/zombie_gulp.ogg",     "db": -5.5,  "cd": 220,  "pmin": 0.92, "pmax": 1.08},
	"zombie_groan_1":  {"path": "res://assets/audio/sfx/zombie_groan_1.ogg",  "db": -8.5,  "cd": 3600, "pmin": 0.92, "pmax": 1.08},
	"zombie_groan_2":  {"path": "res://assets/audio/sfx/zombie_groan_2.ogg",  "db": -9.0,  "cd": 3600, "pmin": 0.94, "pmax": 1.08},
	"zombie_groan_3":  {"path": "res://assets/audio/sfx/zombie_groan_3.ogg",  "db": -8.5,  "cd": 3600, "pmin": 0.90, "pmax": 1.06},
	"zombie_fall":     {"path": "res://assets/audio/sfx/zombie_fall.ogg",     "db": -8.0,  "cd": 130,  "pmin": 0.90, "pmax": 1.12},
	"pole_vault_jump": {"path": "res://assets/audio/sfx/pole_vault_jump.ogg", "db": -5.0,  "cd": 160,  "pmin": 0.94, "pmax": 1.08},
	"miner_dig":       {"path": "res://assets/audio/sfx/miner_dig.ogg",       "db": -5.0,  "cd": 240,  "pmin": 0.92, "pmax": 1.08},
	"miner_emerge":    {"path": "res://assets/audio/sfx/miner_emerge.ogg",    "db": -4.0,  "cd": 240,  "pmin": 0.92, "pmax": 1.08},
	"dog_howl":        {"path": "res://assets/audio/sfx/dog_howl.ogg",        "db": -4.0,  "cd": 4800, "pmin": 0.94, "pmax": 1.06},
	"dog_bark":        {"path": "res://assets/audio/sfx/dog_bark.ogg",        "db": -5.0,  "cd": 1100, "pmin": 0.92, "pmax": 1.10},
	"dog_bite":        {"path": "res://assets/audio/sfx/dog_bite.ogg",        "db": -5.5,  "cd": 190,  "pmin": 0.92, "pmax": 1.10},
	"dog_yelp":        {"path": "res://assets/audio/sfx/dog_yelp.ogg",        "db": -6.5,  "cd": 300,  "pmin": 0.93, "pmax": 1.08},
	"armor_break":     {"path": "res://assets/audio/sfx/armor_break.ogg",     "db": -5.5,  "cd": 95,   "pmin": 0.92, "pmax": 1.08},
	"tombstone_rise":  {"path": "res://assets/audio/sfx/tombstone_rise.ogg",  "db": -4.0,  "cd": 220,  "pmin": 0.92, "pmax": 1.06},
	"giant_smash":     {"path": "res://assets/audio/sfx/giant_smash.ogg",     "db": -1.2,  "cd": 140,  "pmin": 0.94, "pmax": 1.04},
	"giant_roar":      {"path": "res://assets/audio/sfx/giant_roar.ogg",      "db": -2.5,  "cd": 2600, "pmin": 0.94, "pmax": 1.04},
	"imp_throw":       {"path": "res://assets/audio/sfx/imp_throw.ogg",       "db": -4.5,  "cd": 160,  "pmin": 0.94, "pmax": 1.08},
	"dancer_summon":   {"path": "res://assets/audio/sfx/dancer_summon.ogg",   "db": -3.0,  "cd": 400,  "pmin": 0.98, "pmax": 1.03},
	"writer_cut":      {"path": "res://assets/audio/sfx/writer_cut.ogg",      "db": -3.0,  "cd": 220,  "pmin": 0.95, "pmax": 1.05},
	"airdrop_land":    {"path": "res://assets/audio/sfx/airdrop_land.ogg",    "db": -6.0,  "cd": 130,  "pmin": 0.92, "pmax": 1.08},
	"paper_rip":       {"path": "res://assets/audio/sfx/paper_rip.ogg",       "db": -4.5,  "cd": 180,  "pmin": 0.94, "pmax": 1.06},
	"runner_boom":     {"path": "res://assets/audio/sfx/runner_boom.ogg",     "db": -2.5,  "cd": 140,  "pmin": 0.94, "pmax": 1.06},
	# Dynamic Pacing & Progression Stingers
	"wave_bell":      {"path": "res://assets/audio/sfx/wave_bell.ogg",      "db": -3.5,  "cd": 1200, "pmin": 0.98, "pmax": 1.02},
	"huge_wave":      {"path": "res://assets/audio/sfx/huge_wave.ogg",      "db": -2.0,  "cd": 1200, "pmin": 0.99, "pmax": 1.01},
	"boss_arrive":    {"path": "res://assets/audio/sfx/boss_arrive.ogg",    "db": -1.2,  "cd": 1400, "pmin": 0.99, "pmax": 1.01},
	"boss_phase":     {"path": "res://assets/audio/sfx/boss_phase.ogg",     "db": -1.8,  "cd": 900,  "pmin": 0.99, "pmax": 1.01},
	"stage_clear":    {"path": "res://assets/audio/sfx/stage_clear.ogg",    "db": -2.0,  "cd": 900,  "pmin": 0.99, "pmax": 1.01},
	"breach_alarm":   {"path": "res://assets/audio/sfx/breach_alarm.ogg",   "db": -1.5,  "cd": 900,  "pmin": 0.99, "pmax": 1.01},
}

var music_volume := 0.72
var sfx_volume := 0.85
var music_muted := false
var sfx_muted := false

var _bgm_a: AudioStreamPlayer
var _bgm_b: AudioStreamPlayer
var _active_bgm: AudioStreamPlayer
var _bgm_key := ""
var _bgm_tween: Tween
var _duck_tween: Tween
var _intensity_tween: Tween
var _duck_db := 0.0
var _intensity_db := 0.0
var _intensity_pitch := 1.0
var _bgm_cache: Dictionary = {}

var _amb_player: AudioStreamPlayer
var _amb_key := ""
var _amb_tween: Tween
var _amb_cache: Dictionary = {}

var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_cursor := 0
var _sfx_cache: Dictionary = {}
var _last_played_ms: Dictionary = {}
var _sun_combo := 0
var _last_sun_ms := 0
var _last_groan_ms := -999999
var _rng := RandomNumberGenerator.new()

# --- Static facade (safe under both normal runtime and --script CLI tests) ---
# The mixer keeps Ogg playback references for a few more buffers after
# stop(). Give it wall time even under a fixed simulation clock.
static func release_players(tree: SceneTree) -> void:
	if not is_instance_valid(instance): return
	for player: AudioStreamPlayer in instance.find_children("*", "AudioStreamPlayer", true, false):
		player.stop()
		player.stream = null
	var until := Time.get_ticks_msec() + 120
	while Time.get_ticks_msec() < until:
		await tree.process_frame

static func play_bgm(key: String, fade_sec := 0.65) -> void:
	if is_instance_valid(instance): instance._play_bgm(key, fade_sec)

static func stop_bgm(fade_sec := 0.50) -> void:
	if is_instance_valid(instance): instance._stop_bgm(fade_sec)

static func set_bgm_intensity(pitch_scale := 1.0, boost_db := 0.0, fade_sec := 0.85) -> void:
	if is_instance_valid(instance): instance._set_bgm_intensity(pitch_scale, boost_db, fade_sec)

static func play_ambient(key: String, fade_sec := 1.0) -> void:
	if is_instance_valid(instance): instance._play_ambient(key, fade_sec)

static func stop_ambient(fade_sec := 0.55) -> void:
	if is_instance_valid(instance): instance._stop_ambient(fade_sec)

static func set_paused_duck(paused: bool) -> void:
	if is_instance_valid(instance): instance._set_paused_duck(paused)

static func play_sfx(cue: String, extra_db := 0.0, pitch_override := -1.0) -> void:
	if is_instance_valid(instance): instance._play_sfx(cue, extra_db, pitch_override)

static func play_sun_collect() -> void:
	if is_instance_valid(instance): instance._play_sun_collect()

static func play_zombie_groan(kind: String = "normal") -> void:
	if is_instance_valid(instance): instance._play_zombie_groan(kind)

static func get_music_volume() -> float:
	return instance.music_volume if is_instance_valid(instance) else 0.72

static func get_sfx_volume() -> float:
	return instance.sfx_volume if is_instance_valid(instance) else 0.85

static func is_music_muted() -> bool:
	return instance.music_muted if is_instance_valid(instance) else false

static func is_sfx_muted() -> bool:
	return instance.sfx_muted if is_instance_valid(instance) else false

static func apply_music_volume(value: float, persist := true) -> void:
	if is_instance_valid(instance): instance.set_music_volume(value, persist)

static func apply_sfx_volume(value: float, persist := true) -> void:
	if is_instance_valid(instance): instance.set_sfx_volume(value, persist)

static func flip_music_mute() -> void:
	if is_instance_valid(instance): instance.toggle_music_mute()

static func flip_sfx_mute() -> void:
	if is_instance_valid(instance): instance.toggle_sfx_mute()

func _enter_tree() -> void:
	instance = self

func _exit_tree() -> void:
	if instance == self:
		instance = null

func _ready() -> void:
	instance = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	_ensure_buses()
	_bgm_a = _make_bgm_player("BGMDeckA")
	_bgm_b = _make_bgm_player("BGMDeckB")
	_active_bgm = _bgm_a
	var sfx_bus := _bus_name_or_master(BUS_SFX)
	_amb_player = AudioStreamPlayer.new()
	_amb_player.name = "AmbientDeck"
	_amb_player.bus = sfx_bus
	_amb_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_amb_player)
	for i in SFX_VOICES:
		var player := AudioStreamPlayer.new()
		player.name = "SFXVoice%d" % i
		player.bus = sfx_bus
		player.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(player)
		_sfx_pool.append(player)
	_load_settings()
	_apply_bus_levels()

func _ensure_buses() -> void:
	for bus_name: StringName in [BUS_MUSIC, BUS_SFX]:
		if AudioServer.get_bus_index(bus_name) < 0:
			var idx := AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, &"Master")

func _bus_name_or_master(bus_name: StringName) -> StringName:
	return bus_name if AudioServer.get_bus_index(bus_name) >= 0 else &"Master"

func _make_bgm_player(node_name: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = node_name
	player.bus = _bus_name_or_master(BUS_MUSIC)
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(player)
	return player

func _load_bgm_stream(key: String) -> AudioStream:
	if _bgm_cache.has(key):
		return _bgm_cache[key]
	if not BGM_TRACKS.has(key):
		return null
	var path: String = BGM_TRACKS[key]
	if not ResourceLoader.exists(path):
		return null
	var stream := load(path) as AudioStream
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	_bgm_cache[key] = stream
	return stream

func _load_ambient_stream(key: String) -> AudioStream:
	if _amb_cache.has(key):
		return _amb_cache[key]
	if not AMBIENT_TRACKS.has(key):
		return null
	var path: String = AMBIENT_TRACKS[key]
	if not ResourceLoader.exists(path):
		return null
	var stream := load(path) as AudioStream
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	_amb_cache[key] = stream
	return stream

func _load_sfx_stream(cue: String) -> AudioStream:
	if _sfx_cache.has(cue):
		return _sfx_cache[cue]
	if not SFX_SPECS.has(cue):
		return null
	var path: String = SFX_SPECS[cue].path
	if not ResourceLoader.exists(path):
		return null
	var stream := load(path) as AudioStream
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = false
	_sfx_cache[cue] = stream
	return stream

func _target_bgm_db() -> float:
	return BGM_BASE_DB + _duck_db + _intensity_db

func _play_bgm(key: String, fade_sec := 0.65) -> void:
	if key.is_empty():
		_stop_bgm(fade_sec)
		return
	if key == _bgm_key and _active_bgm != null and _active_bgm.playing:
		return
	var stream := _load_bgm_stream(key)
	if stream == null:
		return
	var outgoing := _active_bgm
	var incoming := _bgm_b if _active_bgm == _bgm_a else _bgm_a
	_active_bgm = incoming
	_bgm_key = key
	# Reset intensity cleanly on track switch unless caller subsequently escalates.
	_intensity_pitch = 1.0
	_intensity_db = 0.0
	if _intensity_tween != null:
		_intensity_tween.kill()
	if _bgm_tween != null:
		_bgm_tween.kill()
	incoming.stream = stream
	incoming.pitch_scale = 1.0
	var target_db := _target_bgm_db()
	if fade_sec <= 0.02:
		if outgoing != null and outgoing.playing:
			outgoing.stop()
		incoming.volume_db = target_db
		incoming.play()
		return
	incoming.volume_db = -36.0
	incoming.play()
	_bgm_tween = create_tween().set_parallel(true)
	_bgm_tween.tween_property(incoming, "volume_db", target_db, fade_sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if outgoing != null and outgoing.playing:
		_bgm_tween.tween_property(outgoing, "volume_db", -42.0, fade_sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		_bgm_tween.chain().tween_callback(outgoing.stop)

func _stop_bgm(fade_sec := 0.50) -> void:
	_bgm_key = ""
	_intensity_pitch = 1.0
	_intensity_db = 0.0
	if _intensity_tween != null:
		_intensity_tween.kill()
	if _bgm_tween != null:
		_bgm_tween.kill()
	var targets: Array[AudioStreamPlayer] = []
	for deck: AudioStreamPlayer in [_bgm_a, _bgm_b]:
		if deck != null and deck.playing:
			targets.append(deck)
	if targets.is_empty():
		return
	if fade_sec <= 0.02:
		for deck in targets:
			deck.stop()
			deck.pitch_scale = 1.0
		return
	_bgm_tween = create_tween().set_parallel(true)
	for deck in targets:
		_bgm_tween.tween_property(deck, "volume_db", -44.0, fade_sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_bgm_tween.chain().tween_callback(func() -> void:
		for deck in targets:
			if deck != _active_bgm or _bgm_key.is_empty():
				deck.stop()
				deck.pitch_scale = 1.0)

func _set_bgm_intensity(pitch_scale := 1.0, boost_db := 0.0, fade_sec := 0.85) -> void:
	var next_pitch := clampf(pitch_scale, 0.85, 1.15)
	var next_db := clampf(boost_db, -6.0, 3.5)
	if is_equal_approx(_intensity_pitch, next_pitch) and is_equal_approx(_intensity_db, next_db):
		return
	_intensity_pitch = next_pitch
	_intensity_db = next_db
	if _active_bgm == null or not _active_bgm.playing:
		return
	if _intensity_tween != null:
		_intensity_tween.kill()
	if fade_sec <= 0.02:
		_active_bgm.pitch_scale = _intensity_pitch
		_active_bgm.volume_db = _target_bgm_db()
		return
	_intensity_tween = create_tween().set_parallel(true)
	_intensity_tween.tween_property(_active_bgm, "pitch_scale", _intensity_pitch, fade_sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_intensity_tween.tween_property(_active_bgm, "volume_db", _target_bgm_db(), fade_sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _play_ambient(key: String, fade_sec := 1.0) -> void:
	if key.is_empty():
		_stop_ambient(fade_sec)
		return
	if key == _amb_key and _amb_player != null and _amb_player.playing:
		return
	var stream := _load_ambient_stream(key)
	if stream == null or _amb_player == null:
		return
	_amb_key = key
	if _amb_tween != null:
		_amb_tween.kill()
	_amb_player.stream = stream
	var target_db := AMB_BASE_DB + (AMB_PAUSE_DUCK_DB if _duck_db < -0.5 else 0.0)
	if fade_sec <= 0.02:
		_amb_player.volume_db = target_db
		_amb_player.play()
		return
	_amb_player.volume_db = -42.0
	_amb_player.play()
	_amb_tween = create_tween()
	_amb_tween.tween_property(_amb_player, "volume_db", target_db, fade_sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _stop_ambient(fade_sec := 0.55) -> void:
	_amb_key = ""
	if _amb_tween != null:
		_amb_tween.kill()
	if _amb_player == null or not _amb_player.playing:
		return
	if fade_sec <= 0.02:
		_amb_player.stop()
		return
	_amb_tween = create_tween()
	_amb_tween.tween_property(_amb_player, "volume_db", -46.0, fade_sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_amb_tween.tween_callback(func() -> void:
		if _amb_key.is_empty() and _amb_player != null:
			_amb_player.stop())

func _set_paused_duck(paused: bool) -> void:
	var next_duck := BGM_PAUSE_DUCK_DB if paused else 0.0
	if is_equal_approx(_duck_db, next_duck):
		return
	_duck_db = next_duck
	if _duck_tween != null:
		_duck_tween.kill()
	_duck_tween = create_tween().set_parallel(true)
	if _active_bgm != null and _active_bgm.playing:
		_duck_tween.tween_property(_active_bgm, "volume_db", _target_bgm_db(), 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if _amb_player != null and _amb_player.playing:
		var amb_db := AMB_BASE_DB + (AMB_PAUSE_DUCK_DB if paused else 0.0)
		_duck_tween.tween_property(_amb_player, "volume_db", amb_db, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _play_sfx(cue: String, extra_db := 0.0, pitch_override := -1.0) -> void:
	if not SFX_SPECS.has(cue):
		return
	var spec: Dictionary = SFX_SPECS[cue]
	var now_ms := Time.get_ticks_msec()
	var last_ms := int(_last_played_ms.get(cue, -999999))
	if now_ms - last_ms < int(spec.cd):
		return
	var stream := _load_sfx_stream(cue)
	if stream == null:
		return
	_last_played_ms[cue] = now_ms
	var voice := _pick_voice()
	if voice == null:
		return
	voice.stream = stream
	voice.volume_db = float(spec.db) + extra_db
	voice.pitch_scale = pitch_override if pitch_override > 0.0 else _rng.randf_range(float(spec.pmin), float(spec.pmax))
	voice.play()

func _play_sun_collect() -> void:
	var now_ms := Time.get_ticks_msec()
	if now_ms - _last_sun_ms <= 1250:
		_sun_combo = mini(_sun_combo + 1, 7)
	else:
		_sun_combo = 0
	_last_sun_ms = now_ms
	var pitch := 1.0 + _sun_combo * 0.062
	_play_sfx("sun_collect", 0.0, pitch)

func _play_zombie_groan(kind: String = "normal") -> void:
	var now_ms := Time.get_ticks_msec()
	if now_ms - _last_groan_ms < 4200:
		return
	_last_groan_ms = now_ms
	if kind == "gargantuar":
		_play_sfx("giant_roar")
		return
	if kind == "imp":
		_play_sfx("zombie_groan_2", -1.0, _rng.randf_range(1.12, 1.24))
		return
	if kind in ["buckethead", "football"]:
		_play_sfx("zombie_groan_3")
		return
	var pool := ["zombie_groan_1", "zombie_groan_2", "zombie_groan_3"]
	_play_sfx(pool[_rng.randi_range(0, pool.size() - 1)])

func _pick_voice() -> AudioStreamPlayer:
	if _sfx_pool.is_empty():
		return null
	for offset in _sfx_pool.size():
		var idx := (_sfx_cursor + offset) % _sfx_pool.size()
		if not _sfx_pool[idx].playing:
			_sfx_cursor = (idx + 1) % _sfx_pool.size()
			return _sfx_pool[idx]
	var oldest := _sfx_pool[_sfx_cursor]
	_sfx_cursor = (_sfx_cursor + 1) % _sfx_pool.size()
	return oldest

func set_music_volume(value: float, persist := true) -> void:
	music_volume = clampf(value, 0.0, 1.0)
	if music_volume > 0.001 and music_muted:
		music_muted = false
	_apply_bus_levels()
	if persist:
		_save_settings()

func set_sfx_volume(value: float, persist := true) -> void:
	sfx_volume = clampf(value, 0.0, 1.0)
	if sfx_volume > 0.001 and sfx_muted:
		sfx_muted = false
	_apply_bus_levels()
	if persist:
		_save_settings()

func toggle_music_mute() -> void:
	music_muted = not music_muted
	_apply_bus_levels()
	_save_settings()

func toggle_sfx_mute() -> void:
	sfx_muted = not sfx_muted
	_apply_bus_levels()
	_save_settings()

func _apply_bus_levels() -> void:
	_apply_single_bus(BUS_MUSIC, music_volume, music_muted)
	_apply_single_bus(BUS_SFX, sfx_volume, sfx_muted)

func _apply_single_bus(bus_name: StringName, linear: float, muted: bool) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	var silent := muted or linear <= 0.001
	AudioServer.set_bus_mute(idx, silent)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(linear, 0.001)))

func _load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var text := FileAccess.get_file_as_string(SETTINGS_PATH)
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		music_volume = clampf(float(parsed.get("music_volume", music_volume)), 0.0, 1.0)
		sfx_volume = clampf(float(parsed.get("sfx_volume", sfx_volume)), 0.0, 1.0)
		music_muted = bool(parsed.get("music_muted", false))
		sfx_muted = bool(parsed.get("sfx_muted", false))

func _save_settings() -> void:
	var file := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify({
		"music_volume": snappedf(music_volume, 0.01),
		"sfx_volume": snappedf(sfx_volume, 0.01),
		"music_muted": music_muted,
		"sfx_muted": sfx_muted,
	}))
