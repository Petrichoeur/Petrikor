class_name ExpertSystemBoss
extends Node2D
## Clean, monolithic CRT Computer Boss ("Le Système Expert", planche_3).
## Zero visual clutter (no floating arms, drones, or turrets): just the iconic retro CRT
## mainframe on the right with a pulsing phosphor aura, beat-synced bounce, screen impact
## recoil, and 4 expressive states (calm -> calc -> angry -> destroyed).

signal boss_damaged(hp: int, max_hp: int, pos: Vector2)
signal boss_defeated(pos: Vector2)

const DEPLOY_X := 1110.0
const CENTER_Y := 360.0

var active: bool = false
var defeated: bool = false
var max_hp: int = 240
var hp: int = 240
var is_climax: bool = false

var _crt_sprite: Sprite2D
var _tex_crt: Dictionary = {}
var _hover_t: float = 0.0
var _beat_pulse: float = 0.0
var _recoil_x: float = 0.0
var _kiai_mode: bool = false


func _ready() -> void:
	position = Vector2(DEPLOY_X, CENTER_Y)
	visible = false
	_tex_crt = {
		"calm": GofaiAssets.get_texture("boss_crt_calm"),
		"calc": GofaiAssets.get_texture("boss_crt_calc"),
		"angry": GofaiAssets.get_texture("boss_crt_angry"),
		"destroyed": GofaiAssets.get_texture("boss_crt_destroyed"),
	}

	_crt_sprite = Sprite2D.new()
	_crt_sprite.texture = _tex_crt["calm"]
	_crt_sprite.scale = Vector2(0.52, 0.52)
	add_child(_crt_sprite)


func deploy() -> void:
	active = true
	defeated = false
	visible = true
	hp = max_hp
	position = Vector2(DEPLOY_X + 160.0, CENTER_Y)
	var tw := create_tween()
	tw.tween_property(self, "position:x", DEPLOY_X, 0.75).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_refresh_crt_expression()


func enter_climax_mode() -> void:
	is_climax = true
	_refresh_crt_expression()


func on_beat(_beat_idx: int, kiai: bool) -> void:
	if not active or defeated:
		return
	_kiai_mode = kiai
	_beat_pulse = 1.0
	var tw := create_tween()
	tw.tween_property(_crt_sprite, "scale", Vector2(0.555, 0.555), 0.045)
	tw.tween_property(_crt_sprite, "scale", Vector2(0.52, 0.52), 0.14)


func take_damage(amount: int, hit_pos: Vector2) -> void:
	if defeated or not active:
		return
	# Never die before the finale of the track: clamp at 1 HP until `trigger_destruction()`!
	hp = maxi(1, hp - amount)
	_recoil_x = minf(18.0, _recoil_x + 7.0 + amount * 1.5)
	var tw := create_tween()
	_crt_sprite.modulate = Color(1.65, 1.35, 1.15, 1.0)
	tw.tween_property(_crt_sprite, "modulate", Color.WHITE, 0.10)
	_refresh_crt_expression()
	boss_damaged.emit(hp, max_hp, hit_pos)


func trigger_destruction() -> void:
	if defeated:
		return
	defeated = true
	hp = 0
	_crt_sprite.texture = _tex_crt["destroyed"]
	boss_defeated.emit(global_position)


func _refresh_crt_expression() -> void:
	if defeated:
		_crt_sprite.texture = _tex_crt["destroyed"]
		return
	var ratio := float(hp) / float(maxi(1, max_hp))
	if is_climax or ratio <= 0.35:
		_crt_sprite.texture = _tex_crt["angry"]
	elif ratio <= 0.72:
		_crt_sprite.texture = _tex_crt["calc"]
	else:
		_crt_sprite.texture = _tex_crt["calm"]


func _draw() -> void:
	if not active or defeated:
		return
	# Soft glowing CRT phosphor halo behind the computer
	var col := Color(1.0, 0.52, 0.14) if (_kiai_mode or is_climax) else Color(0.24, 1.0, 0.58)
	var r := 128.0 + _beat_pulse * 18.0
	draw_circle(Vector2.ZERO, r, Color(col.r, col.g, col.b, 0.07 + _beat_pulse * 0.08))
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, Color(col.r, col.g, col.b, 0.18 + _beat_pulse * 0.25), 2.0)


func _process(delta: float) -> void:
	if not active:
		return
	_hover_t += delta
	if not defeated:
		position.y = CENTER_Y + sin(_hover_t * 1.6) * 14.0
	_recoil_x = lerpf(_recoil_x, 0.0, clampf(delta * 14.0, 0.0, 1.0))
	_crt_sprite.position.x = _recoil_x
	if _beat_pulse > 0.0:
		_beat_pulse = maxf(0.0, _beat_pulse - delta * 4.5)
	queue_redraw()
