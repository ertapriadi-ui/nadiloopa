extends Node
## Studio multi-genre audio manager (v4.1.0) for Master, Music, SFX, and UI buses
## with dual-deck crossfading, context-aware Jukebox radio, studio DSP, sidechain ducking,
## and anti-robotic tactile Foley humanization.

signal jukebox_changed(mode: String, track_key: String)

const MUSIC_TRACKS := {
	"menu": "res://assets/audio/music/bgm_menu_tropika.ogg",
	"gameplay": "res://assets/audio/music/bgm_gameplay_nadi.ogg",
	"lofi": "res://assets/audio/music/bgm_lofi_piano.ogg",
	"funky": "res://assets/audio/music/bgm_arcade_funky.ogg",
	"zen": "res://assets/audio/music/bgm_zen_ambient.ogg",
	"orchestra": "res://assets/audio/music/bgm_tropical_orchestra.ogg",
	"boss": "res://assets/audio/music/bgm_boss_harmoni.ogg",
	"victory": "res://assets/audio/music/bgm_victory_cerah.ogg"
}

const LOOPING_TRACK_ORDER := [
	"menu",
	"gameplay",
	"lofi",
	"funky",
	"zen",
	"orchestra",
	"boss"
]

const TRACK_LOC_KEYS := {
	"menu": "JUKEBOX_TRACK_MENU",
	"gameplay": "JUKEBOX_TRACK_GAMEPLAY",
	"lofi": "JUKEBOX_TRACK_LOFI",
	"funky": "JUKEBOX_TRACK_FUNKY",
	"zen": "JUKEBOX_TRACK_ZEN",
	"orchestra": "JUKEBOX_TRACK_ORCHESTRA",
	"boss": "JUKEBOX_TRACK_BOSS",
	"victory": "JUKEBOX_TRACK_ORCHESTRA"
}

const SFX_PATHS := {
	"menu_button": "res://assets/audio/sfx/sfx_menu_button.wav",
	"tile_select": "res://assets/audio/sfx/sfx_tile_select.wav",
	"chain_extend": "res://assets/audio/sfx/sfx_chain_extend.wav",
	"valid_release": "res://assets/audio/sfx/sfx_valid_release.wav",
	"invalid_path": "res://assets/audio/sfx/sfx_invalid_path.wav",
	"match_small": "res://assets/audio/sfx/sfx_match_small.wav",
	"match_large": "res://assets/audio/sfx/sfx_match_large.wav",
	"endpoint_pulse": "res://assets/audio/sfx/sfx_endpoint_pulse.wav",
	"shield_activate": "res://assets/audio/sfx/sfx_shield_activate.wav",
	"shield_block": "res://assets/audio/sfx/sfx_shield_block.wav",
	"hazard_warning": "res://assets/audio/sfx/sfx_hazard_warning.wav",
	"hazard_trigger": "res://assets/audio/sfx/sfx_hazard_trigger.wav",
	"tile_refill": "res://assets/audio/sfx/sfx_tile_refill.wav",
	"score_popup": "res://assets/audio/sfx/sfx_score_popup.wav",
	"victory": "res://assets/audio/sfx/sfx_victory.wav",
	"defeat": "res://assets/audio/sfx/sfx_defeat.wav",
	"level_transition": "res://assets/audio/sfx/sfx_level_transition.wav",
	"loop_form": "res://assets/audio/sfx/sfx_loop_form.wav",
	"ability_cast": "res://assets/audio/sfx/sfx_ability_cast.wav",
	"combo_banner": "res://assets/audio/sfx/sfx_combo_banner.wav",
	"star_pop": "res://assets/audio/sfx/sfx_star_pop.wav",
	"card_flip": "res://assets/audio/sfx/sfx_card_flip.wav",
	"card_match": "res://assets/audio/sfx/sfx_card_match.wav",
	"glass_pour": "res://assets/audio/sfx/sfx_glass_pour.wav",
	"tube_purify": "res://assets/audio/sfx/sfx_tube_purify.wav",
	"bubble_shoot": "res://assets/audio/sfx/sfx_bubble_shoot.wav",
	"bubble_pop": "res://assets/audio/sfx/sfx_bubble_pop.wav",
	"gem_swap": "res://assets/audio/sfx/sfx_gem_swap.wav",
	"gem_shatter": "res://assets/audio/sfx/sfx_gem_shatter.wav",
	"jelly_bounce": "res://assets/audio/sfx/sfx_jelly_bounce.wav",
	"merge_evolve": "res://assets/audio/sfx/sfx_merge_evolve.wav"
}

const HUMANIZED_SFX := {
	"menu_button": 0.024,
	"tile_select": 0.036,
	"valid_release": 0.028,
	"match_small": 0.035,
	"tile_refill": 0.040,
	"score_popup": 0.030,
	"star_pop": 0.026,
	"card_flip": 0.042,
	"card_match": 0.028,
	"glass_pour": 0.038,
	"bubble_shoot": 0.036,
	"bubble_pop": 0.044,
	"gem_swap": 0.035,
	"gem_shatter": 0.038,
	"jelly_bounce": 0.042,
	"merge_evolve": 0.028
}

const DUCK_TRIGGER_SFX := {
	"captain_ultimate": [-6.0, 0.72],
	"hype_ultra": [-5.5, 0.62],
	"firework_burst": [-4.2, 0.45],
	"victory": [-6.0, 0.80],
	"defeat": [-5.0, 0.70],
	"loop_form": [-4.5, 0.50],
	"match_large": [-3.6, 0.38],
	"fever_fanfare": [-4.5, 0.48],
	"tube_purify": [-3.8, 0.42]
}

const MAJOR_SCALE_SEMITONES := [0, 2, 4, 5, 7, 9, 11, 12, 14, 16]
const SHUFFLE_ROTATE_SECONDS := 64.0

var _music_player: AudioStreamPlayer
var _music_player_alt: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var _ui_player: AudioStreamPlayer
var _music_streams: Dictionary = {}
var _sfx_streams: Dictionary = {}
var _current_track: String = ""
var _sfx_cursor: int = 0
var _paused_by_focus: bool = false
var _fever_music_boost: bool = false
var _last_combo_scale_step: int = 0
var _last_played_sfx: String = ""
var _sfx_history: Array[String] = []

var _dsp_configured: bool = false
var _crossfade_tween: Tween = null
var _active_deck_fade_db: float = 0.0
var _duck_current_db: float = 0.0
var _duck_target_db: float = 0.0
var _duck_hold_timer: float = 0.0
var _last_humanized_pitch: float = 1.0
var _sfx_last_usec: Dictionary = {}
var _humanize_rng := RandomNumberGenerator.new()

var _last_context_screen: String = "menu"
var _last_context_chapter: int = 1
var _last_context_boss: bool = false
var _shuffle_bag: Array[String] = []
var _shuffle_elapsed_sec: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_humanize_rng.seed = 20260410
	_setup_studio_dsp_buses()
	_setup_players()
	_preload_streams()
	apply_saved_volumes()


func _process(delta: float) -> void:
	# Smooth sidechain music ducking envelope
	if _duck_hold_timer > 0.0:
		_duck_hold_timer = maxf(0.0, _duck_hold_timer - delta)
		_duck_current_db = move_toward(_duck_current_db, _duck_target_db, 48.0 * delta)
	else:
		_duck_target_db = 0.0
		_duck_current_db = move_toward(_duck_current_db, 0.0, 14.0 * delta)
	if is_instance_valid(_music_player) and _music_player.playing:
		_music_player.volume_db = _active_deck_fade_db + _duck_current_db

	# Automatic radio rotation in Shuffle mode so long sessions never feel repetitive
	if get_jukebox_mode() == "shuffle" and _current_track != "" and _current_track != "victory":
		if not is_music_effectively_muted():
			_shuffle_elapsed_sec += delta
			if _shuffle_elapsed_sec >= SHUFFLE_ROTATE_SECONDS:
				_shuffle_elapsed_sec = 0.0
				var next_shuf := _draw_next_shuffle_track(_current_track)
				play_music(next_shuf, 0.75)
				jukebox_changed.emit("shuffle", _current_track)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_paused_by_focus = true
		for mp in [_music_player, _music_player_alt]:
			if is_instance_valid(mp) and mp.playing:
				mp.stream_paused = true
	elif what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		if _paused_by_focus:
			_paused_by_focus = false
			for mp in [_music_player, _music_player_alt]:
				if is_instance_valid(mp):
					mp.stream_paused = false


func _setup_studio_dsp_buses() -> void:
	if _dsp_configured:
		return
	_dsp_configured = true
	var master_idx := AudioServer.get_bus_index("Master")
	if master_idx >= 0 and AudioServer.get_bus_effect_count(master_idx) == 0:
		var master_comp := AudioEffectCompressor.new()
		master_comp.threshold = -4.0
		master_comp.ratio = 8.0
		master_comp.attack_us = 2000.0
		master_comp.release_ms = 90.0
		AudioServer.add_bus_effect(master_idx, master_comp)

	var music_idx := AudioServer.get_bus_index("Music")
	if music_idx >= 0 and AudioServer.get_bus_effect_count(music_idx) == 0:
		var music_comp := AudioEffectCompressor.new()
		music_comp.threshold = -14.0
		music_comp.ratio = 2.3
		music_comp.attack_us = 18000.0
		music_comp.release_ms = 240.0
		AudioServer.add_bus_effect(music_idx, music_comp)

	var sfx_idx := AudioServer.get_bus_index("SFX")
	if sfx_idx >= 0 and AudioServer.get_bus_effect_count(sfx_idx) == 0:
		var sfx_reverb := AudioEffectReverb.new()
		sfx_reverb.room_size = 0.22
		sfx_reverb.damping = 0.68
		sfx_reverb.spread = 0.72
		sfx_reverb.hipass = 0.18
		sfx_reverb.dry = 0.94
		sfx_reverb.wet = 0.08
		AudioServer.add_bus_effect(sfx_idx, sfx_reverb)

		var sfx_comp := AudioEffectCompressor.new()
		sfx_comp.threshold = -12.0
		sfx_comp.ratio = 3.0
		sfx_comp.attack_us = 6000.0
		sfx_comp.release_ms = 140.0
		AudioServer.add_bus_effect(sfx_idx, sfx_comp)


func _setup_players() -> void:
	var music_bus := "Music" if AudioServer.get_bus_index("Music") >= 0 else "Master"
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = music_bus
	_music_player.finished.connect(_on_music_finished)
	add_child(_music_player)

	_music_player_alt = AudioStreamPlayer.new()
	_music_player_alt.bus = music_bus
	_music_player_alt.finished.connect(_on_music_finished)
	add_child(_music_player_alt)

	_ui_player = AudioStreamPlayer.new()
	_ui_player.bus = "UI" if AudioServer.get_bus_index("UI") >= 0 else "Master"
	add_child(_ui_player)

	for i in range(14):
		var p := AudioStreamPlayer.new()
		p.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
		add_child(p)
		_sfx_pool.append(p)


func _preload_streams() -> void:
	for k in MUSIC_TRACKS.keys():
		var path: String = MUSIC_TRACKS[k]
		if ResourceLoader.exists(path):
			var stream: AudioStream = load(path)
			if stream is AudioStreamWAV and k != "victory":
				stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
				stream.loop_begin = 0
				if stream.data.size() > 0:
					var frame_bytes := 4 if stream.stereo else 2
					stream.loop_end = stream.data.size() / frame_bytes
			elif stream is AudioStreamOggVorbis and k != "victory":
				stream.loop = true
			_music_streams[k] = stream
	for k in SFX_PATHS.keys():
		var spath: String = SFX_PATHS[k]
		if ResourceLoader.exists(spath):
			_sfx_streams[k] = load(spath)
	_register_procedural_event_sfx()


func _register_procedural_event_sfx() -> void:
	_sfx_streams["event_alarm"] = _synth_event_wav("alarm", 0.52)
	_sfx_streams["event_fire"] = _synth_event_wav("fire", 0.62)
	_sfx_streams["event_dizzy"] = _synth_event_wav("dizzy", 0.58)
	_sfx_streams["harmony_note"] = _synth_harmony_note_wav(0.28)
	_sfx_streams["fever_fanfare"] = _synth_fever_fanfare_wav(0.54)
	_sfx_streams["intro_heartbeat"] = _synth_intro_cinematic_wav("heartbeat", 1.24)
	_sfx_streams["intro_villain_storm"] = _synth_intro_cinematic_wav("villain_storm", 1.34)
	_sfx_streams["intro_nadi_blast"] = _synth_intro_cinematic_wav("nadi_blast", 1.44)
	_sfx_streams["intro_logo_fanfare"] = _synth_intro_cinematic_wav("logo_fanfare", 1.52)
	_sfx_streams["captain_ultimate"] = _synth_hype_sfx_wav("captain_ultimate", 0.88)
	_sfx_streams["coin_magnet"] = _synth_hype_sfx_wav("coin_magnet", 0.34)
	_sfx_streams["firework_burst"] = _synth_hype_sfx_wav("firework_burst", 0.68)
	_sfx_streams["hype_ultra"] = _synth_hype_sfx_wav("hype_ultra", 0.76)


func _synth_hype_sfx_wav(kind: String, duration_sec: float) -> AudioStreamWAV:
	var rate := 22050
	var count := int(float(rate) * duration_sec)
	var pcm := PackedByteArray()
	pcm.resize(count * 2)
	var noise_state: int = 987654321
	for i in range(count):
		var t := float(i) / float(rate)
		noise_state = (noise_state * 1664525 + 1013904223) & 0x7FFFFFFF
		var white := (float(noise_state % 2000) / 1000.0) - 1.0
		var sample := 0.0
		if kind == "captain_ultimate":
			if t < 0.26:
				var p := t / 0.26
				var hz := 280.0 + 960.0 * p * p
				sample = (sin(TAU * hz * t) * 0.56 + sin(TAU * hz * 1.5 * t) * 0.28) * minf(1.0, t / 0.015)
			else:
				var bt := t - 0.26
				var env := minf(1.0, bt / 0.008) * exp(-bt * 3.8) * maxf(0.0, 1.0 - t / duration_sec)
				var chord := (
					sin(TAU * 523.25 * t) * 0.28
					+ sin(TAU * 659.25 * t) * 0.24
					+ sin(TAU * 783.99 * t) * 0.24
					+ sin(TAU * 1046.50 * t) * 0.28
					+ sin(TAU * 1567.98 * t) * 0.16
				)
				var boom := (sin(TAU * (88.0 * exp(-bt * 5.0) + 46.0) * bt) * 0.52 + white * 0.24 * exp(-bt * 18.0)) * exp(-bt * 7.0)
				sample = chord * env + boom
		elif kind == "coin_magnet":
			var hz_c := 987.77 if t < 0.085 else 1318.51
			var lt := t if t < 0.085 else (t - 0.085)
			var env_c := minf(1.0, lt / 0.004) * exp(-lt * 13.5) * maxf(0.0, 1.0 - t / duration_sec)
			sample = (sin(TAU * hz_c * t) * 0.62 + sin(TAU * hz_c * 2.0 * t) * 0.26 + sin(TAU * hz_c * 3.0 * t) * 0.12) * env_c
		elif kind == "firework_burst":
			if t < 0.14:
				var pw := t / 0.14
				var whz := 620.0 + 1150.0 * pw
				sample = sin(TAU * whz * t) * 0.34 * sin(pw * PI)
			else:
				var ft := t - 0.14
				var pop := (white * 0.56 * exp(-ft * 22.0) + sin(TAU * 112.0 * ft) * 0.44 * exp(-ft * 14.0))
				var sp_notes: Array[float] = [1046.50, 1318.51, 1567.98, 2093.00]
				var s_idx := clampi(int(floorf((ft / maxf(0.05, duration_sec - 0.14)) * 4.0)), 0, 3)
				var shz: float = sp_notes[s_idx]
				var senv := exp(-ft * 5.2) * maxf(0.0, 1.0 - t / duration_sec)
				sample = pop + (sin(TAU * shz * t) * 0.34 + sin(TAU * shz * 1.5 * t) * 0.16) * senv
		else:
			var h_notes: Array[float] = [523.25, 783.99, 1046.50, 1318.51, 1567.98]
			var hi := clampi(int(floorf((t / (duration_sec * 0.55)) * 5.0)), 0, 4)
			var hhz: float = h_notes[hi]
			var henv := minf(1.0, t / 0.01) * exp(-t * 2.6) * maxf(0.0, 1.0 - t / duration_sec)
			var brass := (
				sin(TAU * hhz * t + 0.35 * sin(TAU * hhz * t)) * 0.44
				+ sin(TAU * 523.25 * t) * 0.22
				+ sin(TAU * 1046.50 * t) * 0.24
			)
			var sub := sin(TAU * 64.0 * t) * exp(-t * 9.0) * 0.36
			sample = brass * henv + sub
		var s16 := clampi(int(round(clampf(sample * 0.88, -1.0, 1.0) * 32767.0)), -32767, 32767)
		pcm[i * 2] = s16 & 0xFF
		pcm[i * 2 + 1] = (s16 >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = pcm
	return wav


func _synth_intro_cinematic_wav(kind: String, duration_sec: float) -> AudioStreamWAV:
	var rate := 22050
	var count := int(float(rate) * duration_sec)
	var pcm := PackedByteArray()
	pcm.resize(count * 2)
	var noise_state: int = 1357924681
	var cascade_notes: Array[float] = [523.25, 659.25, 783.99, 987.77, 1046.50, 1318.51]
	for i in range(count):
		var t := float(i) / float(rate)
		noise_state = (noise_state * 1664525 + 1013904223) & 0x7FFFFFFF
		var white := (float(noise_state % 2000) / 1000.0) - 1.0
		var sample := 0.0
		if kind == "heartbeat":
			for beat_t0 in [0.04, 0.64]:
				var dt1 := t - float(beat_t0)
				if dt1 >= 0.0 and dt1 < 0.24:
					var f1 := 76.0 - 26.0 * (dt1 / 0.24)
					sample += sin(TAU * f1 * dt1) * minf(1.0, dt1 / 0.008) * exp(-dt1 * 15.0) * 0.78
				var dt2 := t - (float(beat_t0) + 0.19)
				if dt2 >= 0.0 and dt2 < 0.26:
					var f2 := 62.0 - 20.0 * (dt2 / 0.26)
					sample += sin(TAU * f2 * dt2) * minf(1.0, dt2 / 0.008) * exp(-dt2 * 13.5) * 0.90
			var shimmer_env := minf(1.0, t / 0.12) * maxf(0.0, 1.0 - t / duration_sec)
			var chime := (sin(TAU * 523.25 * t) * 0.18 + sin(TAU * 783.99 * t) * 0.14 + sin(TAU * 1318.51 * t) * 0.09 * (0.5 + 0.5 * sin(TAU * 5.0 * t)))
			sample += chime * shimmer_env
		elif kind == "villain_storm":
			var crack_env := exp(-t * 14.0) if t < 0.35 else 0.0
			var rumble_f := 68.0 + 18.0 * sin(TAU * 4.5 * t)
			var brass_env := minf(1.0, maxf(0.0, (t - 0.08) / 0.06)) * maxf(0.0, 1.0 - t / duration_sec)
			var tritone := (
				sin(TAU * 146.83 * t) * 0.36
				+ sin(TAU * 207.65 * t) * 0.30
				+ sin(TAU * 293.66 * t + 0.6 * sin(TAU * 146.83 * t)) * 0.22
			)
			var sizzle := white * (0.52 * crack_env + 0.12 * brass_env)
			sample = sizzle + sin(TAU * rumble_f * t) * 0.34 * brass_env + tritone * brass_env * 0.75
		elif kind == "nadi_blast":
			if t < 0.40:
				var p := t / 0.40
				var sweep_hz := 240.0 + 820.0 * p * p
				var chg_env := minf(1.0, t / 0.03) * (0.45 + 0.55 * p)
				sample = (sin(TAU * sweep_hz * t) * 0.55 + sin(TAU * sweep_hz * 1.5 * t) * 0.25) * chg_env
			else:
				var bt := t - 0.40
				var boom := (sin(TAU * (96.0 * exp(-bt * 4.0) + 42.0) * bt) * 0.62 + white * 0.32 * exp(-bt * 18.0)) * exp(-bt * 6.5)
				var n_idx := clampi(int(floorf((bt / (duration_sec - 0.40)) * float(cascade_notes.size()))), 0, cascade_notes.size() - 1)
				var slot_len := (duration_sec - 0.40) / float(cascade_notes.size())
				var lt := bt - float(n_idx) * slot_len
				var nhz: float = cascade_notes[n_idx]
				var arp_env := minf(1.0, maxf(0.0, lt / 0.006)) * exp(-lt * 8.0) * maxf(0.0, 1.0 - t / duration_sec)
				var arp := (sin(TAU * nhz * bt) * 0.52 + sin(TAU * nhz * 2.0 * bt) * 0.20) * arp_env
				sample = boom + arp
		else:
			var f_notes: Array[float] = [523.25, 659.25, 783.99, 1046.50]
			if t < 0.48:
				var fi := clampi(int(floorf((t / 0.48) * 3.0)), 0, 2)
				var flt := t - float(fi) * 0.16
				var fhz: float = f_notes[fi]
				var fenv := minf(1.0, flt / 0.008) * exp(-flt * 6.0)
				sample = (sin(TAU * fhz * t) * 0.56 + sin(TAU * fhz * 2.0 * t) * 0.24 + sin(TAU * fhz * 0.5 * t) * 0.18) * fenv
			else:
				var ct := t - 0.48
				var cenv := minf(1.0, ct / 0.015) * exp(-ct * 2.1) * maxf(0.0, 1.0 - t / duration_sec)
				var chord := (
					sin(TAU * 261.63 * t) * 0.24
					+ sin(TAU * 523.25 * t) * 0.30
					+ sin(TAU * 659.25 * t) * 0.24
					+ sin(TAU * 783.99 * t) * 0.22
					+ sin(TAU * 1046.50 * t) * 0.26
				)
				var pulse_thump := sin(TAU * 58.0 * ct) * exp(-ct * 11.0) * 0.42
				sample = chord * cenv + pulse_thump
		var s16 := clampi(int(round(clampf(sample * 0.88, -1.0, 1.0) * 32767.0)), -32767, 32767)
		pcm[i * 2] = s16 & 0xFF
		pcm[i * 2 + 1] = (s16 >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = pcm
	return wav


func _synth_harmony_note_wav(duration_sec: float) -> AudioStreamWAV:
	var rate := 22050
	var count := int(float(rate) * duration_sec)
	var pcm := PackedByteArray()
	pcm.resize(count * 2)
	var base_hz := 523.25
	for i in range(count):
		var t := float(i) / float(rate)
		var attack := minf(1.0, t / 0.008)
		var decay := exp(-t * 9.5) * maxf(0.0, 1.0 - t / duration_sec)
		var fund := sin(TAU * base_hz * t) * 0.64
		var oct := sin(TAU * base_hz * 2.0 * t) * 0.24 * exp(-t * 14.0)
		var fifth := sin(TAU * base_hz * 3.0 * t) * 0.10 * exp(-t * 20.0)
		var sample := (fund + oct + fifth) * attack * decay * 0.88
		var s16 := clampi(int(round(sample * 32767.0)), -32767, 32767)
		pcm[i * 2] = s16 & 0xFF
		pcm[i * 2 + 1] = (s16 >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = pcm
	return wav


func _synth_fever_fanfare_wav(duration_sec: float) -> AudioStreamWAV:
	var rate := 22050
	var count := int(float(rate) * duration_sec)
	var pcm := PackedByteArray()
	pcm.resize(count * 2)
	var notes := [523.25, 659.25, 783.99, 1046.50]
	for i in range(count):
		var t := float(i) / float(rate)
		var step_idx := clampi(int(floor((t / duration_sec) * 4.0)), 0, 3)
		var step_dur := duration_sec / 4.0
		var local_t := t - float(step_idx) * step_dur
		var hz: float = notes[step_idx]
		var env := minf(1.0, local_t / 0.006) * exp(-local_t * 6.5) * maxf(0.0, 1.0 - t / (duration_sec + 0.08))
		var sample := (sin(TAU * hz * t) * 0.62 + sin(TAU * hz * 2.0 * t) * 0.24 + sin(TAU * hz * 0.5 * t) * 0.14) * env * 0.86
		var s16 := clampi(int(round(sample * 32767.0)), -32767, 32767)
		pcm[i * 2] = s16 & 0xFF
		pcm[i * 2 + 1] = (s16 >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = pcm
	return wav


func _synth_event_wav(kind: String, duration_sec: float) -> AudioStreamWAV:
	var rate := 22050
	var count := int(float(rate) * duration_sec)
	var pcm := PackedByteArray()
	pcm.resize(count * 2)
	var noise_state: int = 2463534242
	for i in range(count):
		var t := float(i) / float(rate)
		var env := minf(1.0, t * 24.0) * maxf(0.0, 1.0 - t / duration_sec)
		var sample := 0.0
		if kind == "alarm":
			var freq := 740.0 if int(floor(t * 9.5)) % 2 == 0 else 520.0
			var bass := sin(TAU * 110.0 * t) * 0.45
			var siren := sin(TAU * freq * t) * 0.48 + sin(TAU * freq * 2.0 * t) * 0.18
			sample = (siren + bass) * env * 0.85
		elif kind == "fire":
			noise_state = (noise_state * 1664525 + 1013904223) & 0x7FFFFFFF
			var white := (float(noise_state % 2000) / 1000.0) - 1.0
			var rumble := sin(TAU * (85.0 + 35.0 * sin(TAU * 6.0 * t)) * t) * 0.50
			var crackle := white * (0.45 if (noise_state % 19) < 4 else 0.18)
			sample = (rumble + crackle) * env * 0.88
		else:
			var wobble_f := 420.0 - 210.0 * (t / duration_sec) + 55.0 * sin(TAU * 11.0 * t)
			sample = (sin(TAU * wobble_f * t) * 0.65 + sin(TAU * wobble_f * 0.5 * t) * 0.30) * env * 0.82
		var s16 := clampi(int(round(sample * 32767.0)), -32767, 32767)
		pcm[i * 2] = s16 & 0xFF
		pcm[i * 2 + 1] = (s16 >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = pcm
	return wav


func apply_saved_volumes() -> void:
	var m_vol := float(SaveManager.get_setting("music_volume", 0.78))
	var s_vol := float(SaveManager.get_setting("sfx_volume", 0.85))
	var m_mute := bool(SaveManager.get_setting("music_muted", false)) or (get_jukebox_mode() == "mute")
	var s_mute := bool(SaveManager.get_setting("sfx_muted", false))
	set_music_volume(m_vol, false)
	set_sfx_volume(s_vol, false)
	_apply_music_bus_mute(m_mute)
	set_sfx_muted(s_mute, false)


func _linear_to_bus_db(linear_val: float) -> float:
	if linear_val <= 0.001:
		return -80.0
	return linear_to_db(clampf(linear_val, 0.001, 1.0))


func set_music_volume(linear_val: float, persist: bool = true) -> void:
	var v := clampf(linear_val, 0.0, 1.0)
	var bus_idx := AudioServer.get_bus_index("Music")
	if bus_idx >= 0:
		AudioServer.set_bus_volume_db(bus_idx, _linear_to_bus_db(v))
	if persist:
		SaveManager.set_setting("music_volume", v)


func set_sfx_volume(linear_val: float, persist: bool = true) -> void:
	var v := clampf(linear_val, 0.0, 1.0)
	for bus_name in ["SFX", "UI"]:
		var bus_idx := AudioServer.get_bus_index(bus_name)
		if bus_idx >= 0:
			AudioServer.set_bus_volume_db(bus_idx, _linear_to_bus_db(v))
	if persist:
		SaveManager.set_setting("sfx_volume", v)


func _apply_music_bus_mute(muted: bool) -> void:
	var bus_idx := AudioServer.get_bus_index("Music")
	if bus_idx >= 0:
		AudioServer.set_bus_mute(bus_idx, muted)


func is_music_effectively_muted() -> bool:
	return bool(SaveManager.get_setting("music_muted", false)) or (get_jukebox_mode() == "mute")


func set_music_muted(muted: bool, persist: bool = true) -> void:
	if persist:
		SaveManager.set_setting("music_muted", muted)
		if not muted and get_jukebox_mode() == "mute":
			SaveManager.set_setting("jukebox_mode", "auto")
	_apply_music_bus_mute(muted or (get_jukebox_mode() == "mute"))
	if not muted and _current_track == "":
		play_context_music(_last_context_screen, _last_context_chapter, _last_context_boss)
	jukebox_changed.emit(get_jukebox_mode(), _current_track)


func set_sfx_muted(muted: bool, persist: bool = true) -> void:
	for bus_name in ["SFX", "UI"]:
		var bus_idx := AudioServer.get_bus_index(bus_name)
		if bus_idx >= 0:
			AudioServer.set_bus_mute(bus_idx, muted)
	if persist:
		SaveManager.set_setting("sfx_muted", muted)


func get_jukebox_mode() -> String:
	var m := str(SaveManager.get_setting("jukebox_mode", "auto"))
	return m if m in ["auto", "shuffle", "locked", "mute"] else "auto"


func get_jukebox_locked_track() -> String:
	var t := str(SaveManager.get_setting("jukebox_track", "gameplay"))
	return t if t in LOOPING_TRACK_ORDER else "gameplay"


func get_current_track() -> String:
	return _current_track


func resolve_auto_track_for_context(screen_or_mode: String, chapter_or_wave: int = 1, is_boss: bool = false) -> String:
	if screen_or_mode in ["menu", "levels", "welcome", "almanac", "captain"]:
		return "menu"
	if is_boss:
		return "boss"
	match screen_or_mode:
		"sort", "merge":
			return "lofi"
		"swap", "block", "shooter":
			return "funky"
		"fit":
			return "gameplay"
		"memory", "endless":
			return "zen"
		"daily":
			return "orchestra"
		"campaign", "chain", "game":
			var ch := maxi(1, chapter_or_wave)
			if ch <= 2:
				return "gameplay"
			elif ch <= 4:
				return "lofi"
			elif ch <= 6:
				return "zen"
			elif ch <= 8:
				return "funky"
			else:
				return "orchestra"
		_:
			return "gameplay"


func _draw_next_shuffle_track(avoid_track: String = "") -> String:
	if _shuffle_bag.is_empty():
		for tk in LOOPING_TRACK_ORDER:
			_shuffle_bag.append(str(tk))
		for i in range(_shuffle_bag.size() - 1, 0, -1):
			var j := _humanize_rng.randi_range(0, i)
			var tmp: String = str(_shuffle_bag[i])
			_shuffle_bag[i] = _shuffle_bag[j]
			_shuffle_bag[j] = tmp
	if _shuffle_bag.size() > 1 and str(_shuffle_bag[0]) == avoid_track:
		var first: String = str(_shuffle_bag.pop_front())
		_shuffle_bag.append(first)
	return str(_shuffle_bag.pop_front())


func play_context_music(screen_or_mode: String, chapter_or_wave: int = 1, is_boss: bool = false) -> String:
	_last_context_screen = screen_or_mode
	_last_context_chapter = maxi(1, chapter_or_wave)
	_last_context_boss = is_boss

	var jb_mode := get_jukebox_mode()
	if jb_mode == "mute":
		_apply_music_bus_mute(true)
		stop_music()
		return ""
	_apply_music_bus_mute(bool(SaveManager.get_setting("music_muted", false)))

	var chosen := ""
	if jb_mode == "locked":
		chosen = get_jukebox_locked_track()
	elif jb_mode == "shuffle":
		if _current_track in LOOPING_TRACK_ORDER and screen_or_mode in ["menu", "levels"]:
			chosen = _current_track
		else:
			_shuffle_elapsed_sec = 0.0
			chosen = _draw_next_shuffle_track(_current_track)
	else:
		chosen = resolve_auto_track_for_context(screen_or_mode, _last_context_chapter, is_boss)

	play_music(chosen)
	return chosen


func set_jukebox_mode(mode: String, locked_track: String = "") -> void:
	var clean_mode := mode if mode in ["auto", "shuffle", "locked", "mute"] else "auto"
	SaveManager.set_setting("jukebox_mode", clean_mode)
	if locked_track != "" and locked_track in LOOPING_TRACK_ORDER:
		SaveManager.set_setting("jukebox_track", locked_track)
	if clean_mode != "mute" and bool(SaveManager.get_setting("music_muted", false)):
		SaveManager.set_setting("music_muted", false)
	if clean_mode == "mute":
		_apply_music_bus_mute(true)
		stop_music()
	else:
		_apply_music_bus_mute(false)
		_shuffle_elapsed_sec = 0.0
		if clean_mode == "shuffle":
			var shuf_t := _draw_next_shuffle_track(_current_track)
			play_music(shuf_t)
		else:
			play_context_music(_last_context_screen, _last_context_chapter, _last_context_boss)
	jukebox_changed.emit(clean_mode, _current_track)


func step_jukebox_track(step_dir: int = 1) -> String:
	var cur := _current_track if _current_track in LOOPING_TRACK_ORDER else get_jukebox_locked_track()
	var idx := LOOPING_TRACK_ORDER.find(cur)
	if idx < 0:
		idx = 0
	var next_idx := posmod(idx + step_dir, LOOPING_TRACK_ORDER.size())
	var next_track: String = LOOPING_TRACK_ORDER[next_idx]
	set_jukebox_mode("locked", next_track)
	return next_track


func cycle_jukebox_mode_only() -> String:
	var order := ["auto", "shuffle", "locked", "mute"]
	var cur := get_jukebox_mode()
	var idx := order.find(cur)
	var next_mode: String = order[posmod(idx + 1, order.size())]
	if next_mode == "locked":
		var lock_t := _current_track if _current_track in LOOPING_TRACK_ORDER else get_jukebox_locked_track()
		set_jukebox_mode("locked", lock_t)
	else:
		set_jukebox_mode(next_mode)
	return next_mode


func cycle_jukebox_quick() -> Dictionary:
	# Intuitive 1-tap HUD cycle:
	# Auto -> Shuffle -> Locked(track 1..7) -> Mute -> Auto
	var mode := get_jukebox_mode()
	if mode == "auto":
		set_jukebox_mode("shuffle")
	elif mode == "shuffle":
		set_jukebox_mode("locked", LOOPING_TRACK_ORDER[0])
	elif mode == "locked":
		var cur_t := get_jukebox_locked_track()
		var idx := LOOPING_TRACK_ORDER.find(cur_t)
		if idx >= 0 and idx + 1 < LOOPING_TRACK_ORDER.size():
			set_jukebox_mode("locked", LOOPING_TRACK_ORDER[idx + 1])
		else:
			set_jukebox_mode("mute")
	else:
		set_jukebox_mode("auto")
	return get_jukebox_display_info()


func get_track_localized_name(track_key: String) -> String:
	if track_key == "" or is_music_effectively_muted():
		return LocalizationManager.tr_key("JUKEBOX_TRACK_OFF")
	var loc_key: String = TRACK_LOC_KEYS.get(track_key, "JUKEBOX_TRACK_GAMEPLAY")
	return LocalizationManager.tr_key(loc_key)


func get_jukebox_display_info() -> Dictionary:
	var mode := get_jukebox_mode()
	if bool(SaveManager.get_setting("music_muted", false)):
		mode = "mute"
	var mode_key := "JUKEBOX_MODE_AUTO"
	match mode:
		"shuffle":
			mode_key = "JUKEBOX_MODE_SHUFFLE"
		"locked":
			mode_key = "JUKEBOX_MODE_LOCKED"
		"mute":
			mode_key = "JUKEBOX_MODE_MUTE"
		_:
			mode_key = "JUKEBOX_MODE_AUTO"
	var mode_label := LocalizationManager.tr_key(mode_key)
	var active_t := "" if mode == "mute" else (_current_track if _current_track != "" else resolve_auto_track_for_context(_last_context_screen, _last_context_chapter, _last_context_boss))
	var track_label := get_track_localized_name(active_t)
	var now_playing := LocalizationManager.tr_key("JUKEBOX_NOW_PLAYING", {"track": track_label, "mode": mode_label})
	var toast_text := LocalizationManager.tr_key("JUKEBOX_TOAST", {"track": track_label, "mode": mode_label})
	return {
		"mode": mode,
		"active_track": active_t,
		"mode_label": mode_label,
		"track_label": track_label,
		"now_playing": now_playing,
		"toast_text": toast_text
	}


func trigger_music_duck(duck_db: float = -5.5, hold_sec: float = 0.55) -> void:
	_duck_target_db = minf(_duck_target_db, clampf(duck_db, -12.0, 0.0))
	_duck_hold_timer = maxf(_duck_hold_timer, hold_sec)


func get_current_duck_db() -> float:
	return _duck_current_db


func play_music(track_key: String, crossfade_sec: float = 0.52) -> void:
	if track_key == "menu" or track_key == "victory":
		set_fever_music_boost(false)
	if get_jukebox_mode() == "mute" and track_key != "victory":
		return
	if DisplayServer.get_name() == "headless":
		_current_track = track_key
		jukebox_changed.emit(get_jukebox_mode(), _current_track)
		return
	if _current_track == track_key and is_instance_valid(_music_player) and _music_player.playing:
		return
	if not _music_streams.has(track_key):
		return

	var prev_track := _current_track
	_current_track = track_key
	var target_pitch := 1.06 if (_fever_music_boost and track_key != "menu" and track_key != "victory") else 1.0
	var fade_dur := 0.18 if track_key == "victory" else maxf(0.0, crossfade_sec)

	if is_instance_valid(_crossfade_tween):
		_crossfade_tween.kill()
		_crossfade_tween = null

	# Swap decks for seamless crossfade whenever previous deck is actively playing
	if prev_track != "" and is_instance_valid(_music_player) and _music_player.playing and is_instance_valid(_music_player_alt) and fade_dur > 0.05:
		var outgoing := _music_player
		var incoming := _music_player_alt
		_music_player = incoming
		_music_player_alt = outgoing

		_active_deck_fade_db = -26.0
		_music_player.stream = _music_streams[track_key]
		_music_player.pitch_scale = target_pitch
		_music_player.volume_db = _active_deck_fade_db + _duck_current_db
		_music_player.stream_paused = _paused_by_focus
		_music_player.play()

		_crossfade_tween = create_tween().set_parallel(true)
		_crossfade_tween.tween_property(self, "_active_deck_fade_db", 0.0, fade_dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_crossfade_tween.tween_property(outgoing, "volume_db", -34.0, fade_dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		_crossfade_tween.chain().tween_callback(func() -> void:
			if is_instance_valid(outgoing):
				outgoing.stop()
		)
	else:
		if is_instance_valid(_music_player_alt) and _music_player_alt.playing:
			_music_player_alt.stop()
		_active_deck_fade_db = 0.0
		_music_player.stream = _music_streams[track_key]
		_music_player.pitch_scale = target_pitch
		_music_player.volume_db = _duck_current_db
		_music_player.stream_paused = _paused_by_focus
		_music_player.play()
	jukebox_changed.emit(get_jukebox_mode(), _current_track)


func stop_music() -> void:
	set_fever_music_boost(false)
	_current_track = ""
	if is_instance_valid(_crossfade_tween):
		_crossfade_tween.kill()
		_crossfade_tween = null
	_active_deck_fade_db = 0.0
	for mp in [_music_player, _music_player_alt]:
		if is_instance_valid(mp):
			mp.stop()


func set_fever_music_boost(active: bool) -> void:
	_fever_music_boost = active
	if is_instance_valid(_music_player) and _current_track != "menu" and _current_track != "victory":
		_music_player.pitch_scale = 1.06 if active else 1.0


func is_fever_music_boost_active() -> bool:
	return _fever_music_boost


func play_combo_scale_sfx(combo_step: int, is_fever: bool = false) -> float:
	# Do-Re-Mi-Fa-Sol-La-Si-Do'-Re'-Mi' ascending harmonic scale
	var clamped_step := maxi(1, combo_step)
	_last_combo_scale_step = clamped_step
	var idx := clampi(clamped_step - 1, 0, MAJOR_SCALE_SEMITONES.size() - 1)
	var semi := float(MAJOR_SCALE_SEMITONES[idx]) + (2.0 if is_fever else 0.0)
	var pitch := pow(2.0, semi / 12.0)
	play_sfx("harmony_note", pitch, -1.0 if is_fever else -2.2)
	return pitch


func get_last_combo_scale_step() -> int:
	return _last_combo_scale_step


func _on_music_finished() -> void:
	if _current_track in LOOPING_TRACK_ORDER:
		if get_jukebox_mode() == "shuffle":
			_shuffle_elapsed_sec = 0.0
			var next_shuf := _draw_next_shuffle_track(_current_track)
			play_music(next_shuf, 0.65)
		elif is_instance_valid(_music_player) and _music_player.stream != null and not _music_player.playing:
			_music_player.play()


func get_last_humanized_pitch() -> float:
	return _last_humanized_pitch


func play_sfx(event_name: String, pitch_scale: float = 1.0, volume_db: float = 0.0) -> void:
	if not _sfx_streams.has(event_name):
		return

	# Sidechain ducking for major celebratory & impact SFX
	if DUCK_TRIGGER_SFX.has(event_name):
		var duck_cfg: Array = DUCK_TRIGGER_SFX[event_name]
		trigger_music_duck(float(duck_cfg[0]), float(duck_cfg[1]))

	# Anti-robotic micro-pitch & micro-volume humanizer
	var final_pitch := pitch_scale
	var final_vol_db := volume_db
	if HUMANIZED_SFX.has(event_name):
		var spread := float(HUMANIZED_SFX[event_name])
		final_pitch = pitch_scale * (1.0 + _humanize_rng.randf_range(-spread, spread))
		final_vol_db = volume_db + _humanize_rng.randf_range(-0.65, 0.55)
	_last_humanized_pitch = final_pitch

	_last_played_sfx = event_name
	_sfx_history.append(event_name)
	if _sfx_history.size() > 64:
		_sfx_history.remove_at(0)

	if DisplayServer.get_name() == "headless":
		return

	# Anti-machine-gun micro-spacing (18 ms) for identical non-musical cascade pops
	if HUMANIZED_SFX.has(event_name):
		var now_usec := Time.get_ticks_usec()
		var prev_usec := int(_sfx_last_usec.get(event_name, -999999))
		if now_usec - prev_usec < 18000:
			return
		_sfx_last_usec[event_name] = now_usec

	var stream: AudioStream = _sfx_streams[event_name]
	if event_name == "menu_button" or event_name == "level_transition":
		_ui_player.stream = stream
		_ui_player.pitch_scale = clampf(final_pitch, 0.75, 1.55)
		_ui_player.volume_db = final_vol_db
		_ui_player.play()
		return
	var player := _sfx_pool[_sfx_cursor]
	_sfx_cursor = (_sfx_cursor + 1) % _sfx_pool.size()
	player.stream = stream
	player.pitch_scale = clampf(final_pitch, 0.72, 2.25)
	player.volume_db = final_vol_db
	player.play()


func stop_all_sfx() -> void:
	for p in _sfx_pool:
		if is_instance_valid(p) and p.playing:
			p.stop()


func has_sfx_stream(event_name: String) -> bool:
	return _sfx_streams.has(event_name) and _sfx_streams[event_name] != null


func get_sfx_stream(event_name: String) -> AudioStream:
	return _sfx_streams.get(event_name, null)


func get_sfx_history() -> Array[String]:
	return _sfx_history.duplicate()


func clear_sfx_history() -> void:
	_sfx_history.clear()
	_last_played_sfx = ""


func play_chain_step_sfx(chain_length: int) -> void:
	# Pentatonic musical scale steps as chain grows
	var semitones := [0, 2, 4, 7, 9, 12, 14, 16, 19]
	var idx := clampi(chain_length - 1, 0, semitones.size() - 1)
	var pitch := pow(2.0, float(semitones[idx]) / 12.0)
	play_sfx("chain_extend" if chain_length > 1 else "tile_select", pitch, -1.5)


func get_registered_sfx_names() -> Array:
	return SFX_PATHS.keys()


func get_registered_music_names() -> Array:
	return MUSIC_TRACKS.keys()
