extends Node
## Autoload Singleton: AdaptiveBGM — Real-time Procedural Eastern Pentatonic JRPG BGM Synthesizer
## LUDUS-HARNESS v7.5 (`HD2D-WEB-AUDIO-PERF-01`):
##   - Desktop Native: Real-time 22050 Hz AudioStreamGenerator (0.25s ring buffer)
##   - WebAssembly / Mobile Web: Zero-per-frame-CPU lazy chunk-baked seamless 11025 Hz AudioStreamWAV loop!
##     Bakes each mood ONCE across tiny ~1.5ms LUT slices, wraps note tails cleanly across the seam,
##     then hands off to native WebAudio `AudioStreamWAV.LOOP_FORWARD` (0.00 ms/frame GDScript CPU!).
## Zero external audio files — D-minor pentatonic synthesis across 5 musical moods:
##   - "title"   : Serene D-minor pentatonic distant temple bells + soft plucked guzheng arpeggio
##   - "town"    : Warm dusk Eastern flute/bell melody + gentle low drone
##   - "trail"   : Mysterious ambient pentatonic pulse + sparkling firefly high chimes
##   - "battle"  : Driving 132 BPM JRPG taiko-style percussion pulse + urgent pentatonic bass & lead
##   - "boss_p2" : Elevated heroic octave + faster harmonic drive

const MIX_RATE: float = 22050.0
const WEB_WAV_RATE: int = 11025
const WEB_BAKE_SLICE_SAMPLES: int = 2400
const SIN_LUT_SIZE: int = 1024
const BUFFER_LENGTH: float = 0.25
const MAX_FRAMES_PER_TICK: int = 1536
const MAX_VOICES: int = 12
const BASE_BGM_DB: float = -10.0
const PAUSED_ATTEN_DB: float = -5.0

const VALID_MOODS: PackedStringArray = ["title", "town", "trail", "battle", "boss_p2"]

# Voice instrument archetypes
const INST_BELL: int = 0
const INST_GUZHENG: int = 1
const INST_FLUTE: int = 2
const INST_CHIME: int = 3
const INST_TAIKO: int = 4
const INST_RIM: int = 5
const INST_BASS: int = 6
const INST_LEAD: int = 7

# D-minor Pentatonic frequencies (D, F, G, A, C) across octaves 2..6
const D2: float = 73.42
const F2: float = 87.31
const G2: float = 98.00
const A2: float = 110.00
const C3: float = 130.81
const D3: float = 146.83
const F3: float = 174.61
const G3: float = 196.00
const A3: float = 220.00
const C4: float = 261.63
const D4: float = 293.66
const F4: float = 349.23
const G4: float = 392.00
const A4: float = 440.00
const C5: float = 523.25
const D5: float = 587.33
const F5: float = 698.46
const G5: float = 783.99
const A5: float = 880.00
const C6: float = 1046.50
const D6: float = 1174.66

# Per-mood pentatonic patterns (0.0 = rest)
const TITLE_GUZHENG: Array[float] = [
	D3, A3, D4, F4, A4, G4, F4, D4,
	C4, G3, C4, F4, A4, D5, A4, F4,
]
const TITLE_BELLS: Array[float] = [
	D4, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
	A3, 0.0, 0.0, 0.0, F4, 0.0, 0.0, 0.0,
]

const TOWN_FLUTE: Array[float] = [
	D4, 0.0, F4, G4, A4, 0.0, G4, F4,
	D4, C4, D4, 0.0, A4, C5, A4, G4,
]
const TOWN_BELLS: Array[float] = [
	D5, 0.0, 0.0, 0.0, A4, 0.0, 0.0, 0.0,
	F4, 0.0, 0.0, 0.0, C5, 0.0, 0.0, 0.0,
]

const TRAIL_PULSE: Array[float] = [
	D3, 0.0, A2, 0.0, C3, 0.0, G2, 0.0,
	D3, 0.0, F3, 0.0, A2, 0.0, C3, 0.0,
]
const TRAIL_CHIMES: Array[float] = [
	0.0, D6, 0.0, A5, 0.0, 0.0, F5, 0.0,
	C6, 0.0, 0.0, G5, A5, 0.0, D6, 0.0,
]

const BATTLE_BASS: Array[float] = [
	D2, D2, F2, D2, G2, G2, A2, C3,
	D2, D2, A2, G2, F2, F2, G2, A2,
]
const BATTLE_LEAD: Array[float] = [
	D4, 0.0, F4, G4, A4, 0.0, C5, A4,
	G4, F4, G4, A4, D5, C5, A4, G4,
]

const BOSS_P2_BASS: Array[float] = [
	D2, D3, F2, F3, G2, G3, A2, C3,
	D2, D3, C3, A2, G2, G3, A2, A2,
]
const BOSS_P2_LEAD: Array[float] = [
	D5, F5, G5, A5, C6, A5, G5, F5,
	G5, A5, C6, D6, C6, A5, G5, A5,
]

var _player: AudioStreamPlayer
var _generator: AudioStreamGenerator
var _playback: AudioStreamGeneratorPlayback

var _current_mood: String = "title"
var _pending_mood: String = ""
var _transition_gain: float = 1.0
var _fading_out_for_switch: bool = false

var _is_headless: bool = false
var _use_web_wav_mode: bool = false
var _playback_ready: bool = false
var _is_stopped: bool = false

# Web AudioStreamWAV lazy chunk-baked cache (0.00 ms/frame once baked!)
var _sin_lut: PackedFloat32Array = PackedFloat32Array()
var _web_wav_cache: Dictionary = {}  # mood_name -> AudioStreamWAV
var _web_baking_mood: String = ""
var _web_bake_buf: PackedFloat32Array = PackedFloat32Array()
var _web_bake_loop_len: int = 0
var _web_bake_total_len: int = 0
var _web_bake_cursor: int = 0
var _web_bake_step_samples: float = 4000.0

# Volume & ducking state
var _current_volume_db: float = -40.0
var _duck_timer: float = 0.0
var _duck_target_db: float = 0.0
var _current_duck_db: float = 0.0

# Synthesis state
var _step_index: int = 0
var _step_sample_accum: float = 0.0
var _drone_phase_a: float = 0.0
var _drone_phase_b: float = 0.0
var _drone_lfo_phase: float = 0.0
var _drone_gain: float = 0.0
var _noise_state: int = 2463534242

# Fixed-capacity polyphonic voice pool (parallel typed arrays avoid per-sample dict lookups)
var _v_active: PackedByteArray = PackedByteArray()
var _v_inst: PackedInt32Array = PackedInt32Array()
var _v_freq: PackedFloat32Array = PackedFloat32Array()
var _v_phase: PackedFloat32Array = PackedFloat32Array()
var _v_phase2: PackedFloat32Array = PackedFloat32Array()
var _v_phase3: PackedFloat32Array = PackedFloat32Array()
var _v_age: PackedFloat32Array = PackedFloat32Array()
var _v_dur: PackedFloat32Array = PackedFloat32Array()
var _v_amp: PackedFloat32Array = PackedFloat32Array()
var _v_pan: PackedFloat32Array = PackedFloat32Array()
var _next_voice_slot: int = 0

var _frame_chunk: PackedVector2Array = PackedVector2Array()


func _init() -> void:
	_init_voice_pool()
	_sin_lut.resize(SIN_LUT_SIZE)
	for i in range(SIN_LUT_SIZE):
		_sin_lut[i] = sin(float(i) * (TAU / float(SIN_LUT_SIZE)))


func _ready() -> void:
	# Keep filling ring buffer even if Pause Menu pauses the SceneTree so audio never underruns
	process_mode = Node.PROCESS_MODE_ALWAYS
	_is_headless = (
		DisplayServer.get_name() == "headless"
		or AudioServer.get_driver_name() == "Dummy"
	)
	_use_web_wav_mode = OS.has_feature("web") and not _is_headless
	_setup_audio_player()
	if _use_web_wav_mode:
		_activate_web_mood(_current_mood)
	else:
		_trigger_step(_current_mood, 0)
		_step_index = 1


func _init_voice_pool() -> void:
	_v_active.resize(MAX_VOICES)
	_v_inst.resize(MAX_VOICES)
	_v_freq.resize(MAX_VOICES)
	_v_phase.resize(MAX_VOICES)
	_v_phase2.resize(MAX_VOICES)
	_v_phase3.resize(MAX_VOICES)
	_v_age.resize(MAX_VOICES)
	_v_dur.resize(MAX_VOICES)
	_v_amp.resize(MAX_VOICES)
	_v_pan.resize(MAX_VOICES)
	_clear_voices()


func _clear_voices() -> void:
	for i in range(MAX_VOICES):
		_v_active[i] = 0
		_v_age[i] = 0.0
		_v_amp[i] = 0.0


func _setup_audio_player() -> void:
	_player = AudioStreamPlayer.new()
	_player.name = "AdaptiveBGMPlayer"
	_player.volume_db = _current_volume_db

	if _use_web_wav_mode:
		# Web fast path uses native WebAudio looping AudioStreamWAV (zero per-frame GDScript PCM work!)
		add_child(_player)
		return

	_generator = AudioStreamGenerator.new()
	_generator.mix_rate = MIX_RATE
	_generator.buffer_length = BUFFER_LENGTH
	_player.stream = _generator
	_player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	add_child(_player)

	if not _is_headless and not _is_stopped:
		_try_start_playback()


func _try_start_playback() -> void:
	if _player == null or _is_headless or _is_stopped:
		return
	if _use_web_wav_mode:
		if _web_wav_cache.has(_current_mood):
			var wav: AudioStreamWAV = _web_wav_cache[_current_mood]
			if _player.stream != wav:
				_player.stream = wav
			if not _player.playing:
				_player.play()
			_playback_ready = _player.playing
		elif _web_baking_mood != _current_mood:
			_start_web_wav_bake(_current_mood)
		return

	if not _player.playing:
		_player.play()
	var pb := _player.get_stream_playback()
	if pb is AudioStreamGeneratorPlayback:
		_playback = pb as AudioStreamGeneratorPlayback
		_playback_ready = true
	else:
		_playback = null
		_playback_ready = false


func _activate_web_mood(mood: String) -> void:
	if _is_headless or _is_stopped or _player == null:
		return
	if _web_wav_cache.has(mood):
		_web_baking_mood = ""
		var wav: AudioStreamWAV = _web_wav_cache[mood]
		if _player.stream != wav:
			_player.stream = wav
		if not _player.playing:
			_player.play()
		_playback_ready = _player.playing
	else:
		_start_web_wav_bake(mood)


func _start_web_wav_bake(mood: String) -> void:
	_web_baking_mood = mood
	var step_sec := _step_duration_seconds(mood)
	_web_bake_step_samples = float(WEB_WAV_RATE) * step_sec
	_web_bake_loop_len = maxi(WEB_WAV_RATE, int(round(_web_bake_step_samples * 16.0)))
	var tail_len := maxi(1024, int(round(_web_bake_step_samples * 2.0)))
	_web_bake_total_len = _web_bake_loop_len + tail_len
	_web_bake_buf.resize(_web_bake_total_len)
	_web_bake_cursor = 0

	# Reset synth voice pool for clean deterministic offline bake
	_clear_voices()
	_step_index = 1
	_step_sample_accum = 0.0
	_drone_phase_a = 0.0
	_drone_phase_b = 0.0
	_drone_lfo_phase = 0.0
	_drone_gain = _target_drone_level(mood)
	_trigger_step(mood, 0)


func _step_web_wav_bake() -> void:
	if _web_baking_mood.is_empty():
		return
	var end_n := mini(_web_bake_cursor + WEB_BAKE_SLICE_SAMPLES, _web_bake_total_len)
	var dt: float = 1.0 / float(WEB_WAV_RATE)
	var lut_scale: float = float(SIN_LUT_SIZE) / TAU
	var lut_mask: int = SIN_LUT_SIZE - 1
	var step_samples: float = _web_bake_step_samples
	var drone_base_inc: float = TAU * D2 * dt
	var drone_fifth_inc: float = TAU * A2 * dt
	var drone_lfo_inc: float = TAU * 0.22 * dt
	var loop_len: int = _web_bake_loop_len
	var mood: String = _web_baking_mood

	for n in range(_web_bake_cursor, end_n):
		if n < loop_len:
			_step_sample_accum += 1.0
			if _step_sample_accum >= step_samples:
				_step_sample_accum -= step_samples
				if _step_index < 16:
					_trigger_step(mood, _step_index)
				_step_index += 1

		var sig: float = 0.0
		if n < loop_len:
			_drone_phase_a += drone_base_inc
			_drone_phase_b += drone_fifth_inc
			_drone_lfo_phase += drone_lfo_inc
			var lfo: float = 0.85 + 0.15 * _sin_lut[int(_drone_lfo_phase * lut_scale) & lut_mask]
			var da: float = _sin_lut[int(_drone_phase_a * lut_scale) & lut_mask]
			var db: float = _sin_lut[int(_drone_phase_b * lut_scale) & lut_mask]
			sig = (da * 0.68 + db * 0.32) * _drone_gain * lfo

		for i in range(MAX_VOICES):
			if _v_active[i] == 0:
				continue
			var age: float = _v_age[i]
			var dur: float = _v_dur[i]
			if age >= dur:
				_v_active[i] = 0
				continue
			var u: float = age / dur
			var inst: int = _v_inst[i]
			var freq: float = _v_freq[i]
			var p1: float = _v_phase[i] + TAU * freq * dt
			_v_phase[i] = p1
			var s1: float = _sin_lut[int(p1 * lut_scale) & lut_mask]
			var s: float = 0.0
			var decay: float = maxf(0.0, 1.0 - u)
			var decay2: float = decay * decay

			match inst:
				INST_BELL:
					var p2: float = _v_phase2[i] + TAU * (freq * 2.0) * dt
					_v_phase2[i] = p2
					var s2: float = _sin_lut[int(p2 * lut_scale) & lut_mask]
					var atk: float = minf(1.0, age * 80.0)
					s = (s1 * 0.70 * decay2 + s2 * 0.30 * decay2 * decay) * atk
				INST_GUZHENG:
					var p2: float = _v_phase2[i] + TAU * (freq * 2.0) * dt
					_v_phase2[i] = p2
					var s2: float = _sin_lut[int(p2 * lut_scale) & lut_mask]
					var atk: float = minf(1.0, age * 180.0)
					s = (s1 * 0.72 * decay2 + s2 * 0.28 * decay2 * decay2) * atk
				INST_FLUTE:
					var atk: float = minf(1.0, age * 14.0)
					var rel: float = minf(1.0, decay * 3.8)
					s = s1 * 0.90 * atk * rel
				INST_CHIME:
					var p2: float = _v_phase2[i] + TAU * (freq * 3.01) * dt
					_v_phase2[i] = p2
					var s2: float = _sin_lut[int(p2 * lut_scale) & lut_mask]
					s = (s1 * 0.75 + s2 * 0.25 * decay) * decay2 * minf(1.0, age * 160.0)
				INST_TAIKO:
					var inst_hz: float = 46.0 + (freq - 46.0) * maxf(0.0, 1.0 - age * 10.0)
					var pt: float = _v_phase2[i] + TAU * inst_hz * dt
					_v_phase2[i] = pt
					s = _sin_lut[int(pt * lut_scale) & lut_mask] * decay2
				INST_RIM:
					s = (_next_white_noise() * 0.48 + s1 * 0.52) * decay2 * decay
				INST_BASS:
					var p2: float = _v_phase2[i] + TAU * (freq * 2.0) * dt
					_v_phase2[i] = p2
					s = (s1 * 0.78 + _sin_lut[int(p2 * lut_scale) & lut_mask] * 0.22) * decay * minf(1.0, age * 120.0)
				INST_LEAD:
					var p2: float = _v_phase2[i] + TAU * (freq * 2.0) * dt
					_v_phase2[i] = p2
					var atk: float = minf(1.0, age * 55.0)
					var rel: float = minf(1.0, decay * 3.4)
					s = (s1 * 0.68 + _sin_lut[int(p2 * lut_scale) & lut_mask] * 0.32) * atk * rel

			_v_age[i] = age + dt
			sig += s * _v_amp[i]

		_web_bake_buf[n] = sig

	_web_bake_cursor = end_n
	if _web_bake_cursor < _web_bake_total_len:
		return

	# Wrap tail back onto loop head so ringing bells/plucks cross the loop seam with ZERO click!
	var tail_len := _web_bake_total_len - loop_len
	for i in range(mini(tail_len, loop_len)):
		_web_bake_buf[i] += _web_bake_buf[loop_len + i]

	# Soft-saturate and encode little-endian 16-bit signed PCM AudioStreamWAV
	var pcm := PackedByteArray()
	pcm.resize(loop_len * 2)
	for i in range(loop_len):
		var v: float = _web_bake_buf[i]
		v = v / (1.0 + absf(v) * 0.45)
		var iv: int = clampi(int(round(v * 31000.0)), -32767, 32767)
		if iv < 0:
			iv += 65536
		pcm[i * 2] = iv & 0xFF
		pcm[i * 2 + 1] = (iv >> 8) & 0xFF

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.stereo = false
	wav.mix_rate = WEB_WAV_RATE
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = loop_len
	wav.data = pcm

	_web_wav_cache[mood] = wav
	_web_baking_mood = ""
	_web_bake_buf.resize(0)
	_clear_voices()

	if mood == _current_mood and not _is_stopped and _player != null:
		_player.stream = wav
		_player.play()
		_playback_ready = _player.playing


func set_mood(mood_name: String) -> void:
	var clean := mood_name.strip_edges().to_lower()
	if not VALID_MOODS.has(clean):
		push_warning("AdaptiveBGM: unknown mood '%s', defaulting to 'title'" % mood_name)
		clean = "title"

	_is_stopped = false
	if not is_inside_tree():
		_current_mood = clean
		_pending_mood = ""
		_transition_gain = 1.0
		_fading_out_for_switch = false
		return

	if clean == _current_mood and not _fading_out_for_switch:
		if not _is_headless and not _playback_ready:
			_try_start_playback()
		return

	if _is_headless or not _playback_ready:
		_apply_mood_immediate(clean)
		return

	_pending_mood = clean
	_fading_out_for_switch = true


func get_mood() -> String:
	return _pending_mood if _fading_out_for_switch and not _pending_mood.is_empty() else _current_mood


func is_playing_bgm() -> bool:
	return _playback_ready and _player != null and _player.playing and not _is_stopped


func stop_bgm() -> void:
	_is_stopped = true
	_playback_ready = false
	_playback = null
	_web_baking_mood = ""
	if _player != null and _player.playing:
		_player.stop()


func start_bgm() -> void:
	_is_stopped = false
	if not _is_headless and is_inside_tree():
		_try_start_playback()


func duck_for_impact(duration: float = 0.35, duck_db: float = -10.0) -> void:
	var clamped_dur := maxf(0.05, duration)
	var clamped_db := clampf(duck_db, -36.0, 0.0)
	_duck_timer = maxf(_duck_timer, clamped_dur)
	_duck_target_db = minf(_duck_target_db, clamped_db)


func _apply_mood_immediate(mood: String) -> void:
	_current_mood = mood
	_pending_mood = ""
	_fading_out_for_switch = false
	if _use_web_wav_mode:
		_activate_web_mood(mood)
		return
	_step_index = 0
	_step_sample_accum = 0.0
	_clear_voices()
	_trigger_step(_current_mood, 0)
	_step_index = 1


func _process(delta: float) -> void:
	var safe_delta := clampf(delta, 0.0, 0.1)

	# 1. Smooth mood switch fade-out -> swap -> fade-in
	if _fading_out_for_switch:
		_transition_gain = maxf(0.0, _transition_gain - safe_delta * 4.6)
		if _transition_gain <= 0.001:
			_apply_mood_immediate(_pending_mood)
	else:
		_transition_gain = minf(1.0, _transition_gain + safe_delta * 2.8)

	# 2. Smooth impact ducking envelope
	if _duck_timer > 0.0:
		_duck_timer = maxf(0.0, _duck_timer - safe_delta)
		_current_duck_db = lerpf(_current_duck_db, _duck_target_db, minf(1.0, safe_delta * 18.0))
		if _duck_timer <= 0.0:
			_duck_target_db = 0.0
	else:
		_current_duck_db = lerpf(_current_duck_db, 0.0, minf(1.0, safe_delta * 5.2))

	# 3. Sync GameState mute / master_volume_db + smooth fade
	var is_muted := false
	var master_db := -4.0
	var gs: Node = get_node_or_null("/root/GameState") if is_inside_tree() else null
	if gs != null:
		if "muted" in gs:
			is_muted = bool(gs.get("muted"))
		if "master_volume_db" in gs:
			master_db = float(gs.get("master_volume_db"))

	var target_db := -80.0
	if not is_muted and not _is_stopped:
		target_db = clampf(BASE_BGM_DB + master_db + _current_duck_db, -60.0, 0.0)
		if _use_web_wav_mode and _transition_gain < 0.995:
			target_db = maxf(-60.0, target_db + linear_to_db(maxf(0.002, _transition_gain)))
		if is_inside_tree() and get_tree() != null and get_tree().paused:
			target_db = maxf(-60.0, target_db + PAUSED_ATTEN_DB)

	var fade_rate := 10.0 if is_muted else 5.0
	_current_volume_db = lerpf(_current_volume_db, target_db, minf(1.0, safe_delta * fade_rate))
	if _player != null:
		_player.volume_db = _current_volume_db

	# 4. Headless / stopped guard
	if _is_headless or _is_stopped:
		return

	# 5. WebAssembly / Mobile Web Zero-CPU Native Looping WAV Fast Path
	if _use_web_wav_mode:
		if not _web_baking_mood.is_empty():
			_step_web_wav_bake()
		elif not _playback_ready or not _player.playing:
			_try_start_playback()
		return

	# 6. Native Desktop Real-time AudioStreamGenerator path
	if not _playback_ready or _playback == null or not _player.playing:
		_try_start_playback()
		if not _playback_ready or _playback == null:
			return

	_fill_buffer()


func _step_duration_seconds(mood: String) -> float:
	match mood:
		"title":
			return 60.0 / 68.0 * 0.5
		"town":
			return 60.0 / 84.0 * 0.5
		"trail":
			return 60.0 / 96.0 * 0.5
		"battle":
			return 60.0 / 132.0 * 0.5
		"boss_p2":
			return 60.0 / 148.0 * 0.5
		_:
			return 0.40


func _step_duration_samples(mood: String) -> float:
	return MIX_RATE * _step_duration_seconds(mood)


func _target_drone_level(mood: String) -> float:
	match mood:
		"title":
			return 0.10
		"town":
			return 0.14
		"trail":
			return 0.11
		"battle":
			return 0.06
		"boss_p2":
			return 0.09
		_:
			return 0.10


func _spawn_voice(inst: int, freq: float, dur: float, amp: float, pan: float = 0.0) -> void:
	if freq <= 0.0 or amp <= 0.0001:
		return
	var slot := -1
	for i in range(MAX_VOICES):
		if _v_active[i] == 0:
			slot = i
			break
	if slot < 0:
		slot = _next_voice_slot
		_next_voice_slot = (_next_voice_slot + 1) % MAX_VOICES

	_v_active[slot] = 1
	_v_inst[slot] = inst
	_v_freq[slot] = freq
	_v_phase[slot] = 0.0
	_v_phase2[slot] = 0.0
	_v_phase3[slot] = 0.0
	_v_age[slot] = 0.0
	_v_dur[slot] = maxf(0.04, dur)
	_v_amp[slot] = amp
	_v_pan[slot] = clampf(pan, -0.75, 0.75)


func _trigger_step(mood: String, idx: int) -> void:
	var s16 := idx % 16
	var s8 := idx % 8
	var bar_toggle := (idx / 16) % 2

	match mood:
		"title":
			var gz_freq := TITLE_GUZHENG[s16]
			if gz_freq > 0.0:
				var pan := -0.32 if (s16 % 2 == 0) else 0.32
				_spawn_voice(INST_GUZHENG, gz_freq, 1.35, 0.17, pan)
			var bell_freq := TITLE_BELLS[s16]
			if bell_freq > 0.0:
				var b_freq := bell_freq if bar_toggle == 0 else bell_freq * 1.5
				_spawn_voice(INST_BELL, b_freq, 3.20, 0.18, -0.18 if s16 == 0 else 0.22)

		"town":
			var fl_freq := TOWN_FLUTE[s16]
			if fl_freq > 0.0:
				if bar_toggle == 1 and s16 == 12:
					fl_freq = D5
				_spawn_voice(INST_FLUTE, fl_freq, 0.72, 0.19, 0.08)
			var tb_freq := TOWN_BELLS[s16]
			if tb_freq > 0.0:
				_spawn_voice(INST_BELL, tb_freq, 1.95, 0.11, -0.28)
			if s8 == 0 or s8 == 4:
				_spawn_voice(INST_GUZHENG, D3 if s8 == 0 else A3, 0.95, 0.10, -0.20 if s8 == 0 else 0.20)

		"trail":
			var p_freq := TRAIL_PULSE[s16]
			if p_freq > 0.0:
				_spawn_voice(INST_BASS, p_freq, 0.62, 0.15, 0.0)
			var ch_freq := TRAIL_CHIMES[s16]
			if ch_freq > 0.0:
				var c_pan := -0.48 + 0.96 * (float((idx * 7) % 11) / 10.0)
				_spawn_voice(INST_CHIME, ch_freq, 1.45, 0.13, c_pan)
			if s16 == 0 or s16 == 10:
				_spawn_voice(INST_GUZHENG, F4 if s16 == 0 else A4, 1.25, 0.10, 0.28 if s16 == 0 else -0.28)

		"battle":
			if s8 == 0 or s8 == 3 or s8 == 4 or s8 == 6:
				var accent := 0.34 if (s8 == 0 or s8 == 4) else 0.23
				_spawn_voice(INST_TAIKO, 128.0 if s8 == 0 else 112.0, 0.26, accent, 0.0)
			if s8 == 2 or s8 == 5 or s8 == 7:
				_spawn_voice(INST_RIM, 860.0 if s8 == 2 else 1020.0, 0.075, 0.14, 0.24 if s8 == 2 else -0.24)
			var b_freq := BATTLE_BASS[s16]
			if b_freq > 0.0:
				_spawn_voice(INST_BASS, b_freq, 0.24, 0.22, -0.06)
			var l_freq := BATTLE_LEAD[s16]
			if l_freq > 0.0:
				_spawn_voice(INST_LEAD, l_freq, 0.36, 0.18, 0.12)
			if s16 == 0:
				_spawn_voice(INST_BELL, D4, 1.15, 0.13, -0.25)

		"boss_p2":
			if s8 == 0 or s8 == 2 or s8 == 3 or s8 == 4 or s8 == 6 or s8 == 7:
				var accent2 := 0.36 if (s8 == 0 or s8 == 4) else 0.24
				_spawn_voice(INST_TAIKO, 142.0 if (s8 % 4 == 0) else 118.0, 0.23, accent2, 0.0)
			if s8 == 1 or s8 == 3 or s8 == 5 or s8 == 7:
				_spawn_voice(INST_RIM, 1140.0, 0.065, 0.15, -0.26 if (s8 % 4 == 1) else 0.26)
			var b2_freq := BOSS_P2_BASS[s16]
			if b2_freq > 0.0:
				_spawn_voice(INST_BASS, b2_freq, 0.22, 0.24, -0.08)
			var l2_freq := BOSS_P2_LEAD[s16]
			if l2_freq > 0.0:
				_spawn_voice(INST_LEAD, l2_freq, 0.32, 0.18, 0.14)
				if s16 % 2 == 0:
					_spawn_voice(INST_GUZHENG, l2_freq * 0.5, 0.42, 0.14, -0.24)
			if s16 == 0 or s16 == 8:
				_spawn_voice(INST_BELL, D5 if s16 == 0 else A4, 1.55, 0.17, 0.0)


func _fill_buffer() -> void:
	var avail := _playback.get_frames_available()
	if avail <= 0:
		return
	var to_fill := mini(avail, MAX_FRAMES_PER_TICK)
	if _frame_chunk.size() != to_fill:
		_frame_chunk.resize(to_fill)

	var dt: float = 1.0 / MIX_RATE
	var step_samples: float = _step_duration_samples(_current_mood)
	var target_drone: float = _target_drone_level(_current_mood)
	var drone_base_hz: float = D2
	var drone_fifth_hz: float = A2
	var trans_gain: float = _transition_gain

	for n in range(to_fill):
		_step_sample_accum += 1.0
		if _step_sample_accum >= step_samples:
			_step_sample_accum -= step_samples
			_trigger_step(_current_mood, _step_index)
			_step_index += 1

		_drone_gain += (target_drone - _drone_gain) * 0.0012
		_drone_phase_a = fmod(_drone_phase_a + TAU * drone_base_hz * dt, TAU)
		_drone_phase_b = fmod(_drone_phase_b + TAU * drone_fifth_hz * dt, TAU)
		_drone_lfo_phase = fmod(_drone_lfo_phase + TAU * 0.22 * dt, TAU)
		var lfo: float = 0.85 + 0.15 * sin(_drone_lfo_phase)
		var drone_sig: float = (sin(_drone_phase_a) * 0.68 + sin(_drone_phase_b) * 0.32) * _drone_gain * lfo

		var mix_l: float = drone_sig
		var mix_r: float = drone_sig

		for i in range(MAX_VOICES):
			if _v_active[i] == 0:
				continue
			var age: float = _v_age[i]
			var dur: float = _v_dur[i]
			if age >= dur:
				_v_active[i] = 0
				continue

			var u: float = age / dur
			var inst: int = _v_inst[i]
			var freq: float = _v_freq[i]
			var amp: float = _v_amp[i]
			var s: float = 0.0

			match inst:
				INST_BELL:
					var p1: float = _v_phase[i] + TAU * freq * dt
					var p2: float = _v_phase2[i] + TAU * (freq * 2.0) * dt
					var p3: float = _v_phase3[i] + TAU * (freq * 2.756) * dt
					_v_phase[i] = fmod(p1, TAU)
					_v_phase2[i] = fmod(p2, TAU)
					_v_phase3[i] = fmod(p3, TAU)
					var atk: float = minf(1.0, age / 0.012)
					var env1: float = exp(-u * 3.8)
					var env2: float = exp(-u * 6.5)
					s = (sin(p1) * 0.62 * env1 + sin(p2) * 0.24 * env2 + sin(p3) * 0.14 * env2) * atk

				INST_GUZHENG:
					var p1: float = _v_phase[i] + TAU * freq * dt
					var p2: float = _v_phase2[i] + TAU * (freq * 2.0) * dt
					var p3: float = _v_phase3[i] + TAU * (freq * 3.0) * dt
					_v_phase[i] = fmod(p1, TAU)
					_v_phase2[i] = fmod(p2, TAU)
					_v_phase3[i] = fmod(p3, TAU)
					var atk: float = minf(1.0, age / 0.005)
					var body_env: float = exp(-u * 4.4)
					var bright_env: float = exp(-u * 12.0)
					s = (sin(p1) * 0.64 * body_env + sin(p2) * 0.24 * bright_env + sin(p3) * 0.12 * bright_env) * atk

				INST_FLUTE:
					var vib: float = 1.0 + 0.0085 * sin(age * TAU * 5.2) * minf(1.0, age * 3.5)
					var p1: float = _v_phase[i] + TAU * (freq * vib) * dt
					var p2: float = _v_phase2[i] + TAU * (freq * 2.0 * vib) * dt
					_v_phase[i] = fmod(p1, TAU)
					_v_phase2[i] = fmod(p2, TAU)
					var atk: float = minf(1.0, age / 0.075)
					var rel: float = minf(1.0, (1.0 - u) * 3.8)
					var breath: float = _next_white_noise() * 0.035 * atk
					s = (sin(p1) * 0.78 + sin(p2) * 0.18 + breath) * atk * rel

				INST_CHIME:
					var p1: float = _v_phase[i] + TAU * freq * dt
					var p2: float = _v_phase2[i] + TAU * (freq * 3.01) * dt
					_v_phase[i] = fmod(p1, TAU)
					_v_phase2[i] = fmod(p2, TAU)
					var atk: float = minf(1.0, age / 0.006)
					var env: float = exp(-u * 5.2)
					s = (sin(p1) * 0.74 + sin(p2) * 0.26 * exp(-u * 8.5)) * atk * env

				INST_TAIKO:
					var pitch_env: float = exp(-age * 24.0)
					var inst_hz: float = 46.0 + (freq - 46.0) * pitch_env
					var p1: float = _v_phase[i] + TAU * inst_hz * dt
					_v_phase[i] = fmod(p1, TAU)
					var env: float = exp(-u * 5.6)
					var hit_snap: float = _next_white_noise() * exp(-age * 95.0) * 0.35
					s = (sin(p1) * 0.92 + hit_snap) * env

				INST_RIM:
					var p1: float = _v_phase[i] + TAU * freq * dt
					_v_phase[i] = fmod(p1, TAU)
					var env: float = exp(-u * 10.5)
					var click: float = _next_white_noise() * 0.55 + sin(p1) * 0.45
					s = click * env

				INST_BASS:
					var p1: float = _v_phase[i] + TAU * freq * dt
					var p2: float = _v_phase2[i] + TAU * (freq * 2.0) * dt
					_v_phase[i] = fmod(p1, TAU)
					_v_phase2[i] = fmod(p2, TAU)
					var atk: float = minf(1.0, age / 0.008)
					var env: float = exp(-u * 3.2)
					s = (sin(p1) * 0.76 + sin(p2) * 0.24) * atk * env

				INST_LEAD:
					var vib: float = 1.0 + 0.007 * sin(age * TAU * 5.8)
					var p1: float = _v_phase[i] + TAU * (freq * vib) * dt
					var p2: float = _v_phase2[i] + TAU * (freq * 2.0 * vib) * dt
					var p3: float = _v_phase3[i] + TAU * (freq * 3.0 * vib) * dt
					_v_phase[i] = fmod(p1, TAU)
					_v_phase2[i] = fmod(p2, TAU)
					_v_phase3[i] = fmod(p3, TAU)
					var atk: float = minf(1.0, age / 0.018)
					var rel: float = minf(1.0, (1.0 - u) * 3.4)
					s = (sin(p1) * 0.62 + sin(p2) * 0.25 + sin(p3) * 0.13) * atk * rel

			_v_age[i] = age + dt
			var out: float = s * amp
			var pan: float = _v_pan[i]
			mix_l += out * (1.0 - maxf(0.0, pan))
			mix_r += out * (1.0 + minf(0.0, pan))

		mix_l = (mix_l * trans_gain) / (1.0 + absf(mix_l * trans_gain) * 0.45)
		mix_r = (mix_r * trans_gain) / (1.0 + absf(mix_r * trans_gain) * 0.45)
		_frame_chunk[n] = Vector2(clampf(mix_l, -0.95, 0.95), clampf(mix_r, -0.95, 0.95))

	_playback.push_buffer(_frame_chunk)


func _next_white_noise() -> float:
	var x := _noise_state
	x ^= (x << 13) & 0xFFFFFFFF
	x ^= (x >> 17) & 0xFFFFFFFF
	x ^= (x << 5) & 0xFFFFFFFF
	_noise_state = x if x != 0 else 2463534242
	return (float(_noise_state & 0xFFFF) / 32767.5) - 1.0
