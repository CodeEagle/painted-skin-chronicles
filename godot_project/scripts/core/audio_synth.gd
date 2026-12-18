extends Node
## Procedural Foley & Adaptive Audio Synth (4-Surface Footsteps, BP Boost Pitch Climb, Shield Break Shatter & BGM Ducking)

var _sfx_player := AudioStreamPlayer.new()
var _bgm_player := AudioStreamPlayer.new()
var _duck_timer: float = 0.0
var _step_rng := RandomNumberGenerator.new()


func _ready() -> void:
	_step_rng.seed = 20261218
	add_child(_sfx_player)
	add_child(_bgm_player)
	_sfx_player.volume_db = -6.0
	_bgm_player.volume_db = -14.0


func _process(delta: float) -> void:
	if _duck_timer > 0.0:
		_duck_timer = maxf(0.0, _duck_timer - delta)
		_bgm_player.volume_db = lerpf(_bgm_player.volume_db, -22.0, minf(1.0, delta * 10.0))
	else:
		var target_db := -80.0 if GameState.muted else -14.0
		_bgm_player.volume_db = lerpf(_bgm_player.volume_db, target_db, minf(1.0, delta * 4.0))


func _make_tone_wav(freq: float, dur_sec: float, noise_mix: float = 0.0, slide_to: float = 0.0) -> AudioStreamWAV:
	var sr := 22050
	var n := int(maxf(256.0, sr * dur_sec))
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase := 0.0
	for i in range(n):
		var u := float(i) / float(n)
		var env := sin(minf(1.0, u * 12.0) * PI * 0.5) * pow(1.0 - u, 1.8)
		var f := lerpf(freq, slide_to if slide_to > 0.0 else freq, u)
		phase += TAU * f / float(sr)
		var s := sin(phase) * (1.0 - noise_mix) + _step_rng.randf_range(-1.0, 1.0) * noise_mix
		var sample := int(clampf(s * env * 22000.0, -32767.0, 32767.0))
		data[i * 2] = sample & 0xFF
		data[i * 2 + 1] = (sample >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sr
	wav.data = data
	return wav


func play_footstep(surface_type: String) -> void:
	if GameState.muted:
		return
	# 4 surface-differentiated footsteps (stone / wood / grass / water) with ±9% anti-repetition pitch jitter
	var jitter := _step_rng.randf_range(0.91, 1.09)
	var wav: AudioStreamWAV
	match surface_type:
		"wood":
			wav = _make_tone_wav(165.0 * jitter, 0.065, 0.35, 95.0)
		"grass":
			wav = _make_tone_wav(320.0 * jitter, 0.075, 0.82, 180.0)
		"water":
			wav = _make_tone_wav(520.0 * jitter, 0.095, 0.65, 860.0)
		_: # stone
			wav = _make_tone_wav(240.0 * jitter, 0.055, 0.45, 130.0)
	_sfx_player.stream = wav
	_sfx_player.play()


func play_boost_chime(boost_level: int) -> void:
	if GameState.muted:
		return
	# Octopath 3-tier BP Boost ascending bell pitch!
	var freqs := [392.0, 523.25, 659.25, 783.99]
	var f: float = freqs[clampi(boost_level, 0, 3)]
	_sfx_player.stream = _make_tone_wav(f, 0.22, 0.04, f * 1.12)
	_sfx_player.play()
	_duck_timer = 0.25


func play_hit_or_break(is_break: bool, is_weak: bool) -> void:
	if GameState.muted:
		return
	if is_break:
		_sfx_player.stream = _make_tone_wav(880.0, 0.42, 0.35, 190.0)
		_duck_timer = 0.55
	elif is_weak:
		_sfx_player.stream = _make_tone_wav(640.0, 0.18, 0.15, 920.0)
		_duck_timer = 0.22
	else:
		_sfx_player.stream = _make_tone_wav(260.0, 0.14, 0.28, 120.0)
	_sfx_player.play()


func play_ui_tick() -> void:
	if GameState.muted:
		return
	_sfx_player.stream = _make_tone_wav(740.0 * _step_rng.randf_range(0.96, 1.04), 0.045, 0.05, 880.0)
	_sfx_player.play()
