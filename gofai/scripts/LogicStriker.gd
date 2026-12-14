class_name LogicStriker
extends Node2D
## 4-Lane Rhythm-Pong Hammer ("Logic Striker", planche_1).
## Responsive via Mouse Y, W/S, Up/Down, or direct lane keys 1/2/3/4.

const LANE_Y: Array[float] = [170.0, 295.0, 425.0, 550.0]
const BASE_X := 154.0

var current_lane: int = 1
var state: String = "idle"  # "idle", "swing", "overclock", "miss"
var state_timer: float = 0.0
var state_duration: float = 0.0
var dash_offset_x: float = 0.0

var _sprite: Sprite2D
var _use_mouse: bool = false
var _last_mouse_y: float = 295.0
var _miss_jitter: Vector2 = Vector2.ZERO

var _tex_std: Texture2D
var _tex_miss: Texture2D
var _swing_frames: Array[Texture2D] = []
var _overclock_frames: Array[Texture2D] = []


func _ready() -> void:
	position = Vector2(BASE_X, LANE_Y[current_lane])
	_tex_std = GofaiAssets.get_texture("player_hammer_std")
	_tex_miss = GofaiAssets.get_texture("player_miss")
	_swing_frames = GofaiAssets.get_frames("player_swing", 4)
	_overclock_frames = GofaiAssets.get_frames("player_overclock", 2)

	_sprite = Sprite2D.new()
	_sprite.texture = _tex_std
	_sprite.scale = Vector2(0.21, 0.21)
	_sprite.rotation = PI * 0.5
	add_child(_sprite)


func set_lane(lane: int) -> void:
	current_lane = clampi(lane, 0, 3)


func trigger_smash(is_overclock: bool = false) -> void:
	state = "overclock" if is_overclock else "swing"
	state_duration = 0.20 if is_overclock else 0.16
	state_timer = state_duration
	dash_offset_x = 28.0 if is_overclock else 18.0
	_miss_jitter = Vector2.ZERO


func trigger_miss() -> void:
	state = "miss"
	state_duration = 0.24
	state_timer = state_duration
	dash_offset_x = -10.0


func pulse_on_beat() -> void:
	if state == "idle":
		var tw := create_tween()
		tw.tween_property(_sprite, "scale", Vector2(0.23, 0.23), 0.04)
		tw.tween_property(_sprite, "scale", Vector2(0.21, 0.21), 0.10)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var gm_y := get_global_mouse_position().y
		if absf(gm_y - _last_mouse_y) > 2.0:
			_use_mouse = true
			_last_mouse_y = gm_y
			current_lane = _nearest_lane(gm_y)
	elif event is InputEventKey and event.pressed and not event.echo:
		var k := (event as InputEventKey).keycode
		if k == KEY_W or k == KEY_UP or k == KEY_Z:
			_use_mouse = false
			current_lane = maxi(0, current_lane - 1)
		elif k == KEY_S or k == KEY_DOWN:
			_use_mouse = false
			current_lane = mini(3, current_lane + 1)
		elif k == KEY_1:
			_use_mouse = false
			current_lane = 0
		elif k == KEY_2:
			_use_mouse = false
			current_lane = 1
		elif k == KEY_3:
			_use_mouse = false
			current_lane = 2
		elif k == KEY_4:
			_use_mouse = false
			current_lane = 3


func _nearest_lane(y: float) -> int:
	var best := 0
	var best_d := 9999.0
	for i in range(4):
		var d := absf(y - LANE_Y[i])
		if d < best_d:
			best_d = d
			best = i
	return best


func _process(delta: float) -> void:
	var target_y := LANE_Y[current_lane]
	position.y = lerpf(position.y, target_y, clampf(delta * 30.0, 0.0, 1.0))
	position.x = BASE_X
	dash_offset_x = lerpf(dash_offset_x, 0.0, clampf(delta * 16.0, 0.0, 1.0))

	if state_timer > 0.0:
		state_timer -= delta
		if state_timer <= 0.0:
			state = "idle"
			_miss_jitter = Vector2.ZERO

	_update_visuals()


func _update_visuals() -> void:
	var progress := 1.0 - (state_timer / maxf(state_duration, 0.001))
	match state:
		"swing":
			if not _swing_frames.is_empty():
				var idx := mini(_swing_frames.size() - 1, int(progress * _swing_frames.size()))
				_sprite.texture = _swing_frames[idx]
				_sprite.rotation = 0.0
		"overclock":
			if not _overclock_frames.is_empty():
				var idx := mini(_overclock_frames.size() - 1, int(progress * _overclock_frames.size()))
				_sprite.texture = _overclock_frames[idx]
				_sprite.rotation = 0.0
		"miss":
			_sprite.texture = _tex_miss
			_sprite.rotation = 0.0
			_miss_jitter = Vector2(randf_range(-5.0, 5.0), randf_range(-4.0, 4.0))
		_:
			_sprite.texture = _tex_std
			_sprite.rotation = PI * 0.5

	_sprite.position = Vector2(dash_offset_x, 0.0) + _miss_jitter
