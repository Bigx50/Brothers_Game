extends Node
## Zero-dependency procedural arcade SFX & looping Highland pentatonic BGM synthesizer
## using native Godot AudioStreamWAV pools.

const SAMPLE_RATE: int = 22050
const POOL_SIZE: int = 8
const SFX_VOLUME_DB: float = -6.0
const BGM_VOLUME_DB: float = -12.0

var _streams: Dictionary = {}
var _bgm_streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _bgm_player: AudioStreamPlayer
var _next_player_idx: int = 0
var _current_bgm: String = ""
var _muted: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for _i: int in range(POOL_SIZE):
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.volume_db = SFX_VOLUME_DB
		add_child(p)
		_players.append(p)
	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.volume_db = BGM_VOLUME_DB
	add_child(_bgm_player)
	_build_all_sfx()
	_build_all_bgm()


func _exit_tree() -> void:
	if _bgm_player != null:
		_bgm_player.stop()
		_bgm_player.stream = null
	for p: AudioStreamPlayer in _players:
		if p != null:
			p.stop()
			p.stream = null
	_bgm_streams.clear()
	_streams.clear()


func play_sfx(sfx_name: String, pitch_jitter: float = 0.06) -> void:
	if _muted or DisplayServer.get_name() == "headless":
		return
	if not _streams.has(sfx_name) or _players.is_empty():
		return
	var player: AudioStreamPlayer = _players[_next_player_idx]
	_next_player_idx = (_next_player_idx + 1) % _players.size()
	player.stream = _streams[sfx_name] as AudioStreamWAV
	player.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	player.play()


func has_sfx(sfx_name: String) -> bool:
	return _streams.has(sfx_name)


func play_bgm(track_name: String) -> void:
	if not _bgm_streams.has(track_name):
		return
	if _current_bgm == track_name and _bgm_player != null and _bgm_player.playing:
		return
	_current_bgm = track_name
	if DisplayServer.get_name() == "headless" or _bgm_player == null:
		return
	_bgm_player.stream = _bgm_streams[track_name] as AudioStreamWAV
	_bgm_player.volume_db = -80.0 if _muted else BGM_VOLUME_DB
	_bgm_player.play()


func stop_bgm() -> void:
	_current_bgm = ""
	if _bgm_player != null and _bgm_player.playing:
		_bgm_player.stop()


func has_bgm(track_name: String) -> bool:
	return _bgm_streams.has(track_name)


func get_current_bgm() -> String:
	return _current_bgm


func is_muted() -> bool:
	return _muted


func set_muted(muted: bool) -> void:
	_muted = muted
	if AudioServer.bus_count > 0:
		AudioServer.set_bus_mute(0, _muted)
	if _bgm_player != null:
		_bgm_player.volume_db = -80.0 if _muted else BGM_VOLUME_DB


func toggle_mute() -> bool:
	set_muted(not _muted)
	return _muted


func _build_all_sfx() -> void:
	_streams["whoosh_light"] = _make_tone(0.08, 420.0, 170.0, 0.35, true)
	_streams["whoosh_heavy"] = _make_tone(0.14, 280.0, 95.0, 0.5, true)
	_streams["hit_light"] = _make_tone(0.09, 260.0, 70.0, 0.65, true)
	_streams["hit_heavy"] = _make_tone(0.16, 190.0, 46.0, 0.85, true)
	_streams["special_burst"] = _make_tone(0.28, 320.0, 740.0, 0.6, false)
	_streams["jump"] = _make_tone(0.11, 240.0, 520.0, 0.4, false)
	_streams["land"] = _make_tone(0.08, 120.0, 48.0, 0.45, true)
	_streams["pickup"] = _make_tone(0.14, 520.0, 880.0, 0.45, false)
	_streams["prop_break"] = _make_tone(0.15, 220.0, 80.0, 0.7, true)
	_streams["boss_roar"] = _make_tone(0.42, 145.0, 58.0, 0.85, true)
	_streams["boss_slam"] = _make_tone(0.24, 130.0, 38.0, 0.9, true)
	_streams["troll_dizzy"] = _make_tone(0.22, 660.0, 440.0, 0.4, false)
	_streams["level_up"] = _make_tone(0.38, 440.0, 1180.0, 0.58, false)
	_streams["coin_pickup"] = _make_tone(0.11, 980.0, 1420.0, 0.42, false)
	_streams["shop_buy"] = _make_tone(0.18, 620.0, 960.0, 0.48, false)


func _build_all_bgm() -> void:
	# 1. Warm Highland qeej reed drone + D-major pentatonic plucked motif (Title, Select, Shop, Results)
	_bgm_streams["title_shop"] = _make_bgm_loop(
		0.30,
		PackedFloat32Array([293.66, 329.63, 369.99, 440.0, 493.88, 440.0, 369.99, 329.63, 293.66, 0.0, 440.0, 493.88, 587.33, 493.88, 440.0, 369.99]),
		PackedFloat32Array([146.83, 146.83, 146.83, 146.83, 110.0, 110.0, 110.0, 110.0, 146.83, 146.83, 164.81, 164.81, 146.83, 146.83, 110.0, 110.0]),
		146.83,
		0.18,
		false
	)
	# 2. Upbeat Streets-of-Rage-style Highland groove in D pentatonic with punchy synth bass & bamboo clicks
	_bgm_streams["stage_01"] = _make_bgm_loop(
		0.22,
		PackedFloat32Array([293.66, 0.0, 369.99, 440.0, 587.33, 0.0, 493.88, 440.0, 369.99, 329.63, 293.66, 0.0, 329.63, 440.0, 493.88, 440.0]),
		PackedFloat32Array([146.83, 146.83, 220.0, 146.83, 110.0, 110.0, 164.81, 110.0, 123.47, 123.47, 185.0, 123.47, 110.0, 146.83, 164.81, 110.0]),
		0.0,
		0.34,
		false
	)
	# 3. Heavy driving Forest Troll Boss theme in D minor pentatonic with pounding drums
	_bgm_streams["boss_troll"] = _make_bgm_loop(
		0.19,
		PackedFloat32Array([293.66, 349.23, 293.66, 261.63, 293.66, 0.0, 440.0, 392.0, 349.23, 392.0, 349.23, 293.66, 261.63, 293.66, 349.23, 392.0]),
		PackedFloat32Array([73.42, 73.42, 87.31, 73.42, 98.0, 98.0, 110.0, 98.0, 73.42, 73.42, 87.31, 73.42, 65.41, 65.41, 73.42, 87.31]),
		73.42,
		0.45,
		true
	)


func _make_bgm_loop(
	step_sec: float,
	melody_hz: PackedFloat32Array,
	bass_hz: PackedFloat32Array,
	drone_hz: float,
	perc_gain: float,
	heavy_lead: bool
) -> AudioStreamWAV:
	var steps: int = melody_hz.size()
	var step_samples: int = maxi(1, int(round(step_sec * float(SAMPLE_RATE))))
	var total_samples: int = steps * step_samples
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(total_samples * 2)
	var lead_phase: float = 0.0
	var bass_phase: float = 0.0
	var drone_phase: float = 0.0
	var seed_val: int = steps * 7919 + int(drone_hz * 17.0)

	for s: int in range(steps):
		var m_hz: float = melody_hz[s]
		var b_hz: float = bass_hz[s % bass_hz.size()]
		var is_kick: bool = (s % 4 == 0) or (heavy_lead and s % 4 == 2)
		var is_snare: bool = (s % 4 == 2) and not heavy_lead or (heavy_lead and s % 4 == 3)
		for j: int in range(step_samples):
			var idx: int = s * step_samples + j
			var local_t: float = float(j) / float(step_samples)
			var sample: float = 0.0

			# Lead voice (qeej/bamboo flute or arcade brassy lead)
			if m_hz > 0.0:
				lead_phase += (TAU * m_hz) / float(SAMPLE_RATE)
				var attack: float = minf(1.0, local_t * 14.0)
				var decay: float = pow(1.0 - local_t, 1.15)
				var env: float = attack * decay
				var wave: float = sin(lead_phase) * 0.65 + sin(lead_phase * 2.0) * 0.22
				if heavy_lead:
					wave = clampf(wave * 1.45, -0.85, 0.85)
				sample += wave * env * 0.34

			# Punchy bassline
			if b_hz > 0.0:
				bass_phase += (TAU * b_hz) / float(SAMPLE_RATE)
				var b_env: float = pow(1.0 - local_t * 0.75, 1.1)
				var b_wave: float = sin(bass_phase) * 0.72 + (1.0 if sin(bass_phase) >= 0.0 else -1.0) * 0.16
				sample += b_wave * b_env * 0.32

			# Warm qeej reed fifth drone
			if drone_hz > 0.0:
				drone_phase += (TAU * drone_hz) / float(SAMPLE_RATE)
				var d_wave: float = sin(drone_phase) * 0.55 + sin(drone_phase * 1.5) * 0.35 + sin(drone_phase * 2.0) * 0.1
				sample += d_wave * 0.12

			# Percussion layer (kick + crisp snare/bamboo clack)
			if perc_gain > 0.0:
				if is_kick and local_t < 0.35:
					var kt: float = local_t / 0.35
					var k_hz: float = lerpf(135.0, 44.0, kt)
					sample += sin(TAU * k_hz * local_t * step_sec) * pow(1.0 - kt, 2.2) * perc_gain
				if is_snare and local_t < 0.24:
					seed_val = (seed_val * 1103515245 + 12345) & 0x7fffffff
					var n: float = (float(seed_val % 2000) / 1000.0) - 1.0
					var st: float = local_t / 0.24
					sample += n * pow(1.0 - st, 2.4) * (perc_gain * 0.62)

			# Micro fade at very start/end of full loop to prevent any click on wrap
			var loop_env: float = 1.0
			if idx < 128:
				loop_env = float(idx) / 128.0
			elif idx > total_samples - 128:
				loop_env = float(total_samples - idx) / 128.0

			var pcm: int = clampi(int(round(clampf(sample * loop_env, -0.95, 0.95) * 32767.0)), -32768, 32767)
			bytes.encode_s16(idx * 2, pcm)

	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = total_samples
	wav.data = bytes
	return wav


func _make_tone(dur: float, start_hz: float, end_hz: float, gain: float, add_noise: bool) -> AudioStreamWAV:
	var count: int = maxi(1, int(round(dur * float(SAMPLE_RATE))))
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(count * 2)
	var phase: float = 0.0
	var seed_val: int = int(start_hz * 13.0) + count
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var hz: float = lerpf(start_hz, end_hz, t)
		phase += (TAU * hz) / float(SAMPLE_RATE)
		var env: float = pow(1.0 - t, 1.45)
		var sample: float = sin(phase) * 0.7
		if add_noise:
			seed_val = (seed_val * 1103515245 + 12345) & 0x7fffffff
			var n: float = (float(seed_val % 2000) / 1000.0) - 1.0
			sample = sample * 0.55 + n * 0.45
		var pcm: int = clampi(int(round(sample * env * gain * 32767.0)), -32768, 32767)
		bytes.encode_s16(i * 2, pcm)
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = bytes
	return wav
