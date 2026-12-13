class_name IntroVideoView
extends Control

## Opening launch cinematic played once before the main menu.
## Plays the Ogg Theora video (with merged Petrikor intro music) inside an
## aspect-preserving full-screen frame, with a subtle skip button and keyboard
## shortcuts. `finished` is emitted exactly once.

signal finished

const DEFAULT_VIDEO_PATH := "res://assets/video/petrikor_intro.ogv"
const VIDEO_ASPECT := 16.0 / 9.0
const TARGET_VOLUME_DB := -5.0
const SILENT_DB := -80.0
const FADE_IN := 0.25
const FADE_OUT := 0.55

var _video_path := DEFAULT_VIDEO_PATH
var _built := false
var _started := false
var _closing := false
var _emitted := false
var _muted := false

var _player: VideoStreamPlayer = null
var _controls: Control = null
var _skip_button: Button = null
var _fade_layer: ColorRect = null
var _tween: Tween = null


func setup(video_path: String = DEFAULT_VIDEO_PATH) -> void:
	_video_path = video_path
	_muted = Music.is_muted()
	_build()
	_built = true
	if is_inside_tree():
		_start_playback()


func _ready() -> void:
	if not _built:
		setup(_video_path)
	else:
		_start_playback()


func _exit_tree() -> void:
	_kill_tween()
	if _player != null and is_instance_valid(_player):
		_player.stop()


func set_muted(muted: bool) -> void:
	_muted = muted
	if _player != null and is_instance_valid(_player) and not _closing:
		_player.volume_db = SILENT_DB if _muted else TARGET_VOLUME_DB


func skip() -> void:
	_close_video(true)


# ---------------------------------------------------------------------------
# Build
# ---------------------------------------------------------------------------

func _build() -> void:
	UiTheme.clear(self)
	_player = null
	_controls = null
	_skip_button = null
	_fade_layer = null
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	if not resized.is_connected(_relayout):
		resized.connect(_relayout)

	var backdrop := ColorRect.new()
	backdrop.color = Color(0.0, 0.0, 0.0, 1.0)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)

	var aspect := AspectRatioContainer.new()
	aspect.ratio = VIDEO_ASPECT
	aspect.stretch_mode = AspectRatioContainer.STRETCH_FIT
	aspect.alignment_horizontal = AspectRatioContainer.ALIGNMENT_CENTER
	aspect.alignment_vertical = AspectRatioContainer.ALIGNMENT_CENTER
	aspect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	aspect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(aspect)

	_player = VideoStreamPlayer.new()
	_player.expand = true
	_player.autoplay = false
	_player.loop = false
	_player.volume_db = SILENT_DB if _muted else TARGET_VOLUME_DB
	_player.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_player.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_player.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_player.finished.connect(_on_video_finished)
	aspect.add_child(_player)

	_build_controls()
	_build_fade_layer()
	_relayout()


func _build_controls() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	margin.offset_left = -168.0
	margin.offset_top = 18.0
	margin.offset_right = -18.0
	margin.offset_bottom = 64.0
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margin)
	_controls = margin

	_skip_button = UiTheme.ghost_button("PASSER", 13)
	_skip_button.custom_minimum_size = Vector2(128, 46)
	_skip_button.focus_mode = Control.FOCUS_NONE
	_skip_button.modulate = Color(1.0, 1.0, 1.0, 0.78)
	_skip_button.mouse_entered.connect(func():
		if is_instance_valid(_skip_button):
			_skip_button.modulate = Color(1.0, 1.0, 1.0, 1.0)
	)
	_skip_button.mouse_exited.connect(func():
		if is_instance_valid(_skip_button):
			_skip_button.modulate = Color(1.0, 1.0, 1.0, 0.78)
	)
	_skip_button.pressed.connect(skip)
	margin.add_child(_skip_button)


func _build_fade_layer() -> void:
	_fade_layer = ColorRect.new()
	_fade_layer.color = Color(0.0, 0.0, 0.0, 1.0)
	_fade_layer.modulate = Color(1.0, 1.0, 1.0, 1.0)
	_fade_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade_layer)


# ---------------------------------------------------------------------------
# Playback
# ---------------------------------------------------------------------------

func _start_playback() -> void:
	if _started or not _built:
		return
	_started = true

	var stream := _load_stream(_video_path)
	if stream == null:
		push_warning("Cinématique d'ouverture introuvable : %s" % _video_path)
		_emit_finished.call_deferred()
		return

	Music.stop(0.0)
	_player.stream = stream
	_player.volume_db = SILENT_DB if _muted else TARGET_VOLUME_DB
	_player.play()

	_kill_tween()
	_tween = create_tween()
	_tween.tween_property(_fade_layer, "modulate:a", 0.0, FADE_IN)


func _load_stream(path: String) -> VideoStream:
	if ResourceLoader.exists(path):
		var loaded := load(path)
		if loaded is VideoStream:
			return loaded as VideoStream
	if FileAccess.file_exists(path):
		var theora := VideoStreamTheora.new()
		theora.file = path
		return theora
	return null


func _on_video_finished() -> void:
	_close_video(false)


func _close_video(fade_audio: bool) -> void:
	if _closing:
		return
	_closing = true
	if _controls != null and is_instance_valid(_controls):
		_controls.visible = false

	_kill_tween()
	_tween = create_tween()
	_tween.set_parallel(true)
	_tween.tween_property(_fade_layer, "modulate:a", 1.0, FADE_OUT)
	if fade_audio and _player != null and is_instance_valid(_player) and not _muted:
		_tween.tween_property(_player, "volume_db", SILENT_DB, FADE_OUT)
	_tween.chain().tween_callback(_finish_and_stop)


func _finish_and_stop() -> void:
	if _player != null and is_instance_valid(_player):
		_player.stop()
	_emit_finished()


func _emit_finished() -> void:
	if _emitted:
		return
	_emitted = true
	finished.emit()


func _kill_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null


# ---------------------------------------------------------------------------
# Input, lifecycle and responsive layout
# ---------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or _closing:
		return
	if event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo:
			if key.keycode in [KEY_ESCAPE, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
				get_viewport().set_input_as_handled()
				skip()


func _notification(what: int) -> void:
	if _player == null or not is_instance_valid(_player) or _closing:
		return
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			if _player.is_playing():
				_player.paused = true
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN:
			_player.paused = false


func _relayout() -> void:
	var insets := UiTheme.safe_insets(self)
	if _controls != null:
		var right_m := 18.0 + float(insets.get("right", 0))
		var top_m := 18.0 + float(insets.get("top", 0))
		_controls.offset_right = -right_m
		_controls.offset_top = top_m
		_controls.offset_left = -(right_m + 150.0)
		_controls.offset_bottom = top_m + 46.0
