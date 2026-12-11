class_name Sfx
extends RefCounted

## Tiny sound layer. Every effect is an original 44.1 kHz WAV synthesized by
## tools/generate_sfx.py, so the palette carries no third-party licence.
##
## Playback is deliberately conservative: a tiny amount of pitch jitter keeps
## repeated hits from sounding machine-gunned, and voice caps stop a burst of
## events from stacking into clipping. Live voices are tracked through a scene
## group rather than a static array so they are released with the scene tree.

const DIR := "res://assets/sfx/"
const GROUP := "sfx_voice"
const MAX_VOICES_PER_SOUND := 5
const MAX_TOTAL_VOICES := 20

## Event -> maximum relative pitch jitter (±fraction). Only applied when the
## caller did not ask for a specific pitch. Kept subtle (1-4 %).
const JITTER := {
	"attack": 0.025,
	"hit": 0.035,
	"card": 0.015,
	"click": 0.012,
	"step": 0.030,
	"draw": 0.015,
}

static var _streams: Dictionary = {}
static var _muted := false


static func set_muted(muted: bool) -> void:
	_muted = muted


static func is_muted() -> bool:
	return _muted


static func play(name: String, volume_db: float = -8.0, pitch: float = 1.0) -> void:
	if _muted:
		return
	var stream: AudioStream = _load_stream(name)
	if stream == null:
		return
	var loop := Engine.get_main_loop()
	if loop == null or loop.root == null:
		return
	var tree: SceneTree = loop.root.get_tree()
	if tree == null:
		return

	var total := 0
	var same := 0
	for node in tree.get_nodes_in_group(GROUP):
		var voice := node as AudioStreamPlayer
		if voice == null:
			continue
		if not voice.playing:
			voice.queue_free()
			continue
		total += 1
		if str(voice.get_meta("sfx_name", "")) == name:
			same += 1
	if total >= MAX_TOTAL_VOICES or same >= MAX_VOICES_PER_SOUND:
		return

	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = clampf(volume_db, -60.0, 0.0)
	var jitter: float = float(JITTER.get(name, 0.0))
	var final_pitch := pitch
	if is_equal_approx(pitch, 1.0) and jitter > 0.0:
		final_pitch *= 1.0 + randf_range(-jitter, jitter)
	player.pitch_scale = clampf(final_pitch, 0.25, 4.0)
	player.set_meta("sfx_name", name)
	player.add_to_group(GROUP)
	player.tree_exiting.connect(player.stop)
	loop.root.add_child(player)
	player.finished.connect(_on_finished.bind(player))
	player.play()


static func _on_finished(player: AudioStreamPlayer) -> void:
	if is_instance_valid(player):
		player.queue_free()


static func _load_stream(name: String) -> AudioStream:
	if _streams.has(name):
		return _streams[name]
	var path := DIR + name + ".wav"
	var stream: AudioStream = null
	if ResourceLoader.exists(path):
		stream = load(path)
	_streams[name] = stream
	return stream
