class_name GofaiSfx
extends Node
## Warm, musical retro-synth SFX synthesizer for Lethal Beat — GOFAI Edition.
## Crisp percussive pop + soft pentatonic FM chime on orb hits, and an iconic
## 5-note ascending synth chime for the isometric G-O-F-A-I letter blocks.

const SAMPLE_RATE := 22050

# Pleasant minor-pentatonic notes (matches GOFAI.mp3 darksynth vibe)
const HIT_FREQS: Array[float] = [440.0, 523.25, 587.33, 659.25, 783.99]
const LETTER_FREQS: Array[float] = [523.25, 587.33, 659.25, 783.99, 1046.50]

var _hit_streams: Array[AudioStreamWAV] = []
var _letter_streams: Array[AudioStreamWAV] = []
var _soft_stream: AudioStreamWAV
var _miss_stream: AudioStreamWAV
var _explode_stream: AudioStreamWAV

var _players: Array[AudioStreamPlayer] = []
var _next_p: int = 0


func _ready() -> void:
	for i in range(8):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_players.append(p)

	for f in HIT_FREQS:
		_hit_streams.append(_make_warm_hit(f, 0.11, 0.48))
	for f in LETTER_FREQS:
		_letter_streams.append(_make_letter_chime(f, 0.18, 0.52))

	_soft_stream = _make_soft_pluck(330.0, 0.08, 0.34)
	_miss_stream = _make_low_thud(0.14, 0.38)
	_explode_stream = _make_boom(0.35, 0.55)


func play_hit(combo_idx: int = 0, vol_db: float = -6.0) -> void:
	var s := _hit_streams[combo_idx % _hit_streams.size()]
	_play_stream(s, vol_db)


func play_letter(letter_idx: int, vol_db: float = -4.5) -> void:
	var s := _letter_streams[clampi(letter_idx, 0, _letter_streams.size() - 1)]
	_play_stream(s, vol_db)


func play_soft(vol_db: float = -9.0) -> void:
	_play_stream(_soft_stream, vol_db)


func play_miss(vol_db: float = -10.0) -> void:
	_play_stream(_miss_stream, vol_db)


func play_explode(vol_db: float = -3.0) -> void:
	_play_stream(_explode_stream, vol_db)


func _play_stream(stream: AudioStreamWAV, vol_db: float) -> void:
	if stream == null or _players.is_empty():
		return
	var p := _players[_next_p]
	_next_p = (_next_p + 1) % _players.size()
	p.stream = stream
	p.volume_db = vol_db
	p.play()


## Warm percussive FM-marimba hit (crisp wooden click + pure resonant sine overtone, zero harshness)
func _make_warm_hit(freq: float, dur: float, amp: float) -> AudioStreamWAV:
	var n := int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	var ph1 := 0.0
	var ph2 := 0.0
	var ph_click := 0.0
	for i in range(n):
		var t := float(i) / float(n)
		var env := exp(-t * 7.5) * (1.0 - exp(-t * 90.0))
		var click_env := exp(-t * 48.0)
		ph1 += TAU * freq / SAMPLE_RATE
		ph2 += TAU * (freq * 2.0) / SAMPLE_RATE
		ph_click += TAU * (freq * 3.2) / SAMPLE_RATE
		var body := sin(ph1 + 0.35 * sin(ph2) * exp(-t * 12.0))
		var click := sin(ph_click) * 0.45 * click_env
		var sig := (body * env + click) * amp
		var s := int(clampf(sig, -1.0, 1.0) * 32767.0)
		data[i * 2] = s & 0xFF
		data[i * 2 + 1] = (s >> 8) & 0xFF
	return _wrap_wav(data)


## Bright harmonic bell-synth chime for G-O-F-A-I isometric letters
func _make_letter_chime(freq: float, dur: float, amp: float) -> AudioStreamWAV:
	var n := int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	var ph1 := 0.0
	var ph2 := 0.0
	var ph3 := 0.0
	for i in range(n):
		var t := float(i) / float(n)
		var env := exp(-t * 5.2) * (1.0 - exp(-t * 110.0))
		ph1 += TAU * freq / SAMPLE_RATE
		ph2 += TAU * (freq * 1.5) / SAMPLE_RATE
		ph3 += TAU * (freq * 2.0) / SAMPLE_RATE
		var sig := (sin(ph1) * 0.55 + sin(ph2) * 0.25 + sin(ph3) * 0.20) * env * amp
		var s := int(clampf(sig, -1.0, 1.0) * 32767.0)
		data[i * 2] = s & 0xFF
		data[i * 2 + 1] = (s >> 8) & 0xFF
	return _wrap_wav(data)


func _make_soft_pluck(freq: float, dur: float, amp: float) -> AudioStreamWAV:
	var n := int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	var ph := 0.0
	for i in range(n):
		var t := float(i) / float(n)
		var env := exp(-t * 11.0) * (1.0 - exp(-t * 80.0))
		ph += TAU * lerpf(freq * 1.15, freq, t) / SAMPLE_RATE
		var s := int(clampf(sin(ph) * env * amp, -1.0, 1.0) * 32767.0)
		data[i * 2] = s & 0xFF
		data[i * 2 + 1] = (s >> 8) & 0xFF
	return _wrap_wav(data)


func _make_low_thud(dur: float, amp: float) -> AudioStreamWAV:
	var n := int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	var ph := 0.0
	for i in range(n):
		var t := float(i) / float(n)
		var env := exp(-t * 9.0)
		ph += TAU * lerpf(135.0, 62.0, t) / SAMPLE_RATE
		var s := int(clampf(sin(ph) * env * amp, -1.0, 1.0) * 32767.0)
		data[i * 2] = s & 0xFF
		data[i * 2 + 1] = (s >> 8) & 0xFF
	return _wrap_wav(data)


func _make_boom(dur: float, amp: float) -> AudioStreamWAV:
	var n := int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	var ph := 0.0
	for i in range(n):
		var t := float(i) / float(n)
		var env := pow(1.0 - t, 1.6)
		ph += TAU * lerpf(120.0, 38.0, t) / SAMPLE_RATE
		var sig := (sin(ph) * 0.72 + randf_range(-1.0, 1.0) * 0.28 * exp(-t * 4.0)) * env * amp
		var s := int(clampf(sig, -1.0, 1.0) * 32767.0)
		data[i * 2] = s & 0xFF
		data[i * 2 + 1] = (s >> 8) & 0xFF
	return _wrap_wav(data)


func _wrap_wav(data: PackedByteArray) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = data
	return wav
