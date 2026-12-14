class_name RhythmConductor
extends Node
## Master audio clock for Lethal Beat — GOFAI Edition.
## Single source of truth: AudioStreamPlayer playback position + mix delta - output latency.

signal beat_hit(beat_index: int)
signal half_beat_hit(sub_index: int)
signal section_changed(section_name: String)
signal event_triggered(event_data: Dictionary)
signal track_finished()

const PERFECT_WINDOW_SEC := 0.045  # ±45 ms
const SYNC_WINDOW_SEC := 0.100     # ±100 ms
const AUDIO_BUS_NAME := "GofaiMusic"
const LOWPASS_MISS_DURATION := 0.40

var bpm: float = 128.0
var beat_period: float = 60.0 / 128.0
var offset_sec: float = 0.0
var duration_sec: float = 180.0

var beats: Array = []
var half_beats: Array = []
var sections: Array = []
var events: Array = []
var notes: Array = []
var lyrics: Array = []

var song_time: float = 0.0
var is_playing: bool = false
var current_beat_index: int = -1
var current_half_index: int = -1
var current_section_name: String = ""
var current_section_label: String = ""
var current_kiai: bool = false

var _next_beat_ptr: int = 0
var _next_half_ptr: int = 0
var _next_event_ptr: int = 0
var _last_section_idx: int = -1
var _finished_emitted: bool = false

var _player: AudioStreamPlayer
var _bus_idx: int = -1
var _lowpass_effect: AudioEffectLowPassFilter
var _lowpass_timer: float = 0.0


func _ready() -> void:
	_setup_audio_bus()
	_player = AudioStreamPlayer.new()
	_player.name = "MusicPlayer"
	_player.bus = AUDIO_BUS_NAME
	add_child(_player)
	_player.finished.connect(_on_audio_finished)


func _setup_audio_bus() -> void:
	_bus_idx = AudioServer.get_bus_index(AUDIO_BUS_NAME)
	if _bus_idx == -1:
		AudioServer.add_bus(AudioServer.bus_count)
		_bus_idx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(_bus_idx, AUDIO_BUS_NAME)
		AudioServer.set_bus_send(_bus_idx, "Master")

	# Ensure a single LowPassFilter effect exists on this bus (disabled by default)
	_lowpass_effect = null
	for i in range(AudioServer.get_bus_effect_count(_bus_idx)):
		var fx := AudioServer.get_bus_effect(_bus_idx, i)
		if fx is AudioEffectLowPassFilter:
			_lowpass_effect = fx as AudioEffectLowPassFilter
			AudioServer.set_bus_effect_enabled(_bus_idx, i, false)
			break
	if _lowpass_effect == null:
		_lowpass_effect = AudioEffectLowPassFilter.new()
		_lowpass_effect.cutoff_hz = 520.0
		_lowpass_effect.resonance = 0.6
		AudioServer.add_bus_effect(_bus_idx, _lowpass_effect)
		var idx := AudioServer.get_bus_effect_count(_bus_idx) - 1
		AudioServer.set_bus_effect_enabled(_bus_idx, idx, false)


func load_beatmap(path: String = GofaiAssets.BEATMAP_PATH) -> bool:
	if not FileAccess.file_exists(path):
		push_warning("RhythmConductor: beatmap not found at %s, using fallback 128 BPM grid" % path)
		_build_fallback_beatmap()
		return false
	var txt := FileAccess.get_file_as_string(path)
	var data: Variant = JSON.parse_string(txt)
	if not (data is Dictionary):
		_build_fallback_beatmap()
		return false
	var d: Dictionary = data
	bpm = float(d.get("bpm", 128.0))
	beat_period = 60.0 / maxf(bpm, 30.0)
	offset_sec = float(d.get("offset_ms", 0.0)) / 1000.0
	duration_sec = float(d.get("duration_sec", 180.0))
	beats = d.get("beats", [])
	half_beats = d.get("half_beats", [])
	sections = d.get("sections", [])
	events = d.get("events", [])
	notes = d.get("notes", [])
	lyrics = d.get("lyrics", [])
	return true


func _build_fallback_beatmap() -> void:
	bpm = 128.0
	beat_period = 60.0 / bpm
	offset_sec = 0.0
	duration_sec = 179.5
	beats.clear()
	half_beats.clear()
	var t := 0.0
	var idx := 0
	while t <= duration_sec:
		beats.append({"index": idx, "time": t, "downbeat": (idx % 4 == 0), "kiai": t >= 90.0, "bpm": bpm})
		half_beats.append({"index": idx, "time": t + beat_period * 0.5, "kiai": t >= 90.0})
		t += beat_period
		idx += 1
	sections = [
		{"name": "ACT_1_CALIBRATION", "label": "ACTE I — CALIBRATION SYMBOLIQUE", "start": 0.0, "end": 45.0, "target_tier": 1, "kiai": false},
		{"name": "ACT_2_LABYRINTH", "label": "ACTE II — LABYRINTHE BOOLÉEN", "start": 45.0, "end": 90.0, "target_tier": 2, "kiai": false},
		{"name": "ACT_3_EXPERT_BOSS", "label": "ACTE III — BOSS : LE SYSTÈME EXPERT", "start": 90.0, "end": 150.0, "target_tier": 3, "kiai": true},
		{"name": "ACT_4_OVERCLOCK_CLIMAX", "label": "ACTE IV — CLIMAX OVERCLOCK", "start": 150.0, "end": 179.5, "target_tier": 4, "kiai": true},
	]
	events = []


func start_track() -> void:
	var stream := GofaiAssets.get_audio_stream()
	if stream != null:
		_player.stream = stream
		if stream.get_length() > 10.0:
			duration_sec = stream.get_length()
	song_time = 0.0
	current_beat_index = -1
	current_half_index = -1
	current_section_name = ""
	current_section_label = ""
	current_kiai = false
	_next_beat_ptr = 0
	_next_half_ptr = 0
	_next_event_ptr = 0
	_last_section_idx = -1
	_finished_emitted = false
	_lowpass_timer = 0.0
	_set_lowpass_enabled(false)
	is_playing = true
	if _player.stream != null:
		_player.play(0.0)


func stop_track() -> void:
	is_playing = false
	if _player != null and _player.playing:
		_player.stop()
	_set_lowpass_enabled(false)


func trigger_miss_muffle(duration: float = LOWPASS_MISS_DURATION) -> void:
	_lowpass_timer = maxf(_lowpass_timer, duration)
	_set_lowpass_enabled(true)


func _set_lowpass_enabled(enabled: bool) -> void:
	if _bus_idx < 0:
		return
	for i in range(AudioServer.get_bus_effect_count(_bus_idx)):
		if AudioServer.get_bus_effect(_bus_idx, i) is AudioEffectLowPassFilter:
			AudioServer.set_bus_effect_enabled(_bus_idx, i, enabled)


func _process(delta: float) -> void:
	if _lowpass_timer > 0.0:
		_lowpass_timer -= delta
		if _lowpass_timer <= 0.0:
			_lowpass_timer = 0.0
			_set_lowpass_enabled(false)

	if not is_playing:
		return

	if _player.playing:
		# Smooth PLL clock: advances by exact frame `delta` for silky 60/120fps motion
		# while gently phase-locking to the hardware audio clock (eliminates PipeWire/ALSA jitter!).
		var raw_pos := maxf(0.0, _player.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency())
		song_time += delta
		var drift := raw_pos - song_time
		if absf(drift) > 0.14:
			song_time = raw_pos
		else:
			song_time += drift * clampf(delta * 8.0, 0.0, 1.0)
		song_time = maxf(0.0, song_time)
	else:
		# Fallback progression if running headless without audio output device
		song_time += delta
		if song_time >= duration_sec and not _finished_emitted:
			_on_audio_finished()
			return

	# Process quarter-note beats
	while _next_beat_ptr < beats.size():
		var b: Dictionary = beats[_next_beat_ptr]
		if float(b.get("time", 0.0)) <= song_time:
			current_beat_index = int(b.get("index", _next_beat_ptr))
			current_kiai = bool(b.get("kiai", false))
			bpm = float(b.get("bpm", bpm))
			beat_period = 60.0 / maxf(bpm, 30.0)
			_next_beat_ptr += 1
			beat_hit.emit(current_beat_index)
		else:
			break

	# Process eighth-note offbeats
	while _next_half_ptr < half_beats.size():
		var hb: Dictionary = half_beats[_next_half_ptr]
		if float(hb.get("time", 0.0)) <= song_time:
			current_half_index = int(hb.get("index", _next_half_ptr))
			_next_half_ptr += 1
			half_beat_hit.emit(current_half_index)
		else:
			break

	# Process section transitions
	for i in range(sections.size()):
		var s: Dictionary = sections[i]
		if song_time >= float(s.get("start", 0.0)) and song_time < float(s.get("end", duration_sec + 1.0)):
			if i != _last_section_idx:
				_last_section_idx = i
				current_section_name = String(s.get("name", ""))
				current_section_label = String(s.get("label", current_section_name))
				section_changed.emit(current_section_name)
			break

	# Process beatmap gameplay events
	while _next_event_ptr < events.size():
		var ev: Dictionary = events[_next_event_ptr]
		if float(ev.get("time", 0.0)) <= song_time:
			_next_event_ptr += 1
			event_triggered.emit(ev)
		else:
			break


func _on_audio_finished() -> void:
	if _finished_emitted:
		return
	_finished_emitted = true
	is_playing = false
	_set_lowpass_enabled(false)
	track_finished.emit()


## Evaluates how close `song_time` is to the nearest beat (or half-beat when `allow_half_beat` is true).
## Returns { "grade": "PERFECT"|"SYNC"|"MISS", "delta_ms": float, "is_half_beat": bool }
func evaluate_timing(allow_half_beat: bool = false) -> Dictionary:
	var best_delta := 999.0
	var is_half := false

	var check_arr := func(arr: Array, ptr: int, half_flag: bool) -> void:
		var start_i := maxi(0, ptr - 2)
		var end_i := mini(arr.size() - 1, ptr + 2)
		for i in range(start_i, end_i + 1):
			var d := song_time - float(arr[i].get("time", 0.0))
			if absf(d) < absf(best_delta):
				best_delta = d
				is_half = half_flag

	if not beats.is_empty():
		check_arr.call(beats, _next_beat_ptr, false)
	if allow_half_beat and not half_beats.is_empty():
		check_arr.call(half_beats, _next_half_ptr, true)

	var abs_d := absf(best_delta)
	var grade := "MISS"
	if abs_d <= PERFECT_WINDOW_SEC:
		grade = "PERFECT"
	elif abs_d <= SYNC_WINDOW_SEC:
		grade = "SYNC"

	return {
		"grade": grade,
		"delta_ms": best_delta * 1000.0,
		"is_half_beat": is_half,
	}


## Returns the exact future timestamp of the next beat (or half-beat if `allow_half` is true)
## that is at least `min_lead_sec` seconds after `song_time`.
## Used to lock the Inference Core's arrival at the player's strike line strictly onto the BPM.
func get_next_beat_time(min_lead_sec: float = 0.35, allow_half: bool = false) -> float:
	var target_min := song_time + min_lead_sec
	var best := -1.0

	for i in range(maxi(0, _next_beat_ptr), mini(beats.size(), _next_beat_ptr + 16)):
		var t := float(beats[i].get("time", 0.0))
		if t >= target_min:
			best = t
			break

	if allow_half:
		for i in range(maxi(0, _next_half_ptr), mini(half_beats.size(), _next_half_ptr + 16)):
			var ht := float(half_beats[i].get("time", 0.0))
			if ht >= target_min and (best < 0.0 or ht < best):
				best = ht
				break

	if best < 0.0:
		var step := beat_period * (0.5 if allow_half else 1.0)
		var n := ceilf((target_min - offset_sec) / maxf(step, 0.05))
		best = offset_sec + n * step
	return best


## Returns upcoming beat timestamps within `horizon_sec` ahead of `song_time` for the HUD metronome.
func get_upcoming_beats(horizon_sec: float = 2.0) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var start_i := maxi(0, _next_beat_ptr - 1)
	for i in range(start_i, beats.size()):
		var b: Dictionary = beats[i]
		var dt := float(b.get("time", 0.0)) - song_time
		if dt < -0.12:
			continue
		if dt > horizon_sec:
			break
		out.append({
			"dt": dt,
			"downbeat": bool(b.get("downbeat", false)),
			"kiai": bool(b.get("kiai", false)),
		})
	return out


func get_beat_phase() -> float:
	if beat_period <= 0.001:
		return 0.0
	return fposmod((song_time - offset_sec) / beat_period, 1.0)


func get_last_beat_time() -> float:
	if beats.is_empty():
		return duration_sec - 1.0
	return float(beats[beats.size() - 1].get("time", duration_sec - 1.0))
