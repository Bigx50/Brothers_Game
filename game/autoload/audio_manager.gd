extends Node
## Zero-dependency procedural arcade SFX synthesizer using native Godot AudioStreamWAV pools.

const SAMPLE_RATE: int = 22050
const POOL_SIZE: int = 8

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next_player_idx: int = 0


func _ready() -> void:
	for _i: int in range(POOL_SIZE):
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.volume_db = -6.0
		add_child(p)
		_players.append(p)
	_build_all_sfx()


func play_sfx(sfx_name: String, pitch_jitter: float = 0.06) -> void:
	if DisplayServer.get_name() == "headless":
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
