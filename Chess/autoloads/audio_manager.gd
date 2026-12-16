extends Node

const SAMPLE_RATE := 22050

var _sfx_streams: Dictionary = {}
var _sfx_players: Array[AudioStreamPlayer] = []
var _music_player: AudioStreamPlayer
var _sfx_index: int = 0


func _ready() -> void:
	_build_procedural_sfx()
	for i in range(6):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_sfx_players.append(p)

	_music_player = AudioStreamPlayer.new()
	_music_player.stream = _generate_ambient_music()
	add_child(_music_player)

	if SettingsManager:
		SettingsManager.settings_changed.connect(_on_settings_changed)
	_apply_audio_settings()


func _on_settings_changed(key: String, _value: Variant) -> void:
	if key in ["sfx_enabled", "sfx_volume", "music_enabled", "music_volume", "all"]:
		_apply_audio_settings()


func _apply_audio_settings() -> void:
	if not SettingsManager:
		return
	var sfx_db := linear_to_db(clampf(SettingsManager.sfx_volume, 0.001, 1.0))
	for p in _sfx_players:
		p.volume_db = sfx_db

	var music_db := linear_to_db(clampf(SettingsManager.music_volume * 0.55, 0.001, 1.0))
	_music_player.volume_db = music_db
	if SettingsManager.music_enabled:
		if not _music_player.playing and DisplayServer.get_name() != "headless":
			_music_player.play()
	else:
		if _music_player.playing:
			_music_player.stop()


func play_sfx(sfx_name: String) -> void:
	if SettingsManager and not SettingsManager.sfx_enabled:
		return
	if not _sfx_streams.has(sfx_name):
		return
	var player := _sfx_players[_sfx_index]
	_sfx_index = (_sfx_index + 1) % _sfx_players.size()
	player.stream = _sfx_streams[sfx_name]
	player.play()


func _build_procedural_sfx() -> void:
	_sfx_streams["click"] = _make_tone_burst(620.0, 0.045, 0.28, 120.0)
	_sfx_streams["select"] = _make_tone_burst(480.0, 0.055, 0.22, 80.0)
	_sfx_streams["move"] = _make_wood_tap(195.0, 0.095, 0.55)
	_sfx_streams["capture"] = _make_capture_thud()
	_sfx_streams["castle"] = _make_double_tap()
	_sfx_streams["check"] = _make_chord([587.33, 880.0], 0.24, 0.4)
	_sfx_streams["promote"] = _make_arpeggio([523.25, 659.25, 783.99, 1046.5], 0.075, 0.36)
	_sfx_streams["win"] = _make_arpeggio([523.25, 659.25, 783.99, 1046.5], 0.11, 0.42)
	_sfx_streams["lose"] = _make_arpeggio([440.0, 392.0, 349.23, 293.66], 0.12, 0.35)
	_sfx_streams["draw"] = _make_chord([440.0, 554.37, 659.25], 0.32, 0.32)
	_sfx_streams["illegal"] = _make_tone_burst(150.0, 0.12, 0.35, -30.0)


func _pcm_to_wav(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v := clampi(int(samples[i] * 32767.0), -32768, 32767)
		bytes[i * 2] = v & 0xFF
		bytes[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.data = bytes
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size()
	return wav


func _make_tone_burst(freq: float, dur: float, amp: float, pitch_slide: float) -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * dur)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var phase := 0.0
	for i in range(count):
		var t := float(i) / float(count)
		var env := exp(-t * 6.5) * sin(minf(t * 25.0, 1.0) * PI * 0.5)
		var cur_freq := freq + pitch_slide * t
		phase += TAU * cur_freq / float(SAMPLE_RATE)
		samples[i] = sin(phase) * env * amp
	return _pcm_to_wav(samples)


func _make_wood_tap(base_freq: float, dur: float, amp: float) -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * dur)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in range(count):
		var t := float(i) / float(SAMPLE_RATE)
		var env := exp(-t * 36.0)
		var body := sin(TAU * base_freq * t) * 0.65 + sin(TAU * base_freq * 2.42 * t) * 0.35
		var click := (rng.randf() * 2.0 - 1.0) * exp(-t * 140.0) * 0.45
		samples[i] = (body + click) * env * amp
	return _pcm_to_wav(samples)


func _make_capture_thud() -> AudioStreamWAV:
	var dur := 0.14
	var count := int(SAMPLE_RATE * dur)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	for i in range(count):
		var t := float(i) / float(SAMPLE_RATE)
		var env := exp(-t * 24.0)
		var low := sin(TAU * 125.0 * t) * 0.7 + sin(TAU * 285.0 * t) * 0.3
		var crack := (rng.randf() * 2.0 - 1.0) * exp(-t * 85.0) * 0.6
		samples[i] = (low + crack) * env * 0.65
	return _pcm_to_wav(samples)


func _make_double_tap() -> AudioStreamWAV:
	var dur := 0.22
	var count := int(SAMPLE_RATE * dur)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var offset := int(0.085 * SAMPLE_RATE)
	for i in range(count):
		var val := 0.0
		var t1 := float(i) / float(SAMPLE_RATE)
		if t1 < 0.09:
			val += sin(TAU * 190.0 * t1) * exp(-t1 * 38.0) * 0.5
		if i >= offset:
			var t2 := float(i - offset) / float(SAMPLE_RATE)
			val += sin(TAU * 230.0 * t2) * exp(-t2 * 36.0) * 0.5
		samples[i] = clampf(val, -1.0, 1.0)
	return _pcm_to_wav(samples)


func _make_chord(freqs: Array, dur: float, amp: float) -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * dur)
	var samples := PackedFloat32Array()
	samples.resize(count)
	for i in range(count):
		var t := float(i) / float(SAMPLE_RATE)
		var env := exp(-t * 7.0) * minf(t * 60.0, 1.0)
		var s := 0.0
		for f in freqs:
			s += sin(TAU * float(f) * t)
		samples[i] = (s / float(freqs.size())) * env * amp
	return _pcm_to_wav(samples)


func _make_arpeggio(freqs: Array, step_dur: float, amp: float) -> AudioStreamWAV:
	var total_dur := step_dur * float(freqs.size()) + 0.18
	var count := int(SAMPLE_RATE * total_dur)
	var samples := PackedFloat32Array()
	samples.resize(count)
	for idx in range(freqs.size()):
		var start_i := int(float(idx) * step_dur * SAMPLE_RATE)
		var f := float(freqs[idx])
		for i in range(start_i, count):
			var t := float(i - start_i) / float(SAMPLE_RATE)
			var env := exp(-t * 8.5) * minf(t * 80.0, 1.0)
			samples[i] = clampf(samples[i] + sin(TAU * f * t) * env * amp * 0.7, -1.0, 1.0)
	return _pcm_to_wav(samples)


func _generate_ambient_music() -> AudioStreamWAV:
	# Gentle warm 8-second looping ambient pad (C minor 9 -> Ab major 7)
	var dur := 8.0
	var count := int(SAMPLE_RATE * dur)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var chord_a := [130.81, 196.0, 233.08, 293.66]
	var chord_b := [103.83, 155.56, 196.0, 261.63]
	for i in range(count):
		var t := float(i) / float(SAMPLE_RATE)
		var blend := 0.5 - 0.5 * cos(TAU * t / dur)
		var val := 0.0
		for idx in range(4):
			val += sin(TAU * chord_a[idx] * t) * (1.0 - blend)
			val += sin(TAU * chord_b[idx] * t) * blend
		var shimmer := 0.85 + 0.15 * sin(TAU * 0.25 * t)
		samples[i] = (val * 0.045) * shimmer
	return _pcm_to_wav(samples, true)
