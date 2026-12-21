extends Node

const COMBO_PITCHES: Array[float] = [1.0, 1.1, 1.22, 1.35, 1.48, 1.62, 1.78, 1.95]
const SAMPLE_RATE: int = 22050
const POOL_SIZE: int = 8

var _players: Array[AudioStreamPlayer] = []
var _next_player_idx: int = 0
var _streams: Dictionary = {}
var _muted: bool = false


func _ready() -> void:
	_muted = GameState.audio_muted
	for i in range(POOL_SIZE):
		var player := AudioStreamPlayer.new()
		player.bus = "Master"
		add_child(player)
		_players.append(player)
	_build_procedural_streams()


func set_muted(muted: bool) -> void:
	_muted = muted


func is_muted() -> bool:
	return _muted


func play_drop() -> void:
	_play("drop", 0.95 + randf() * 0.1, -6.0)


func play_merge(tier: int, combo_count: int) -> void:
	var combo_idx: int = clampi(combo_count - 1, 0, COMBO_PITCHES.size() - 1)
	var tier_factor: float = 0.88 + float(tier - 1) * 0.04
	var pitch: float = COMBO_PITCHES[combo_idx] * tier_factor * ThemeManager.get_sfx_pitch_scale()
	_play("merge", pitch, -3.0 if tier < 4 else -1.5)


func play_tier8_clear() -> void:
	_play("super_merge", 1.0 * ThemeManager.get_sfx_pitch_scale(), -0.5)


func play_magnet() -> void:
	_play("magnet", 1.0 * ThemeManager.get_sfx_pitch_scale(), -7.0)


func play_ice_crack(thawed: bool) -> void:
	_play("ice_crack", (1.28 if thawed else 0.95) * ThemeManager.get_sfx_pitch_scale(), -5.0)


func play_bomb_beep(urgency: float) -> void:
	_play("beep", lerpf(0.95, 1.85, clampf(urgency, 0.0, 1.0)), -7.0)


func play_bomb_explode() -> void:
	_play("boom", 0.92 + randf() * 0.1, -1.0)


func play_danger_beep(ratio: float) -> void:
	_play("danger", lerpf(0.9, 1.75, clampf(ratio, 0.0, 1.0)), -8.0)


func play_shake() -> void:
	_play("shake", 1.0 * ThemeManager.get_sfx_pitch_scale(), -4.0)


func play_ui_tap() -> void:
	_play("tap", 1.0 * ThemeManager.get_sfx_pitch_scale(), -8.0)


func play_game_over() -> void:
	_play("game_over", 1.0 * ThemeManager.get_sfx_pitch_scale(), -3.0)


func vibrate_light() -> void:
	if not GameState.haptics_enabled:
		return
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(20, 0.35)


func vibrate_medium() -> void:
	if not GameState.haptics_enabled:
		return
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(45, 0.72)


func _play(key: String, pitch: float, volume_db: float) -> void:
	if _muted or not _streams.has(key):
		return
	var player: AudioStreamPlayer = _players[_next_player_idx]
	_next_player_idx = (_next_player_idx + 1) % POOL_SIZE
	player.stream = _streams[key]
	player.pitch_scale = clampf(pitch, 0.4, 3.0)
	player.volume_db = volume_db
	player.play()


func _build_procedural_streams() -> void:
	_streams["drop"] = _synth_tone(0.085, 190.0, 88.0, 0.35, "sine")
	_streams["merge"] = _synth_chord(0.22, [392.0, 587.33], 0.38, "triangle")
	_streams["super_merge"] = _synth_chord(0.55, [261.63, 392.0, 523.25, 783.99], 0.42, "triangle")
	_streams["magnet"] = _synth_tone(0.26, 220.0, 340.0, 0.25, "sine")
	_streams["ice_crack"] = _synth_noise_burst(0.11, 0.32, 2400.0)
	_streams["beep"] = _synth_tone(0.07, 880.0, 920.0, 0.22, "square")
	_streams["danger"] = _synth_tone(0.09, 640.0, 680.0, 0.22, "triangle")
	_streams["boom"] = _synth_explosion(0.36, 0.48)
	_streams["shake"] = _synth_noise_burst(0.22, 0.26, 650.0)
	_streams["tap"] = _synth_tone(0.045, 520.0, 640.0, 0.2, "sine")
	_streams["game_over"] = _synth_tone(0.48, 330.0, 110.0, 0.32, "triangle")


func _synth_tone(duration: float, freq_start: float, freq_end: float, amp: float, wave: String) -> AudioStreamWAV:
	var count: int = maxi(1, int(SAMPLE_RATE * duration))
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase: float = 0.0
	for i in range(count):
		var t: float = float(i) / float(count)
		var freq: float = lerpf(freq_start, freq_end, t)
		phase += TAU * freq / float(SAMPLE_RATE)
		var env: float = (1.0 - t) * minf(1.0, t * 24.0)
		var sample: float = _osc(phase, wave) * amp * env
		_write_pcm16(data, i, sample)
	return _make_wav(data)


func _synth_chord(duration: float, freqs: Array, amp: float, wave: String) -> AudioStreamWAV:
	var count: int = maxi(1, int(SAMPLE_RATE * duration))
	var data := PackedByteArray()
	data.resize(count * 2)
	var inv_n: float = 1.0 / float(maxi(1, freqs.size()))
	for i in range(count):
		var t: float = float(i) / float(count)
		var time_sec: float = float(i) / float(SAMPLE_RATE)
		var env: float = pow(1.0 - t, 1.45) * minf(1.0, t * 32.0)
		var sum: float = 0.0
		for f in freqs:
			sum += _osc(TAU * float(f) * time_sec, wave)
		_write_pcm16(data, i, sum * inv_n * amp * env)
	return _make_wav(data)


func _synth_noise_burst(duration: float, amp: float, cutoff_hz: float) -> AudioStreamWAV:
	var count: int = maxi(1, int(SAMPLE_RATE * duration))
	var data := PackedByteArray()
	data.resize(count * 2)
	var prev: float = 0.0
	var alpha: float = clampf(cutoff_hz / float(SAMPLE_RATE), 0.02, 0.98)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	for i in range(count):
		var t: float = float(i) / float(count)
		var env: float = pow(1.0 - t, 1.8)
		var white: float = rng.randf_range(-1.0, 1.0)
		prev = lerpf(prev, white, alpha)
		_write_pcm16(data, i, prev * amp * env)
	return _make_wav(data)


func _synth_explosion(duration: float, amp: float) -> AudioStreamWAV:
	var count: int = maxi(1, int(SAMPLE_RATE * duration))
	var data := PackedByteArray()
	data.resize(count * 2)
	var prev: float = 0.0
	var phase: float = 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 9001
	for i in range(count):
		var t: float = float(i) / float(count)
		var env: float = pow(1.0 - t, 1.55)
		phase += TAU * lerpf(115.0, 32.0, t) / float(SAMPLE_RATE)
		prev = lerpf(prev, rng.randf_range(-1.0, 1.0), 0.14)
		var sample: float = (sin(phase) * 0.55 + prev * 0.45) * amp * env
		_write_pcm16(data, i, sample)
	return _make_wav(data)


func _osc(phase: float, wave: String) -> float:
	match wave:
		"triangle":
			return (2.0 / PI) * asin(sin(phase))
		"square":
			return 0.6 if sin(phase) >= 0.0 else -0.6
		_:
			return sin(phase)


func _write_pcm16(data: PackedByteArray, index: int, sample: float) -> void:
	var clamped: float = clampf(sample, -1.0, 1.0)
	var pcm: int = int(round(clamped * 32767.0))
	var offset: int = index * 2
	data[offset] = pcm & 0xFF
	data[offset + 1] = (pcm >> 8) & 0xFF


func _make_wav(data: PackedByteArray) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = data
	return wav
