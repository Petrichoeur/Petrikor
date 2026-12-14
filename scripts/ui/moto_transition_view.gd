class_name MotoTransitionView
extends Control

## AAA Rhythm-Synced Motorcycle Experience — "Chromes and Bones" (2:30 full track)
##
## Features:
## - Free Analog Steering: carve smoothly anywhere across [-0.95 .. +0.95] via
##   held ←/→ (or Q/D, A/D, or mouse/touch drag) — no stiff 3-lane snapping!
## - 15-Frame Progressive Animation from moto/newchar.png (4 smooth lean angles
##   each side + blue/orange Akira drifts + airborne jump + landing sparks +
##   twin afterburner boost + brake + victory).
## - Waveform-Locked Choreography (163 real audio events + 238 real drum hits):
##   93 analog-curved Drum Gates, 17 Full-Road Laser Barriers (▲ SAUT),
##   15 Quadratic-Bézier Melodic Slides, and 38 Synth Flow Orbs.
## - True AAA "WOW" Spectacle: Akira/Tron glowing tire light ribbons, beating
##   shoulder light-pillar tunnel, volumetric sky lasers, wet asphalt mirror
##   reflections, ambient embers/cyber-sparks, 3-ribbon bottom harmonic wave,
##   and Whisper-synced word-by-word kinetic lyrics.

signal finished(result: Dictionary)

const ASSET_DIR := "res://assets/moto/"
const NEWDESIGN_DIR := "res://assets/moto/newdesign/"
const SHADER_PATH := "res://assets/moto/moto_highway.gdshader"
const MUSIC_PATH := "res://assets/music/chromes_and_bones.mp3"
const TRACK_DATA_PATH := "res://data/chromes_and_bones.json"

# Shared high-speed 1/z perspective constants (MUST match moto_highway.gdshader!)
const HORIZON_Y := 0.42
const CAM_H := 0.36
const HIT_Y := 0.84
const ROAD_HALF_AT_HIT := 0.38
const VISIBLE_BEATS := 6.2

# Spring-Lerp damped analog steering (identical silky mouse-grade curve for both mouse & keyboard!)
const STEER_KEY_SPEED := 2.75
const SPRING_LAMBDA := 12.5
const ROAD_X_SCALE := 0.82             # Maps bike_x [-1..1] onto road width [-0.82..+0.82]

# Exact dark-body visual center X & ground contact Y for every plan1.png frame
# Keeps the rider & bike centered and grounded at constant pixel scale (ZERO teleport, ZERO ghosting!)
const BIKE_REF_HEIGHT_PX := 323.0
const BIKE_BODY_PIVOT := {
	"bike_neutral": Vector2(0.502, 0.966),
	"bike_neutral_2": Vector2(0.502, 0.969),
	"bike_left_1": Vector2(0.498, 0.966),
	"bike_left_2": Vector2(0.496, 0.965),
	"bike_left_3": Vector2(0.498, 0.963),
	"bike_left_drift": Vector2(0.545, 0.942),
	"bike_left_recover": Vector2(0.496, 0.966),
	"bike_right_1": Vector2(0.496, 0.966),
	"bike_right_2": Vector2(0.496, 0.966),
	"bike_right_3": Vector2(0.498, 0.963),
	"bike_right_drift": Vector2(0.585, 0.958),
	"bike_right_recover": Vector2(0.500, 0.970),
	"bike_jump": Vector2(0.498, 0.892),
	"bike_land": Vector2(0.497, 0.966),
	"bike_boost": Vector2(0.498, 0.940),
	"bike_brake": Vector2(0.510, 0.985),
	"bike_overdrive": Vector2(0.500, 0.959),
	"bike_victory": Vector2(0.502, 0.988),
	"bike_victory_both": Vector2(0.500, 0.964),
}

# Unified keyboard/mouse steering constants
const STEER_ACCEL := 22.0
const STEER_MAX_VEL := 3.15
const STEER_DAMP := 13.5

# Object pooling cap for rock-solid 60 FPS & zero visual clutter
const MAX_PARTICLES := 40

# Crisp rhythmic timing windows (seconds)
const JUMP_WINDOW_BEFORE := 0.20
const JUMP_WINDOW_AFTER := 0.12
const PERFECT_TIMING_SEC := 0.062

var _test_mode := false
var _textures: Dictionary = {}
var _music_player: AudioStreamPlayer = null
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_cursor := 0
var _sfx_snare_wav: AudioStreamWAV = null
var _sfx_flow_wav: AudioStreamWAV = null
var _sfx_swipe_wav: AudioStreamWAV = null
var _highway_rect: ColorRect = null
var _highway_mat: ShaderMaterial = null
var _canvas: MotoCanvas = null

# Loaded waveform analysis telemetry
var _track_duration := 149.96
var _track_bpm := 140.48
var _beat_phase := 0.0743
var _beat_sec := 60.0 / 140.48
var _beat_times: PackedFloat32Array = PackedFloat32Array()
var _beat_cursor := 0
var _transition_start := 74.30
var _transition_end := 75.69
var _outro_start := 128.80
var _play_end := 144.30
var _energy_step := 0.05
var _spec_step := 1.0 / 30.0
var _spec_bands := 24
var _spec_frames: Array[PackedFloat32Array] = []
var _drum_hits: PackedFloat32Array = PackedFloat32Array()
var _raw_events: Array = []
var _energy: Array = []
var _lyrics: Array = []

# Sample-accurate audio clock & reactive telemetry
var _song_time := 0.0
var _song_beat := 0.0
var _drum_cursor := 0
var _last_bar_idx := -1
var _beat_pulse := 0.0
var _bar_pulse := 0.0
var _sub_bass := 0.0
var _mid_energy := 0.0
var _high_energy := 0.0
var _rms_energy := 0.0
var _hit_flash := 0.0
var _arc_blend := 0.0
var _transition_flash := 0.0
var _outro_monolith_stage := 0
var _sky_scroll := 0.0
var _curve := 0.0
var _target_curve := 0.0
var _cam_roll := 0.0
var _cam_offset_x := 0.0
var _fov_kick := 0.0
var _speed_scale := 1.18
var _kick_flash := 0.0

# Spring-Lerp damped motorcycle physics & progressive 24-frame lean/stunt state
var _bike_x := 0.0                     # Continuous position [-0.94 .. +0.94]
var _target_bike_x := 0.0              # Steering target interpolated via damped spring-lerp
var _bike_vx := 0.0                    # Smooth lateral velocity (units/sec)
var _prev_bike_vx := 0.0
var _bike_lean := 0.0                  # Smooth continuous lean [-1.0 .. +1.0]
var _bike_lean_level := 0              # Hysteresis-stabilized discrete lean tier [-4 .. +4]
var _bike_rotation := 0.0              # Residual tilt compensation for continuous 60fps lean!
var _drift_vfx_cd := 0.0
var _mouse_dragging := false
var _mouse_target_x := 0.0
var _steer_hold := 0.0
var _last_steer_sign := 0.0
var _drift_timer := 0.0
var _drift_dir := 0
var _boost_timer := 0.0
var _hyper_timer := 0.0
var _brake_timer := 0.0
var _jump_timer := 0.0
var _jump_duration := 0.42
var _jump_buffer_timer := 0.0
var _snare_hop := false
var _super_jump := false
var _last_snare_clear_t := -9.0
var _snare_chain_count := 0
var _land_timer := 0.0
var _shake := 0.0
var _invuln_timer := 0.0
var _overdrive := 0.0
var _riding_slide := false
var _slide_vis_blend := 0.0
var _speed_kmh := 220.0

# Score & rhythm metrics
var _score := 0
var _combo := 0
var _max_combo := 0
var _gates_hit := 0
var _gates_total := 0
var _barriers_cleared := 0
var _barriers_total := 0
var _slides_cleared := 0
var _slides_total := 0
var _orbs_hit := 0
var _orbs_total := 0
var _obstacles_cleared := 0
var _obstacles_total := 0
var _near_misses := 0
var _ramps_hit := 0
var _ramps_total := 0
var _track_total_elements := 0
var _resolved_elements := 0
var _validated_elements := 0
var _ended := false
var _done_emitted := false

# Scheduled world entities & O(visible) cursors (curated, breathable 3-depth parallax!)
var _track_items: Array[Dictionary] = []
var _gantries: Array[Dictionary] = []
var _far_props: Array[Dictionary] = []    # Depth 1 (~0.18 parallax): sparse distant landmarks (pylons, cranes, spires, antennas)
var _mid_props: Array[Dictionary] = []    # Depth 2 (~0.45 parallax): curated mid landmarks (wind turbines, silos, transformers)
var _near_props: Array[Dictionary] = []   # Depth 3 (~0.95 parallax): clean roadside guardrails (rambardes) & rhythmic lamps
var _item_cursor := 0
var _gantry_cursor := 0
var _far_cursor := 0
var _mid_cursor := 0
var _near_cursor := 0

# Clean visual FX pools (zero screen clutter, zero sticker overlays!)
var _trail_history: Array[Dictionary] = [] # Akira/Tron persistent neon tire ribbons
var _particles: Array[Dictionary] = []     # Compact rear-tire sparks (capped at MAX_PARTICLES)
var _ambient_motes: Array[Dictionary] = [] # Subtle atmospheric embers / dust motes
var _rings: Array[Dictionary] = []         # Crisp 3D perspective road rings
var _blast_rings: Array[Dictionary] = []   # Subtle shockwaves on major drops & word walls
var _wave_pulses: Array[Dictionary] = []
var _eq_bars: PackedFloat32Array = PackedFloat32Array()
var _spec_vals: PackedFloat32Array = PackedFloat32Array()
var _spec_avg: PackedFloat32Array = PackedFloat32Array()
var _spec_peaks: PackedFloat32Array = PackedFloat32Array()
var _spec_peak_hold: PackedFloat32Array = PackedFloat32Array()

# Minimal HUD
var _hud_layer: Control = null
var _arc_badge_label: Label = null
var _progress_fill: ColorRect = null
var _time_label: Label = null
var _score_label: Label = null
var _combo_label: Label = null
var _sync_label: Label = null
var _speed_label: Label = null
var _summary_overlay: Control = null
var _skip_button: Button = null

var _rng := RandomNumberGenerator.new()


func setup(test_mode: bool = false) -> void:
	_test_mode = test_mode
	_rng.seed = 20990140
	_eq_bars.resize(36)
	_eq_bars.fill(0.06)
	_spec_vals.resize(24)
	_spec_vals.fill(0.0)
	_spec_avg.resize(24)
	_spec_avg.fill(0.0)
	_spec_peaks.resize(24)
	_spec_peaks.fill(0.0)
	_spec_peak_hold.resize(24)
	_spec_peak_hold.fill(0.0)
	_load_track_data()
	_load_assets()
	_build_ui()
	_reset_ride()


func _ready() -> void:
	if is_instance_valid(_music_player) and _music_player.stream != null and not _music_player.playing:
		_music_player.volume_db = -48.0 if Music.is_muted() else -3.0
		_music_player.play(0.0)


func _exit_tree() -> void:
	if is_instance_valid(_music_player):
		_music_player.stop()


func _load_track_data() -> void:
	_drum_hits = PackedFloat32Array()
	_beat_times = PackedFloat32Array()
	_raw_events = []
	_energy = []
	_lyrics = []
	if not FileAccess.file_exists(TRACK_DATA_PATH):
		return
	var raw := FileAccess.get_file_as_string(TRACK_DATA_PATH)
	var parsed = JSON.parse_string(raw)
	if not (parsed is Dictionary):
		return
	var data: Dictionary = parsed
	_track_duration = float(data.get("duration", 149.96))
	_track_bpm = float(data.get("bpm", 140.48))
	_beat_phase = float(data.get("beat_phase", 0.0743))
	_beat_sec = 60.0 / maxf(60.0, _track_bpm)
	_energy_step = float(data.get("energy_step", 0.05))
	_transition_start = float(data.get("transition_start", 74.30))
	_transition_end = float(data.get("transition_end", 75.69))
	_outro_start = float(data.get("outro_start", 128.80))
	_play_end = float(data.get("play_end", 144.30))

	var raw_beats: Array = data.get("beat_times", [])
	_beat_times.resize(raw_beats.size())
	for i in range(raw_beats.size()):
		_beat_times[i] = float(raw_beats[i])

	var raw_drums: Array = data.get("drum_hits", [])
	_drum_hits.resize(raw_drums.size())
	for i in range(raw_drums.size()):
		_drum_hits[i] = float(raw_drums[i])

	_raw_events = data.get("events", [])
	_energy = data.get("energy", [])
	_lyrics = data.get("lyrics", [])

	_spec_step = float(data.get("spec_step", 1.0 / 30.0))
	_spec_bands = maxi(8, int(data.get("spec_bands", 24)))
	_spec_frames.clear()
	var raw_spec: Array = data.get("spectrum", [])
	if not raw_spec.is_empty():
		var b64 := "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
		var lut := PackedFloat32Array()
		lut.resize(128)
		lut.fill(0.0)
		for k in range(b64.length()):
			lut[b64.unicode_at(k)] = float(k) / 63.0
		_spec_frames.resize(raw_spec.size())
		for fi in range(raw_spec.size()):
			var s_row := str(raw_spec[fi])
			var arr := PackedFloat32Array()
			arr.resize(_spec_bands)
			var lim := mini(_spec_bands, s_row.length())
			for bi in range(lim):
				var uc := s_row.unicode_at(bi)
				arr[bi] = lut[uc] if uc >= 0 and uc < 128 else 0.0
			_spec_frames[fi] = arr


func _load_assets() -> void:
	# 1. Distant seamless skylines & sleek floor chevrons (assets/moto/)
	var legacy_names: Array[String] = [
		"arc1_boost", "arc2_boost",
		"arc1_skyline", "arc1_bg_silhouettes",
		"arc2_skyline", "arc2_skyline_cutout",
	]
	for n: String in legacy_names:
		var tex := _load_texture(ASSET_DIR + n + ".png")
		if tex != null:
			_textures[n] = tex

	# 2. Curated newdesign sprites: 24-frame motorcycle (plan1) + clean guardrails, lamps & iconic landmarks (plan2/plan3)
	var newdesign_names: Array[String] = [
		# plan1.png — 24 progressive motorcycle frames
		"bike_neutral", "bike_left_1", "bike_left_2", "bike_left_3", "bike_left_drift", "bike_left_recover",
		"bike_neutral_2", "bike_right_1", "bike_right_2", "bike_right_3", "bike_right_drift", "bike_right_recover",
		"bike_land", "bike_jump", "bike_boost", "bike_brake", "bike_victory_both", "bike_victory",
		"bike_left_alt", "bike_left_drift_b", "bike_right_alt", "bike_right_drift_b", "bike_skid", "bike_overdrive",
		# plan2.png — Curated Act 1 roadside & landmarks (rambardes, lampadaires, éolienne, grues, pylônes, silos, portique)
		"a1_far_pylon", "a1_far_crane",
		"a1_mid_turbine_base", "a1_mid_turbine_blades", "a1_mid_silos", "a1_gantry",
		"a1_near_lamp", "a1_near_barrier",
		# plan3.png — Curated Act 2 roadside & landmarks (rambardes néon, lampadaires, tours, antennes, transfo, serveurs, portiques)
		"a2_far_spire", "a2_far_antenna",
		"a2_gantry_1", "a2_gantry_2", "a2_mid_transformer", "a2_mid_server",
		"a2_near_rail", "a2_near_lamp", "a2_near_barrier",
	]
	for n: String in newdesign_names:
		var tex := _load_texture(NEWDESIGN_DIR + n + ".png")
		if tex != null:
			_textures[n] = tex


func _load_texture(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		var loaded := load(path)
		if loaded is Texture2D:
			return loaded as Texture2D
	if FileAccess.file_exists(path):
		var img := Image.new()
		if img.load(path) == OK:
			return ImageTexture.create_from_image(img)
	return null


func _load_music_stream() -> AudioStream:
	if ResourceLoader.exists(MUSIC_PATH):
		var loaded := load(MUSIC_PATH)
		if loaded is AudioStream:
			var s := loaded as AudioStream
			if s is AudioStreamMP3:
				(s as AudioStreamMP3).loop = false
			return s
	if FileAccess.file_exists(MUSIC_PATH):
		var bytes := FileAccess.get_file_as_bytes(MUSIC_PATH)
		if not bytes.is_empty():
			var mp3 := AudioStreamMP3.new()
			mp3.data = bytes
			mp3.loop = false
			return mp3
	return null


# ---------------------------------------------------------------------------
# UI construction
# ---------------------------------------------------------------------------

func _build_ui() -> void:
	UiTheme.clear(self)
	focus_mode = Control.FOCUS_ALL

	# 1. GPU Highway Shader
	_highway_rect = ColorRect.new()
	_highway_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_highway_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_highway_rect.color = Color.WHITE
	if ResourceLoader.exists(SHADER_PATH):
		var sh := load(SHADER_PATH)
		if sh is Shader:
			_highway_mat = ShaderMaterial.new()
			_highway_mat.shader = sh
			_highway_mat.set_shader_parameter("horizon_y", HORIZON_Y)
			_highway_mat.set_shader_parameter("cam_h", CAM_H)
			_highway_mat.set_shader_parameter("hit_y", HIT_Y)
			_highway_mat.set_shader_parameter("road_half_at_hit", ROAD_HALF_AT_HIT)
			_highway_rect.material = _highway_mat
	add_child(_highway_rect)

	# 2. Foreground 2D Layer
	_canvas = MotoCanvas.new()
	_canvas.owner_view = self
	_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_canvas)

	# 3. Minimal HUD
	_hud_layer = Control.new()
	_hud_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hud_layer)

	var top_margin := MarginContainer.new()
	top_margin.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	UiTheme.apply_safe_margins(top_margin, 22, 14, 22, 0)
	top_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.add_child(top_margin)

	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 14)
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_margin.add_child(top_bar)

	var left_col := VBoxContainer.new()
	left_col.add_theme_constant_override("separation", 5)
	left_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(left_col)

	var badge_panel := UiTheme.panel(Color(0.05, 0.05, 0.07, 0.70), UiTheme.AMBER)
	badge_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_col.add_child(badge_panel)

	var badge_row := HBoxContainer.new()
	badge_row.add_theme_constant_override("separation", 12)
	badge_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge_panel.add_child(badge_row)

	_arc_badge_label = UiTheme.overline("ACTE I → II · CHROMES AND BONES", UiTheme.AMBER)
	_arc_badge_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge_row.add_child(_arc_badge_label)

	_time_label = _mono_label("0:00 / 2:30", 11, UiTheme.TEXT_DIM)
	_time_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge_row.add_child(_time_label)

	var prog_bg := ColorRect.new()
	prog_bg.custom_minimum_size = Vector2(290, 4)
	prog_bg.color = Color(0.05, 0.06, 0.09, 0.70)
	prog_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_col.add_child(prog_bg)

	_progress_fill = ColorRect.new()
	_progress_fill.color = UiTheme.AMBER
	_progress_fill.anchor_bottom = 1.0
	_progress_fill.offset_right = 0.0
	_progress_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prog_bg.add_child(_progress_fill)

	var marker := ColorRect.new()
	marker.color = UiTheme.CYAN
	marker.size = Vector2(3, 8)
	marker.position = Vector2(290.0 * (_transition_end / maxf(1.0, _track_duration)) - 1.5, -2.0)
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prog_bg.add_child(marker)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(spacer)

	var score_panel := UiTheme.panel(Color(0.05, 0.05, 0.07, 0.70), UiTheme.LINE)
	score_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(score_panel)

	var score_row := HBoxContainer.new()
	score_row.add_theme_constant_override("separation", 14)
	score_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	score_panel.add_child(score_row)

	_score_label = _mono_label("000000", 16, UiTheme.TEXT)
	_score_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	score_row.add_child(_score_label)

	_combo_label = _mono_label("×1", 15, UiTheme.AMBER)
	_combo_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	score_row.add_child(_combo_label)

	_sync_label = _mono_label("SYNCHRO --%", 12, UiTheme.TEXT_DIM)
	_sync_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	score_row.add_child(_sync_label)

	_speed_label = _mono_label("220 KM/H", 12, UiTheme.CYAN)
	_speed_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	score_row.add_child(_speed_label)

	_skip_button = UiTheme.ghost_button("RETOUR MENU" if _test_mode else "PASSER", 12)
	_skip_button.custom_minimum_size = Vector2(126, 38)
	_skip_button.focus_mode = Control.FOCUS_NONE
	_skip_button.pressed.connect(_on_skip_pressed)
	top_bar.add_child(_skip_button)

	# Bottom subtle controls hint
	var hint_margin := MarginContainer.new()
	hint_margin.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	hint_margin.grow_vertical = Control.GROW_DIRECTION_BEGIN
	UiTheme.apply_safe_margins(hint_margin, 20, 0, 20, 6)
	hint_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.add_child(hint_margin)

	var hint_text := "GLISSER : SWIPES VIOLONCELLE & ESQUIVES   ·   TAPER : SAUTER SNARES & BARRIÈRES" if UiTheme.is_touch() else "← / → (Q/D) ou SOURIS : SWIPES VIOLONCELLE, ARPÈGES & ESQUIVES   ·   ESPACE / ↑ / CLIC DROIT : SAUTER SNARES & BARRIÈRES   ·   ÉCHAP : PASSER"
	var hint_lbl := _mono_label(hint_text, 11, Color(0.95, 0.92, 0.85, 0.68))
	hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_margin.add_child(hint_lbl)

	_music_player = AudioStreamPlayer.new()
	_music_player.name = "MotoMusicPlayer"
	_music_player.stream = _load_music_stream()
	_music_player.finished.connect(_on_music_finished)
	add_child(_music_player)

	_build_musical_sfx()


func _build_musical_sfx() -> void:
	_sfx_pool.clear()
	for i in range(4):
		var p := AudioStreamPlayer.new()
		p.name = "MotoCueSfx%d" % i
		add_child(p)
		_sfx_pool.append(p)
	_sfx_snare_wav = _make_tone_wav(0.055, 880.0, 1760.0, 0.24, true)
	_sfx_flow_wav = _make_tone_wav(0.065, 587.33, 880.0, 0.20, false)
	_sfx_swipe_wav = _make_tone_wav(0.115, 440.0, 659.25, 0.22, false)


func _make_tone_wav(dur_sec: float, f1: float, f2: float, amp: float, with_air: bool) -> AudioStreamWAV:
	var rate := 22050
	var count := maxi(64, int(round(dur_sec * float(rate))))
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var rng_sfx := RandomNumberGenerator.new()
	rng_sfx.seed = int(f1 * 100.0)
	for i in range(count):
		var t := float(i) / float(rate)
		var u := t / maxf(0.001, dur_sec)
		var attack := minf(1.0, t / 0.004)
		var env := attack * exp(-u * 5.2)
		var sig := sin(TAU * f1 * t) * 0.65 + sin(TAU * f2 * t) * 0.35
		if with_air:
			sig = sig * 0.72 + rng_sfx.randf_range(-1.0, 1.0) * 0.28 * exp(-u * 9.0)
		var s := clampi(int(round(sig * env * amp * 32767.0)), -32767, 32767)
		bytes[i * 2] = s & 0xFF
		bytes[i * 2 + 1] = (s >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = bytes
	return wav


func _play_cue_sfx(wav: AudioStreamWAV, pitch: float = 1.0, vol_db: float = -15.5) -> void:
	if wav == null or _sfx_pool.is_empty() or Music.is_muted() or DisplayServer.get_name() == "headless":
		return
	var p := _sfx_pool[_sfx_cursor % _sfx_pool.size()]
	_sfx_cursor += 1
	p.stream = wav
	p.pitch_scale = clampf(pitch, 0.75, 1.55)
	p.volume_db = vol_db
	p.play()


func _reset_ride() -> void:
	if is_instance_valid(_summary_overlay):
		_summary_overlay.queue_free()
		_summary_overlay = null

	_song_time = 0.0
	_song_beat = -_beat_phase / _beat_sec
	_beat_cursor = 0
	_drum_cursor = 0
	_last_bar_idx = -1
	_beat_pulse = 0.0
	_bar_pulse = 0.0
	_sub_bass = 0.0
	_mid_energy = 0.0
	_high_energy = 0.0
	_rms_energy = 0.0
	_hit_flash = 0.0
	_arc_blend = 0.0
	_transition_flash = 0.0
	_outro_monolith_stage = 0
	_sky_scroll = 0.0
	_curve = 0.0
	_target_curve = 0.0
	_cam_roll = 0.0
	_cam_offset_x = 0.0
	_fov_kick = 0.0
	_speed_scale = 1.18
	_kick_flash = 0.0

	_bike_x = 0.0
	_target_bike_x = 0.0
	_bike_vx = 0.0
	_prev_bike_vx = 0.0
	_bike_lean = 0.0
	_bike_lean_level = 0
	_bike_rotation = 0.0
	_drift_vfx_cd = 0.0
	_mouse_dragging = false
	_steer_hold = 0.0
	_last_steer_sign = 0.0
	_drift_timer = 0.0
	_drift_dir = 0
	_boost_timer = 0.0
	_hyper_timer = 0.0
	_brake_timer = 0.0
	_jump_timer = 0.0
	_jump_duration = 0.42
	_jump_buffer_timer = 0.0
	_snare_hop = false
	_super_jump = false
	_last_snare_clear_t = -9.0
	_snare_chain_count = 0
	_land_timer = 0.0
	_shake = 0.0
	_invuln_timer = 0.0
	_overdrive = 0.0
	_riding_slide = false
	_slide_vis_blend = 0.0
	_speed_kmh = 220.0
	_spec_vals.fill(0.0)
	_spec_avg.fill(0.0)
	_spec_peaks.fill(0.0)
	_spec_peak_hold.fill(0.0)
	_eq_bars.fill(0.06)

	_score = 0
	_combo = 0
	_max_combo = 0
	_gates_hit = 0
	_barriers_cleared = 0
	_slides_cleared = 0
	_orbs_hit = 0
	_obstacles_cleared = 0
	_near_misses = 0
	_ramps_hit = 0
	_resolved_elements = 0
	_validated_elements = 0
	_ended = false
	_done_emitted = false

	_item_cursor = 0
	_gantry_cursor = 0
	_far_cursor = 0
	_mid_cursor = 0
	_near_cursor = 0

	_trail_history.clear()
	_particles.clear()
	_rings.clear()
	_blast_rings.clear()
	_wave_pulses.clear()
	_init_ambient_motes()

	_arc_badge_label.text = "ACTE I → II · CHROMES AND BONES"
	_arc_badge_label.add_theme_color_override("font_color", UiTheme.AMBER)
	_progress_fill.color = UiTheme.AMBER
	if is_instance_valid(_sync_label):
		_sync_label.text = "SYNCHRO --%"
		_sync_label.add_theme_color_override("font_color", UiTheme.TEXT_DIM)

	_build_world_from_waveform()

	Music.stop(0.25)
	if is_instance_valid(_music_player) and _music_player.stream != null:
		_music_player.volume_db = -48.0 if Music.is_muted() else -3.0
		if _music_player.is_inside_tree():
			_music_player.play(0.0)


func _init_ambient_motes() -> void:
	_ambient_motes.clear()
	for i in range(42):
		_ambient_motes.append({
			"u": _rng.randf(),
			"v": _rng.randf(),
			"speed": _rng.randf_range(0.18, 0.65),
			"size": _rng.randf_range(1.6, 4.2),
			"phase": _rng.randf_range(0.0, TAU),
		})


# ---------------------------------------------------------------------------
# World Builder — Dense, Rich Environment + Real Waveform Events
# ---------------------------------------------------------------------------

func _build_world_from_waveform() -> void:
	_track_items.clear()
	_gantries.clear()
	_far_props.clear()
	_mid_props.clear()
	_near_props.clear()

	# 1. Load every real waveform event directly & compute exact fixed totals for prorata sync
	_gates_total = 0
	_barriers_total = 0
	_slides_total = 0
	_orbs_total = 0
	_obstacles_total = 0
	_ramps_total = 0
	for ev in _raw_events:
		var d: Dictionary = (ev as Dictionary).duplicate()
		d["resolved"] = false
		d["ticks"] = 0
		d["pre_jumped"] = false
		match str(d.get("kind", "")):
			"gate": _gates_total += 1
			"barrier": _barriers_total += 1
			"slide": _slides_total += 1
			"orb": _orbs_total += 1
			"ramp": _ramps_total += 1
			"hazard_wall", "split_gate", "sweep_drone", "emp_zone": _obstacles_total += 1
		_track_items.append(d)
	_track_total_elements = _track_items.size()

	# 2. Breathable overhead gantries every 16 beats + Firewall Portal at Act 1 -> Act 2 transition
	var a2_gantries := ["a2_gantry_1", "a2_gantry_2"]
	var t_g := _beat_phase + 16.0 * _beat_sec
	var g_idx := 0
	while t_g < _track_duration - 4.0:
		if absf(t_g - _transition_end) >= 3.0:
			var is_a2 := t_g >= _transition_end
			var sp: String = a2_gantries[g_idx % a2_gantries.size()] if is_a2 else "a1_gantry"
			_gantries.append({ "t": t_g, "sprite": sp, "arc2": is_a2, "portal": false })
			g_idx += 1
		t_g += 16.0 * _beat_sec
	_gantries.append({ "t": _transition_end, "sprite": "a2_gantry_2", "arc2": true, "portal": true })
	_gantries.sort_custom(func(a, b): return float(a["t"]) < float(b["t"]))

	# 3A. FAR PARALLAX (~0.18): sparse, iconic horizon silhouettes (pylons/cranes in Act 1, spires/antennas in Act 2)
	var a1_far_pool := ["a1_far_pylon", "a1_far_crane"]
	var a2_far_pool := ["a2_far_spire", "a2_far_antenna"]
	var t_f := _beat_phase + 5.0 * _beat_sec
	var f_idx := 0
	while t_f < _track_duration + 8.0:
		var is_a2 := t_f >= _transition_end - 1.5
		var side := -1 if (f_idx % 2 == 0) else 1
		var sp: String = a2_far_pool[f_idx % a2_far_pool.size()] if is_a2 else a1_far_pool[f_idx % a1_far_pool.size()]
		_far_props.append({
			"t": t_f,
			"side": side,
			"sprite": sp,
			"arc2": is_a2,
			"scale": _rng.randf_range(0.95, 1.15),
			"phase": _rng.randf_range(0.0, TAU),
		})
		f_idx += 1
		t_f += 13.0 * _beat_sec

	# 3B. MID PARALLAX (~0.45): breathable curated landmarks (spinning wind turbines & silos / cyber transformers & servers)
	var a1_mid_pool := ["a1_mid_turbine", "a1_mid_silos", "a1_mid_turbine"]
	var a2_mid_pool := ["a2_mid_transformer", "a2_mid_server"]
	var t_m := _beat_phase + 6.0 * _beat_sec
	var m_idx := 0
	while t_m < _track_duration + 4.0:
		var is_a2 := t_m >= _transition_end - 0.8
		var side := 1 if (m_idx % 2 == 0) else -1
		var sp: String = a2_mid_pool[m_idx % a2_mid_pool.size()] if is_a2 else a1_mid_pool[m_idx % a1_mid_pool.size()]
		_mid_props.append({
			"t": t_m,
			"side": side,
			"sprite": sp,
			"arc2": is_a2,
			"scale": _rng.randf_range(0.92, 1.08),
			"phase": _rng.randf_range(0.0, TAU),
		})
		m_idx += 1
		t_m += 9.5 * _beat_sec

	# 3C. NEAR ROADSIDE (~0.95 — clean, cohesive highway framing: rambardes/guardrails + rhythmic streetlamps!)
	var beat_list := _beat_times
	if beat_list.size() >= 4:
		var bi := 2
		while bi < beat_list.size():
			var tb := beat_list[bi]
			var is_a2 := tb >= _transition_end - 0.3
			var is_bar := (bi % 4) == 0
			# Guardrails (rambardes) cleanly framing both sides of the highway every 2 beats
			var rail_sp := "a2_near_rail" if is_a2 else "a1_near_barrier"
			for s_side: int in [-1, 1]:
				_near_props.append({
					"t": tb, "side": s_side, "sprite": rail_sp, "arc2": is_a2,
					"scale": 0.96, "pulse": false, "downbeat": false, "is_rail": true,
				})
			# Clean streetlamps every 4 beats (downbeat!) for warm/cyan rhythmic speed framing
			if is_bar:
				var lamp_sp := "a2_near_lamp" if is_a2 else "a1_near_lamp"
				for s_side: int in [-1, 1]:
					_near_props.append({
						"t": tb + 0.01, "side": s_side, "sprite": lamp_sp, "arc2": is_a2,
						"scale": 0.90, "pulse": true, "downbeat": true, "is_rail": false,
					})
			bi += 2
	else:
		var t_n := _beat_phase + 2.0 * _beat_sec
		var n_idx := 0
		while t_n < _track_duration + 1.5:
			var is_a2 := t_n >= _transition_end - 0.3
			var rail_sp := "a2_near_rail" if is_a2 else "a1_near_barrier"
			for s_side: int in [-1, 1]:
				_near_props.append({ "t": t_n, "side": s_side, "sprite": rail_sp, "arc2": is_a2, "scale": 0.96, "pulse": false, "downbeat": false, "is_rail": true })
			if (n_idx % 2) == 0:
				var lamp_sp := "a2_near_lamp" if is_a2 else "a1_near_lamp"
				for s_side: int in [-1, 1]:
					_near_props.append({ "t": t_n + 0.01, "side": s_side, "sprite": lamp_sp, "arc2": is_a2, "scale": 0.90, "pulse": true, "downbeat": true, "is_rail": false })
			n_idx += 1
			t_n += 2.0 * _beat_sec


func _time_to_beat(t: float) -> float:
	# Piecewise-linear exact beat lookup (0ms drift across the entire 2:30 song!)
	var n := _beat_times.size()
	if n < 2:
		return (t - _beat_phase) / _beat_sec
	if t <= _beat_times[0]:
		return (t - _beat_times[0]) / _beat_sec
	if t >= _beat_times[n - 1]:
		return float(n - 1) + (t - _beat_times[n - 1]) / _beat_sec
	while _beat_cursor > 0 and _beat_times[_beat_cursor] > t:
		_beat_cursor -= 1
	while _beat_cursor < n - 2 and _beat_times[_beat_cursor + 1] <= t:
		_beat_cursor += 1
	var t0 := _beat_times[_beat_cursor]
	var t1 := _beat_times[_beat_cursor + 1]
	var frac := (t - t0) / maxf(0.05, t1 - t0)
	return float(_beat_cursor) + clampf(frac, 0.0, 1.0)


func _sample_energy(t: float) -> void:
	var e := _sample_energy_at(t)
	_sub_bass = e.x
	_mid_energy = e.y
	_high_energy = e.z
	_rms_energy = e.w


func _sample_energy_at(t: float) -> Vector4:
	# Smoothly samples the real pre-analyzed 20Hz audio spectrum [sub, mid, high, rms] at ANY song timestamp!
	var n := _energy.size()
	if n == 0:
		return Vector4(0.25, 0.35, 0.25, 0.30)
	var f_idx := clampf(t / maxf(0.01, _energy_step), 0.0, float(n - 1))
	var i1 := int(floor(f_idx))
	var i2 := mini(i1 + 1, n - 1)
	var frac := f_idx - float(i1)
	# Smoothstep-blended 3-tap kernel for silky, non-jagged acoustic inflections
	var i0 := maxi(0, i1 - 1)
	var i3 := mini(n - 1, i2 + 1)
	var e0: Array = _energy[i0]
	var e1: Array = _energy[i1]
	var e2: Array = _energy[i2]
	var e3: Array = _energy[i3]
	var s := frac * frac * (3.0 - 2.0 * frac)
	var sub := lerpf(float(e1[0]) * 0.7 + float(e0[0]) * 0.3, float(e2[0]) * 0.7 + float(e3[0]) * 0.3, s)
	var mid := lerpf(float(e1[1]) * 0.7 + float(e0[1]) * 0.3, float(e2[1]) * 0.7 + float(e3[1]) * 0.3, s)
	var hi := lerpf(float(e1[2]) * 0.7 + float(e0[2]) * 0.3, float(e2[2]) * 0.7 + float(e3[2]) * 0.3, s)
	var rms := lerpf(float(e1[3]) * 0.7 + float(e0[3]) * 0.3, float(e2[3]) * 0.7 + float(e3[3]) * 0.3, s)
	return Vector4(sub, mid, hi, rms)


func _slide_x_at(item: Dictionary, t: float) -> float:
	# Multi-point C1-continuous Catmull-Rom spline across [-0.82..+0.82] (liquid smooth!)
	var t0 := float(item["t"])
	var t1 := maxf(t0 + 0.05, float(item.get("t_end", t0 + 1.0)))
	var u := clampf((t - t0) / (t1 - t0), 0.0, 1.0)
	if item.has("pts"):
		var pts: Array = item["pts"]
		var n := pts.size()
		if n >= 2:
			if u <= float(pts[0][0]):
				return float(pts[0][1])
			if u >= float(pts[n - 1][0]):
				return float(pts[n - 1][1])
			for i in range(n - 1):
				var u0 := float(pts[i][0])
				var u1 := float(pts[i + 1][0])
				if u >= u0 and u <= u1:
					var f := clampf((u - u0) / maxf(0.0001, u1 - u0), 0.0, 1.0)
					var p0 := float(pts[maxi(0, i - 1)][1])
					var p1 := float(pts[i][1])
					var p2 := float(pts[i + 1][1])
					var p3 := float(pts[mini(n - 1, i + 2)][1])
					var f2 := f * f
					var f3 := f2 * f
					var val := 0.5 * (
						(2.0 * p1) +
						(-p0 + p2) * f +
						(2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * f2 +
						(-p0 + 3.0 * p1 - 3.0 * p2 + p3) * f3
					)
					return clampf(val, -0.82, 0.82)
	# Fallback Quadratic Bézier
	var x0 := float(item.get("x", 0.0))
	var xm := float(item.get("x_mid", (x0 + float(item.get("x_end", x0))) * 0.5))
	var x1 := float(item.get("x_end", x0))
	var inv := 1.0 - u
	return inv * inv * x0 + 2.0 * inv * u * xm + u * u * x1


func _slide_env_at(item: Dictionary, t: float) -> float:
	# Smoothly samples the per-slide normalized [0.0..1.0] real harmonic cello/lead acoustic inflection!
	if not item.has("env"):
		return clampf(_sample_energy_at(t).y, 0.0, 1.0)
	var env: Array = item["env"]
	var n := env.size()
	if n < 2:
		return 0.5
	var t0 := float(item["t"])
	var t1 := maxf(t0 + 0.05, float(item.get("t_end", t0 + 1.0)))
	var u := clampf((t - t0) / (t1 - t0), 0.0, 1.0)
	var f_idx := u * float(n - 1)
	var i0 := int(floor(f_idx))
	var i1 := mini(i0 + 1, n - 1)
	var frac := f_idx - float(i0)
	var s := frac * frac * (3.0 - 2.0 * frac)
	return lerpf(float(env[i0]), float(env[i1]), s)


func _drone_x_at(item: Dictionary, t: float) -> float:
	var beat_t := _time_to_beat(t)
	var amp := float(item.get("amp", 0.48))
	var ph := float(item.get("phase", 0.0))
	var freq := float(item.get("freq", PI * 0.5))
	return clampf(sin(beat_t * freq + ph) * amp, -0.78, 0.78)


# ---------------------------------------------------------------------------
# Free Analog Input (Continuous Keyboard Hold + Smooth Mouse/Touch Drag!)
# ---------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if _summary_overlay != null:
		if event is InputEventKey and event.pressed and not event.echo:
			var key_ev := event as InputEventKey
			if key_ev.keycode == KEY_ENTER or key_ev.keycode == KEY_SPACE or key_ev.keycode == KEY_ESCAPE:
				_emit_finished()
				accept_event()
		return

	if event is InputEventKey and event.pressed and not event.echo:
		var k := (event as InputEventKey).keycode
		if k == KEY_SPACE or k == KEY_UP or k == KEY_W or k == KEY_Z:
			_trigger_jump()
			accept_event()
		elif k == KEY_ESCAPE:
			_on_skip_pressed()
			accept_event()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			_trigger_jump()
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				if mb.position.y < 82.0:
					return
				_mouse_dragging = true
				_update_mouse_target(mb.position.x)
			else:
				_mouse_dragging = false
	elif event is InputEventMouseMotion and _mouse_dragging:
		_update_mouse_target((event as InputEventMouseMotion).position.x)


func _update_mouse_target(mouse_x: float) -> void:
	var w := size.x if size.x > 1.0 else 1280.0
	var norm := (mouse_x / w - 0.5) / (ROAD_HALF_AT_HIT * ROAD_X_SCALE)
	_mouse_target_x = clampf(norm, -0.94, 0.94)


func _trigger_jump() -> void:
	if _ended:
		return

	# Check if a barrier is right inside the hit/snare window so rapid 1-beat snare chains NEVER drop an input!
	var target_barrier: Dictionary = {}
	var target_dt := 99.0
	var idx := _item_cursor
	while idx < _track_items.size():
		var item := _track_items[idx]
		var dt_hit := float(item["t"]) - _song_time
		if dt_hit > JUMP_WINDOW_BEFORE + 0.08:
			break
		if str(item["kind"]) == "barrier" and not bool(item["resolved"]):
			if dt_hit >= -JUMP_WINDOW_AFTER and dt_hit <= JUMP_WINDOW_BEFORE:
				target_barrier = item
				target_dt = dt_hit
				break
		idx += 1

	var has_barrier := not target_barrier.is_empty()
	var can_air_rebound := has_barrier and (_jump_timer <= _jump_duration * 0.68)

	if _jump_timer > 0.08 and not can_air_rebound:
		# Buffer the tap so it fires cleanly on landing or entering the next snare window
		_jump_buffer_timer = 0.16
		return

	_jump_buffer_timer = 0.0
	_super_jump = false
	var is_rapid_snare := has_barrier and (bool(target_barrier.get("rapid_next", false)) or bool(target_barrier.get("chain", false)))
	_snare_hop = is_rapid_snare or (has_barrier and str(target_barrier.get("subkind", "")) == "snare")
	_jump_duration = 0.31 if is_rapid_snare else (0.37 if _snare_hop else 0.43)
	_jump_timer = _jump_duration
	_land_timer = 0.0

	if has_barrier:
		target_barrier["pre_jumped"] = true
		target_barrier["jump_dt"] = absf(target_dt)
		# DRAMATIC ON-TAKEOFF SYNC: explode feedback & clear INSTANTLY on the exact frame you leap!
		_fov_kick = maxf(_fov_kick, 0.52)
		_resolve_barrier_clear(target_barrier)


func _trigger_super_jump() -> void:
	_super_jump = true
	_snare_hop = false
	_jump_buffer_timer = 0.0
	_jump_duration = 0.70
	_jump_timer = _jump_duration
	_boost_timer = maxf(_boost_timer, 1.25)
	_fov_kick = 1.0
	_hit_flash = 1.0
	# Auto pre-clear any barrier right behind the ramp if present
	var idx := _item_cursor
	while idx < _track_items.size():
		var item := _track_items[idx]
		var dt_hit := float(item["t"]) - _song_time
		if dt_hit > 0.65:
			break
		if str(item["kind"]) == "barrier" and not bool(item["resolved"]) and dt_hit >= -0.05:
			item["pre_jumped"] = true
		idx += 1


func _on_music_finished() -> void:
	if _done_emitted:
		return
	_ended = true
	_song_time = _track_duration
	if _summary_overlay == null:
		_show_summary_overlay()


func _resolve_barrier_clear(item: Dictionary) -> void:
	if bool(item["resolved"]):
		return
	item["resolved"] = true
	_barriers_cleared += 1
	_validated_elements += 1
	_resolved_elements += 1
	_boost_timer = maxf(_boost_timer, 0.78)
	_hit_flash = 1.0
	var subkind := str(item.get("subkind", "slam"))
	var lbl_raw := str(item.get("label", "SAUT"))
	var word_txt := str(item.get("word", ""))
	var is_word_wall := subkind == "word_wall" or not word_txt.is_empty()
	var is_fw := subkind == "firewall" or lbl_raw == "FIREWALL"
	var is_snare := subkind == "snare"
	var jump_dt := float(item.get("jump_dt", absf(float(item["t"]) - _song_time)))
	var is_perfect := jump_dt <= PERFECT_TIMING_SEC
	var col := Color("ff47d1") if (is_snare and bool(item["arc2"])) else (Color("ff9f43") if is_snare else (UiTheme.CYAN if bool(item["arc2"]) else UiTheme.GOLD))
	var txt := "SAUT PARFAIT !"
	var pts := 300
	if is_word_wall:
		col = Color("ff3b6b") if word_txt == "BONES" else (UiTheme.CYAN if bool(item["arc2"]) else UiTheme.GOLD)
		txt = word_txt + (" PARFAIT !" if is_perfect else " !")
		pts = 380 + (50 if is_perfect else 0)
	elif is_fw:
		txt = "FIREWALL FRANCHI !"
		pts = 380
		col = UiTheme.CYAN
	elif is_snare:
		if _song_time - _last_snare_clear_t <= 1.25:
			_snare_chain_count += 1
		else:
			_snare_chain_count = 1
		_last_snare_clear_t = _song_time
		if _snare_chain_count >= 2:
			txt = ("SNARE ×%d PARFAIT !" if is_perfect else "SNARE ×%d !") % _snare_chain_count
			pts = 280 + mini(5, _snare_chain_count) * 40 + (50 if is_perfect else 0)
		elif lbl_raw != "SNARE" and lbl_raw != "":
			txt = lbl_raw + (" PARFAIT !" if is_perfect else " !")
			pts = 300 + (50 if is_perfect else 0)
		else:
			txt = "SNARE PARFAIT !" if is_perfect else "SNARE SAUT !"
			pts = 280 + (50 if is_perfect else 0)
	elif lbl_raw == "MONOLITH" or lbl_raw == "FINALE" or lbl_raw == "CLIMAX" or lbl_raw == "CHORUS" or lbl_raw == "BONES":
		txt = lbl_raw + " PARFAIT !"
		pts = 360
	item["cleared"] = true
	_add_combo_score(pts)
	var snare_pitch := 1.0 + float(mini(5, _snare_chain_count)) * 0.045 if is_snare else (1.12 if is_word_wall else 0.92)
	_play_cue_sfx(_sfx_snare_wav, snare_pitch, -14.0 if is_word_wall else (-14.5 if is_snare else -13.5))
	_spawn_wave(1.65 if is_word_wall else (1.55 if not is_snare else 1.32), col)
	_spawn_ring(col)
	if is_word_wall or not is_snare or _snare_chain_count >= 3 or is_perfect:
		_spawn_blast_ring(col)
	_spawn_sparks(16 if is_word_wall else (12 if not is_snare else 10), col)


# ---------------------------------------------------------------------------
# Main Loop — Analog Physics + Exact Audio Clock
# ---------------------------------------------------------------------------

func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)

	# 1. Zero-lag sample-accurate audio clock (advance by dt, then phase-lock to exact DAC output!)
	if is_instance_valid(_music_player) and _music_player.playing and DisplayServer.get_name() != "headless":
		var raw_pos := _music_player.get_playback_position()
		if raw_pos > 0.001:
			var exact_t := maxf(0.0, raw_pos + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency())
			_song_time += dt
			var drift := exact_t - _song_time
			if absf(drift) > 0.045:
				_song_time = exact_t
			else:
				_song_time += drift * minf(1.0, dt * 12.0)
		else:
			_song_time += dt
	else:
		_song_time += dt

	if is_instance_valid(_music_player):
		_music_player.volume_db = -48.0 if Music.is_muted() else -3.0

	_song_beat = _time_to_beat(_song_time)
	_sample_energy(_song_time)

	# Pulse on every REAL detected drum hit!
	while _drum_cursor < _drum_hits.size() and _drum_hits[_drum_cursor] < _song_time - 0.12:
		_drum_cursor += 1
	if _drum_cursor < _drum_hits.size() and _drum_hits[_drum_cursor] <= _song_time + 0.012:
		_drum_cursor += 1
		_beat_pulse = 1.0
		_on_real_drum_hit()

	var bar_idx := int(floor(_song_beat * 0.25))
	if bar_idx > _last_bar_idx and _song_time >= 7.2:
		_last_bar_idx = bar_idx
		_bar_pulse = 1.0

	_beat_pulse = maxf(0.0, _beat_pulse - dt * 5.6)
	_bar_pulse = maxf(0.0, _bar_pulse - dt * 2.8)
	_kick_flash = maxf(0.0, _kick_flash - dt * 4.2)
	_hit_flash = maxf(0.0, _hit_flash - dt * 3.8)
	_fov_kick = maxf(0.0, _fov_kick - dt * 2.8)

	# 2. Arc 1 -> Arc 2 Firewall Drop (74.30s -> 75.76s)
	if _song_time >= _transition_start:
		var prev_blend := _arc_blend
		_arc_blend = clampf((_song_time - _transition_start) / maxf(0.1, _transition_end - _transition_start), 0.0, 1.0)
		if prev_blend < 0.02 and _arc_blend >= 0.02:
			_hyper_timer = 3.6
		if prev_blend < 1.0 and _arc_blend >= 1.0:
			_transition_flash = 1.0
			_spawn_wave(1.75, UiTheme.CYAN)
			_spawn_blast_ring(UiTheme.CYAN)
			_arc_badge_label.text = "ACTE I → II · APPROCHE DES TOURS"
			_arc_badge_label.add_theme_color_override("font_color", UiTheme.CYAN)
			_progress_fill.color = UiTheme.CYAN
	_transition_flash = maxf(0.0, _transition_flash - dt * 2.4)

	# 2b. Final "CHROMES AND BONES..." monolith harmonic pulses (zero camera shake!)
	if _outro_monolith_stage == 0 and _song_time >= 128.92:
		_outro_monolith_stage = 1
		_spawn_wave(1.55, UiTheme.CYAN)
	elif _outro_monolith_stage == 1 and _song_time >= 129.72:
		_outro_monolith_stage = 2
		_spawn_wave(1.75, Color("f23de4"))

	# 3. SPRING-LERP DAMPED LATERAL STEERING + PROGRESSIVE SPEED SCALING!
	var target_spd_scale := _compute_target_speed_scale(_song_time)
	_speed_scale = lerpf(_speed_scale, target_spd_scale, minf(1.0, dt * 1.8))

	_update_road_curve()
	_curve = lerpf(_curve, _target_curve, minf(1.0, dt * 2.1))
	_sky_scroll += dt * (_curve * (78.0 + _rms_energy * 50.0) + _bike_vx * 24.0)

	var steer_input := 0.0
	if not _ended:
		if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_Q):
			steer_input -= 1.0
		if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D):
			steer_input += 1.0

		var prev_x := _bike_x
		if absf(steer_input) > 0.01:
			_mouse_dragging = false
			if steer_input * _last_steer_sign < 0.0:
				_steer_hold = 0.0
				_target_bike_x = lerpf(_target_bike_x, _bike_x, 0.65)
			_last_steer_sign = steer_input
			_steer_hold = minf(1.0, _steer_hold + dt / 0.16)
			var tap_curve := lerpf(0.58, 1.16, _steer_hold * _steer_hold * (3.0 - 2.0 * _steer_hold))
			_target_bike_x = clampf(_target_bike_x + steer_input * STEER_KEY_SPEED * tap_curve * dt, -0.94, 0.94)
		elif _mouse_dragging:
			_steer_hold = 0.0
			_last_steer_sign = 0.0
			_target_bike_x = clampf(_mouse_target_x, -0.94, 0.94)
		else:
			_steer_hold = maxf(0.0, _steer_hold - dt * 6.0)
			_last_steer_sign = 0.0
			_target_bike_x = lerpf(_target_bike_x, _bike_x, 1.0 - exp(-9.0 * dt))

		_bike_x += (_target_bike_x - _bike_x) * (1.0 - exp(-SPRING_LAMBDA * dt))
		_bike_vx = (_bike_x - prev_x) / maxf(0.0001, dt)

		if _bike_x < -0.94:
			_bike_x = -0.94
			_target_bike_x = maxf(_target_bike_x, -0.94)
			_bike_vx = maxf(0.0, _bike_vx)
		elif _bike_x > 0.94:
			_bike_x = 0.94
			_target_bike_x = minf(_target_bike_x, 0.94)
			_bike_vx = minf(0.0, _bike_vx)
	else:
		var prev_x := _bike_x
		_bike_x = lerpf(_bike_x, 0.0, 1.0 - exp(-3.5 * dt))
		_bike_vx = (_bike_x - prev_x) / maxf(0.0001, dt)

	# Weighted smooth continuous lean [-1..+1] (glides cleanly through lean angles, zero nervousness!)
	var target_lean := clampf(_bike_vx / (STEER_MAX_VEL * 0.85) + _curve * 0.06, -1.0, 1.0)
	_bike_lean = lerpf(_bike_lean, target_lean, 1.0 - exp(-11.0 * dt))

	# Clean discrete lean tier [-4..+4] with gentle hysteresis (zero oscillation!)
	var abs_l := absf(_bike_lean)
	var sign_l := -1 if _bike_lean < 0.0 else (1 if _bike_lean > 0.0 else 0)
	var cur_abs := absi(_bike_lean_level)
	var cur_sign := signi(_bike_lean_level)
	var new_abs := cur_abs
	if sign_l != cur_sign and abs_l > 0.12:
		cur_abs = 0
		new_abs = 0
	if new_abs == 0 and abs_l > 0.14:
		new_abs = 1
	elif new_abs == 1:
		if abs_l > 0.38: new_abs = 2
		elif abs_l < 0.09: new_abs = 0
	elif new_abs == 2:
		if abs_l > 0.64: new_abs = 3
		elif abs_l < 0.30: new_abs = 1
	elif new_abs == 3:
		if abs_l > 0.88: new_abs = 4
		elif abs_l < 0.54: new_abs = 2
	elif new_abs == 4:
		if abs_l < 0.78: new_abs = 3
	_bike_lean_level = sign_l * new_abs if new_abs > 0 else 0

	# RESIDUAL TILT COMPENSATION: smoothly bridges the exact visual angle between consecutive sprites!
	# Each sprite already has a built-in artistic lean; adding only the smooth delta keeps the total
	# visual angle 100% continuous at 60 FPS with ZERO ghosting and ZERO frame-snapping!
	var sprite_center_lean := 0.0
	match absi(_bike_lean_level):
		1: sprite_center_lean = 0.26 * float(signi(_bike_lean_level))
		2: sprite_center_lean = 0.51 * float(signi(_bike_lean_level))
		3: sprite_center_lean = 0.76 * float(signi(_bike_lean_level))
		4: sprite_center_lean = 0.94 * float(signi(_bike_lean_level))
	var residual := _bike_lean - sprite_center_lean
	_bike_rotation = clampf(residual * 0.24, -0.09, 0.09)

	# Subtle horizon & vanishing point counter-offset opposite the turn (locked to highway shader!)
	var target_cam_off := clampf(-_bike_lean * 0.036, -0.050, 0.050)
	_cam_offset_x = lerpf(_cam_offset_x, target_cam_off, 1.0 - exp(-6.5 * dt))

	# Clean compact rear-tire sparks during hard drift (zero PNG stickers!)
	_drift_vfx_cd = maxf(0.0, _drift_vfx_cd - dt)
	if (absf(_bike_vx) > 1.75 or absf(_bike_lean) > 0.76) and _jump_timer <= 0.02 and not _ended:
		_drift_dir = 1 if _bike_lean > 0.0 else -1
		if _drift_vfx_cd <= 0.0:
			_drift_vfx_cd = 0.075
			_spawn_sparks(2, Color("ff8c38") if _drift_dir > 0 else UiTheme.CYAN)

	# Sweet-spot motorcycle camera banking: clearly felt vibe when turning, tempered during rapid slides!
	var lean_bank := -_bike_lean * (0.018 if _riding_slide else 0.027)
	var target_roll := clampf(-_curve * 0.028 + lean_bank, -0.046, 0.046)
	_cam_roll = lerpf(_cam_roll, target_roll, minf(1.0, dt * 6.0))

	_drift_timer = maxf(0.0, _drift_timer - dt)
	_boost_timer = maxf(0.0, _boost_timer - dt)
	_hyper_timer = maxf(0.0, _hyper_timer - dt)
	_brake_timer = maxf(0.0, _brake_timer - dt)
	_invuln_timer = maxf(0.0, _invuln_timer - dt)
	_land_timer = maxf(0.0, _land_timer - dt)
	_shake = maxf(0.0, _shake - dt * 32.0)
	_overdrive = clampf(lerpf(_overdrive, float(mini(_combo, 18)) / 18.0, dt * 4.0), 0.0, 1.0)

	if _jump_timer > 0.0:
		_jump_timer -= dt
		if _jump_timer <= 0.0:
			_jump_timer = 0.0
			_snare_hop = false
			_land_timer = 0.22
			_spawn_sparks(8, Color("ffaa44") if _arc_blend < 0.5 else UiTheme.CYAN)

	# Consume buffered jump input the instant landing or snare rebound opens!
	if _jump_buffer_timer > 0.0:
		_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - dt)
		if _jump_timer <= 0.08 and not _ended:
			_trigger_jump()

	# Record Akira/Tron tire light ribbon history!
	_trail_history.push_front({ "x": _bike_x, "t": _song_time, "boost": _boost_timer > 0.0 or _riding_slide or _overdrive > 0.5 })
	while _trail_history.size() > 26:
		_trail_history.pop_back()

	_advance_cursors_and_collisions(dt)
	_update_fx(dt)

	# Smooth WMP-XP visualizer surge ON the instant you ride a slide, silky dissolve when leaving!
	if _riding_slide:
		_slide_vis_blend = minf(1.0, _slide_vis_blend + dt * 9.5)
	else:
		_slide_vis_blend = maxf(0.0, _slide_vis_blend - dt * 4.0)

	# REAL 24-band FFT audio spectrum + Windows Media Player XP ballistics & peak-hold caps!
	_update_real_spectrum(dt)

	# Push live uniforms to GPU highway shader
	var boost_uniform := clampf(_boost_timer * 0.6 + _hyper_timer * 0.8 + _fov_kick * 0.75 + _overdrive * 0.42, 0.0, 1.25)
	if _highway_mat != null:
		_highway_mat.set_shader_parameter("song_beat", _song_beat)
		_highway_mat.set_shader_parameter("beat_pulse", clampf(_beat_pulse, 0.0, 1.0))
		_highway_mat.set_shader_parameter("bar_pulse", _bar_pulse)
		_highway_mat.set_shader_parameter("sub_bass", clampf(_sub_bass, 0.0, 1.0))
		_highway_mat.set_shader_parameter("high_energy", clampf(_high_energy, 0.0, 1.0))
		_highway_mat.set_shader_parameter("hit_flash", _hit_flash)
		_highway_mat.set_shader_parameter("arc_blend", _arc_blend)
		_highway_mat.set_shader_parameter("curve", _curve)
		_highway_mat.set_shader_parameter("cam_roll", _cam_roll)
		_highway_mat.set_shader_parameter("cam_offset_x", _cam_offset_x)
		_highway_mat.set_shader_parameter("bike_x", _bike_x)
		_highway_mat.set_shader_parameter("boost_amount", boost_uniform)
		_highway_mat.set_shader_parameter("speed_scale", _speed_scale)

	# HUD refresh + live AAA Speedometer (KM/H)
	var target_spd := 215.0 + _arc_blend * 42.0 + _overdrive * 48.0 + _rms_energy * 22.0
	if _boost_timer > 0.0 or _riding_slide:
		target_spd += 34.0
	if _hyper_timer > 0.0 or _super_jump:
		target_spd += 45.0
	if _brake_timer > 0.0:
		target_spd -= 78.0
	if _ended:
		target_spd = 140.0
	_speed_kmh = lerpf(_speed_kmh, clampf(target_spd, 120.0, 385.0), minf(1.0, dt * 6.5))

	var clamped_t := clampf(_song_time, 0.0, _track_duration)
	_update_section_badge(clamped_t)
	_progress_fill.offset_right = 290.0 * clampf(clamped_t / maxf(1.0, _track_duration), 0.0, 1.0)
	_time_label.text = "%d:%02d / %d:%02d" % [int(clamped_t) / 60, int(clamped_t) % 60, int(_track_duration) / 60, int(_track_duration) % 60]
	_score_label.text = "%06d" % _score
	_combo_label.text = "×%d" % maxi(1, _combo)
	_combo_label.add_theme_color_override("font_color", UiTheme.CYAN if _combo >= 8 else (UiTheme.GOLD if _combo >= 4 else UiTheme.AMBER))
	if _resolved_elements > 0:
		var pct := compute_sync_pct(_validated_elements, _resolved_elements)
		_sync_label.text = "SYNCHRO %d%%" % pct
		_sync_label.add_theme_color_override("font_color", UiTheme.CYAN if pct >= 75 else UiTheme.TEXT_DIM)
	if is_instance_valid(_speed_label):
		_speed_label.text = "%d KM/H" % int(round(_speed_kmh))
		_speed_label.add_theme_color_override("font_color", Color("ff47d1") if _speed_kmh >= 315.0 else (UiTheme.CYAN if _arc_blend > 0.5 else UiTheme.GOLD))

	if not _ended and _song_time >= maxf(_play_end + 0.35, _track_duration - 5.2):
		_ended = true

	if _ended and _song_time >= _track_duration - 0.5 and _summary_overlay == null:
		_show_summary_overlay()

	if is_instance_valid(_canvas):
		_canvas.queue_redraw()


func _update_section_badge(t: float) -> void:
	if not is_instance_valid(_arc_badge_label):
		return
	var txt := "ACTE I → II · CHROMES AND BONES"
	if t >= 140.4:
		txt = "ACTE II · VIOLONCELLE FINAL"
	elif t >= 131.5:
		txt = "ACTE II · OUTRO · CODE"
	elif t >= 128.5:
		txt = "ACTE II · MONOLITHE"
	elif t >= 116.5:
		txt = "ACTE II · CLIMAX · SNARES"
	elif t >= 104.5:
		txt = "ACTE II · RIFF INDUSTRIEL"
	elif t >= 89.2:
		txt = "ACTE II · TUNNEL ARPÈGE"
	elif t >= _transition_end:
		txt = "ACTE II · DROP MÉTROPOLE"
	elif t >= 63.3:
		txt = "ACTE I · PONT VIOLONCELLE"
	elif t >= 48.0:
		txt = "ACTE I · REFRAIN · GROOVE"
	elif t >= 30.8:
		txt = "ACTE I · COUPLET"
	elif t >= 24.3:
		txt = "ACTE I · MONTÉE BASSE"
	elif t >= 11.4:
		txt = "ACTE I · SOLO VIOLONCELLE"
	elif t >= 7.2:
		txt = "ACTE I · ARPÈGE"
	if _arc_badge_label.text != txt:
		_arc_badge_label.text = txt


func _on_real_drum_hit() -> void:
	if _ended:
		return
	_kick_flash = 1.0


func _sample_spectrum_band(t: float, band: int) -> float:
	var n := _spec_frames.size()
	if n == 0:
		return clampf(_mid_energy, 0.0, 1.0)
	var f_idx := clampf(t / maxf(0.01, _spec_step), 0.0, float(n - 1))
	var i0 := int(floor(f_idx))
	var i1 := mini(i0 + 1, n - 1)
	var frac := f_idx - float(i0)
	var b := clampi(band, 0, _spec_bands - 1)
	return lerpf(_spec_frames[i0][b], _spec_frames[i1][b], frac)


func _update_real_spectrum(dt: float) -> void:
	# Authentic Windows Media Player XP spectrum ballistics with high-contrast musical inflection boost:
	# compares live 24-band FFT energy against each band's local envelope so every note, cello swell & hit pops dramatically!
	var n := _spec_frames.size()
	if n > 0:
		var f_idx := clampf(_song_time / maxf(0.01, _spec_step), 0.0, float(n - 1))
		var i0 := int(floor(f_idx))
		var i1 := mini(i0 + 1, n - 1)
		var frac := f_idx - float(i0)
		var f0: PackedFloat32Array = _spec_frames[i0]
		var f1: PackedFloat32Array = _spec_frames[i1]
		for b in range(_spec_bands):
			var raw := lerpf(f0[b], f1[b], frac)
			var avg := lerpf(_spec_avg[b], raw, 1.0 - exp(-2.8 * dt))
			_spec_avg[b] = avg
			var punch := maxf(0.0, raw - avg * 0.78) * 3.1
			var target := clampf(pow(raw, 1.40) * 0.62 + punch, 0.02, 1.30)
			var cur := _spec_vals[b]
			var k := 62.0 if target > cur else 13.5
			cur = lerpf(cur, target, 1.0 - exp(-k * dt))
			_spec_vals[b] = cur
			if cur >= _spec_peaks[b]:
				_spec_peaks[b] = cur
				_spec_peak_hold[b] = 0.17
			elif _spec_peak_hold[b] > 0.0:
				_spec_peak_hold[b] = maxf(0.0, _spec_peak_hold[b] - dt)
			else:
				_spec_peaks[b] = maxf(cur, _spec_peaks[b] - dt * 0.62)

	# Drive the 36-bar symmetric horizon equalizer directly from the REAL 24 FFT bands
	var eq_n := _eq_bars.size()
	var half_eq := float(eq_n - 1) * 0.5
	for i in range(eq_n):
		var norm_pos := absf(float(i) - half_eq) / maxf(1.0, half_eq)
		var fb := norm_pos * float(_spec_bands - 1)
		var b0 := int(floor(fb))
		var b1 := mini(b0 + 1, _spec_bands - 1)
		var bval := lerpf(_spec_vals[b0], _spec_vals[b1], fb - float(b0))
		_eq_bars[i] = clampf(bval * 1.18, 0.03, 1.35)


func _compute_target_speed_scale(t: float) -> float:
	# Progressive escalating highway speed matching the 5-tier musical intensity!
	if t >= 131.5:
		return lerpf(1.48, 1.22, clampf((t - 131.5) / 12.5, 0.0, 1.0))
	if t >= 116.5:
		return 1.98  # Tier 5 Climax: maximum adrenaline!
	if t >= 104.5:
		return 1.88  # Tier 5 Heavy Industrial Riff
	if t >= 89.2:
		return 1.76  # Tier 4 Hyper Arpeggio Tunnel
	if t >= _transition_end:
		return 1.66  # Tier 4 Arc 2 Drop
	if t >= 63.3:
		return 1.54  # Tier 3 Bridge & CHROMES AND BONES build
	if t >= 46.0:
		return 1.44  # Tier 2 Chorus 1 Groove
	if t >= 24.3:
		return 1.32  # Tier 1b Industrial Build & Verse
	return 1.22      # Tier 1a Intro Arpeggio & Solo Cello


func _update_road_curve() -> void:
	if _song_time < 7.2 or _song_time >= _outro_start:
		_target_curve = 0.0
		return
	var idx := _item_cursor
	while idx < _track_items.size():
		var it := _track_items[idx]
		if float(it["t"]) > _song_time + 0.6:
			break
		if str(it["kind"]) == "slide":
			var t0 := float(it["t"])
			var t1 := float(it.get("t_end", t0 + 1.0))
			if _song_time >= t0 - 0.35 and _song_time <= t1 + 0.25:
				# On long sweeping cello solos (> 1.8s), apply a very gentle, non-nauseating banking arc;
				# on quick zigzags (< 1.8s), keep the road steady so carving feels crisp!
				if (t1 - t0) > 1.8:
					var overall_dir := signf(float(it.get("x_end", 0.0)) - float(it.get("x", 0.0)))
					_target_curve = overall_dir * 0.16
				else:
					_target_curve = 0.0
				return
		idx += 1

	# Keep road crisp & straight during the Firewall drop and the rapid Snare Volleys!
	if (_song_time >= 71.0 and _song_time < _transition_end + 1.2) or (_song_time >= 121.6 and _song_time <= 129.0) or (_song_time >= 108.0 and _song_time <= 110.3):
		_target_curve = 0.0
		return
	# Sweeping, sporty highway bends with tempered amplitude
	var phrase := int(floor(_song_beat / 8.0))
	var pattern := [0.0, 0.38, -0.34, 0.0, -0.44, 0.40, 0.0, 0.46, -0.42, 0.34, -0.36, 0.0]
	_target_curve = float(pattern[phrase % pattern.size()])


func _advance_cursors_and_collisions(dt: float) -> void:
	while _far_cursor < _far_props.size() and float(_far_props[_far_cursor]["t"]) < _song_time - 2.2:
		_far_cursor += 1
	while _mid_cursor < _mid_props.size() and float(_mid_props[_mid_cursor]["t"]) < _song_time - 1.1:
		_mid_cursor += 1
	while _near_cursor < _near_props.size() and float(_near_props[_near_cursor]["t"]) < _song_time - 0.35:
		_near_cursor += 1
	while _gantry_cursor < _gantries.size() and float(_gantries[_gantry_cursor]["t"]) < _song_time - 0.30:
		_gantry_cursor += 1
	while _item_cursor < _track_items.size():
		var head := _track_items[_item_cursor]
		var visual_end := float(head.get("overpass_t", head.get("t_end", head["t"])))
		if bool(head["resolved"]) and visual_end < _song_time - 0.22:
			_item_cursor += 1
		else:
			break

	_riding_slide = false
	var is_airborne := _jump_timer > 0.04
	var idx := _item_cursor
	while idx < _track_items.size():
		var item := _track_items[idx]
		var t_start := float(item["t"])
		var dt_hit := t_start - _song_time
		if dt_hit > 0.35:
			break
		if bool(item["resolved"]):
			idx += 1
			continue

		var kind := str(item["kind"])
		var col := UiTheme.CYAN if bool(item["arc2"]) else UiTheme.AMBER

		if kind == "barrier":
			if dt_hit <= 0.03 and dt_hit >= -JUMP_WINDOW_AFTER and (is_airborne or bool(item.get("pre_jumped", false))):
				_resolve_barrier_clear(item)
			elif dt_hit < -JUMP_WINDOW_AFTER:
				item["resolved"] = true
				_resolved_elements += 1
				_snare_chain_count = 0
				if _invuln_timer <= 0.0:
					_combo = 0
					_brake_timer = 0.30 if str(item.get("subkind", "")) == "snare" else 0.34
					_invuln_timer = 0.55 if str(item.get("subkind", "")) == "snare" else 0.65
					_spawn_ring(UiTheme.RED)
					_spawn_sparks(10, UiTheme.RED)

		elif kind == "gate":
			if dt_hit <= 0.04 and dt_hit >= -0.12:
				var gx := float(item.get("x", 0.0))
				if absf(_bike_x - gx) < 0.26:
					item["resolved"] = true
					_gates_hit += 1
					_validated_elements += 1
					_resolved_elements += 1
					_boost_timer = maxf(_boost_timer, 0.62)
					_hit_flash = 1.0
					var is_snare := str(item.get("drum", "kick")) == "snare"
					var hit_col := Color("ff47d1") if (is_snare and bool(item["arc2"])) else (Color("ff9f43") if is_snare else col)
					var carving := absf(_bike_lean) > 0.50
					_add_combo_score(240 if carving else 180)
					var pent := [1.0, 1.122, 1.189, 1.335, 1.498]
					_play_cue_sfx(_sfx_flow_wav, float(pent[_combo % pent.size()]) * 0.85, -16.0)
					_spawn_wave(1.25 if carving else 0.95, hit_col)
					_spawn_ring(hit_col)
					_spawn_sparks(10, hit_col)
					if _combo > 0 and _combo % 10 == 0:
						_spawn_blast_ring(hit_col)
			elif dt_hit < -0.12:
				item["resolved"] = true
				_resolved_elements += 1
				_combo = 0

		elif kind == "orb":
			if dt_hit <= 0.04 and dt_hit >= -0.12:
				var ox := float(item.get("x", 0.0))
				if absf(_bike_x - ox) < 0.25:
					item["resolved"] = true
					_orbs_hit += 1
					_validated_elements += 1
					_resolved_elements += 1
					_hit_flash = maxf(_hit_flash, 0.72)
					var ocol := UiTheme.CYAN if bool(item["arc2"]) else UiTheme.GOLD
					_add_combo_score(120)
					var pent_o := [1.0, 1.122, 1.189, 1.335, 1.498]
					_play_cue_sfx(_sfx_flow_wav, float(pent_o[_orbs_hit % pent_o.size()]), -16.5)
					_spawn_wave(0.74, ocol)
					_spawn_sparks(7, ocol)
			elif dt_hit < -0.12:
				item["resolved"] = true
				_resolved_elements += 1

		elif kind == "slide":
			var t_end := float(item.get("t_end", t_start + 1.0))
			var inst := str(item.get("instrument", "cello"))
			var scol := Color("ffae38") if (inst == "cello" and not bool(item["arc2"])) else (Color("c77dff") if inst == "cello" else (Color("ff47d1") if inst == "lead" else (UiTheme.CYAN if bool(item["arc2"]) else UiTheme.GOLD)))
			if _song_time >= t_start - 0.08 and _song_time <= t_end + 0.08:
				var expected_x := _slide_x_at(item, _song_time)
				if absf(expected_x - _bike_x) < 0.24:
					_riding_slide = true
					_score += int(round(420.0 * dt))
					_hit_flash = maxf(_hit_flash, 0.48)
					var expected_ticks := int(floor((_song_time - t_start) / 0.20)) + 1
					if expected_ticks > int(item["ticks"]):
						item["ticks"] = expected_ticks
						_spawn_wave(0.86, scol)
						_spawn_sparks(4, scol)
			elif _song_time > t_end + 0.08:
				item["resolved"] = true
				_resolved_elements += 1
				var needed := maxi(2, int(floor((t_end - t_start) / 0.36)))
				if int(item["ticks"]) >= needed:
					_slides_cleared += 1
					_validated_elements += 1
					_add_combo_score(320 if inst == "cello" else 300)
					_play_cue_sfx(_sfx_swipe_wav, 1.05 if inst == "cello" else 1.18, -14.5)
					_spawn_wave(1.42, scol)
					_spawn_ring(scol)
					_spawn_blast_ring(scol)
				else:
					_combo = 0

		elif kind == "hazard_wall":
			if dt_hit <= 0.03 and dt_hit >= -0.09:
				var wx := float(item.get("x", 0.0))
				var whw := float(item.get("half_w", 0.34))
				var dist := absf(_bike_x - wx)
				if dist < whw + 0.07 and not (_super_jump and is_airborne):
					item["resolved"] = true
					_resolved_elements += 1
					if _invuln_timer <= 0.0:
						_combo = 0
						_brake_timer = 0.36
						_invuln_timer = 0.65
						_spawn_ring(UiTheme.RED)
						_spawn_sparks(10, UiTheme.RED)
			elif dt_hit < -0.09:
				item["resolved"] = true
				_resolved_elements += 1
				_obstacles_cleared += 1
				_validated_elements += 1
				var wx := float(item.get("x", 0.0))
				var whw := float(item.get("half_w", 0.34))
				var margin := absf(_bike_x - wx) - whw
				if margin <= 0.30:
					_near_misses += 1
					_boost_timer = maxf(_boost_timer, 0.72)
					_hit_flash = 0.95
					var ncol := Color("38f99a") if bool(item["arc2"]) else UiTheme.GOLD
					_add_combo_score(350)
					_spawn_wave(1.30, ncol)
					_spawn_ring(ncol)
					_spawn_sparks(10, ncol)
				else:
					_add_combo_score(160)
					_spawn_wave(0.82, col)

		elif kind == "split_gate":
			if dt_hit <= 0.03 and dt_hit >= -0.10:
				var gx := float(item.get("x", 0.0))
				var ghw := float(item.get("gap_hw", 0.34))
				if absf(_bike_x - gx) <= ghw + 0.04:
					item["resolved"] = true
					_resolved_elements += 1
					_obstacles_cleared += 1
					_validated_elements += 1
					_boost_timer = maxf(_boost_timer, 0.75)
					_hit_flash = 1.0
					var ccol := UiTheme.CYAN if bool(item["arc2"]) else UiTheme.GOLD
					_add_combo_score(280)
					_spawn_wave(1.20, ccol)
					_spawn_ring(ccol)
					_spawn_sparks(10, ccol)
				else:
					item["resolved"] = true
					_resolved_elements += 1
					if _invuln_timer <= 0.0:
						_combo = 0
						_brake_timer = 0.34
						_invuln_timer = 0.60
						_spawn_ring(UiTheme.RED)
						_spawn_sparks(10, UiTheme.RED)
			elif dt_hit < -0.10:
				item["resolved"] = true
				_resolved_elements += 1

		elif kind == "sweep_drone":
			if dt_hit <= 0.04 and dt_hit >= -0.10:
				var dx := _drone_x_at(item, _song_time)
				var dist := absf(_bike_x - dx)
				if dist < 0.25:
					if is_airborne:
						item["resolved"] = true
						_resolved_elements += 1
						_obstacles_cleared += 1
						_validated_elements += 1
						_boost_timer = maxf(_boost_timer, 0.78)
						_hit_flash = 1.0
						var dcol := Color("ff47d1") if bool(item["arc2"]) else UiTheme.GOLD
						_add_combo_score(320)
						_spawn_wave(1.25, dcol)
						_spawn_ring(dcol)
						_spawn_sparks(10, dcol)
					else:
						item["resolved"] = true
						_resolved_elements += 1
						if _invuln_timer <= 0.0:
							_combo = 0
							_brake_timer = 0.36
							_invuln_timer = 0.65
							_spawn_ring(UiTheme.RED)
							_spawn_sparks(10, UiTheme.RED)
			elif dt_hit < -0.10:
				item["resolved"] = true
				_resolved_elements += 1
				_obstacles_cleared += 1
				_validated_elements += 1
				var dx := _drone_x_at(item, _song_time)
				if absf(_bike_x - dx) <= 0.52:
					_near_misses += 1
					_boost_timer = maxf(_boost_timer, 0.70)
					_hit_flash = 0.90
					var dcol := Color("38f99a")
					_add_combo_score(360)
					_spawn_wave(1.22, dcol)
					_spawn_sparks(8, dcol)
				else:
					_add_combo_score(180)
					_spawn_wave(0.85, col)

		elif kind == "emp_zone":
			if dt_hit <= 0.04 and dt_hit >= -0.10:
				var ex := float(item.get("x", 0.0))
				var ehw := float(item.get("half_w", 0.40))
				if absf(_bike_x - ex) < ehw + 0.04:
					if is_airborne:
						item["resolved"] = true
						_resolved_elements += 1
						_obstacles_cleared += 1
						_validated_elements += 1
						_boost_timer = maxf(_boost_timer, 0.70)
						_hit_flash = 0.95
						_add_combo_score(260)
						_spawn_wave(1.15, UiTheme.CYAN)
						_spawn_ring(UiTheme.CYAN)
						_spawn_sparks(10, UiTheme.CYAN)
					else:
						item["resolved"] = true
						_resolved_elements += 1
						if _invuln_timer <= 0.0:
							_combo = 0
							_brake_timer = 0.38
							_invuln_timer = 0.65
							_spawn_ring(Color("b44cff"))
							_spawn_sparks(10, Color("b44cff"))
			elif dt_hit < -0.10:
				item["resolved"] = true
				_resolved_elements += 1
				_obstacles_cleared += 1
				_validated_elements += 1
				_add_combo_score(170)
				_spawn_wave(0.80, col)

		elif kind == "ramp":
			# DRAMATIC ON-BEAT LAUNCH: triggers right as your tires hit the Nitro Ramp on t_boom!
			if dt_hit <= 0.04 and dt_hit >= -0.12:
				var rx := float(item.get("x", 0.0))
				if absf(_bike_x - rx) < 0.48:
					item["resolved"] = true
					item["cleared"] = true
					_resolved_elements += 1
					_ramps_hit += 1
					_validated_elements += 1
					_trigger_super_jump()
					var rcol := Color("38f99a") if bool(item["arc2"]) else UiTheme.GOLD
					_add_combo_score(420)
					_play_cue_sfx(_sfx_snare_wav, 0.88, -12.5)
					_spawn_wave(1.75, rcol)
					_spawn_ring(rcol)
					_spawn_blast_ring(rcol)
					_spawn_sparks(16, rcol)
			elif dt_hit < -0.14:
				item["resolved"] = true
				_resolved_elements += 1
		idx += 1


func _add_combo_score(base_points: int) -> void:
	_combo += 1
	_max_combo = maxi(_max_combo, _combo)
	var mult := 1 + mini(7, _combo / 3)
	_score += base_points * mult


func _spawn_ring(col: Color) -> void:
	_rings.append({
		"bike_x": _bike_x,
		"color": col,
		"life": 0.36,
		"max_life": 0.36,
	})


func _spawn_blast_ring(col: Color) -> void:
	# Full-screen expanding AAA neon camera shockwave!
	_blast_rings.append({
		"color": col,
		"life": 0.48,
		"max_life": 0.48,
	})


func _spawn_wave(strength: float, col: Color) -> void:
	_wave_pulses.append({
		"origin_u": clampf(0.5 + _bike_x * 0.28, 0.12, 0.88),
		"age": 0.0,
		"max_age": 1.10,
		"strength": strength,
		"color": col,
	})


func _spawn_sparks(count: int, col: Color) -> void:
	for i in range(count):
		if _particles.size() >= MAX_PARTICLES:
			_particles.pop_front()
		_particles.append({
			"x": _bike_x + _rng.randf_range(-0.14, 0.14),
			"y": _rng.randf_range(-6.0, 10.0),
			"vx": _rng.randf_range(-240.0, 240.0),
			"vy": _rng.randf_range(-130.0, 45.0),
			"size": _rng.randf_range(2.0, 4.6),
			"color": col,
			"life": _rng.randf_range(0.18, 0.36),
			"max_life": 0.36,
		})


func _update_fx(dt: float) -> void:
	for i in range(_particles.size() - 1, -1, -1):
		var p := _particles[i]
		p["life"] = float(p["life"]) - dt
		if float(p["life"]) <= 0.0:
			_particles.remove_at(i)
		else:
			p["y"] = float(p["y"]) + float(p["vy"]) * dt
			p["vy"] = float(p["vy"]) + 460.0 * dt
			p["x"] = float(p["x"]) + float(p["vx"]) * dt * 0.0024

	for m in _ambient_motes:
		m["v"] = float(m["v"]) + float(m["speed"]) * dt * (0.65 + _rms_energy * 0.8)
		m["u"] = float(m["u"]) - _curve * dt * 0.12 + sin(_song_time * 2.0 + float(m["phase"])) * dt * 0.03
		if float(m["v"]) > 1.05:
			m["v"] = -0.05
			m["u"] = _rng.randf()

	for i in range(_rings.size() - 1, -1, -1):
		var r := _rings[i]
		r["life"] = float(r["life"]) - dt
		if float(r["life"]) <= 0.0:
			_rings.remove_at(i)

	for i in range(_blast_rings.size() - 1, -1, -1):
		var br := _blast_rings[i]
		br["life"] = float(br["life"]) - dt
		if float(br["life"]) <= 0.0:
			_blast_rings.remove_at(i)

	for i in range(_wave_pulses.size() - 1, -1, -1):
		var wp := _wave_pulses[i]
		wp["age"] = float(wp["age"]) + dt
		if float(wp["age"]) >= float(wp["max_age"]):
			_wave_pulses.remove_at(i)


static func compute_sync_ratio(validated: int, total: int) -> float:
	if total <= 0 or validated <= 0:
		return 0.0
	if validated >= total:
		return 1.0
	return clampf(float(validated) / float(total), 0.0, 0.9999)


static func compute_sync_pct(validated: int, total: int) -> int:
	if total <= 0 or validated <= 0:
		return 0
	if validated >= total:
		return 100
	# Strict prorata: 100% is ONLY granted when every single element succeeded.
	return clampi(int(round(100.0 * float(validated) / float(total))), 0, 99)


func _show_summary_overlay() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.04, 0.07, 0.80)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	_summary_overlay = shade

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.add_child(center)

	var panel := UiTheme.panel(Color(0.07, 0.09, 0.14, 0.96), UiTheme.CYAN)
	panel.custom_minimum_size = Vector2(540, 0)
	center.add_child(panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	panel.add_child(col)

	var ov := UiTheme.overline("TRANSITION ACTE I → ACTE II · TERMINÉE", UiTheme.CYAN)
	ov.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(ov)

	var ttl := UiTheme.title("ACTE II · LES TOURS DE CALCUL", 26, UiTheme.TEXT)
	ttl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(ttl)

	var total_all := maxi(1, _track_total_elements)
	var sync_pct := compute_sync_pct(_validated_elements, total_all)
	var stats := "Synchro : %d%% (%d / %d)   ·   Score : %d   ·   Combo max : ×%d\nDrums : %d/%d   ·   Obstacles : %d/%d   ·   Frôlements : %d\nBarrières : %d/%d   ·   Tremplins : %d/%d   ·   Slides : %d/%d   ·   Orbes : %d/%d" % [
		sync_pct, _validated_elements, total_all, _score, maxi(1, _max_combo),
		_gates_hit, _gates_total, _obstacles_cleared, _obstacles_total, _near_misses,
		_barriers_cleared, _barriers_total, _ramps_hit, _ramps_total,
		_slides_cleared, _slides_total, _orbs_hit, _orbs_total,
	]
	var st_lbl := UiTheme.wrapped(stats, 14, UiTheme.TEXT_DIM, 480)
	st_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(st_lbl)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	col.add_child(row)

	if _test_mode:
		var replay := UiTheme.ghost_button("REJOUER", 13)
		replay.custom_minimum_size = Vector2(150, 46)
		replay.pressed.connect(_reset_ride)
		row.add_child(replay)

	var cont := UiTheme.primary_button("RETOUR MENU" if _test_mode else "ENTRER DANS L'ACTE II", 14)
	cont.custom_minimum_size = Vector2(220, 46)
	cont.pressed.connect(_emit_finished)
	row.add_child(cont)


func _on_skip_pressed() -> void:
	_emit_finished()


func _emit_finished() -> void:
	if _done_emitted:
		return
	_done_emitted = true
	if is_instance_valid(_music_player):
		_music_player.stop()
	var total_all := maxi(1, _track_total_elements)
	finished.emit({
		"score": _score,
		"max_combo": _max_combo,
		"sync_pct": compute_sync_pct(_validated_elements, total_all),
		"sync_ratio": compute_sync_ratio(_validated_elements, total_all),
		"validated_elements": _validated_elements,
		"total_elements": total_all,
		"resolved_elements": _resolved_elements,
		"completed_full_track": _ended,
		"gates": _gates_hit,
		"gates_total": _gates_total,
		"barriers": _barriers_cleared,
		"barriers_total": _barriers_total,
		"slides": _slides_cleared,
		"slides_total": _slides_total,
		"orbs": _orbs_hit,
		"orbs_total": _orbs_total,
		"obstacles": _obstacles_cleared,
		"obstacles_total": _obstacles_total,
		"near_misses": _near_misses,
		"ramps": _ramps_hit,
		"ramps_total": _ramps_total,
	})


# ---------------------------------------------------------------------------
# Direct Time-Based 1/z Projection (100% locked to moto_highway.gdshader)
# ---------------------------------------------------------------------------

func _project_time(dt_sec: float, w: float, h: float) -> Dictionary:
	# Rock-steady 1/z projection scaled by live progressive _speed_scale (100% locked to moto_highway.gdshader!)
	var beats_ahead := dt_sec / _beat_sec
	var z_hit := CAM_H / (HIT_Y - HORIZON_Y)
	var road_w_base := ROAD_HALF_AT_HIT * z_hit
	var z := maxf(0.20, z_hit + beats_ahead * _speed_scale)
	var dy := CAM_H / z
	var uv_y := HORIZON_Y + dy
	var t := clampf(dy / (HIT_Y - HORIZON_Y), 0.0, 1.5)
	var inv := maxf(0.0, 1.0 - t)
	var uv_cx := 0.5 + _cam_offset_x * inv + _curve * 0.34 * inv * inv
	var uv_hw := road_w_base / z
	var fog := clampf(exp(-maxf(0.0, beats_ahead) * 0.24), 0.0, 1.0)
	return {
		"x": uv_cx * w,
		"y": uv_y * h,
		"hw": uv_hw * w,
		"scale": (z_hit / z) * (w / 1280.0),
		"fog": fog,
	}


func _project_parallax(dt_sec: float, w: float, h: float, parallax_factor: float) -> Dictionary:
	# Smooth 3-depth parallax projection (0.12 = far slow, 0.42 = mid, 0.95 = near fast)
	var eff_beats := (dt_sec * parallax_factor) / _beat_sec
	var z_hit := CAM_H / (HIT_Y - HORIZON_Y)
	var road_w_base := ROAD_HALF_AT_HIT * z_hit
	var z := maxf(0.32, z_hit + eff_beats * _speed_scale)
	var dy := CAM_H / z
	var uv_y := HORIZON_Y + dy
	var t := clampf(dy / (HIT_Y - HORIZON_Y), 0.0, 1.5)
	var inv := maxf(0.0, 1.0 - t)
	var uv_cx := 0.5 + _cam_offset_x * inv + _curve * 0.34 * inv * inv
	var uv_hw := road_w_base / z
	var fog := clampf(exp(-maxf(0.0, eff_beats) * 0.26), 0.0, 1.0)
	return {
		"x": uv_cx * w,
		"y": uv_y * h,
		"hw": uv_hw * w,
		"scale": (z_hit / z) * (w / 1280.0),
		"fog": fog,
	}


# ---------------------------------------------------------------------------
# AAA Foreground Renderer
# ---------------------------------------------------------------------------

func _render_scene(c: Control) -> void:
	var vp := c.size
	if vp.x < 10.0 or vp.y < 10.0:
		vp = UiTheme.viewport_size(self)
	var w := vp.x
	var h := vp.y
	var horizon_px := HORIZON_Y * h
	var lookahead_sec := (VISIBLE_BEATS / maxf(0.8, _speed_scale)) * _beat_sec

	var shake_off := Vector2.ZERO
	if _shake > 0.1:
		shake_off = Vector2(_rng.randf_range(-_shake, _shake), _rng.randf_range(-_shake, _shake))

	var fog_col := Color(0.74, 0.61, 0.44).lerp(Color(0.09, 0.23, 0.37), _arc_blend)
	var accent := UiTheme.AMBER.lerp(UiTheme.CYAN, _arc_blend)
	var hot_accent := Color("ff6b2b").lerp(Color("f23de4"), _arc_blend)

	# Dynamic motorcycle camera banking around horizon center
	var pivot := Vector2(w * 0.5, horizon_px)
	c.draw_set_transform(pivot - pivot.rotated(-_cam_roll), -_cam_roll, Vector2.ONE)

	# 1. Layered Horizon World:
	#    (a) Distant Arc 1 ochre desert/mine panorama
	#    (b) MONUMENTAL 300m HORIZON LYRICS rising from the horizon in deep parallax!
	#    (c) Foreground Skyline Occluders (Arc 1 cranes + Arc 2 cyberpunk skyscrapers cutout)
	#    (d) Real-time 24-band FFT Horizon WMP-XP Spectrum Needles + Oscilloscope Crest (ONLY when riding a slide!)
	if _arc_blend < 0.99:
		_draw_seamless_skyline(c, "arc1_skyline", horizon_px + 12.0, h * 0.28, _sky_scroll * 0.32, 1.0 - _arc_blend, Vector2.ZERO)

	_draw_horizon_lyrics(c, w, h, horizon_px, accent, hot_accent)

	if _arc_blend < 0.99:
		_draw_seamless_skyline(c, "arc1_bg_silhouettes", horizon_px + 6.0, h * 0.19, _sky_scroll * 0.68, (1.0 - _arc_blend) * 0.94, Vector2.ZERO)
	if _arc_blend > 0.01:
		var city_key := "arc2_skyline_cutout" if _textures.has("arc2_skyline_cutout") else "arc2_skyline"
		_draw_seamless_skyline(c, city_key, horizon_px + 14.0, h * 0.34, _sky_scroll * 0.38, _arc_blend, Vector2.ZERO)

	if _slide_vis_blend > 0.01:
		var vis_bg := _slide_vis_blend
		var eq_count := _eq_bars.size()
		var eq_span := w * 0.78
		var eq_x0 := (w - eq_span) * 0.5 - _curve * 54.0
		var eq_step := eq_span / float(eq_count)
		var half_eq := float(eq_count - 1) * 0.5
		var eq_max_h := h * (0.34 if _arc_blend > 0.4 else 0.28) * vis_bg
		var osc_horizon := PackedVector2Array()
		osc_horizon.resize(eq_count)
		for i in range(eq_count):
			var bar_v := _eq_bars[i]
			var bh := bar_v * eq_max_h
			var bx := eq_x0 + (float(i) + 0.5) * eq_step
			var norm_pos := absf(float(i) - half_eq) / maxf(1.0, half_eq)
			var bcol := accent.lerp(hot_accent, clampf(bar_v * 0.72 + _sub_bass * 0.28, 0.0, 1.0))
			bcol.a = clampf((0.46 + _arc_blend * 0.18 + _sub_bass * 0.18) * vis_bg, 0.0, 0.85)
			c.draw_line(Vector2(bx, horizon_px), Vector2(bx, horizon_px - bh), Color(bcol.r, bcol.g, bcol.b, bcol.a * 0.32), 4.0)
			c.draw_line(Vector2(bx, horizon_px), Vector2(bx, horizon_px - bh), bcol, 1.7)
			var fb := norm_pos * float(_spec_bands - 1)
			var b0 := int(floor(fb))
			var b1 := mini(b0 + 1, _spec_bands - 1)
			var pk := lerpf(_spec_peaks[b0], _spec_peaks[b1], fb - float(b0)) * 1.18 * eq_max_h
			if pk > 5.0:
				var pcol := Color(1.0, 0.98, 0.92, clampf(0.88 * vis_bg, 0.0, 0.92))
				c.draw_line(Vector2(bx - eq_step * 0.25, horizon_px - pk), Vector2(bx + eq_step * 0.25, horizon_px - pk), pcol, 1.7)
			osc_horizon[i] = Vector2(bx, horizon_px - bh * 0.76 - 3.0)
		if eq_count >= 2:
			var osc_a := clampf((0.76 + _sub_bass * 0.16) * vis_bg, 0.0, 0.92)
			c.draw_polyline(osc_horizon, Color(hot_accent.r, hot_accent.g, hot_accent.b, osc_a * 0.42), 3.2, true)
			c.draw_polyline(osc_horizon, Color(1.0, 0.98, 0.92, osc_a * 0.90), 1.3, true)

	# 2b. Curated 3-Depth Parallax Landmarks (Far ~0.18 spires/cranes + Mid ~0.45 spinning wind turbines/transformers)
	_draw_far_and_mid_parallax(c, w, h, fog_col, accent, hot_accent, shake_off)

	# 3. Collect ONLY visible near-plane entities (clean guardrails/rambardes, lamps, gantries, gameplay items)
	var draw_list: Array[Dictionary] = []

	var ni := _near_cursor
	while ni < _near_props.size():
		var dt_e := float(_near_props[ni]["t"]) - _song_time
		if dt_e > lookahead_sec:
			break
		if dt_e >= -0.22:
			draw_list.append({ "kind": "near_prop", "dt": dt_e, "data": _near_props[ni] })
		ni += 1

	var gi := _gantry_cursor
	while gi < _gantries.size():
		var dt_e := float(_gantries[gi]["t"]) - _song_time
		if dt_e > lookahead_sec:
			break
		if dt_e >= -0.18:
			draw_list.append({ "kind": "gantry", "dt": dt_e, "data": _gantries[gi] })
		gi += 1

	var ii := _item_cursor
	while ii < _track_items.size():
		var it := _track_items[ii]
		var dt_e := float(it["t"]) - _song_time
		if dt_e > lookahead_sec:
			break
		var k_it := str(it["kind"])
		var is_resolved := bool(it["resolved"])
		var keep_visual := is_resolved and bool(it.get("cleared", false)) and (k_it == "barrier" or k_it == "ramp")
		if (not is_resolved or keep_visual) and float(it.get("t_end", it["t"])) >= _song_time - 0.18:
			draw_list.append({ "kind": "item", "dt": dt_e, "data": it })
		# Dramatic overpass 3D word wall standing right behind a Nitro Ramp!
		if k_it == "ramp" and it.has("overpass_t") and not str(it.get("overpass_word", "")).is_empty():
			var dt_ov := float(it["overpass_t"]) - _song_time
			if dt_ov <= lookahead_sec and dt_ov >= -0.18:
				draw_list.append({
					"kind": "overpass_word",
					"dt": dt_ov,
					"data": it,
				})
		ii += 1

	# 3b. Draw connected luminous Synth Arpeggio threads linking consecutive orbs in the same wave!
	var prev_orb_by_chain: Dictionary = {}
	var oi := _item_cursor
	while oi < _track_items.size():
		var oit := _track_items[oi]
		var odt := float(oit["t"]) - _song_time
		if odt > lookahead_sec:
			break
		if str(oit["kind"]) == "orb" and not bool(oit["resolved"]) and odt >= -0.10:
			var cid := int(oit.get("chain_id", 0))
			if cid > 0:
				var oproj := _project_time(odt, w, h)
				var opt := Vector2(
					float(oproj["x"]) + float(oproj["hw"]) * float(oit.get("x", 0.0)) * ROAD_X_SCALE + shake_off.x * float(oproj["fog"]),
					float(oproj["y"]) - 24.0 * float(oproj["scale"]) + shake_off.y * float(oproj["fog"])
				)
				if prev_orb_by_chain.has(cid):
					var pinfo: Dictionary = prev_orb_by_chain[cid]
					var pcol := UiTheme.CYAN if bool(oit["arc2"]) else UiTheme.GOLD
					var la := minf(float(pinfo["fog"]), float(oproj["fog"])) * (0.45 + _beat_pulse * 0.25)
					c.draw_line(pinfo["pt"], opt, Color(pcol.r, pcol.g, pcol.b, la), maxf(1.5, 4.0 * float(oproj["scale"])))
					c.draw_line(pinfo["pt"], opt, Color(1.0, 0.98, 0.94, la * 0.85), maxf(1.0, 1.6 * float(oproj["scale"])))
				prev_orb_by_chain[cid] = { "pt": opt, "fog": float(oproj["fog"]) }
		oi += 1

	draw_list.sort_custom(func(a, b): return float(a["dt"]) > float(b["dt"]))

	# 4. Draw all 3D-projected elements (far -> near)
	for entry in draw_list:
		var dt_e := float(entry["dt"])
		var proj := _project_time(dt_e, w, h)
		var cx: float = float(proj["x"]) + shake_off.x * float(proj["fog"])
		var sy: float = float(proj["y"]) + shake_off.y * float(proj["fog"])
		var hw: float = float(proj["hw"])
		var sc: float = float(proj["scale"])
		var fog: float = float(proj["fog"])
		var fade_in := clampf((lookahead_sec - dt_e) * 1.8, 0.0, 1.0)
		var lit_tint := fog_col.lerp(Color.WHITE, smoothstep(0.0, 0.50, fog))
		lit_tint.a = fade_in

		match str(entry["kind"]):
			"near_prop":
				# Clean roadside framing: rambardes/guardrails + spaced rhythmic streetlamps!
				var pr: Dictionary = entry["data"]
				var sp_name := str(pr["sprite"])
				var tex: Texture2D = _textures.get(sp_name, null)
				if tex != null:
					var side := int(pr["side"])
					var is_rail := bool(pr.get("is_rail", false))
					var is_pulse := bool(pr.get("pulse", false))
					var target_h := (76.0 if is_rail else 188.0) * sc * float(pr["scale"])
					var aspect := float(tex.get_width()) / maxf(1.0, float(tex.get_height()))
					var dw := target_h * aspect
					var dh := target_h
					var shoulder_mult := 1.09 if is_rail else 1.24
					var px := cx + float(side) * (hw * shoulder_mult + dw * (0.22 if is_rail else 0.34))
					_draw_ellipse(c, Vector2(px, sy - 2.0 * sc), dw * 0.42, maxf(3.0, 7.0 * sc), Color(0, 0, 0, 0.34 * fog * fade_in))
					# Mirror right-side guardrails cleanly so they hug the highway symmetrically
					var draw_rect := Rect2(px - dw * 0.5, sy - dh * 0.94, dw, dh)
					if is_rail and side > 0:
						draw_rect = Rect2(px + dw * 0.5, sy - dh * 0.94, -dw, dh)
					c.draw_texture_rect(tex, draw_rect, false, lit_tint)
					# Warm / cyan subtle lamp halo pulsing gently on downbeats
					if is_pulse and fog > 0.18:
						var halo_col := UiTheme.CYAN if bool(pr["arc2"]) else UiTheme.AMBER
						var halo_r := maxf(4.0, (20.0 + _beat_pulse * 12.0) * sc)
						var halo_y := sy - dh * 0.86
						c.draw_circle(Vector2(px, halo_y), halo_r, Color(halo_col.r, halo_col.g, halo_col.b, fade_in * fog * (0.14 + _beat_pulse * 0.22)))

			"gantry":
				var ga: Dictionary = entry["data"]
				var tex: Texture2D = _textures.get(str(ga["sprite"]), null)
				if tex != null:
					var target_w := hw * 2.58
					var aspect := float(tex.get_height()) / maxf(1.0, float(tex.get_width()))
					var dh := target_w * aspect
					var gtint := lit_tint
					if bool(ga.get("portal", false)):
						gtint = Color(0.82 + _beat_pulse * 0.28, 1.0, 1.25, fade_in)
					c.draw_texture_rect(tex, Rect2(cx - target_w * 0.5, sy - dh * 0.92, target_w, dh), false, gtint)

			"overpass_word":
				var r_it: Dictionary = entry["data"]
				var ov_w := str(r_it.get("overpass_word", "CHROMES"))
				_draw_word_wall(c, ov_w, bool(r_it.get("arc2", false)), bool(r_it.get("cleared", false)), true, cx, sy, hw, sc, fog, fade_in)

			"item":
				var it: Dictionary = entry["data"]
				var kind := str(it["kind"])
				var is_a2 := bool(it["arc2"])
				var icol := UiTheme.CYAN if is_a2 else UiTheme.AMBER

				if kind == "slide":
					_draw_curved_slide(c, it, w, h, lookahead_sec, icol, hot_accent, shake_off)
				elif kind == "gate":
					var is_snare := str(it.get("drum", "kick")) == "snare"
					var gcol := Color("ff47d1") if (is_snare and is_a2) else (Color("ff8c38") if is_snare else icol)
					_draw_rhythm_gate(c, it, cx, sy, hw, sc, fog, fade_in, gcol, is_snare)
				elif kind == "orb":
					_draw_flow_orb(c, it, cx, sy, hw, sc, fog, fade_in, UiTheme.CYAN if is_a2 else UiTheme.GOLD)
				elif kind == "barrier":
					_draw_jump_barrier(c, it, cx, sy, hw, sc, fog, fade_in)
				elif kind == "hazard_wall":
					_draw_hazard_wall(c, it, cx, sy, hw, sc, fog, fade_in)
				elif kind == "split_gate":
					_draw_split_gate(c, it, cx, sy, hw, sc, fog, fade_in, icol)
				elif kind == "sweep_drone":
					_draw_sweep_drone(c, it, cx, sy, hw, sc, fog, fade_in)
				elif kind == "emp_zone":
					_draw_emp_zone(c, it, cx, sy, hw, sc, fog, fade_in)
				elif kind == "ramp":
					_draw_nitro_ramp(c, it, cx, sy, hw, sc, fog, fade_in)

	# 5. Dynamic Analog Hit-Zone Receptor + Converging Snare Beat Telegraph Ring!
	var hit_proj := _project_time(0.0, w, h)
	var hit_cx := float(hit_proj["x"])
	var hit_y_px := float(hit_proj["y"])
	var hit_hw := float(hit_proj["hw"])
	var bike_hit_x := hit_cx + _bike_x * hit_hw * ROAD_X_SCALE
	var r_sz := 15.0 + _beat_pulse * 8.0 + _hit_flash * 6.0
	c.draw_colored_polygon(PackedVector2Array([
		Vector2(bike_hit_x, hit_y_px - r_sz * 0.50),
		Vector2(bike_hit_x + r_sz * 1.65, hit_y_px),
		Vector2(bike_hit_x, hit_y_px + r_sz * 0.50),
		Vector2(bike_hit_x - r_sz * 1.65, hit_y_px),
	]), Color(accent.r, accent.g, accent.b, 0.92))

	# Converging Snare/Barrier timing ring contracts smoothly to the bike receptor over 1 full beat!
	var bi_cue := _item_cursor
	while bi_cue < _track_items.size():
		var bit := _track_items[bi_cue]
		var bdt := float(bit["t"]) - _song_time
		if bdt > _beat_sec:
			break
		var k_bit := str(bit["kind"])
		if (k_bit == "barrier" or k_bit == "ramp") and not bool(bit["resolved"]) and bdt >= -0.05:
			var prog := clampf(1.0 - (bdt / maxf(0.05, _beat_sec)), 0.0, 1.0)
			var is_sn := str(bit.get("subkind", "")) == "snare"
			var ring_col := Color("38f99a") if k_bit == "ramp" else (Color("ff47d1") if (is_sn and _arc_blend > 0.5) else (Color("ff9f43") if is_sn else Color("ff3b6b")))
			if absf(bdt) <= PERFECT_TIMING_SEC:
				ring_col = Color(1.0, 0.98, 0.92)
			var rx_cue := lerpf(hit_hw * 0.96, r_sz * 1.9, prog)
			var ry_cue := rx_cue * 0.24
			_draw_ellipse_ring(c, Vector2(bike_hit_x, hit_y_px), rx_cue, ry_cue, Color(ring_col.r, ring_col.g, ring_col.b, 0.25 + prog * 0.72), lerpf(2.0, 4.5, prog))
			break
		bi_cue += 1

	# 6. AKIRA / TRON GLOWING TIRE LIGHT RIBBONS trailing smoothly behind the bike!
	_draw_akira_trails(c, w, h, hit_cx, hit_y_px, hit_hw, accent, hot_accent)

	# 7. Expanding 3D perspective shockwave rings on the road
	for r in _rings:
		var prog := 1.0 - clampf(float(r["life"]) / float(r["max_life"]), 0.0, 1.0)
		var rx := hit_cx + float(r["bike_x"]) * hit_hw * ROAD_X_SCALE
		var rcol: Color = r["color"]
		var rad := lerpf(32.0, 155.0, prog) * (w / 1280.0)
		_draw_ellipse_ring(c, Vector2(rx, hit_y_px), rad, rad * 0.25, Color(rcol.r, rcol.g, rcol.b, (1.0 - prog) * 0.94), 3.4)

	# 8. 24-Frame Progressive Motorcycle & Rider (plan1.png!) with smooth Spring-Lerp tilt!
	_draw_rider(c, w, h, hit_cx, hit_y_px, hit_hw, shake_off)

	# 9. Compact rear-tire sparks & gentle atmospheric dust motes
	_draw_fx(c, w, h, hit_cx, hit_y_px, hit_hw, accent, hot_accent)

	# Reset camera roll transform for screen-space UI art
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 10. Subtle camera blast rings on major impacts & transition drop
	for br in _blast_rings:
		var prog := 1.0 - clampf(float(br["life"]) / float(br["max_life"]), 0.0, 1.0)
		var bcol: Color = br["color"]
		var rad := lerpf(60.0, w * 0.72, pow(prog, 0.7))
		var ba := (1.0 - prog) * 0.42
		c.draw_arc(Vector2(w * 0.5, horizon_px), rad, 0.0, TAU, 48, Color(bcol.r, bcol.g, bcol.b, ba), lerpf(7.0, 2.0, prog), true)

	# 11. SIGNATURE LIVE BOTTOM AUDIO WAVE
	_draw_bottom_audio_wave(c, w, h, accent, hot_accent)

	# 12. Transition drop flash
	if _transition_flash > 0.01:
		c.draw_rect(Rect2(0, 0, w, h), Color(0.45, 0.96, 1.0, _transition_flash * 0.34))


func _draw_far_and_mid_parallax(c: Control, w: float, h: float, fog_col: Color, accent: Color, hot_accent: Color, shake_off: Vector2) -> void:
	# ---- A. FAR PARALLAX LAYER (~0.18 — spacious distant horizon landmarks) ----
	var far_lookahead := 26.0
	var far_visible: Array[Dictionary] = []
	var fi := _far_cursor
	while fi < _far_props.size():
		var fp: Dictionary = _far_props[fi]
		var dt_e := float(fp["t"]) - _song_time
		if dt_e > far_lookahead:
			break
		if dt_e >= -1.8:
			far_visible.append({ "dt": dt_e, "data": fp })
		fi += 1
	far_visible.sort_custom(func(a, b): return float(a["dt"]) > float(b["dt"]))

	for entry in far_visible:
		var dt_e := float(entry["dt"])
		var fp: Dictionary = entry["data"]
		var sp := str(fp["sprite"])
		var tex: Texture2D = _textures.get(sp, null)
		if tex == null:
			continue
		var proj := _project_parallax(dt_e, w, h, 0.18)
		var cx := float(proj["x"]) + shake_off.x * float(proj["fog"]) * 0.30
		var sy := float(proj["y"]) + shake_off.y * float(proj["fog"]) * 0.30
		var hw := float(proj["hw"])
		var sc := float(proj["scale"])
		var fog := float(proj["fog"])
		var fade_in := clampf((far_lookahead - dt_e) * 0.28, 0.0, 1.0)
		var target_h := 310.0 * sc * float(fp["scale"])
		var aspect := float(tex.get_width()) / maxf(1.0, float(tex.get_height()))
		var dw := target_h * aspect
		var dh := target_h
		var side := int(fp["side"])
		var px := cx + float(side) * (hw * 2.25 + dw * 0.45)
		var ftint := fog_col.lerp(Color.WHITE, smoothstep(0.0, 0.65, fog) * 0.80)
		ftint.a = fade_in * clampf(0.36 + fog * 0.64, 0.0, 0.92)
		_draw_ellipse(c, Vector2(px, sy - 2.0 * sc), dw * 0.38, maxf(3.0, 6.5 * sc), Color(0, 0, 0, 0.22 * fog * fade_in))
		c.draw_texture_rect(tex, Rect2(px - dw * 0.5, sy - dh * 0.94, dw, dh), false, ftint)

		# Subtle pulsing beacon tip on Act 2 far antennas & spires
		if (sp == "a2_far_antenna" or sp == "a2_far_spire") and fog > 0.12:
			var pulse_i := 0.22 + _beat_pulse * 0.38 + _sub_bass * 0.22
			var tip_pos := Vector2(px, sy - dh * 0.88)
			var aura_r := maxf(5.0, (24.0 + _beat_pulse * 14.0) * sc)
			c.draw_circle(tip_pos, aura_r, Color(accent.r, accent.g, accent.b, fade_in * fog * pulse_i * 0.38))
			c.draw_circle(tip_pos, aura_r * 0.22, Color(1.0, 0.98, 0.95, fade_in * fog * 0.85))

	# ---- B. MID PARALLAX LAYER (~0.45 — spinning wind turbines, silos, cyber transformers/servers) ----
	var mid_lookahead := 12.0
	var mid_visible: Array[Dictionary] = []
	var mi := _mid_cursor
	while mi < _mid_props.size():
		var mp: Dictionary = _mid_props[mi]
		var dt_e := float(mp["t"]) - _song_time
		if dt_e > mid_lookahead:
			break
		if dt_e >= -0.9:
			mid_visible.append({ "dt": dt_e, "data": mp })
		mi += 1
	mid_visible.sort_custom(func(a, b): return float(a["dt"]) > float(b["dt"]))

	for entry in mid_visible:
		var dt_e := float(entry["dt"])
		var mp: Dictionary = entry["data"]
		var sp := str(mp["sprite"])
		var proj := _project_parallax(dt_e, w, h, 0.45)
		var cx := float(proj["x"]) + shake_off.x * float(proj["fog"]) * 0.60
		var sy := float(proj["y"]) + shake_off.y * float(proj["fog"]) * 0.60
		var hw := float(proj["hw"])
		var sc := float(proj["scale"])
		var fog := float(proj["fog"])
		var fade_in := clampf((mid_lookahead - dt_e) * 0.55, 0.0, 1.0)
		var side := int(mp["side"])
		var mtint := fog_col.lerp(Color.WHITE, smoothstep(0.0, 0.55, fog))
		mtint.a = fade_in

		if sp == "a1_mid_turbine" and _textures.has("a1_mid_turbine_base") and _textures.has("a1_mid_turbine_blades"):
			var base_tex: Texture2D = _textures["a1_mid_turbine_base"]
			var blade_tex: Texture2D = _textures["a1_mid_turbine_blades"]
			var target_h := 265.0 * sc * float(mp["scale"])
			var aspect := float(base_tex.get_width()) / maxf(1.0, float(base_tex.get_height()))
			var dw := target_h * aspect
			var dh := target_h
			var px := cx + float(side) * (hw * 1.62 + dw * 0.44)
			_draw_ellipse(c, Vector2(px, sy - 2.0 * sc), dw * 0.36, maxf(3.0, 7.5 * sc), Color(0, 0, 0, 0.30 * fog * fade_in))
			c.draw_texture_rect(base_tex, Rect2(px - dw * 0.5, sy - dh * 0.94, dw, dh), false, mtint)

			# BPM-proportional spinning 3-blade wind turbine rotor
			var hub := Vector2(px + dw * 0.05, sy - dh * 0.625)
			var rotor_sz := target_h * 0.80
			var rot_ang := _song_beat * 0.85 + float(mp.get("phase", 0.0))
			var pivot_cam := Vector2(w * 0.5, HORIZON_Y * h)
			var cam_t := Transform2D(-_cam_roll, pivot_cam - pivot_cam.rotated(-_cam_roll))
			var rotor_t := cam_t * Transform2D(rot_ang, hub)
			c.draw_set_transform_matrix(rotor_t)
			c.draw_texture_rect(blade_tex, Rect2(-rotor_sz * 0.5, -rotor_sz * 0.5, rotor_sz, rotor_sz), false, mtint)
			c.draw_set_transform_matrix(cam_t)
		else:
			var tex: Texture2D = _textures.get(sp, null)
			if tex == null:
				continue
			var target_h := (225.0 if sp == "a2_mid_transformer" else 200.0) * sc * float(mp["scale"])
			var aspect := float(tex.get_width()) / maxf(1.0, float(tex.get_height()))
			var dw := target_h * aspect
			var dh := target_h
			var px := cx + float(side) * (hw * 1.58 + dw * 0.44)
			_draw_ellipse(c, Vector2(px, sy - 2.0 * sc), dw * 0.42, maxf(3.0, 7.5 * sc), Color(0, 0, 0, 0.30 * fog * fade_in))
			c.draw_texture_rect(tex, Rect2(px - dw * 0.5, sy - dh * 0.94, dw, dh), false, mtint)

			# Subtle cyan kick glow on Act 2 transformer (pure clean radial light, no PNG sticker!)
			if sp == "a2_mid_transformer" and _kick_flash > 0.10 and fog > 0.12:
				var e_pos := Vector2(px, sy - dh * 0.62)
				var e_r := maxf(8.0, (36.0 + _kick_flash * 18.0) * sc)
				c.draw_circle(e_pos, e_r, Color(0.24, 0.96, 1.0, _kick_flash * fade_in * fog * 0.32))


func _draw_akira_trails(c: Control, w: float, h: float, hit_cx: float, hit_y_px: float, hit_hw: float, accent: Color, hot_accent: Color) -> void:
	if _trail_history.size() < 3 or _jump_timer > 0.12:
		return
	var left_pts := PackedVector2Array()
	var right_pts := PackedVector2Array()
	var center_pts := PackedVector2Array()
	var n := _trail_history.size()
	for i in range(n):
		var entry := _trail_history[i]
		var frac := float(i) / float(n - 1)
		var bx := float(entry["x"])
		# Sweep backward behind the hit line down toward the bottom edge of the screen!
		var py := lerpf(hit_y_px + 2.0, h + 18.0, frac)
		var spread := lerpf(1.0, 1.24, frac)
		var px := hit_cx + bx * hit_hw * ROAD_X_SCALE * spread
		var exhaust_off := lerpf(18.0, 28.0, frac) * (w / 1280.0)
		center_pts.append(Vector2(px, py))
		left_pts.append(Vector2(px - exhaust_off, py))
		right_pts.append(Vector2(px + exhaust_off, py))

	var intense := 0.55 + _overdrive * 0.45 + (0.35 if (_boost_timer > 0.0 or _riding_slide) else 0.0)
	var main_col := Color(accent.r, accent.g, accent.b, clampf(0.42 * intense, 0.0, 0.9))
	var hot_col := Color(hot_accent.r, hot_accent.g, hot_accent.b, clampf(0.55 * intense, 0.0, 0.95))
	var core_col := Color(1.0, 0.98, 0.94, clampf(0.75 * intense, 0.0, 0.95))

	# Twin outer Akira exhaust ribbons
	c.draw_polyline(left_pts, hot_col, 7.0, true)
	c.draw_polyline(left_pts, core_col, 2.2, true)
	c.draw_polyline(right_pts, hot_col, 7.0, true)
	c.draw_polyline(right_pts, core_col, 2.2, true)
	# Center tire neon glow ribbon
	c.draw_polyline(center_pts, main_col, 10.0, true)


func _draw_rhythm_gate(c: Control, it: Dictionary, cx: float, sy: float, hw: float, sc: float, fog: float, fade_in: float, col: Color, is_snare: bool) -> void:
	var ix := cx + hw * float(it.get("x", 0.0)) * ROAD_X_SCALE
	var gw := hw * 0.54
	var gh := maxf(8.0, (68.0 if is_snare else 54.0) * sc)
	var a := fade_in * (0.70 + 0.30 * fog)

	# Full-width drum-sync pulse line across the road
	c.draw_line(Vector2(cx - hw, sy), Vector2(cx + hw, sy), Color(col.r, col.g, col.b, a * 0.52), maxf(1.5, 4.0 * sc))

	var pad_key := "arc2_boost" if bool(it["arc2"]) else "arc1_boost"
	var pad_tex: Texture2D = _textures.get(pad_key, null)
	if pad_tex != null:
		var pw := pad_tex.get_width() * sc * 0.70
		var ph := pad_tex.get_height() * sc * 0.60
		c.draw_texture_rect(pad_tex, Rect2(ix - pw * 0.5, sy - ph * 0.56, pw, ph), false, Color(1, 1, 1, a))

	var left_x := ix - gw * 0.48
	var right_x := ix + gw * 0.48
	var top_y := sy - gh
	var glow := Color(col.r, col.g, col.b, a * 0.42)
	var bright := Color(col.r, col.g, col.b, a * 0.96).lerp(Color(1, 1, 1, a), 0.40)
	c.draw_rect(Rect2(left_x, top_y, gw * 0.96, gh), Color(col.r, col.g, col.b, a * (0.14 + _beat_pulse * 0.12)))
	var arch_pts := PackedVector2Array([
		Vector2(left_x, sy),
		Vector2(left_x, top_y + gh * 0.22),
		Vector2(left_x + gw * 0.16, top_y),
		Vector2(right_x - gw * 0.16, top_y),
		Vector2(right_x, top_y + gh * 0.22),
		Vector2(right_x, sy),
	])
	c.draw_polyline(arch_pts, glow, maxf(3.0, 12.0 * sc), true)
	c.draw_polyline(arch_pts, bright, maxf(1.5, 3.8 * sc), true)


func _draw_flow_orb(c: Control, it: Dictionary, cx: float, sy: float, hw: float, sc: float, fog: float, fade_in: float, col: Color) -> void:
	# Clean luminous diamond-halo synth orb hovered smoothly along the analog path!
	var ix := cx + hw * float(it.get("x", 0.0)) * ROAD_X_SCALE
	var a := fade_in * (0.68 + 0.32 * fog)
	var r := maxf(5.0, 26.0 * sc * (1.0 + _beat_pulse * 0.16))
	var hover_y := sy - 26.0 * sc - sin(_song_time * 8.0 + float(it["t"]) * 3.0) * 6.0 * sc
	_draw_ellipse(c, Vector2(ix, sy), r * 0.85, maxf(2.0, r * 0.25), Color(col.r, col.g, col.b, a * 0.35))
	c.draw_circle(Vector2(ix, hover_y), r * 1.15, Color(col.r, col.g, col.b, a * 0.22))
	var dia := PackedVector2Array([
		Vector2(ix, hover_y - r),
		Vector2(ix + r * 0.85, hover_y),
		Vector2(ix, hover_y + r),
		Vector2(ix - r * 0.85, hover_y),
		Vector2(ix, hover_y - r),
	])
	c.draw_polyline(dia, Color(col.r, col.g, col.b, a * 0.95), maxf(2.0, 4.0 * sc), true)
	c.draw_circle(Vector2(ix, hover_y), r * 0.36, Color(1.0, 0.99, 0.95, a * 0.95))


func _draw_curved_slide(c: Control, it: Dictionary, w: float, h: float, lookahead_sec: float, col: Color, hot_col: Color, shake_off: Vector2) -> void:
	var t_full_0 := float(it["t"])
	var t_full_1 := maxf(t_full_0 + 0.10, float(it.get("t_end", t_full_0 + 1.0)))
	var t0 := maxf(_song_time - 0.08, t_full_0)
	var t1 := minf(_song_time + lookahead_sec, t_full_1)
	if t1 - t0 < 0.015:
		return

	var inst := str(it.get("instrument", "cello"))
	var is_a2 := bool(it["arc2"])
	# Cyberpunk palette: molten amber/crimson plasma (Act 1) -> electric cyan/magenta (Act 2)
	var main_col := Color("ff8c2b") if not is_a2 else (Color("00f0ff") if inst == "cello" else Color("ff2be6"))
	var hot_c := Color("ff245b") if not is_a2 else (Color("ff2be6") if inst == "cello" else Color("00f0ff"))
	var peak_col := Color(1.0, 0.99, 0.95)

	var segs := clampi(int(ceil((t1 - t0) * 60.0)), 32, 96)
	var is_this_slide := _song_time >= t_full_0 - 0.10 and _song_time <= t_full_1 + 0.15
	# Approaching slides preview delicate acoustic contour waves; riding ignites full wing expansion past the shoulders!
	var vis := lerpf(0.24, 1.0, _slide_vis_blend) if is_this_slide else 0.18

	var rail_l := PackedVector2Array()
	var rail_r := PackedVector2Array()
	var center_pts := PackedVector2Array()
	var wing_l := PackedVector2Array()
	var wing_r := PackedVector2Array()
	var echo_l := PackedVector2Array()
	var echo_r := PackedVector2Array()
	var osc_pts := PackedVector2Array()
	var fogs := PackedFloat32Array()
	var scales := PackedFloat32Array()
	var infls := PackedFloat32Array()
	var spec_samples := PackedFloat32Array()
	rail_l.resize(segs + 1)
	rail_r.resize(segs + 1)
	center_pts.resize(segs + 1)
	wing_l.resize(segs + 1)
	wing_r.resize(segs + 1)
	echo_l.resize(segs + 1)
	echo_r.resize(segs + 1)
	osc_pts.resize(segs + 1)
	fogs.resize(segs + 1)
	scales.resize(segs + 1)
	infls.resize(segs + 1)
	spec_samples.resize(segs + 1)

	var live_harm := (_spec_vals[4] + _spec_vals[7] + _spec_vals[10] + _spec_vals[13]) * 0.25
	for s in range(segs + 1):
		var u_s := float(s) / float(segs)
		var st := lerpf(t0, t1, u_s)
		var dt_s := st - _song_time
		var p := _project_time(dt_s, w, h)
		var lx := _slide_x_at(it, st) * ROAD_X_SCALE
		var fog_s := float(p["fog"])
		var sc_s := float(p["scale"])
		var px := float(p["x"]) + float(p["hw"]) * lx + shake_off.x * fog_s
		var py := float(p["y"]) + shake_off.y * fog_s
		var rw := float(p["hw"]) * 0.24

		rail_l[s] = Vector2(px - rw, py)
		rail_r[s] = Vector2(px + rw, py)
		center_pts[s] = Vector2(px, py)
		fogs[s] = fog_s
		scales[s] = sc_s

		# High-contrast real musical inflection at exact song timestamp `st`
		var env_st := _slide_env_at(it, st)
		var lo_st := _sample_spectrum_band(st, 2)
		var mid_st := _sample_spectrum_band(st, 9)
		var hi_st := _sample_spectrum_band(st, 17)
		var band_st := _sample_spectrum_band(st, clampi(int(round(u_s * 18.0)) + 2, 0, _spec_bands - 1))
		var musical_raw := clampf(env_st * 0.56 + band_st * 0.28 + live_harm * 0.16, 0.0, 1.0)
		var infl := pow(musical_raw, 1.45)
		infls[s] = infl
		spec_samples[s] = clampf(band_st * 0.70 + live_harm * 0.30, 0.0, 1.2)

		# Crisp nested WMP-XP "Ocean Mist" wings that clearly break wide outside the slide rails on musical accents!
		var outer_hw := lerpf(rw, rw * lerpf(0.45, 3.45, infl), vis)
		var inner_hw := lerpf(rw * 0.52, rw * lerpf(0.24, 2.15, infl), vis)
		wing_l[s] = Vector2(px - outer_hw, py)
		wing_r[s] = Vector2(px + outer_hw, py)
		echo_l[s] = Vector2(px - inner_hw, py)
		echo_r[s] = Vector2(px + inner_hw, py)

		# Multi-band FFT harmonic oscilloscope ribbon (bass arch + cello mid + sparkle harmonics, zero messy noise!)
		var wave := (
			sin(st * 11.5 - _song_time * 12.0) * (0.20 + mid_st * 1.10) +
			sin(st * 23.0 - _song_time * 19.0) * (hi_st * 0.46) +
			cos(st * 5.4 - _song_time * 6.0) * (lo_st * 0.62)
		)
		var osc_swing := wave * rw * (0.14 + infl * 1.65) * vis
		osc_pts[s] = Vector2(px + osc_swing, py)

	# -------------------------------------------------------------------------
	# 1. BASE SLEEK GUIDE TRACK (readable rails at exact collision width 0.24)
	# -------------------------------------------------------------------------
	for s in range(segs):
		if absf(center_pts[s + 1].y - center_pts[s].y) <= 0.25:
			continue
		var fog_s := fogs[s]
		c.draw_colored_polygon(PackedVector2Array([
			rail_l[s], rail_r[s], rail_r[s + 1], rail_l[s + 1],
		]), Color(0.03, 0.035, 0.08, fog_s * (0.38 + vis * 0.12)))
		c.draw_colored_polygon(PackedVector2Array([
			rail_l[s], rail_r[s], rail_r[s + 1], rail_l[s + 1],
		]), Color(main_col.r, main_col.g, main_col.b, fog_s * 0.18))

	var near_a := clampf(fogs[0] * (0.82 + vis * 0.16), 0.44, 0.96)
	c.draw_polyline(rail_l, Color(main_col.r, main_col.g, main_col.b, near_a * 0.80), maxf(1.2, 2.0 * scales[0]), true)
	c.draw_polyline(rail_r, Color(hot_c.r, hot_c.g, hot_c.b, near_a * 0.80), maxf(1.2, 2.0 * scales[0]), true)
	c.draw_polyline(center_pts, Color(peak_col.r, peak_col.g, peak_col.b, near_a * (0.72 - vis * 0.34)), maxf(1.0, 1.4 * scales[0]), true)

	# -------------------------------------------------------------------------
	# 2. PRONOUNCED, FINE-LINED WMP-XP AUDIO SPECTRUM & INFLECTIONS
	# -------------------------------------------------------------------------
	# A. Whisper-soft translucent wing aura breaking past the slide rails
	for s in range(segs):
		if absf(center_pts[s + 1].y - center_pts[s].y) <= 0.25:
			continue
		var fog_s := fogs[s]
		var inf := infls[s]
		c.draw_colored_polygon(PackedVector2Array([
			wing_l[s], wing_r[s], wing_r[s + 1], wing_l[s + 1],
		]), Color(hot_c.r, hot_c.g, hot_c.b, fog_s * (0.04 + inf * 0.18) * vis))
		c.draw_colored_polygon(PackedVector2Array([
			echo_l[s], echo_r[s], echo_r[s + 1], echo_l[s + 1],
		]), Color(main_col.r, main_col.g, main_col.b, fog_s * (0.05 + inf * 0.20) * vis))

	# B. Razor-fine, tall 3D FFT Equalizer needles + floating WMP peak caps along BOTH wings!
	var n_bars := mini(32, segs - 1)
	for bi in range(n_bars):
		var u_b := (float(bi) + 0.5) / float(n_bars)
		var s_idx := clampi(int(round(u_b * float(segs))), 0, segs)
		var fog_s := fogs[s_idx]
		var sc_s := scales[s_idx]
		if fog_s < 0.07 or sc_s < 0.12:
			continue
		var band_idx := clampi(int(round(u_b * float(_spec_bands - 1))), 0, _spec_bands - 1)
		var val := clampf(_spec_vals[band_idx] * 0.62 + spec_samples[s_idx] * 0.38, 0.0, 1.35)
		var pk := maxf(val, _spec_peaks[band_idx])
		var inf := infls[s_idx]
		var bar_h := (8.0 + pow(val, 1.12) * (92.0 + 78.0 * inf)) * sc_s * vis
		var pk_h := (8.0 + pow(pk, 1.12) * (92.0 + 78.0 * inf)) * sc_s * vis
		var hair_w := maxf(1.0, 1.45 * sc_s)
		var ba := clampf(fog_s * (0.35 + vis * 0.60) * (0.45 + val * 0.55), 0.0, 0.94)
		var bar_col := main_col.lerp(hot_c, clampf(val * 0.85, 0.0, 1.0))

		var lp := wing_l[s_idx]
		var rp := wing_r[s_idx]
		c.draw_line(lp, Vector2(lp.x, lp.y - bar_h), Color(bar_col.r, bar_col.g, bar_col.b, ba), hair_w)
		c.draw_line(rp, Vector2(rp.x, rp.y - bar_h), Color(bar_col.r, bar_col.g, bar_col.b, ba), hair_w)
		if pk > 0.10:
			var dot_r := maxf(1.0, 1.6 * sc_s)
			var pcol := Color(peak_col.r, peak_col.g, peak_col.b, clampf(fog_s * vis * 0.92, 0.0, 0.95))
			c.draw_circle(Vector2(lp.x, lp.y - pk_h), dot_r, pcol)
			c.draw_circle(Vector2(rp.x, rp.y - pk_h), dot_r, pcol)

	# C. Fine luminous contour edges & crisp FFT oscilloscope ribbon (1.0-1.6px cores + soft glow)
	var g_w := maxf(1.8, 3.2 * scales[0])
	var f_w := maxf(1.0, 1.5 * scales[0])
	c.draw_polyline(wing_l, Color(hot_c.r, hot_c.g, hot_c.b, near_a * 0.28 * vis), g_w, true)
	c.draw_polyline(wing_r, Color(hot_c.r, hot_c.g, hot_c.b, near_a * 0.28 * vis), g_w, true)
	c.draw_polyline(wing_l, Color(hot_c.r, hot_c.g, hot_c.b, near_a * (0.65 + 0.30 * vis)), f_w, true)
	c.draw_polyline(wing_r, Color(hot_c.r, hot_c.g, hot_c.b, near_a * (0.65 + 0.30 * vis)), f_w, true)

	c.draw_polyline(echo_l, Color(main_col.r, main_col.g, main_col.b, near_a * 0.72 * vis), maxf(0.9, 1.2 * scales[0]), true)
	c.draw_polyline(echo_r, Color(main_col.r, main_col.g, main_col.b, near_a * 0.72 * vis), maxf(0.9, 1.2 * scales[0]), true)

	c.draw_polyline(osc_pts, Color(main_col.r, main_col.g, main_col.b, near_a * 0.36 * vis), maxf(2.0, 3.6 * scales[0]), true)
	c.draw_polyline(osc_pts, Color(peak_col.r, peak_col.g, peak_col.b, near_a * 0.94 * vis), maxf(1.0, 1.6 * scales[0]), true)

	var dt_entry := t_full_0 - _song_time
	if dt_entry > 0.0 and dt_entry < lookahead_sec * 0.88:
		var pe := _project_time(dt_entry, w, h)
		var sc := float(pe["scale"])
		if sc > 0.24:
			var ex := float(pe["x"]) + float(pe["hw"]) * float(it.get("x", 0.0)) * ROAD_X_SCALE
			var ey := float(pe["y"]) - 36.0 * sc
			c.draw_string(UiTheme.mono("bold"), Vector2(ex - 80.0, ey), str(it.get("label", "CELLO 〰")), HORIZONTAL_ALIGNMENT_CENTER, 160.0, maxi(11, int(round(16.0 * sc))), Color(1.0, 0.96, 0.90, float(pe["fog"])))


func _draw_jump_barrier(c: Control, it: Dictionary, cx: float, sy: float, hw: float, sc: float, fog: float, fade_in: float) -> void:
	var subkind := str(it.get("subkind", "slam"))
	var word_txt := str(it.get("word", ""))
	if subkind == "word_wall" or not word_txt.is_empty():
		_draw_word_wall(c, word_txt if not word_txt.is_empty() else str(it.get("label", "CHROMES")), bool(it.get("arc2", false)), bool(it.get("cleared", false)), false, cx, sy, hw, sc, fog, fade_in)
		return

	var is_snare := subkind == "snare"
	var is_fw := subkind == "firewall" or str(it.get("label", "")) == "FIREWALL"
	var is_chain := bool(it.get("chain", false))
	var is_a2 := bool(it.get("arc2", false))
	var is_cleared := bool(it.get("cleared", false))

	var wall_col := Color("38f99a") if is_cleared else (Color("ff2bf2") if is_fw else (Color("ff47d1") if (is_snare and is_a2) else (Color("ff9f43") if is_snare else Color("ff3b6b"))))
	var core_col := Color(1.0, 0.96, 0.98)
	var a := fade_in * (0.68 + 0.32 * fog) * (0.72 if is_cleared else 1.0)
	var wall_h := maxf(8.0, (40.0 if is_snare else 62.0) * sc)
	var left_x := cx - hw * 1.04
	var right_x := cx + hw * 1.04

	if is_snare:
		# Sleek, unmistakable SNARE PULSE LASER WIRE (razor-sharp electric jump beam!)
		c.draw_rect(Rect2(left_x, sy - wall_h, right_x - left_x, wall_h), Color(wall_col.r, wall_col.g, wall_col.b, a * (0.20 + _beat_pulse * 0.20)))
		for frac: float in [0.28, 0.78]:
			var by := sy - wall_h * frac
			c.draw_line(Vector2(left_x, by), Vector2(right_x, by), Color(wall_col.r, wall_col.g, wall_col.b, a * 0.85), maxf(2.6, 8.2 * sc))
			c.draw_line(Vector2(left_x, by), Vector2(right_x, by), Color(core_col.r, core_col.g, core_col.b, a * 0.98), maxf(1.2, 2.6 * sc))
		var ring_r := maxf(4.0, (14.0 + _beat_pulse * 7.0) * sc)
		for px: float in [left_x, right_x]:
			c.draw_circle(Vector2(px, sy - wall_h * 0.55), ring_r, Color(wall_col.r, wall_col.g, wall_col.b, a * 0.35))
			c.draw_arc(Vector2(px, sy - wall_h * 0.55), ring_r, 0.0, TAU, 20, Color(core_col.r, core_col.g, core_col.b, a * 0.95), maxf(1.5, 2.6 * sc), true)
	else:
		# Tall blazing CRASH / FIREWALL barrier wall!
		c.draw_rect(Rect2(left_x, sy - wall_h, right_x - left_x, wall_h), Color(wall_col.r, wall_col.g, wall_col.b, a * (0.32 + _beat_pulse * 0.18)))
		for frac: float in [0.15, 0.52, 0.88]:
			var by := sy - wall_h * frac
			c.draw_line(Vector2(left_x, by), Vector2(right_x, by), Color(wall_col.r, wall_col.g, wall_col.b, a * 0.76), maxf(3.0, 9.5 * sc))
			c.draw_line(Vector2(left_x, by), Vector2(right_x, by), Color(core_col.r, core_col.g, core_col.b, a * 0.96), maxf(1.2, 2.8 * sc))
		var pw := maxf(4.0, 14.0 * sc)
		c.draw_rect(Rect2(left_x - pw * 0.5, sy - wall_h * 1.20, pw, wall_h * 1.20), Color(0.12, 0.14, 0.20, a))
		c.draw_rect(Rect2(right_x - pw * 0.5, sy - wall_h * 1.20, pw, wall_h * 1.20), Color(0.12, 0.14, 0.20, a))
		c.draw_circle(Vector2(left_x, sy - wall_h * 1.20), maxf(2.5, 7.5 * sc), Color(wall_col.r, wall_col.g, wall_col.b, a))
		c.draw_circle(Vector2(right_x, sy - wall_h * 1.20), maxf(2.5, 7.5 * sc), Color(wall_col.r, wall_col.g, wall_col.b, a))

	if sc > 0.24:
		var chev_y := sy - wall_h - 14.0 * sc - _beat_pulse * 8.0 * sc
		var cs := 14.0 * sc
		c.draw_polyline(PackedVector2Array([
			Vector2(cx - cs, chev_y + cs * 0.6),
			Vector2(cx, chev_y - cs * 0.4),
			Vector2(cx + cs, chev_y + cs * 0.6),
		]), Color(1.0, 0.96, 0.88, a), maxf(2.0, 3.8 * sc), true)
		if is_chain:
			# Double upward chevron signals rapid snare-jump combo!
			c.draw_polyline(PackedVector2Array([
				Vector2(cx - cs * 0.85, chev_y - 2.0 * sc),
				Vector2(cx, chev_y - cs * 1.15),
				Vector2(cx + cs * 0.85, chev_y - 2.0 * sc),
			]), Color(wall_col.r, wall_col.g, wall_col.b, a), maxf(1.8, 3.2 * sc), true)
		var f_sz := maxi(11, int(round((16.0 if is_snare else 18.0) * sc)))
		var lbl := "▲ " + str(it.get("label", "SNARE" if is_snare else "SAUT"))
		c.draw_string(UiTheme.mono("bold"), Vector2(cx - 80.0, chev_y - (18.0 if is_chain else 10.0) * sc), lbl, HORIZONTAL_ALIGNMENT_CENTER, 160.0, f_sz, Color(1.0, 0.94, 0.98, a))


func _draw_word_wall(c: Control, word_txt: String, is_a2: bool, is_cleared: bool, is_overpass: bool, cx: float, sy: float, hw: float, sc: float, fog: float, fade_in: float) -> void:
	# STANDALONE 3D SCULPTURAL BLOCK WORD STANDING DIRECTLY ON THE ASPHALT!
	# Zero rectangular wall / curtain / pylons behind it: THE WORD ITSELF IS THE WALL!
	var a := fade_in * (0.76 + 0.24 * fog) * (0.82 if is_cleared else 1.0)
	var road_w := maxf(24.0, hw * 2.04)

	var is_bones := word_txt == "BONES" or word_txt == "ROAR" or word_txt == "CRACK"
	var is_and := word_txt == "AND"
	var main_col := Color("38f99a") if is_cleared else (Color("ff3b6b") if is_bones else (Color("ffb84d") if is_and else (UiTheme.CYAN if is_a2 else UiTheme.GOLD)))
	var alt_col := Color("ff2bf2") if (is_a2 or is_bones) else Color("ff6b2b")
	var side_col := Color(0.10, 0.05, 0.09, a * 0.96) if is_bones else (Color(0.05, 0.11, 0.17, a * 0.96) if is_a2 else Color(0.13, 0.09, 0.05, a * 0.96))
	var core_col := Color(0.99, 0.99, 1.0, a) if not is_bones else Color(1.0, 0.93, 0.95, a)

	# Monumental physical block height standing upright on the road
	var target_h := maxf(22.0, (112.0 if is_overpass else (88.0 if is_and else 104.0)) * sc)
	var font := UiTheme.sans("black")
	var base_fsz := maxi(16, int(round(target_h * 1.18)))
	var measured := font.get_string_size(word_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, base_fsz)
	var max_w := road_w * (0.62 if is_and else 0.94)
	if measured.x > max_w and measured.x > 1.0:
		base_fsz = maxi(14, int(round(float(base_fsz) * (max_w / measured.x))))
		measured = font.get_string_size(word_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, base_fsz)

	var text_pos := Vector2(cx - measured.x * 0.5, sy - 2.0 * sc)
	var cap_h := float(base_fsz) * 0.72
	var road_l := cx - hw * 1.05
	var road_r := cx + hw * 1.05
	var word_l := text_pos.x - 10.0 * sc
	var word_r := text_pos.x + measured.x + 10.0 * sc
	var bar_h := clampf(cap_h * 0.84, 14.0, 88.0 * sc)

	# 0. MANDATORY FULL-WIDTH FLANKING LASER BARRIERS AROUND THE WORD!
	#    Seals the entire highway left & right of the 3D letters so you CANNOT visually go around them,
	#    while keeping ZERO wall/box behind the letters themselves!
	c.draw_line(Vector2(road_l, sy), Vector2(road_r, sy), Color(main_col.r, main_col.g, main_col.b, a * 0.65), maxf(1.6, 3.6 * sc))
	var wing_col := Color("38f99a") if is_cleared else main_col
	if word_l > road_l + 3.0 * sc:
		c.draw_rect(Rect2(road_l, sy - bar_h, word_l - road_l, bar_h), Color(wing_col.r, wing_col.g, wing_col.b, a * (0.24 + _beat_pulse * 0.14)))
		for frac: float in [0.22, 0.55, 0.88]:
			var ly := sy - bar_h * frac
			c.draw_line(Vector2(road_l, ly), Vector2(word_l, ly), Color(wing_col.r, wing_col.g, wing_col.b, a * 0.86), maxf(2.4, 7.0 * sc))
			c.draw_line(Vector2(road_l, ly), Vector2(word_l, ly), Color(1.0, 0.97, 0.95, a * 0.95), maxf(1.1, 2.2 * sc))
	if road_r > word_r + 3.0 * sc:
		c.draw_rect(Rect2(word_r, sy - bar_h, road_r - word_r, bar_h), Color(wing_col.r, wing_col.g, wing_col.b, a * (0.24 + _beat_pulse * 0.14)))
		for frac: float in [0.22, 0.55, 0.88]:
			var ly := sy - bar_h * frac
			c.draw_line(Vector2(word_r, ly), Vector2(road_r, ly), Color(wing_col.r, wing_col.g, wing_col.b, a * 0.86), maxf(2.4, 7.0 * sc))
			c.draw_line(Vector2(word_r, ly), Vector2(road_r, ly), Color(1.0, 0.97, 0.95, a * 0.95), maxf(1.1, 2.2 * sc))
	# Twin armored shoulder emitter posts anchoring the full-width word barrier!
	var post_w := maxf(4.0, 12.0 * sc)
	var post_h := bar_h * 1.16
	for px: float in [road_l, road_r]:
		c.draw_rect(Rect2(px - post_w * 0.5, sy - post_h, post_w, post_h), Color(0.10, 0.12, 0.18, a * 0.96))
		c.draw_line(Vector2(px, sy), Vector2(px, sy - post_h), Color(wing_col.r, wing_col.g, wing_col.b, a * 0.95), maxf(1.6, 3.2 * sc))
		c.draw_circle(Vector2(px, sy - post_h), maxf(2.5, 7.0 * sc), Color(wing_col.r, wing_col.g, wing_col.b, a))
		c.draw_circle(Vector2(px, sy - post_h), maxf(1.2, 3.0 * sc), Color(1.0, 0.98, 0.94, a))

	# 1. Grounded dark contact shadow + luminous wet-asphalt reflection directly beneath the letters!
	_draw_ellipse(c, Vector2(cx, sy + 2.0 * sc), measured.x * 0.54, maxf(3.0, 11.0 * sc), Color(0.0, 0.0, 0.0, a * 0.62))
	_draw_ellipse(c, Vector2(cx, sy + 5.0 * sc), measured.x * 0.50, maxf(2.5, 9.0 * sc), Color(main_col.r, main_col.g, main_col.b, a * (0.28 + _beat_pulse * 0.14)))

	# 2. Solid 3D perspective depth extrusion (8 stepped slices receding slightly upward/inward like heavy 3D concrete/chrome blocks!)
	var depth_steps := 8
	var max_dy := maxf(3.0, 12.0 * sc)
	for step_i in range(depth_steps, 0, -1):
		var frac := float(step_i) / float(depth_steps)
		var d_col := side_col.lerp(main_col, (1.0 - frac) * 0.28)
		d_col.a = a * (0.92 - frac * 0.20)
		var off_y := -frac * max_dy
		c.draw_string(font, text_pos + Vector2(0.0, off_y), word_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, base_fsz, d_col)

	# 3. Crisp obsidian silhouette outline so the standalone 3D letters pop 100% off the road!
	var rim_px := maxf(1.6, 3.8 * sc)
	var rim_col := Color(0.02, 0.02, 0.04, a * 0.94)
	for off: Vector2 in [
		Vector2(-rim_px, 0.0), Vector2(rim_px, 0.0),
		Vector2(0.0, rim_px), Vector2(0.0, -rim_px),
	]:
		c.draw_string(font, text_pos + off, word_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, base_fsz, rim_col)

	# 4. Chromatic neon rim glow strictly hugging the letter shapes (NO background rectangle!)
	var split := maxf(1.8, (4.2 + _beat_pulse * 2.4) * sc)
	c.draw_string(font, text_pos + Vector2(-split * 1.4, -1.0 * sc), word_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, base_fsz, Color(main_col.r, main_col.g, main_col.b, a * 0.56))
	c.draw_string(font, text_pos + Vector2(split * 1.4, -1.0 * sc), word_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, base_fsz, Color(alt_col.r, alt_col.g, alt_col.b, a * 0.50))
	c.draw_string(font, text_pos + Vector2(0.0, -split * 0.9), word_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, base_fsz, Color(main_col.r, main_col.g, main_col.b, a * 0.62))

	# 5. Gleaming molten-chrome / neon front face standing right on the asphalt
	c.draw_string(font, text_pos, word_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, base_fsz, core_col)

	# 6. Crisp upward jump chevron floating above the standing word (manual jump words only)
	if not is_overpass and not is_cleared and sc > 0.24:
		var chev_y := sy - cap_h - max_dy - 14.0 * sc - _beat_pulse * 7.0 * sc
		var cs := 14.0 * sc
		c.draw_polyline(PackedVector2Array([
			Vector2(cx - cs, chev_y + cs * 0.55),
			Vector2(cx, chev_y - cs * 0.45),
			Vector2(cx + cs, chev_y + cs * 0.55),
		]), Color(1.0, 0.98, 0.90, a), maxf(2.2, 4.0 * sc), true)
		c.draw_polyline(PackedVector2Array([
			Vector2(cx - cs * 0.72, chev_y - 3.0 * sc),
			Vector2(cx, chev_y - cs * 1.05),
			Vector2(cx + cs * 0.72, chev_y - 3.0 * sc),
		]), Color(main_col.r, main_col.g, main_col.b, a), maxf(1.8, 3.0 * sc), true)


func _draw_hazard_wall(c: Control, it: Dictionary, cx: float, sy: float, hw: float, sc: float, fog: float, fade_in: float) -> void:
	var is_a2 := bool(it.get("arc2", false))
	var wx := float(it.get("x", 0.0))
	var whw := float(it.get("half_w", 0.36))
	var ix := cx + hw * wx * ROAD_X_SCALE
	var half_px := maxf(8.0, hw * whw * ROAD_X_SCALE)
	var wall_h := maxf(12.0, (82.0 if is_a2 else 74.0) * sc)
	var a := fade_in * (0.68 + 0.32 * fog)
	var x0 := ix - half_px
	var x1 := ix + half_px
	var w_px := x1 - x0

	# Ground warning shadow + red footprint glow
	var danger := Color("ff2a55") if is_a2 else Color("ff5b2e")
	c.draw_rect(Rect2(x0 - 4.0 * sc, sy - 6.0 * sc, w_px + 8.0 * sc, 10.0 * sc), Color(danger.r, danger.g, danger.b, a * 0.35))

	# Clean 3D armored / holographic body
	var body_col := Color(0.16, 0.04, 0.09, a * 0.92) if is_a2 else Color(0.13, 0.11, 0.12, a * 0.95)
	c.draw_rect(Rect2(x0, sy - wall_h, w_px, wall_h), body_col)

	if not is_a2:
		var stripe_col := Color(1.0, 0.72, 0.12, a * 0.88)
		var step := maxf(8.0, 22.0 * sc)
		var sx := x0 + 4.0 * sc
		while sx < x1 - 4.0 * sc:
			var ex := minf(x1 - 2.0 * sc, sx + step * 0.52)
			c.draw_line(Vector2(sx, sy - 6.0 * sc), Vector2(ex, sy - wall_h + 8.0 * sc), stripe_col, maxf(2.0, 5.5 * sc))
			sx += step
	else:
		for frac: float in [0.22, 0.50, 0.78]:
			var ly := sy - wall_h * frac
			c.draw_line(Vector2(x0, ly), Vector2(x1, ly), Color(danger.r, danger.g, danger.b, a * 0.88), maxf(2.0, 5.0 * sc))
			c.draw_line(Vector2(x0, ly), Vector2(x1, ly), Color(1.0, 0.92, 0.95, a * 0.90), maxf(1.0, 1.8 * sc))

	c.draw_rect(Rect2(x0, sy - wall_h, w_px, wall_h), Color(danger.r, danger.g, danger.b, a * 0.96), false, maxf(1.8, 3.6 * sc))
	var pulse_r := maxf(2.5, (8.0 + _beat_pulse * 5.0) * sc)
	c.draw_circle(Vector2(x0 + 4.0 * sc, sy - wall_h), pulse_r, Color(danger.r, danger.g, danger.b, a * 0.72))
	c.draw_circle(Vector2(x1 - 4.0 * sc, sy - wall_h), pulse_r, Color(danger.r, danger.g, danger.b, a * 0.72))
	c.draw_circle(Vector2(x0 + 4.0 * sc, sy - wall_h), pulse_r * 0.42, Color(1, 0.96, 0.92, a))
	c.draw_circle(Vector2(x1 - 4.0 * sc, sy - wall_h), pulse_r * 0.42, Color(1, 0.96, 0.92, a))

	# Luminous bypass directional chevrons in the OPEN lane so safe weaving is instant!
	var safe_x := float(it.get("safe_x", -wx))
	var safe_px := cx + hw * safe_x * ROAD_X_SCALE
	var dir := 1.0 if safe_x >= wx else -1.0
	var ok_col := Color("38f99a") if is_a2 else UiTheme.GOLD
	if sc > 0.20:
		var arrow_y := sy - 22.0 * sc
		for k in range(2):
			var ax := safe_px + float(k - 1) * dir * 16.0 * sc
			var asz := 9.0 * sc
			c.draw_polyline(PackedVector2Array([
				Vector2(ax - dir * asz * 0.6, arrow_y - asz),
				Vector2(ax + dir * asz * 0.6, arrow_y),
				Vector2(ax - dir * asz * 0.6, arrow_y + asz),
			]), Color(ok_col.r, ok_col.g, ok_col.b, a * 0.85), maxf(1.6, 3.2 * sc), true)
	if sc > 0.28:
		var f_sz := maxi(10, int(round(14.0 * sc)))
		c.draw_string(UiTheme.mono("bold"), Vector2(ix - 60.0, sy - wall_h - 10.0 * sc), "⚠ " + str(it.get("label", "BARRICADE")), HORIZONTAL_ALIGNMENT_CENTER, 120.0, f_sz, Color(1.0, 0.85, 0.85, a))


func _draw_split_gate(c: Control, it: Dictionary, cx: float, sy: float, hw: float, sc: float, fog: float, fade_in: float, ok_col: Color) -> void:
	var gx := float(it.get("x", 0.0))
	var ghw := float(it.get("gap_hw", 0.34))
	var a := fade_in * (0.68 + 0.32 * fog)
	var wall_h := maxf(14.0, 96.0 * sc)
	var road_l := cx - hw * 1.04
	var road_r := cx + hw * 1.04
	var gap_l := clampf(cx + hw * (gx - ghw) * ROAD_X_SCALE, road_l + 8.0 * sc, road_r - 24.0 * sc)
	var gap_r := clampf(cx + hw * (gx + ghw) * ROAD_X_SCALE, gap_l + 18.0 * sc, road_r - 8.0 * sc)
	var danger := Color("ff2a55")

	# Left & Right red laser curtain wings blocking outside the slalom gap
	if gap_l - road_l > 4.0:
		c.draw_rect(Rect2(road_l, sy - wall_h, gap_l - road_l, wall_h), Color(danger.r, danger.g, danger.b, a * 0.32))
		for frac: float in [0.25, 0.55, 0.85]:
			c.draw_line(Vector2(road_l, sy - wall_h * frac), Vector2(gap_l, sy - wall_h * frac), Color(danger.r, danger.g, danger.b, a * 0.90), maxf(2.0, 5.0 * sc))
	if road_r - gap_r > 4.0:
		c.draw_rect(Rect2(gap_r, sy - wall_h, road_r - gap_r, wall_h), Color(danger.r, danger.g, danger.b, a * 0.32))
		for frac: float in [0.25, 0.55, 0.85]:
			c.draw_line(Vector2(gap_r, sy - wall_h * frac), Vector2(road_r, sy - wall_h * frac), Color(danger.r, danger.g, danger.b, a * 0.90), maxf(2.0, 5.0 * sc))

	# Twin armored pylons framing the safe gap
	var pw := maxf(4.0, 12.0 * sc)
	for px: float in [gap_l, gap_r]:
		c.draw_rect(Rect2(px - pw * 0.5, sy - wall_h * 1.12, pw, wall_h * 1.12), Color(0.10, 0.12, 0.18, a * 0.96))
		c.draw_line(Vector2(px, sy), Vector2(px, sy - wall_h * 1.12), Color(ok_col.r, ok_col.g, ok_col.b, a * 0.95), maxf(1.8, 3.6 * sc))
		c.draw_circle(Vector2(px, sy - wall_h * 1.12), maxf(3.0, 8.0 * sc), Color(ok_col.r, ok_col.g, ok_col.b, a))

	# Glowing safe slalom corridor floor strip
	var gcx := (gap_l + gap_r) * 0.5
	c.draw_rect(Rect2(gap_l + 2.0, sy - 8.0 * sc, maxf(2.0, gap_r - gap_l - 4.0), 10.0 * sc), Color(ok_col.r, ok_col.g, ok_col.b, a * 0.55))
	if sc > 0.25:
		var f_sz := maxi(10, int(round(14.0 * sc)))
		c.draw_string(UiTheme.mono("bold"), Vector2(gcx - 56.0, sy - wall_h * 0.65), "» CHICANE «", HORIZONTAL_ALIGNMENT_CENTER, 112.0, f_sz, Color(1.0, 0.98, 0.90, a))


func _draw_sweep_drone(c: Control, it: Dictionary, cx: float, sy: float, hw: float, sc: float, fog: float, fade_in: float) -> void:
	var dx := _drone_x_at(it, _song_time)
	var ix := cx + hw * dx * ROAD_X_SCALE
	var a := fade_in * (0.72 + 0.28 * fog)
	var hover_y := sy - 46.0 * sc - sin(_song_time * 12.0) * 6.0 * sc
	var dr := maxf(8.0, 34.0 * sc)
	var danger := Color("ff244e")

	var cone_hw := maxf(10.0, 44.0 * sc)
	if sy - hover_y > 4.0 and cone_hw > 2.0:
		c.draw_colored_polygon(PackedVector2Array([
			Vector2(ix, hover_y + dr * 0.3),
			Vector2(ix + cone_hw, sy),
			Vector2(ix - cone_hw, sy),
		]), Color(danger.r, danger.g, danger.b, a * (0.24 + _beat_pulse * 0.14)))
	_draw_ellipse(c, Vector2(ix, sy), cone_hw, maxf(3.0, cone_hw * 0.22), Color(danger.r, danger.g, danger.b, a * 0.42))

	var wing := PackedVector2Array([
		Vector2(ix - dr * 1.45, hover_y - dr * 0.15),
		Vector2(ix - dr * 0.55, hover_y - dr * 0.60),
		Vector2(ix + dr * 0.55, hover_y - dr * 0.60),
		Vector2(ix + dr * 1.45, hover_y - dr * 0.15),
		Vector2(ix + dr * 0.70, hover_y + dr * 0.45),
		Vector2(ix - dr * 0.70, hover_y + dr * 0.45),
	])
	c.draw_colored_polygon(wing, Color(0.11, 0.10, 0.16, a * 0.96))
	c.draw_polyline(wing, Color(danger.r, danger.g, danger.b, a * 0.95), maxf(1.5, 3.0 * sc), true)
	c.draw_circle(Vector2(ix, hover_y), dr * 0.42, Color(danger.r, danger.g, danger.b, a * 0.95))
	c.draw_circle(Vector2(ix, hover_y), dr * 0.18, Color(1, 0.94, 0.94, a))
	if sc > 0.28:
		c.draw_string(UiTheme.mono("bold"), Vector2(ix - 48.0, hover_y - dr - 6.0 * sc), "DRONE", HORIZONTAL_ALIGNMENT_CENTER, 96.0, maxi(10, int(round(13.0 * sc))), Color("ff8099", a))


func _draw_emp_zone(c: Control, it: Dictionary, cx: float, sy: float, hw: float, sc: float, fog: float, fade_in: float) -> void:
	var ex := float(it.get("x", 0.0))
	var ehw := float(it.get("half_w", 0.40))
	var ix := cx + hw * ex * ROAD_X_SCALE
	var rad_x := maxf(10.0, hw * ehw * ROAD_X_SCALE)
	var rad_y := maxf(4.0, rad_x * 0.24)
	var a := fade_in * (0.70 + 0.30 * fog)
	var emp_col := Color("b44cff")
	var hot_col := Color("ff3b8d")

	_draw_ellipse(c, Vector2(ix, sy), rad_x * 1.08, rad_y * 1.12, Color(emp_col.r, emp_col.g, emp_col.b, a * 0.30))
	_draw_ellipse(c, Vector2(ix, sy), rad_x * 0.84, rad_y * 0.82, Color(hot_col.r, hot_col.g, hot_col.b, a * (0.36 + _beat_pulse * 0.20)))
	_draw_ellipse_ring(c, Vector2(ix, sy), rad_x, rad_y, Color(emp_col.r, emp_col.g, emp_col.b, a * 0.95), maxf(1.8, 3.8 * sc))

	var arc_pts := PackedVector2Array()
	var segs := 6
	for k in range(segs + 1):
		var u := float(k) / float(segs)
		var ax := lerpf(ix - rad_x * 0.85, ix + rad_x * 0.85, u)
		var jitter := sin(_song_time * 38.0 + float(k) * 2.7 + float(it["t"])) * 14.0 * sc
		var ay := sy - 8.0 * sc - absf(jitter)
		arc_pts.append(Vector2(ax, ay))
	c.draw_polyline(arc_pts, Color(0.88, 0.72, 1.0, a * 0.95), maxf(1.5, 3.0 * sc), true)
	if sc > 0.26:
		c.draw_string(UiTheme.mono("bold"), Vector2(ix - 56.0, sy - 26.0 * sc), "⚡ ZONE EMP", HORIZONTAL_ALIGNMENT_CENTER, 112.0, maxi(10, int(round(14.0 * sc))), Color(0.95, 0.78, 1.0, a))


func _draw_nitro_ramp(c: Control, it: Dictionary, cx: float, sy: float, hw: float, sc: float, fog: float, fade_in: float) -> void:
	var rx := float(it.get("x", 0.0))
	var ix := cx + hw * rx * ROAD_X_SCALE
	var rw := maxf(14.0, hw * 0.58)
	var rh := maxf(10.0, 50.0 * sc)
	var a := fade_in * (0.78 + 0.22 * fog)
	var rcol := Color("38f99a") if bool(it.get("arc2", false)) else UiTheme.GOLD

	# Clean 3D tilted holographic launch wedge
	var top_w := rw * 0.74
	var poly := PackedVector2Array([
		Vector2(ix - rw * 0.5, sy + 4.0 * sc),
		Vector2(ix + rw * 0.5, sy + 4.0 * sc),
		Vector2(ix + top_w * 0.5, sy - rh),
		Vector2(ix - top_w * 0.5, sy - rh),
	])
	c.draw_colored_polygon(poly, Color(rcol.r, rcol.g, rcol.b, a * 0.34))
	c.draw_polyline(poly, Color(rcol.r, rcol.g, rcol.b, a * 0.98), maxf(2.0, 3.8 * sc), true)

	var anim := fmod(_song_time * 3.8, 1.0)
	for k in range(3):
		var frac := fmod(float(k) / 3.0 + anim, 1.0)
		var cy := lerpf(sy, sy - rh * 0.92, frac)
		var cw := lerpf(rw * 0.34, top_w * 0.34, frac)
		var ch := maxf(3.0, 8.0 * sc)
		c.draw_polyline(PackedVector2Array([
			Vector2(ix - cw, cy + ch),
			Vector2(ix, cy - ch),
			Vector2(ix + cw, cy + ch),
		]), Color(1.0, 0.98, 0.92, a * (0.95 - frac * 0.45)), maxf(1.6, 3.4 * sc), true)

	if sc > 0.24:
		c.draw_string(UiTheme.mono("bold"), Vector2(ix - 60.0, sy - rh - 10.0 * sc), "▲ " + str(it.get("label", "TREMPLIN")), HORIZONTAL_ALIGNMENT_CENTER, 120.0, maxi(10, int(round(15.0 * sc))), Color(1.0, 0.98, 0.88, a))


# ---------------------------------------------------------------------------
# SIGNATURE BOTTOM AUDIO WAVE
# ---------------------------------------------------------------------------

func _draw_bottom_audio_wave(c: Control, w: float, h: float, accent: Color, hot_accent: Color) -> void:
	var base_y := h - 36.0
	var samples := 96
	var dx := w / float(samples)

	for layer in range(3):
		var pts := PackedVector2Array()
		pts.resize(samples + 1)
		var freq_mult := 1.0 + float(layer) * 0.45
		var amp_scale := 1.0 - float(layer) * 0.26

		for i in range(samples + 1):
			var u := float(i) / float(samples)
			var x := float(i) * dx
			var edge := sin(u * PI)
			var y_off := sin(u * TAU * (3.0 * freq_mult) - _song_time * (6.5 + float(layer) * 2.0)) * (4.0 + _sub_bass * 12.0 + _beat_pulse * 5.0) * edge

			for wp in _wave_pulses:
				var age := float(wp["age"])
				var max_age := float(wp["max_age"])
				var life_t := 1.0 - clampf(age / max_age, 0.0, 1.0)
				var origin_u := float(wp["origin_u"])
				var dist := absf(u - origin_u)
				var wave_front := age * 0.98
				var band := exp(-pow((dist - wave_front) * 9.5, 2.0))
				var ripple := cos((dist - wave_front) * 34.0 * freq_mult)
				var amp := float(wp["strength"]) * 40.0 * life_t * life_t * amp_scale
				y_off -= (band * (0.55 + 0.45 * ripple)) * amp

			y_off = clampf(y_off, -96.0, 26.0)
			pts[i] = Vector2(x, base_y + y_off)

		var col := accent
		var width := 2.2
		if layer == 0:
			col = Color(accent.r, accent.g, accent.b, 0.36 + _sub_bass * 0.24 + _hit_flash * 0.25)
			width = 8.5
		elif layer == 1:
			col = Color(hot_accent.r, hot_accent.g, hot_accent.b, 0.60 + _hit_flash * 0.34)
			width = 3.5
		else:
			col = Color(1.0, 0.98, 0.94, 0.78 + _hit_flash * 0.22)
			width = 1.6
		c.draw_polyline(pts, col, width, true)


# ---------------------------------------------------------------------------
# MONUMENTAL HORIZON LYRICS — Towering 300m Environmental Sky Architecture!
# Drawn right at the horizon BEHIND the cranes (Arc 1) and skyscrapers (Arc 2)
# so they feel 100% part of the world, captivate the eye, and never obstruct
# the highway below!
# ---------------------------------------------------------------------------

func _draw_horizon_lyrics(c: Control, w: float, h: float, horizon_px: float, accent: Color, hot_accent: Color) -> void:
	var scale_ui := h / 720.0
	var parallax_x := -_curve * 42.0 * scale_ui

	# Opening monumental horizon title during the 0..7.1s motorcycle engine ignition
	if _song_time >= 0.7 and _song_time <= 7.2:
		var t_in := clampf((_song_time - 0.7) / 1.4, 0.0, 1.0)
		var t_out := clampf((7.2 - _song_time) / 1.1, 0.0, 1.0)
		var a := minf(t_in, t_out)
		var rise := (1.0 - t_in) * 52.0 * scale_ui
		var y_hor := horizon_px - 36.0 * scale_ui + rise
		var sub_txt := "TRANSITION  ACTE 1  →  ACTE 2  ·  ROUTE D'AURORE"
		var sub_font := UiTheme.sans("bold")
		var sub_fsz := int(round(18.0 * scale_ui))
		var sub_sz := sub_font.get_string_size(sub_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, sub_fsz)
		var sub_pos := Vector2(w * 0.5 + parallax_x * 0.5 - sub_sz.x * 0.5, y_hor - 102.0 * scale_ui)
		c.draw_string(sub_font, sub_pos + Vector2(0.0, 2.0), sub_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, sub_fsz, Color(0.02, 0.015, 0.03, a * 0.90))
		c.draw_string(sub_font, sub_pos, sub_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, sub_fsz, Color(1.0, 0.88, 0.62, a * 0.96))
		_draw_monumental_word(c, UiTheme.sans("black"), "CHROMES AND BONES", Vector2(w * 0.5 + parallax_x, y_hor), int(round(92.0 * scale_ui)), Color(1.0, 0.97, 0.90, a), accent, hot_accent, true, false)
		return

	for cue in _lyrics:
		var t_start := float(cue["start"])
		var t_end := float(cue["end"])
		if _song_time < t_start or _song_time > t_end:
			continue
		var words: Array = cue.get("words", [])
		if words.is_empty():
			continue

		var mood := str(cue.get("mood", "chorus"))
		var is_monolith := mood == "monolith"
		var fade_out_dur := 1.15 if is_monolith else 0.58
		var phrase_fade_out := clampf((t_end - _song_time) / fade_out_dur, 0.0, 1.0)
		var dissolve_y := (1.0 - phrase_fade_out) * (-36.0 if is_monolith else -26.0) * scale_ui

		# Colossal glowing sky-flare & architectural light shafts strictly ABOVE the horizon for the final CHROMES AND BONES monolith!
		if is_monolith:
			var mono_in := clampf((_song_time - t_start) / 1.10, 0.0, 1.0)
			var mono_a := mono_in * phrase_fade_out
			var cx_sky := w * 0.5 + parallax_x * 0.65
			# Layered atmospheric cyan/magenta sky-band bloom strictly clipped to [0 .. horizon_px]
			for b in range(10):
				var frac := float(b) / 10.0
				var band_y := lerpf(horizon_px * 0.12, horizon_px, frac)
				var band_h := horizon_px * 0.11
				var glow_i := sin(frac * PI) * mono_a * 0.13
				c.draw_rect(Rect2(0.0, band_y, w * 0.55, minf(band_h, maxf(0.0, horizon_px - band_y))), Color(accent.r, accent.g, accent.b, glow_i))
				c.draw_rect(Rect2(w * 0.45, band_y, w * 0.55, minf(band_h, maxf(0.0, horizon_px - band_y))), Color(hot_accent.r, hot_accent.g, hot_accent.b, glow_i))
			# Monumental vertical light pillars beaming straight up into the sky behind the letters
			for k in range(-3, 4):
				var bx := cx_sky + float(k) * 165.0 * scale_ui
				var beam_col := accent if (k % 2 == 0) else hot_accent
				var bw := (64.0 if k == 0 else 34.0) * scale_ui
				c.draw_rect(Rect2(bx - bw * 0.5, 0.0, bw, horizon_px), Color(beam_col.r, beam_col.g, beam_col.b, mono_a * (0.11 if k == 0 else 0.065)))

		var reg_font := UiTheme.serif("bold") if mood == "outro" else UiTheme.sans("bold")
		var hero_font := UiTheme.serif("bold") if mood == "outro" else UiTheme.sans("black")
		var reg_size := int(round((54.0 if is_monolith else 34.0) * scale_ui))
		var hero_size := int(round((158.0 if is_monolith else (72.0 if mood == "outro" else (96.0 if mood == "impact" else 82.0))) * scale_ui))

		# Split into 1 or 2 dramatic horizon tiers (top tier = build-up, bottom tier anchored right on the horizon!)
		var lines: Array[Array] = []
		if words.size() <= 5:
			lines.append(words)
		else:
			var split_idx := int(ceil(float(words.size()) * 0.5))
			for k in range(maxi(2, split_idx - 1), mini(words.size() - 1, split_idx + 2)):
				if str(words[k - 1]["w"]).ends_with(",") or bool(words[k - 1]["hero"]):
					split_idx = k
					break
			lines.append(words.slice(0, split_idx))
			lines.append(words.slice(split_idx, words.size()))

		# Anchor monumental horizon lyrics so their base sits cleanly right behind the
		# skyline rooftops (cranes in Arc 1, skyscraper spires in Arc 2) — always 100% legible!
		var skyline_lift := 148.0 if is_monolith else lerpf(62.0, 186.0, _arc_blend)
		var bottom_tier_y := horizon_px - skyline_lift * scale_ui + dissolve_y
		var tier_gap := 82.0 * scale_ui

		for li in range(lines.size()):
			var line_words: Array = lines[li]
			var space_w := (14.0 if is_monolith else 20.0) * scale_ui
			var widths: PackedFloat32Array = PackedFloat32Array()
			widths.resize(line_words.size())
			var total_w := 0.0
			for wi in range(line_words.size()):
				var wd: Dictionary = line_words[wi]
				var is_hero := bool(wd.get("hero", false))
				var fnt := hero_font if is_hero else reg_font
				var fsz := hero_size if is_hero else reg_size
				var ww := fnt.get_string_size(str(wd["w"]), HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
				widths[wi] = ww
				total_w += ww + (space_w if wi > 0 else 0.0)

			# Scale down gently only if a very wide line exceeds viewport span (93% keeps outer monolith bloom unclipped!)
			var max_span := 0.93 if is_monolith else 0.90
			var fit_scale := minf(1.0, (w * max_span) / maxf(1.0, total_w))
			total_w *= fit_scale
			var cursor_x := (w - total_w) * 0.5 + parallax_x
			var line_y := bottom_tier_y - float(lines.size() - 1 - li) * tier_gap

			for wi in range(line_words.size()):
				var wd: Dictionary = line_words[wi]
				var wt := float(wd["t"])
				var ww := widths[wi] * fit_scale
				var word_cx := cursor_x + ww * 0.5
				cursor_x += ww + space_w * fit_scale

				var dt_word := _song_time - wt
				if dt_word < -0.12:
					continue
				var in_dur := 0.68 if is_monolith else 0.24
				var w_in := clampf((dt_word + 0.12) / in_dur, 0.0, 1.0)
				var ease_out := 1.0 - pow(1.0 - w_in, 3.0)
				var alpha := clampf(w_in * 1.4, 0.0, 1.0) * phrase_fade_out
				if alpha <= 0.01:
					continue

				var is_hero := bool(wd.get("hero", false))
				var fnt := hero_font if is_hero else reg_font
				var base_fsz := float(hero_size if is_hero else reg_size) * fit_scale
				# Monumental scale rise from behind the horizon + subtle sub-bass swell
				var swell := ((_beat_pulse * 4.0 + _sub_bass * 8.0) if is_monolith else (_beat_pulse * 5.0 + _sub_bass * 5.0)) * scale_ui if is_hero else 0.0
				var fsz := maxi(16, int(round(base_fsz + swell)))
				var rise_dist := (115.0 if is_hero else 72.0) if is_monolith else (44.0 if is_hero else 22.0)
				var rise_y := (1.0 - ease_out) * rise_dist * scale_ui
				var word_y_off := (-34.0 * scale_ui) if (is_monolith and not is_hero) else 0.0

				var text_col := Color(1.0, 0.97, 0.88, alpha) if is_hero else Color(0.95, 0.92, 0.85, alpha * 0.90)
				if is_monolith:
					text_col = Color(0.96, 1.0, 1.0, alpha) if is_hero else Color(0.86, 0.98, 1.0, alpha)
				elif _arc_blend > 0.45 or mood == "outro":
					text_col = Color(0.86, 0.99, 1.0, alpha) if is_hero else Color(0.76, 0.92, 0.98, alpha * 0.88)

				_draw_monumental_word(c, fnt, str(wd["w"]), Vector2(word_cx, line_y + rise_y + word_y_off), fsz, text_col, accent, hot_accent, is_hero, is_monolith)
		break


func _draw_monumental_word(c: Control, font: Font, text_val: String, center_pos: Vector2, font_size: int, col: Color, accent: Color, hot_accent: Color, is_hero: bool, is_monolith: bool = false) -> void:
	var a := col.a
	if a <= 0.01:
		return
	var sz := font.get_string_size(text_val, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var draw_pos := Vector2(center_pos.x - sz.x * 0.5, center_pos.y)

	if is_monolith and is_hero:
		# Colossal 3D architectural obsidian extrusion & dark halo behind the giant chrome letters
		var rim_deep := Color(0.015, 0.02, 0.04, a * 0.92)
		for off: Vector2 in [
			Vector2(-6.0, 6.0), Vector2(6.0, 6.0), Vector2(0.0, 9.0), Vector2(0.0, -4.5),
			Vector2(-7.0, 0.0), Vector2(7.0, 0.0), Vector2(-4.0, -4.0), Vector2(4.0, -4.0),
		]:
			c.draw_string(font, draw_pos + off, text_val, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, rim_deep)

		# Triple-layer colossal volumetric neon bloom (cyan / magenta chromatic split + top sky glow)
		var split := 6.5 + _sub_bass * 4.5
		c.draw_string(font, draw_pos + Vector2(-split * 2.7, -2.0), text_val, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(accent.r, accent.g, accent.b, a * 0.22))
		c.draw_string(font, draw_pos + Vector2(split * 2.7, -2.0), text_val, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(hot_accent.r, hot_accent.g, hot_accent.b, a * 0.20))
		c.draw_string(font, draw_pos + Vector2(0.0, -split * 1.4), text_val, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(accent.r, accent.g, accent.b, a * 0.28))
		c.draw_string(font, draw_pos + Vector2(-split * 1.6, 0.0), text_val, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(accent.r, accent.g, accent.b, a * 0.52))
		c.draw_string(font, draw_pos + Vector2(split * 1.6, 0.0), text_val, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(hot_accent.r, hot_accent.g, hot_accent.b, a * 0.48))
		c.draw_string(font, draw_pos + Vector2(-split * 0.75, 0.0), text_val, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(accent.r, accent.g, accent.b, a * 0.78))
		c.draw_string(font, draw_pos + Vector2(split * 0.75, 0.0), text_val, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(hot_accent.r, hot_accent.g, hot_accent.b, a * 0.72))

		# Radiant molten-chrome core fill
		c.draw_string(font, draw_pos, text_val, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, col)

		# Architectural holographic scanline ribs strictly inside glyph cap-height
		var cap_h := float(font_size) * 0.72
		var scan_col := Color(0.03, 0.11, 0.22, a * 0.26)
		var sy := center_pos.y - cap_h
		while sy < center_pos.y:
			c.draw_line(Vector2(draw_pos.x, sy), Vector2(draw_pos.x + sz.x, sy), scan_col, 2.0)
			sy += 7.5
		return

	if is_hero:
		# Deep dark architectural rim so the giant lettering pops with 100% contrast against any sky!
		var rim := Color(0.03, 0.025, 0.04, a * 0.86)
		for off: Vector2 in [Vector2(-3.5, 3.5), Vector2(3.5, 3.5), Vector2(0.0, 5.0), Vector2(0.0, -2.5)]:
			c.draw_string(font, draw_pos + off, text_val, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, rim)

		# Wide luminous sky-bloom + chromatic split glow (amber/crimson in Arc 1, cyan/magenta in Arc 2)
		var split := 4.0 + _sub_bass * 3.0
		c.draw_string(font, draw_pos + Vector2(-split * 1.9, 0.0), text_val, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(accent.r, accent.g, accent.b, a * 0.24))
		c.draw_string(font, draw_pos + Vector2(split * 1.9, 0.0), text_val, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(hot_accent.r, hot_accent.g, hot_accent.b, a * 0.22))
		c.draw_string(font, draw_pos + Vector2(-split, 0.0), text_val, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(accent.r, accent.g, accent.b, a * 0.62))
		c.draw_string(font, draw_pos + Vector2(split, 0.0), text_val, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(hot_accent.r, hot_accent.g, hot_accent.b, a * 0.54))

		# Luminous monolithic fill
		c.draw_string(font, draw_pos, text_val, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, col)

		# Subtle holographic scanline slices strictly within glyph cap-height (zero box artifact!)
		var cap_h := float(font_size) * 0.72
		var scan_col := Color(0.04, 0.10, 0.18, a * (0.12 + _arc_blend * 0.14))
		var sy := center_pos.y - cap_h
		while sy < center_pos.y:
			c.draw_line(Vector2(draw_pos.x, sy), Vector2(draw_pos.x + sz.x, sy), scan_col, 1.4)
			sy += 6.0
	else:
		# Crisp high-contrast supporting horizon word
		var rim_s := Color(0.02, 0.02, 0.04, a * 0.85)
		c.draw_string(font, draw_pos + Vector2(-2.0, 2.0), text_val, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, rim_s)
		c.draw_string(font, draw_pos + Vector2(2.0, 2.0), text_val, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, rim_s)
		c.draw_string(font, draw_pos + Vector2(0.0, -1.5), text_val, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(accent.r, accent.g, accent.b, a * (0.55 if is_monolith else 0.35)))
		c.draw_string(font, draw_pos, text_val, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, col)


func _draw_seamless_skyline(c: Control, key: String, bottom_y: float, strip_h: float, scroll_x: float, alpha: float, offset: Vector2) -> void:
	if alpha <= 0.01:
		return
	var tex: Texture2D = _textures.get(key, null)
	if tex == null:
		return
	var w := c.size.x
	var tw := strip_h * (float(tex.get_width()) / maxf(1.0, float(tex.get_height())))
	if tw < 10.0:
		return
	var x := -fposmod(scroll_x, tw)
	var tint := Color(1, 1, 1, alpha)
	while x < w + tw:
		c.draw_texture_rect(tex, Rect2(x + offset.x, bottom_y - strip_h + offset.y, tw + 1.0, strip_h), false, tint)
		x += tw


# ---------------------------------------------------------------------------
# 24-Frame Progressive Motorcycle & Rider (plan1.png!)
# - Maps exact Spring-Lerp lateral velocity (_bike_vx) to left/right lean frames
#   (L1 Col 1-6 left, L2 Col 1-6 right, including Col 6 straightening recovery!).
# - Micro-tilt sprite rotation around rear tire pivot (clamped ±0.12 rad).
# - Stunts: Jump, Land, Boost, Brake, Overdrive & Victory celebration!
# ---------------------------------------------------------------------------

func _draw_rider(c: Control, w: float, h: float, hit_cx: float, hit_y_px: float, hit_hw: float, _shake_off: Vector2) -> void:
	var scale_ui := h / 720.0
	var bike_screen_x := hit_cx + _bike_x * hit_hw * ROAD_X_SCALE
	var jump_arc := 0.0
	if _jump_timer > 0.0:
		var jt := 1.0 - (_jump_timer / maxf(0.1, _jump_duration))
		var peak_h := 152.0 if _super_jump else (82.0 if _snare_hop else 98.0)
		jump_arc = sin(jt * PI) * peak_h * scale_ui
	# Rear tire stays firmly planted on the road (zero fake vertical beat-hopping!)
	var beat_bob := 0.0
	var base_y := hit_y_px + 12.0 * scale_ui

	var takeoff_flame := _jump_timer > _jump_duration * 0.78

	# Crisp single-sprite progressive pose selection (ZERO ghosting, ZERO 11/15Hz flickering!)
	var sprite_key := "bike_neutral"
	if _ended:
		sprite_key = "bike_victory"
	elif _brake_timer > 0.0:
		sprite_key = "bike_brake"
	elif takeoff_flame:
		sprite_key = "bike_boost"
	elif _jump_timer > 0.0:
		sprite_key = "bike_jump"
	elif _land_timer > 0.0:
		sprite_key = "bike_land"
	elif _bike_lean_level < 0:
		match _bike_lean_level:
			-4: sprite_key = "bike_left_drift"
			-3: sprite_key = "bike_left_3"
			-2: sprite_key = "bike_left_2"
			_: sprite_key = "bike_left_1"
	elif _bike_lean_level > 0:
		match _bike_lean_level:
			4: sprite_key = "bike_right_drift"
			3: sprite_key = "bike_right_3"
			2: sprite_key = "bike_right_2"
			_: sprite_key = "bike_right_1"
	elif _hyper_timer > 0.0 and not _ended:
		sprite_key = "bike_boost"
	else:
		sprite_key = "bike_neutral"

	# Grounded dark contact shadow + smooth road glow directly beneath rear tire
	var sh_sc := lerpf(1.0, 0.48, clampf(jump_arc / (98.0 * scale_ui), 0.0, 1.0))
	var sh_rx := 54.0 * sh_sc * (w / 1280.0)
	var sh_ry := 13.0 * sh_sc * scale_ui
	_draw_ellipse(c, Vector2(bike_screen_x, base_y - 2.0 * scale_ui), sh_rx, sh_ry, Color(0, 0, 0, 0.52))

	var glow := UiTheme.AMBER.lerp(UiTheme.CYAN, _arc_blend)
	var glow_a := 0.22 + _beat_pulse * 0.14 + _sub_bass * 0.16 + (0.20 if (_boost_timer > 0.0 or _riding_slide) else 0.0)
	_draw_ellipse(c, Vector2(bike_screen_x, base_y - 2.0 * scale_ui), (44.0 + _beat_pulse * 12.0) * (w / 1280.0), (10.0 + _beat_pulse * 3.5) * scale_ui, Color(glow.r, glow.g, glow.b, glow_a))

	# Crisp single-pass draw: constant physical pixel scale + exact body center/ground pivot + smooth residual tilt!
	var tex: Texture2D = _textures.get(sprite_key, _textures.get("bike_neutral", null))
	if tex != null:
		var px_scale := (204.0 / BIKE_REF_HEIGHT_PX) * scale_ui
		var tw := float(tex.get_width()) * px_scale
		var th := float(tex.get_height()) * px_scale
		var piv: Vector2 = BIKE_BODY_PIVOT.get(sprite_key, Vector2(0.50, 0.966))
		var tint := Color(1, 1, 1, 1)
		if _invuln_timer > 0.0 and int(floor(_song_time * 16.0)) % 2 == 0:
			tint = Color(1.0, 0.55, 0.55, 0.80)

		var wheel_pivot := Vector2(bike_screen_x, base_y - jump_arc + beat_bob)
		var cam_pivot := Vector2(w * 0.5, HORIZON_Y * h)
		var cam_t := Transform2D(-_cam_roll, cam_pivot - cam_pivot.rotated(-_cam_roll))
		var bike_t := cam_t * Transform2D(_bike_rotation, wheel_pivot)
		c.draw_set_transform_matrix(bike_t)
		c.draw_texture_rect(tex, Rect2(-tw * piv.x, -th * piv.y, tw, th), false, tint)
		c.draw_set_transform_matrix(cam_t)


func _draw_fx(c: Control, w: float, h: float, hit_cx: float, hit_y_px: float, hit_hw: float, accent: Color, hot_accent: Color) -> void:
	# Subtle ambient embers (Arc 1) -> cyber-sparks (Arc 2) kept gently peripheral
	for m in _ambient_motes:
		var u := float(m["u"])
		var v := float(m["v"])
		# Keep the central sightline ahead of the motorcycle completely clear!
		if v > HORIZON_Y and u > 0.28 and u < 0.72:
			continue
		var mcol := accent.lerp(hot_accent, 0.35)
		var ma := 0.24 + _sub_bass * 0.24
		c.draw_circle(Vector2(u * w, v * h), float(m["size"]), Color(mcol.r, mcol.g, mcol.b, ma))

	# Compact sparks strictly around rear tire / hit line (never obscuring road ahead!)
	for p in _particles:
		var alpha := clampf(float(p["life"]) / float(p["max_life"]), 0.0, 1.0) * 0.72
		var col: Color = p["color"]
		var pos := Vector2(hit_cx + float(p["x"]) * hit_hw * ROAD_X_SCALE, hit_y_px - 6.0 + float(p["y"]))
		c.draw_circle(pos, float(p["size"]) * alpha, Color(col.r, col.g, col.b, alpha))


func _draw_ellipse(c: Control, center: Vector2, rx: float, ry: float, col: Color) -> void:
	if rx < 0.5 or ry < 0.5:
		return
	var pts := PackedVector2Array()
	pts.resize(20)
	for i in range(20):
		var a := float(i) * TAU / 20.0
		pts[i] = Vector2(center.x + cos(a) * rx, center.y + sin(a) * ry)
	c.draw_colored_polygon(pts, col)


func _draw_ellipse_ring(c: Control, center: Vector2, rx: float, ry: float, col: Color, width: float) -> void:
	var pts := PackedVector2Array()
	pts.resize(25)
	for i in range(25):
		var a := float(i) * TAU / 24.0
		pts[i] = Vector2(center.x + cos(a) * rx, center.y + sin(a) * ry)
	c.draw_polyline(pts, col, width, true)


func _mono_label(text_val: String, font_size: int, col: Color) -> Label:
	var lbl := Label.new()
	lbl.text = text_val
	lbl.add_theme_font_override("font", UiTheme.mono("bold"))
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", col)
	return lbl


class MotoCanvas extends Control:
	var owner_view: MotoTransitionView = null

	func _draw() -> void:
		if owner_view != null:
			owner_view._render_scene(self)
