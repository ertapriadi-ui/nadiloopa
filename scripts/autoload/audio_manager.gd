extends Node
## Audio manager for Master, Music, SFX, and UI buses with seamless music looping and pitch-scaled SFX.

const MUSIC_TRACKS := {
	"menu": "res://assets/audio/music/bgm_menu_tropika.ogg",
	"gameplay": "res://assets/audio/music/bgm_gameplay_nadi.ogg",
	"victory": "res://assets/audio/music/bgm_victory_cerah.ogg",
	"boss": "res://assets/audio/music/bgm_boss_harmoni.ogg"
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
	"star_pop": "res://assets/audio/sfx/sfx_star_pop.wav"
}

const MAJOR_SCALE_SEMITONES := [0, 2, 4, 5, 7, 9, 11, 12, 14, 16]

var _music_player: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var _ui_player: AudioStreamPlayer
var _music_streams: Dictionary = {}
var _sfx_streams: Dictionary = {}
var _current_track: String = ""
var _sfx_cursor: int = 0
var _paused_by_focus: bool = false
var _fever_music_boost: bool = false
var _last_combo_scale_step: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_players()
	_preload_streams()
	apply_saved_volumes()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_paused_by_focus = true
		if is_instance_valid(_music_player) and _music_player.playing:
			_music_player.stream_paused = true
	elif what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		if _paused_by_focus:
			_paused_by_focus = false
			if is_instance_valid(_music_player):
				_music_player.stream_paused = false


func _setup_players() -> void:
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = "Music" if AudioServer.get_bus_index("Music") >= 0 else "Master"
	_music_player.finished.connect(_on_music_finished)
	add_child(_music_player)

	_ui_player = AudioStreamPlayer.new()
	_ui_player.bus = "UI" if AudioServer.get_bus_index("UI") >= 0 else "Master"
	add_child(_ui_player)

	for i in range(10):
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
				# Calculate total PCM frames for clean WAV looping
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


func _synth_harmony_note_wav(duration_sec: float) -> AudioStreamWAV:
	var rate := 22050
	var count := int(float(rate) * duration_sec)
	var pcm := PackedByteArray()
	pcm.resize(count * 2)
	var base_hz := 523.25 # C5 warm celesta/marimba root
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
	var notes := [523.25, 659.25, 783.99, 1046.50] # C5 - E5 - G5 - C6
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
	var m_mute := bool(SaveManager.get_setting("music_muted", false))
	var s_mute := bool(SaveManager.get_setting("sfx_muted", false))
	set_music_volume(m_vol, false)
	set_sfx_volume(s_vol, false)
	set_music_muted(m_mute, false)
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


func set_music_muted(muted: bool, persist: bool = true) -> void:
	var bus_idx := AudioServer.get_bus_index("Music")
	if bus_idx >= 0:
		AudioServer.set_bus_mute(bus_idx, muted)
	if persist:
		SaveManager.set_setting("music_muted", muted)


func set_sfx_muted(muted: bool, persist: bool = true) -> void:
	for bus_name in ["SFX", "UI"]:
		var bus_idx := AudioServer.get_bus_index(bus_name)
		if bus_idx >= 0:
			AudioServer.set_bus_mute(bus_idx, muted)
	if persist:
		SaveManager.set_setting("sfx_muted", muted)


func play_music(track_key: String) -> void:
	if track_key == "menu" or track_key == "victory":
		set_fever_music_boost(false)
	if DisplayServer.get_name() == "headless":
		_current_track = track_key
		return
	if _current_track == track_key and _music_player.playing:
		return
	if not _music_streams.has(track_key):
		return
	_current_track = track_key
	_music_player.stream = _music_streams[track_key]
	_music_player.pitch_scale = 1.06 if _fever_music_boost else 1.0
	_music_player.stream_paused = false
	_music_player.play()


func stop_music() -> void:
	set_fever_music_boost(false)
	_current_track = ""
	if is_instance_valid(_music_player):
		_music_player.stop()


func set_fever_music_boost(active: bool) -> void:
	_fever_music_boost = active
	if is_instance_valid(_music_player):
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
	if _current_track == "menu" or _current_track == "gameplay" or _current_track == "boss":
		if is_instance_valid(_music_player) and _music_player.stream != null:
			_music_player.play()


func play_sfx(event_name: String, pitch_scale: float = 1.0, volume_db: float = 0.0) -> void:
	if not _sfx_streams.has(event_name):
		return
	if DisplayServer.get_name() == "headless":
		return
	var stream: AudioStream = _sfx_streams[event_name]
	if event_name == "menu_button" or event_name == "level_transition":
		_ui_player.stream = stream
		_ui_player.pitch_scale = clampf(pitch_scale, 0.75, 1.55)
		_ui_player.volume_db = volume_db
		_ui_player.play()
		return
	var player := _sfx_pool[_sfx_cursor]
	_sfx_cursor = (_sfx_cursor + 1) % _sfx_pool.size()
	player.stream = stream
	player.pitch_scale = clampf(pitch_scale, 0.72, 2.25)
	player.volume_db = volume_db
	player.play()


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
