class_name CombatView
extends Control

## Combat table drawn over a playmat. The mat provides the frame; the UI only
## places what is needed: a compact HUD, the opponent band, two board rows, a
## fanned hand and a single primary action.

signal finished(won: bool)

var combat: CombatState
var enemy_data: Dictionary = {}
var act := 1

var _selected_model = null
var _targeting_card = null
var _targeting_scope := ""
var _inspected_card: CardInstance = null
var _overlay: Control = null
var _fx: Control
var _rebuild_queued := false
var _busy := false
var _hint_label: Label
var _enemy_board_row: HBoxContainer
var _player_board_row: HBoxContainer
var _hand_fan: HandFan
var _hud_left: Control
var _hud_hp: Control
var _hud_gpu: Control
var _turn_pill: Control
var _enemy_panel: Control
var _plan_panel: Control
var _end_button: BaseButton
var _toast_panel: Control
var _preview: Control
var _preview_placeholder: Control
var _hand_prev: TextureButton
var _hand_next: TextureButton
var _hand_page_label: Label
var _model_views: Dictionary = {}
var _enemy_views: Dictionary = {}
var _intro_shown := false
var _enemy_phase := false
var _enemy_step_fast := false
var _enemy_step_panel: Control = null
var _enemy_step_button: Button = null
var _enemy_step_accepts := false
var _auto_attacking := false
var _suppress_changed := false
var _pulse_tween: Tween
var _theme_installed := false
var _gofai_reset_active := false
var _gofai_reset_manual := false
var _gofai_flash_pending := false
var _last_gpu_income := 0
var _stunned_uids: Dictionary = {}
var _last_seen_turn := 0
var _last_archetype_toast := ""
var _profile_toasts_shown := false
var _mutation_selecting := false
var _last_vp := Vector2.ZERO

# Computed responsive layout rects (1280x720, 1280x760/800 Steam Deck and
# 1600x720+ phones). The HUD is 120 px tall so the 9-slice art keeps its
# corners and its three player bays.
var _arena_x := 18.0
var _arena_w := 1244.0
var _hud_left_rect := Rect2(18, 8, 800, 96)
var _turn_pill_rect := Rect2(830, 8, 432, 96)
var _enemy_panel_rect := Rect2(18, 112, 983, 92)
var _enemy_board_rect := Rect2(18, 212, 1244, 120)
var _player_board_rect := Rect2(18, 340, 1244, 120)
var _pager_rect := Rect2(18, 466, 100, 24)
var _hint_rect := Rect2(126, 466, 875, 24)
var _hand_rect := Rect2(18, 498, 984, 216)
var _end_rect := Rect2(1013, 498, 249, 76)
var _rules_btn_rect := Rect2(1013, 624, 249, 36)
var _hand_prev_rect := Rect2(22, 467, 22, 22)
var _hand_next_rect := Rect2(48, 467, 22, 22)
var _hand_page_rect := Rect2(74, 467, 40, 22)
var _plan_rect := Rect2(1013, 212, 249, 160)
var _preview_rect := Rect2(1013, 380, 249, 110)
var _hand_card_size := Vector2(184, 216)

## Palette de lecture du HUD : chaque information a sa couleur, claire et
## franche, pour se distinguer d'un coup d'œil sur le matériau forgé.
const HUD_WHITE := Color("fff9ec")          # valeurs : quasi blanc, 17:1
const HUD_HP_RIM := Color("86e05f")         # cerclage vert vif
const HUD_HP_LABEL := Color("ff9d7a")
const HUD_GPU_RIM := Color("ffc63f")        # cerclage or vif
const HUD_GPU_LABEL := Color("ffc63f")
const HUD_PILE_DRAW := Color("6fe6d4")
const HUD_PILE_DISCARD := Color("c39bf7")
const HUD_MUTED := Color("fff0d4")

const BOARD_CARD := Vector2(108, 120)
const BOARD_GAP := 12

## Enemy turn pacing: every step flows on its own. A step holds for
## ENEMY_STEP_DELAY, then advances; clicking or pressing Enter skips
## immediately and speeds the rest of the turn up. The reading bar under
## each step panel shows the remaining time, so the turn reads like a
## sentence, not a form to fill.
const ENEMY_STEP_DELAY := 0.7
const ENEMY_STEP_FAST_DELAY := 0.3

func setup(combat_state: CombatState, data: Dictionary, act_number: int = 1) -> void:
	combat = combat_state
	enemy_data = data
	act = act_number
	combat.changed.connect(_on_combat_changed)
	combat.combat_finished.connect(_on_combat_finished)
	if is_inside_tree():
		_rebuild()
		call_deferred("_show_start_banner")

## Hook for the future GOFAI fusion: the core can call this when a GOFAI card
## caps the GPU progression.
func notify_gofai_reset() -> void:
	_gofai_reset_manual = true
	_gofai_reset_active = true
	_gofai_flash_pending = true
	_log_event("Progression GPU ramenée à 5 (GOFAI).")
	if is_inside_tree():
		_rebuild()

func _ready() -> void:
	_install_theme()
	if not resized.is_connected(_on_resized):
		resized.connect(_on_resized)
	if get_parent() != null and not get_parent().child_entered_tree.is_connected(_on_sibling_added):
		get_parent().child_entered_tree.connect(_on_sibling_added)
	if combat != null and get_child_count() == 0:
		_rebuild()
	if combat != null:
		call_deferred("_show_start_banner")

func _on_resized() -> void:
	if combat == null or not is_inside_tree() or _busy:
		return
	var vp := UiTheme.viewport_size(self)
	if vp.distance_to(_last_vp) > 8.0:
		_deferred_rebuild()

func _compute_rects() -> void:
	var vp := UiTheme.viewport_size(self)
	_last_vp = vp
	var insets := UiTheme.safe_insets(self)
	var left_x: float = 18.0 + float(insets["left"])
	var right_x: float = vp.x - 18.0 - float(insets["right"])
	var usable_w: float = maxf(1160.0, right_x - left_x)
	_arena_w = minf(usable_w, 1420.0)
	_arena_x = left_x + (usable_w - _arena_w) * 0.5
	var top_y: float = 8.0 + float(insets["top"]) * 0.5
	var bottom_pad: float = 6.0 + float(insets["bottom"]) * 0.5
	var hud_h := 108.0

	# Two forged plates, art fully visible: vitality and resources on the
	# left, the turn state on the right. Legibility comes from the type
	# (size + dark outline), never from hiding the material.
	var player_w: float = clampf(roundf(_arena_w * 0.643), 800.0, 900.0)
	var turn_w: float = _arena_w - player_w - 12.0
	_hud_left_rect = Rect2(_arena_x, top_y, player_w, hud_h)
	_turn_pill_rect = Rect2(_arena_x + player_w + 12.0, top_y, turn_w, hud_h)

	var rail_w := clampf(roundf(_arena_w * 0.225), 276.0, 300.0)
	var enemy_y := top_y + hud_h + 8.0
	var enemy_h := 100.0
	_enemy_panel_rect = Rect2(_arena_x, enemy_y, _arena_w - rail_w - 12.0, enemy_h)
	# The rail is a reading rail: the enemy plan sits at the top, at the
	# exact height of the opponent band, then the card preview slot, then
	# the end-turn button. No permanent log, no dashboard summary: the
	# sequential enemy phase and the plan panel already tell the story.
	var rail_x: float = _arena_x + _arena_w - rail_w
	var rail_h: float = 196.0
	_plan_rect = Rect2(rail_x, enemy_y, rail_w, rail_h)
	_preview_rect = Rect2(rail_x, enemy_y + rail_h + 8.0, rail_w, 158.0)

	var hand_h := 216.0
	_hand_card_size = Vector2(184, hand_h)
	var hand_y: float = vp.y - bottom_pad - hand_h
	var footer_h := 24.0
	var footer_y: float = hand_y - 8.0 - footer_h
	var bottom_w: float = _arena_w - rail_w - 12.0
	_hint_rect = Rect2(_arena_x + 108.0, footer_y, bottom_w - 108.0, footer_h)
	_pager_rect = Rect2(_arena_x, footer_y, 100.0, footer_h)
	_hand_prev_rect = Rect2(_arena_x + 4.0, footer_y + 1.0, 22.0, 22.0)
	_hand_next_rect = Rect2(_arena_x + 30.0, footer_y + 1.0, 22.0, 22.0)
	_hand_page_rect = Rect2(_arena_x + 56.0, footer_y + 1.0, 40.0, 22.0)
	_hand_rect = Rect2(_arena_x, hand_y, bottom_w, hand_h)

	var board_top := enemy_y + enemy_h + 8.0
	var board_zone: float = footer_y - 6.0 - board_top
	var board_gap: float = clampf(board_zone - 2.0 * BOARD_CARD.y, 8.0, 32.0)
	var board_extra: float = maxf(0.0, board_zone - (2.0 * BOARD_CARD.y + board_gap))
	var board_y: float = board_top + board_extra * 0.5
	# Boards stop before the reading rail: the plan panel owns the right
	# column from the opponent band down, with no overlap behind it.
	var board_w: float = _arena_w - rail_w - 12.0
	_enemy_board_rect = Rect2(_arena_x, board_y, board_w, BOARD_CARD.y)
	_player_board_rect = Rect2(_arena_x, board_y + BOARD_CARD.y + board_gap, board_w, BOARD_CARD.y)

	_end_rect = Rect2(rail_x, hand_y, rail_w, 76.0)
	_rules_btn_rect = Rect2(rail_x, hand_y + 84.0, rail_w, 36.0)

func handle_back_request() -> bool:
	for i in range(get_child_count() - 1, -1, -1):
		var child := get_child(i)
		if child is RulesView:
			child.queue_free()
			return true
	if _targeting_card != null or _selected_model != null or _inspected_card != null or _mutation_selecting:
		_cancel_targeting()
		return true
	return false

## The combat tutorial is added by main.gd while the opening banners play.
## Hold it until the table has settled, then reveal it on top.
func _on_sibling_added(node: Node) -> void:
	# Keep the combat tutorial above the fanned hand, but never hide it.
	if node is TutorialOverlay and node is Control:
		(node as Control).z_index = 2000

## Local copy of the project theme so tooltips use the combat art without
## touching the global Theme resource.
func _install_theme() -> void:
	if _theme_installed:
		return
	var local := UiTheme.build_theme()
	var tip := CombatUi.stylebox("panel_tooltip", Vector4(30, 24, 30, 24), Vector4(12, 8, 12, 8))
	local.set_stylebox("panel", "TooltipPanel", tip)
	local.set_font_size("font_size", "TooltipLabel", 11)
	local.set_color("font_color", "TooltipLabel", UiTheme.TEXT)
	theme = local
	_theme_installed = true

## The table is self-explanatory now that the turn plate is permanent. The old
## full-width "PREMIER CONTACT" curtain covered the board for a second and
## delayed reading the hand; keep the hook for compatibility, do nothing.
func _show_start_banner() -> void:
	_intro_shown = true

func _on_combat_changed() -> void:
	# During the enemy phase the view drives the sequence and rebuilds at each
	# step itself. Rebuilding from the signal would destroy _fx and the active
	# action card / banner mid-animation.
	if _busy or _suppress_changed:
		return
	if _rebuild_queued:
		return
	_rebuild_queued = true
	call_deferred("_deferred_rebuild")

func _deferred_rebuild() -> void:
	_rebuild_queued = false
	if _busy or _suppress_changed or not is_inside_tree():
		return
	_rebuild()

func _on_combat_finished(won: bool) -> void:
	_clear_enemy_step()
	call_deferred("_emit_finished", won)

func _emit_finished(won: bool) -> void:
	Sfx.play("victory" if won else "defeat", -6.0)
	await _wait(0.9)
	finished.emit(won)

func _wait(seconds: float) -> void:
	var tree := get_tree()
	if tree == null:
		return
	await tree.create_timer(seconds).timeout

# ---------------------------------------------------------------------------

func _rebuild() -> void:
	if not is_inside_tree() or combat == null:
		return
	_compute_rects()
	if _selected_model != null and not combat.board.has(_selected_model):
		_selected_model = null
	if _targeting_card != null and not combat.hand.has(_targeting_card):
		_targeting_card = null
		_targeting_scope = ""
	if _inspected_card != null and not combat.hand.has(_inspected_card):
		_inspected_card = null
	if _mutation_selecting and (not combat.mutation_available() or _mutation_candidates().is_empty()):
		_mutation_selecting = false
	if combat.turn != _last_seen_turn:
		_stunned_uids.clear()
		_gofai_reset_manual = false
		_mutation_selecting = false
		_last_seen_turn = combat.turn
	var income_now := combat.current_income("gpu")
	var reset_now := _gofai_reset_manual or (combat.family == "gofai" and combat.gofai_reset_turn == combat.turn)
	if reset_now and not _gofai_reset_active:
		_gofai_flash_pending = true
		_log_event("Progression GPU ramenée à 5 (GOFAI).")
	_gofai_reset_active = reset_now
	_last_gpu_income = income_now
	var kept_page: int = _hand_fan.page if _hand_fan != null and is_instance_valid(_hand_fan) else 0
	_overlay = null
	_toast_panel = null
	_preview = null
	_preview_placeholder = null
	if _pulse_tween != null and _pulse_tween.is_valid():
		_pulse_tween.kill()
	_pulse_tween = null
	_model_views.clear()
	_enemy_views.clear()
	_install_theme()
	UiTheme.clear(self)
	_add_playmat()

	_hud_left = _build_hud_left()
	_place(_hud_left, _hud_left_rect)
	add_child(_hud_left)
	if _gofai_flash_pending and _hud_gpu != null and is_instance_valid(_hud_gpu):
		_gofai_flash_pending = false
		var flash := create_tween().set_ease(Tween.EASE_OUT)
		flash.tween_property(_hud_gpu, "modulate", Color(1.35, 1.18, 0.9, 1.0), 0.18)
		flash.tween_property(_hud_gpu, "modulate", Color(1, 1, 1, 1), 0.45)
	_turn_pill = _build_turn_pill()
	_place(_turn_pill, _turn_pill_rect)
	add_child(_turn_pill)

	_enemy_panel = _build_enemy_panel()
	_place(_enemy_panel, _enemy_panel_rect)
	add_child(_enemy_panel)
	if _targeting_card != null and _targeting_scope == "enemy_model_or_operator":
		_add_operator_target()
	elif _selected_model != null:
		_add_operator_attack_target()

	# Reading rail: the announced enemy plan, always readable, at the height
	# of the opponent band. The log stays available through its button.
	_plan_panel = _build_enemy_plan_panel()
	_place(_plan_panel, _plan_rect)
	add_child(_plan_panel)

	var enemy_row := _build_enemy_board()
	_place(enemy_row, _enemy_board_rect)
	add_child(enemy_row)
	_enemy_board_row = enemy_row
	add_child(_board_side_label("TABLE ADVERSE", UiTheme.RED, _enemy_board_rect.position + Vector2(10, 8)))

	var player_row := _build_player_board()
	_place(player_row, _player_board_rect)
	add_child(player_row)
	_player_board_row = player_row
	add_child(_board_side_label("VOTRE TABLE", UiTheme.CYAN, _player_board_rect.position + Vector2(10, 8)))

	# Footer strip: the pager and the hint sit directly on the playmat,
	# the gilded banner art carries the hint band. No painted boxes.
	var hint := CombatUi.panel("banner_hint", Vector4(80, 8, 80, 8), Vector4(36, 0, 36, 0))
	_place(hint, _hint_rect)
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hint)
	var hint_row := HBoxContainer.new()
	hint_row.add_theme_constant_override("separation", 8)
	hint.add_child(hint_row)
	_hint_label = UiTheme.label(_hint_text(), 12, Color("e7c98c"), "medium")
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hint_label.clip_text = true
	_hint_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_hint_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint_row.add_child(_hint_label)
	if _targeting_card != null or _selected_model != null or _inspected_card != null or _mutation_selecting:
		var cancel_btn := _compact_button("ANNULER", _cancel_targeting)
		cancel_btn.custom_minimum_size = Vector2(86, 22)
		hint_row.add_child(cancel_btn)

	var fan := HandFan.new()
	fan.setup(combat.hand, _hand_card_size, _on_card_pressed, kept_page)
	fan.card_pressed.connect(_on_card_pressed)
	fan.card_swiped_up.connect(_on_card_swiped_up)
	fan.card_hovered.connect(_on_card_hovered)
	fan.page_changed.connect(_on_hand_page_changed)
	_place(fan, _hand_rect)
	add_child(fan)
	_hand_fan = fan

	_hand_prev = CombatUi.texture_button("btn_arrow_left", "btn_arrow_left", _hand_prev_rect.size, "")
	_hand_prev.pressed.connect(func(): _hand_fan.set_page(_hand_fan.page - 1))
	_hand_prev.z_index = 5
	add_child(_hand_prev)
	_place(_hand_prev, _hand_prev_rect)
	_hand_next = CombatUi.texture_button("btn_arrow_right", "btn_arrow_right", _hand_next_rect.size, "")
	_hand_next.pressed.connect(func(): _hand_fan.set_page(_hand_fan.page + 1))
	_hand_next.z_index = 5
	add_child(_hand_next)
	_place(_hand_next, _hand_next_rect)
	_hand_page_label = UiTheme.label("", 12, UiTheme.TEXT, "bold")
	_hand_page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hand_page_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hand_page_label.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.015, 0.85))
	_hand_page_label.add_theme_constant_override("outline_size", 3)
	_hand_page_label.z_index = 5
	add_child(_hand_page_label)
	_place(_hand_page_label, _hand_page_rect)
	_sync_hand_pager()
	_apply_hand_marks()

	_end_button = CombatUi.texture_button("btn_end_turn_normal", "btn_end_turn_hover", _end_rect.size, "")
	_end_button.disabled = combat.ended or _busy
	_end_button.pressed.connect(_on_end_turn)
	add_child(_end_button)
	_place(_end_button, _end_rect)
	var end_label := UiTheme.label("FIN DU TOUR", 17, Color("fff6e6"), "bold")
	end_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	end_label.add_theme_color_override("font_outline_color", Color(0.16, 0.08, 0.02, 0.92))
	end_label.add_theme_constant_override("outline_size", 4)
	end_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	end_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_end_button.add_child(end_label)
	if not _end_button.disabled and _no_obvious_action():
		_pulse_tween = create_tween().set_loops()
		_pulse_tween.tween_property(_end_button, "modulate", Color(1.12, 1.0, 0.82, 1.0), 0.7)
		_pulse_tween.tween_property(_end_button, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.7)

	var rules := _icon_plate_button("btn_rules", "RÈGLES", "", _open_rules)
	add_child(rules)
	_place(rules, _rules_btn_rect)

	_preview_placeholder = _build_preview_placeholder()
	_place(_preview_placeholder, _preview_rect)
	add_child(_preview_placeholder)

	if _targeting_card != null:
		var target_source := _hand_card_view(_targeting_card)
		_show_card_preview(_targeting_card, target_source)

	_fx = Control.new()
	_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fx)
	_show_profile_toasts()
	_show_archetype_toast()


## Empreinte >= 50 / Emprise >= 50 : le joueur voit ce que les jauges
## lui ont offert, dès l'ouverture du combat.
func _show_profile_toasts() -> void:
	if _profile_toasts_shown or combat == null:
		return
	_profile_toasts_shown = true
	var messages: Array = []
	if int(combat.profile_flags.get("extra_start_hand", 0)) > 0:
		messages.append("LA VILLE VEILLE · MAIN DE DÉPART +%d" % int(combat.profile_flags["extra_start_hand"]))
	if int(combat.profile_flags.get("gpu_turn_one_bonus", 0)) > 0:
		messages.append("EMPRISE · +%d GPU AU TOUR 1" % int(combat.profile_flags["gpu_turn_one_bonus"]))
	if not messages.is_empty():
		_toast(" · ".join(messages), UiTheme.CYAN if messages.size() == 1 else UiTheme.GOLD)

## Chaque passif d'archétype devient visible à l'instant où il agit :
## un toast court, une seule fois par déclenchement.
func _show_archetype_toast() -> void:
	if combat == null or combat.ended:
		return
	var label := str(combat.last_archetype)
	if label.is_empty() or label == _last_archetype_toast:
		return
	_last_archetype_toast = label
	var color := UiTheme.AMBER
	if label.begins_with("Routage"):
		color = UiTheme.PURPLE
	elif label.begins_with("Cache latent"):
		color = UiTheme.CYAN
	elif label.begins_with("Surparam"):
		color = UiTheme.GOLD
	elif label.begins_with("Arbre"):
		color = UiTheme.GREEN
	_toast(label.to_upper(), color)

func _add_playmat() -> void:
	var mat := TextureRect.new()
	mat.texture = load(ArtDB.playmat(act))
	mat.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mat.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	mat.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(mat)
	# One breath of shade, not a blanket: the playmat stays the table, its
	# amber lights keep their warmth, and every UI element above melts into
	# the same scene instead of floating on a black void.
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.015, 0.012, 0.18)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

func _place(control: Control, rect: Rect2) -> void:
	control.position = rect.position
	control.size = rect.size
	control.custom_minimum_size = rect.size

func _flat_style(bg: Color, border: Color, width: int, radius: int, ml: float, mt: float, mr: float, mb: float) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(radius)
	style.content_margin_left = ml
	style.content_margin_top = mt
	style.content_margin_right = mr
	style.content_margin_bottom = mb
	return style

## A nine-sliced art plate. Corners keep their source proportions; the middle
## stretches over the dark bay. A flat underlay makes the plate opaque even
## where the PNG is transparent. Content goes in "Content".
func _nine_plate(asset: String, margins: Vector4) -> Control:
	var root := Control.new()
	root.clip_contents = true
	var base := Panel.new()
	base.add_theme_stylebox_override("panel", _flat_style(Color("0e0b08"), Color(0, 0, 0, 0), 0, 8, 0, 0, 0, 0))
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(base)
	var art := Panel.new()
	var style := CombatUi.stylebox(asset, margins, Vector4.ZERO)
	style.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	style.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	art.add_theme_stylebox_override("panel", style)
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(art)
	var content := Control.new()
	content.name = "Content"
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.mouse_filter = Control.MOUSE_FILTER_PASS
	root.add_child(content)
	return root

## An instrument plate drawn from the combat art itself. The asset owns its
## frame; behind it, one whisper of shade keeps the text readable wherever
## the art runs light. No black box, no second border.
func _asset_plate(asset: String, margins: Vector4) -> Control:
	var root := Control.new()
	root.clip_contents = true
	var base := Panel.new()
	base.add_theme_stylebox_override("panel", _flat_style(Color(0.043, 0.037, 0.028, 0.93), Color(0.30, 0.24, 0.15, 0.55), 1, 7, 0, 0, 0, 0))
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(base)
	var art := TextureRect.new()
	art.texture = CombatUi.tex(asset)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_SCALE
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.modulate = Color(1, 1, 1, 0.92)
	root.add_child(art)
	var shade := Panel.new()
	shade.add_theme_stylebox_override("panel", _flat_style(Color(0.02, 0.018, 0.012, 0.30), Color(0, 0, 0, 0), 0, 6, 0, 0, 0, 0))
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(shade)
	var content := MarginContainer.new()
	content.name = "Content"
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.add_theme_constant_override("margin_left", int(round(margins.x)))
	content.add_theme_constant_override("margin_top", int(round(margins.y)))
	content.add_theme_constant_override("margin_right", int(round(margins.z)))
	content.add_theme_constant_override("margin_bottom", int(round(margins.w)))
	root.add_child(content)
	return root

# --- HUD -------------------------------------------------------------------

func _hud_label(text_value: String, size: int, color: Color, weight: String = "regular") -> Label:
	var node := UiTheme.label(text_value, size, color, weight)
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_outline(node, clampi(size / 4, 2, 5))
	return node

func _hud_overline(text_value: String, color: Color) -> Label:
	var node := UiTheme.overline(text_value, color)
	node.add_theme_font_size_override("font_size", 11)
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_outline(node, 3)
	return node

func _hud_number(value: String, size: int, color: Color, width: float = 0.0) -> Label:
	var node := UiTheme.number(value, size, color)
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if width > 0.0:
		node.custom_minimum_size = Vector2(width, 0)
	_outline(node, clampi(size / 5, 2, 4))
	return node

## A dark halo around every glyph: the material stays untouched, the text
## separates from it. This is how card games keep ornate frames readable.
func _outline(node: Control, size: int) -> void:
	node.add_theme_color_override("font_outline_color", Color(0.015, 0.012, 0.008, 0.92))
	node.add_theme_constant_override("outline_size", size)
	if node is RichTextLabel:
		(node as RichTextLabel).add_theme_constant_override("outline_size", size)

func _hud_divider() -> Control:
	var line := ColorRect.new()
	line.color = Color(UiTheme.LINE.r, UiTheme.LINE.g, UiTheme.LINE.b, 0.85)
	line.custom_minimum_size = Vector2(1, 62)
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.set_meta("ui_spacer", true)
	return line

## The forged art stays visible: it is the plaque, not a backdrop to erase.
## A breath of shade keeps the well readable, and every glyph carries a dark
## outline so it separates from gold filigree without hiding it.
func _hud_frame(asset: String, side_margin: int = 70) -> Control:
	var root := Control.new()
	root.clip_contents = true
	var plate := Panel.new()
	plate.add_theme_stylebox_override("panel", CombatUi.stylebox(asset, Vector4(60, 45, 60, 45), Vector4(0, 0, 0, 0)))
	plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(plate)
	var well := Panel.new()
	well.add_theme_stylebox_override("panel", _flat_style(Color(0.03, 0.026, 0.02, 0.26), Color(0, 0, 0, 0), 0, 5, 0, 0, 0, 0))
	well.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	well.offset_left = 56
	well.offset_top = 10
	well.offset_right = -56
	well.offset_bottom = -10
	well.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(well)
	var content := MarginContainer.new()
	content.name = "Content"
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.add_theme_constant_override("margin_left", side_margin)
	content.add_theme_constant_override("margin_right", side_margin)
	content.add_theme_constant_override("margin_top", 14)
	content.add_theme_constant_override("margin_bottom", 14)
	root.add_child(content)
	return root

func _build_hud_left() -> Control:
	# Une grille de trois colonnes, alignées sur trois lignes : libellé,
	# valeur, repère. Chaque colonne respire au même rythme.
	var bar := _hud_frame("hud_bar_player")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.get_node("Content").add_child(row)

	# Intégrité.
	var hp_badge := _value_badge("%d" % combat.player_hp, "/ %d" % combat.player_max_hp, HUD_HP_RIM, 42)
	var hp_bar := CombatUi.hp(combat.player_hp, combat.player_max_hp, "hp_fill_green", Vector2(150, 12))
	var hp_shield: Control = CombatUi.shield(combat.player_shield) if combat.player_shield > 0 else null
	var hp_col := _hud_stat_column("INTÉGRITÉ", HUD_HP_LABEL, hp_badge, hp_bar, hp_shield)
	_hud_hp = hp_col
	row.add_child(hp_col)
	row.add_child(_hud_divider())

	# GPU : la ressource de décision. Le revenu n'est plus affiché en
	# permanence : il vit dans l'infobulle du bloc.
	var gpu_now := int(combat.resources.get("gpu", 0))
	var gpu_badge := _value_badge("%d" % gpu_now, "/ %d" % CombatState.GPU_CAP, HUD_GPU_RIM, 42)
	var battery := _battery(gpu_now, CombatState.GPU_CAP)
	battery.custom_minimum_size = Vector2(150, 12)
	var gpu_col := _hud_stat_column("GPU", HUD_GPU_LABEL, gpu_badge, battery, null)
	var income := combat.current_income("gpu")
	var tip := "Revenu : +%d GPU au début de chaque tour. Batterie plafonnée à %d." % [income, CombatState.GPU_CAP]
	if _gofai_reset_active:
		tip += "\nProgression ramenée à 5 par un Arbre de décision."
	gpu_col.tooltip_text = tip
	gpu_col.mouse_filter = Control.MOUSE_FILTER_PASS
	_hud_gpu = gpu_col
	row.add_child(gpu_col)
	row.add_child(_hud_divider())

	# Piles : deux compteurs courts, même grille.
	var piles := HBoxContainer.new()
	piles.add_theme_constant_override("separation", 26)
	piles.alignment = BoxContainer.ALIGNMENT_CENTER
	piles.add_child(_hud_stat_column("PIOCHE", HUD_PILE_DRAW,
		_value_badge(str(combat.draw_pile.size()), "", HUD_PILE_DRAW, 30),
		CombatUi.icon("icon_draw", Vector2(14, 14)), null))
	piles.add_child(_hud_stat_column("DÉFAUSSE", HUD_PILE_DISCARD,
		_value_badge(str(combat.discard_pile.size()), "", HUD_PILE_DISCARD, 30),
		CombatUi.icon("icon_discard", Vector2(14, 14)), null))
	row.add_child(piles)
	return bar

## Une colonne de statistique, alignée sur la grille du HUD : libellé (16 px),
## écrin de valeur (52 px), repère (16 px). Chaque rangée a une hauteur
## imposée, donc les trois colonnes s'alignent exactement, quelle que soit la
## taille des chiffres qu'elles portent.
func _hud_stat_column(label_text: String, label_color: Color, badge: Control, marker: Control, extra: Control) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var head_holder := CenterContainer.new()
	head_holder.custom_minimum_size = Vector2(0, 16)
	var head := _hud_overline(label_text, label_color)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head_holder.add_child(head)
	column.add_child(head_holder)
	var value_holder := CenterContainer.new()
	value_holder.custom_minimum_size = Vector2(0, 58)
	value_holder.add_child(badge)
	column.add_child(value_holder)
	var foot := CenterContainer.new()
	foot.custom_minimum_size = Vector2(0, 16)
	if extra != null:
		foot.add_child(extra)
	elif marker != null:
		foot.add_child(marker)
	column.add_child(foot)
	return column


## Écrin de valeur : un fond sombre quasi opaque cerclé de la couleur de
## l'information. Le chiffre est blanc cassé (17:1) et se lit d'un coup d'œil,
## tandis que le cerclage coloré garde l'écrin dans la famille du métal.
func _value_badge(value_text: String, suffix: String, rim: Color, value_size: int = 32) -> Control:
	var badge := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.045, 0.038, 0.028, 0.96)
	style.border_color = Color(rim.r, rim.g, rim.b, 0.92)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 1
	style.content_margin_bottom = 1
	badge.add_theme_stylebox_override("panel", style)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 5)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	var value := UiTheme.number(value_text, value_size, HUD_WHITE)
	_outline(value, 4)
	line.add_child(value)
	if not suffix.is_empty():
		var max_label := UiTheme.number(suffix, 18, Color(rim.r, rim.g, rim.b, 0.95))
		_outline(max_label, 3)
		line.add_child(max_label)
	badge.add_child(line)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return badge

func _pile_counter(icon_asset: String, label_text: String, value: int, color: Color) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.add_child(_hud_overline(label_text, color))
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 5)
	line.add_child(CombatUi.icon(icon_asset, Vector2(16, 16)))
	line.add_child(_value_badge(str(value), "", color, 26))
	box.add_child(line)
	return box

## The turn plate: who plays, the round, and the living archetype mechanic.
## Same forged material as the left plate, art untouched.
func _build_turn_pill() -> Control:
	# Two centred rows: the turn state, then the active archetype mechanic.
	# No third widget floats outside the forged plate.
	var bar := _hud_frame("hud_bar_turn", 56)
	var color := UiTheme.RED if _enemy_phase else UiTheme.AMBER
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 3)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.get_node("Content").add_child(column)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(row)

	var pill := PanelContainer.new()
	var pill_style := StyleBoxFlat.new()
	pill_style.bg_color = Color(0.045, 0.038, 0.028, 0.96)
	pill_style.border_color = Color(color.r, color.g, color.b, 0.92)
	pill_style.set_border_width_all(2)
	pill_style.set_corner_radius_all(9)
	pill_style.content_margin_left = 14
	pill_style.content_margin_right = 14
	pill_style.content_margin_top = 3
	pill_style.content_margin_bottom = 3
	pill.add_theme_stylebox_override("panel", pill_style)
	pill.add_child(_hud_label("TOUR ADVERSE" if _enemy_phase else "À VOUS DE JOUER", 20, HUD_WHITE, "bold"))
	row.add_child(pill)
	var turn_label := _hud_label("TOUR %d" % combat.turn, 18, HUD_MUTED, "bold")
	turn_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(turn_label)

	var mechanic := _build_mechanic_row()
	if mechanic != null:
		column.add_child(mechanic)
	return bar

## One compact line per archetype. Dense/MoE read a live value; Latent/GOFAI
## also expose their once-per-turn action. The row lives inside the HUD plate.
func _build_mechanic_row() -> Control:
	if combat == null or combat.family.is_empty():
		return null
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 7)
	match combat.family:
		"dense":
			var bonus := combat.foundation_attack_bonus()
			var tip := "Fondation : armure persistante, absorbée avant l'intégrité. +1 au début de votre tour dès le tour 2 avec au moins 2 Modèles (max %d). Aura : +1 ATQ à 2 Fondation, +2 à 4." % CombatState.FOUNDATION_MAX
			var color := UiTheme.GOLD if combat.foundation > 0 else UiTheme.TEXT_MUTED
			row.add_child(_mechanic_chip("FONDATION %d/%d · +%d ATQ" % [combat.foundation, CombatState.FOUNDATION_MAX, bonus], color, tip))
		"moe":
			var tips := "Chaîne : cartes MoE jouées consécutivement. Palier 2 : +1 GPU. Palier 3 : +2 Bouclier. Palier 4 : pioche 1. Une autre famille rompt la Chaîne ; remise à zéro chaque tour."
			var chain_color := UiTheme.PURPLE if combat.moe_chain > 0 else UiTheme.TEXT_MUTED
			row.add_child(_mechanic_chip("CHAÎNE %d" % combat.moe_chain, chain_color, tips))
			row.add_child(_chain_thresholds(tips))
		"latent":
			row.add_child(_latent_mechanic_chip())
			row.add_child(_mutation_button())
		"gofai":
			row.add_child(_gofai_roll_chip())
			row.add_child(_gofai_reroll_button())
	return row

func _mechanic_chip(text_value: String, color: Color, tip: String) -> Control:
	var chip := _asset_plate("mini_plate_a", Vector4(10, 3, 10, 3))
	chip.custom_minimum_size = Vector2(0, 26)
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chip.tooltip_text = tip
	chip.mouse_filter = Control.MOUSE_FILTER_PASS
	var label := _hud_label(text_value, 11, color, "bold")
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.get_node("Content").add_child(label)
	chip.custom_minimum_size = Vector2(label.get_minimum_size().x + 24.0, 26.0)
	return chip

func _mechanic_button(text_value: String, tip: String, enabled: bool, callback: Callable) -> Button:
	var node := CombatUi.secondary_button("btn_sec_normal", "btn_sec_hover", text_value, 10)
	node.custom_minimum_size = Vector2(0, 26)
	node.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	node.disabled = not enabled
	node.tooltip_text = tip
	node.add_theme_stylebox_override("normal", CombatUi.stylebox("btn_sec_normal", Vector4(12, 7, 12, 7), Vector4(8, 0, 8, 0)))
	node.add_theme_stylebox_override("hover", CombatUi.stylebox("btn_sec_hover", Vector4(12, 7, 12, 7), Vector4(8, 0, 8, 0)))
	node.add_theme_stylebox_override("pressed", CombatUi.stylebox("btn_sec_hover", Vector4(12, 7, 12, 7), Vector4(8, 0, 8, 0)))
	node.add_theme_stylebox_override("disabled", CombatUi.stylebox("btn_sec_normal", Vector4(12, 7, 12, 7), Vector4(8, 0, 8, 0), Color(0.58, 0.55, 0.50, 0.62)))
	node.add_theme_color_override("font_disabled_color", UiTheme.TEXT_MUTED)
	node.add_theme_color_override("font_outline_color", Color(0.02, 0.015, 0.01, 0.92))
	node.add_theme_constant_override("outline_size", 2)
	node.pressed.connect(callback)
	return node

## MoE chain pips: 2 / 3 / 4. Green once paid, amber for the next threshold,
## muted for the rest. Compact, but every threshold is readable.
func _chain_thresholds(tip: String) -> Control:
	var pips := HBoxContainer.new()
	pips.add_theme_constant_override("separation", 3)
	pips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pips.tooltip_text = tip
	pips.mouse_filter = Control.MOUSE_FILTER_PASS
	var caption := UiTheme.overline("PALIERS", UiTheme.TEXT_MUTED)
	caption.add_theme_font_size_override("font_size", 8)
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pips.add_child(caption)
	var next := combat.moe_chain_next_threshold()
	for threshold in [2, 3, 4]:
		var claimed: bool = combat.moe_chain_reward_claimed(threshold)
		var color := UiTheme.GREEN if claimed else (UiTheme.AMBER if threshold == next else UiTheme.TEXT_MUTED)
		var frame := PanelContainer.new()
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.045, 0.038, 0.028, 0.94)
		style.border_color = Color(color.r, color.g, color.b, 0.88)
		style.set_border_width_all(1)
		style.set_corner_radius_all(3)
		style.content_margin_left = 4
		style.content_margin_right = 4
		style.content_margin_top = 0
		style.content_margin_bottom = 0
		frame.add_theme_stylebox_override("panel", style)
		frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var label := _hud_label(str(threshold), 9, color, "bold")
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		frame.add_child(label)
		pips.add_child(frame)
	return pips

func _latent_mechanic_chip() -> Control:
	var cost := combat.mutation_cost()
	var tip := "Mutation : %d GPU, une fois par tour. Entrez en sélection avec MUTER, choisissez une carte Latent en main : elle devient sa version +, coût -1, et pioche 1." % cost
	var text_value := "MUTATION 0/1"
	var color := UiTheme.CYAN
	if combat.latent_mutations_this_turn > 0:
		text_value = "MUTATION 1/1"
		color = UiTheme.TEXT_MUTED
	elif not _mutation_candidates().is_empty():
		text_value = "MUTATION PRÊTE"
	elif int(combat.resources.get("gpu", 0)) < cost:
		text_value = "MUTATION · %d GPU" % cost
	else:
		text_value = "AUCUNE CARTE LATENTE"
	return _mechanic_chip(text_value, color, tip)

func _mutation_button() -> Button:
	var cost := combat.mutation_cost()
	var candidates := _mutation_candidates()
	var enabled := combat.mutation_available() and not _enemy_phase and not _busy and (not candidates.is_empty() or _mutation_selecting)
	var text_value := "MUTER · %d GPU" % cost
	var tip := "Muter une carte Latent en main : %d GPU, 1/tour, version +, coût -1, pioche 1." % cost
	if _mutation_selecting:
		text_value = "MUTER · MEILLEURE"
		tip = "Appliquer la mutation à la meilleure carte Latent en main, ou cliquer une carte surlignée."
	elif combat.latent_mutations_this_turn > 0:
		text_value = "UTILISÉE CE TOUR"
		tip = "Une seule mutation par tour."
	elif int(combat.resources.get("gpu", 0)) < cost:
		tip = "Il manque %d GPU pour muter." % maxi(0, cost - int(combat.resources.get("gpu", 0)))
	elif candidates.is_empty():
		text_value = "AUCUNE CARTE"
		tip = "Aucune carte Latent non mutée en main."
	return _mechanic_button(text_value, tip, enabled, _on_mutation_button)

func _gofai_roll_chip() -> Control:
	var roll := combat.last_roll
	var text_value := "JET — · 1er MAX"
	var color := UiTheme.TEXT_MUTED
	var tip := "Jet : le premier Jet d'un tour GOFAI vaut automatiquement sa borne haute. Les Jets suivants sont honnêtes."
	if not roll.is_empty():
		var prefix := "JET" if combat.gofai_first_roll_used else "DERNIER JET"
		var value := int(roll.get("value", 0))
		var lo := int(roll.get("min", 1))
		var hi := int(roll.get("max", lo))
		var rolls: Array = roll.get("rolls", [])
		if bool(roll.get("maxed", false)):
			text_value = "%s %d · MAX" % [prefix, value]
		elif bool(roll.get("advantage", false)) and rolls.size() >= 2:
			text_value = "%s %d · %d+%d" % [prefix, value, int(rolls[0]), int(rolls[1])]
		else:
			text_value = "%s %d · DÉ %d-%d" % [prefix, value, lo, hi]
		var dice: Array = []
		for die in rolls:
			dice.append(str(int(die)))
		tip = "Jet %d-%d · dé(s) %s · retenu %d%s." % [lo, hi, ", ".join(dice), value, " · relance" if bool(roll.get("advantage", false)) else ""]
		color = UiTheme.GREEN
	return _mechanic_chip(text_value, color, tip)

func _gofai_reroll_button() -> Button:
	var cost := CombatState.GOFAI_REROLL_COST
	var enabled := combat.can_arm_gofai_reroll() and not _enemy_phase and not _busy
	var text_value := "RELANCE · %d GPU" % cost
	var tip := "Relance : %d GPU, une fois par tour, après le premier Jet. Le prochain Jet lance deux dés et garde le meilleur." % cost
	if combat.gofai_reroll_armed:
		text_value = "RELANCE ARMÉE"
		tip = "La relance est armée : le prochain Jet lance deux dés et garde le meilleur."
	elif combat.gofai_reroll_used:
		text_value = "RELANCE CONSOMMÉE"
		tip = "La relance de ce tour a déjà été consommée."
	elif not combat.gofai_first_roll_used:
		tip = "Le premier Jet du tour est déjà maximal ; la relance s'arme après celui-ci."
	elif int(combat.resources.get("gpu", 0)) < cost:
		tip = "Il manque %d GPU pour armer la relance." % maxi(0, cost - int(combat.resources.get("gpu", 0)))
	return _mechanic_button(text_value, tip, enabled, _on_arm_reroll)

func _no_obvious_action() -> bool:
	for inst in combat.hand:
		if combat.can_play(inst):
			return false
	for model in combat.board:
		if model.can_attack and model.attack > 0:
			return false
	return true

func _mutation_candidates() -> Array:
	var candidates: Array = []
	if combat == null:
		return candidates
	for inst in combat.hand:
		if combat.can_mutate(inst):
			candidates.append(inst)
	return candidates

## First click enters selection; a second click on the button applies the
## fallback candidate chosen by the core (best_mutation_candidate).
func _on_mutation_button() -> void:
	if combat == null or combat.ended or _busy or _enemy_phase:
		return
	if _mutation_selecting:
		var best = combat.best_mutation_candidate()
		if best != null:
			_apply_mutation(best)
		return
	if not combat.mutation_available():
		return
	if _mutation_candidates().is_empty():
		_toast("Aucune carte Latent non mutée en main.", UiTheme.AMBER)
		return
	_targeting_card = null
	_targeting_scope = ""
	_selected_model = null
	_inspected_card = null
	_mutation_selecting = true
	_rebuild()

func _apply_mutation(inst: CardInstance) -> void:
	if inst == null or combat == null or combat.ended or _busy:
		return
	if not combat.can_mutate(inst):
		_toast("Cette carte ne peut pas être mutée.", UiTheme.AMBER)
		return
	var source := _hand_card_view(inst)
	var from_rect := Rect2(source.global_position, source.size) if source != null and is_instance_valid(source) else _hand_rect
	_suppress_changed = true
	var mutated: bool = combat.mutate_card(inst)
	_suppress_changed = false
	_mutation_selecting = false
	if not mutated:
		_rebuild()
		return
	_rebuild()
	_fx_float("MUTATION", from_rect.get_center() + Vector2(0, -20), UiTheme.CYAN, 17)
	_play_vfx("latent_upgrade", from_rect.get_center())
	Sfx.play("card", -9.0)
	_toast("MUTATION · %s · COÛT -1 · PIOCHE 1" % inst.name(), UiTheme.CYAN)

func _on_arm_reroll() -> void:
	if combat == null or combat.ended or _busy or _enemy_phase:
		return
	_suppress_changed = true
	var armed: bool = combat.arm_gofai_reroll()
	_suppress_changed = false
	if not armed:
		return
	_rebuild()
	Sfx.play("card", -12.0)

func _apply_hand_marks() -> void:
	if _hand_fan == null or not is_instance_valid(_hand_fan):
		return
	var marked_uid := int(combat.oracle_mark.get("uid", -1))
	var marked_name := str(combat.oracle_mark.get("name", ""))
	for view in _hand_fan.card_views:
		var card := view as CardView
		if card == null or card.inst == null:
			continue
		var oracle_marked := marked_uid >= 0 and card.inst.uid == marked_uid
		var mutation_ready := _mutation_selecting and combat.can_mutate(card.inst)
		card.set_oracle_marked(oracle_marked)
		card.set_mutation_ready(mutation_ready)
		if mutation_ready:
			card.tooltip_text = "MUTATION : cliquer cette carte la mute pour %d GPU (coût -1, pioche 1)." % combat.mutation_cost()
		elif oracle_marked:
			card.tooltip_text = "PRÉDICTION · %s est marquée. La jouer en premier donne 2 Bouclier à l'Oracle ; jouer une autre carte d'abord puis celle-ci lui inflige 2 dégâts et vous fait piocher 1." % marked_name
		else:
			card.tooltip_text = ""

# --- Opponent --------------------------------------------------------------

func _build_enemy_panel() -> Control:
	var root := Control.new()
	root.custom_minimum_size = _enemy_panel_rect.size
	root.mouse_filter = Control.MOUSE_FILTER_PASS

	# The band is a real HUD plate, built from the same forged material as
	# the rest of the interface: hp_frame is a true nine-slice, its borders
	# keep their native size and only the dark centre stretches. The old
	# crushed enemy_header art (2128x544 squeezed into 92 px) never matched
	# anything drawn over it; text now lives directly on the plate.
	var bg := CombatUi.panel("hp_frame", Vector4(60, 40, 60, 40))
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bg)

	# The portrait sits ON the plate, slightly oversize and overlapping the
	# forged border — a token laid over the table, not a window inside one.
	var portrait := PanelContainer.new()
	portrait.name = "EnemyPortrait"
	_place(portrait, Rect2(24, 5, 82, 82))
	portrait.clip_contents = true
	portrait.z_index = 20
	var portrait_style := UiTheme.panel_style(UiTheme.BG_2, Color(0.72, 0.56, 0.30, 0.8), 2, 7)
	portrait_style.content_margin_left = 0
	portrait_style.content_margin_right = 0
	portrait_style.content_margin_top = 0
	portrait_style.content_margin_bottom = 0
	portrait.add_theme_stylebox_override("panel", portrait_style)
	var texture := ArtDB.portrait_square(str(combat.enemy.get("id", "")))
	if texture != null:
		var art := TextureRect.new()
		art.texture = texture
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		art.material = CombatUi.octagon_material()
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		portrait.add_child(art)
	root.add_child(portrait)

	var tier := str(enemy_data.get("tier", "normal")).to_lower()
	var panel_w := _enemy_panel_rect.size.x
	var content_x := 132.0
	var content_w := panel_w - content_x - 16.0

	# The forged plate carries the band; a light shade keeps the well calm
	# without hiding it. Every glyph is outlined (see _outline).
	var field := Panel.new()
	field.add_theme_stylebox_override("panel", _flat_style(Color(0.03, 0.026, 0.02, 0.28), Color(0, 0, 0, 0), 0, 5, 0, 0, 0, 0))
	_place(field, Rect2(content_x - 14.0, 6.0, content_w + 26.0, _enemy_panel_rect.size.y - 12.0))
	field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	field.z_index = 5
	root.add_child(field)

	var info := VBoxContainer.new()
	info.z_index = 10
	info.add_theme_constant_override("separation", 2)
	_place(info, Rect2(content_x, 8.0, content_w, 52.0))
	root.add_child(info)

	var name_row := HBoxContainer.new()
	name_row.custom_minimum_size = Vector2(0, 24)
	name_row.add_theme_constant_override("separation", 7)
	var enemy_name := UiTheme.title(str(combat.enemy.get("name", "?")), 23, HUD_WHITE)
	_outline(enemy_name, 5)
	enemy_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	enemy_name.clip_text = true
	enemy_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	enemy_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_row.add_child(enemy_name)
	name_row.add_child(_tier_badge(tier))
	name_row.add_child(CombatUi.icon("stat_hp", Vector2(16, 16)))
	name_row.add_child(_value_badge("%d" % int(combat.enemy["hp"]), "/ %d" % int(combat.enemy["max_hp"]), Color("ff7a55"), 26))
	if int(combat.enemy.get("shield", 0)) > 0:
		name_row.add_child(_shield_chip(int(combat.enemy.get("shield", 0))))
	info.add_child(name_row)

	var hp_row := HBoxContainer.new()
	hp_row.add_theme_constant_override("separation", 7)
	hp_row.add_child(CombatUi.hp(int(combat.enemy["hp"]), int(combat.enemy["max_hp"]), "hp_fill_red", Vector2(226, 17)))
	hp_row.add_child(_hud_overline("PV", UiTheme.TEXT_MUTED))
	hp_row.add_child(UiTheme.spacer())
	var passive_label := _enemy_mechanic_header_label()
	if not passive_label.is_empty():
		var chip := _hud_label(passive_label, 11, _enemy_mechanic_color(), "bold")
		chip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		chip.tooltip_text = str(combat.enemy_passive_label())
		chip.mouse_filter = Control.MOUSE_FILTER_PASS
		_outline(chip, 3)
		hp_row.add_child(chip)
	if _selected_model != null and _pending_needs_enemy():
		var op_btn := _compact_button("CIBLER L'OPÉRATEUR", _on_target_operator)
		op_btn.custom_minimum_size = Vector2(150, 22)
		hp_row.add_child(op_btn)
	info.add_child(hp_row)

	# Intention sits on the plate's lower half, at the same left edge as
	# the name. One line, no tooltip, no shade: the plate already reads dark.
	var intent_row := HBoxContainer.new()
	intent_row.z_index = 10
	intent_row.add_theme_constant_override("separation", 7)
	_place(intent_row, Rect2(content_x, 62.0, content_w, 26.0))
	root.add_child(intent_row)
	var kind := str(combat.enemy_intent.get("kind", ""))
	var color := _kind_color(kind)
	intent_row.add_child(_intent_medallion(kind, 19))
	intent_row.add_child(_hud_overline(_kind_word(kind), color))
	intent_row.get_child(intent_row.get_child_count() - 1).add_theme_font_size_override("font_size", 13)
	var plan_cards: Array = combat.enemy_intent.get("cards", [])
	var plan_names: Array = []
	for card in plan_cards.slice(0, 2):
		plan_names.append(str(card.get("name", "?")))
	var plan_label := " + ".join(plan_names) if not plan_names.is_empty() else str(combat.enemy_intent.get("name", "?"))
	var headline := _hud_label(plan_label, 15, HUD_WHITE, "bold")
	headline.clip_text = true
	headline.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	intent_row.add_child(headline)
	intent_row.add_child(UiTheme.spacer())
	# One glance, one number: the turn budget. The full detail of every
	# announced card lives in the rail's plan panel, right next to this band.
	intent_row.add_child(_hud_overline("DÉBIT %d/%d" % [
		int(combat.enemy_intent.get("flow", combat.enemy.get("flow", 0))),
		int(combat.enemy.get("flow_cap", enemy_data.get("flow_cap", 5)))], Color("93e8d8")))
	return root

func _icon_plate_button(icon_asset: String, text_value: String, tip: String, callback: Callable) -> Button:
	var node := CombatUi.secondary_button("btn_sec_normal", "btn_sec_hover", "", 11)
	if not tip.is_empty():
		node.tooltip_text = tip
	node.pressed.connect(callback)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 7)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(CombatUi.icon(icon_asset, Vector2(16, 16)))
	var label := UiTheme.label(text_value, 12, UiTheme.TEXT, "bold")
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(label)
	node.add_child(row)
	return node

func _sync_hand_pager() -> void:
	if _hand_fan == null or not is_instance_valid(_hand_fan) or _hand_page_label == null:
		return
	var count := _hand_fan.page_count()
	_hand_page_label.text = "%d / %d" % [_hand_fan.page + 1, count]
	_hand_prev.disabled = _hand_fan.page <= 0
	_hand_next.disabled = _hand_fan.page >= count - 1
	_hand_prev.modulate.a = 0.45 if _hand_prev.disabled else 1.0
	_hand_next.modulate.a = 0.45 if _hand_next.disabled else 1.0

func _on_hand_page_changed(_page_number: int, _page_count: int) -> void:
	_hide_card_preview()
	_sync_hand_pager()
	_apply_hand_marks()

func _intent_asset(kind: String) -> String:
	match kind:
		"attack": return "intent_attack"
		"defend": return "intent_shield"
		"debuff": return "intent_debuff"
		"buff", "summon": return "intent_buff"
	return "intent_attack"

func _intent_medallion(kind: String, diameter: float) -> TextureRect:
	var medal := CombatUi.art(_intent_asset(kind), Vector2(diameter, diameter))
	medal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return medal

## The boss mechanic stays compact in the opponent band; the rail expands it
## with the marked card or the memorised Tactic, so the information is not
## duplicated but completed where the player reads the plan.
func _enemy_mechanic_header_label() -> String:
	match str(combat.enemy_passive.get("kind", "")):
		"approval":
			return "APPROBATION %d/%d" % [combat.enemy_approval, int(combat.enemy_passive.get("threshold", 4))]
		"prediction":
			return "PRÉDICTION" if combat.oracle_mark.is_empty() else "PRÉDICTION · MARQUÉE"
		"memory":
			var threshold := int(combat.enemy_passive.get("threshold", 3))
			if combat.petrikor_memory_charge >= threshold:
				return "MÉMOIRE PRÊTE %d/%d" % [threshold, threshold]
			return "MÉMOIRE %d/%d" % [combat.petrikor_memory_charge, threshold]
	return str(combat.enemy_passive_label())

func _enemy_mechanic_color() -> Color:
	match str(combat.enemy_passive.get("kind", "")):
		"approval":
			return UiTheme.RED if combat.enemy_approval >= int(combat.enemy_passive.get("threshold", 4)) else UiTheme.GOLD
		"prediction":
			return UiTheme.PURPLE
		"memory":
			return UiTheme.PURPLE if combat.petrikor_memory_charge >= int(combat.enemy_passive.get("threshold", 3)) else UiTheme.CYAN
	return UiTheme.RED

func _boss_mechanic_strip() -> Control:
	var kind := str(combat.enemy_passive.get("kind", ""))
	if not kind in ["approval", "prediction", "memory"]:
		return null
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var color := _enemy_mechanic_color()
	var chip_text := ""
	var detail := ""
	var tip := ""
	match kind:
		"approval":
			var threshold := int(combat.enemy_passive.get("threshold", 4))
			chip_text = "APPROBATION %d/%d" % [combat.enemy_approval, threshold]
			detail = "soin %d · bouclier %d" % [int(combat.enemy_passive.get("heal", 2)), int(combat.enemy_passive.get("shield", 2))]
			tip = "Chaque carte jouée donne +1 Approbation. Au début de son tour, à %d : consomme %d, soigne %d et gagne %d Bouclier." % [
				threshold, threshold, int(combat.enemy_passive.get("heal", 2)), int(combat.enemy_passive.get("shield", 2))]
		"prediction":
			chip_text = "PRÉDICTION"
			if combat.oracle_mark.is_empty():
				detail = "aucune carte marquée"
				tip = "L'Oracle marque la carte la plus chère que vous pouvez payer au début de votre tour."
			else:
				detail = "%s · %d GPU" % [str(combat.oracle_mark.get("name", "?")), int(combat.oracle_mark.get("cost", 0))]
				tip = "Carte marquée : %s. Jouée en premier, elle donne 2 Bouclier à l'Oracle. Jouez une autre carte d'abord, puis celle-ci : 2 dégâts à l'Oracle et pioche 1. Non jouée : l'Oracle gagne 1 Bouclier." % detail
		"memory":
			var threshold := int(combat.enemy_passive.get("threshold", 3))
			chip_text = "MÉMOIRE %d/%d" % [combat.petrikor_memory_charge, threshold] if combat.petrikor_memory_charge < threshold else "MÉMOIRE PRÊTE"
			if combat.petrikor_memory.is_empty():
				detail = "aucune Tactique mémorisée"
			elif combat.petrikor_memory_charge >= threshold:
				detail = "%s · rejouée en fin de plan" % str(combat.petrikor_memory.get("name", "?"))
			else:
				detail = str(combat.petrikor_memory.get("name", "?"))
			tip = "Vos Tactiques sûres chargent la Mémoire. À %d, Petrikor ajoute la dernière Tactique mémorisée à la fin de son plan ; une Contradiction peut l'annuler." % threshold
	var chip := UiTheme.badge(chip_text, color, 8)
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(chip)
	var label := _hud_label(detail, 10, color, "medium")
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(label)
	row.tooltip_text = tip
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	return row

func _shield_chip(value: int) -> Control:
	var frame := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.045, 0.035, 0.92)
	style.border_color = Color(UiTheme.CYAN.r, UiTheme.CYAN.g, UiTheme.CYAN.b, 0.75)
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.content_margin_left = 6
	style.content_margin_right = 6
	style.content_margin_top = 1
	style.content_margin_bottom = 1
	frame.add_theme_stylebox_override("panel", style)
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var label := UiTheme.label("BOUCLIER %d" % value, 12, UiTheme.CYAN, "bold")
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	frame.add_child(label)
	return frame

func _tier_badge(tier: String) -> Control:
	var asset := "badge_elite" if tier in ["elite", "boss"] else "badge_tag"
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", CombatUi.stylebox(asset, Vector4(18, 10, 18, 10), Vector4(7, 0, 7, 0)))
	frame.custom_minimum_size = Vector2(48, 18)
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var text_value := "BOSS" if tier == "boss" else ("ÉLITE" if tier == "elite" else "NORMAL")
	var label := UiTheme.label(text_value, 8, UiTheme.TEXT, "bold")
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	frame.add_child(label)
	return frame

## Combat events land in the engine log, read on demand through the JOURNAL
## overlay: the table itself stays quiet and readable.
func _log_event(text_value: String) -> void:
	var value := text_value.strip_edges()
	if value.is_empty() or combat == null:
		return
	if not combat.log_lines.is_empty() and str(combat.log_lines[-1]) == value:
		return
	combat.log_message(value)

func _target_label(target) -> String:
	if target is ModelInstance:
		return target.name()
	if str(target) == "enemy_operator":
		return "l'opérateur"
	return ""

func _snapshot_state() -> Dictionary:
	var state := {
		"player_hp": combat.player_hp,
		"player_shield": combat.player_shield,
		"enemy_hp": int(combat.enemy["hp"]),
		"enemy_shield": int(combat.enemy.get("shield", 0)),
		"board": {},
		"enemy_board": {},
	}
	for model in combat.board:
		state["board"][model.uid] = { "name": model.name(), "hp": model.health, "can": model.can_attack, "riposte": model.has_keyword("riposte"), "stunned": model.stunned }
	for model in combat.enemy_board:
		state["enemy_board"][model.uid] = { "name": model.name(), "hp": model.health, "can": model.can_attack, "riposte": model.has_keyword("riposte"), "stunned": model.stunned }
	return state

func _diff_model_maps(before: Dictionary, after: Dictionary, mark_stun: bool) -> void:
	for uid in before:
		var old: Dictionary = before[uid]
		if not after.has(uid):
			_log_event("%s est détruit." % str(old["name"]))
			continue
		var now: Dictionary = after[uid]
		var delta: int = int(now["hp"]) - int(old["hp"])
		if delta < 0:
			_log_event("%s subit %d dégâts." % [str(now["name"]), -delta])
		elif delta > 0:
			_log_event("%s soigne %d PV." % [str(now["name"]), delta])
		if mark_stun and bool(old["can"]) and not bool(now["can"]):
			_stunned_uids[uid] = combat.turn
			_log_event("%s est étourdi." % str(now["name"]))
	for uid in after:
		if not before.has(uid):
			var suffix := " (Riposte 2)" if bool(after[uid].get("riposte", false)) else ""
			_log_event("%s est invoqué%s." % [str(after[uid]["name"]), suffix])

## Turns a before/after state into readable journal lines: shield absorption,
## HP loss, heals, destroyed/invoked models and stuns.
func _diff_state(before: Dictionary, mark_stun: bool = false) -> void:
	var after := _snapshot_state()
	if int(after["enemy_shield"]) > int(before["enemy_shield"]):
		_log_event("L'opérateur gagne %d bouclier." % (int(after["enemy_shield"]) - int(before["enemy_shield"])))
	elif int(after["enemy_shield"]) < int(before["enemy_shield"]):
		_log_event("Bouclier absorbe %d dégâts." % (int(before["enemy_shield"]) - int(after["enemy_shield"])))
	if int(after["enemy_hp"]) < int(before["enemy_hp"]):
		_log_event("L'opérateur subit %d dégâts." % (int(before["enemy_hp"]) - int(after["enemy_hp"])))
	elif int(after["enemy_hp"]) > int(before["enemy_hp"]):
		_log_event("L'opérateur récupère %d PV." % (int(after["enemy_hp"]) - int(before["enemy_hp"])))
	if int(after["player_shield"]) < int(before["player_shield"]):
		_log_event("Bouclier absorbe %d dégâts." % (int(before["player_shield"]) - int(after["player_shield"])))
	elif int(after["player_shield"]) > int(before["player_shield"]):
		_log_event("L'auditeur gagne %d bouclier." % (int(after["player_shield"]) - int(before["player_shield"])))
	if int(after["player_hp"]) < int(before["player_hp"]):
		_log_event("L'auditeur subit %d dégâts." % (int(before["player_hp"]) - int(after["player_hp"])))
	elif int(after["player_hp"]) > int(before["player_hp"]):
		_log_event("L'auditeur soigne %d PV." % (int(after["player_hp"]) - int(before["player_hp"])))
	_diff_model_maps(before["board"], after["board"], mark_stun)
	_dense_deploy_floats(before)
	_diff_model_maps(before["enemy_board"], after["enemy_board"], mark_stun)

func _effects_have_op(value: Variant, wanted: String) -> bool:
	if value is Array:
		for entry in value:
			if _effects_have_op(entry, wanted):
				return true
	elif value is Dictionary:
		if str(value.get("op", "")) == wanted:
			return true
		for key in ["then", "else", "effects"]:
			if _effects_have_op(value.get(key, []), wanted):
				return true
	return false

## The announced enemy plan, before the turn resolves: card names, Débit cost,
## flow budget and the remaining hand/piles. This is the answer to "que va-t-il
## jouer ?", not a single vague intention line.
func _build_enemy_plan_panel() -> Control:
	var frame := _asset_plate("panel_tooltip", Vector4(18, 14, 18, 12))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	frame.get_node("Content").add_child(column)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	var plan_head := UiTheme.overline("PLAN ADVERSE", UiTheme.RED)
	_outline(plan_head, 3)
	head.add_child(plan_head)
	head.add_child(UiTheme.spacer())
	var plan_total := (combat.enemy_intent.get("cards", []) as Array).size()
	if _enemy_phase and plan_total > 0:
		head.add_child(UiTheme.label("RÉSOLUES %d/%d" % [mini(combat.enemy_cards_resolved(), plan_total), plan_total], 8, UiTheme.AMBER, "medium"))
	else:
		head.add_child(UiTheme.label("TOUR %d" % (int(combat.enemy_intent.get("turn", combat.turn))), 12, UiTheme.TEXT_MUTED, "medium"))
	column.add_child(head)

	var flow := int(combat.enemy_intent.get("flow", combat.enemy.get("flow", 0)))
	var cost := int(combat.enemy_intent.get("cost", 0))
	var cap := int(combat.enemy.get("flow_cap", enemy_data.get("flow_cap", flow)))
	var budget := HBoxContainer.new()
	budget.add_theme_constant_override("separation", 8)
	var budget_flow := UiTheme.number("DÉBIT %d/%d" % [flow, cap], 12, UiTheme.CYAN)
	_outline(budget_flow, 3)
	budget.add_child(budget_flow)
	var budget_cost := UiTheme.number("COÛT %d" % cost, 12, UiTheme.AMBER)
	_outline(budget_cost, 3)
	budget.add_child(budget_cost)
	budget.add_child(UiTheme.spacer())
	var budget_left := UiTheme.number("RESTE %d" % int(combat.enemy_intent.get("remaining", maxi(0, flow - cost))), 12, UiTheme.TEXT_MUTED)
	_outline(budget_left, 3)
	budget.add_child(budget_left)
	column.add_child(budget)
	var boss_strip := _boss_mechanic_strip()
	if boss_strip != null:
		column.add_child(boss_strip)
	column.add_child(UiTheme.divider(Color(0.72, 0.56, 0.30, 0.22)))

	var cards: Array = combat.enemy_intent.get("cards", [])
	if cards.is_empty():
		var empty := UiTheme.label("Aucune carte annoncée.", 12, UiTheme.TEXT_MUTED)
		empty.custom_minimum_size = Vector2(0, 24)
		column.add_child(empty)
	else:
		for card in _visible_plan_cards(cards):
			column.add_child(_enemy_plan_row(card))
	column.add_child(UiTheme.vspacer())
	var piles := "MAIN %d · PIOCHE %d · DÉFAUSSE %d" % [
		combat.enemy_hand_size(), combat.enemy_draw_pile_size(), combat.enemy_discard_size(),
	]
	var piles_label := UiTheme.label(piles, 12, HUD_MUTED)
	_outline(piles_label, 3)
	column.add_child(piles_label)
	return frame

## Two rows fit on the reading rail. When Petrikor adds a third virtual card,
## keep its Mémoire visible and sacrifice the second regular card instead.
func _visible_plan_cards(cards: Array) -> Array:
	if cards.size() <= 2:
		return cards
	var shown: Array = cards.slice(0, 2)
	for card in cards:
		if bool(card.get("memory", false)) and not shown.has(card):
			shown[1] = card
			break
	return shown

func _enemy_plan_row(card: Dictionary) -> Control:
	var kind := str(card.get("kind", "attack"))
	var color := _kind_color(kind)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	row.add_child(_intent_medallion(kind, 21))
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 0)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 5)
	var card_name := UiTheme.label(str(card.get("name", "?")), 15, UiTheme.GOLD if bool(card.get("signature", false)) else UiTheme.TEXT, "bold")
	_outline(card_name, 3)
	card_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_name.clip_text = true
	card_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_row.add_child(card_name)
	name_row.add_child(UiTheme.number("%d DÉBIT" % int(card.get("cost", 1)), 8, color))
	if bool(card.get("memory", false)):
		name_row.add_child(UiTheme.badge("MÉMOIRE", UiTheme.PURPLE, 8))
	info.add_child(name_row)
	var body := UiTheme.text_block(str(card.get("text", "")), 13, Color("e2d4bd"), 40, 0)
	_outline(body, 3)
	info.add_child(body)
	row.add_child(info)
	return row

func _compact_button(text_value: String, callback: Callable) -> Button:
	var node := CombatUi.secondary_button("btn_sec_normal", "btn_sec_hover", text_value, 9)
	node.custom_minimum_size = Vector2(62, 24)
	node.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	node.add_theme_stylebox_override("normal", CombatUi.stylebox("btn_sec_normal", Vector4(12, 7, 12, 7), Vector4(6, 1, 6, 1)))
	node.add_theme_stylebox_override("hover", CombatUi.stylebox("btn_sec_hover", Vector4(12, 7, 12, 7), Vector4(6, 1, 6, 1)))
	node.add_theme_stylebox_override("pressed", CombatUi.stylebox("btn_sec_hover", Vector4(12, 7, 12, 7), Vector4(6, 1, 6, 1)))
	node.pressed.connect(callback)
	return node

# --- Boards ----------------------------------------------------------------

func _board_side_label(title: String, color: Color, at: Vector2) -> Control:
	var box := Control.new()
	box.position = at
	box.size = Vector2(190, 20)
	box.custom_minimum_size = box.size
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var accent := ColorRect.new()
	accent.color = Color(color.r, color.g, color.b, 0.55)
	accent.position = Vector2(0, 2)
	accent.size = Vector2(2, 14)
	accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(accent)
	var head := UiTheme.overline(title, color)
	head.position = Vector2(10, 0)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(head)
	return box

func _build_enemy_board() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", BOARD_GAP)
	for i in range(combat.enemy_board.size()):
		var view := _enemy_model_view(i)
		_enemy_views[i] = view
		row.add_child(view)
	for i in range(CombatState.BOARD_LIMIT - combat.enemy_board.size()):
		row.add_child(_empty_slot(true))
	return row

func _enemy_model_view(index: int) -> Control:
	var model = combat.enemy_board[index]
	var view := CardView.new()
	view.setup(model.card, { "size": BOARD_CARD, "interactive": false, "playable": true, "board": true })
	view.extra_statuses = _statuses_for(model)
	view.show_model(model)
	if _targeting_card != null and _scope_accepts_model(true):
		view.add_child(_target_frame())
		var target_button := Button.new()
		target_button.flat = true
		target_button.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		target_button.pressed.connect(_resolve_targeting_card.bind(model))
		view.add_child(target_button)
	elif _selected_model != null:
		var button := Button.new()
		button.flat = true
		button.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		button.pressed.connect(_attack_enemy_model.bind(index))
		view.add_child(button)
	return view

func _build_player_board() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", BOARD_GAP)
	for model in combat.board:
		var view := _player_model_view(model)
		_model_views[model.uid] = view
		row.add_child(view)
	for i in range(CombatState.BOARD_LIMIT - combat.board.size()):
		row.add_child(_empty_slot(false))
	return row

func _player_model_view(model) -> Control:
	var view := CardView.new()
	view.setup(model.card, {
		"size": BOARD_CARD,
		"interactive": true,
		"playable": model.can_attack or _selected_model == model,
		"board": true,
	})
	view.extra_statuses = _statuses_for(model)
	view.show_model(model)
	var button := Button.new()
	button.flat = true
	button.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	button.pressed.connect(_select_model.bind(model))
	view.add_child(button)
	if _targeting_card != null and _scope_accepts_model(false):
		view.add_child(_target_frame())
		var target_button := Button.new()
		target_button.flat = true
		target_button.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		target_button.pressed.connect(_resolve_targeting_card.bind(model))
		view.add_child(target_button)
	elif _selected_model == model:
		view.set_selected(true)
	return view

func _statuses_for(model) -> Array:
	var statuses: Array = []
	if model.summoned_turn == combat.turn:
		statuses.append("INVOCATION")
	if _stunned_uids.has(model.uid):
		statuses.append("ÉTOURDI")
	return statuses

func _target_frame() -> TextureRect:
	var frame := TextureRect.new()
	frame.texture = CombatUi.tex("slot_active")
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode = TextureRect.STRETCH_SCALE
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.modulate = Color(1, 1, 1, 0.95)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return frame

## The whole header is a valid target only for "enemy_model_or_operator".
func _add_operator_target() -> void:
	var outline := Panel.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0)
	style.border_color = UiTheme.CYAN
	style.set_border_width_all(2)
	style.set_corner_radius_all(7)
	outline.add_theme_stylebox_override("panel", style)
	outline.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outline.z_index = 40
	_enemy_panel.add_child(outline)
	var button := Button.new()
	button.flat = true
	button.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	button.z_index = 41
	button.pressed.connect(_resolve_targeting_card.bind(&"enemy_operator"))
	_enemy_panel.add_child(button)

## Allows tapping anywhere on the enemy header when a friendly model is selected.
func _add_operator_attack_target() -> void:
	var outline := Panel.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0)
	style.border_color = UiTheme.AMBER
	style.set_border_width_all(2)
	style.set_corner_radius_all(7)
	outline.add_theme_stylebox_override("panel", style)
	outline.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outline.z_index = 40
	_enemy_panel.add_child(outline)
	var button := Button.new()
	button.flat = true
	button.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	button.z_index = 41
	button.pressed.connect(_on_target_operator)
	_enemy_panel.add_child(button)

func _empty_slot(enemy_side: bool) -> Control:
	var slot := SlotView.new()
	slot.setup("slot_enemy" if enemy_side else "slot_neutral", "slot_active")
	slot.custom_minimum_size = BOARD_CARD
	return slot

# --- Interaction -----------------------------------------------------------

func _play_scope_for(inst: CardInstance) -> String:
	if inst.is_upgrade():
		return "friendly_model"
	if inst.is_tactic():
		return combat.target_scope_for(inst)
	return ""

func _on_card_hovered(inst: CardInstance, source_view: CardView) -> void:
	if _inspected_card != null:
		return
	_show_card_preview(inst, source_view)

func _on_card_swiped_up(inst: CardInstance, source_view: Control) -> void:
	_play_hand_card(inst, source_view)

func _on_card_pressed(inst: CardInstance, source_view: Control) -> void:
	if combat.ended or _busy:
		return
	if _mutation_selecting:
		if combat.can_mutate(inst):
			_apply_mutation(inst)
		else:
			_toast("Choisissez une carte Latente non mutée.", UiTheme.AMBER)
		return
	if _targeting_card != null:
		if _targeting_card == inst:
			_cancel_targeting()
			return
		_targeting_card = null
		_targeting_scope = ""
		_inspected_card = null
	# One tap/click plays the card. The long press (touch) or right click
	# (desktop) opens the full preview without adding a second confirmation.
	_play_hand_card(inst, source_view)

func _play_hand_card(inst: CardInstance, source_view: Control) -> void:
	if combat.ended or _busy:
		return
	_inspected_card = null
	if not combat.can_play(inst):
		_refuse_card(inst)
		_rebuild()
		return
	# A decision card opens its branch picker before resolving anything.
	# Nothing is paid until a branch is chosen.
	if not inst.data.get("modes", []).is_empty():
		_show_branch_picker(inst, source_view)
		return
	# Upgrades and target tactics always ask for a target; never default to the
	# first Model. Nothing is paid until a valid target is clicked.
	var scope := _play_scope_for(inst)
	if not scope.is_empty():
		if _scope_has_targets(scope):
			_begin_targeting(inst, scope)
		else:
			_toast(_scope_refusal_text(scope), UiTheme.AMBER)
			_rebuild()
		return
	var from_rect := Rect2(source_view.global_position, source_view.size) if source_view != null and is_instance_valid(source_view) else _hand_rect
	var target_rect := _board_center_rect()
	if inst.is_tactic():
		target_rect = _enemy_area_rect()
	_finish_card_play(inst, null, from_rect, target_rect, Rect2())

## The decision tree made visible: each branch is a real, labelled choice.
## The decision tree made visible. Ten prefabricated trees are authored in
## data/decision_trees.json ; the picker walks their steps one at a time and
## the accumulated path selects the leaf when the last choice is made.
func _show_branch_picker(inst: CardInstance, source_view: Control, path: Array = []) -> void:
	var tree_id := str(inst.data.get("tree", ""))
	var tree_data := ContentDB.tree(tree_id)
	if tree_data.is_empty():
		return
	var steps: Dictionary = tree_data.get("steps", {})
	var step_id := "s1"
	for choice_index in path:
		var node: Dictionary = steps.get(step_id, {})
		var choices: Array = node.get("choices", [])
		if int(choice_index) >= choices.size():
			break
		var chosen: Dictionary = choices[int(choice_index)]
		step_id = str(chosen.get("next", ""))
		if step_id.is_empty() or not steps.has(step_id):
			step_id = ""
			break
	if step_id.is_empty():
		return
	var step: Dictionary = steps.get(step_id, {})
	var choices: Array = step.get("choices", [])
	if choices.is_empty():
		return

	var layer := Control.new()
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.z_index = 940
	add_child(layer)
	var shade := ColorRect.new()
	shade.color = Color(0.012, 0.010, 0.008, 0.58)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(shade)

	var panel_size := Vector2(490, 222)
	var panel := CombatUi.panel("panel_modal", Vector4(66, 58, 66, 58), Vector4(54, 42, 54, 38))
	_place(panel, Rect2((size - panel_size) * 0.5, panel_size))
	panel.z_index = 2
	layer.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 9)
	panel.add_child(column)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	var overline_label := UiTheme.overline("ARBRE DE DÉCISION · ÉTAGE %d" % (path.size() + 1), UiTheme.GREEN)
	outline_label(overline_label, 3)
	head.add_child(overline_label)
	head.add_child(UiTheme.heading(inst.name(), 18))
	column.add_child(head)
	var question := UiTheme.wrapped(str(step.get("text", "")), 12, UiTheme.TEXT_DIM, 380)
	column.add_child(question)
	column.add_child(UiTheme.divider(Color(0.72, 0.56, 0.30, 0.30)))

	var buttons := VBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	buttons.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(buttons)
	for choice_index in range(choices.size()):
		var entry = choices[choice_index]
		if not entry is Dictionary:
			continue
		var button := CombatUi.secondary_button("btn_sec_normal", "btn_sec_hover", "", 13)
		button.custom_minimum_size = Vector2(0, 50)
		var next_path: Array = path.duplicate()
		next_path.append(choice_index)
		button.pressed.connect(func():
			layer.queue_free()
			var has_next := not str(entry.get("next", "")).is_empty()
			if has_next:
				_show_branch_picker(inst, source_view, next_path)
			else:
				var from_rect := Rect2(source_view.global_position, source_view.size) if source_view != null and is_instance_valid(source_view) else _hand_rect
				_finish_card_play_with_path(inst, next_path, from_rect))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var badge := UiTheme.badge(str(choice_index + 1), UiTheme.GREEN, 10)
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(badge)
		var label := UiTheme.wrapped(str(entry.get("text", "")), 13, UiTheme.TEXT)
		outline_label(label, 3)
		label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(label)
		button.add_child(row)
		buttons.add_child(button)

	var cancel := UiTheme.ghost_button("ANNULER", 12)
	cancel.custom_minimum_size = Vector2(120, 38)
	cancel.pressed.connect(func(): layer.queue_free())
	column.add_child(cancel)

func outline_label(node: Control, size: int) -> void:
	node.add_theme_color_override("font_outline_color", Color(0.015, 0.012, 0.008, 0.92))
	node.add_theme_constant_override("outline_size", size)

func _finish_card_play_with_path(inst: CardInstance, path: Array, from_rect: Rect2) -> void:
	if combat.ended or _busy or not combat.can_play(inst):
		return
	_targeting_card = null
	_targeting_scope = ""
	var before := _snapshot_state()
	var chosen: Array = []
	for index in path:
		chosen.append(str(index + 1))
	_log_event("Vous jouez %s · chemin %s." % [inst.name(), "→".join(chosen)])
	_suppress_changed = true
	var played: bool = combat.play_card(inst, null, -1, path)
	_suppress_changed = false
	if not played:
		_rebuild()
		return
	var effects: Array = ContentDB.tree_effects(str(inst.data.get("tree", "")), path)
	_diff_state(before, _effects_have_op(effects, "stun"))
	Sfx.play("card", -10.0)
	_selected_model = null
	_rebuild()
	_fx_card_play(from_rect, _enemy_area_rect(), inst)

func _finish_card_play(inst: CardInstance, target, from_rect: Rect2, target_rect: Rect2, upgrade_rect: Rect2) -> void:
	# The view rebuilds manually below; do not let the changed signal queue a
	# second rebuild that would erase the VFX spawned right after it.
	_targeting_card = null
	_targeting_scope = ""
	var before := _snapshot_state()
	var target_label := _target_label(target)
	if inst.is_upgrade() and not target_label.is_empty():
		_log_event("Vous améliorez %s." % target_label)
	else:
		_log_event("Vous jouez %s%s." % [inst.name(), (" sur " + target_label) if not target_label.is_empty() else ""])
	_suppress_changed = true
	var played: bool = combat.play_card(inst, target)
	_suppress_changed = false
	if not played:
		_rebuild()
		return
	_diff_state(before, _effects_have_op(inst.data.get("effects", []), "stun"))
	Sfx.play("card", -10.0)
	_selected_model = null
	_rebuild()
	_fx_card_play(from_rect, target_rect, inst)

	if not combat.ended:
		var family := _vfx_family(inst.family())
		if inst.is_upgrade():
			if target != null:
				family = _vfx_family(target.family())
			var at := upgrade_rect.get_center() if upgrade_rect.size.x > 1.0 else _board_center_rect().get_center()
			_play_vfx(family + "_upgrade", at)
		elif inst.is_tactic():
			if _card_has_damage(inst):
				var hit_at := target_rect.get_center() if target != null else _enemy_area_rect().get_center()
				_play_vfx(family + "_attack", hit_at)
			else:
				var buff_at := target_rect.get_center() if target != null else _board_center_rect().get_center()
				_play_vfx(family + "_upgrade", buff_at)
		elif inst.is_model():
			_play_vfx(family + "_upgrade", _board_center_rect().get_center())

func _begin_targeting(inst: CardInstance, scope: String) -> void:
	_inspected_card = null
	_targeting_card = inst
	_targeting_scope = scope
	_selected_model = null
	_rebuild()
	var source := _hand_card_view(inst)
	if source != null:
		_show_card_preview(inst, source)

func _cancel_targeting() -> void:
	if _targeting_card == null and _selected_model == null and _inspected_card == null and not _mutation_selecting:
		return
	var had_target := _targeting_card != null
	var had_mutation := _mutation_selecting
	_targeting_card = null
	_targeting_scope = ""
	_selected_model = null
	_inspected_card = null
	_mutation_selecting = false
	_rebuild()
	if had_mutation:
		_toast("Mutation annulée.", UiTheme.TEXT_MUTED)
	elif had_target:
		_toast("Ciblage annulé.", UiTheme.TEXT_MUTED)

func _scope_has_targets(scope: String) -> bool:
	match scope:
		"enemy_model": return not combat.enemy_board.is_empty()
		"enemy_model_or_operator": return true
		"any_model": return not combat.enemy_board.is_empty() or not combat.board.is_empty()
		"friendly_model": return not combat.board.is_empty()
	return false

func _scope_refusal_text(scope: String) -> String:
	match scope:
		"enemy_model": return "Aucun Modèle adverse à cibler."
		"friendly_model": return "Aucun Modèle allié à cibler."
		"any_model": return "Aucun Modèle à cibler."
	return "Aucune cible valide pour cette carte."

func _scope_accepts_model(enemy_side: bool) -> bool:
	if _targeting_card == null:
		return false
	match _targeting_scope:
		"enemy_model", "enemy_model_or_operator": return enemy_side
		"any_model": return true
		"friendly_model": return not enemy_side
	return false

func _play_refusal_reason(inst: CardInstance) -> String:
	if combat.ended:
		return "Combat terminé."
	if _busy:
		return "Patientez un instant."
	if inst.is_model() and combat.board.size() >= CombatState.BOARD_LIMIT:
		return "Table pleine : %d Modèles maximum." % CombatState.BOARD_LIMIT
	if inst.is_upgrade() and combat.board.is_empty():
		return "Aucun Modèle à améliorer."
	var missing := maxi(0, inst.cost_amount() - int(combat.resources.get("gpu", 0)))
	if missing > 0:
		return "Il vous manque %d GPU." % missing
	return "Carte non jouable pour le moment."

func _hand_card_view(inst: CardInstance) -> CardView:
	if _hand_fan == null or not is_instance_valid(_hand_fan):
		return null
	for view in _hand_fan.card_views:
		var card := view as CardView
		if card != null and card.inst == inst:
			return card
	return null

func _resolve_targeting_card(target) -> void:
	if _targeting_card == null or combat.ended or _busy:
		return
	var inst: CardInstance = _targeting_card
	var from_rect := Rect2()
	var source := _hand_card_view(inst)
	if source != null and is_instance_valid(source):
		from_rect = Rect2(source.global_position, source.size)
	var target_rect := _enemy_area_rect()
	if target is ModelInstance:
		if combat.enemy_board.has(target):
			target_rect = _enemy_rect(combat.enemy_board.find(target))
		else:
			target_rect = _model_rect(target)
	elif str(target) == "enemy_operator":
		target_rect = _enemy_area_rect()
	_finish_card_play(inst, target, from_rect, target_rect, Rect2())

func _unhandled_input(event: InputEvent) -> void:
	if _targeting_card == null:
		return
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.pressed and mouse.button_index == MOUSE_BUTTON_RIGHT:
			_cancel_targeting()
			get_viewport().set_input_as_handled()

func _select_model(model) -> void:
	if combat.ended or _busy or _targeting_card != null:
		return
	_inspected_card = null
	_selected_model = model if _selected_model != model else null
	_rebuild()

func _attack_operator() -> void:
	if _selected_model == null or _busy:
		return
	var attacker = _selected_model
	var family := _vfx_family(attacker.card.family())
	var from_rect := _model_rect(attacker)
	var damage: int = attacker.attack
	var before := _snapshot_state()
	_log_event("%s attaque l'opérateur." % attacker.name())
	_suppress_changed = true
	combat.attack_with(attacker, "operator")
	_suppress_changed = false
	_diff_state(before)
	_selected_model = null
	_rebuild()
	_fx_strike(from_rect, _enemy_area_rect(), UiTheme.RED, damage, ArtDB.card_art(attacker.card.card_id, attacker.card.type(), attacker.card.family()))
	_play_vfx(family + "_attack", _enemy_area_rect().get_center())
	Sfx.play("attack", -6.0)
	_fx_shake(4.0)

func _attack_enemy_model(index: int) -> void:
	if _selected_model == null or _busy:
		return
	if index < 0 or index >= combat.enemy_board.size():
		return
	var target = combat.enemy_board[index]
	var attacker = _selected_model
	var family := _vfx_family(attacker.card.family())
	var from_rect := _model_rect(attacker)
	var to_rect := _enemy_rect(index)
	var damage: int = attacker.attack
	var before := _snapshot_state()
	var riposte_mark := " (Riposte 2)" if target.has_keyword("riposte") else ""
	var had_riposte: bool = target.has_keyword("riposte")
	_log_event("%s attaque %s%s." % [attacker.name(), target.name(), riposte_mark])
	_suppress_changed = true
	combat.attack_with(attacker, "model", index)
	_suppress_changed = false
	_diff_state(before)
	_selected_model = null
	_rebuild()
	if had_riposte and attacker != null and attacker.is_alive():
		_fx_float("−2 RIPOSTE", _model_rect(attacker).get_center(), UiTheme.CYAN, 14)
	_fx_strike(from_rect, to_rect, UiTheme.AMBER, damage, ArtDB.card_art(attacker.card.card_id, attacker.card.type(), attacker.card.family()))
	_play_vfx(family + "_attack", to_rect.get_center())
	Sfx.play("attack", -7.0)
	_fx_shake(3.0)

func _on_end_turn() -> void:
	if combat.ended or _busy:
		return
	_targeting_card = null
	_selected_model = null
	_busy = true
	_rebuild()
	# Models that kept their attack strike now, before the enemy acts.
	await _auto_attack_end_of_turn()
	if not is_inside_tree():
		return
	if combat.ended:
		_busy = false
		return
	_enemy_phase = true
	# A fresh enemy turn reads at full pace; a manual skip speeds it up.
	_enemy_step_fast = false
	var intent: Dictionary = combat.enemy_intent.duplicate(true)
	var enemy_turn_start := _snapshot_state()

	# End-of-turn archetype passives (Cache latent, ...) resolve before the
	# enemy plan, so the player sees the shield they grant.
	var shield_before := combat.player_shield
	var before_passives := _snapshot_state()
	combat.apply_end_of_turn_passives()
	_diff_state(before_passives)
	_rebuild()
	if combat.player_shield > shield_before and not combat.ended:
		await _wait(0.20)
	if not is_inside_tree():
		return

	# Prepare the announced plan. This resolves no card: the view drives the
	# sequence with one explicit CONTINUER per card, then one per model attack.
	combat.enemy_begin()
	_log_event("%s prépare : %s." % [str(combat.enemy.get("name", "L'ennemi")), str(intent.get("name", "?"))])
	_rebuild()
	Sfx.play("turn", -12.0)
	await _banner("TOUR ADVERSE")
	if not is_inside_tree():
		return
	await _show_enemy_plan_step(intent)
	if not is_inside_tree():
		return
	if combat.ended:
		_busy = false
		return

	var total_cards := combat.enemy_cards_total()
	var card_index := 0
	while not combat.ended:
		var before_card := _snapshot_state()
		if not combat.enemy_card_next():
			break
		card_index += 1
		var played: Dictionary = combat.last_played_card.duplicate(true)
		_diff_state(before_card)
		_rebuild()
		if combat.ended:
			break
		await _show_enemy_card_step(played, card_index, total_cards)
		if not is_inside_tree():
			return
		if combat.ended:
			break
	if combat.ended:
		_enemy_phase = false
		_busy = false
		_rebuild()
		return

	# Enemy model attacks: one readable beat per attack.
	var attack_total := 0
	for enemy_model in combat.enemy_board:
		if enemy_model.is_alive() and enemy_model.can_attack:
			attack_total += 1
	var attack_index := 0
	while not combat.ended:
		var before_hit := _snapshot_state()
		var preview_target = combat._player_guard()
		var target_rect := Rect2()
		if preview_target != null:
			target_rect = _model_rect(preview_target)
		if not combat.enemy_attack_next():
			break
		attack_index += 1
		var hit: Dictionary = combat.last_hit.duplicate(true)
		var hit_target := "l'auditeur" if str(hit.get("target", "")) == "operator" else str(hit.get("target", "un Modèle"))
		_log_event("%s attaque %s." % [str(hit.get("attacker", "L'ennemi")), hit_target])
		_diff_state(before_hit)
		_rebuild()
		var hit_operator := str(hit.get("target", "")) == "operator"
		if hit_operator:
			_fx_operator_damage(int(hit.get("damage", 0)))
			Sfx.play("hit", -5.0)
			_fx_shake(6.0)
		else:
			_fx_float("-%d" % int(hit.get("damage", 0)), target_rect.get_center(), UiTheme.RED, 24)
			if int(hit.get("riposte", 0)) > 0:
				var attacker_index := int(hit.get("model_index", -1))
				if attacker_index >= 0 and attacker_index < combat.enemy_board.size():
					var shooter = combat.enemy_board[attacker_index]
					if shooter.is_alive():
						_fx_float("−%d RIPOSTE" % int(hit.get("riposte", 0)), _enemy_rect(attacker_index).get_center(), UiTheme.CYAN, 13)
		var enemy_family := _enemy_vfx_family(str(combat.enemy.get("id", "")))
		_play_vfx(enemy_family + "_attack", Vector2(160, 40) if hit_operator else target_rect.get_center())
		if combat.ended:
			break
		await _show_enemy_attack_step(hit, attack_index, attack_total)
		if not is_inside_tree():
			return
		if combat.ended:
			break
	if combat.ended:
		_enemy_phase = false
		_busy = false
		_rebuild()
		return

	combat.enemy_end()
	_enemy_phase = false
	var lost_hp: int = int(enemy_turn_start["player_hp"]) - combat.player_hp
	var lost_models: int = int(enemy_turn_start["board"].size()) - combat.board.size()
	var bilan := "Aucun dégât subi."
	if lost_hp > 0 or lost_models > 0:
		bilan = "-%d PV, %d Modèle(s) détruit(s)." % [lost_hp, maxi(0, lost_models)]
	_log_event("Bilan : %s" % bilan)
	_rebuild()
	await _show_enemy_turn_end(bilan)
	if not is_inside_tree():
		return
	_busy = false
	# Rebuild after clearing _busy: the last button built while busy was disabled.
	_rebuild()
	if _end_button != null and is_instance_valid(_end_button):
		_end_button.disabled = combat.ended

## Every Model that kept its attack hits once at the end of the player turn.
## No taunt: pick the most threatening enemy Model, otherwise the operator.
func _auto_attack_end_of_turn() -> void:
	_auto_attacking = true
	var attackers: Array = combat.board.duplicate()
	if not attackers.is_empty():
		_rebuild()
	for model in attackers:
		if combat.ended or not is_inside_tree():
			break
		if not combat.board.has(model):
			continue
		if not model.can_attack or model.attack <= 0:
			continue
		var from_rect := _model_rect(model)
		var target_kind := "operator"
		var target_index := -1
		var target_rect := _enemy_area_rect()
		var chosen := _auto_attack_target(model)
		if chosen >= 0:
			target_kind = "model"
			target_index = chosen
			target_rect = _enemy_rect(chosen)
		var damage: int = model.attack
		var family := _vfx_family(model.card.family())
		var target_label := "l'opérateur"
		var riposte_mark := ""
		if target_kind == "model" and target_index >= 0 and target_index < combat.enemy_board.size():
			var defender = combat.enemy_board[target_index]
			target_label = defender.name()
			if defender.has_keyword("riposte"):
				riposte_mark = " (Riposte 2)"
		var before := _snapshot_state()
		_log_event("%s attaque %s%s." % [model.name(), target_label, riposte_mark])
		_suppress_changed = true
		var acted: bool = combat.attack_with(model, target_kind, target_index)
		_suppress_changed = false
		if not acted:
			continue
		_diff_state(before)
		_rebuild()
		var color := UiTheme.RED if target_kind == "operator" else UiTheme.AMBER
		_fx_strike(from_rect, target_rect, color, damage, ArtDB.card_art(model.card.card_id, model.card.type(), model.card.family()))
		_play_vfx(family + "_attack", target_rect.get_center())
		Sfx.play("attack", -7.0)
		_fx_shake(3.0)
		await _wait(0.20)
	_auto_attacking = false
	if combat.ended:
		_rebuild()
	elif is_inside_tree():
		_rebuild()

## No taunt: choose the enemy Model that threatens the most, with a small
## penalty for Riposte so the automatic attack does not blindly impale itself.
func _auto_attack_target(attacker) -> int:
	var best := -1
	var best_score := -9999.0
	for i in range(combat.enemy_board.size()):
		var model = combat.enemy_board[i]
		if not model.is_alive():
			continue
		var score := float(model.attack) * 10.0 + float(model.health)
		if attacker != null and attacker.attack >= model.health:
			score += 40.0
		if model.has_keyword("riposte"):
			score -= 6.0
		if score > best_score:
			best_score = score
			best = i
	return best

## Keyboard end turn: E, and the End/Fin key. Enter/Space advances an enemy
## step as soon as its CONTINUER button is enabled.
func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var step_key := event as InputEventKey
		if step_key.pressed and not step_key.echo and _enemy_step_accepts and _enemy_step_button != null and is_instance_valid(_enemy_step_button) and not _enemy_step_button.disabled:
			if step_key.keycode == KEY_ENTER or step_key.keycode == KEY_KP_ENTER or step_key.keycode == KEY_SPACE:
				_enemy_step_button.pressed.emit()
				get_viewport().set_input_as_handled()
				return
	if combat == null or combat.ended or _busy:
		return
	if event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo and key.keycode == KEY_ESCAPE and (_targeting_card != null or _mutation_selecting):
			_cancel_targeting()
			get_viewport().set_input_as_handled()
			return
		if key.pressed and not key.echo and (key.keycode == KEY_E or key.keycode == KEY_END):
			_on_end_turn()
			get_viewport().set_input_as_handled()

func _refuse_card(inst: CardInstance) -> void:
	if inst.is_model() and combat.board.size() >= CombatState.BOARD_LIMIT:
		_toast("Table pleine : 4 Modèles maximum.", UiTheme.AMBER)
		return
	if inst.is_upgrade() and combat.board.is_empty():
		_toast("Aucun Modèle à améliorer.", UiTheme.AMBER)
		return
	var available := int(combat.resources.get("gpu", 0))
	var missing := maxi(0, inst.cost_amount() - available)
	if missing <= 0:
		_toast("Carte non jouable pour le moment.", UiTheme.AMBER)
		return
	_toast("GPU insuffisant : il vous manque %d." % missing, UiTheme.RED)
	_shake_control(_hud_gpu, 4.0)

## Short side-to-side shake for one HUD group (resource feedback).
func _shake_control(target: Control, strength: float) -> void:
	if target == null or not is_instance_valid(target):
		return
	var base: Vector2 = target.position
	var tween := create_tween()
	for i in range(3):
		tween.tween_property(target, "position", base + Vector2(randf_range(-strength, strength), 0), 0.04)
	tween.tween_property(target, "position", base, 0.06)

func _toast(text: String, color: Color) -> void:
	if _fx == null or not is_instance_valid(_fx):
		return
	if _toast_panel != null and is_instance_valid(_toast_panel):
		_toast_panel.queue_free()
	var panel := CombatUi.panel("mini_plate_a", Vector4(28, 18, 28, 18), Vector4(14, 4, 14, 4))
	panel.position = Vector2(_arena_x + (_arena_w - 320.0) * 0.5, _hint_rect.position.y - 44.0)
	panel.size = Vector2(320, 34)
	panel.custom_minimum_size = panel.size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.z_index = 900
	var label := UiTheme.label(text, 12, color, "bold")
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel.add_child(label)
	panel.modulate.a = 0.0
	_fx.add_child(panel)
	_toast_panel = panel
	var tween := create_tween()
	tween.tween_property(panel, "modulate:a", 1.0, 0.10)
	tween.tween_interval(1.25)
	tween.tween_property(panel, "modulate:a", 0.0, 0.25)
	# The faded panel stays hidden in _fx; it is freed by the next rebuild or
	# by the next toast. No lambda capture, so a rebuild cannot break it.

func _kind_word(kind: String) -> String:
	match kind:
		"attack": return "ATTAQUE"
		"defend": return "DÉFENSE"
		"buff": return "SOIN"
		"debuff": return "ENTRAVE"
		"summon": return "INVOCATION"
	return "INTENTION"

func _kind_color(kind: String) -> Color:
	match kind:
		"attack": return UiTheme.RED
		"defend": return UiTheme.CYAN
		"buff": return UiTheme.GREEN
		"debuff": return UiTheme.PURPLE
		"summon": return UiTheme.AMBER
	return UiTheme.TEXT_DIM

# --- VFX -------------------------------------------------------------------

func _vfx_family(family: String) -> String:
	var key := family.strip_edges().to_lower()
	if key in ["dense", "moe", "latent", "gofai"]:
		return key
	return "dense"

## Coherent enemy -> archetype mapping for the attack VFX.
func _enemy_vfx_family(enemy_id: String) -> String:
	var key := enemy_id.strip_edges().to_lower()
	if key.contains("drone") or key.contains("moderateur") or key.contains("benchmarkeur"):
		return "gofai"
	if key.begins_with("ver") or key.contains("archive") or key.contains("oracle"):
		return "latent"
	if key.contains("debranche") or key.contains("ferme") or key.contains("chien"):
		return "dense"
	if key.contains("sycophante") or key.contains("agent") or key.contains("noyau"):
		return "moe"
	return "dense"

## Recursive scan for a damaging effect (used to pick attack vs upgrade VFX).
func _card_has_damage(inst: CardInstance) -> bool:
	return _effects_have_damage(inst.data.get("effects", []))

func _effects_have_damage(value: Variant) -> bool:
	if value is Array:
		for entry in value:
			if _effects_have_damage(entry):
				return true
	elif value is Dictionary:
		var op := str(value.get("op", ""))
		if op == "damage" or op == "damage_all":
			return true
		for entry in value.values():
			if entry is Array or entry is Dictionary:
				if _effects_have_damage(entry):
					return true
	return false

## VFX must be spawned after the rebuild that rebuilt the view; never on a
## finished combat.
func _play_vfx(anim_name: String, at: Vector2) -> void:
	if combat == null or combat.ended or not is_inside_tree():
		return
	CombatVfx.play(self, anim_name, at)

## The opponent's action shown as a real card, before its effects resolve.
## A modal step for the enemy turn: the plan, one resolved card, one model
## attack, or the end-of-turn summary. The button is disabled during the short
## fade-in; Enter/Space triggers the same explicit continue as a click.
func _show_enemy_step(title: String, body_text: String, button_text: String, kind: String, meta: String, overline: String, progress: String, cost: int = 0, signature: bool = false) -> void:
	_clear_enemy_step()
	var layer := Control.new()
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.z_index = 950
	add_child(layer)
	_enemy_step_panel = layer

	var area := Rect2(
		_arena_x,
		_enemy_panel_rect.end.y + 4.0,
		_hand_rect.size.x,
		maxf(180.0, _hint_rect.position.y - 4.0 - (_enemy_panel_rect.end.y + 4.0))
	)
	var scrim := ColorRect.new()
	scrim.position = area.position
	scrim.size = area.size
	scrim.color = Color(0.012, 0.010, 0.008, 0.56)
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(scrim)

	var panel_size := Vector2(520, 228)
	var panel := CombatUi.panel("panel_modal", Vector4(66, 58, 66, 58), Vector4(56, 46, 56, 44))
	_place(panel, Rect2(area.position + (area.size - panel_size) * 0.5, panel_size))
	panel.z_index = 2
	layer.add_child(panel)
	panel.modulate.a = 0.0
	panel.pivot_offset = panel_size * 0.5
	panel.scale = Vector2(0.96, 0.96)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	panel.add_child(row)

	# Framed action art: the enemy intent medallion inside a slot frame.
	var art_box := PanelContainer.new()
	art_box.custom_minimum_size = Vector2(96, 96)
	art_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	art_box.clip_contents = true
	var art_style := UiTheme.panel_style(UiTheme.BG_2, Color(_kind_color(kind).r, _kind_color(kind).g, _kind_color(kind).b, 0.65), 1, 8)
	art_style.content_margin_left = 0
	art_style.content_margin_right = 0
	art_style.content_margin_top = 0
	art_style.content_margin_bottom = 0
	art_box.add_theme_stylebox_override("panel", art_style)
	var art_layer := Control.new()
	art_box.add_child(art_layer)
	var slot := TextureRect.new()
	slot.texture = CombatUi.tex("slot_enemy")
	slot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	slot.stretch_mode = TextureRect.STRETCH_SCALE
	slot.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	slot.modulate = Color(1, 1, 1, 0.32)
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art_layer.add_child(slot)
	var art_center := CenterContainer.new()
	art_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art_center.add_child(CombatUi.icon(_intent_asset(kind), Vector2(54, 54)))
	art_layer.add_child(art_center)
	row.add_child(art_box)

	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 5)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 7)
	head.add_child(CombatUi.icon(_intent_asset(kind), Vector2(17, 17)))
	head.add_child(UiTheme.overline(overline, _kind_color(kind)))
	head.add_child(UiTheme.spacer())
	head.add_child(UiTheme.label(progress, 11, UiTheme.TEXT_MUTED, "medium"))
	info.add_child(head)

	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 8)
	var title_label := UiTheme.title(title, 22, UiTheme.TEXT)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.clip_text = true
	title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title_row.add_child(title_label)
	if cost > 0:
		title_row.add_child(UiTheme.badge("%d DÉBIT" % cost, UiTheme.AMBER, 9))
	if signature:
		title_row.add_child(UiTheme.badge("SIGNATURE", UiTheme.GOLD, 8))
	info.add_child(title_row)

	var body := UiTheme.text_block(body_text, 12, UiTheme.TEXT_DIM, 54, 1)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info.add_child(body)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 8)
	var meta_label := UiTheme.label(meta, 11, UiTheme.TEXT_MUTED)
	meta_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta_label.clip_text = true
	meta_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	footer.add_child(meta_label)
	footer.add_child(UiTheme.label("ENTRÉE", 8, UiTheme.TEXT_MUTED))
	var button := CombatUi.secondary_button("btn_sec_normal", "btn_sec_hover", button_text, 12)
	button.custom_minimum_size = Vector2(148, 36)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.focus_mode = Control.FOCUS_NONE
	button.disabled = true
	button.modulate.a = 0.50
	button.add_theme_stylebox_override("disabled", UiTheme.button_style(UiTheme.SURFACE, UiTheme.LINE_SOFT, UiTheme.TEXT_MUTED))
	footer.add_child(button)
	info.add_child(footer)
	_enemy_step_button = button

	var tween := create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(panel, "modulate:a", 1.0, 0.14)
	tween.parallel().tween_property(panel, "scale", Vector2.ONE, 0.14)
	await tween.finished
	if not is_instance_valid(button) or not is_inside_tree():
		return
	button.disabled = false
	button.modulate.a = 1.0
	_enemy_step_accepts = true

	# Reading bar: the step holds for the whole delay, then flows on.
	var delay := ENEMY_STEP_FAST_DELAY if _enemy_step_fast else ENEMY_STEP_DELAY
	var bar_host := Control.new()
	bar_host.position = panel.position + Vector2(12, panel_size.y - 4)
	bar_host.size = Vector2(panel_size.x - 24, 3)
	bar_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(bar_host)
	var bar_rail := ColorRect.new()
	bar_rail.color = Color(0.10, 0.09, 0.07, 0.95)
	bar_rail.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bar_host.add_child(bar_rail)
	var bar_fill := ColorRect.new()
	bar_fill.color = Color(0.85, 0.64, 0.25, 0.95)
	bar_fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bar_fill.pivot_offset = Vector2.ZERO
	bar_host.add_child(bar_fill)
	var bar_tween := create_tween().set_trans(Tween.TRANS_LINEAR)
	bar_tween.tween_property(bar_fill, "scale:x", 0.0, delay)

	# The timer clicks the same button the player would: the flow, the
	# keyboard shortcut and the manual skip all share one path. A manual
	# skip speeds the remaining steps of this enemy turn up.
	var auto_advanced := [false]
	var auto := get_tree().create_timer(delay)
	auto.timeout.connect(func():
		if not is_instance_valid(button) or not _enemy_step_accepts:
			return
		auto_advanced[0] = true
		button.pressed.emit())
	await button.pressed
	if not auto_advanced[0]:
		_enemy_step_fast = true
	bar_tween.kill()
	_enemy_step_accepts = false
	if is_instance_valid(layer):
		layer.queue_free()
	_enemy_step_panel = null
	_enemy_step_button = null

func _clear_enemy_step() -> void:
	_enemy_step_accepts = false
	_enemy_step_button = null
	if _enemy_step_panel != null and is_instance_valid(_enemy_step_panel):
		_enemy_step_panel.queue_free()
	_enemy_step_panel = null

func _show_enemy_plan_step(intent: Dictionary) -> void:
	var cards: Array = intent.get("cards", [])
	var lines: Array = []
	for card in _visible_plan_cards(cards):
		var kind := str(card.get("kind", "attack"))
		var type_label := "MODÈLE" if kind == "model" else str(kind).to_upper()
		var detail := "%s · %d DÉBIT · %s" % [type_label, int(card.get("cost", 1)), str(card.get("text", ""))]
		if kind == "model":
			detail += " (ATQ %d · VIE %d)" % [int(card.get("attack", 0)), int(card.get("health", 0))]
		lines.append("- %s
%s" % [str(card.get("name", "?")), detail])
	if lines.is_empty():
		lines.append("Aucune carte jouable ce tour.")
	var flow := int(intent.get("flow", combat.enemy.get("flow", 0)))
	var cost := int(intent.get("cost", 0))
	var meta := "DÉBIT %d/%d · COÛT %d" % [flow, _enemy_flow_cap(), cost]
	await _show_enemy_step(
		"Plan adverse",
		"\n".join(lines),
		"CONTINUER" if not cards.is_empty() else "PASSER",
		str(intent.get("kind", "attack")),
		meta,
		"TOUR ADVERSE",
		"PLAN",
		0,
		false
	)

func _show_enemy_card_step(played: Dictionary, index: int, total: int) -> void:
	var kind := str(played.get("kind", "attack"))
	var body_text := str(played.get("text", ""))
	if bool(played.get("skipped", false)):
		body_text = "Cette carte a déjà été défaussée : étape ignorée."
	var flow := int(combat.enemy.get("flow", 0))
	var cost := int(played.get("cost", 0))
	var meta := "DÉBIT %d/%d · COÛT %d" % [flow, _enemy_flow_cap(), cost]
	await _show_enemy_step(
		str(played.get("name", "?")),
		body_text,
		"CONTINUER",
		kind,
		meta,
		"L'ADVERSAIRE JOUE",
		"CARTE %d / %d" % [index, maxi(total, index)],
		cost,
		bool(played.get("signature", false))
	)

func _show_enemy_attack_step(hit: Dictionary, index: int, total: int) -> void:
	var target := "l'auditeur" if str(hit.get("target", "")) == "operator" else str(hit.get("target", "un Modèle"))
	var body_text := "%s subit %d dégâts." % [target.capitalize(), int(hit.get("damage", 0))]
	if int(hit.get("riposte", 0)) > 0:
		body_text += "\nRiposte 2 : %s renvoie %d dégâts à %s." % [target.capitalize(), int(hit.get("riposte", 0)), str(hit.get("attacker", "l'attaquant"))]
	var meta := "PV %d/%d · MODÈLES %d" % [combat.player_hp, combat.player_max_hp, combat.board.size()]
	await _show_enemy_step(
		str(hit.get("attacker", "L'ennemi")),
		body_text,
		"CONTINUER",
		"attack",
		meta,
		"ATTAQUE ENNEMIE",
		"ATTAQUE %d / %d" % [index, maxi(total, index)],
		0,
		false
	)

func _show_enemy_turn_end(bilan: String) -> void:
	var meta := "DÉBIT %d/%d · MAIN %d" % [
		int(combat.enemy_intent.get("flow", combat.enemy.get("flow", 0))),
		_enemy_flow_cap(),
		combat.enemy_hand_size(),
	]
	await _show_enemy_step(
		"À vous de jouer",
		"Le tour adverse est terminé.\n%s\nLe prochain plan est déjà annoncé." % bilan,
		"REPRENDRE",
		"defend",
		meta,
		"TOUR ADVERSE TERMINÉ",
		"FIN",
		0,
		false
	)

func _enemy_flow_cap() -> int:
	return int(combat.enemy.get("flow_cap", enemy_data.get("flow_cap", 0)))

func _open_rules() -> void:
	var view := RulesView.new()
	view.setup()
	add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view.z_index = 1000
	view.closed.connect(view.queue_free)

func _hint_text() -> String:
	if combat.ended:
		return "Combat terminé."
	if _enemy_phase:
		return "Tour adverse…"
	if _auto_attacking:
		return "Vos Modèles qui n'ont pas attaqué frappent automatiquement ; sans défenseur, ils touchent l'Opérateur."
	if _busy:
		return "À vous de jouer."
	var cancel_tip := "Touchez ANNULER pour revenir." if UiTheme.is_touch() else "Clic droit, Échap ou ANNULER."
	if _mutation_selecting:
		return "MUTATION · choisissez une carte Latente en main (%d GPU, 1/tour). Second clic sur MUTER : meilleure carte. %s" % [combat.mutation_cost(), cancel_tip]
	if _targeting_card != null:
		match _targeting_scope:
			"enemy_model":
				return "CIBLE · %s : un Modèle adverse. %s" % [_targeting_card.name(), cancel_tip]
			"enemy_model_or_operator":
				return "CIBLE · %s : un Modèle adverse ou l'Opérateur. %s" % [_targeting_card.name(), cancel_tip]
			"any_model":
				return "CIBLE · %s : n'importe quel Modèle. %s" % [_targeting_card.name(), cancel_tip]
			"friendly_model":
				return "CIBLE · %s : un de vos Modèles. %s" % [_targeting_card.name(), cancel_tip]
		return "CIBLE · %s" % cancel_tip
	if _inspected_card != null:
		return "Touchez la carte pour la jouer · appui long pour l’agrandir."
	if _selected_model != null:
		var riposte_tip := ""
		for model in combat.enemy_board:
			if model.has_keyword("riposte"):
				riposte_tip = " Les Modèles avec Riposte 2 renvoient 2 dégâts."
				break
		return ("Touchez un Modèle adverse, ou l'Opérateur en haut." if UiTheme.is_touch() else "Cliquez sur un Modèle adverse, ou sur « CIBLER L'OPÉRATEUR ».") + riposte_tip
	for inst in combat.hand:
		if combat.can_play(inst):
			if UiTheme.is_touch():
				return "Touchez une carte pour la jouer · appui long pour l’agrandir · glissez la main pour tourner la page."
			return "Cliquez une carte pour la jouer · clic droit ou appui long : agrandir · le GPU monte chaque tour."
	for model in combat.board:
		if model.can_attack and model.attack > 0:
			return "Vos Modèles peuvent attaquer : touchez-en un, ou FIN DU TOUR pour les lancer automatiquement."
	return "FIN DU TOUR : les Modèles non utilisés frappent automatiquement ; sans défenseur, ils touchent l'Opérateur."

# --- Geometry --------------------------------------------------------------


## Surparamétrage (Dense) : chaque nouveau Modèle porté par l'Auditeur gagne
## +1 VIE à la pose. Le float l'écrit sur la table au moment exact.
func _dense_deploy_floats(before: Dictionary) -> void:
	if combat == null or combat.family != "dense" or not is_inside_tree():
		return
	var seen: Dictionary = before.get("board", {})
	for model in combat.board:
		if seen.has(model.uid):
			continue
		_fx_float("+1 VIE", _model_rect(model).get_center() + Vector2(0, -8), UiTheme.GOLD, 13)

func _model_rect(model) -> Rect2:
	var view = _model_views.get(model.uid)
	if view != null and is_instance_valid(view):
		return Rect2(view.global_position, view.size)
	return _board_center_rect()

func _enemy_rect(index: int) -> Rect2:
	var view = _enemy_views.get(index)
	if view != null and is_instance_valid(view):
		return Rect2(view.global_position, view.size)
	return _enemy_area_rect()

func _board_center_rect() -> Rect2:
	return Rect2(_arena_x + _arena_w * 0.5 - 50, _player_board_rect.position.y + 30, 100, 80)

func _enemy_area_rect() -> Rect2:
	return Rect2(_arena_x + _arena_w * 0.5 - 50, _enemy_board_rect.position.y + 30, 100, 80)

# --- Animations ------------------------------------------------------------

func _fx_card_play(from_rect: Rect2, to_rect: Rect2, inst: CardInstance) -> void:
	var ghost := _make_ghost(inst, from_rect)
	_fx.add_child(ghost)
	var target := to_rect.get_center() - ghost.size * 0.5
	var tween := create_tween().set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(ghost, "position", target, 0.22)
	tween.parallel().tween_property(ghost, "scale", Vector2(0.72, 0.72), 0.22)
	tween.tween_property(ghost, "modulate:a", 0.0, 0.12)
	_fx_flash(to_rect, UiTheme.AMBER)

func _fx_strike(from_rect: Rect2, to_rect: Rect2, color: Color, damage: int, texture: Texture2D = null) -> void:
	if from_rect.size.x <= 1:
		return
	var ghost := Control.new()
	ghost.size = Vector2(72, 96)
	ghost.position = from_rect.get_center() - ghost.size * 0.5
	ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var art := TextureRect.new()
	art.texture = texture
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ghost.add_child(art)
	var frame := PanelContainer.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.add_theme_stylebox_override("panel", UiTheme.panel_style(Color(0, 0, 0, 0.0), color, 2, 8))
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ghost.add_child(frame)
	_fx.add_child(ghost)
	var target := to_rect.get_center() - ghost.size * 0.5
	var tween := create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.tween_property(ghost, "position", target, 0.13)
	tween.tween_callback(func():
		_fx_float("-%d" % damage, to_rect.get_center(), color, 26)
		_fx_flash(to_rect, color)
	)
	tween.tween_property(ghost, "position", from_rect.get_center() - ghost.size * 0.5, 0.16)
	tween.tween_property(ghost, "modulate:a", 0.0, 0.1)

func _make_ghost(inst: CardInstance, from_rect: Rect2) -> Control:
	var ghost := Control.new()
	ghost.size = from_rect.size * 0.8
	ghost.position = from_rect.get_center() - ghost.size * 0.5
	ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ghost.pivot_offset = ghost.size * 0.5
	var card := CardView.new()
	card.setup(inst, { "size": ghost.size, "interactive": false, "playable": true })
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ghost.add_child(card)
	return ghost

func _fx_float(text: String, at: Vector2, color: Color, font_size: int = 24) -> void:
	if _fx == null or not is_instance_valid(_fx):
		return
	var label := UiTheme.label(text, font_size, color, "black")
	label.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.03, 0.95))
	label.add_theme_constant_override("outline_size", 6)
	label.position = at - Vector2(30, 20)
	label.custom_minimum_size = Vector2(60, 0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.add_child(label)
	var tween := create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(label, "position:y", label.position.y - 46, 0.7)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.7)

func _fx_flash(rect: Rect2, color: Color) -> void:
	if _fx == null or not is_instance_valid(_fx):
		return
	var flash := ColorRect.new()
	flash.color = Color(color.r, color.g, color.b, 0.35)
	flash.position = rect.position
	flash.size = rect.size
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.add_child(flash)
	var tween := create_tween()
	tween.tween_property(flash, "modulate:a", 0.0, 0.28)

func _fx_shake(strength: float) -> void:
	var target := _hud_left
	if target == null or not is_instance_valid(target):
		return
	var base: Vector2 = target.position
	var tween := create_tween()
	for i in range(4):
		var offset := Vector2(randf_range(-strength, strength), randf_range(-strength * 0.5, strength * 0.5))
		tween.tween_property(target, "position", base + offset, 0.04)
	tween.tween_property(target, "position", base, 0.06)

func _fx_operator_damage(damage: int) -> void:
	if combat.player_hp <= 0:
		return
	_fx_float("-%d" % damage, _hud_left_rect.position + Vector2(66, 34), UiTheme.RED, 26)
	var flash := ColorRect.new()
	flash.color = Color(0.85, 0.2, 0.15, 0.20)
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.add_child(flash)
	var tween := create_tween()
	tween.tween_property(flash, "modulate:a", 0.0, 0.35)

func _banner(text: String) -> void:
	if _fx == null or not is_instance_valid(_fx):
		return
	var band := CombatUi.panel("banner_hint", Vector4(80, 8, 80, 8), Vector4(40, 0, 40, 0))
	band.anchor_left = 0.5
	band.anchor_right = 0.5
	band.anchor_top = 0.44
	band.anchor_bottom = 0.44
	band.offset_left = -230.0
	band.offset_right = 230.0
	band.offset_top = -24.0
	band.offset_bottom = 24.0
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.add_child(band)
	var label := UiTheme.title(text, 22, UiTheme.AMBER)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.add_child(label)
	band.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(band, "modulate:a", 1.0, 0.15)
	tween.tween_interval(0.35)
	tween.tween_property(band, "modulate:a", 0.0, 0.25)
	await tween.finished

func _pending_needs_enemy() -> bool:
	return _selected_model != null

func _on_target_operator() -> void:
	_attack_operator()

func tutorial_targets() -> Dictionary:
	var result := {}
	if _enemy_panel != null and _enemy_panel.is_inside_tree():
		result["enemy"] = Rect2(_enemy_panel.global_position, _enemy_panel.size)
	if _player_board_row != null and _player_board_row.is_inside_tree():
		result["board"] = Rect2(_player_board_row.global_position, _player_board_row.size)
	if _hand_fan != null and _hand_fan.is_inside_tree():
		result["hand"] = Rect2(_hand_fan.global_position, _hand_fan.size)
	if _turn_pill != null and _turn_pill.is_inside_tree():
		result["turn"] = Rect2(_turn_pill.global_position, _turn_pill.size)
	if _end_button != null and _end_button.is_inside_tree():
		result["end"] = Rect2(_end_button.global_position, _end_button.size)
	if _plan_panel != null and _plan_panel.is_inside_tree():
		result["plan"] = Rect2(_plan_panel.global_position, _plan_panel.size)
	return result

# --- Card preview ----------------------------------------------------------

func _show_card_preview(inst: CardInstance, source: CardView) -> void:
	_hide_card_preview()
	if _preview_placeholder != null and is_instance_valid(_preview_placeholder):
		_preview_placeholder.visible = false
	if inst == null:
		return

	var layer := Control.new()
	var layer_rect := _preview_rect
	layer.position = layer_rect.position
	layer.size = layer_rect.size
	layer.custom_minimum_size = layer_rect.size
	layer.z_index = 600
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var card_h: float = minf(layer_rect.size.y - 16.0, (layer_rect.size.x - 18.0) / (253.0 / 278.0))
	var card_w: float = card_h * (253.0 / 278.0)
	var preview := CardView.new()
	preview.setup(inst, { "size": Vector2(card_w, card_h), "full": true, "interactive": false })
	preview.position = Vector2((layer_rect.size.x - card_w) * 0.5, (layer_rect.size.y - card_h) * 0.5)
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(preview)

	add_child(layer)
	layer.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(layer, "modulate:a", 1.0, 0.10)
	_preview = layer

func _hide_card_preview() -> void:
	if _preview != null and is_instance_valid(_preview):
		_preview.queue_free()
	_preview = null
	if _preview_placeholder != null and is_instance_valid(_preview_placeholder):
		_preview_placeholder.visible = true

func _build_preview_placeholder() -> Control:
	var frame := _asset_plate("mini_plate_a", Vector4(16, 9, 16, 9))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 3)
	frame.get_node("Content").add_child(column)
	column.add_child(UiTheme.overline("APERÇU", UiTheme.GOLD))
	column.add_child(UiTheme.heading("Survolez une carte" if not UiTheme.is_touch() else "Touchez une carte", 12))
	var hint_copy := "Clic : jouer · clic droit : agrandir." if not UiTheme.is_touch() else "Touchez : jouer · appui long : agrandir."
	var hint := UiTheme.wrapped(hint_copy, 12, UiTheme.TEXT_DIM, 200)
	hint.max_lines_visible = 2
	column.add_child(hint)
	var mechanic := _mechanic_help_text()
	if not mechanic.is_empty():
		column.add_child(UiTheme.divider(Color(0.72, 0.56, 0.30, 0.26)))
		var help := UiTheme.wrapped(mechanic, 10, UiTheme.TEXT_DIM, 220)
		help.max_lines_visible = 4
		help.mouse_filter = Control.MOUSE_FILTER_PASS
		column.add_child(help)
	column.add_child(UiTheme.vspacer())
	return frame

func _mechanic_help_text() -> String:
	if combat == null:
		return ""
	match combat.family:
		"dense":
			return "FONDATION · armure persistante, +1/tour dès le tour 2 avec 2 Modèles (max %d). +1 ATQ à 2, +2 à 4." % CombatState.FOUNDATION_MAX
		"moe":
			return "CHAÎNE · cartes MoE d'affilée. 2 : +1 GPU · 3 : +2 Bouclier · 4 : pioche 1. Une autre famille rompt la Chaîne."
		"latent":
			return "MUTATION · %d GPU, 1/tour. Choisissez une carte Latent en main : version +, coût -1, pioche 1. Le bouton MUTER lance la sélection." % combat.mutation_cost()
		"gofai":
			return "JET · le premier du tour vaut la borne haute. RELANCE %d GPU après ce premier Jet : deux dés, gardez le meilleur." % CombatState.GOFAI_REROLL_COST
	return ""

# --- Small custom widgets --------------------------------------------------

func _battery(value: int, capacity: int) -> Control:
	var meter := Battery.new()
	meter.setup(value, capacity)
	return meter

## Six cells: filled ones show the GPU currently stored in the battery.
class Battery extends Control:
	var value := 0
	var capacity := 6

	func setup(p_value: int, p_capacity: int) -> void:
		value = clampi(p_value, 0, p_capacity)
		capacity = max(1, p_capacity)
		custom_minimum_size = Vector2(70, 16)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var gap := 3.0
		var cell_w: float = (size.x - gap * (capacity - 1)) / capacity
		var cell_h: float = min(size.y, 16.0)
		var y: float = (size.y - cell_h) * 0.5
		for i in range(capacity):
			var x: float = i * (cell_w + gap)
			var filled: bool = i < value
			var bg := Color(0.85, 0.64, 0.25, 0.92) if filled else Color(0.10, 0.09, 0.07, 0.92)
			var edge := Color(0.72, 0.56, 0.30, 0.75) if filled else Color(0.72, 0.56, 0.30, 0.22)
			draw_rect(Rect2(x, y, cell_w, cell_h), bg)
			draw_rect(Rect2(x, y, cell_w, cell_h), edge, false, 1.0)

## Empty board socket: dark frame, lit cyan frame on hover.
class SlotView extends Control:
	var _idle: TextureRect
	var _active: TextureRect

	func setup(idle_asset: String, active_asset: String) -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		_idle = _picture(idle_asset)
		_idle.modulate = Color(1, 1, 1, 0.26)
		add_child(_idle)
		_active = _picture(active_asset)
		_active.modulate = Color(1, 1, 1, 0.72)
		_active.visible = false
		add_child(_active)
		mouse_entered.connect(func(): _active.visible = true)
		mouse_exited.connect(func(): _active.visible = false)

	func _picture(asset: String) -> TextureRect:
		var picture := TextureRect.new()
		picture.texture = CombatUi.tex(asset)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_SCALE
		picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return picture
