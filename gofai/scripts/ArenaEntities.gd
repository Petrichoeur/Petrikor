class_name ArenaEntities
extends RefCounted
## Factory & lightweight entity classes for:
## - Destructible GOFAI Targets (planche_4): AND/OR/XOR/NOT gates, punchcards, IF/THEN crystals, truth-table cubes
## - Dynamic Arena Obstacles (planche_5): 45° deflectors, pulsing bumpers, alternating lasers, electric floor, teleporters
## - Power-ups & Malus (planche_7): gold punchcard, vacuum tube, chip shield, decision tree, tape magnet, quartz slow, floppy heal, battery, bug malus
## - Combat & Rhythm VFX (planche_6): hit-stop bursts, 4-frame BPM shockwaves, circuit arcs, debris/shards, parry stars, CRT glitch wave


class GofaiTarget extends Node2D:
	signal destroyed(target: GofaiTarget, pos: Vector2)
	signal damaged(target: GofaiTarget, pos: Vector2)

	var kind: String = "punchcard"  # gate_and, gate_or, gate_xor, gate_not, punchcard, decision_tree, truth_cube, tape_bumper
	var max_hp: int = 2
	var hp: int = 2
	var radius: float = 34.0
	var score_value: int = 250
	var _sprite: Sprite2D
	var _textures: Array[Texture2D] = []
	var _base_scale: float = 0.145
	var _bob_phase: float = 0.0

	func setup(target_kind: String, pos: Vector2) -> void:
		kind = target_kind
		position = pos
		_bob_phase = randf() * TAU
		match kind:
			"gate_and":
				max_hp = 1; score_value = 320; radius = 34.0
				_textures = [GofaiAssets.get_texture("target_gate_and")]
			"gate_or":
				max_hp = 1; score_value = 320; radius = 34.0
				_textures = [GofaiAssets.get_texture("target_gate_or")]
			"gate_xor":
				max_hp = 1; score_value = 380; radius = 34.0
				_textures = [GofaiAssets.get_texture("target_gate_xor")]
			"gate_not":
				max_hp = 1; score_value = 350; radius = 34.0
				_textures = [GofaiAssets.get_texture("target_gate_not")]
			"punchcard":
				max_hp = 3; score_value = 300; radius = 36.0
				_textures = [
					GofaiAssets.get_texture("target_card_0"),
					GofaiAssets.get_texture("target_card_1"),
					GofaiAssets.get_texture("target_card_2"),
				]
			"decision_tree":
				max_hp = 2; score_value = 400; radius = 36.0
				_textures = [
					GofaiAssets.get_texture("target_tree_0"),
					GofaiAssets.get_texture("target_tree_2"),
				]
			"truth_cube":
				max_hp = 3; score_value = 480; radius = 38.0
				_textures = [
					GofaiAssets.get_texture("target_cube_0"),
					GofaiAssets.get_texture("target_cube_1"),
					GofaiAssets.get_texture("target_cube_2"),
				]
			"tape_bumper":
				max_hp = 4; score_value = 500; radius = 36.0
				_textures = [GofaiAssets.get_texture("target_bumper_tape")]
			_:
				max_hp = 1
				_textures = [GofaiAssets.get_texture("target_card_0")]
		hp = max_hp

	func _ready() -> void:
		_sprite = Sprite2D.new()
		_sprite.scale = Vector2(_base_scale, _base_scale)
		add_child(_sprite)
		_refresh_visual()
		# Pop-in entrance
		scale = Vector2(0.1, 0.1)
		var tw := create_tween()
		tw.tween_property(self, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	func _process(delta: float) -> void:
		_bob_phase += delta * 2.8
		_sprite.position.y = sin(_bob_phase) * 3.0

	func pulse_on_beat() -> void:
		var tw := create_tween()
		tw.tween_property(_sprite, "scale", Vector2(_base_scale * 1.14, _base_scale * 1.14), 0.05)
		tw.tween_property(_sprite, "scale", Vector2(_base_scale, _base_scale), 0.12)

	func take_hit(dmg: int = 1) -> bool:
		hp -= dmg
		var tw := create_tween()
		_sprite.modulate = Color(2.0, 2.0, 2.0, 1.0)
		tw.tween_property(_sprite, "modulate", Color.WHITE, 0.10)
		if hp <= 0:
			destroyed.emit(self, global_position)
			queue_free()
			return true
		_refresh_visual()
		damaged.emit(self, global_position)
		return false

	func _refresh_visual() -> void:
		if _sprite == null or _textures.is_empty():
			return
		var dmg_idx := clampi(max_hp - hp, 0, _textures.size() - 1)
		_sprite.texture = _textures[dmg_idx]


class GofaiObstacle extends Node2D:
	var kind: String = "bumper_if"  # deflector_ur, deflector_dr, bumper_if, bumper_xor, laser_green, laser_amber, floor_shock, teleporter
	var radius: float = 34.0
	var is_active: bool = true
	var lifetime: float = 18.0
	var _sprite: Sprite2D
	var _tex_off: Texture2D
	var _tex_on: Texture2D
	var _base_scale: float = 0.28

	func setup(obs_kind: String, pos: Vector2, ttl: float = 18.0) -> void:
		kind = obs_kind
		position = pos
		lifetime = ttl
		match kind:
			"deflector_ur":
				_tex_on = GofaiAssets.get_texture("obs_deflector_ur")
				_tex_off = _tex_on
				radius = 34.0; _base_scale = 0.30
			"deflector_dr":
				_tex_on = GofaiAssets.get_texture("obs_deflector_dr")
				_tex_off = _tex_on
				radius = 34.0; _base_scale = 0.30
			"bumper_if":
				_tex_off = GofaiAssets.get_texture("obs_bumper_if_green")
				_tex_on = GofaiAssets.get_texture("obs_bumper_then_amber")
				radius = 32.0; _base_scale = 0.28
			"bumper_xor":
				_tex_off = GofaiAssets.get_texture("obs_bumper_xor_green")
				_tex_on = GofaiAssets.get_texture("obs_bumper_xor_amber")
				radius = 32.0; _base_scale = 0.28
			"laser_green":
				_tex_off = GofaiAssets.get_texture("obs_laser_emitter_green_l")
				_tex_on = GofaiAssets.get_texture("obs_laser_beam_v_green")
				radius = 36.0; _base_scale = 0.42
			"laser_amber":
				_tex_off = GofaiAssets.get_texture("obs_laser_emitter_amber_l")
				_tex_on = GofaiAssets.get_texture("obs_laser_beam_v_amber")
				radius = 36.0; _base_scale = 0.42
			"floor_shock":
				_tex_off = GofaiAssets.get_texture("obs_floor_idle")
				_tex_on = GofaiAssets.get_texture("obs_floor_active_1")
				radius = 36.0; _base_scale = 0.30
			"teleporter":
				_tex_off = GofaiAssets.get_texture("obs_teleporter_idle")
				_tex_on = GofaiAssets.get_texture("obs_teleporter_green")
				radius = 34.0; _base_scale = 0.30
			_:
				_tex_on = GofaiAssets.get_texture("obs_gear_green_0")
				_tex_off = _tex_on

	func _ready() -> void:
		_sprite = Sprite2D.new()
		_sprite.texture = _tex_on
		_sprite.scale = Vector2(_base_scale, _base_scale)
		add_child(_sprite)
		scale = Vector2(0.1, 0.1)
		create_tween().tween_property(self, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK)

	func _process(delta: float) -> void:
		lifetime -= delta
		if lifetime <= 0.0:
			queue_free()
			return
		if kind == "teleporter":
			_sprite.rotation += delta * 2.2

	func on_beat(beat_idx: int) -> void:
		if kind in ["laser_green", "laser_amber", "floor_shock"]:
			is_active = ((beat_idx + (1 if kind == "laser_amber" else 0)) % 2 == 0)
			_sprite.texture = _tex_on if is_active else _tex_off
			_sprite.modulate.a = 1.0 if is_active else 0.45
		elif kind in ["bumper_if", "bumper_xor", "teleporter"]:
			_sprite.texture = _tex_on if (beat_idx % 2 == 0) else _tex_off
			var tw := create_tween()
			tw.tween_property(_sprite, "scale", Vector2(_base_scale * 1.18, _base_scale * 1.18), 0.05)
			tw.tween_property(_sprite, "scale", Vector2(_base_scale, _base_scale), 0.12)

	func invert_state() -> void:
		is_active = not is_active
		if _sprite != null:
			_sprite.texture = _tex_on if is_active else _tex_off
			_sprite.modulate.a = 1.0 if is_active else 0.45


class GofaiPowerup extends Node2D:
	signal collected(powerup: GofaiPowerup)

	var kind: String = "gold_card"
	var speed_x: float = -155.0
	var radius: float = 28.0
	var _sprite: Sprite2D
	var _bob: float = 0.0

	const KIND_TO_SPRITE := {
		"gold_card": "pup_gold_card",
		"vacuum_tube": "pup_vacuum_tube",
		"chip_shield": "pup_chip_shield",
		"decision_tree": "pup_decision_tree",
		"tape_magnet": "pup_tape_magnet",
		"quartz_slow": "pup_quartz_slow",
		"floppy_heal": "pup_floppy_heal",
		"battery": "pup_battery",
		"bug_malus": "pup_bug_malus",
		"lambda_gear": "pup_lambda_gear",
	}

	func setup(p_kind: String, pos: Vector2) -> void:
		kind = p_kind
		position = pos
		_bob = randf() * TAU

	func _ready() -> void:
		_sprite = Sprite2D.new()
		var sname: String = KIND_TO_SPRITE.get(kind, "pup_gold_card")
		_sprite.texture = GofaiAssets.get_texture(sname)
		_sprite.scale = Vector2(0.115, 0.115)
		add_child(_sprite)

	func _process(delta: float) -> void:
		_bob += delta * 4.5
		position.x += speed_x * delta
		_sprite.position.y = sin(_bob) * 6.0
		if position.x < 36.0:
			queue_free()


class GofaiVfx extends Node2D:
	var _sprite: Sprite2D
	var _frames: Array[Texture2D] = []
	var _duration: float = 0.24
	var _elapsed: float = 0.0
	var _start_scale: float = 0.16
	var _end_scale: float = 0.28

	func setup_frames(frames: Array[Texture2D], pos: Vector2, dur: float = 0.26, sc_start: float = 0.15, sc_end: float = 0.30, rot: float = 0.0) -> void:
		_frames = frames
		position = pos
		_duration = maxf(dur, 0.05)
		_start_scale = sc_start
		_end_scale = sc_end
		rotation = rot

	func setup_single(tex: Texture2D, pos: Vector2, dur: float = 0.22, sc_start: float = 0.14, sc_end: float = 0.28, rot: float = 0.0) -> void:
		if tex != null:
			_frames = [tex]
		position = pos
		_duration = maxf(dur, 0.05)
		_start_scale = sc_start
		_end_scale = sc_end
		rotation = rot

	func _ready() -> void:
		_sprite = Sprite2D.new()
		if not _frames.is_empty():
			_sprite.texture = _frames[0]
		_sprite.scale = Vector2(_start_scale, _start_scale)
		add_child(_sprite)

	func _process(delta: float) -> void:
		_elapsed += delta
		var t := clampf(_elapsed / _duration, 0.0, 1.0)
		if t >= 1.0:
			queue_free()
			return
		if _frames.size() > 1:
			var idx := mini(_frames.size() - 1, int(t * _frames.size()))
			_sprite.texture = _frames[idx]
		var sc := lerpf(_start_scale, _end_scale, t)
		_sprite.scale = Vector2(sc, sc)
		_sprite.modulate.a = 1.0 - t * t
