extends Node
## Procedural synthesized AudioStreamWAV sound engine (zero external audio files needed).
## Pre-generates crisp 16-bit PCM SFX on startup and plays them through a small pooled
## AudioStreamPlayer bank with clean mute control.

var muted: bool = false
var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next_player: int = 0
var _last_played_msec: Dictionary = {}

const SAMPLE_RATE: int = 22050
const POOL_SIZE: int = 10


func _ready() -> void:
	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.volume_db = -8.0
		add_child(p)
		_players.append(p)

	_streams["ui_click"] = _gen_tone(640.0, 880.0, 0.05, 0.25, false)
	_streams["build_snap"] = _gen_tone(190.0, 110.0, 0.11, 0.45, true)
	_streams["gate_toggle"] = _gen_tone(160.0, 230.0, 0.18, 0.35, true)
	_streams["gunshot"] = _gen_noise_burst(0.08, 0.42, 0.9)
	_streams["sniper"] = _gen_tone(320.0, 90.0, 0.14, 0.50, true)
	_streams["explosion"] = _gen_noise_burst(0.28, 0.55, 0.4)
	_streams["flame"] = _gen_noise_burst(0.16, 0.30, 0.5)
	_streams["heal"] = _gen_tone(520.0, 920.0, 0.20, 0.30, false)
	_streams["level_up"] = _gen_chord([440.0, 554.0, 659.0, 880.0], 0.36, 0.35)
	_streams["night_horn"] = _gen_chord([110.0, 138.6, 164.8], 0.65, 0.48)
	_streams["boss_roar"] = _gen_chord([73.4, 92.5, 116.5], 0.80, 0.55)
	_streams["harvest"] = _gen_tone(240.0, 160.0, 0.07, 0.28, true)


func play(sfx_name: String, vol_offset_db: float = 0.0, min_gap_msec: int = 55) -> void:
	if muted or not _streams.has(sfx_name) or _players.is_empty():
		return
	var now := Time.get_ticks_msec()
	var prev: int = _last_played_msec.get(sfx_name, 0)
	if now - prev < min_gap_msec:
		return
	_last_played_msec[sfx_name] = now

	var p := _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	p.stream = _streams[sfx_name]
	p.volume_db = -9.0 + vol_offset_db
	p.pitch_scale = randf_range(0.94, 1.07)
	p.play()


func toggle_mute() -> bool:
	muted = not muted
	return muted


func _make_wav(samples: PackedByteArray) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = samples
	return wav


func _gen_tone(f0: float, f1: float, dur: float, amp: float, add_grit: bool) -> AudioStreamWAV:
	var count := int(dur * float(SAMPLE_RATE))
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var phase := 0.0
	for i in range(count):
		var t := float(i) / float(maxi(1, count - 1))
		var freq := lerpf(f0, f1, t)
		phase += TAU * freq / float(SAMPLE_RATE)
		var env := (1.0 - t) * (1.0 - t)
		var s := sin(phase)
		if add_grit:
			s = s * 0.72 + randf_range(-0.28, 0.28)
		var val := clampi(int(s * env * amp * 32767.0), -32767, 32767)
		bytes.encode_s16(i * 2, val)
	return _make_wav(bytes)


func _gen_noise_burst(dur: float, amp: float, sharpness: float) -> AudioStreamWAV:
	var count := int(dur * float(SAMPLE_RATE))
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var lp := 0.0
	for i in range(count):
		var t := float(i) / float(maxi(1, count - 1))
		var raw := randf_range(-1.0, 1.0)
		lp = lerpf(lp, raw, sharpness)
		var env := pow(1.0 - t, 1.8)
		var val := clampi(int(lp * env * amp * 32767.0), -32767, 32767)
		bytes.encode_s16(i * 2, val)
	return _make_wav(bytes)


func _gen_chord(freqs: Array, dur: float, amp: float) -> AudioStreamWAV:
	var count := int(dur * float(SAMPLE_RATE))
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var n := float(maxi(1, freqs.size()))
	for i in range(count):
		var t := float(i) / float(maxi(1, count - 1))
		var attack := minf(1.0, t * 14.0)
		var env := attack * pow(1.0 - t, 1.2)
		var acc := 0.0
		for f in freqs:
			acc += sin(TAU * float(f) * (float(i) / float(SAMPLE_RATE)))
		var val := clampi(int((acc / n) * env * amp * 32767.0), -32767, 32767)
		bytes.encode_s16(i * 2, val)
	return _make_wav(bytes)
