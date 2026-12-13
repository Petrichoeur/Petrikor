class_name MoeRhythmView
extends Control

## Événement rythmique « MIXTURE OF EXPERTS » — Auto-Fire Rythmique × Space Invaders (4 colonnes)
## - Contrôles purement positionnels : Q·S·D·F (ou 1-4 / Clic), ←/→, ET Manette (Stick / Croix / LB-RB)
## - Tir automatique déclenché à 0.0 ms dès qu'on est placé devant la note au bon moment
## - Synchro directe sur les attaques réelles de mixofexpert.mp3 + Lasers dorés sur les chœurs
## - Difficulté croissante en 5 niveaux (vitesse de défilement, fenêtres de timing, Boss Top-2 Gating)
## - Paroles stylisées mot-à-mot projetées directement sur la piste sous les notes (zéro bandeau en bas)

signal finished(result: Dictionary)

const CONFIG_PATH := "res://moe/moe_config.json"
const TELEMETRY_PATH := "res://data/mixofexpert_audio.json"
const TRACK_FALLBACK := "res://assets/music/mixofexpert.mp3"
const BG_SEAMLESS_PATH := "res://assets/moe/background_seamless.png"
const BG_FALLBACK_PATH := "res://assets/moe/background.jpeg"

const LANE_COUNT := 4
const MAX_HP := 8
const BUNKER_MAX_HP := 3
const OVERHEAT_DURATION := 0.55
const DRAFTER_THRESHOLD := 12
const DRAFTER_GAIN_MULT := 2

# Perspective highway normalized vertical anchors (Boss zone above unclipped, compact central runway)
const BOSS_Y_NORM := 0.148
const FRONT_Y_NORM := 0.275
const HIGHWAY_TOP_Y := 0.275
const HIT_Y_NORM := 0.790
const BUNKER_Y_NORM := 0.856
const PLAYER_Y_NORM := 0.916

const DEFAULT_MUSIC_DB := -8.0
const DEFAULT_DIFFICULTY := "auditeur"

const DIFFICULTY_FALLBACK := {
	"auditeur": {
		"label": "AUDITEUR", "max_hp": 8, "bunker_hp": 3,
		"window_mult": 1.0, "speed": 1.04, "drop_chance": 0.0, "rank_s": true,
	},
	"confort": {
		"label": "CONFORT", "max_hp": 12, "bunker_hp": 4,
		"window_mult": 1.18, "speed": 0.94, "drop_chance": 0.0, "rank_s": false,
	},
}

# Iconic 4-lane neon colors mapped to the 4 musical stems & 4 adjacent keys (Q·S·D·F)!
const LANE_COLORS: Array[Color] = [
	Color("22e5ff"), # Lane 0 : Cyan électrique (Q / 1) — Basse & Kick (CODE)
	Color("38f99a"), # Lane 1 : Émeraude néon (S / 2) — Shamisen & Arp (MATHS)
	Color("ffb830"), # Lane 2 : Ambre doré (D / 3)      — Snare & Lead (VISION)
	Color("ff3ea5"), # Lane 3 : Magenta plasma (F / 4)  — Voix & Chœurs (AUDIO)
]
const LANE_LABELS: Array[String] = ["Q", "S", "D", "F"]
const LANE_STEM_SHORT: Array[String] = ["BASSE", "ARP", "LEAD", "CHŒUR"]

const EXPERT_PROFILES := {
	"code":   {"hp": 14, "idle": "code_idle",   "act": "code_salvo",  "shot": "eshot_code",   "score": 450, "tag": "CODE"},
	"maths":  {"hp": 14, "idle": "maths_idle",  "act": "maths_fan",   "shot": "eshot_maths",  "score": 480, "tag": "MATHS"},
	"vision": {"hp": 14, "idle": "vision_idle", "act": "vision_laser","shot": "eshot_vision", "score": 520, "tag": "VISION"},
	"audio":  {"hp": 15, "idle": "audio_idle",  "act": "audio_wave",  "shot": "eshot_audio",  "score": 540, "tag": "AUDIO"},
	"lang":   {"hp": 13, "idle": "lang_idle",   "act": "lang_fire",   "shot": "eshot_lang",   "score": 460, "tag": "LANG"},
	"drone":  {"hp": 10, "idle": "drone_0",     "act": "drone_2",     "shot": "eshot_code",   "score": 320, "tag": "DRONE"},
}

var _config: Dictionary = {}
var _telemetry: Dictionary = {}
var _bpm_timeline: Array = []
var _lyrics_timeline: Array = []
var _wave_script: Array = []
var _beat_times: Array[float] = []
var _top2_schedule: Array = []
var _energy_20hz: Array = []
var _eq8_20hz: Array = []
var _note_chart: Array = []

var _duration_sec: float = 149.96
var _master_bpm: float = 106.0
var _beat_phase: float = 0.0
var _beat_period: float = 60.0 / 106.0
var _config_offset_sec: float = 0.0
var _user_offset_ms: float = 0.0
var _perfect_win: float = 0.076
var _good_win: float = 0.142
var _difficulty: String = DEFAULT_DIFFICULTY
var _preset: Dictionary = {}
var _bunker_max_hp: int = BUNKER_MAX_HP
var _music_db: float = DEFAULT_MUSIC_DB
var _best_score: int = 0
var _new_record: bool = false
var _settings: Dictionary = {}
var _manual_hits: int = 0

# Drafter Parallelism streak state (electric inter-key arcs + 2x gains!)
var _drafter_active: bool = false
var _drafter_banner_timer: float = 0.0
var _drafter_pulse: float = 0.0

# Visual layers: _bg_canvas -> _play_canvas (highway lyrics underneath notes -> notes -> experts -> player) -> _hud
var _bg_canvas: Control
var _play_canvas: Control
var _hud: Control

var _lbl_phase: Label
var _lbl_score: Label
var _lbl_combo: Label
var _lbl_acc: Label
var _btn_exit: Button
var _overlay: Control
var _overlay_box: VBoxContainer

# Pause & calibration overlays
var _pause_overlay: Control
var _pause_box: VBoxContainer
var _pause_mode_btn: Button
var _pause_volume: HSlider
var _pause_volume_lbl: Label
var _calib_overlay: Control
var _calib_canvas: Control
var _calib_slider: HSlider
var _calib_offset_lbl: Label
var _calib_status_lbl: Label

var _music_player: AudioStreamPlayer
var _calib_player: AudioStreamPlayer
var _music_duck_timer: float = 0.0

var _textures: Dictionary = {}
var _bg_tex: Texture2D

# Runtime state
var _standalone: bool = false
var _autoplay_audio: bool = true
var _setup_pending: bool = false
var _on_done: Callable = Callable()
var _active: bool = false
var _ended: bool = false
var _boot_timer: float = 0.0
var _song_time: float = 0.0
var _fallback_clock: float = 0.0
var _music_started: bool = false
var _bg_scroll_px: float = 0.0
var _hit_stop_timer: float = 0.0
var _shake_mag: float = 0.0
var _overdrive_flash: float = 0.0

# Audio clock: monotonic, sample-anchored, calibrated.
var _paused: bool = false
var _calibration_open: bool = false
var _clock_ready: bool = false
var _clock_start_usec: int = 0
var _calib_time: float = 0.0
var _dbg_raw: float = 0.0
var _dbg_target: float = 0.0
var _dbg_err: float = 0.0
var _dbg_latency: float = 0.0
var _show_debug: bool = false
var _debug_seek_sec: float = -1.0
var _allow_focus_pause: bool = true
var _debug_open_calib: bool = false
var _quit_confirm: bool = false
var _pause_quit_btn: Button

# Real-beat tracking
var _last_beat_idx: int = -1
var _beat_pulse: float = 0.0
var _downbeat_pulse: float = 0.0
var _current_phase_idx: int = 0
var _current_bpm: float = 106.0
var _current_accent: Color = Color("22e5ff")
var _current_scroll_mult: float = 1.0
var _current_lead_sec: float = 1.42
var _current_sub: float = 0.0
var _current_rms: float = 0.0
var _current_eq8: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]

# Visual musical feedback (no extra sound: the world is the instrument).
var _lane_energy: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _lane_pitch: Array[int] = [0, 0, 0, 0]
var _judge_text: String = ""
var _judge_detail: String = ""
var _judge_color: Color = Color("22e5ff")
var _judge_life: float = 0.0
var _judge_max_life: float = 0.55
var _judge_lane: int = 1
var _toast_text: String = ""
var _toast_color: Color = Color("22e5ff")
var _toast_life: float = 0.0
var _toast_max_life: float = 1.35

# Player discrete 4-lane state
var _player_lane: int = 1
var _player_visual_lane: float = 1.0
var _last_lane_dir: int = 0
var _lane_snap_anim: float = 0.0
var _hp: int = MAX_HP
var _max_hp: int = MAX_HP
var _shield_timer: float = 0.0
var _shield_hit_timer: float = 0.0
var _invuln_timer: float = 0.0
var _glitch_timer: float = 0.0
var _shoot_anim_timer: float = 0.0
var _heat: float = 0.0
var _overheated: bool = false
var _reload_timer: float = 0.0
var _mult_timer: float = 0.0
var _overdrive_timer: float = 0.0
var _fire_held: bool = false
var _joy_fire_held: bool = false
var _joy_rt_held: bool = false
var _joy_stick_dir: int = 0
var _held_lane_key: int = -1
var _lane_key_down: Array[bool] = [false, false, false, false]
var _buffered_fire_lane: int = -1
var _buffered_fire_timer: float = 0.0
var _lane_flash: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _lane_hit_beam: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _lane_miss_flash: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _lane_telegraph: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _lane_lockon: Array[float] = [0.0, 0.0, 0.0, 0.0]

# Active sustained Hold note index (-1 if none)
var _active_hold_idx: int = -1
var _hold_tick_accum: float = 0.0
var _hold_beam_power: float = 0.0

# Rhythm chart & scoring
var _notes: Array[Dictionary] = []
var _score: int = 0
var _combo: int = 0
var _max_combo: int = 0
var _perfect_hits: int = 0
var _good_hits: int = 0
var _offbeat_shots: int = 0
var _missed_notes: int = 0
var _experts_defeated: int = 0
var _total_judged: int = 0

# 4-Column Space Invaders roster + Boss
var _wave_idx: int = -1
var _wave_banner_text: String = ""
var _wave_banner_timer: float = 0.0
var _expert_badge_timer: float = 0.0
var _columns: Array[Dictionary] = []
var _boss: Dictionary = {}
var _boss_core_broken: bool = false
var _finale_exploded: bool = false
var _gated_lanes: Array[int] = []
var _bunkers: Array[Dictionary] = []
var _player_shots: Array[Dictionary] = []
var _vfx: Array[Dictionary] = []
var _popups: Array[Dictionary] = []
var _particles: Array[Dictionary] = []

var _rng := RandomNumberGenerator.new()


static func load_config() -> Dictionary:
	if not FileAccess.file_exists(CONFIG_PATH):
		return {}
	var txt := FileAccess.get_file_as_string(CONFIG_PATH)
	var parsed: Variant = JSON.parse_string(txt)
	return parsed if parsed is Dictionary else {}


static func compute_accuracy(perfect_hits: int, good_hits: int, total_shots: int) -> float:
	if total_shots <= 0:
		return 0.0
	var weighted := float(maxi(0, perfect_hits)) + float(maxi(0, good_hits)) * 0.65
	return clampf((weighted / float(total_shots)) * 100.0, 0.0, 100.0)


static func compute_rhythm_ratio(perfect_hits: int, good_hits: int, total_shots: int) -> float:
	return compute_accuracy(perfect_hits, good_hits, total_shots) / 100.0


static func compute_rhythm_pct(perfect_hits: int, good_hits: int, total_shots: int) -> int:
	return int(round(compute_accuracy(perfect_hits, good_hits, total_shots)))


static func resolve_preset(config: Dictionary, key: String) -> Dictionary:
	var chosen := key if DIFFICULTY_FALLBACK.has(key) else DEFAULT_DIFFICULTY
	var merged: Dictionary = DIFFICULTY_FALLBACK[chosen].duplicate(true)
	var presets: Dictionary = config.get("DIFFICULTY_PRESETS", {})
	var custom: Dictionary = presets.get(chosen, {})
	for k in custom.keys():
		merged[k] = custom[k]
	return merged


static func lead_for_timeline(timeline: Array, t: float, fallback: float = 1.32) -> float:
	var lead := fallback
	for seg_v in timeline:
		if seg_v is Dictionary:
			var seg: Dictionary = seg_v
			if t >= float(seg.get("t_start", 0.0)):
				lead = float(seg.get("lead_sec", lead))
	return lead


static func pick_active_lyric_cue(cues: Array, t: float) -> Dictionary:
	# Several cues overlap in the source data (notably the final chorus).
	# The latest cue that has started must win, otherwise a long overlapping
	# phrase can hide the next verse forever.
	var best: Dictionary = {}
	var best_start := -INF
	for cue_v in cues:
		if not (cue_v is Dictionary):
			continue
		var cue: Dictionary = cue_v
		var start := float(cue.get("t_start", 0.0))
		if t < start - 0.18:
			continue
		var words: Array = cue.get("words", [])
		var last_word := start
		for word_v in words:
			if word_v is Dictionary:
				last_word = maxf(last_word, float(word_v.get("t", start)))
		var tail := 1.20 if str(cue.get("section", "")).to_upper() == "OUTRO" else 0.95
		var end := maxf(last_word + tail, float(cue.get("t_end", last_word + tail)))
		# Keep the cue alive only while a word is still relevant. Long
		# instrumental gaps should clear the rail instead of freezing text.
		if t > last_word + tail:
			continue
		if start > best_start:
			best = cue
			best_start = start
	return best


func _build_beat_grid() -> Array[float]:
	var grid: Array[float] = []
	var t := _beat_phase
	var stop := maxf(_beat_phase + 1.0, _duration_sec - 1.0)
	while t <= stop:
		grid.append(snappedf(t, 0.0001))
		t += _beat_period
	return grid


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	_rng.seed = 20260412
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--moe-seek="):
			_debug_seek_sec = maxf(0.0, float(arg.get_slice("=", 1)))
		elif arg == "--moe-no-focus-pause":
			_allow_focus_pause = false
		elif arg == "--moe-calib":
			_debug_open_calib = true
	_load_data()
	_load_assets()
	_build_ui()
	set_process(true)
	if _setup_pending:
		_setup_pending = false
		_btn_exit.text = "PAUSE"
		_reset_and_launch()


func _load_data() -> void:
	_config = load_config()
	_settings = SaveManager.load_settings()
	_duration_sec = float(_config.get("TRACK_DURATION_SEC", 149.96))
	_master_bpm = float(_config.get("MASTER_BPM", 106.0))
	_beat_phase = float(_config.get("BEAT_PHASE_SEC", 0.0))
	_beat_period = float(_config.get("BEAT_PERIOD_SEC", 60.0 / maxf(1.0, _master_bpm)))
	_config_offset_sec = float(_config.get("AUDIO_OFFSET_MS", 0.0)) / 1000.0
	_user_offset_ms = float(_settings.get("moe_audio_offset_ms", 0.0))
	_music_db = clampf(float(_settings.get("moe_music_db", DEFAULT_MUSIC_DB)), -40.0, -2.0)
	_best_score = int(_settings.get("moe_best_score", 0))
	_difficulty = str(_settings.get("moe_difficulty", DEFAULT_DIFFICULTY))
	if not DIFFICULTY_FALLBACK.has(_difficulty):
		_difficulty = DEFAULT_DIFFICULTY
	_preset = resolve_preset(_config, _difficulty)
	_max_hp = int(_preset.get("max_hp", MAX_HP))
	_hp = _max_hp
	_bunker_max_hp = int(_preset.get("bunker_hp", BUNKER_MAX_HP))

	var wins: Dictionary = _config.get("TIMING_WINDOWS_MS", {})
	_perfect_win = float(wins.get("perfect", 120.0)) / 1000.0
	_good_win = float(wins.get("good", 210.0)) / 1000.0
	_bpm_timeline = _config.get("BPM_TIMELINE", [])
	_lyrics_timeline = _config.get("LYRICS_TIMELINE", [])
	_wave_script = _config.get("WAVE_SCRIPT", [])

	if FileAccess.file_exists(TELEMETRY_PATH):
		var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(TELEMETRY_PATH))
		if raw is Dictionary:
			_telemetry = raw
			_energy_20hz = _telemetry.get("energy_20hz", [])
			_eq8_20hz = _telemetry.get("eq8_20hz", [])
			_note_chart = _telemetry.get("note_chart", [])
			_top2_schedule = _telemetry.get("top2_schedule", [])
			_beat_times.clear()
			for bt_v in _telemetry.get("beat_times", []):
				_beat_times.append(float(bt_v))

	# Safety net: if a project is opened with stale telemetry, build the
	# musical grid from the config instead of showing an empty beat layer.
	if _beat_times.size() < 64:
		_beat_times = _build_beat_grid()


func _load_assets() -> void:
	if ResourceLoader.exists(BG_SEAMLESS_PATH):
		_bg_tex = load(BG_SEAMLESS_PATH) as Texture2D
	elif ResourceLoader.exists(BG_FALLBACK_PATH):
		_bg_tex = load(BG_FALLBACK_PATH) as Texture2D

	var dir := DirAccess.open("res://assets/moe")
	if dir != null:
		dir.list_dir_begin()
		var fname := dir.get_next()
		while fname != "":
			if not dir.current_is_dir() and fname.ends_with(".png") and fname != "background_seamless.png":
				var key := fname.get_basename()
				var tex := load("res://assets/moe/" + fname) as Texture2D
				if tex != null:
					_textures[key] = tex
			fname = dir.get_next()
		dir.list_dir_end()


func _silence_all_other_music() -> void:
	Music.stop(0.0)
	if not is_inside_tree():
		return
	var root := get_tree().root
	if root == null:
		return
	var q: Array[Node] = [root]
	while not q.is_empty():
		var n: Node = q.pop_front()
		if not is_instance_valid(n) or n.is_queued_for_deletion():
			continue
		if n is AudioStreamPlayer and n != _music_player and n != _calib_player:
			var ap := n as AudioStreamPlayer
			ap.stop()
			if str(ap.name).begins_with("MusicPlayer"):
				ap.queue_free()
		for ch in n.get_children():
			if is_instance_valid(ch) and not ch.is_queued_for_deletion():
				q.append(ch)


func _exit_tree() -> void:
	if _music_player != null:
		_music_player.stop()
	if _calib_player != null:
		_calib_player.stop()


func _build_ui() -> void:
	# Layer 1: Full-bleed seamless background + perspective highway base + side beat props
	_bg_canvas = Control.new()
	_bg_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg_canvas.draw.connect(_on_draw_bg)
	add_child(_bg_canvas)

	# Layer 2: Gameplay canvas (highway lyrics strictly beneath notes -> 3D notes & choir lasers -> Experts -> Boss -> Bunkers -> Player -> Cockpit)
	_play_canvas = Control.new()
	_play_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_play_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_play_canvas.draw.connect(_on_draw_play)
	add_child(_play_canvas)

	# Layer 3: Minimal non-intrusive top & bottom HUD bar
	_hud = Control.new()
	_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hud)

	var top_margin := MarginContainer.new()
	top_margin.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_margin.add_theme_constant_override("margin_left", 44)
	top_margin.add_theme_constant_override("margin_right", 44)
	top_margin.add_theme_constant_override("margin_top", 10)
	top_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(top_margin)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 12)
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_margin.add_child(top_row)

	var left_pill := PanelContainer.new()
	left_pill.add_theme_stylebox_override("panel", _hud_panel_style(Color("22e5ff")))
	top_row.add_child(left_pill)
	_lbl_phase = _mono_label("MIXTURE OF EXPERTS · 0:00 / 2:30", 13, Color("22e5ff"))
	left_pill.add_child(_lbl_phase)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.set_meta("ui_spacer", true)
	top_row.add_child(spacer)

	var stat_pill := PanelContainer.new()
	stat_pill.add_theme_stylebox_override("panel", _hud_panel_style(Color("ffb830")))
	top_row.add_child(stat_pill)
	var stat_box := HBoxContainer.new()
	stat_box.add_theme_constant_override("separation", 14)
	stat_pill.add_child(stat_box)
	_lbl_score = _mono_label("000000", 15, UiTheme.TEXT)
	_lbl_combo = _mono_label("×1", 15, Color("ffb830"))
	_lbl_acc = _mono_label("FLUX --%", 13, UiTheme.TEXT_MUTED)
	stat_box.add_child(_lbl_score)
	stat_box.add_child(_lbl_combo)
	stat_box.add_child(_lbl_acc)

	_btn_exit = UiTheme.button("PAUSE", 13)
	_btn_exit.custom_minimum_size = Vector2(96, 36)
	_btn_exit.focus_mode = Control.FOCUS_NONE
	_btn_exit.pressed.connect(_open_pause)
	top_row.add_child(_btn_exit)

	# The old persistent bottom hint is gone: the highway's karaoke rail now
	# hosts onboarding hints, live lyrics and the outro, below the hit line.

	# Result overlay (hidden during run)
	_overlay = ColorRect.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.color = Color(0.02, 0.03, 0.06, 0.88)
	_overlay.visible = false
	add_child(_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(540, 0)
	card.add_theme_stylebox_override("panel", _hud_panel_style(Color("22e5ff"), 26))
	center.add_child(card)

	_overlay_box = VBoxContainer.new()
	_overlay_box.add_theme_constant_override("separation", 12)
	_overlay_box.set_meta("ui_spacer", true)
	card.add_child(_overlay_box)

	_build_pause_overlay()
	_build_calibration_overlay()

	# Dedicated AudioStreamPlayer on a protected music bus (pure music: zero synthetic SFX!).
	_ensure_music_bus()
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = "MoeMusic"
	_music_player.finished.connect(_on_music_finished)
	add_child(_music_player)
	_calib_player = AudioStreamPlayer.new()
	_calib_player.bus = "MoeMusic"
	add_child(_calib_player)


func _ensure_music_bus() -> void:
	if AudioServer.get_bus_index("MoeMusic") >= 0:
		return
	var idx := AudioServer.bus_count
	AudioServer.add_bus(idx)
	AudioServer.set_bus_name(idx, "MoeMusic")
	AudioServer.set_bus_send(idx, "Master")
	var limiter := AudioEffectLimiter.new()
	limiter.ceiling_db = -0.8
	limiter.threshold_db = -3.0
	limiter.soft_clip_db = -0.5
	limiter.soft_clip_ratio = 1.5
	AudioServer.add_bus_effect(idx, limiter)


func _build_pause_overlay() -> void:
	_pause_overlay = ColorRect.new()
	_pause_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.color = Color(0.015, 0.022, 0.045, 0.90)
	_pause_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_pause_overlay.visible = false
	add_child(_pause_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(470, 0)
	card.add_theme_stylebox_override("panel", _hud_panel_style(Color("22e5ff"), 24))
	center.add_child(card)

	_pause_box = VBoxContainer.new()
	_pause_box.add_theme_constant_override("separation", 10)
	_pause_box.set_meta("ui_spacer", true)
	card.add_child(_pause_box)

	var title := Label.new()
	title.text = "PAUSE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", UiTheme.sans("black"))
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color("22e5ff"))
	_pause_box.add_child(title)

	var sub := _mono_label("MIXTURE OF EXPERTS · MIXOFEXPERT.MP3", 11, UiTheme.TEXT_MUTED)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sub_wrap := MarginContainer.new()
	sub_wrap.set_meta("ui_spacer", true)
	sub_wrap.add_child(sub)
	_pause_box.add_child(sub_wrap)

	_pause_mode_btn = UiTheme.ghost_button("MODE : AUDITEUR", 13)
	_pause_mode_btn.custom_minimum_size = Vector2(0, 42)
	_pause_mode_btn.pressed.connect(_toggle_pause_difficulty)
	_pause_box.add_child(_pause_mode_btn)

	var vol_row := HBoxContainer.new()
	vol_row.add_theme_constant_override("separation", 10)
	_pause_box.add_child(vol_row)
	_pause_volume_lbl = _mono_label("MUSIQUE -8 dB", 12, UiTheme.TEXT_MUTED)
	_pause_volume_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vol_row.add_child(_pause_volume_lbl)
	_pause_volume = HSlider.new()
	_pause_volume.min_value = -30.0
	_pause_volume.max_value = -2.0
	_pause_volume.step = 0.5
	_pause_volume.value = _music_db
	_pause_volume.custom_minimum_size = Vector2(190, 26)
	_pause_volume.value_changed.connect(_on_pause_volume_changed)
	vol_row.add_child(_pause_volume)

	var resume := UiTheme.primary_button("REPRENDRE", 14)
	resume.custom_minimum_size = Vector2(0, 44)
	resume.pressed.connect(_close_pause)
	_pause_box.add_child(resume)

	var restart := UiTheme.ghost_button("RECOMMENCER", 13)
	restart.custom_minimum_size = Vector2(0, 40)
	restart.pressed.connect(func() -> void:
		_close_pause(false)
		_reset_and_launch()
	)
	_pause_box.add_child(restart)

	var calibrate := UiTheme.ghost_button("CALIBRAGE VISUEL / AUDIO", 13)
	calibrate.custom_minimum_size = Vector2(0, 40)
	calibrate.pressed.connect(_open_calibration)
	_pause_box.add_child(calibrate)

	_pause_quit_btn = UiTheme.ghost_button("QUITTER · PASSER L'ÉPREUVE", 12)
	_pause_quit_btn.custom_minimum_size = Vector2(0, 38)
	_pause_quit_btn.pressed.connect(_request_quit)
	_pause_box.add_child(_pause_quit_btn)


func _build_calibration_overlay() -> void:
	_calib_overlay = ColorRect.new()
	_calib_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_calib_overlay.color = Color(0.012, 0.018, 0.038, 0.96)
	_calib_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_calib_overlay.visible = false
	add_child(_calib_overlay)

	_calib_canvas = Control.new()
	_calib_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_calib_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_calib_canvas.draw.connect(_on_draw_calibration)
	_calib_overlay.add_child(_calib_canvas)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_calib_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(560, 0)
	card.add_theme_stylebox_override("panel", _hud_panel_style(Color("ffb830"), 24))
	center.add_child(card)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.set_meta("ui_spacer", true)
	card.add_child(box)

	var title := Label.new()
	title.text = "CALIBRAGE AUDIO / VISUEL"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", UiTheme.sans("black"))
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color("ffb830"))
	box.add_child(title)

	var desc := UiTheme.wrapped(
		"Le repère doit traverser la ligne au même instant que le beat. Ajuste le décalage jusqu'à ce que le pouls visuel colle au morceau. Le morceau reste la seule source audio.",
		13, UiTheme.TEXT_DIM, 500
	)
	var desc_wrap := MarginContainer.new()
	desc_wrap.set_meta("ui_spacer", true)
	desc_wrap.add_child(desc)
	box.add_child(desc_wrap)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	var minus := UiTheme.ghost_button("− 5 ms", 13)
	minus.custom_minimum_size = Vector2(90, 40)
	minus.pressed.connect(func() -> void: _calib_nudge(-5.0))
	row.add_child(minus)
	_calib_slider = HSlider.new()
	_calib_slider.min_value = -300.0
	_calib_slider.max_value = 300.0
	_calib_slider.step = 1.0
	_calib_slider.value = _user_offset_ms
	_calib_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_calib_slider.custom_minimum_size = Vector2(280, 32)
	_calib_slider.value_changed.connect(_on_calib_slider_changed)
	row.add_child(_calib_slider)
	var plus := UiTheme.ghost_button("+ 5 ms", 13)
	plus.custom_minimum_size = Vector2(90, 40)
	plus.pressed.connect(func() -> void: _calib_nudge(5.0))
	row.add_child(plus)

	_calib_offset_lbl = _mono_label("DÉCALAGE +0 ms", 14, UiTheme.TEXT)
	_calib_offset_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var off_wrap := MarginContainer.new()
	off_wrap.set_meta("ui_spacer", true)
	off_wrap.add_child(_calib_offset_lbl)
	box.add_child(off_wrap)

	_calib_status_lbl = _mono_label("EXTRAIT : DROP 29,6 s → 39,6 s", 11, UiTheme.TEXT_MUTED)
	_calib_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var st_wrap := MarginContainer.new()
	st_wrap.set_meta("ui_spacer", true)
	st_wrap.add_child(_calib_status_lbl)
	box.add_child(st_wrap)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 12)
	box.add_child(buttons)

	var cancel := UiTheme.ghost_button("ANNULER", 13)
	cancel.custom_minimum_size = Vector2(140, 42)
	cancel.pressed.connect(func() -> void: _close_calibration(false))
	buttons.add_child(cancel)

	var apply := UiTheme.primary_button("APPLIQUER", 13)
	apply.custom_minimum_size = Vector2(160, 42)
	apply.pressed.connect(func() -> void: _close_calibration(true))
	buttons.add_child(apply)



func _hud_panel_style(border_col: Color, pad: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.05, 0.09, 0.84)
	sb.border_color = Color(border_col.r, border_col.g, border_col.b, 0.55)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = maxi(6, pad / 2)
	sb.content_margin_bottom = maxi(6, pad / 2)
	return sb


func _save_setting(key: String, value: Variant) -> void:
	_settings[key] = value
	SaveManager.save_settings(_settings)


func _apply_difficulty_to_run() -> void:
	var previous_max := _max_hp
	_preset = resolve_preset(_config, _difficulty)
	_max_hp = int(_preset.get("max_hp", MAX_HP))
	_bunker_max_hp = int(_preset.get("bunker_hp", BUNKER_MAX_HP))
	if _max_hp > previous_max:
		_hp = mini(_max_hp, _hp + (_max_hp - previous_max))
	else:
		_hp = mini(_hp, _max_hp)
	for bk in _bunkers:
		var old_max := int(bk.get("max_hp", BUNKER_MAX_HP))
		bk["max_hp"] = _bunker_max_hp
		if _bunker_max_hp > old_max:
			bk["hp"] = mini(_bunker_max_hp, int(bk.get("hp", 0)) + (_bunker_max_hp - old_max))
		else:
			bk["hp"] = mini(int(bk.get("hp", 0)), _bunker_max_hp)
	_refresh_pause_ui()


func _refresh_pause_ui() -> void:
	if _pause_mode_btn == null:
		return
	var label := str(_preset.get("label", "AUDITEUR"))
	_pause_mode_btn.text = "MODE : %s   ·   CLIQUER POUR CHANGER" % label
	if _pause_volume_lbl != null:
		_pause_volume_lbl.text = "MUSIQUE %d dB" % int(round(_music_db))
	if _pause_volume != null:
		_pause_volume.set_value_no_signal(_music_db)
	if _pause_quit_btn != null:
		_pause_quit_btn.text = "QUITTER · PASSER L'ÉPREUVE"
		_pause_quit_btn.remove_theme_color_override("font_color")
	_quit_confirm = false


func _request_quit() -> void:
	if not _quit_confirm:
		_quit_confirm = true
		_pause_quit_btn.text = "CONFIRMER · RETOUR AU MENU"
		_pause_quit_btn.add_theme_color_override("font_color", Color("ff3b5c"))
		return
	_quit_confirm = false
	_set_paused(false)
	if _pause_overlay != null:
		_pause_overlay.visible = false
	_on_exit_pressed()


func _open_pause() -> void:
	if _ended or _calibration_open:
		return
	if _pause_overlay == null:
		return
	_pause_overlay.visible = true
	_refresh_pause_ui()
	_set_paused(true)


func _close_pause(resume: bool = true) -> void:
	if _pause_overlay != null:
		_pause_overlay.visible = false
	if resume:
		_set_paused(false)


func _set_paused(paused: bool) -> void:
	_paused = paused
	if _music_player != null:
		_music_player.stream_paused = paused
		if not paused:
			# The mixer clock advanced while paused; re-anchor on the real
			# sample position instead of counting paused frames.
			_clock_ready = false
			_fallback_clock = _song_time


func _toggle_pause_difficulty() -> void:
	_difficulty = "confort" if _difficulty == "auditeur" else "auditeur"
	_save_setting("moe_difficulty", _difficulty)
	_apply_difficulty_to_run()


func _on_pause_volume_changed(value: float) -> void:
	_music_db = clampf(float(value), -40.0, -2.0)
	if _pause_volume_lbl != null:
		_pause_volume_lbl.text = "MUSIQUE %d dB" % int(round(_music_db))
	_save_setting("moe_music_db", _music_db)


func _open_calibration() -> void:
	if _calibration_open:
		return
	if _music_player == null or _music_player.stream == null:
		return
	_calibration_open = true
	if _pause_overlay != null:
		_pause_overlay.visible = false
	if _calib_overlay != null:
		_calib_overlay.visible = true
	if _calib_slider != null:
		_calib_slider.set_value_no_signal(_user_offset_ms)
	_on_calib_slider_changed(_user_offset_ms)
	_calib_time = 0.0
	_calib_player.stream = _music_player.stream
	_calib_player.volume_db = -48.0 if Music.is_muted() else _music_db
	if _calib_status_lbl != null:
		_calib_status_lbl.text = (
			"AUDIO COUPÉ · ACTIVE LE SON DANS LE MENU PRINCIPAL"
			if Music.is_muted()
			else "EXTRAIT : DROP 29,6 s → 39,6 s · LE MORCEAU EST LA SEULE SOURCE AUDIO"
		)
	_calib_player.play(29.6)
	_queue_calib_redraw()


func _close_calibration(apply_value: bool) -> void:
	_calibration_open = false
	if _calib_player != null:
		_calib_player.stop()
	if _calib_overlay != null:
		_calib_overlay.visible = false
	if apply_value:
		_user_offset_ms = clampf(float(_calib_slider.value), -300.0, 300.0)
		_save_setting("moe_audio_offset_ms", _user_offset_ms)
		_clock_ready = false
		_toast_text = "CALIBRAGE ENREGISTRÉ : %+d ms" % int(round(_user_offset_ms))
		_toast_color = Color("38f99a")
		_toast_life = 1.6
		_toast_max_life = 1.6
	if _pause_overlay != null:
		_pause_overlay.visible = true
	_refresh_pause_ui()


func _on_calib_slider_changed(value: float) -> void:
	var ms := int(round(float(value)))
	if _calib_offset_lbl != null:
		_calib_offset_lbl.text = "DÉCALAGE %+d ms" % ms
	_queue_calib_redraw()


func _calib_nudge(delta: float) -> void:
	if _calib_slider == null:
		return
	_calib_slider.value = clampf(_calib_slider.value + delta, -300.0, 300.0)


func _queue_calib_redraw() -> void:
	if _calib_canvas != null:
		_calib_canvas.queue_redraw()


func _process_calibration(dt: float) -> void:
	if not _calibration_open or _calib_player == null:
		return
	if not _calib_player.playing:
		_calib_player.play(29.6)
		return
	var raw := _calib_player.get_playback_position()
	if raw >= 39.6:
		_calib_player.play(29.6)
		return
	var exact := raw + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
	_calib_time = maxf(0.0, exact)
	_queue_calib_redraw()
	_redraw_all()


func _on_draw_calibration() -> void:
	var c := _calib_canvas
	if c == null:
		return
	var w := c.size.x
	var h := c.size.y
	if w <= 1.0 or h <= 1.0:
		return
	var sc := minf(w / 1280.0, h / 720.0)
	c.draw_rect(Rect2(Vector2.ZERO, Vector2(w, h)), Color(0.01, 0.016, 0.035, 0.35))
	var accent := Color("ffb830")
	var y := h * 0.80
	var x0 := w * 0.12
	var x1 := w * 0.88
	c.draw_line(Vector2(x0, y), Vector2(x1, y), Color(0.70, 0.88, 1.0, 0.34), 2.0 * sc)
	var beat_y := y - 42.0 * sc
	c.draw_line(Vector2(x1, y - 18.0 * sc), Vector2(x1, y + 18.0 * sc), accent, 3.0 * sc)
	c.draw_circle(Vector2(x1, y), 6.0 * sc, accent)

	var offset := float(_calib_slider.value if _calib_slider != null else _user_offset_ms) / 1000.0
	var visual_t := _calib_time - offset
	var next_idx := 0
	for i in range(_beat_times.size()):
		if _beat_times[i] > visual_t:
			next_idx = i
			break
	var prev_beat := _beat_times[maxi(0, next_idx - 1)] if not _beat_times.is_empty() else 0.0
	var next_beat := _beat_times[mini(next_idx, _beat_times.size() - 1)] if not _beat_times.is_empty() else 1.0
	var span := maxf(0.001, next_beat - prev_beat)
	var frac := clampf((visual_t - prev_beat) / span, 0.0, 1.0)
	var marker_x := lerpf(x0, x1, frac)
	c.draw_line(Vector2(marker_x, beat_y), Vector2(marker_x, y + 20.0 * sc), Color(1.0, 0.97, 0.85, 0.95), 3.0 * sc)
	c.draw_circle(Vector2(marker_x, y), 8.0 * sc, Color(1.0, 0.97, 0.85, 0.95))
	for i in range(1, 5):
		var bx := lerpf(x0, x1, float(i) / 5.0)
		c.draw_circle(Vector2(bx, y), 2.5 * sc, Color(0.55, 0.75, 0.95, 0.45))

	var font := UiTheme.mono("bold")
	c.draw_string(font, Vector2(x0, beat_y - 24.0 * sc), "LE REPÈRE DOIT TRAVERSER LA LIGNE SUR LE BEAT", HORIZONTAL_ALIGNMENT_LEFT, x1 - x0, int(12.0 * sc), Color(0.80, 0.92, 1.0, 0.92))
	c.draw_string(font, Vector2(x0, y + 48.0 * sc), "LATENCE DE SORTIE RAPPORTÉE : %d ms" % int(round(AudioServer.get_output_latency() * 1000.0)), HORIZONTAL_ALIGNMENT_LEFT, x1 - x0, int(11.0 * sc), Color(0.55, 0.70, 0.86, 0.90))



func setup(is_test: bool = false, autoplay_audio: bool = true) -> void:
	_standalone = is_test
	_autoplay_audio = autoplay_audio
	if is_node_ready():
		_btn_exit.text = "PAUSE"
		_reset_and_launch()
	else:
		_setup_pending = true


func start_event(on_done: Callable = Callable()) -> void:
	_standalone = false
	_on_done = on_done
	_btn_exit.text = "PAUSE"
	_reset_and_launch()


func start_standalone() -> void:
	_standalone = true
	_on_done = Callable()
	_btn_exit.text = "PAUSE"
	_reset_and_launch()


func stop_and_cleanup() -> void:
	_active = false
	_paused = false
	_calibration_open = false
	if _music_player != null:
		_music_player.stop()
	if _calib_player != null:
		_calib_player.stop()
	if _pause_overlay != null:
		_pause_overlay.visible = false
	if _calib_overlay != null:
		_calib_overlay.visible = false


func handle_back_request() -> bool:
	if _calibration_open:
		_close_calibration(false)
		return true
	if _ended:
		return true
	if _paused:
		return true
	_open_pause()
	return true


func _reset_and_launch() -> void:
	_ended = false
	_active = true
	_paused = false
	_calibration_open = false
	_boot_timer = 0.65
	_song_time = 0.0
	_fallback_clock = 0.0
	_music_started = false
	_clock_ready = false
	_clock_start_usec = 0
	_bg_scroll_px = 0.0
	_hit_stop_timer = 0.0
	_shake_mag = 0.0
	_overdrive_flash = 0.0
	_music_duck_timer = 0.0
	_judge_life = 0.0
	_toast_life = 0.0
	_new_record = false
	_lane_energy = [0.0, 0.0, 0.0, 0.0]
	_lane_pitch = [0, 0, 0, 0]

	_preset = resolve_preset(_config, _difficulty)
	_max_hp = int(_preset.get("max_hp", MAX_HP))
	_bunker_max_hp = int(_preset.get("bunker_hp", BUNKER_MAX_HP))
	_hp = _max_hp

	_last_beat_idx = -1
	_beat_pulse = 0.0
	_downbeat_pulse = 0.0
	_drafter_active = false
	_drafter_banner_timer = 0.0
	_drafter_pulse = 0.0
	_current_phase_idx = 0
	_current_bpm = _master_bpm
	_current_accent = LANE_COLORS[0]
	_current_scroll_mult = 0.9
	_current_lead_sec = lead_for_timeline(_bpm_timeline, 0.0, 1.44)

	_player_lane = 1
	_player_visual_lane = 1.0
	_last_lane_dir = 0
	_lane_snap_anim = 0.0
	_shield_timer = 0.0
	_shield_hit_timer = 0.0
	_invuln_timer = 0.0
	_glitch_timer = 0.0
	_shoot_anim_timer = 0.0
	_heat = 0.0
	_overheated = false
	_reload_timer = 0.0
	_mult_timer = 0.0
	_overdrive_timer = 0.0
	_fire_held = false
	_joy_fire_held = false
	_joy_rt_held = false
	_joy_stick_dir = 0
	_held_lane_key = -1
	_lane_key_down = [false, false, false, false]
	_buffered_fire_lane = -1
	_buffered_fire_timer = 0.0
	_active_hold_idx = -1
	_hold_tick_accum = 0.0
	_hold_beam_power = 0.0
	_lane_flash = [0.0, 0.0, 0.0, 0.0]
	_lane_hit_beam = [0.0, 0.0, 0.0, 0.0]
	_lane_miss_flash = [0.0, 0.0, 0.0, 0.0]
	_lane_telegraph = [0.0, 0.0, 0.0, 0.0]
	_lane_lockon = [0.0, 0.0, 0.0, 0.0]

	_score = 0
	_combo = 0
	_max_combo = 0
	_perfect_hits = 0
	_good_hits = 0
	_offbeat_shots = 0
	_manual_hits = 0
	_missed_notes = 0
	_experts_defeated = 0
	_total_judged = 0

	_wave_idx = -1
	_wave_banner_text = ""
	_wave_banner_timer = 0.0
	_expert_badge_timer = 0.0
	_boss = {}
	_boss_core_broken = false
	_finale_exploded = false
	_gated_lanes = []
	_player_shots.clear()
	_vfx.clear()
	_popups.clear()
	_particles.clear()

	_notes.clear()
	for raw_n in _note_chart:
		if raw_n is Dictionary:
			var note_t := float(raw_n.get("t", 0.0))
			_notes.append({
				"t": note_t,
				"t_end": float(raw_n.get("t_end", note_t)),
				"lane": clampi(int(raw_n.get("lane", 1)), 0, LANE_COUNT - 1),
				"kind": str(raw_n.get("kind", "tap")),
				"tone": str(raw_n.get("tone", "cyan")),
				"choir": bool(raw_n.get("choir", false)),
				"label": str(raw_n.get("label", "MAINTENIR")),
				"pitch": clampi(int(raw_n.get("pitch", 0)), 0, 35),
				"lead": lead_for_timeline(_bpm_timeline, note_t, 1.32),
				"state": "pending", # pending | holding | hit | missed
				"hold_progress": 0.0,
				"emitted_anim": false,
			})

	_columns.clear()
	for l in range(LANE_COUNT):
		_columns.append({"lane": l, "front": {}, "respawn_t": 0.0})

	_bunkers.clear()
	for l in range(LANE_COUNT):
		_bunkers.append({"lane": l, "hp": _bunker_max_hp, "max_hp": _bunker_max_hp, "flash": 0.0})

	_overlay.visible = false
	if _pause_overlay != null:
		_pause_overlay.visible = false
	if _calib_overlay != null:
		_calib_overlay.visible = false
	if _calib_player != null:
		_calib_player.stop()

	if _autoplay_audio:
		_silence_all_other_music()

	if _music_player != null:
		_music_player.stream_paused = false
	var track_path := str(_config.get("TRACK_PATH", TRACK_FALLBACK))
	if ResourceLoader.exists(track_path):
		var stream := load(track_path) as AudioStream
		if stream != null:
			if stream is AudioStreamMP3:
				(stream as AudioStreamMP3).loop = false
			_music_player.stream = stream
			_music_player.volume_db = -48.0 if Music.is_muted() else _music_db

	_apply_wave(0)
	grab_focus()
	_redraw_all()
	if _debug_open_calib:
		_debug_open_calib = false
		_open_pause()
		_open_calibration()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_RESIZED:
			_redraw_all()
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			if _allow_focus_pause and _active and not _ended and not _paused and not _calibration_open and DisplayServer.get_name() != "headless":
				_open_pause()
		NOTIFICATION_WM_GO_BACK_REQUEST:
			handle_back_request()



# ---------------------------------------------------------------------------
# 3D PERSPECTIVE HIGHWAY GEOMETRY
# ---------------------------------------------------------------------------
## Maps (lane_float in -0.5..3.5, depth_u in 0.0=top .. 1.0=hit_line, >1.0=below hit)
## to exact screen coordinates with crisp Guitar Hero perspective flare!
func _highway_point(lane_f: float, u: float, w: float, h: float) -> Vector2:
	var sc := minf(w / 1280.0, h / 720.0)
	var cx := w * 0.5
	var y_top := h * HIGHWAY_TOP_Y
	var y_hit := h * HIT_Y_NORM
	# Predictable Guitar Hero perspective glide (no late acceleration whip right before the bar!)
	var u_c := clampf(u, 0.0, 1.35)
	var persp := (u_c * (0.76 + 0.24 * u_c)) if u >= 0.0 else u * 0.65
	var y := lerpf(y_top, y_hit, persp)
	var half_top := 186.0 * sc
	var half_bot := 298.0 * sc
	var half_w := lerpf(half_top, half_bot, clampf(persp, -0.25, 1.35))
	var norm_x := ((lane_f + 0.5) / float(LANE_COUNT)) * 2.0 - 1.0
	return Vector2(cx + norm_x * half_w, y)


func _highway_lane_bounds(lane: int, u: float, w: float, h: float) -> Vector3:
	# Returns Vector3(x_left, x_right, y)
	var p0 := _highway_point(float(lane) - 0.5, u, w, h)
	var p1 := _highway_point(float(lane) + 0.5, u, w, h)
	return Vector3(p0.x, p1.x, p0.y)


func _lane_from_screen_x(sx: float) -> int:
	var b0 := _highway_point(-0.5, 1.0, size.x, size.y).x
	var b4 := _highway_point(3.5, 1.0, size.x, size.y).x
	var t := clampf((sx - b0) / maxf(1.0, b4 - b0), 0.0, 0.999)
	return clampi(int(floor(t * float(LANE_COUNT))), 0, LANE_COUNT - 1)


# ---------------------------------------------------------------------------
# INPUT — PURE POSITIONING (NO MANUAL FIRE BUTTON!)
#   - 4 ADJACENT KEYS : Q·S·D·F (AZERTY) / A·S·D·F (QWERTY) / 1-4 / CLICK -> snap directly to lane
#   - ARROWS : ← / → -> glide 1 lane left/right
#   - GAMEPAD : D-PAD ←/→, LB/RB, LEFT STICK X -> glide 1 lane left/right
#   Being in front of an element when it crosses the beat bar AUTOMATICALLY triggers the shot / laser!
# ---------------------------------------------------------------------------
func _fret_lane_for_key(kev: InputEventKey) -> int:
	var pk := kev.physical_keycode
	var kc := kev.keycode
	if pk == KEY_A or pk == KEY_1 or kc == KEY_Q or kc == KEY_A or kc == KEY_1 or kc == KEY_AMPERSAND:
		return 0
	if pk == KEY_S or pk == KEY_2 or kc == KEY_S or kc == KEY_2:
		return 1
	if pk == KEY_D or pk == KEY_3 or kc == KEY_D or kc == KEY_3 or kc == KEY_QUOTEDBL:
		return 2
	if pk == KEY_F or pk == KEY_4 or kc == KEY_F or kc == KEY_4 or kc == KEY_APOSTROPHE:
		return 3
	return -1


func _input(event: InputEvent) -> void:
	if not _active or _ended:
		return

	if event is InputEventKey:
		var kev := event as InputEventKey
		var fret := _fret_lane_for_key(kev)
		if kev.pressed and not kev.echo:
			if kev.keycode == KEY_F3:
				_show_debug = not _show_debug
				accept_event()
				return
			if kev.keycode == KEY_BRACKETLEFT:
				_user_offset_ms = clampf(_user_offset_ms - 5.0, -300.0, 300.0)
				_save_setting("moe_audio_offset_ms", _user_offset_ms)
				_clock_ready = false
				accept_event()
				return
			if kev.keycode == KEY_BRACKETRIGHT:
				_user_offset_ms = clampf(_user_offset_ms + 5.0, -300.0, 300.0)
				_save_setting("moe_audio_offset_ms", _user_offset_ms)
				_clock_ready = false
				accept_event()
				return
			if kev.keycode == KEY_ESCAPE:
				if _calibration_open:
					_close_calibration(false)
				elif _paused:
					_close_pause()
				else:
					_open_pause()
				accept_event()
				return
		if _calibration_open or _paused:
			return
		if kev.pressed and not kev.echo:
			if kev.keycode == KEY_SPACE:
				_try_manual_strum(_player_lane)
				accept_event()
				return
			if fret >= 0:
				_lane_key_down[fret] = true
				_snap_lane(fret)
				accept_event()
				return
			match kev.keycode:
				KEY_LEFT:
					_snap_lane(_player_lane - 1)
					accept_event()
					return
				KEY_RIGHT:
					_snap_lane(_player_lane + 1)
					accept_event()
					return
		elif not kev.pressed:
			if fret >= 0:
				_lane_key_down[fret] = false
		return

	if _calibration_open or _paused:
		return

	if event is InputEventJoypadButton:
		var jb := event as InputEventJoypadButton
		if jb.pressed:
			match jb.button_index:
				JOY_BUTTON_A:
					_try_manual_strum(_player_lane)
					accept_event()
					return
				JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_LEFT_SHOULDER:
					_snap_lane(_player_lane - 1)
					accept_event()
					return
				JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_RIGHT_SHOULDER:
					_snap_lane(_player_lane + 1)
					accept_event()
					return
				JOY_BUTTON_START, JOY_BUTTON_BACK:
					_open_pause()
					accept_event()
					return

	elif event is InputEventJoypadMotion:
		var jm := event as InputEventJoypadMotion
		if jm.axis == JOY_AXIS_LEFT_X:
			var val := jm.axis_value
			if val <= -0.50 and _joy_stick_dir != -1:
				_joy_stick_dir = -1
				_snap_lane(_player_lane - 1)
				accept_event()
			elif val >= 0.50 and _joy_stick_dir != 1:
				_joy_stick_dir = 1
				_snap_lane(_player_lane + 1)
				accept_event()
			elif absf(val) < 0.24:
				_joy_stick_dir = 0

	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			if mb.position.y < 60.0:
				return
			var clicked_lane := _lane_from_screen_x(mb.position.x)
			_snap_lane(clicked_lane)


func _snap_lane(target_lane: int) -> void:
	if _paused or _calibration_open:
		return
	var clamped := clampi(target_lane, 0, LANE_COUNT - 1)
	if clamped == _player_lane:
		_lane_flash[clamped] = maxf(_lane_flash[clamped], 0.35)
		if _boot_timer <= 0.0 and _music_started:
			_check_position_auto_fire(true)
		return
	_last_lane_dir = 1 if clamped > _player_lane else -1
	_player_lane = clamped
	_lane_snap_anim = 0.14
	_lane_flash[clamped] = maxf(_lane_flash[clamped], 0.55)
	if _active_hold_idx >= 0 and int(_notes[_active_hold_idx]["lane"]) != _player_lane:
		_release_active_hold()
	# Zero-frame latency catch: only fires if note is right at the bar [-36ms .. +_good_win] (never -115ms premature!).
	if _boot_timer <= 0.0 and _music_started:
		_check_position_auto_fire(true)


func _try_manual_strum(lane: int) -> bool:
	if not _music_started or _boot_timer > 0.0 or _paused or _calibration_open or _ended:
		return false
	var best_idx := -1
	var best_dt := 999.0
	var window := _good_win
	for i in range(_notes.size()):
		var n: Dictionary = _notes[i]
		if str(n["state"]) != "pending" or int(n["lane"]) != lane or str(n["kind"]) == "hazard":
			continue
		if str(n["kind"]) == "hold" and _active_hold_idx >= 0:
			continue
		var dt := _song_time - float(n["t"])
		if dt >= -0.055 and dt <= window and absf(dt) < absf(best_dt):
			best_idx = i
			best_dt = dt
	if best_idx < 0:
		return false
	_trigger_auto_hit(best_idx, absf(best_dt) <= _perfect_win, true, best_dt)
	return true


func _release_active_hold() -> void:
	if _active_hold_idx < 0:
		return
	var n: Dictionary = _notes[_active_hold_idx]
	var t_end := float(n["t_end"])
	var lane := int(n["lane"])
	var is_choir := bool(n.get("choir", false))
	var rem := t_end - _song_time
	if rem <= 0.32:
		n["state"] = "hit"
		n["hold_progress"] = 1.0
		_complete_hold_bonus(lane, true, is_choir)
	else:
		n["state"] = "hit"
		_spawn_popup("LASER INTERROMPU", lane, Color("ffb830"))
	_active_hold_idx = -1


# ---------------------------------------------------------------------------
# MAIN LOOP
# ---------------------------------------------------------------------------
func _process(delta: float) -> void:
	if not _active:
		return
	var dt := minf(delta, 0.05)

	if _calibration_open:
		_process_calibration(dt)
		return

	if _paused:
		return

	if _boot_timer > 0.0:
		_boot_timer = maxf(0.0, _boot_timer - dt)
		if _boot_timer <= 0.0 and not _music_started:
			_start_music()
		_redraw_all()
		return

	if _ended:
		_redraw_all()
		return

	# The audio clock keeps running during brief visual hit-stop: zero drift.
	_update_audio_clock(dt)
	_update_music_volume(dt)
	_update_phase_and_beats(dt)
	_update_waves()
	_update_top2_gating()
	_update_player_state(dt)
	_update_notes_and_holds(dt)
	if _hit_stop_timer > 0.0:
		_hit_stop_timer = maxf(0.0, _hit_stop_timer - dt)
	else:
		_update_columns_and_boss(dt)
		_update_shots_drops_vfx(dt)
	_update_hud()

	# Climactic spoken Outro "No expert remains." at 147.24s: shatter the Router right on cue!
	if not _finale_exploded and _song_time >= 147.24:
		_trigger_finale_shatter()

	if _song_time >= _duration_sec - 0.05:
		_finish_on_song_end()

	_redraw_all()


func _start_music() -> void:
	_music_started = true
	var start_pos := maxf(0.0, _debug_seek_sec)
	_song_time = start_pos
	_fallback_clock = start_pos
	_clock_ready = false
	_clock_start_usec = Time.get_ticks_usec()
	_last_beat_idx = -1
	for i in range(_beat_times.size()):
		if _beat_times[i] <= start_pos:
			_last_beat_idx = i
	if start_pos > 0.0:
		for n in _notes:
			if float(n.get("t", 0.0)) < start_pos - 0.04:
				n["state"] = "hit"
	if _autoplay_audio:
		_silence_all_other_music()
		if _music_player != null and _music_player.stream != null:
			_music_player.volume_db = -48.0 if Music.is_muted() else _music_db
			_music_player.play(start_pos)
	else:
		# Headless/tests: no output device, but the chart must still run.
		_fallback_clock = start_pos


func _on_music_finished() -> void:
	if not _active or _ended or not _music_started:
		return
	if not _finale_exploded:
		_trigger_finale_shatter()
	_song_time = _duration_sec
	_finish_on_song_end()


func _trigger_finale_shatter() -> void:
	_finale_exploded = true
	if not _boss.is_empty():
		if not _boss_core_broken and float(_boss.get("hp", 0)) <= float(_boss.get("max_hp", 320)) * 0.25:
			_boss_core_broken = true
		_boss["alive"] = false
		_boss["state"] = "destroyed"
	for l in range(LANE_COUNT):
		_columns[l]["front"] = {}
		_vfx.append({"kind": "explode", "lane": l, "y_norm": FRONT_Y_NORM, "age": 0.0, "dur": 0.55})
		_spawn_burst(l, FRONT_Y_NORM, LANE_COLORS[l], 16)
	_vfx.append({"kind": "explode", "lane": 1, "y_norm": BOSS_Y_NORM, "age": 0.0, "dur": 0.72})
	_vfx.append({"kind": "explode", "lane": 2, "y_norm": BOSS_Y_NORM, "age": 0.0, "dur": 0.72})
	_shake_mag = 14.0
	_overdrive_flash = 1.0
	_wave_banner_text = "NO EXPERT REMAINS"
	_wave_banner_timer = 2.0


func _finish_on_song_end() -> void:
	var sub := "NOYAU ROUTEUR DÉTRUIT · NO EXPERT REMAINS" if _boss_core_broken else "MORCEAU TERMINÉ · FLUX MAÎTRISÉ"
	_finish_event(true, sub)


func _update_audio_clock(dt: float) -> void:
	# Sample-accurate bidirectional PLL locked cleanly to the DAC output (zero stuck overshoot!).
	var total_offset := _config_offset_sec + _user_offset_ms / 1000.0
	if _music_player != null and _music_player.playing and not _music_player.stream_paused and DisplayServer.get_name() != "headless":
		var raw_pos := _music_player.get_playback_position()
		var latency := AudioServer.get_output_latency()
		_dbg_raw = raw_pos
		_dbg_latency = latency
		if raw_pos > 0.005:
			var exact_t := maxf(0.0, raw_pos + AudioServer.get_time_since_last_mix() - latency)
			var target := maxf(0.0, exact_t - total_offset)
			_dbg_target = target
			if not _clock_ready:
				_song_time = target
				_clock_ready = true
				_dbg_err = 0.0
			else:
				var predicted := _song_time + dt
				var err := target - predicted
				_dbg_err = err
				if absf(err) > 0.045:
					predicted = target
				else:
					predicted += err * minf(1.0, dt * 12.0)
				_song_time = maxf(0.0, predicted)
			_fallback_clock = _song_time
		else:
			var elapsed := float(Time.get_ticks_usec() - _clock_start_usec) / 1000000.0
			if elapsed > 0.35:
				_song_time = maxf(_song_time, maxf(0.0, elapsed - total_offset))
				_fallback_clock = _song_time
	else:
		_fallback_clock += dt
		_song_time = maxf(_song_time, _fallback_clock)


func _update_music_volume(dt: float) -> void:
	if _music_player == null:
		return
	# Pure music: no per-miss pumping. The only change is the user volume,
	# mute state, and a gentle ramp to avoid clicks.
	var target := -48.0 if Music.is_muted() else _music_db
	_music_player.volume_db = lerpf(_music_player.volume_db, target, clampf(dt * 8.0, 0.0, 1.0))
	if _calibration_open and _calib_player != null:
		_calib_player.volume_db = -48.0 if Music.is_muted() else _music_db


func _active_timing_windows() -> Vector2:
	# Balanced Guitar Hero × Space Invaders sweet spot: crisp accuracy, fair on arrows/D-pad.
	var base := Vector2(0.074, 0.136)
	if _song_time >= 98.0:
		base = Vector2(0.058, 0.110)
	elif _song_time >= 52.3:
		base = Vector2(0.066, 0.122)
	var mult := float(_preset.get("window_mult", 1.0))
	return Vector2(base.x * mult, base.y * mult)


func _update_phase_and_beats(dt: float) -> void:
	var target_lead := _current_lead_sec
	for i in range(_bpm_timeline.size()):
		var seg: Dictionary = _bpm_timeline[i]
		if _song_time >= float(seg.get("t_start", 0.0)):
			_current_phase_idx = i
			_current_bpm = float(seg.get("bpm", _master_bpm))
			_current_scroll_mult = float(seg.get("scroll_mult", 1.0))
			target_lead = float(seg.get("lead_sec", 1.32))
			_current_accent = _accent_color(str(seg.get("accent", "cyan")))
	# Notes carry their own fixed lead (see _reset_and_launch), so changing
	# this visual lead never makes a note already on the highway accelerate.
	_current_lead_sec = target_lead
	var wins := _active_timing_windows()
	_perfect_win = wins.x
	_good_win = wins.y

	# Sample 20Hz spectral energy & 8-band live equalizer
	var eidx := int(_song_time * 20.0)
	if not _energy_20hz.is_empty():
		var fr: Array = _energy_20hz[clampi(eidx, 0, _energy_20hz.size() - 1)]
		if fr.size() >= 4:
			_current_sub = lerpf(_current_sub, float(fr[0]), clampf(dt * 22.0, 0.0, 1.0))
			_current_rms = lerpf(_current_rms, float(fr[3]), clampf(dt * 18.0, 0.0, 1.0))
	if not _eq8_20hz.is_empty():
		var eqf: Array = _eq8_20hz[clampi(eidx, 0, _eq8_20hz.size() - 1)]
		for b in range(mini(8, eqf.size())):
			_current_eq8[b] = lerpf(_current_eq8[b], float(eqf[b]), clampf(dt * 22.0, 0.0, 1.0))

	# Complete 106 BPM grid (plus pre-drop intro pulse every 0.566s >= 4.25s).
	if _song_time >= 4.20 and _song_time < _beat_phase and _beat_period > 0.1:
		var pre_idx := int(floor((_beat_phase - _song_time) / _beat_period)) + 1
		var neg_idx := -pre_idx
		if neg_idx != _last_beat_idx and _song_time <= _beat_phase - 0.05:
			var bt_pre := _beat_phase + float(neg_idx) * _beat_period
			if _song_time >= bt_pre - 0.015:
				_last_beat_idx = neg_idx
				_beat_pulse = 0.85
				if absi(neg_idx) % 4 == 0:
					_downbeat_pulse = 0.85

	while _last_beat_idx + 1 < _beat_times.size() and _beat_times[_last_beat_idx + 1] <= _song_time:
		_last_beat_idx += 1
		_beat_pulse = 1.0
		if _last_beat_idx % 4 == 0:
			_downbeat_pulse = 1.0

	_beat_pulse = maxf(0.0, _beat_pulse - dt * 4.2)
	_downbeat_pulse = maxf(0.0, _downbeat_pulse - dt * 2.8)
	_overdrive_flash = maxf(0.0, _overdrive_flash - dt * 2.6)
	_drafter_banner_timer = maxf(0.0, _drafter_banner_timer - dt)
	_drafter_pulse = 0.0 if (not _drafter_active and _combo == 0) else lerpf(_drafter_pulse, 1.0 if _drafter_active else 0.0, clampf(dt * 8.0, 0.0, 1.0))
	_shake_mag = maxf(0.0, _shake_mag - dt * 28.0)

	var scroll_speed := 125.0 * _current_scroll_mult * (1.0 + _beat_pulse * 0.28)
	_bg_scroll_px += scroll_speed * dt


func _update_waves() -> void:
	for i in range(_wave_script.size()):
		if i <= _wave_idx:
			continue
		var w: Dictionary = _wave_script[i]
		if _song_time >= float(w.get("t", 0.0)):
			_apply_wave(i)


func _apply_wave(idx: int) -> void:
	if idx < 0 or idx >= _wave_script.size():
		return
	_wave_idx = idx
	var w: Dictionary = _wave_script[idx]
	_wave_banner_text = str(w.get("title", ""))
	_wave_banner_timer = 2.4
	var front_arr: Array = w.get("frontline", ["code", "maths", "vision", "audio"])

	for l in range(LANE_COUNT):
		var f_kind := str(front_arr[l % front_arr.size()])
		if _columns[l]["front"].is_empty() or not bool(_columns[l]["front"].get("alive", false)):
			_columns[l]["front"] = _make_expert(f_kind, l, idx == 0)

	if bool(w.get("boss_enter", false)) and _boss.is_empty():
		_boss = {
			"hp": 360,
			"max_hp": 360,
			"hit_flash": 0.0,
			"state": "idle",
			"alive": true,
			"y_norm": -0.06,
			"target_y": BOSS_Y_NORM,
		}


func _update_top2_gating() -> void:
	if _boss.is_empty() or not bool(_boss.get("alive", false)):
		_gated_lanes = []
		return
	if _top2_schedule.is_empty():
		_gated_lanes = [0, 2]
		return
	var cur: Dictionary = _top2_schedule[0]
	for g in _top2_schedule:
		if float(g["t"]) <= _song_time:
			cur = g
		else:
			break
	var lanes_raw: Array = cur.get("lanes", [0, 2])
	_gated_lanes = [int(lanes_raw[0]), int(lanes_raw[1])]


func _make_expert(kind: String, lane: int, skip_drop: bool = false) -> Dictionary:
	var prof: Dictionary = EXPERT_PROFILES.get(kind, EXPERT_PROFILES["code"])
	var wave_scale := 1.0 + float(maxi(0, _wave_idx)) * 0.12
	var hp_val := int(round(float(prof["hp"]) * wave_scale))
	return {
		"kind": kind,
		"lane": lane,
		"hp": hp_val,
		"max_hp": hp_val,
		"score": int(prof["score"]),
		"tag": str(prof["tag"]),
		"hit_flash": 0.0,
		"recoil": 0.0,
		"fire_flash": 0.0,
		"spawn_drop": 0.0 if skip_drop else 1.0,
		"alive": true,
	}


func _update_player_state(dt: float) -> void:
	_player_visual_lane = lerpf(_player_visual_lane, float(_player_lane), clampf(dt * 28.0, 0.0, 1.0))
	_lane_snap_anim = maxf(0.0, _lane_snap_anim - dt)
	_shoot_anim_timer = maxf(0.0, _shoot_anim_timer - dt)
	_shield_timer = maxf(0.0, _shield_timer - dt)
	_shield_hit_timer = maxf(0.0, _shield_hit_timer - dt)
	_invuln_timer = maxf(0.0, _invuln_timer - dt)
	_glitch_timer = maxf(0.0, _glitch_timer - dt)
	_mult_timer = maxf(0.0, _mult_timer - dt)
	_overdrive_timer = maxf(0.0, _overdrive_timer - dt)
	_wave_banner_timer = maxf(0.0, _wave_banner_timer - dt)
	_expert_badge_timer = maxf(0.0, _expert_badge_timer - dt)
	_judge_life = maxf(0.0, _judge_life - dt)
	_toast_life = maxf(0.0, _toast_life - dt)

	for l in range(LANE_COUNT):
		_lane_flash[l] = maxf(0.0, _lane_flash[l] - dt * 5.0)
		_lane_hit_beam[l] = maxf(0.0, _lane_hit_beam[l] - dt * 3.8)
		_lane_miss_flash[l] = maxf(0.0, _lane_miss_flash[l] - dt * 4.5)
		_lane_telegraph[l] = maxf(0.0, _lane_telegraph[l] - dt * 3.2)
		_lane_lockon[l] = maxf(0.0, _lane_lockon[l] - dt * 5.0)
		_lane_energy[l] = maxf(0.0, _lane_energy[l] - dt * 4.8)


# ---------------------------------------------------------------------------
# POSITION-TRIGGERED AUTO-FIRE RHYTHM ENGINE (0.0 ms AUDIO SYNC!)
# ---------------------------------------------------------------------------
func _award_streak_milestones(lane: int) -> void:
	if _combo == 6:
		_spawn_popup("MULTIPLICATEUR ×2 !", lane, Color("ffb830"))
	elif _combo == DRAFTER_THRESHOLD:
		_drafter_active = true
		_drafter_banner_timer = 1.85
		_overdrive_timer = maxf(_overdrive_timer, 12.0)
		_overdrive_flash = 0.85
		_spawn_popup("DRAFTER PARALLELISM · GAINS ×2 !", lane, Color("22e5ff"))
		_spawn_burst(lane, HIT_Y_NORM, Color("22e5ff"), 18)
	elif _combo > DRAFTER_THRESHOLD and (_combo - DRAFTER_THRESHOLD) % DRAFTER_THRESHOLD == 0:
		_drafter_active = true
		_drafter_banner_timer = 1.45
		_overdrive_timer = maxf(_overdrive_timer, 12.0)
		_overdrive_flash = 0.70
		if not _boss.is_empty() and bool(_boss.get("alive", false)):
			_damage_boss(12)
		_spawn_popup("ARC PARALLÈLE · SURCHARGE ×2 !", lane, Color("ff3ea5"))


func _trigger_auto_hit(idx: int, is_perfect: bool, manual: bool = false, timing_offset: float = 0.0) -> void:
	var n: Dictionary = _notes[idx]
	var lane := int(n["lane"])
	var kind := str(n["kind"])
	var pitch := int(n.get("pitch", 0))
	_total_judged += 1
	if manual:
		_manual_hits += 1
	if is_perfect:
		_perfect_hits += 1
	else:
		_good_hits += 1
	_combo += 1
	_max_combo = maxi(_max_combo, _combo)
	_shoot_anim_timer = 0.20
	_lane_flash[lane] = 1.0
	_lane_hit_beam[lane] = 1.0
	_lane_energy[lane] = 1.0
	_lane_pitch[lane] = pitch
	if is_perfect:
		_beat_pulse = maxf(_beat_pulse, 0.55)

	_award_streak_milestones(lane)
	var drafter_dmg_mult := DRAFTER_GAIN_MULT if _drafter_active else 1

	if kind == "hold":
		var is_choir := bool(n.get("choir", false))
		n["state"] = "holding"
		_active_hold_idx = idx
		_hold_tick_accum = 0.0
		_hold_beam_power = 1.0
		var base_pts := (240 if (is_perfect and is_choir) else (190 if is_perfect else 140))
		var pts := int(round(float(base_pts) * (1.20 if manual else 1.0))) * _combo_mult()
		_score += pts
		var pop_txt := "CHŒUR VERROUILLÉ !" if is_choir else "LASER VERROUILLÉ !"
		_spawn_popup(pop_txt, lane, Color("ffe066") if is_choir else LANE_COLORS[lane])
		_spawn_burst(lane, HIT_Y_NORM, Color("ffe066") if is_choir else LANE_COLORS[lane], 16 if is_choir else 12)
		_spawn_note_glyphs(lane, Color("ffe066") if is_choir else LANE_COLORS[lane], 3)
		_damage_column(lane, (5 if is_choir else 4) * drafter_dmg_mult, true)
	else:
		n["state"] = "hit"
		var mult := _combo_mult()
		var base_pts := 150 if is_perfect else 100
		var pts := int(round(float(base_pts) * (1.20 if manual else 1.0))) * mult
		_score += pts
		var is_od := _drafter_active or _overdrive_timer > 0.0
		var dmg := (5 if is_od else (3 if is_perfect else 2)) * drafter_dmg_mult
		var style := "overdrive" if (is_od or manual) else ("perfect" if is_perfect else "good")
		_spawn_counter_shot(lane, style, dmg)
		_spawn_popup("PERFECT !" if is_perfect else "GOOD", lane, LANE_COLORS[lane] if is_perfect else Color("ffe066"))
		_judge_detail = ("%+d ms" % int(round(timing_offset * 1000.0))) if manual else ""
		_spawn_burst(lane, HIT_Y_NORM, LANE_COLORS[lane], 12 if is_perfect else 7)
		if is_perfect:
			_spawn_note_glyphs(lane, LANE_COLORS[lane], 2)
		_vfx.append({"kind": "impact", "lane": lane, "y_norm": HIT_Y_NORM - 0.02, "age": 0.0, "dur": 0.24})


func _check_position_auto_fire(on_lane_entry: bool = false) -> void:
	# Pure positional hit: detonates at 0.0ms right on the beat when stationed on the lane,
	# or immediately on arrival inside [-55ms .. +_good_win]. Never hits red Hazards!
	var early_allow := -0.055 if on_lane_entry else -0.004
	for i in range(_notes.size()):
		var n: Dictionary = _notes[i]
		if str(n["state"]) != "pending":
			continue
		var kind := str(n["kind"])
		if kind == "hazard":
			continue
		var lane := int(n["lane"])
		if lane != _player_lane:
			continue
		var nt := float(n["t"])
		var late_dt := _song_time - nt
		if late_dt >= early_allow and late_dt <= _good_win:
			if kind == "hold" and _active_hold_idx >= 0:
				continue
			var is_perfect := absf(late_dt) <= _perfect_win
			_trigger_auto_hit(i, is_perfect)


func _update_notes_and_holds(dt: float) -> void:
	# 1. Sustained Choir Laser active update (stays firing while player stays on lane)
	if _active_hold_idx >= 0:
		var hn: Dictionary = _notes[_active_hold_idx]
		var h_lane := int(hn["lane"])
		var t0 := float(hn["t"])
		var t1 := float(hn["t_end"])
		if _player_lane != h_lane:
			_release_active_hold()
		else:
			_hold_beam_power = lerpf(_hold_beam_power, 1.0, clampf(dt * 18.0, 0.0, 1.0))
			_lane_hit_beam[h_lane] = 1.0
			_shoot_anim_timer = 0.12
			hn["hold_progress"] = clampf((_song_time - t0) / maxf(0.1, t1 - t0), 0.0, 1.0)
			_hold_tick_accum += dt
			if _hold_tick_accum >= 0.15:
				_hold_tick_accum -= 0.15
				_score += 70 * _combo_mult()
				_damage_column(h_lane, 3 * (DRAFTER_GAIN_MULT if _drafter_active else 1), true)
				if not _boss.is_empty() and bool(_boss.get("alive", false)):
					_damage_boss(2 * (DRAFTER_GAIN_MULT if _drafter_active else 1))
				_spawn_burst(h_lane, FRONT_Y_NORM + 0.03, Color("ffe066") if bool(hn.get("choir", false)) else LANE_COLORS[h_lane], 6)
			if _song_time >= t1 - 0.06:
				hn["state"] = "hit"
				hn["hold_progress"] = 1.0
				_complete_hold_bonus(h_lane, true, bool(hn.get("choir", false)))
				_active_hold_idx = -1
	else:
		_hold_beam_power = maxf(0.0, _hold_beam_power - dt * 10.0)

	# 2. Check upcoming notes: telegraphing, lock-on reticle, position fire, hazards, misses
	for i in range(_notes.size()):
		var n: Dictionary = _notes[i]
		if str(n["state"]) != "pending":
			continue
		var nt := float(n["t"])
		var lane := int(n["lane"])
		var kind := str(n["kind"])

		var note_lead := float(n.get("lead", _current_lead_sec))
		var emit_t := nt - note_lead
		if _song_time >= emit_t - 0.42 and _song_time < emit_t:
			_lane_telegraph[lane] = maxf(_lane_telegraph[lane], 1.0 - (emit_t - _song_time) / 0.42)

		if not bool(n["emitted_anim"]) and _song_time >= emit_t:
			n["emitted_anim"] = true
			var front: Dictionary = _columns[lane]["front"]
			if not front.is_empty() and bool(front.get("alive", false)):
				front["fire_flash"] = 0.28

		# Red Overload Hazard: MUST dodge out of the lane! Leaving on-beat cleanly evades; camping past +24ms deals 1 Integrity.
		if kind == "hazard":
			if _song_time >= nt + 0.024 and _song_time <= nt + 0.060 and _player_lane == lane:
				n["state"] = "missed"
				_combo = 0
				_drafter_active = false
				_overdrive_timer = 0.0
				_lane_miss_flash[lane] = 1.0
				_take_damage(1, lane)
			elif _song_time > nt + 0.060:
				n["state"] = "hit"
				_score += 120 * _combo_mult()
			continue

		var dt_until := nt - _song_time
		if lane == _player_lane and dt_until > 0.0 and dt_until <= 0.36:
			_lane_lockon[lane] = maxf(_lane_lockon[lane], 1.0 - (dt_until / 0.36))

		var late_dt := _song_time - nt
		if lane == _player_lane and late_dt >= -0.004 and late_dt <= _good_win:
			if kind != "hold" or _active_hold_idx < 0:
				_trigger_auto_hit(i, absf(late_dt) <= _perfect_win)
				continue

		if _song_time > nt + _good_win:
			n["state"] = "missed"
			_missed_notes += 1
			_total_judged += 1
			_combo = 0
			_drafter_active = false
			_overdrive_timer = 0.0
			_lane_miss_flash[lane] = 1.0
			_on_note_missed(lane)


func _complete_hold_bonus(lane: int, full: bool, is_choir: bool = false) -> void:
	if full:
		_combo += 2
		_max_combo = maxi(_max_combo, _combo)
		var mult := DRAFTER_GAIN_MULT if _drafter_active else 1
		var bonus := 400 if is_choir else 280
		_score += bonus * _combo_mult()
		_damage_column(lane, (8 if is_choir else 6) * mult, true)
		if not _boss.is_empty() and bool(_boss.get("alive", false)):
			_damage_boss((10 if is_choir else 6) * mult)
		if is_choir and int(_bunkers[lane]["hp"]) < _bunker_max_hp:
			_bunkers[lane]["hp"] = int(_bunkers[lane]["hp"]) + 1
		_spawn_burst(lane, FRONT_Y_NORM, Color("ffe066") if is_choir else LANE_COLORS[lane], 22 if is_choir else 16)
		_spawn_note_glyphs(lane, Color("ffe066") if is_choir else LANE_COLORS[lane], 4)
		_spawn_popup(("CHŒUR COMPLET +%d !" % (bonus * _combo_mult())) if is_choir else ("LASER COMPLET +%d !" % (bonus * _combo_mult())), lane, Color("ffe066") if is_choir else LANE_COLORS[lane])


func _on_note_missed(lane: int) -> void:
	var threat := 2 if _gated_lanes.has(lane) else 1
	var bk: Dictionary = _bunkers[lane]
	if int(bk["hp"]) > 0:
		bk["hp"] = maxi(0, int(bk["hp"]) - threat)
		bk["flash"] = 0.34
		_vfx.append({"kind": "impact", "lane": lane, "y_norm": BUNKER_Y_NORM, "age": 0.0, "dur": 0.26})
		_spawn_popup("PARE-FEU BRISÉ !" if int(bk["hp"]) == 0 else "PARE-FEU !", lane, Color("ff9f43"))
		return
	_take_damage(1, lane)


func _take_damage(amount: int, lane: int) -> void:
	if _invuln_timer > 0.0:
		return
	if _shield_timer > 0.0:
		_shield_timer = 0.0
		_shield_hit_timer = 0.35
		_spawn_popup("BOUCLIER !", lane, Color("22e5ff"))
		return
	_hp = maxi(0, _hp - amount)
	_combo = 0
	_drafter_active = false
	_glitch_timer = 0.32
	_invuln_timer = 0.50
	_shake_mag = maxf(_shake_mag, 7.0)
	_spawn_popup("-%d INTÉGRITÉ" % amount, lane, Color("ff3b5c"))
	if _hp <= 0:
		_finish_event(false, "INTÉGRITÉ À ZÉRO · CONNEXION ROMPUE")


# ---------------------------------------------------------------------------
# SPACE INVADERS COLUMNS & BOSS COMBAT
# ---------------------------------------------------------------------------
func _spawn_counter_shot(lane: int, style: String, dmg: int) -> void:
	_player_shots.append({
		"lane": lane,
		"u": 0.96, # Starts right at hit line and slams straight into the Expert in ~0.20s!
		"speed_u": 4.60,
		"style": style,
		"dmg": dmg,
	})


func _damage_column(lane: int, dmg: int, is_laser: bool) -> void:
	var front: Dictionary = _columns[lane]["front"]
	var is_gated := _gated_lanes.has(lane)
	if not front.is_empty() and bool(front.get("alive", false)):
		var mult := 2 if is_gated else 1
		front["hp"] = int(front["hp"]) - dmg
		front["hit_flash"] = 0.14
		front["recoil"] = 1.0
		if not is_laser:
			_vfx.append({"kind": "impact", "lane": lane, "y_norm": FRONT_Y_NORM + 0.02, "age": 0.0, "dur": 0.22})
		if int(front["hp"]) <= 0:
			front["alive"] = false
			_experts_defeated += 1
			_score += int(front["score"]) * mult * _combo_mult()
			_expert_badge_timer = 1.35
			_hit_stop_timer = 0.032
			_shake_mag = maxf(_shake_mag, 6.5)
			_vfx.append({"kind": "explode", "lane": lane, "y_norm": FRONT_Y_NORM, "age": 0.0, "dur": 0.44})
			_spawn_burst(lane, FRONT_Y_NORM, LANE_COLORS[lane], 18)
			_spawn_note_glyphs(lane, LANE_COLORS[lane], 3)
			_spawn_popup("EXPERT DÉTRUIT !", lane, Color("38f99a"))
			# Also bleed splash damage into Boss if Boss is active!
			if not _boss.is_empty() and bool(_boss.get("alive", false)):
				_damage_boss(8)
			_columns[lane]["front"] = {}
			_columns[lane]["respawn_t"] = 2.4
		return

	# Empty column exposes the Boss Noyau Routeur directly!
	if not _boss.is_empty() and bool(_boss.get("alive", false)):
		_damage_boss(dmg * (2 if is_gated else 1))


func _damage_boss(dmg: int) -> void:
	if _boss.is_empty() or not bool(_boss.get("alive", false)):
		return
	_boss["hit_flash"] = 0.14
	if _boss_core_broken:
		# Core armor already broken: rack up massive Overdrive bonus until the song's grand finale!
		_score += dmg * 35
		return
	_boss["hp"] = maxi(0, int(_boss["hp"]) - dmg)
	if int(_boss["hp"]) <= 0:
		_boss_core_broken = true
		_boss["state"] = "overcharge"
		_experts_defeated += 3
		_score += 4500
		_mult_timer = maxf(_mult_timer, 25.0)
		_overdrive_timer = maxf(_overdrive_timer, 25.0)
		_hit_stop_timer = 0.045
		_shake_mag = 12.0
		_overdrive_flash = 1.0
		_vfx.append({"kind": "explode", "lane": 1, "y_norm": BOSS_Y_NORM, "age": 0.0, "dur": 0.60})
		_vfx.append({"kind": "explode", "lane": 2, "y_norm": BOSS_Y_NORM, "age": 0.0, "dur": 0.60})
		_wave_banner_text = "NOYAU BRISÉ · OVERDRIVE FINAL ×2 !"
		_wave_banner_timer = 2.8


func _update_columns_and_boss(dt: float) -> void:
	var roster: Array = ["code", "maths", "vision", "audio"]
	if _wave_idx >= 0 and _wave_idx < _wave_script.size():
		roster = _wave_script[_wave_idx].get("frontline", roster)
	for l in range(LANE_COUNT):
		var col: Dictionary = _columns[l]
		var f: Dictionary = col["front"]
		if not f.is_empty():
			f["hit_flash"] = maxf(0.0, float(f.get("hit_flash", 0.0)) - dt)
			f["recoil"] = maxf(0.0, float(f.get("recoil", 0.0)) - dt * 6.5)
			f["fire_flash"] = maxf(0.0, float(f.get("fire_flash", 0.0)) - dt)
			f["spawn_drop"] = maxf(0.0, float(f.get("spawn_drop", 0.0)) - dt * 2.4)
		elif not _finale_exploded:
			col["respawn_t"] = float(col["respawn_t"]) - dt
			if float(col["respawn_t"]) <= 0.0:
				var nk := str(roster[l % roster.size()])
				col["front"] = _make_expert(nk, l)
				col["respawn_t"] = 2.4

	if not _boss.is_empty() and bool(_boss.get("alive", false)):
		_boss["y_norm"] = lerpf(float(_boss["y_norm"]), float(_boss["target_y"]), clampf(dt * 3.0, 0.0, 1.0))
		_boss["hit_flash"] = maxf(0.0, float(_boss["hit_flash"]) - dt)
		var ratio := float(_boss["hp"]) / maxf(1.0, float(_boss["max_hp"]))
		_boss["state"] = "overcharge" if ratio < 0.35 else ("charge" if _beat_pulse > 0.55 else "idle")


func _spawn_burst(lane: int, y_norm: float, col: Color, count: int) -> void:
	for _i in range(count):
		var ang := _rng.randf_range(0.0, TAU)
		var spd := _rng.randf_range(60.0, 220.0)
		_particles.append({
			"lane": lane,
			"y_norm": y_norm,
			"ox": 0.0,
			"oy": 0.0,
			"vx": cos(ang) * spd,
			"vy": sin(ang) * spd,
			"color": col,
			"size": _rng.randf_range(2.5, 5.5),
			"life": _rng.randf_range(0.22, 0.44),
			"max_life": 0.44,
		})


func _spawn_note_glyphs(lane: int, col: Color, count: int) -> void:
	# A little visual melody: the note heads fly up from the hit line. No sound
	# is added; this is the "I just played that note" feedback in pure-music mode.
	for _i in range(count):
		_particles.append({
			"lane": lane,
			"y_norm": HIT_Y_NORM - 0.025,
			"ox": _rng.randf_range(-12.0, 12.0),
			"oy": 0.0,
			"vx": _rng.randf_range(-24.0, 24.0),
			"vy": _rng.randf_range(-110.0, -58.0),
			"color": col,
			"size": _rng.randf_range(10.0, 14.0),
			"life": _rng.randf_range(0.55, 0.85),
			"max_life": 0.85,
			"glyph": true,
			"pitch": int(_lane_pitch[lane]),
		})


func _update_shots_drops_vfx(dt: float) -> void:
	for i in range(_player_shots.size() - 1, -1, -1):
		var s: Dictionary = _player_shots[i]
		s["u"] = float(s["u"]) - float(s["speed_u"]) * dt
		if float(s["u"]) <= 0.06:
			_damage_column(int(s["lane"]), int(s["dmg"]), false)
			_player_shots.remove_at(i)

	for bk in _bunkers:
		bk["flash"] = maxf(0.0, float(bk["flash"]) - dt)

	for i in range(_vfx.size() - 1, -1, -1):
		var v: Dictionary = _vfx[i]
		v["age"] = float(v["age"]) + dt
		if float(v["age"]) >= float(v["dur"]):
			_vfx.remove_at(i)

	for i in range(_popups.size() - 1, -1, -1):
		var p: Dictionary = _popups[i]
		p["life"] = float(p["life"]) - dt
		if float(p["life"]) <= 0.0:
			_popups.remove_at(i)

	for i in range(_particles.size() - 1, -1, -1):
		var pt: Dictionary = _particles[i]
		pt["ox"] = float(pt["ox"]) + float(pt["vx"]) * dt
		pt["oy"] = float(pt["oy"]) + float(pt["vy"]) * dt
		pt["life"] = float(pt["life"]) - dt
		if float(pt["life"]) <= 0.0:
			_particles.remove_at(i)


func _spawn_popup(text_val: String, lane: int, col: Color) -> void:
	# Judgements stay tiny and anchored to the lane; all other status messages
	# go to the cockpit toast so they never cover incoming notes.
	if text_val == "PERFECT !" or text_val == "GOOD":
		_judge_text = text_val
		_judge_detail = ""
		_judge_color = col
		_judge_lane = lane
		_judge_life = 0.52
		_judge_max_life = 0.52
	else:
		_toast_text = text_val
		_toast_color = col
		_toast_life = 1.25
		_toast_max_life = 1.25


func _combo_mult() -> int:
	var base := 1
	if _combo >= 24:
		base = 4
	elif _combo >= 12:
		base = 3
	elif _combo >= 6:
		base = 2
	var d_mult := DRAFTER_GAIN_MULT if _drafter_active else 1
	var b_mult := 2 if _boss_core_broken else 1
	return base * d_mult * b_mult


func _update_hud() -> void:
	var mins := int(_song_time) / 60
	var secs := int(_song_time) % 60
	var dmins := int(_duration_sec) / 60
	var dsecs := int(_duration_sec) % 60
	var seg_label := "PHASE 1 · INTRO"
	if _current_phase_idx < _bpm_timeline.size():
		seg_label = str(_bpm_timeline[_current_phase_idx].get("label", seg_label))
	var mode_suffix := " · CONFORT" if _difficulty == "confort" else ""
	if _wave_banner_timer > 0.0 and not _wave_banner_text.is_empty():
		_lbl_phase.text = "▶ %s  ·  %d:%02d / %d:%02d" % [_wave_banner_text, mins, secs, dmins, dsecs]
		_lbl_phase.add_theme_color_override("font_color", _current_accent)
	else:
		_lbl_phase.text = "ACTE II · %s%s  ·  %d:%02d / %d:%02d  ·  %d BPM" % [
			seg_label, mode_suffix, mins, secs, dmins, dsecs, int(round(_current_bpm))
		]
		_lbl_phase.add_theme_color_override("font_color", Color("22e5ff"))
	_lbl_score.text = "%06d" % _score
	_lbl_combo.text = "×%d (%d)" % [_combo_mult(), _combo]
	if _total_judged > 0:
		var pct := compute_rhythm_pct(_perfect_hits, _good_hits, _total_judged)
		_lbl_acc.text = "FLUX %d%%" % pct
	else:
		_lbl_acc.text = "FLUX --%"


func _accent_color(name_str: String) -> Color:
	match name_str:
		"orange":  return Color("ffb830")
		"magenta": return Color("ff3ea5")
		"crimson": return Color("ff3b5c")
		_:         return Color("22e5ff")


# ---------------------------------------------------------------------------
# END & STRUCTURED RESULT
# ---------------------------------------------------------------------------
func _finish_event(victory: bool, subtitle: String) -> void:
	if _ended:
		return
	_ended = true
	if _music_player != null:
		_music_player.stop()
	if _pause_overlay != null:
		_pause_overlay.visible = false
	_paused = false

	var ratio := compute_rhythm_ratio(_perfect_hits, _good_hits, _total_judged)
	var pct := compute_rhythm_pct(_perfect_hits, _good_hits, _total_judged)
	var rank := "C"
	if victory:
		if pct >= 90 and _boss_core_broken and bool(_preset.get("rank_s", true)):
			rank = "S"
		elif pct >= 78:
			rank = "A"
		elif pct >= 60:
			rank = "B"
	_new_record = _score > _best_score
	if _new_record:
		_best_score = _score
		_settings["moe_best_score"] = _best_score
		_settings["moe_best_pct"] = pct
		_settings["moe_best_rank"] = rank
		SaveManager.save_settings(_settings)
	var res := {
		"victory": victory,
		"rank": rank,
		"boss_destroyed": _boss_core_broken,
		"score": _score,
		"rhythm_accuracy": ratio,
		"rhythm_pct": pct,
		"max_combo": _max_combo,
		"experts_defeated": _experts_defeated,
		"remaining_hp": _hp,
		"max_hp": _max_hp,
		"perfect_hits": _perfect_hits,
		"good_hits": _good_hits,
		"offbeat_shots": _offbeat_shots,
		"missed_notes": _missed_notes,
		"manual_hits": _manual_hits,
		"difficulty": _difficulty,
		"new_record": _new_record,
		"best_score": _best_score,
	}
	_show_result_overlay(victory, subtitle, res)


func _show_result_overlay(victory: bool, subtitle: String, res: Dictionary) -> void:
	for c in _overlay_box.get_children():
		c.queue_free()

	var title := Label.new()
	var rank_str := str(res.get("rank", "C"))
	title.text = ("MIXTURE OF EXPERTS — RANG %s" % rank_str) if victory else "MIXTURE OF EXPERTS — ÉCHEC"
	if _difficulty == "confort":
		title.text += " · CONFORT"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", UiTheme.sans("black"))
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color("38f99a") if victory else Color("ff3b5c"))
	_overlay_box.add_child(title)

	var sub := _mono_label(subtitle, 13, Color("22e5ff"))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay_box.add_child(sub)

	var best_line := "MEILLEUR SCORE %d" % int(res.get("best_score", _best_score))
	if bool(res.get("new_record", false)):
		best_line = "NOUVEAU RECORD · %d" % int(res.get("score", 0))
	var best_lbl := _mono_label(best_line, 12, Color("ffb830") if bool(res.get("new_record", false)) else UiTheme.TEXT_MUTED)
	best_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay_box.add_child(best_lbl)

	var stats := [
		["Score final", str(res["score"])],
		["Couverture du flux", "%d%% (%d Perfect · %d Good · %d manquées)" % [
			int(res["rhythm_pct"]), int(res["perfect_hits"]), int(res["good_hits"]), int(res.get("missed_notes", _missed_notes))
		]],
		["Combo maximal", "×%d" % int(res["max_combo"])],
		["Tirs grattés", str(int(res.get("manual_hits", _manual_hits)))],
		["Mode", str(_preset.get("label", "AUDITEUR"))],
		["Noyau Routeur Central", "DÉTRUIT" if bool(res.get("boss_destroyed", false)) else "AFFAIBLI"],
		["Experts détruits", str(res["experts_defeated"])],
		["Intégrité restante", "%d / %d" % [int(res["remaining_hp"]), int(res["max_hp"])]],
	]
	for pair in stats:
		var row := HBoxContainer.new()
		var k := _mono_label(pair[0], 13, UiTheme.TEXT_MUTED)
		k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var v := _mono_label(pair[1], 13, UiTheme.TEXT)
		row.add_child(k)
		row.add_child(v)
		_overlay_box.add_child(row)

	if not victory and _difficulty == "auditeur":
		var comfort_row := HBoxContainer.new()
		comfort_row.alignment = BoxContainer.ALIGNMENT_CENTER
		_overlay_box.add_child(comfort_row)
		var comfort := UiTheme.ghost_button("RÉESSAYER EN CONFORT", 13)
		comfort.custom_minimum_size = Vector2(230, 40)
		comfort.pressed.connect(func() -> void:
			_difficulty = "confort"
			_save_setting("moe_difficulty", _difficulty)
			_overlay.visible = false
			_reset_and_launch()
		)
		comfort_row.add_child(comfort)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 14)
	_overlay_box.add_child(btn_row)

	var retry := UiTheme.button("REJOUER", 14)
	retry.custom_minimum_size = Vector2(150, 42)
	retry.pressed.connect(func() -> void: _reset_and_launch())
	btn_row.add_child(retry)

	var cont := UiTheme.primary_button("RETOUR MENU" if _standalone else "CONTINUER", 14)
	cont.custom_minimum_size = Vector2(170, 42)
	cont.pressed.connect(func() -> void: _emit_and_close(res))
	btn_row.add_child(cont)

	_overlay.visible = true


func _emit_finished() -> void:
	_on_exit_pressed()


func _on_exit_pressed() -> void:
	if _ended:
		return
	var res := {
		"victory": false,
		"score": _score,
		"rhythm_accuracy": compute_rhythm_ratio(_perfect_hits, _good_hits, _total_judged),
		"rhythm_pct": compute_rhythm_pct(_perfect_hits, _good_hits, _total_judged),
		"max_combo": _max_combo,
		"experts_defeated": _experts_defeated,
		"remaining_hp": _hp,
		"max_hp": _max_hp,
		"perfect_hits": _perfect_hits,
		"good_hits": _good_hits,
		"missed_notes": _missed_notes,
		"manual_hits": _manual_hits,
		"difficulty": _difficulty,
		"aborted": true,
	}
	_emit_and_close(res)


func _emit_and_close(res: Dictionary) -> void:
	stop_and_cleanup()
	if _on_done.is_valid():
		var cb := _on_done
		_on_done = Callable()
		cb.call(res)
	finished.emit(res)


# ---------------------------------------------------------------------------
# RENDERING — LAYER 1: FULL-BLEED SEAMLESS DATACENTER + PULSING RAILS
# ---------------------------------------------------------------------------
func _redraw_all() -> void:
	if _bg_canvas != null:
		_bg_canvas.queue_redraw()
	if _play_canvas != null:
		_play_canvas.queue_redraw()


func _on_draw_bg() -> void:
	var c := _bg_canvas
	var w := c.size.x
	var h := c.size.y
	if w <= 1.0 or h <= 1.0:
		return
	var sc := minf(w / 1280.0, h / 720.0)
	var accent := _current_accent

	# Deep dark base
	c.draw_rect(Rect2(0, 0, w, h), Color(0.018, 0.025, 0.048, 1.0))

	# Full-bleed seamless scrolling datacenter (ZERO black bars, ZERO horizontal seam!)
	if _bg_tex != null:
		var tw := float(_bg_tex.get_width())
		var th := float(_bg_tex.get_height())
		# Cover full width cleanly so server racks frame left & right edges
		var draw_w := w
		var draw_h := draw_w * (th / maxf(1.0, tw))
		var offset_y := fmod(_bg_scroll_px * sc, draw_h)
		var pulse_tint := 0.56 + _beat_pulse * 0.14 + _current_sub * 0.12
		var tint := Color(
			pulse_tint * (0.94 + accent.r * 0.14),
			pulse_tint * (0.94 + accent.g * 0.14),
			pulse_tint * (0.98 + accent.b * 0.18),
			1.0
		)
		var y0 := offset_y - draw_h
		while y0 < h:
			c.draw_texture_rect(_bg_tex, Rect2(0.0, y0, draw_w, draw_h), false, tint)
			y0 += draw_h

	# Atmospheric depth gradient over outer wings + ultra-soft multi-ring radial horizon bloom (zero hard edge!)
	c.draw_rect(Rect2(0, 0, w, h), Color(0.02, 0.03, 0.07, 0.36))
	var bloom_c := Vector2(w * 0.5, h * 0.24)
	var bloom_a := 0.026 + _beat_pulse * 0.022 + _downbeat_pulse * 0.018
	for ring_i in range(5):
		var rad := (120.0 + float(ring_i) * 68.0) * sc
		var ra := bloom_a * (1.0 - float(ring_i) * 0.17)
		c.draw_circle(bloom_c, rad, Color(accent.r, accent.g, accent.b, maxf(0.005, ra)))

	# 3D Perspective Highway Dark Glass Deck (drawn on bg so LED ticker still sits cleanly behind player!)
	var tl := _highway_point(-0.5, 0.0, w, h)
	var tr := _highway_point(3.5, 0.0, w, h)
	var bl := _highway_point(-0.5, 1.12, w, h)
	var br := _highway_point(3.5, 1.12, w, h)
	var deck := PackedVector2Array([tl, tr, br, bl])
	c.draw_colored_polygon(deck, Color(0.024, 0.036, 0.068, 0.86))

	# Per-lane subtle colored tint + active player lane spotlight
	for l in range(LANE_COUNT):
		var lc := LANE_COLORS[l]
		var l_tl := _highway_point(float(l) - 0.5, 0.0, w, h)
		var l_tr := _highway_point(float(l) + 0.5, 0.0, w, h)
		var l_bl := _highway_point(float(l) - 0.5, 1.12, w, h)
		var l_br := _highway_point(float(l) + 0.5, 1.12, w, h)
		var is_sel := (l == _player_lane)
		var is_gated := _gated_lanes.has(l)
		var base_a := 0.035
		if is_sel:
			base_a += 0.095
		if is_gated:
			base_a += 0.055 + _beat_pulse * 0.045
		base_a += _lane_hit_beam[l] * 0.22
		base_a += _beat_pulse * 0.040 + _downbeat_pulse * 0.030
		c.draw_colored_polygon(PackedVector2Array([l_tl, l_tr, l_br, l_bl]), Color(lc.r, lc.g, lc.b, base_a))
		if _lane_miss_flash[l] > 0.0:
			c.draw_colored_polygon(
				PackedVector2Array([l_tl, l_tr, l_br, l_bl]),
				Color(1.0, 0.2, 0.35, _lane_miss_flash[l] * 0.16)
			)

	# Glowing Highway Outer Neon Rails (pulsing with real beats!)
	var rail_w := (3.0 + _beat_pulse * 2.2) * sc
	var rail_col := Color(accent.r, accent.g, accent.b, 0.72 + _beat_pulse * 0.28)
	c.draw_line(tl, bl, Color(accent.r, accent.g, accent.b, 0.22), rail_w * 3.0)
	c.draw_line(tr, br, Color(accent.r, accent.g, accent.b, 0.22), rail_w * 3.0)
	c.draw_line(tl, bl, rail_col, rail_w)
	c.draw_line(tr, br, rail_col, rail_w)

	# Inner lane dividers
	for i in range(1, LANE_COUNT):
		var dt_p := _highway_point(float(i) - 0.5, 0.0, w, h)
		var db_p := _highway_point(float(i) - 0.5, 1.12, w, h)
		c.draw_line(dt_p, db_p, Color(0.65, 0.85, 1.0, 0.20), 1.4 * sc)

	# Perspective Beat Horizon Bars locked to REAL `_beat_times` + Intro pre-beats (`4.25s..14.44s`)!
	var intro_beats: Array[float] = []
	var pre_t := _beat_phase - _beat_period
	while pre_t >= 4.0:
		intro_beats.append(pre_t)
		pre_t -= _beat_period
	for k in range(intro_beats.size() - 1, -1, -1):
		var ibt := intro_beats[k]
		var ilead := lead_for_timeline(_bpm_timeline, ibt, _current_lead_sec)
		var dt_to_hit := ibt - _song_time
		if dt_to_hit >= -0.15 and dt_to_hit <= ilead:
			var iu := 1.0 - (dt_to_hit / ilead)
			var il := _highway_point(-0.5, iu, w, h)
			var ir := _highway_point(3.5, iu, w, h)
			c.draw_line(il, ir, Color(accent.r, accent.g, accent.b, clampf(iu, 0.0, 1.0) * 0.24), 1.4 * sc)

	for bi in range(_beat_times.size()):
		var bt := _beat_times[bi]
		var blead := lead_for_timeline(_bpm_timeline, bt, _current_lead_sec)
		var dt_to_hit := bt - _song_time
		if dt_to_hit < -0.15 or dt_to_hit > blead:
			continue
		var u := 1.0 - (dt_to_hit / blead)
		var p_left := _highway_point(-0.5, u, w, h)
		var p_right := _highway_point(3.5, u, w, h)
		var is_bar := (bi % 4 == 0)
		var ba := clampf(u, 0.0, 1.0) * (0.64 if is_bar else 0.25)
		c.draw_line(p_left, p_right, Color(accent.r, accent.g, accent.b, ba), (3.0 if is_bar else 1.4) * sc)

	# Pulsing Beat Props brought inward to hug upper highway rails with generous space above flank pods
	var pscale := 1.0 + _beat_pulse * 0.20 + _current_sub * 0.12
	var prop_defs := [
		["beat_pylon",     -0.80, 0.14],
		["beat_beacon",     3.80, 0.14],
		["beat_eq",        -0.82, 0.44],
		["beat_subwoofer",  3.82, 0.44],
	]
	for pd in prop_defs:
		var ptex: Texture2D = _textures.get(str(pd[0]), null)
		if ptex == null:
			continue
		var pos := _highway_point(float(pd[1]), float(pd[2]), w, h)
		var pw := 68.0 * sc * pscale
		var ph := pw * (float(ptex.get_height()) / maxf(1.0, float(ptex.get_width())))
		c.draw_circle(pos, pw * 0.56, Color(accent.r, accent.g, accent.b, 0.07 + _beat_pulse * 0.10))
		c.draw_texture_rect(ptex, Rect2(pos.x - pw * 0.5, pos.y - ph * 0.5, pw, ph), false, Color(1, 1, 1, 0.88))


# ---------------------------------------------------------------------------
# RENDERING — LAYER 2: RUNWAY-SURFACE PROJECTED CYBERNETIC LYRICS (BENEATH NOTES!)
# ---------------------------------------------------------------------------
func _draw_highway_word(c: Control, font: Font, text_val: String, pos: Vector2, font_size: int, col: Color, accent: Color, is_hero: bool, is_cur: bool, is_outro: bool) -> void:
	var a := col.a
	if a <= 0.01:
		return
	# Projected neon floor stencil: translucent chromatic reflection + crisp luminous face (zero heavy black box!)
	if is_hero or is_cur:
		var split := (3.6 if is_outro else 2.6) + _beat_pulse * 1.8
		c.draw_string(font, pos + Vector2(-split, 1.5), text_val, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(accent.r, accent.g, accent.b, a * 0.42))
		c.draw_string(font, pos + Vector2(split, -1.0), text_val, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(1.0, 0.24, 0.68, a * 0.34))
		# Soft floor bloom halo on active / hero words
		c.draw_string(font, pos + Vector2(0.0, 2.5), text_val, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(accent.r, accent.g, accent.b, a * 0.28))
	else:
		c.draw_string(font, pos + Vector2(0.0, 1.5), text_val, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(accent.r, accent.g, accent.b, a * 0.18))
	c.draw_string(font, pos, text_val, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, col)


func _draw_highway_lyrics(c: Control, w: float, h: float, sc: float, shake: Vector2) -> void:
	# Subtle onboarding gesture hint projected flat onto the runway BEFORE first intro lyrics
	var cue := pick_active_lyric_cue(_lyrics_timeline, _song_time)
	if cue.is_empty():
		if _song_time >= 0.8 and _song_time < 10.6:
			var ha := clampf((_song_time - 0.8) / 0.5, 0.0, 1.0) * clampf((10.6 - _song_time) / 0.9, 0.0, 1.0)
			var anchor := _highway_point(1.5, 0.54, w, h) + shake
			var fnt := UiTheme.mono("bold")
			var msg := "Q · S · D · F   ou   ← / →   :   SYNCHRONISEZ-VOUS SUR LA PISTE"
			var sz := maxi(11, int(round(12.5 * sc)))
			var mw := fnt.get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
			c.draw_set_transform(anchor, 0.0, Vector2(1.0, 0.62))
			c.draw_string(fnt, Vector2(-mw * 0.5, 5.0 * sc), msg, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(0.68, 0.92, 1.0, 0.58 * ha))
			c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return

	var words: Array = cue.get("words", [])
	if words.is_empty():
		return

	var t_start := float(cue.get("t_start", 0.0))
	var first_t := 999.0
	var last_t := -1.0
	var active_idx := -1
	var lyric_t := _song_time + 0.035
	for wi in range(words.size()):
		if not (words[wi] is Dictionary):
			continue
		var wt := float(words[wi].get("t", t_start))
		first_t = minf(first_t, wt)
		last_t = maxf(last_t, wt)
		if lyric_t >= wt:
			active_idx = wi

	var section := str(cue.get("section", "LIVE")).to_upper()
	var is_outro := section == "OUTRO"
	var accent := _accent_color(str(cue.get("accent", "cyan")))
	var tail := 1.35 if is_outro else 0.95
	var t_end := maxf(last_t + tail, float(cue.get("t_end", last_t + tail)))
	var fade_in_a := clampf((_song_time - (minf(t_start, first_t) - 0.18)) / 0.24, 0.0, 1.0)
	var fade_out_a := clampf((t_end - _song_time) / (0.68 if is_outro else 0.36), 0.0, 1.0)
	var env_a := fade_in_a * fade_out_a
	if env_a <= 0.01:
		return

	# True Runway-Floor Perspective Projection:
	# Glides gently down the moving highway surface (u: 0.44 -> 0.58) with foreshortening (scale.y ~ 0.56..0.64)
	# so lyrics read like illuminated cybernetic road stencils inlaid INTO the track beneath the notes!
	var phrase_prog := clampf((_song_time - t_start) / maxf(0.8, t_end - t_start), 0.0, 1.0)
	var u_stage := lerpf(0.45, 0.58, phrase_prog) if not is_outro else lerpf(0.48, 0.56, phrase_prog)
	var anchor := _highway_point(1.5, u_stage, w, h) + shake
	var stage_w := (_highway_point(3.42, u_stage, w, h).x - _highway_point(-0.42, u_stage, w, h).x)
	stage_w = maxf(380.0 * sc, stage_w)
	var persp_sy := lerpf(0.54, 0.66, u_stage) if not is_outro else 0.72

	# Split long phrase into max 2 balanced lines
	var lines: Array[Array] = []
	var split_idx := -1
	for k in range(words.size()):
		if str(words[k].get("w", "")) == "·":
			split_idx = k
			break
	if split_idx > 0 and split_idx < words.size() - 1:
		lines.append(words.slice(0, split_idx))
		lines.append(words.slice(split_idx + 1, words.size()))
	elif words.size() > 6:
		var half := int(ceil(float(words.size()) * 0.5))
		lines.append(words.slice(0, half))
		lines.append(words.slice(half, words.size()))
	else:
		lines.append(words)

	# Enter foreshortened highway surface transform (origin = anchor)
	c.draw_set_transform(anchor, 0.0, Vector2(1.0, persp_sy))

	# Ultra-subtle floor stencil framing chevrons & section stamp (zero boxy background!)
	var half_sw := stage_w * 0.44
	var top_bar_y := (-46.0 if lines.size() > 1 else -34.0) * sc
	var shimmer := 0.22 + _beat_pulse * 0.18 + _current_sub * 0.12
	c.draw_line(Vector2(-half_sw, top_bar_y), Vector2(-half_sw * 0.34, top_bar_y), Color(accent.r, accent.g, accent.b, shimmer * env_a), 1.6 * sc)
	c.draw_line(Vector2(half_sw * 0.34, top_bar_y), Vector2(half_sw, top_bar_y), Color(accent.r, accent.g, accent.b, shimmer * env_a), 1.6 * sc)
	c.draw_string(
		UiTheme.mono("bold"),
		Vector2(-100.0 * sc, top_bar_y + 4.0 * sc),
		section,
		HORIZONTAL_ALIGNMENT_CENTER,
		200.0 * sc,
		maxi(9, int(round(11.0 * sc))),
		Color(accent.r, accent.g, accent.b, 0.62 * env_a)
	)

	var reg_font := UiTheme.sans("bold")
	var hero_font := UiTheme.serif("bold") if is_outro else UiTheme.sans("black")
	var reg_sz := int(round((28.0 if is_outro else 24.0) * sc))
	var hero_sz := int(round((46.0 if is_outro else 36.0) * sc))
	var line_gap := 40.0 * sc
	var start_y := -(float(lines.size() - 1) * line_gap * 0.5) + 12.0 * sc

	var word_global := 0
	for li in range(lines.size()):
		var lw: Array = lines[li]
		var sp_w := 14.0 * sc
		var fsz_arr := PackedInt32Array()
		var widths := PackedFloat32Array()
		fsz_arr.resize(lw.size())
		widths.resize(lw.size())
		var tot_w := 0.0
		var word_idxs: Array[int] = []
		for wi in range(lw.size()):
			var wd: Dictionary = lw[wi]
			var orig_i := -1
			while word_global < words.size():
				if words[word_global] == wd:
					orig_i = word_global
					word_global += 1
					break
				word_global += 1
			word_idxs.append(orig_i)
			var is_h := bool(wd.get("hero", false))
			var fnt := hero_font if is_h else reg_font
			var is_cur := (orig_i == active_idx)
			var pop := 1.09 if is_cur else 1.0
			var swell := (_beat_pulse * 2.5 + _current_sub * 2.5) * sc if (is_h and is_cur) else 0.0
			var raw_sz := maxi(14, int(round(float(hero_sz if is_h else reg_sz) * pop + swell)))
			fsz_arr[wi] = raw_sz
			var ww := fnt.get_string_size(str(wd.get("w", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, raw_sz).x
			widths[wi] = ww
			tot_w += ww + (sp_w if wi > 0 else 0.0)

		var fit := minf(1.0, (stage_w * 0.88) / maxf(1.0, tot_w))
		var adj_widths := PackedFloat32Array()
		adj_widths.resize(lw.size())
		var adj_tot := 0.0
		for wi in range(lw.size()):
			var wd: Dictionary = lw[wi]
			var is_h := bool(wd.get("hero", false))
			var fnt := hero_font if is_h else reg_font
			var final_sz := maxi(13, int(floor(float(fsz_arr[wi]) * fit)))
			fsz_arr[wi] = final_sz
			var exact_w := fnt.get_string_size(str(wd.get("w", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, final_sz).x
			adj_widths[wi] = exact_w
			adj_tot += exact_w + (sp_w * fit if wi > 0 else 0.0)

		var cx := -adj_tot * 0.5
		var ly := start_y + float(li) * line_gap
		for wi in range(lw.size()):
			var wd: Dictionary = lw[wi]
			var ww := adj_widths[wi]
			var w_x := cx
			cx += ww + sp_w * fit
			var orig_i: int = word_idxs[wi]
			var wt := float(wd.get("t", t_start))
			var dt_w := (_song_time + 0.035) - wt
			var is_h := bool(wd.get("hero", false))
			var fnt := hero_font if is_h else reg_font
			var is_cur := (orig_i == active_idx)
			var is_sung := dt_w >= 0.0

			# Refined translucent floor luminance so bright 3D note gems ALWAYS pop cleanly above it!
			var col: Color
			if is_cur:
				col = Color(1.0, 0.94, 0.62, (0.86 if is_outro else 0.74) * env_a) if is_h else Color(0.92, 0.99, 1.0, 0.68 * env_a)
				# Luminous laser-scan bar etched onto the floor beneath the active word
				c.draw_line(Vector2(w_x, ly + 6.0 * sc), Vector2(w_x + ww, ly + 6.0 * sc), Color(accent.r, accent.g, accent.b, 0.35 * env_a), 6.0 * sc)
				c.draw_line(Vector2(w_x, ly + 6.0 * sc), Vector2(w_x + ww, ly + 6.0 * sc), Color(1.0, 0.98, 0.90, 0.78 * env_a), 1.8 * sc)
				# Brief expanding pulse ripple on hero word ignition
				if is_h and dt_w >= 0.0 and dt_w < 0.32:
					var rf := dt_w / 0.32
					var rw_exp := ww * (0.5 + rf * 0.55)
					c.draw_line(Vector2(w_x + ww * 0.5 - rw_exp, ly + 6.0 * sc), Vector2(w_x + ww * 0.5 + rw_exp, ly + 6.0 * sc), Color(accent.r, accent.g, accent.b, (1.0 - rf) * 0.65 * env_a), 2.5 * sc)
			elif is_sung:
				col = Color(0.76, 0.92, 1.0, 0.42 * env_a)
			else:
				col = Color(0.54, 0.74, 0.92, 0.22 * env_a)
			var y_pop := (-clampf(1.0 - dt_w * 4.5, 0.0, 1.0) * 4.5 * sc) if is_cur else 0.0
			_draw_highway_word(c, fnt, str(wd.get("w", "")), Vector2(w_x, ly + y_pop), fsz_arr[wi], col, accent, is_h and is_sung, is_cur, is_outro)

	# Always restore identity transform for all subsequent layers!
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _on_draw_play() -> void:
	var c := _play_canvas
	var w := c.size.x
	var h := c.size.y
	if w <= 1.0 or h <= 1.0:
		return
	var sc := minf(w / 1280.0, h / 720.0)
	var shake := Vector2.ZERO
	if _shake_mag > 0.1:
		shake = Vector2(_rng.randf_range(-_shake_mag, _shake_mag), _rng.randf_range(-_shake_mag, _shake_mag))

	_draw_rhythm_strings(c, w, h, sc, shake)
	_draw_highway_lyrics(c, w, h, sc, shake)
	_draw_receptors(c, w, h, sc, shake)
	_draw_drafter_electricity(c, w, h, sc, shake)
	_draw_rhythm_notes_3d(c, w, h, sc, shake)
	_draw_active_hold_beam(c, w, h, sc, shake)
	_draw_player_shots(c, w, h, sc, shake)
	_draw_top2_gating_beams(c, w, h, sc, shake)
	_draw_boss(c, w, h, sc, shake)
	_draw_columns(c, w, h, sc, shake)
	_draw_bunkers_below_hitline(c, w, h, sc, shake)
	_draw_player(c, w, h, sc, shake)
	_draw_drops_vfx_particles_popups(c, w, h, sc, shake)
	_draw_judgement(c, w, h, sc, shake)
	_draw_cockpit_panels(c, w, h, sc)
	if _show_debug:
		_draw_debug_overlay(c, w, h, sc)

	if _overdrive_flash > 0.01:
		c.draw_rect(Rect2(0, 0, w, h), Color(_current_accent.r, _current_accent.g, _current_accent.b, _overdrive_flash * 0.12))

	if _boot_timer > 0.0:
		_draw_boot_glitch(c, w, h, sc)


func _draw_drafter_electricity(c: Control, w: float, h: float, sc: float, shake: Vector2) -> void:
	if not _drafter_active and _drafter_pulse <= 0.04:
		return
	var alpha := maxf(_drafter_pulse, 0.90 if _drafter_active else 0.0)
	var t := _song_time

	# 1. Translucent Star-Power electric floor wash across the highway trapezoid
	var tl := _highway_point(-0.5, 0.0, w, h) + shake
	var tr := _highway_point(3.5, 0.0, w, h) + shake
	var br := _highway_point(3.5, 1.04, w, h) + shake
	var bl := _highway_point(-0.5, 1.04, w, h) + shake
	var floor_poly := PackedVector2Array([tl, tr, br, bl])
	c.draw_colored_polygon(floor_poly, Color(0.10, 0.72, 1.0, alpha * (0.065 + _beat_pulse * 0.045)))

	# Traveling kinetic energy chevrons gliding down the electrified runway
	for ci in range(3):
		var u_c := fmod(t * 1.15 + float(ci) / 3.0, 1.0)
		var cl := _highway_point(-0.46, u_c, w, h) + shake
		var cr := _highway_point(3.46, u_c, w, h) + shake
		var cm := _highway_point(1.5, minf(1.03, u_c + 0.045), w, h) + shake
		var ca := sin(u_c * PI) * alpha * 0.26
		var chev := PackedVector2Array([cl, cm, cr])
		c.draw_polyline(chev, Color(0.32, 0.94, 1.0, ca), 2.4 * sc, true)
		c.draw_polyline(chev, Color(0.92, 0.99, 1.0, ca * 0.85), 1.0 * sc, true)

	# 2. Sleek plasma rails along outer highway borders (smooth glowing bloom + traveling pulses, zero ugly jitter!)
	for side_f: float in [-0.5, 3.5]:
		var p_top := _highway_point(side_f, 0.0, w, h) + shake
		var p_bot := _highway_point(side_f, 1.05, w, h) + shake
		c.draw_line(p_top, p_bot, Color(0.14, 0.88, 1.0, alpha * (0.24 + _beat_pulse * 0.14)), 14.0 * sc)
		c.draw_line(p_top, p_bot, Color(0.45, 0.96, 1.0, alpha * 0.68), 4.2 * sc)
		c.draw_line(p_top, p_bot, Color(0.96, 1.0, 1.0, alpha * 0.92), 1.5 * sc)
		# Smooth luminous energy orbs racing down both rails
		for k in range(3):
			var uu := fmod(t * 1.65 + float(k) / 3.0 + (0.16 if side_f > 0.0 else 0.0), 1.0)
			var op := _highway_point(side_f, uu, w, h) + shake
			var oa := sin(uu * PI) * alpha
			c.draw_circle(op, (8.0 + _beat_pulse * 3.0) * sc, Color(0.25, 0.94, 1.0, oa * 0.34))
			c.draw_circle(op, 3.2 * sc, Color(1.0, 1.0, 1.0, oa * 0.95))

	# 3. High-resolution plasma conduits bridging BETWEEN the 4 receptor pads (rim-to-rim so Q/S/D/F stay 100% crisp!)
	var centers: Array[Vector2] = []
	for l in range(LANE_COUNT):
		centers.append(_highway_point(float(l), 1.0, w, h) + shake)
	var pad_rx := 36.0 * sc

	for l in range(LANE_COUNT - 1):
		var a := centers[l] + Vector2(pad_rx * 0.88, 0.0)
		var b := centers[l + 1] - Vector2(pad_rx * 0.88, 0.0)
		if b.x <= a.x + 4.0:
			continue
		var segs := 18
		for strand in range(2):
			var pts := PackedVector2Array()
			var phase_s := t * (16.0 if strand == 0 else -21.0) + float(l) * 2.1 + float(strand) * PI
			var amp := (6.5 if strand == 0 else 4.2) * sc * (1.0 + _beat_pulse * 0.45)
			for si in range(segs + 1):
				var frac := float(si) / float(segs)
				var env := sin(frac * PI)
				var base_p := a.lerp(b, frac)
				var wave := sin(frac * TAU * (1.5 + float(strand) * 0.8) + phase_s) * 0.65 \
					+ sin(frac * TAU * 3.5 - phase_s * 1.3) * 0.35
				base_p.y += wave * amp * env
				pts.append(base_p)
			var scol := Color("22e5ff") if strand == 0 else Color("a855f7")
			c.draw_polyline(pts, Color(scol.r, scol.g, scol.b, alpha * (0.34 if strand == 0 else 0.28)), (7.0 if strand == 0 else 5.0) * sc, true)
			c.draw_polyline(pts, Color(0.92, 0.99, 1.0, alpha * (0.88 if strand == 0 else 0.60)), (1.8 if strand == 0 else 1.2) * sc, true)
		# Crisp glowing conduit terminals at the pad rims
		c.draw_circle(a, 3.6 * sc, Color(0.85, 0.98, 1.0, alpha * 0.92))
		c.draw_circle(b, 3.6 * sc, Color(0.85, 0.98, 1.0, alpha * 0.92))

	# 4. Elegant elliptical orbital shimmer rings hugging each pad (matching receptor 3D perspective!)
	for l in range(LANE_COUNT):
		var ctr := centers[l]
		var lc := LANE_COLORS[l]
		var rx := (41.0 + _beat_pulse * 3.5) * sc
		var ry := rx * 0.62
		var ring_pts := PackedVector2Array()
		for k in range(29):
			var ang := float(k) / 28.0 * TAU
			ring_pts.append(Vector2(ctr.x + cos(ang) * rx, ctr.y + sin(ang) * ry))
		c.draw_polyline(ring_pts, Color(0.28, 0.94, 1.0, alpha * (0.28 + _beat_pulse * 0.24)), 2.2 * sc, true)
		# Rotating comet spark along each pad's orbital ellipse
		var ang0 := t * 4.2 + float(l) * 1.57
		var sp := Vector2(ctr.x + cos(ang0) * rx, ctr.y + sin(ang0) * ry)
		c.draw_circle(sp, 4.5 * sc, Color(lc.r, lc.g, lc.b, alpha * 0.55))
		c.draw_circle(sp, 2.2 * sc, Color(1.0, 1.0, 1.0, alpha * 0.95))


func _draw_receptors(c: Control, w: float, h: float, sc: float, shake: Vector2) -> void:
	# Glowing Guitar Hero fret bar at u=1.0
	var p_left := _highway_point(-0.5, 1.0, w, h) + shake
	var p_right := _highway_point(3.5, 1.0, w, h) + shake
	c.draw_line(p_left, p_right, Color(1, 1, 1, 0.16), (8.0 + _beat_pulse * 4.0) * sc)
	c.draw_line(p_left, p_right, Color(_current_accent.r, _current_accent.g, _current_accent.b, 0.65 + _beat_pulse * 0.30), (2.5 + _beat_pulse * 1.2) * sc)

	var font := UiTheme.mono("bold")
	for l in range(LANE_COUNT):
		var lc := LANE_COLORS[l]
		var center := _highway_point(float(l), 1.0, w, h) + shake
		var is_sel := (l == _player_lane)
		var fl := _lane_flash[l]
		var hb := _lane_hit_beam[l]
		var is_down := _lane_key_down[l] or (is_sel and _fire_held)
		var press_y := (4.0 * sc) if is_down else 0.0
		var r := (30.0 + fl * 6.0 + (3.0 if is_sel else 0.0)) * sc
		var cpos := center + Vector2(0.0, press_y)

		# Outer bloom on active/hit/held receptor
		if is_sel or is_down or fl > 0.05 or hb > 0.05:
			c.draw_circle(cpos, r * 1.55, Color(lc.r, lc.g, lc.b, 0.14 + (0.18 if is_down else 0.0) + fl * 0.28 + hb * 0.26))

		# Guitar Hero Star-Power vertical impact flare on hit!
		if hb > 0.04:
			var top_c := _highway_point(float(l), 0.04, w, h) + shake
			c.draw_line(cpos, top_c, Color(lc.r, lc.g, lc.b, hb * 0.42), 34.0 * sc * hb)
			c.draw_line(cpos, top_c, Color(1, 1, 1, hb * 0.65), 8.0 * sc * hb)

		# 3D beveled Guitar Hero fret pad (elliptical perspective ring!)
		var rx := r * 1.18
		var ry := r * 0.72
		var rim_pts := PackedVector2Array()
		var fill_pts := PackedVector2Array()
		for k in range(24):
			var ang := float(k) / 24.0 * TAU
			rim_pts.append(Vector2(cpos.x + cos(ang) * rx, cpos.y + sin(ang) * ry))
			fill_pts.append(Vector2(cpos.x + cos(ang) * rx * 0.80, cpos.y + sin(ang) * ry * 0.80))
		c.draw_colored_polygon(rim_pts, Color(0.03, 0.05, 0.09, 0.92))
		var fill_a := 0.26 + (0.28 if is_sel else 0.0) + (0.34 if is_down else 0.0) + fl * 0.45
		c.draw_colored_polygon(fill_pts, Color(lc.r, lc.g, lc.b, minf(0.95, fill_a)))
		c.draw_polyline(rim_pts, lc if (is_sel or is_down or fl > 0.1) else Color(lc.r, lc.g, lc.b, 0.78), (3.8 if (is_sel or is_down) else 2.4) * sc, true)
		if is_sel or is_down:
			c.draw_polyline(fill_pts, Color(1, 1, 1, 0.65 + _beat_pulse * 0.30), 1.8 * sc, true)
		if is_sel and _beat_pulse > 0.05:
			var ring_r := r + (1.0 - _beat_pulse) * 28.0 * sc
			c.draw_arc(cpos, ring_r, 0.0, TAU, 36, Color(lc.r, lc.g, lc.b, _beat_pulse * 0.55), 1.8 * sc)
		# Auto-fire Lock-On converging sync ring when player is positioned in front of an arriving note!
		var lo := _lane_lockon[l]
		if is_sel and lo > 0.05:
			var lock_r := r * lerpf(1.95, 1.05, lo)
			c.draw_arc(cpos, lock_r, 0.0, TAU, 32, Color(1.0, 0.96, 0.62, lo * 0.92), 2.6 * sc)

		# Bold Guitar Hero Fret Key (Q / S / D / F) right inside the pad!
		c.draw_string(font, Vector2(cpos.x - 16.0, cpos.y + 5.5 * sc), LANE_LABELS[l], HORIZONTAL_ALIGNMENT_CENTER, 32.0, int(17 * sc), Color(1, 1, 1, 0.98 if (is_sel or is_down) else 0.86))


func _draw_rhythm_notes_3d(c: Control, w: float, h: float, sc: float, shake: Vector2) -> void:
	var font := UiTheme.mono("bold")
	for i in range(_notes.size()):
		var n: Dictionary = _notes[i]
		var st := str(n["state"])
		if st == "hit" or st == "missed":
			continue
		var nt := float(n["t"])
		var nt_end := float(n["t_end"])
		var kind := str(n["kind"])
		var lane := int(n["lane"])
		var note_lead := float(n.get("lead", _current_lead_sec))

		if nt - _song_time > note_lead + 0.06:
			continue
		if kind == "hold":
			if nt_end < _song_time - 0.12:
				continue
		else:
			if nt < _song_time - _good_win - 0.04:
				continue

		var lc := Color("ff3b5c") if kind == "hazard" else LANE_COLORS[lane]
		var u_head := 1.0 - ((nt - _song_time) / note_lead)
		if st == "holding":
			u_head = 1.0

		if kind == "hold":
			var is_choir := bool(n.get("choir", false))
			var gold := Color("ffe066")
			var u_tail := 1.0 - ((nt_end - _song_time) / note_lead)
			var u0 := clampf(u_tail, 0.0, 1.0)
			var u1 := clampf(u_head, 0.0, 1.05)
			if u1 > u0 + 0.005:
				var p_top := _highway_point(float(lane), u0, w, h) + shake
				var p_bot := _highway_point(float(lane), u1, w, h) + shake
				var choir_mul := 1.24 if is_choir else 1.0
				var w_top := lerpf(10.0, 21.0, u0) * sc * choir_mul
				var w_bot := lerpf(10.0, 21.0, clampf(u1, 0.0, 1.0)) * sc * choir_mul
				var outer := PackedVector2Array([
					Vector2(p_top.x - w_top * 1.48, p_top.y),
					Vector2(p_top.x + w_top * 1.48, p_top.y),
					Vector2(p_bot.x + w_bot * 1.48, p_bot.y),
					Vector2(p_bot.x - w_bot * 1.48, p_bot.y),
				])
				var body := PackedVector2Array([
					Vector2(p_top.x - w_top, p_top.y),
					Vector2(p_top.x + w_top, p_top.y),
					Vector2(p_bot.x + w_bot, p_bot.y),
					Vector2(p_bot.x - w_bot, p_bot.y),
				])
				var core := PackedVector2Array([
					Vector2(p_top.x - w_top * 0.36, p_top.y),
					Vector2(p_top.x + w_top * 0.36, p_top.y),
					Vector2(p_bot.x + w_bot * 0.36, p_bot.y),
					Vector2(p_bot.x - w_bot * 0.36, p_bot.y),
				])
				var aura_c := gold if is_choir else lc
				c.draw_colored_polygon(outer, Color(aura_c.r, aura_c.g, aura_c.b, 0.28 if st != "holding" else 0.52))
				c.draw_colored_polygon(body, Color(lc.r, lc.g, lc.b, 0.72 if st != "holding" else 0.94))
				c.draw_colored_polygon(core, Color(1.0, 0.98, 0.88, 0.92) if is_choir else Color(1, 1, 1, 0.85))
				# Harmonic vocal sine-wave helix running along every Choir Laser!
				if is_choir:
					var wave_pts := PackedVector2Array()
					var steps := 14
					for s_i in range(steps + 1):
						var frac := float(s_i) / float(steps)
						var uu := lerpf(u0, u1, frac)
						var wp := _highway_point(float(lane), uu, w, h) + shake
						var amp := lerpf(w_top, w_bot, frac) * 0.92
						var ox := sin(uu * 24.0 - _song_time * 18.0) * amp
						wave_pts.append(Vector2(wp.x + ox, wp.y))
					if wave_pts.size() >= 2:
						c.draw_polyline(wave_pts, Color(1.0, 0.92, 0.45, 0.88), 2.4 * sc, true)
				# End cap
				c.draw_circle(p_top, w_top * 0.95, gold if is_choir else lc)

			# Bright Hold Head gem
			var p_h := _highway_point(float(lane), clampf(u_head, 0.0, 1.05), w, h) + shake
			var r_h := lerpf(15.0, 29.0, clampf(u_head, 0.0, 1.0)) * sc * (1.12 if is_choir else 1.0)
			if is_choir:
				c.draw_circle(p_h, r_h * 1.55, Color(1.0, 0.88, 0.40, 0.34 + _beat_pulse * 0.16))
				c.draw_arc(p_h, r_h * 1.32, 0.0, TAU, 28, Color(1.0, 0.92, 0.50, 0.90), 2.2 * sc)
			else:
				c.draw_circle(p_h, r_h * 1.35, Color(lc.r, lc.g, lc.b, 0.30))
			c.draw_circle(p_h, r_h, lc)
			c.draw_circle(p_h, r_h * 0.54, Color(1, 1, 1, 0.96))
			if st != "holding" and u_head > 0.30 and u_head < 0.94:
				var h_lbl := str(n.get("label", "CHŒUR · RESTER" if is_choir else "RESTER"))
				var pill_w := (148.0 if is_choir else 92.0) * sc
				var pill_h := 18.0 * sc
				var pill_y := p_h.y - r_h - pill_h - 6.0 * sc
				c.draw_rect(Rect2(p_h.x - pill_w * 0.5, pill_y, pill_w, pill_h), Color(0.02, 0.03, 0.07, 0.84))
				c.draw_rect(Rect2(p_h.x - pill_w * 0.5, pill_y, pill_w, pill_h), Color(1.0, 0.90, 0.45, 0.72) if is_choir else Color(lc.r, lc.g, lc.b, 0.65), false, 1.2)
				c.draw_string(font, Vector2(p_h.x - pill_w * 0.5, pill_y + 13.0 * sc), h_lbl, HORIZONTAL_ALIGNMENT_CENTER, pill_w, int(11.0 * sc), Color(1.0, 0.96, 0.70, 1.0) if is_choir else Color(1, 1, 1, 0.96))

		elif kind == "hazard":
			var p := _highway_point(float(lane), clampf(u_head, 0.0, 1.06), w, h) + shake
			var rw := lerpf(24.0, 48.0, clampf(u_head, 0.0, 1.0)) * sc
			var rh := lerpf(10.0, 18.0, clampf(u_head, 0.0, 1.0)) * sc
			if u_head > 0.35:
				var pad_p := _highway_point(float(lane), 1.0, w, h) + shake
				var danger_a := clampf((u_head - 0.35) / 0.65, 0.0, 1.0) * 0.38
				c.draw_line(p, pad_p, Color(1.0, 0.15, 0.28, danger_a), 4.0 * sc)
				c.draw_arc(pad_p, 28.0 * sc, 0.0, TAU, 24, Color(1.0, 0.20, 0.36, danger_a * 1.8), 2.2 * sc)
			var chev := PackedVector2Array([
				Vector2(p.x - rw, p.y - rh * 0.6),
				Vector2(p.x, p.y + rh),
				Vector2(p.x + rw, p.y - rh * 0.6),
				Vector2(p.x + rw * 0.72, p.y - rh),
				Vector2(p.x, p.y + rh * 0.25),
				Vector2(p.x - rw * 0.72, p.y - rh),
			])
			c.draw_colored_polygon(chev, Color(1.0, 0.18, 0.32, 0.92))
			c.draw_polyline(chev, Color(1, 0.85, 0.85, 0.95), 1.8 * sc, true)
			if u_head > 0.15:
				c.draw_string(font, Vector2(p.x - 44.0, p.y - rh - 5.0 * sc), "ESQUIVE !", HORIZONTAL_ALIGNMENT_CENTER, 88.0, int(11 * sc), Color("ff6b81"))

		else:
			# Crisp Guitar Hero Tap Note Gem (scales smoothly with 3D perspective!)
			var p := _highway_point(float(lane), clampf(u_head, 0.0, 1.06), w, h) + shake
			var scale_u := clampf(u_head, 0.0, 1.0)
			var rx := lerpf(17.0, 32.0, scale_u) * sc
			var ry := lerpf(10.0, 19.0, scale_u) * sc
			var near_hit := absf(nt - _song_time) <= _good_win

			# Outer neon halo
			c.draw_circle(p, rx * (1.35 if near_hit else 1.12), Color(lc.r, lc.g, lc.b, 0.28 if near_hit else 0.16))
			# Beveled octagonal Guitar Hero puck
			var pts := PackedVector2Array()
			for k in range(12):
				var ang := float(k) / 12.0 * TAU
				pts.append(Vector2(p.x + cos(ang) * rx, p.y + sin(ang) * ry))
			c.draw_colored_polygon(pts, lc)
			var inner := PackedVector2Array()
			for k in range(12):
				var ang := float(k) / 12.0 * TAU
				inner.append(Vector2(p.x + cos(ang) * rx * 0.62, p.y + sin(ang) * ry * 0.56))
			c.draw_colored_polygon(inner, Color(0.95, 0.99, 1.0, 0.95))
			# Crisp Expert weapon projectile clearly visible inside the approaching note puck!
			var front: Dictionary = _columns[lane]["front"]
			var ekind := str(front.get("kind", "code")) if not front.is_empty() else "code"
			var shot_key := str(EXPERT_PROFILES.get(ekind, EXPERT_PROFILES["code"])["shot"])
			var stex: Texture2D = _textures.get(shot_key, null)
			if stex != null and scale_u > 0.14:
				var sw := rx * 1.22
				var sh := sw * (float(stex.get_height()) / maxf(1.0, float(stex.get_width())))
				c.draw_texture_rect(stex, Rect2(p.x - sw * 0.5, p.y - sh * 0.5, sw, sh), false, Color(1, 1, 1, 0.86))


func _draw_active_hold_beam(c: Control, w: float, h: float, sc: float, shake: Vector2) -> void:
	if _hold_beam_power <= 0.04:
		return
	var is_choir := _active_hold_idx >= 0 and _active_hold_idx < _notes.size() and bool(_notes[_active_hold_idx].get("choir", false))
	var lc := LANE_COLORS[_player_lane]
	var p_bot := _highway_point(_player_visual_lane, 1.08, w, h) + shake
	var target_u := -0.05 if not _columns[_player_lane]["front"].is_empty() else -0.28
	var p_top := _highway_point(float(_player_lane), target_u, w, h) + shake
	var pulse := 1.0 + sin(_song_time * 42.0) * 0.20
	var bw := (32.0 if is_choir else 26.0) * sc * _hold_beam_power * pulse
	if is_choir:
		c.draw_line(p_bot, p_top, Color(1.0, 0.88, 0.42, 0.34 * _hold_beam_power), bw * 2.5)
	c.draw_line(p_bot, p_top, Color(lc.r, lc.g, lc.b, 0.28 * _hold_beam_power), bw * 2.1)
	c.draw_line(p_bot, p_top, Color(lc.r, lc.g, lc.b, 0.82 * _hold_beam_power), bw)
	c.draw_line(p_bot, p_top, Color(1, 1, 1, 0.96 * _hold_beam_power), bw * 0.36)
	if is_choir:
		var helix := PackedVector2Array()
		for k in range(19):
			var f := float(k) / 18.0
			var pt := p_bot.lerp(p_top, f)
			var ox := sin(f * 18.0 - _song_time * 32.0) * bw * 0.95
			helix.append(Vector2(pt.x + ox, pt.y))
		c.draw_polyline(helix, Color(1.0, 0.94, 0.55, 0.92 * _hold_beam_power), 2.8 * sc, true)
	c.draw_circle(p_top, bw * 1.35, Color(1.0, 0.88, 0.45, 0.72 * _hold_beam_power) if is_choir else Color(lc.r, lc.g, lc.b, 0.65 * _hold_beam_power))
	c.draw_circle(p_top, bw * 0.58, Color(1, 1, 1, 0.96 * _hold_beam_power))


func _draw_player_shots(c: Control, w: float, h: float, sc: float, shake: Vector2) -> void:
	for s in _player_shots:
		var lane := int(s["lane"])
		var u := float(s["u"])
		var lc := LANE_COLORS[lane]
		var pos := _highway_point(float(lane), u, w, h) + shake
		var tail := _highway_point(float(lane), minf(1.06, u + 0.14), w, h) + shake
		var style := str(s["style"])
		var bw := (11.0 if style == "overdrive" else (8.5 if style == "perfect" else 5.5)) * sc
		c.draw_line(tail, pos, Color(lc.r, lc.g, lc.b, 0.55), bw * 2.0)
		c.draw_line(tail, pos, Color(1, 1, 1, 0.95), bw * 0.55)
		var pkey := "proj_" + style
		var tex: Texture2D = _textures.get(pkey, _textures.get("proj_perfect", null))
		if tex != null:
			var pw := (40.0 if style == "overdrive" else (30.0 if style == "perfect" else 22.0)) * sc
			var ph := pw * (float(tex.get_height()) / maxf(1.0, float(tex.get_width())))
			c.draw_texture_rect(tex, Rect2(pos.x - pw * 0.5, pos.y - ph * 0.5, pw, ph), false)


func _draw_top2_gating_beams(c: Control, w: float, h: float, sc: float, shake: Vector2) -> void:
	if _boss.is_empty() or not bool(_boss.get("alive", false)) or _gated_lanes.is_empty():
		return
	var bpos := Vector2(w * 0.5, h * float(_boss["y_norm"]) + 18.0 * sc) + shake
	for l: int in _gated_lanes:
		var lc := LANE_COLORS[l]
		var epos := _highway_point(float(l), -0.02, w, h) + shake
		var bw := (4.2 + _beat_pulse * 3.0) * sc
		c.draw_line(bpos, epos, Color(lc.r, lc.g, lc.b, 0.28), bw * 2.6)
		c.draw_line(bpos, epos, Color(lc.r, lc.g, lc.b, 0.85), bw)
		c.draw_line(bpos, epos, Color(1, 1, 1, 0.80), bw * 0.35)
		# Travelling energy packet from Boss core into the gated Expert
		for k in range(2):
			var frac := fmod(_song_time * 1.8 + float(k) * 0.5, 1.0)
			var packet := bpos.lerp(epos, frac)
			c.draw_circle(packet, (5.5 + _beat_pulse * 2.5) * sc, Color(1, 1, 1, 0.92))


func _draw_boss(c: Control, w: float, h: float, sc: float, shake: Vector2) -> void:
	if _boss.is_empty() or not bool(_boss.get("alive", false)):
		return
	var pos := Vector2(w * 0.5, h * float(_boss["y_norm"]) + 10.0 * sc) + shake
	var tex: Texture2D = _textures.get("boss_" + str(_boss["state"]), _textures.get("boss_idle", null))
	if tex != null:
		var bw := 82.0 * sc * (1.0 + _beat_pulse * 0.07)
		var bh := bw * (float(tex.get_height()) / maxf(1.0, float(tex.get_width())))
		var tint := Color(2.2, 2.2, 2.2, 1.0) if float(_boss["hit_flash"]) > 0.0 else Color.WHITE
		c.draw_circle(pos, bw * 0.62, Color(1.0, 0.24, 0.65, 0.16 + _beat_pulse * 0.14))
		c.draw_texture_rect(tex, Rect2(pos.x - bw * 0.5, pos.y - bh * 0.5, bw, bh), false, tint)

	# Centered Boss HP bar cleanly tucked BELOW Top HUD and ABOVE the Boss sprite (zero overlap!)
	var bar_w := 300.0 * sc
	var bar_h := 7.0 * sc
	var bx := w * 0.5 - bar_w * 0.5
	var by := 60.0 * sc
	c.draw_rect(Rect2(bx - 2.0, by - 2.0, bar_w + 4.0, bar_h + 4.0), Color(0.03, 0.04, 0.08, 0.92))
	if _boss_core_broken:
		var pulse_c := Color("ffb830") if int(_song_time * 8.0) % 2 == 0 else Color("ff3ea5")
		c.draw_rect(Rect2(bx, by, bar_w, bar_h), pulse_c)
		c.draw_string(UiTheme.mono("bold"), Vector2(bx, by - 4.0 * sc), "NOYAU BRISÉ · OVERDRIVE FINAL ×2", HORIZONTAL_ALIGNMENT_CENTER, bar_w, int(10.0 * sc), Color("ffb830"))
	else:
		var ratio := clampf(float(_boss["hp"]) / maxf(1.0, float(_boss["max_hp"])), 0.0, 1.0)
		c.draw_rect(Rect2(bx, by, bar_w * ratio, bar_h), Color("ff3ea5"))
		c.draw_string(UiTheme.mono("bold"), Vector2(bx, by - 4.0 * sc), "NOYAU ROUTEUR CENTRAL · TOP-2 GATING", HORIZONTAL_ALIGNMENT_CENTER, bar_w, int(10.0 * sc), Color("ff80c4"))


func _draw_columns(c: Control, w: float, h: float, sc: float, shake: Vector2) -> void:
	var font := UiTheme.mono("bold")
	for l in range(LANE_COUNT):
		var lc := LANE_COLORS[l]
		var col: Dictionary = _columns[l]
		var is_gated := _gated_lanes.has(l)
		var is_sel := (l == _player_lane)

		var front: Dictionary = col["front"]
		if front.is_empty() or not bool(front.get("alive", false)):
			# Clean reinforcement countdown warp shimmer
			var gate_p := _highway_point(float(l), 0.0, w, h) + shake
			c.draw_circle(gate_p, 16.0 * sc, Color(lc.r, lc.g, lc.b, 0.14 + _beat_pulse * 0.10))
			c.draw_arc(gate_p, 18.0 * sc, 0.0, TAU, 20, Color(lc.r, lc.g, lc.b, 0.45), 1.5 * sc)
			continue

		var prof: Dictionary = EXPERT_PROFILES.get(str(front["kind"]), EXPERT_PROFILES["code"])
		var use_act := float(front.get("fire_flash", 0.0)) > 0.0
		var ftex: Texture2D = _textures.get(str(prof["act"] if use_act else prof["idle"]), null)
		if ftex == null:
			continue
		var drop_prog := float(front.get("spawn_drop", 0.0))
		var drop_y := -drop_prog * 28.0 * sc
		var recoil_y := -float(front.get("recoil", 0.0)) * 12.0 * sc
		var bob_y := sin(_song_time * 4.0 + float(l) * 1.4) * 3.0 * sc - _beat_pulse * 3.5 * sc
		var fp := _highway_point(float(l), 0.0, w, h) + Vector2(0.0, recoil_y + bob_y + drop_y) + shake
		var fw := (64.0 if is_gated else 54.0) * sc * (1.0 + _beat_pulse * 0.05)
		var fh := fw * (float(ftex.get_height()) / maxf(1.0, float(ftex.get_width())))

		if drop_prog > 0.05:
			c.draw_arc(fp, fw * (0.45 + drop_prog * 0.55), 0.0, TAU, 24, Color(lc.r, lc.g, lc.b, drop_prog * 0.65), 2.0 * sc)

		var tele := _lane_telegraph[l]
		c.draw_circle(fp, fw * (0.58 + tele * 0.22), Color(lc.r, lc.g, lc.b, 0.26 if is_gated else (0.16 if is_sel else 0.09) + tele * 0.22))
		if tele > 0.05:
			c.draw_arc(fp, fw * (0.86 - tele * 0.26), 0.0, TAU, 28, Color(lc.r, lc.g, lc.b, tele * 0.85), 2.4 * sc)
		if is_gated:
			c.draw_arc(fp, fw * 0.65, _song_time * 3.0, _song_time * 3.0 + TAU * 0.72, 24, Color(1.0, 0.90, 0.45, 0.92), 2.2 * sc)
			c.draw_arc(fp, fw * 0.56, 0.0, TAU, 28, lc, 2.0 * sc)

		var tint := Color(2.3, 2.3, 2.3, 1.0) if float(front["hit_flash"]) > 0.0 else Color(1, 1, 1, 1.0 - drop_prog * 0.45)
		c.draw_texture_rect(ftex, Rect2(fp.x - fw * 0.5, fp.y - fh * 0.5, fw, fh), false, tint)

		# Sleek dark pill backdrop + HP bar + REAL Expert tag matching the active unit (`prof["tag"]`)
		var bar_w := 64.0 * sc
		var ratio := clampf(float(front["hp"]) / maxf(1.0, float(front["max_hp"])), 0.0, 1.0)
		var by := fp.y + fh * 0.5 + 4.0 * sc
		c.draw_rect(Rect2(fp.x - bar_w * 0.5 - 2.0, by - 1.0, bar_w + 4.0, 20.0 * sc), Color(0.02, 0.03, 0.07, 0.78))
		c.draw_rect(Rect2(fp.x - bar_w * 0.5, by, bar_w, 4.0 * sc), Color(0.10, 0.14, 0.22, 0.92))
		c.draw_rect(Rect2(fp.x - bar_w * 0.5, by, bar_w * ratio, 4.0 * sc), lc)
		var tag_txt := ("×2 " + str(prof["tag"])) if is_gated else str(prof["tag"])
		c.draw_string(font, Vector2(fp.x - 42.0 * sc, by + 15.0 * sc), tag_txt, HORIZONTAL_ALIGNMENT_CENTER, 84.0 * sc, maxi(8, int(round(9.0 * sc))), Color(1.0, 0.92, 0.55, 0.98) if is_gated else Color(lc.r, lc.g, lc.b, 0.96))


func _draw_bunkers_below_hitline(c: Control, w: float, h: float, sc: float, shake: Vector2) -> void:
	# Bunkers sit cleanly BELOW the hit-line (never obscuring incoming notes!) as compact shield consoles
	for l in range(LANE_COUNT):
		var bk: Dictionary = _bunkers[l]
		var hp := int(bk["hp"])
		var ratio := clampf(float(hp) / maxf(1.0, float(_bunker_max_hp)), 0.0, 1.0)
		var stage := 3
		if ratio > 0.82:
			stage = 0
		elif ratio > 0.55:
			stage = 1
		elif ratio > 0.18:
			stage = 2
		var tex: Texture2D = _textures.get("bunker_%d" % stage, null)
		var pos := _highway_point(float(l), 1.095, w, h) + shake
		if tex != null:
			var bw := 42.0 * sc
			var bh := bw * (float(tex.get_height()) / maxf(1.0, float(tex.get_width())))
			var tint := Color(1.8, 0.6, 0.6, 1.0) if float(bk["flash"]) > 0.0 else Color(0.85, 0.92, 1.0, 0.85 if hp > 0 else 0.35)
			c.draw_texture_rect(tex, Rect2(pos.x - bw * 0.5, pos.y - bh * 0.5, bw, bh), false, tint)
		# Mini shield pips
		var lc := LANE_COLORS[l]
		for pip in range(_bunker_max_hp):
			var px := pos.x + (float(pip) - float(_bunker_max_hp - 1) * 0.5) * 8.0 * sc
			var py := pos.y + 12.0 * sc
			c.draw_rect(Rect2(px - 2.8 * sc, py, 5.6 * sc, 2.5 * sc), lc if pip < hp else Color(0.18, 0.22, 0.30, 0.7))


func _draw_player(c: Control, w: float, h: float, sc: float, shake: Vector2) -> void:
	var pos := _highway_point(_player_visual_lane, 1.158, w, h) + shake
	var lc := LANE_COLORS[_player_lane]
	var pkey := "player_idle_%d" % (int(_song_time * 8.0) % 6)
	if _overheated:
		var ridx := clampi(int((1.0 - _reload_timer / OVERHEAT_DURATION) * 6.0), 0, 5)
		pkey = "player_reload_%d" % ridx
	elif _glitch_timer > 0.0:
		pkey = "player_glitch_%d" % (int(_song_time * 24.0) % 2)
	elif _shoot_anim_timer > 0.0 or _hold_beam_power > 0.1:
		var sidx := clampi(int((1.0 - _shoot_anim_timer / 0.22) * 6.0), 0, 5)
		pkey = "player_shoot_%d" % sidx
	elif _lane_snap_anim > 0.0 and _last_lane_dir != 0:
		pkey = "player_left_1" if _last_lane_dir < 0 else "player_right_1"

	# Subtle ground halo under player matching active lane color
	c.draw_circle(pos + Vector2(0.0, 12.0 * sc), 32.0 * sc, Color(lc.r, lc.g, lc.b, 0.20 + _beat_pulse * 0.12))

	var tex: Texture2D = _textures.get(pkey, _textures.get("player_idle_0", null))
	if tex != null:
		var pw := 68.0 * sc
		var ph := pw * (float(tex.get_height()) / maxf(1.0, float(tex.get_width())))
		var tint := Color(1, 1, 1, 0.45 if (_invuln_timer > 0.0 and int(_song_time * 18.0) % 2 == 0) else 1.0)
		c.draw_texture_rect(tex, Rect2(pos.x - pw * 0.5, pos.y - ph * 0.5, pw, ph), false, tint)

	if _shield_timer > 0.0 or _shield_hit_timer > 0.0:
		var skey := "player_shield_hit" if _shield_hit_timer > 0.0 else ("player_shield_%d" % (int(_song_time * 8.0) % 2))
		var stex: Texture2D = _textures.get(skey, null)
		if stex != null:
			var sw := 84.0 * sc
			var sh := sw * (float(stex.get_height()) / maxf(1.0, float(stex.get_width())))
			c.draw_texture_rect(stex, Rect2(pos.x - sw * 0.5, pos.y - sh * 0.5, sw, sh), false, Color(1, 1, 1, 0.85))


func _draw_drops_vfx_particles_popups(c: Control, w: float, h: float, sc: float, shake: Vector2) -> void:
	for v in _vfx:
		var frac := clampf(float(v["age"]) / maxf(0.01, float(v["dur"])), 0.0, 0.99)
		var vkey := ("vfx_explode_%d" if str(v["kind"]) == "explode" else "vfx_impact_%d") % int(floor(frac * 6.0))
		var tex: Texture2D = _textures.get(vkey, null)
		if tex == null:
			continue
		var u := clampf((float(v["y_norm"]) - HIGHWAY_TOP_Y) / maxf(0.01, HIT_Y_NORM - HIGHWAY_TOP_Y), -0.25, 1.15)
		var pos := _highway_point(float(v["lane"]), u, w, h) + shake
		var vw := (96.0 if str(v["kind"]) == "explode" else 62.0) * sc
		var vh := vw * (float(tex.get_height()) / maxf(1.0, float(tex.get_width())))
		c.draw_texture_rect(tex, Rect2(pos.x - vw * 0.5, pos.y - vh * 0.5, vw, vh), false)

	for pt in _particles:
		var a := clampf(float(pt["life"]) / float(pt["max_life"]), 0.0, 1.0)
		var u := clampf((float(pt["y_norm"]) - HIGHWAY_TOP_Y) / maxf(0.01, HIT_Y_NORM - HIGHWAY_TOP_Y), -0.2, 1.1)
		var base := _highway_point(float(pt["lane"]), u, w, h) + shake
		var col: Color = pt["color"]
		var gp := base + Vector2(float(pt["ox"]) * sc, float(pt["oy"]) * sc)
		if bool(pt.get("glyph", false)):
			# Hand-drawn eighth-note so no font glyph can ever turn into a box.
			var nc := Color(col.r, col.g, col.b, a)
			var sz := float(pt["size"]) * sc * (0.55 + a * 0.45)
			c.draw_circle(gp, sz * 0.30, nc)
			c.draw_line(gp + Vector2(sz * 0.27, -sz * 0.05), gp + Vector2(sz * 0.27, -sz * 1.05), nc, maxf(1.0, sz * 0.13))
			c.draw_line(gp + Vector2(sz * 0.27, -sz * 1.05), gp + Vector2(sz * 0.68, -sz * 0.82), nc, maxf(1.0, sz * 0.13))
		else:
			c.draw_circle(gp, float(pt["size"]) * sc * a, Color(col.r, col.g, col.b, a))


func _draw_judgement(c: Control, w: float, h: float, sc: float, shake: Vector2) -> void:
	if _judge_life <= 0.0 or _judge_text.is_empty():
		return
	var a := clampf(_judge_life / maxf(0.001, _judge_max_life), 0.0, 1.0)
	var pop := 1.0 + (1.0 - a) * 0.18
	var anchor := _highway_point(float(_judge_lane), 1.04, w, h) + shake
	var font := UiTheme.sans("black")
	var fsz := int(round(16.0 * sc * pop))
	var txt := _judge_text
	var tw := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
	var has_detail := not _judge_detail.is_empty()
	var detail_h := 10.0 * sc if has_detail else 0.0
	var pill := Rect2(anchor.x - tw * 0.5 - 9.0 * sc, anchor.y - float(fsz) - 2.0 * sc, tw + 18.0 * sc, float(fsz) + 8.0 * sc + detail_h)
	c.draw_rect(pill, Color(0.01, 0.02, 0.045, 0.58 * a))
	c.draw_rect(pill, Color(_judge_color.r, _judge_color.g, _judge_color.b, 0.55 * a), false, 1.2)
	c.draw_string(font, anchor + Vector2(-tw * 0.5 + 1.5, 1.5), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color(0.0, 0.0, 0.0, a * 0.8))
	c.draw_string(font, anchor + Vector2(-tw * 0.5, 0.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color(_judge_color.r, _judge_color.g, _judge_color.b, a))
	if has_detail:
		var dfont := UiTheme.mono("bold")
		var dsz := maxi(8, int(round(9.5 * sc)))
		var dw := dfont.get_string_size(_judge_detail, HORIZONTAL_ALIGNMENT_LEFT, -1, dsz).x
		c.draw_string(dfont, anchor + Vector2(-dw * 0.5, 11.0 * sc), _judge_detail, HORIZONTAL_ALIGNMENT_LEFT, -1, dsz, Color(0.85, 0.95, 1.0, a * 0.85))


func _draw_rhythm_strings(c: Control, w: float, h: float, sc: float, shake: Vector2) -> void:
	# The four lane rails are strings. They vibrate with the live music and
	# with each hit; the pitch of the note changes the visible wavelength.
	for l in range(LANE_COUNT):
		var lc := LANE_COLORS[l]
		var energy := float(_lane_energy[l])
		var amp := (0.7 + energy * 6.0 + _current_rms * 1.6) * sc
		var pitch := int(_lane_pitch[l])
		var wave_n := 9.0 + float(pitch % 12) * 0.55
		var pts := PackedVector2Array()
		for k in range(26):
			var u := float(k) / 25.0
			var p := _highway_point(float(l), u, w, h) + shake
			var ox := sin(u * wave_n - _song_time * 8.0 + float(l) * 1.6) * amp * (0.18 + u * 0.82)
			pts.append(Vector2(p.x + ox, p.y))
		if pts.size() >= 2:
			var a := 0.10 + energy * 0.34 + _current_rms * 0.08
			c.draw_polyline(pts, Color(lc.r, lc.g, lc.b, a), (0.9 + energy * 1.5) * sc, true)


func _draw_debug_overlay(c: Control, w: float, h: float, sc: float) -> void:
	var font := UiTheme.mono("bold")
	var lines := [
		"SYNC  song %.3f  raw %.3f  target %.3f" % [_song_time, _dbg_raw, _dbg_target],
		"      drift %+.1f ms  latency %d ms  offset %+d ms" % [_dbg_err * 1000.0, int(round(_dbg_latency * 1000.0)), int(round(_user_offset_ms))],
		"BEAT  idx %d / %d  phase %.3f  fps %d" % [_last_beat_idx, _beat_times.size(), _beat_phase, Engine.get_frames_per_second()],
		"NOTE  %d / %d judged  %d missed  mode %s" % [_total_judged, _notes.size(), _missed_notes, _difficulty],
	]
	var box := Rect2(w - 430.0 * sc, h - 102.0 * sc, 414.0 * sc, 90.0 * sc)
	c.draw_rect(box, Color(0.0, 0.0, 0.0, 0.72))
	for i in range(lines.size()):
		c.draw_string(font, box.position + Vector2(8.0 * sc, (18.0 + float(i) * 18.0) * sc), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, int(11.0 * sc), Color(0.72, 0.96, 1.0, 0.9))


func _draw_cockpit_panels(c: Control, w: float, h: float, sc: float) -> void:
	var font := UiTheme.mono("bold")
	var accent := Color("22e5ff") if _drafter_active else _current_accent

	# TOP FULL-WIDTH SONG PROGRESS TIMELINE (0:00 -> 2:30 with musical section markers!)
	var prog_h := maxf(4.0, 4.5 * sc)
	var song_frac := clampf(_song_time / maxf(1.0, _duration_sec), 0.0, 1.0)
	c.draw_rect(Rect2(0.0, 0.0, w, prog_h), Color(0.04, 0.06, 0.12, 0.92))
	c.draw_rect(Rect2(0.0, 0.0, w * song_frac, prog_h), accent)
	c.draw_circle(Vector2(w * song_frac, prog_h * 0.5), prog_h * 1.15, Color(1, 1, 1, 0.92))
	for seg in _bpm_timeline:
		var st := float(seg.get("t_start", 0.0))
		if st > 1.0:
			var mx := w * clampf(st / maxf(1.0, _duration_sec), 0.0, 1.0)
			c.draw_line(Vector2(mx, 0.0), Vector2(mx, prog_h + 3.0 * sc), Color(1, 1, 1, 0.45), 1.2)

	# SLEEK DRAFTER PARALLELISM CONDUIT (ultra-thin glowing neon bar tucked cleanly between receptors & bunkers!)
	var rail_l_hit := _highway_point(-0.5, 1.0, w, h).x
	var rail_r_hit := _highway_point(3.5, 1.0, w, h).x
	var center_x := (rail_l_hit + rail_r_hit) * 0.5
	var ribbon_w := minf(360.0 * sc, (rail_r_hit - rail_l_hit) * 0.62)
	var bar_h := 4.5 * sc
	var bar_y := h * 0.828
	var rx0 := center_x - ribbon_w * 0.5
	var charge_frac := 1.0 if _drafter_active else clampf(float(_combo) / float(DRAFTER_THRESHOLD), 0.0, 1.0)
	var rb_col := Color("22e5ff") if _drafter_active else Color(accent.r, accent.g, accent.b, 0.78)
	c.draw_line(Vector2(rx0, bar_y), Vector2(rx0 + ribbon_w, bar_y), Color(0.08, 0.12, 0.22, 0.85), bar_h + 2.0 * sc)
	if charge_frac > 0.005:
		var fill_x := rx0 + ribbon_w * charge_frac
		if _drafter_active:
			c.draw_line(Vector2(rx0, bar_y), Vector2(fill_x, bar_y), Color(0.20, 0.92, 1.0, 0.34 + _beat_pulse * 0.18), bar_h * 3.0)
		c.draw_line(Vector2(rx0, bar_y), Vector2(fill_x, bar_y), rb_col, bar_h)
		c.draw_circle(Vector2(fill_x, bar_y), bar_h * 0.85, Color(1.0, 1.0, 1.0, 0.95))
	var rb_txt := ("DRAFTER ×%d  ·  %d COMBO" % [DRAFTER_GAIN_MULT, _combo]) if _drafter_active else ("DRAFTER  %d / %d" % [_combo, DRAFTER_THRESHOLD])
	c.draw_string(font, Vector2(rx0, bar_y - 5.0 * sc), rb_txt, HORIZONTAL_ALIGNMENT_CENTER, ribbon_w, maxi(8, int(round(9.0 * sc))), Color(0.76, 0.98, 1.0, 0.95) if _drafter_active else Color(0.70, 0.84, 0.96, 0.72))

	# INNER-FLANK COCKPIT PODS HUGGING THE HIGHWAY RAILS (zero corner-looking!)
	var rail_l_mid := _highway_point(-0.5, 0.78, w, h).x
	var rail_r_mid := _highway_point(3.5, 0.78, w, h).x
	var card_w := clampf(154.0 * sc, 128.0 * sc, maxf(120.0 * sc, rail_l_mid - 20.0 * sc))
	var card_h := 124.0 * sc
	var lx := maxf(10.0 * sc, rail_l_mid - card_w - 14.0 * sc)
	var rx := minf(w - card_w - 10.0 * sc, rail_r_mid + 14.0 * sc)
	var cy := h * 0.60

	# LEFT POD: Integrity + Multiplier + Drafter Banner
	_draw_glass_card(c, Rect2(lx, cy, card_w, card_h), accent)
	var pad := 10.0 * sc
	c.draw_string(font, Vector2(lx + pad, cy + 20.0 * sc), "INTÉGRITÉ %d/%d" % [_hp, _max_hp], HORIZONTAL_ALIGNMENT_LEFT, card_w - pad * 2.0, maxi(9, int(round(10.5 * sc))), UiTheme.TEXT)
	var seg_gap := 2.0 * sc
	var seg_w := (card_w - pad * 2.0 - seg_gap * float(maxi(0, _max_hp - 1))) / float(maxi(1, _max_hp))
	for s_i in range(_max_hp):
		var sx := lx + pad + float(s_i) * (seg_w + seg_gap)
		var scol := Color("38f99a") if _hp > 3 else Color("ff3b5c")
		c.draw_rect(Rect2(sx, cy + 27.0 * sc, seg_w, 9.0 * sc), scol if s_i < _hp else Color(0.10, 0.14, 0.22, 0.85))

	var mult := _combo_mult()
	var mcol := Color("22e5ff") if _drafter_active else (Color("ffb830") if mult >= 2 else UiTheme.TEXT)
	c.draw_string(font, Vector2(lx + pad, cy + 56.0 * sc), "MULTIPLICATEUR", HORIZONTAL_ALIGNMENT_LEFT, card_w - pad * 2.0, maxi(8, int(round(9.5 * sc))), UiTheme.TEXT_MUTED)
	c.draw_string(UiTheme.sans("black"), Vector2(lx + pad, cy + 88.0 * sc), "×%d" % mult, HORIZONTAL_ALIGNMENT_LEFT, 68.0 * sc, maxi(18, int(round(25.0 * sc))), mcol)
	c.draw_string(font, Vector2(lx + pad + 56.0 * sc, cy + 84.0 * sc), "COMBO %d" % _combo, HORIZONTAL_ALIGNMENT_LEFT, card_w - pad * 2.0 - 56.0 * sc, maxi(9, int(round(11.0 * sc))), UiTheme.TEXT)
	if _drafter_active:
		c.draw_string(font, Vector2(lx + pad, cy + 109.0 * sc), "PARALLÉLISME ×2", HORIZONTAL_ALIGNMENT_LEFT, card_w - pad * 2.0, maxi(8, int(round(9.5 * sc))), Color("22e5ff"))
	else:
		c.draw_rect(Rect2(lx + pad, cy + 104.0 * sc, card_w - pad * 2.0, 6.0 * sc), Color(0.08, 0.12, 0.18, 0.9))
		c.draw_rect(Rect2(lx + pad, cy + 104.0 * sc, (card_w - pad * 2.0) * charge_frac, 6.0 * sc), mcol)

	if _toast_life > 0.0 and not _toast_text.is_empty():
		var ta := clampf(_toast_life / maxf(0.001, _toast_max_life), 0.0, 1.0)
		var tr := Rect2(lx, cy - 23.0 * sc, card_w, 19.0 * sc)
		c.draw_rect(tr, Color(0.02, 0.03, 0.06, 0.84 * ta))
		c.draw_rect(tr, Color(_toast_color.r, _toast_color.g, _toast_color.b, 0.56 * ta), false, 1.0)
		c.draw_string(font, tr.position + Vector2(6.0 * sc, 13.0 * sc), _toast_text, HORIZONTAL_ALIGNMENT_LEFT, card_w - 12.0 * sc, maxi(8, int(round(9.5 * sc))), Color(_toast_color.r, _toast_color.g, _toast_color.b, ta))

	# RIGHT POD: 4-Stem Column Equalizer (Basse / Arp / Lead / Chœur) + Rhythm Accuracy
	_draw_glass_card(c, Rect2(rx, cy, card_w, card_h), accent)
	c.draw_string(font, Vector2(rx + pad, cy + 20.0 * sc), "PISTES STEMS LIVE", HORIZONTAL_ALIGNMENT_LEFT, card_w - pad * 2.0, maxi(8, int(round(9.5 * sc))), Color(accent.r, accent.g, accent.b, 0.92))

	var eq_x0 := rx + pad
	var eq_base_y := cy + 74.0 * sc
	var eq_max_h := 44.0 * sc
	var bw := (card_w - pad * 2.0 - 7.0 * 3.0 * sc) / 8.0
	for b in range(8):
		var lane_idx := mini(LANE_COUNT - 1, b / 2)
		var val := clampf(maxf(_current_eq8[b], _lane_energy[lane_idx] * 0.78), 0.08, 1.0)
		var bh := val * eq_max_h
		var bcol := LANE_COLORS[lane_idx]
		var bx := eq_x0 + float(b) * (bw + 3.0 * sc)
		c.draw_rect(Rect2(bx, eq_base_y - bh, bw, bh), Color(bcol.r, bcol.g, bcol.b, 0.90))

	var col_w4 := (card_w - pad * 2.0) / 4.0
	for l in range(LANE_COUNT):
		c.draw_string(font, Vector2(eq_x0 + float(l) * col_w4, cy + 89.0 * sc), LANE_STEM_SHORT[l], HORIZONTAL_ALIGNMENT_CENTER, col_w4, maxi(7, int(round(7.8 * sc))), LANE_COLORS[l])

	var pct_txt := ("PRÉCISION %d%%" % compute_rhythm_pct(_perfect_hits, _good_hits, _total_judged)) if _total_judged > 0 else "PRÉCISION --%"
	c.draw_string(font, Vector2(rx + pad, cy + 111.0 * sc), pct_txt, HORIZONTAL_ALIGNMENT_LEFT, card_w - pad * 2.0, maxi(8, int(round(10.0 * sc))), UiTheme.TEXT)

	# Expert kill badge: compact right edge of highway
	if _expert_badge_timer > 0.0 and _textures.has("hud_expert_defeated"):
		var etex: Texture2D = _textures["hud_expert_defeated"]
		var ew := 86.0 * sc
		var eh := ew * (float(etex.get_height()) / maxf(1.0, float(etex.get_width())))
		c.draw_texture_rect(etex, Rect2(rx, cy - eh - 8.0 * sc, ew, eh), false, Color(1, 1, 1, clampf(_expert_badge_timer, 0.0, 1.0)))

	# Edge lights pulse with beat + Drafter Parallelism energy
	var edge_a := clampf(_beat_pulse * 0.10 + _downbeat_pulse * 0.07 + (0.06 if _drafter_active else 0.0), 0.0, 0.24)
	if edge_a > 0.005:
		c.draw_rect(Rect2(0.0, 0.0, 3.0 * sc, h), Color(accent.r, accent.g, accent.b, edge_a))
		c.draw_rect(Rect2(w - 3.0 * sc, 0.0, 3.0 * sc, h), Color(accent.r, accent.g, accent.b, edge_a))


func _draw_glass_card(c: Control, r: Rect2, accent: Color) -> void:
	c.draw_rect(r, Color(0.024, 0.036, 0.068, 0.84))
	c.draw_rect(r, Color(accent.r, accent.g, accent.b, 0.46), false, 1.4)
	c.draw_line(Vector2(r.position.x, r.position.y), Vector2(r.position.x + r.size.x, r.position.y), Color(accent.r, accent.g, accent.b, 0.85), 2.0)


func _draw_boot_glitch(c: Control, w: float, h: float, sc: float) -> void:
	c.draw_rect(Rect2(0, 0, w, h), Color(0.015, 0.022, 0.045, 0.90))
	for i in range(14):
		var gy := _rng.randf_range(0.0, h)
		var gh := _rng.randf_range(4.0, 22.0) * sc
		var gx := _rng.randf_range(-40.0, 40.0) * sc
		c.draw_rect(Rect2(gx, gy, w, gh), Color(0.14, 0.90, 1.0, 0.14))
	c.draw_string(UiTheme.mono("bold"), Vector2(w * 0.5 - 280.0, h * 0.48), "SYSTEM OVERRIDE // MIXTURE OF EXPERTS", HORIZONTAL_ALIGNMENT_CENTER, 560.0, int(22 * sc), Color("22e5ff"))


func _mono_label(text_val: String, font_size: int, col: Color) -> Label:
	var lbl := Label.new()
	lbl.text = text_val
	lbl.add_theme_font_override("font", UiTheme.mono("bold"))
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", col)
	return lbl
