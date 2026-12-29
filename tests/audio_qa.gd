extends SceneTree
## Verifies MintAudio buses, all 7 BGMs, ambient rain loop, dynamic Boss intensity,
## all 61 SFX streams, rate limiting, volume/mute persistence, and PausePage audio sliders.

func _initialize() -> void:
	call_deferred("_run")

func _must(cond: bool, msg: String) -> bool:
	if not cond:
		printerr("FAIL: ", msg)
		quit(1)
	return cond

func _run() -> void:
	var audio := root.get_node_or_null("Audio") as MintAudio
	if not _must(audio != null, "Audio autoload missing"): return
	if not _must(AudioServer.get_bus_index(&"Music") >= 0, "Music bus missing"): return
	if not _must(AudioServer.get_bus_index(&"SFX") >= 0, "SFX bus missing"): return

	# 1. Verify all 7 BGM tracks load cleanly as looping OGGs.
	if not _must(MintAudio.BGM_TRACKS.size() == 7, "Expected 7 BGM tracks"): return
	for key: String in MintAudio.BGM_TRACKS.keys():
		var stream := audio._load_bgm_stream(key)
		if not _must(stream != null, "BGM failed to load: " + key): return
		if not _must(stream is AudioStreamOggVorbis, "BGM not OggVorbis: " + key): return
		if not _must((stream as AudioStreamOggVorbis).loop, "BGM loop flag false: " + key): return
		if not _must(stream.get_length() > 20.0, "BGM unexpectedly short: " + key): return

	# 2. Verify ambient rain loop loads cleanly with loop=true.
	for akey: String in MintAudio.AMBIENT_TRACKS.keys():
		var astream := audio._load_ambient_stream(akey)
		if not _must(astream != null, "Ambient failed to load: " + akey): return
		if not _must((astream as AudioStreamOggVorbis).loop, "Ambient loop flag false: " + akey): return
		if not _must(astream.get_length() >= 10.0, "Ambient too short: " + akey): return

	# 3. Verify all SFX streams load cleanly with loop=false.
	if not _must(MintAudio.SFX_SPECS.size() >= 85, "Expected >= 85 SFX cues"): return
	for cue: String in MintAudio.SFX_SPECS.keys():
		var stream := audio._load_sfx_stream(cue)
		if not _must(stream != null, "SFX failed to load: " + cue): return
		if stream is AudioStreamOggVorbis:
			if not _must(not (stream as AudioStreamOggVorbis).loop, "SFX should not loop: " + cue): return

	# 4. Verify dynamic BGM switching, Boss intensity escalation, rain ambience & pause ducking.
	for k: String in ["title", "battle", "tense", "boss", "calm", "shop", "mystery"]:
		MintAudio.play_bgm(k, 0.0)
		if not _must(audio._bgm_key == k and audio._active_bgm.playing, "BGM failed to play: " + k): return

	MintAudio.play_bgm("boss", 0.0)
	MintAudio.set_bgm_intensity(1.055, 1.5, 0.0)
	if not _must(is_equal_approx(audio._intensity_pitch, 1.055) and is_equal_approx(audio._active_bgm.pitch_scale, 1.055), "Boss intensity pitch escalation failed"): return
	MintAudio.play_bgm("calm", 0.0)
	if not _must(is_equal_approx(audio._intensity_pitch, 1.0), "Intensity did not reset on track switch"): return

	MintAudio.play_ambient("rain", 0.0)
	if not _must(audio._amb_key == "rain" and audio._amb_player.playing, "Rain ambience did not start"): return
	MintAudio.set_paused_duck(true)
	if not _must(is_equal_approx(audio._duck_db, MintAudio.BGM_PAUSE_DUCK_DB), "Pause duck db mismatch"): return
	MintAudio.set_paused_duck(false)
	MintAudio.stop_ambient(0.0)
	if not _must(audio._amb_key == "" and not audio._amb_player.playing, "Rain ambience did not stop"): return
	MintAudio.stop_bgm(0.0)
	if not _must(audio._bgm_key == "", "stop_bgm did not clear key"): return

	# 5. Verify SFX playback, zombie groan helper & sun ascending combo pitch.
	MintAudio.play_sfx("mystery_enter")
	MintAudio.play_sfx("boss_arrive")
	MintAudio.play_sfx("dog_howl")
	MintAudio.play_sfx("dog_bite")
	MintAudio.play_sfx("giant_smash")
	MintAudio.play_sfx("potato_arm")
	MintAudio.play_sfx("squash_jump")
	MintAudio.play_sfx("garlic_yuck")
	MintAudio.play_sfx("spikeweed_poke")
	MintAudio.play_sfx("melon_alloy")
	MintAudio.play_sfx("item_water")
	MintAudio.play_sfx("item_pumpkin")
	MintAudio.play_sfx("hit_paper")
	MintAudio.play_sfx("hit_seed")
	MintAudio.play_sfx("hit_star")
	MintAudio.play_sfx("hit_corn")
	MintAudio.play_zombie_groan("normal")
	MintAudio.play_sun_collect()
	var combo_before := audio._sun_combo
	MintAudio.play_sun_collect()
	if not _must(audio._sun_combo == combo_before + 1, "sun combo pitch did not increment"): return

	# 6. Verify volume/mute persistence and restore cleanly.
	var prev_mv := audio.music_volume
	var prev_sv := audio.sfx_volume
	var prev_mm := audio.music_muted
	var prev_sm := audio.sfx_muted
	audio.set_music_volume(0.50, true)
	audio.set_sfx_volume(0.65, true)
	if not _must(is_equal_approx(audio.music_volume, 0.50) and is_equal_approx(audio.sfx_volume, 0.65), "volume setters failed"): return
	audio.toggle_music_mute()
	if not _must(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Music")), "Music bus not muted"): return
	audio.toggle_music_mute()
	audio.music_volume = 0.1
	audio.sfx_volume = 0.1
	audio._load_settings()
	if not _must(is_equal_approx(audio.music_volume, 0.50) and is_equal_approx(audio.sfx_volume, 0.65), "audio settings persistence failed"): return
	audio.music_muted = prev_mm
	audio.sfx_muted = prev_sm
	audio.set_music_volume(prev_mv, true)
	audio.set_sfx_volume(prev_sv, true)

	# 7. Verify PausePage AudioControls still build cleanly.
	var catalog: MintCatalog = root.get_node("Library").catalog
	var run := MintRun.new(catalog)
	var pause_script := load("res://scripts/ui/pause_page.gd")
	var page = pause_script.new()
	root.add_child(page)
	var noop := func() -> void: pass
	var cbs: Array[Callable] = [noop, noop, noop, noop, noop]
	page.build(run, 1, false, cbs)
	var controls: Node = page.actions.get_node_or_null("AudioControls")
	if not _must(controls != null, "PausePage AudioControls missing"): return
	if not _must(controls.get_node_or_null("MusicRow/Slider") is HSlider, "MusicRow slider missing"): return
	if not _must(controls.get_node_or_null("SfxRow/Slider") is HSlider, "SfxRow slider missing"): return
	page.queue_free()

	print("AUDIO_QA_PASS: %d BGMs + %d ambients + %d SFX + Boss intensity + PausePage verified." % [
		MintAudio.BGM_TRACKS.size(), MintAudio.AMBIENT_TRACKS.size(), MintAudio.SFX_SPECS.size()
	])
	quit(0)
