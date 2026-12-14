class_name InferenceCore
extends Node2D
## BPM-locked Rhythm-Pong Ball ("Inference Core", planche_2: 4 Tiers x 4 frames).
## Every rally (both inbound and outbound) is mathematically locked to exact beats
## of `RhythmConductor` (2 beats normally, 1 beat during kiai / Act 4 Climax) so
## every exchange goes BOOM (enemy on beat) -> CLAC (player on beat)!

signal entered_left_goal(ball: InferenceCore)
signal reached_right_line(ball: InferenceCore, hit_pos: Vector2)
signal wall_bounced(hit_pos: Vector2)

const ARENA_LEFT := 42.0
const ARENA_RIGHT := 1124.0  # Enemy paddle / Boss line
const ARENA_TOP := 64.0
const ARENA_BOTTOM := 656.0
const STRIKE_LINE_X := 168.0
const BALL_RADIUS := 22.0

const TIER_COLORS: Array[Color] = [
	Color(0.24, 1.0, 0.54),   # Tier 1: Binary green (normal Pong return)
	Color(0.20, 0.92, 1.0),   # Tier 2: Boolean cyan (SYNC smash)
	Color(1.0, 0.68, 0.16),   # Tier 3: Vacuum tube amber (PERFECT / Overclock)
	Color(1.0, 0.22, 0.28),   # Tier 4: Plasma red (MAX OVERCLOCK)
]

var tier: int = 1  # 1..4
var is_clone: bool = false
var velocity: Vector2 = Vector2(-420.0, 120.0)
var freeze_timer: float = 0.0
var target_arrival_time: float = -1.0
var predicted_y: float = 360.0

var _conductor: RhythmConductor
var _sprite: Sprite2D
var _trail: Line2D
var _anim_timer: float = 0.0
var _frame_idx: int = 0
var _tier_frames: Array = []
var _squash: Vector2 = Vector2.ONE
var _grace_after_strike: float = 0.0


func setup(conductor: RhythmConductor, start_pos: Vector2, start_tier: int = 1, clone: bool = false) -> void:
	_conductor = conductor
	position = start_pos
	tier = clampi(start_tier, 1, 4)
	is_clone = clone


func _ready() -> void:
	for t in range(1, 5):
		_tier_frames.append(GofaiAssets.get_frames("ball_t%d" % t, 4))

	_trail = Line2D.new()
	_trail.width = 18.0 if not is_clone else 11.0
	_trail.begin_cap_mode = Line2D.LINE_CAP_ROUND
	_trail.end_cap_mode = Line2D.LINE_CAP_ROUND
	var grad := Gradient.new()
	grad.set_color(0, Color(0.24, 1.0, 0.54, 0.0))
	grad.set_color(1, Color(0.24, 1.0, 0.54, 0.72))
	_trail.gradient = grad
	_trail.top_level = true
	add_child(_trail)

	_sprite = Sprite2D.new()
	var sc := 0.13 if not is_clone else 0.095
	_sprite.scale = Vector2(sc, sc)
	add_child(_sprite)
	_refresh_tier_visuals()


func set_tier(new_tier: int) -> void:
	tier = clampi(new_tier, 1, 4)
	_refresh_tier_visuals()


func escalate_tier(delta_tier: int = 1) -> void:
	set_tier(tier + delta_tier)


func get_tier_color() -> Color:
	return TIER_COLORS[clampi(tier - 1, 0, 3)]


func _refresh_tier_visuals() -> void:
	if _sprite == null:
		return
	var frames: Array = _tier_frames[clampi(tier - 1, 0, 3)]
	if not frames.is_empty():
		_sprite.texture = frames[_frame_idx % frames.size()]
	if _trail != null and _trail.gradient != null:
		var c := get_tier_color()
		_trail.gradient.set_color(0, Color(c.r, c.g, c.b, 0.0))
		_trail.gradient.set_color(1, Color(c.r, c.g, c.b, 0.78 if not is_clone else 0.45))


## Launches ball rightward toward the enemy paddle / Boss, arriving strictly on a beat!
## Tier 1 = 2 beats, Tier 2-3 = 1 beat, Tier 4 = 1 beat (high-velocity plasma!).
func launch_from_player(angle_rad: float, smash_tier_up: bool, fast_rally: bool = false) -> void:
	if smash_tier_up:
		escalate_tier(1)
	var beats_ahead := 1 if (fast_rally or tier >= 2) else 2
	var bp := _conductor.beat_period if _conductor != null else 0.545
	var min_lead := bp * float(beats_ahead) * 0.80
	var arrival_t := _conductor.get_next_beat_time(min_lead, tier >= 4) if _conductor != null else 0.6
	var dt := maxf(arrival_t - (_conductor.song_time if _conductor != null else 0.0), 0.24)
	var dist_x := maxf(ARENA_RIGHT - position.x, 120.0)
	var vx := clampf(dist_x / dt, 460.0, 1750.0)
	var vy := clampf(tan(angle_rad) * vx * 0.62, -520.0, 520.0)
	velocity = Vector2(vx, vy)
	target_arrival_time = arrival_t
	predicted_y = _predict_y_after(dt)
	_grace_after_strike = 0.14
	_squash = Vector2(1.45, 0.65)


## Launches ball leftward toward the player's strike line, arriving STRICTLY on a beat!
## High tier (3-4) or kiai = 1-beat fast rally (requires sharp movement & rhythmic Smash!).
func lock_return_to_beat(desired_vy: float = 9999.0, fast_rally: bool = false) -> void:
	if _conductor == null:
		velocity.x = -620.0
		return
	var dist_x := maxf(position.x - STRIKE_LINE_X, 120.0)
	var beats_ahead := 1 if (fast_rally or tier >= 3) else 2
	var min_lead := _conductor.beat_period * float(beats_ahead) * 0.78
	var arrival_t := _conductor.get_next_beat_time(min_lead, false)
	var dt := maxf(arrival_t - _conductor.song_time, 0.30)
	velocity.x = -clampf(dist_x / dt, 380.0, 1700.0)
	if absf(desired_vy) < 5000.0:
		velocity.y = clampf(desired_vy, -540.0, 540.0)
	else:
		velocity.y = randf_range(-420.0, 420.0)
		if absf(velocity.y) < 130.0:
			velocity.y = 210.0 if randf() > 0.5 else -210.0
	target_arrival_time = arrival_t
	predicted_y = _predict_y_after(dt)
	_squash = Vector2(0.70, 1.38)


func _predict_y_after(dt: float) -> float:
	var min_y := ARENA_TOP + BALL_RADIUS
	var max_y := ARENA_BOTTOM - BALL_RADIUS
	var span := max_y - min_y
	if span <= 1.0:
		return 360.0
	var raw := (position.y - min_y) + velocity.y * dt
	# Triangle wave reflection within [0, span]
	var period := span * 2.0
	var m := fposmod(raw, period)
	if m > span:
		m = period - m
	return min_y + m


func can_be_struck() -> bool:
	return _grace_after_strike <= 0.0


func get_time_until_arrival() -> float:
	if _conductor == null or target_arrival_time < 0.0:
		return 99.0
	return target_arrival_time - _conductor.song_time


func _process(delta: float) -> void:
	if _grace_after_strike > 0.0:
		_grace_after_strike = maxf(0.0, _grace_after_strike - delta)

	_anim_timer += delta * (8.0 + tier * 3.5)
	if _anim_timer >= 1.0:
		_anim_timer -= 1.0
		_frame_idx = (_frame_idx + 1) % 4
		_refresh_tier_visuals()

	_squash = _squash.lerp(Vector2.ONE, clampf(delta * 12.0, 0.0, 1.0))
	var base_sc := 0.13 if not is_clone else 0.095
	_sprite.scale = Vector2(base_sc * _squash.x, base_sc * _squash.y)
	_sprite.rotation += delta * (2.5 + tier * 2.5)

	if freeze_timer > 0.0:
		freeze_timer -= delta
		return

	# Precision phase lock so the ball NEVER drifts off the exact beat timestamp
	if target_arrival_time > 0.0 and _conductor != null:
		var rem_t := target_arrival_time - _conductor.song_time
		if velocity.x < 0.0:
			var rem_x := position.x - STRIKE_LINE_X
			if rem_t > 0.03 and rem_x > 4.0:
				velocity.x = -clampf(rem_x / rem_t, 200.0, 1650.0)
				predicted_y = _predict_y_after(rem_t)
		elif velocity.x > 0.0:
			var rem_x := ARENA_RIGHT - position.x
			if rem_t > 0.03 and rem_x > 4.0:
				velocity.x = clampf(rem_x / rem_t, 260.0, 1650.0)
				predicted_y = _predict_y_after(rem_t)

	position += velocity * delta

	if position.y <= ARENA_TOP + BALL_RADIUS:
		position.y = ARENA_TOP + BALL_RADIUS
		velocity.y = absf(velocity.y)
		_squash = Vector2(1.25, 0.78)
		wall_bounced.emit(position)
	elif position.y >= ARENA_BOTTOM - BALL_RADIUS:
		position.y = ARENA_BOTTOM - BALL_RADIUS
		velocity.y = -absf(velocity.y)
		_squash = Vector2(1.25, 0.78)
		wall_bounced.emit(position)

	if position.x >= ARENA_RIGHT and velocity.x > 0.0:
		position.x = ARENA_RIGHT
		reached_right_line.emit(self, position)

	if position.x <= ARENA_LEFT:
		entered_left_goal.emit(self)

	_trail.add_point(global_position)
	var max_pts := 10 + tier * 4
	while _trail.get_point_count() > max_pts:
		_trail.remove_point(0)
