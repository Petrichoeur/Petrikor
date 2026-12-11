class_name Music
extends RefCounted

## Adaptive music player with smooth crossfades between game states.
##
## Tracks live in res://assets/music/. Calling play() with the track already
## playing only adjusts the target volume without restarting the stream, so
## moving between the map, shop, rest and deck screens keeps the ambience
## continuous.

const DIR := "res://assets/music/"
const DEFAULT_VOLUME_DB := -11.0
const SILENT_DB := -48.0
const DEFAULT_FADE := 1.2

## Semantic cues -> MP3 filename (without extension).
const TRACKS := {
	"menu": "silentium_machinarum",
	"event": "silentium_machinarum",
	"intro": "the_weight_of_ages",
	"story": "the_weight_of_ages",
	"finale": "the_weight_of_ages",
	"map": "under_the_heavy_iron_sky",
	"combat": "neon_shadows",
	"elite": "artificial_intelligence",
	"boss": "artificial_intelligence",
	"boss_final": "humankind_is_doomed",
	"ending_dark": "humankind_is_doomed",
	"ending_hope": "the_last_motif",
	"defeat": "the_last_motif",
}

static var _streams: Dictionary = {}
static var _current_file := ""
static var _active: AudioStreamPlayer = null
static var _fading: AudioStreamPlayer = null
static var _tween: Tween = null
static var _muted := false
static var _app_paused := false
static var _target_db := DEFAULT_VOLUME_DB


static func play(cue: String, fade_seconds: float = DEFAULT_FADE, volume_db: float = DEFAULT_VOLUME_DB) -> void:
	var file_key := str(TRACKS.get(cue, cue))
	if file_key.is_empty():
		return
	var loop := Engine.get_main_loop()
	if loop == null or loop.root == null:
		return
	var tree: SceneTree = loop.root.get_tree()
	if tree == null:
		return

	_target_db = clampf(volume_db, -40.0, 0.0)
	var desired_db := SILENT_DB if _muted else _target_db

	# Same track already playing: keep it seamless and gently adjust volume.
	if file_key == _current_file and is_instance_valid(_active) and _active.playing:
		if not is_equal_approx(_active.volume_db, desired_db):
			_kill_tween()
			_tween = loop.root.create_tween()
			_tween.tween_property(_active, "volume_db", desired_db, maxf(0.15, fade_seconds * 0.5))
		return

	var stream := _load_stream(file_key)
	if stream == null:
		return

	_kill_tween()
	if is_instance_valid(_fading):
		_fading.stop()
		_fading.queue_free()
		_fading = null

	var previous := _active
	var next := AudioStreamPlayer.new()
	next.name = "MusicPlayer"
	next.stream = stream
	next.volume_db = SILENT_DB if fade_seconds > 0.0 else desired_db
	next.tree_exiting.connect(next.stop)
	next.ready.connect(func():
		if is_instance_valid(next) and next.is_inside_tree():
			next.play()
			if _muted or _app_paused:
				next.stream_paused = _app_paused
				next.volume_db = SILENT_DB
	, CONNECT_ONE_SHOT)
	loop.root.add_child.call_deferred(next)

	_active = next
	_fading = previous
	_current_file = file_key

	if fade_seconds <= 0.0:
		if is_instance_valid(previous):
			previous.stop()
			previous.queue_free()
			_fading = null
		return

	_tween = loop.root.create_tween()
	_tween.set_parallel(true)
	_tween.tween_property(next, "volume_db", desired_db, fade_seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if is_instance_valid(previous):
		_tween.tween_property(previous, "volume_db", SILENT_DB, fade_seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		_tween.chain().tween_callback(func():
			if is_instance_valid(previous):
				previous.stop()
				previous.queue_free()
			if _fading == previous:
				_fading = null
		)


static func stop(fade_seconds: float = 0.8) -> void:
	_current_file = ""
	_kill_tween()
	var loop := Engine.get_main_loop()
	if fade_seconds <= 0.0 or loop == null or loop.root == null:
		for player in [_active, _fading]:
			if is_instance_valid(player):
				player.stop()
				player.queue_free()
		_active = null
		_fading = null
		return

	var to_stop: Array = []
	if is_instance_valid(_active):
		to_stop.append(_active)
	if is_instance_valid(_fading):
		to_stop.append(_fading)
	_active = null
	_fading = null
	if to_stop.is_empty():
		return
	_tween = loop.root.create_tween()
	_tween.set_parallel(true)
	for player in to_stop:
		_tween.tween_property(player, "volume_db", SILENT_DB, fade_seconds)
	_tween.chain().tween_callback(func():
		for player in to_stop:
			if is_instance_valid(player):
				player.stop()
				player.queue_free()
	)


static func set_muted(muted: bool) -> void:
	_muted = muted
	if is_instance_valid(_active):
		_active.volume_db = SILENT_DB if (_muted or _app_paused) else _target_db


static func set_app_paused(paused: bool) -> void:
	_app_paused = paused
	if is_instance_valid(_active):
		_active.stream_paused = paused
		_active.volume_db = SILENT_DB if (_muted or _app_paused) else _target_db
	if is_instance_valid(_fading):
		_fading.stream_paused = paused


static func is_muted() -> bool:
	return _muted


static func current_track() -> String:
	return _current_file


static func _kill_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null


static func _load_stream(file_key: String) -> AudioStream:
	if _streams.has(file_key):
		return _streams[file_key]
	var path := DIR + file_key + ".mp3"
	var stream: AudioStream = null
	if ResourceLoader.exists(path):
		var loaded := load(path)
		if loaded is AudioStream:
			stream = loaded as AudioStream
	if stream == null and FileAccess.file_exists(path):
		var bytes := FileAccess.get_file_as_bytes(path)
		if not bytes.is_empty():
			var mp3 := AudioStreamMP3.new()
			mp3.data = bytes
			stream = mp3
	if stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
	_streams[file_key] = stream
	return stream
