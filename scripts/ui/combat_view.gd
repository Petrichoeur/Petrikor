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
var _card_modal: Control = null
var _card_modal_card: CardView = null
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
var _journal_panel: Control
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
var _auto_attacking := false
var _suppress_changed := false
var _pulse_tween: Tween
var _theme_installed := false
var _gofai_reset_active := false
var _gofai_reset_manual := false
var _gofai_flash_pending := false
var _last_gpu_income := 0
var _journal: Array = []
var _stunned_uids: Dictionary = {}
var _last_seen_turn := 0
var _last_vp := Vector2.ZERO

# Computed responsive layout rects (works on 1280x720 desktop and 1600x720+ Android phones).
var _arena_x := 20.0
var _arena_w := 1240.0
var _hud_left_rect := Rect2(20, 8, 660, 56)
var _turn_pill_rect := Rect2(712, 8, 548, 56)
var _enemy_panel_rect := Rect2(20, 70, 960, 100)
var _combat_log_rect := Rect2(1000, 70, 260, 100)
var _enemy_board_rect := Rect2(20, 178, 1240, 138)
var _player_board_rect := Rect2(20, 320, 1240, 138)
var _hint_rect := Rect2(20, 462, 1026, 34)
var _hand_rect := Rect2(148, 498, 898, 214)
var _end_rect := Rect2(1060, 498, 200, 72)
var _journal_btn_rect := Rect2(1060, 580, 200, 46)
var _rules_btn_rect := Rect2(1060, 634, 200, 46)
var _hand_prev_rect := Rect2(20, 664, 44, 44)
var _hand_next_rect := Rect2(70, 664, 44, 44)
var _hand_page_rect := Rect2(116, 672, 34, 28)
var _preview_rect := Rect2(1007, 178, 253, 278)

const BOARD_CARD := Vector2(124, 136)
const BOARD_GAP := 14
const HAND_CARD := Vector2(166, 196)
const ENEMY_HEADER_CROP := Rect2(0, 0, 2128, 544)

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
	_log_event("Progression GPU ramenée à 3 (GOFAI).")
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
	var left_x: float = 20.0 + float(insets["left"])
	var right_x: float = vp.x - 20.0 - float(insets["right"])
	var usable_w: float = maxf(1200.0, right_x - left_x)
	_arena_w = minf(usable_w, 1420.0)
	_arena_x = left_x + (usable_w - _arena_w) * 0.5
	var top_y: float = 8.0 + float(insets["top"]) * 0.5
	var bottom_pad: float = float(insets["bottom"]) * 0.5

	var hud_w := minf(660.0, _arena_w * 0.53)
	_hud_left_rect = Rect2(_arena_x, top_y, hud_w, 56.0)
	_turn_pill_rect = Rect2(_arena_x + hud_w + 18.0, top_y, _arena_w - hud_w - 18.0, 56.0)

	var log_w := clampf(_arena_w * 0.21, 260.0, 300.0)
	_enemy_panel_rect = Rect2(_arena_x, top_y + 62.0, _arena_w - log_w - 20.0, 100.0)
	_combat_log_rect = Rect2(_arena_x + _arena_w - log_w, top_y + 62.0, log_w, 100.0)

	_enemy_board_rect = Rect2(_arena_x, top_y + 170.0, _arena_w, 138.0)
	_player_board_rect = Rect2(_arena_x, top_y + 312.0, _arena_w, 138.0)
	_preview_rect = Rect2(_arena_x + _arena_w - 253.0, top_y + 170.0, 253.0, 280.0)

	var right_btn_w := 200.0
	var left_span := _arena_w - right_btn_w - 16.0
	_hint_rect = Rect2(_arena_x, top_y + 454.0, left_span, 30.0)
	var hand_y: float = minf(top_y + 488.0, vp.y - 196.0 - 24.0 - bottom_pad)
	_hand_prev_rect = Rect2(_arena_x, hand_y + 8.0, 30.0, 30.0)
	_hand_next_rect = Rect2(_arena_x + 36.0, hand_y + 8.0, 30.0, 30.0)
	_hand_page_rect = Rect2(_arena_x + 72.0, hand_y + 12.0, 36.0, 22.0)
	_hand_rect = Rect2(_arena_x + 132.0, hand_y, left_span - 132.0, 196.0)

	var btn_x := _arena_x + _arena_w - right_btn_w
	_end_rect = Rect2(btn_x, hand_y + 2.0, right_btn_w, 72.0)
	_journal_btn_rect = Rect2(btn_x, hand_y + 82.0, right_btn_w, 46.0)
	_rules_btn_rect = Rect2(btn_x, hand_y + 136.0, right_btn_w, 46.0)

func handle_back_request() -> bool:
	if _card_modal != null and is_instance_valid(_card_modal):
		_close_card_modal()
		return true
	for i in range(get_child_count() - 1, -1, -1):
		var child := get_child(i)
		if child is RulesView:
			child.queue_free()
			return true
	if _targeting_card != null or _selected_model != null or _inspected_card != null:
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
	local.set_stylebox("panel", "TooltipPanel", CombatUi.stylebox("panel_tooltip", Vector4(30, 24, 30, 24), Vector4(18, 12, 18, 12)))
	theme = local
	_theme_installed = true

## Opening beat: two short banners, non-blocking. The end-turn button stays
## clickable the whole time (no _busy during the intro).
func _show_start_banner() -> void:
	if _intro_shown or combat == null or not is_inside_tree():
		return
	if _busy or _enemy_phase:
		return
	_intro_shown = true
	await _banner("PREMIER CONTACT")
	if is_inside_tree() and combat != null and not combat.ended and not _busy and not _enemy_phase:
		await _banner("À VOUS DE JOUER")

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
	if combat.turn != _last_seen_turn:
		_stunned_uids.clear()
		_gofai_reset_manual = false
		_last_seen_turn = combat.turn
	var income_now := combat.current_income("gpu")
	var reset_now := _gofai_reset_manual or (combat.family == "gofai" and combat.gofai_reset_turn == combat.turn)
	if reset_now and not _gofai_reset_active:
		_gofai_flash_pending = true
		_log_event("Progression GPU ramenée à 3 (GOFAI).")
	_gofai_reset_active = reset_now
	_last_gpu_income = income_now
	if _journal.is_empty():
		for line in combat.log_lines.slice(max(0, combat.log_lines.size() - 4)):
			var entry := str(line).strip_edges()
			if entry.is_empty() or entry.begins_with("Tour ") or entry.contains("CPU") or entry.contains("NPU"):
				continue
			_journal.append(entry)
	var kept_page: int = _hand_fan.page if _hand_fan != null and is_instance_valid(_hand_fan) else 0
	_overlay = null
	_toast_panel = null
	_preview = null
	_preview_placeholder = null
	_card_modal = null
	_card_modal_card = null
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
	elif _selected_model != null and combat.enemy_guards().is_empty():
		_add_operator_attack_target()

	_journal_panel = _build_combat_log_panel()
	_place(_journal_panel, _combat_log_rect)
	add_child(_journal_panel)

	var enemy_row := _build_enemy_board()
	_place(enemy_row, _enemy_board_rect)
	add_child(enemy_row)
	_enemy_board_row = enemy_row
	add_child(_board_side_label("TABLE ADVERSE", "Ses Modèles attaquent en fin de tour", UiTheme.RED, _enemy_board_rect.position + Vector2(16, 10)))

	var player_row := _build_player_board()
	_place(player_row, _player_board_rect)
	add_child(player_row)
	_player_board_row = player_row
	add_child(_board_side_label("VOTRE TABLE", "4 emplacements · Garde protège l’opérateur", UiTheme.CYAN, _player_board_rect.position + Vector2(16, 10)))

	var hint := CombatUi.panel("banner_hint", Vector4(92, 6, 92, 6), Vector4(8, 2, 8, 2))
	_place(hint, _hint_rect)
	add_child(hint)
	var hint_row := HBoxContainer.new()
	hint_row.add_theme_constant_override("separation", 8)
	hint.add_child(hint_row)
	var hint_backing := CombatUi.backing(Vector4(14, 1, 14, 1), 4)
	hint_backing.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint_row.add_child(hint_backing)
	_hint_label = UiTheme.label(_hint_text(), 12, UiTheme.AMBER, "medium")
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hint_label.clip_text = true
	_hint_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hint_backing.add_child(_hint_label)
	if _targeting_card != null or _selected_model != null or _inspected_card != null:
		var cancel_btn := _compact_button("ANNULER", _cancel_targeting)
		cancel_btn.custom_minimum_size = Vector2(96, 26)
		hint_row.add_child(cancel_btn)

	var fan := HandFan.new()
	fan.setup(combat.hand, HAND_CARD, _on_card_pressed, kept_page)
	fan.card_pressed.connect(_on_card_pressed)
	fan.card_swiped_up.connect(_on_card_swiped_up)
	fan.card_hovered.connect(_on_card_hovered)
	fan.page_changed.connect(_on_hand_page_changed)
	_place(fan, _hand_rect)
	add_child(fan)
	_hand_fan = fan

	_hand_prev = CombatUi.texture_button("btn_arrow_left", "btn_arrow_left", _hand_prev_rect.size, "Cartes précédentes")
	_hand_prev.pressed.connect(func(): _hand_fan.set_page(_hand_fan.page - 1))
	add_child(_hand_prev)
	_place(_hand_prev, _hand_prev_rect)
	_hand_next = CombatUi.texture_button("btn_arrow_right", "btn_arrow_right", _hand_next_rect.size, "Cartes suivantes")
	_hand_next.pressed.connect(func(): _hand_fan.set_page(_hand_fan.page + 1))
	add_child(_hand_next)
	_place(_hand_next, _hand_next_rect)
	_hand_page_label = UiTheme.label("", 11, UiTheme.TEXT_MUTED, "bold")
	_hand_page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hand_page_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_hand_page_label)
	_place(_hand_page_label, _hand_page_rect)
	_sync_hand_pager()

	_end_button = CombatUi.texture_button("btn_end_turn_normal", "btn_end_turn_hover", _end_rect.size, "Termine le tour, même sans jouer de carte.")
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

	var journal := _icon_plate_button("btn_journal", "JOURNAL", "Ouvre le journal des derniers faits.", _open_journal)
	add_child(journal)
	_place(journal, _journal_btn_rect)

	var rules := _icon_plate_button("btn_rules", "RÈGLES", "Rappel des règles du combat.", _open_rules)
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

func _add_playmat() -> void:
	var mat := TextureRect.new()
	mat.texture = load(ArtDB.playmat(act))
	mat.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mat.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	mat.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(mat)
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.02, 0.02, 0.40)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

func _place(control: Control, rect: Rect2) -> void:
	control.position = rect.position
	control.size = rect.size
	control.custom_minimum_size = rect.size

# --- HUD -------------------------------------------------------------------

## Two stacked rows (label above, value below) with a fixed width so growing
## numbers never push the neighbouring groups around.
func _hud_column(width: float, head: HBoxContainer, value: HBoxContainer) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(width, 0)
	column.add_theme_constant_override("separation", 2)
	head.custom_minimum_size = Vector2(0, 14)
	head.add_theme_constant_override("separation", 6)
	value.custom_minimum_size = Vector2(0, 23)
	value.add_theme_constant_override("separation", 6)
	column.add_child(head)
	column.add_child(value)
	return column

func _hud_label(text_value: String, size: int, color: Color, weight: String = "regular") -> Label:
	var node := UiTheme.label(text_value, size, color, weight)
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return node

func _hud_overline(text_value: String, color: Color) -> Label:
	var node := UiTheme.overline(text_value, color)
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return node

func _hud_number(value: String, size: int, color: Color, width: float = 0.0) -> Label:
	var node := UiTheme.number(value, size, color)
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if width > 0.0:
		node.custom_minimum_size = Vector2(width, 0)
	return node

func _hud_badge(text_value: String, color: Color, size: int = 9) -> Control:
	var node := UiTheme.badge(text_value, color, size)
	node.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return node

func _hud_divider() -> Control:
	var line := ColorRect.new()
	line.color = Color(UiTheme.LINE.r, UiTheme.LINE.g, UiTheme.LINE.b, 0.85)
	line.custom_minimum_size = Vector2(1, 24)
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.set_meta("ui_spacer", true)
	return line

func _hud_stat(head_text: String, value: String, width: float, color: Color) -> VBoxContainer:
	var head := HBoxContainer.new()
	head.add_child(_hud_overline(head_text, UiTheme.TEXT_MUTED))
	var value_row := HBoxContainer.new()
	value_row.add_child(_hud_number(value, 15, color))
	return _hud_column(width, head, value_row)

func _build_hud_left() -> Control:
	var bar := CombatUi.panel("hud_bar_player", Vector4(38, 16, 38, 16), Vector4(10, 6, 10, 6))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	bar.add_child(row)

	# Intégrité : plaque sombre, barre + valeur.
	var hp_box := CombatUi.backing(Vector4(9, 3, 9, 3))
	hp_box.custom_minimum_size = Vector2(250, 44)
	var hp_row := HBoxContainer.new()
	hp_row.add_theme_constant_override("separation", 7)
	var hp_texts := VBoxContainer.new()
	hp_texts.add_theme_constant_override("separation", 0)
	hp_texts.custom_minimum_size = Vector2(64, 0)
	hp_texts.add_child(_hud_overline("Intégrité", UiTheme.RED))
	var hp_numbers := HBoxContainer.new()
	hp_numbers.add_theme_constant_override("separation", 4)
	hp_numbers.add_child(_hud_number("%d/%d" % [combat.player_hp, combat.player_max_hp], 14, UiTheme.GREEN))
	if combat.player_shield > 0:
		hp_numbers.add_child(CombatUi.shield(combat.player_shield))
	hp_texts.add_child(hp_numbers)
	hp_row.add_child(hp_texts)
	var hp_stack := VBoxContainer.new()
	hp_stack.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hp_stack.add_child(CombatUi.hp(combat.player_hp, combat.player_max_hp, "hp_fill_green", Vector2(148, 20)))
	hp_row.add_child(hp_stack)
	hp_box.add_child(hp_row)
	hp_box.tooltip_text = "Intégrité de l'opérateur. Chaque Garde vivant réduit les dégâts directs ennemis (2 par Garde)."
	_hud_hp = hp_box
	row.add_child(hp_box)

	# Une seule ressource : la jauge GPU (stock/batterie + progression).
	var gpu_box := CombatUi.backing(Vector4(10, 3, 10, 3))
	gpu_box.custom_minimum_size = Vector2(374, 44)
	var gpu_col := VBoxContainer.new()
	gpu_col.add_theme_constant_override("separation", 2)
	var gpu_head := HBoxContainer.new()
	gpu_head.add_theme_constant_override("separation", 5)
	gpu_head.add_child(CombatUi.icon("icon_gpu", Vector2(18, 14)))
	gpu_head.add_child(_hud_overline("GPU", UiTheme.resource_color("gpu")))
	gpu_head.add_child(UiTheme.spacer())
	var income := combat.current_income("gpu")
	var progress_text := "Progression ramenée à 3" if _gofai_reset_active else "Progression +%d/tour" % income
	var progress_color := UiTheme.AMBER if _gofai_reset_active else UiTheme.TEXT_MUTED
	var progress_weight := "bold" if _gofai_reset_active else "medium"
	gpu_head.add_child(_hud_label(progress_text, 9, progress_color, progress_weight))
	gpu_col.add_child(gpu_head)
	var gpu_value := HBoxContainer.new()
	gpu_value.add_theme_constant_override("separation", 7)
	var gpu_now := int(combat.resources.get("gpu", 0))
	var battery := _battery(gpu_now, CombatState.GPU_CAP)
	battery.custom_minimum_size = Vector2(122, 16)
	gpu_value.add_child(battery)
	gpu_value.add_child(CombatUi.pill("pill_gpu", "%d/%d" % [gpu_now, CombatState.GPU_CAP], Vector2(56, 24), 11))
	gpu_value.add_child(_hud_label("plafond %d" % CombatState.GPU_CAP, 9, UiTheme.TEXT_MUTED))
	gpu_col.add_child(gpu_value)
	gpu_box.add_child(gpu_col)
	gpu_box.tooltip_text = "Progression actuelle : +%d GPU par tour. Batterie : %d/%d (le GPU non dépensé est conservé). GOFAI : la progression est ramenée à 3 au tour suivant." % [income, gpu_now, CombatState.GPU_CAP]
	_hud_gpu = gpu_box
	row.add_child(gpu_box)
	return bar

## Persistent turn state: whose turn it is, the round number, and the passive
## that is currently shaping the fight. This is the answer to "je ne sais pas
## quand c'est mon tour".
func _build_turn_pill() -> Control:
	var bar := CombatUi.panel("hud_bar_turn", Vector4(34, 16, 34, 16), Vector4(8, 6, 8, 6))
	var color := UiTheme.RED if _enemy_phase else UiTheme.AMBER
	var backing := CombatUi.backing(Vector4(10, 5, 10, 5))
	bar.add_child(backing)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 3)
	backing.add_child(column)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	var pill := PanelContainer.new()
	var pill_style := StyleBoxFlat.new()
	pill_style.bg_color = Color(color.r, color.g, color.b, 0.16)
	pill_style.border_color = Color(color.r, color.g, color.b, 0.68)
	pill_style.set_border_width_all(1)
	pill_style.set_corner_radius_all(7)
	pill_style.content_margin_left = 9
	pill_style.content_margin_right = 9
	pill_style.content_margin_top = 2
	pill_style.content_margin_bottom = 2
	pill.add_theme_stylebox_override("panel", pill_style)
	var state := _hud_label("TOUR ADVERSE" if _enemy_phase else "À VOUS DE JOUER", 10, color, "bold")
	pill.add_child(state)
	top.add_child(pill)
	top.add_child(_hud_number("TOUR %d" % combat.turn, 11, UiTheme.TEXT_MUTED))
	top.add_child(UiTheme.spacer())
	top.add_child(_draw_discard_stat("icon_draw", "PIOCHE", combat.draw_pile.size()))
	top.add_child(_draw_discard_stat("icon_discard", "DÉFAUSSE", combat.discard_pile.size()))
	column.add_child(top)

	var passive := "PASSIF · %s · %s" % [CombatState.family_name(combat.family), CombatState.family_short(combat.family)]
	var guard_count := 0
	for model in combat.board:
		if model.has_keyword("garde"):
			guard_count += 1
	if guard_count > 0:
		passive += " · GARDE -%d" % mini(guard_count * 2, 4)
	var passive_color := UiTheme.TEXT_MUTED
	var passive_weight := "medium"
	if not combat.last_archetype.is_empty():
		passive = "DÉCLENCHÉ · %s" % combat.last_archetype
		passive_color = UiTheme.AMBER
		passive_weight = "bold"
	var sub := _hud_label(passive, 9, passive_color, passive_weight)
	sub.clip_text = true
	sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var passive_tip := CombatState.family_passive(combat.family)
	if passive_tip.contains("CPU") or passive_tip.contains("NPU"):
		passive_tip = "%s · %s" % [CombatState.family_name(combat.family), CombatState.family_short(combat.family)]
	sub.tooltip_text = passive_tip
	column.add_child(sub)
	bar.tooltip_text = passive_tip
	return bar

func _draw_discard_stat(icon_asset: String, label_text: String, value: int) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(CombatUi.icon(icon_asset, Vector2(17, 17)))
	row.add_child(_hud_label(label_text, 9, UiTheme.TEXT_MUTED))
	row.add_child(_hud_number(str(value), 14, UiTheme.TEXT))
	return row

## The round turn key doubles as a medal showing the current round.
## A compact feed of the last events, so shields, guards, summons and passive
## triggers are visible without opening the journal.
func _build_log_ticker() -> Control:
	var bar := CombatUi.panel("hud_bar_player", Vector4(28, 18, 28, 18), Vector4(16, 6, 16, 6))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 1)
	bar.add_child(column)
	var head := HBoxContainer.new()
	head.add_child(UiTheme.overline("Derniers faits", UiTheme.TEXT_MUTED))
	head.add_child(UiTheme.spacer())
	head.add_child(_hud_label("Tour %d" % combat.turn, 9, UiTheme.TEXT_MUTED))
	column.add_child(head)
	column.add_child(UiTheme.divider(Color(0.72, 0.56, 0.30, 0.28)))
	var lines: Array = combat.log_lines.slice(max(0, combat.log_lines.size() - 4))
	for line in lines:
		var row := _hud_label(str(line), 9, UiTheme.TEXT_DIM)
		row.clip_text = true
		row.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		row.custom_minimum_size = Vector2(0, 15)
		row.tooltip_text = str(line)
		column.add_child(row)
	return bar

func _no_obvious_action() -> bool:
	for inst in combat.hand:
		if combat.can_play(inst):
			return false
	for model in combat.board:
		if model.can_attack and model.attack > 0:
			return false
	return true

# --- Opponent --------------------------------------------------------------

func _build_enemy_panel() -> Control:
	var root := Control.new()
	root.custom_minimum_size = _enemy_panel_rect.size
	root.mouse_filter = Control.MOUSE_FILTER_PASS

	# Full restored header: main plate + intention sub-band at y 0.766-0.984.
	var bg := TextureRect.new()
	bg.texture = CombatUi.atlas("enemy_header", ENEMY_HEADER_CROP)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.z_index = 0
	root.add_child(bg)

	var portrait := PanelContainer.new()
	portrait.name = "EnemyPortrait"
	_place(portrait, Rect2(38, 18, 64, 64))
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
	var info_w := maxf(460.0, panel_w - 394.0)
	var intent_w := maxf(500.0, panel_w - 346.0)

	# Name + HP on a dark plate in the middle of the header.
	var info_box := CombatUi.backing(Vector4(9, 4, 9, 4))
	info_box.z_index = 10
	_place(info_box, Rect2(206, 10, info_w, 58))
	root.add_child(info_box)
	var info := VBoxContainer.new()
	info.z_index = 10
	info.add_theme_constant_override("separation", 3)
	info_box.add_child(info)

	var name_row := HBoxContainer.new()
	name_row.custom_minimum_size = Vector2(0, 24)
	name_row.add_theme_constant_override("separation", 7)
	var enemy_name := UiTheme.title(str(combat.enemy.get("name", "?")), 17, UiTheme.TEXT)
	enemy_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	enemy_name.clip_text = true
	enemy_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	enemy_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_row.add_child(enemy_name)
	name_row.add_child(_tier_badge(tier))
	name_row.add_child(CombatUi.icon("stat_hp", Vector2(16, 16)))
	name_row.add_child(_hud_number("%d/%d" % [int(combat.enemy["hp"]), int(combat.enemy["max_hp"])], 14, UiTheme.RED, 58))
	if int(combat.enemy.get("shield", 0)) > 0:
		name_row.add_child(_shield_chip(int(combat.enemy.get("shield", 0))))
	info.add_child(name_row)

	var hp_row := HBoxContainer.new()
	hp_row.add_theme_constant_override("separation", 7)
	hp_row.add_child(CombatUi.hp(int(combat.enemy["hp"]), int(combat.enemy["max_hp"]), "hp_fill_red", Vector2(210, 16)))
	hp_row.add_child(_hud_overline("PV", UiTheme.TEXT_MUTED))
	hp_row.add_child(UiTheme.spacer())
	if _selected_model != null and _pending_needs_enemy() and combat.enemy_guards().is_empty():
		var op_btn := _compact_button("CIBLER L'OPÉRATEUR", _on_target_operator)
		op_btn.custom_minimum_size = Vector2(166, 26)
		hp_row.add_child(op_btn)
	info.add_child(hp_row)

	# Complete intention, on its own dark strip inside the sub-band.
	var intent_box := CombatUi.backing(Vector4(7, 2, 7, 2), 4)
	intent_box.z_index = 10
	_place(intent_box, Rect2(206, 72, intent_w, 24))
	root.add_child(intent_box)
	var intent_row := HBoxContainer.new()
	intent_row.z_index = 10
	intent_row.add_theme_constant_override("separation", 7)
	intent_box.add_child(intent_row)
	var kind := str(combat.enemy_intent.get("kind", ""))
	var color := _kind_color(kind)
	intent_row.add_child(_intent_medallion(kind, 20))
	intent_row.add_child(_hud_overline(_kind_word(kind), color))
	intent_row.add_child(_hud_label(str(combat.enemy_intent.get("name", "?")), 10, color, "bold"))
	var desc := _hud_label(str(combat.enemy_intent.get("text", "")), 9, UiTheme.TEXT_DIM)
	desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	desc.clip_text = true
	desc.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	desc.tooltip_text = str(combat.enemy_intent.get("text", ""))
	intent_row.add_child(desc)
	return root

func _icon_plate_button(icon_asset: String, text_value: String, tip: String, callback: Callable) -> Button:
	var node := CombatUi.secondary_button("btn_sec_normal", "btn_sec_hover", "", 11)
	node.tooltip_text = tip
	node.pressed.connect(callback)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 7)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(CombatUi.icon(icon_asset, Vector2(18, 18)))
	var label := UiTheme.label(text_value, 11, UiTheme.TEXT, "bold")
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(label)
	node.add_child(row)
	return node

func _sync_hand_pager() -> void:
	if _hand_fan == null or not is_instance_valid(_hand_fan) or _hand_page_label == null:
		return
	var count := _hand_fan.page_count()
	_hand_page_label.text = "%d/%d" % [_hand_fan.page + 1, count]
	_hand_prev.disabled = _hand_fan.page <= 0
	_hand_next.disabled = _hand_fan.page >= count - 1
	_hand_prev.modulate.a = 0.35 if _hand_prev.disabled else 1.0
	_hand_next.modulate.a = 0.35 if _hand_next.disabled else 1.0

func _on_hand_page_changed(_page_number: int, _page_count: int) -> void:
	_hide_card_preview()
	_sync_hand_pager()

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
	frame.tooltip_text = "Bouclier : absorbe les dégâts avant l'intégrité."
	var label := UiTheme.label("BOUCLIER %d" % value, 9, UiTheme.CYAN, "bold")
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

## The announced action is a persistent card, so the player always knows what
## the opponent will do next; the centre reveal remains the dramatic beat.
func _log_event(text_value: String) -> void:
	var value := text_value.strip_edges()
	if value.is_empty():
		return
	if not _journal.is_empty() and str(_journal[-1]) == value:
		return
	_journal.append(value)
	while _journal.size() > 12:
		_journal.pop_front()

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
		state["board"][model.uid] = { "name": model.name(), "hp": model.health, "can": model.can_attack, "garde": model.has_keyword("garde") }
	for model in combat.enemy_board:
		state["enemy_board"][model.uid] = { "name": model.name(), "hp": model.health, "can": model.can_attack, "garde": model.has_keyword("garde") }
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
			var suffix := " (Garde)" if bool(after[uid].get("garde", false)) else ""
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

## Compact combat feed: what just happened, including the enemy action and
## its consequences. The header intention remains the persistent enemy card.
func _build_combat_log_panel() -> Control:
	var frame := CombatUi.panel("panel_tooltip", Vector4(28, 24, 28, 24), Vector4(8, 5, 8, 5))
	var backing := CombatUi.backing(Vector4(7, 4, 7, 4))
	frame.add_child(backing)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 1)
	backing.add_child(column)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(UiTheme.overline("Journal", UiTheme.AMBER))
	head.add_child(UiTheme.spacer())
	head.add_child(UiTheme.label("Tour %d" % combat.turn, 9, UiTheme.TEXT_MUTED, "medium"))
	column.add_child(head)
	column.add_child(UiTheme.divider(Color(0.72, 0.56, 0.30, 0.26)))

	var lines: Array = _journal.slice(max(0, _journal.size() - 4))
	if lines.is_empty():
		lines = ["Le combat commence.", "Les Modèles non utilisés frappent en fin de tour."]
	for line in lines:
		var row := UiTheme.label(str(line), 9, UiTheme.TEXT_DIM)
		row.clip_text = true
		row.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		row.custom_minimum_size = Vector2(0, 16)
		row.tooltip_text = str(line)
		column.add_child(row)
	return frame

func _compact_button(text_value: String, callback: Callable) -> Button:
	var node := CombatUi.secondary_button("btn_sec_normal", "btn_sec_hover", text_value, 9)
	node.custom_minimum_size = Vector2(62, 24)
	node.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	node.add_theme_stylebox_override("normal", CombatUi.stylebox("btn_sec_normal", Vector4(12, 7, 12, 7), Vector4(6, 1, 6, 1)))
	node.add_theme_stylebox_override("hover", CombatUi.stylebox("btn_sec_hover", Vector4(12, 7, 12, 7), Vector4(6, 1, 6, 1)))
	node.add_theme_stylebox_override("pressed", CombatUi.stylebox("btn_sec_hover", Vector4(12, 7, 12, 7), Vector4(6, 1, 6, 1)))
	node.pressed.connect(callback)
	return node

func _intent_inline() -> Control:
	var intent: Dictionary = combat.enemy_intent
	var kind := str(intent.get("kind", ""))
	var color := _kind_color(kind)
	var word := _kind_word(kind)
	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(0, 32)
	column.add_theme_constant_override("separation", 2)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	# First line: type + full action name. Second line: full description.
	var line1 := HBoxContainer.new()
	line1.custom_minimum_size = Vector2(0, 16)
	line1.add_theme_constant_override("separation", 6)
	line1.add_child(_hud_overline(word, color))
	line1.add_child(_hud_label(str(intent.get("name", "?")), 11, color, "bold"))
	column.add_child(line1)
	var text_label := _hud_label(str(intent.get("text", "")), 10, UiTheme.TEXT_DIM)
	text_label.custom_minimum_size = Vector2(0, 14)
	column.add_child(text_label)
	return column

# --- Boards ----------------------------------------------------------------

func _board_side_label(title: String, subtitle: String, color: Color, at: Vector2) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 1)
	box.position = at
	box.size = Vector2(230, 38)
	box.custom_minimum_size = box.size
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var head := UiTheme.overline(title, color)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(head)
	var sub := UiTheme.label(subtitle, 9, UiTheme.TEXT_MUTED)
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(sub)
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
		target_button.tooltip_text = "Cibler %s." % model.name()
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
		target_button.tooltip_text = "Cibler %s." % model.name()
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
	button.tooltip_text = "Cibler l'opérateur adverse."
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
	button.tooltip_text = "Attaquer l'opérateur adverse."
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
	if _targeting_card == null and _selected_model == null and _inspected_card == null:
		return
	var had_target := _targeting_card != null
	_targeting_card = null
	_targeting_scope = ""
	_selected_model = null
	_inspected_card = null
	_rebuild()
	if had_target:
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

func _card_type_label(card_type: String) -> String:
	match card_type:
		"model": return "MODÈLE"
		"upgrade": return "AMÉLIORATION"
		"tactic": return "TACTIQUE"
	return card_type.to_upper()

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

## Left-clicking a hand card opens a large, readable card, never plays it.
func _open_card_modal(inst: CardInstance, _source_view: Control) -> void:
	if combat.ended or _busy:
		return
	if _targeting_card != null:
		if _targeting_card == inst:
			_cancel_targeting()
			return
		_cancel_targeting()
	_close_card_modal()
	_hide_card_preview()

	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.02, 0.88)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.z_index = 1500
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.add_child(center)
	var frame := CombatUi.panel("panel_modal", Vector4(64, 54, 64, 54), Vector4(58, 46, 58, 46))
	frame.custom_minimum_size = Vector2(460, 620)
	frame.mouse_filter = Control.MOUSE_FILTER_STOP
	center.add_child(frame)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	frame.add_child(column)

	var upgraded_tag := " · AMÉLIORÉE" if inst.upgraded else ""
	var header := UiTheme.overline("%s · %s · Coût %d GPU%s" % [_card_type_label(inst.type()), UiTheme.family_name(inst.family()), inst.cost_amount(), upgraded_tag], UiTheme.AMBER)
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var header_backing := CombatUi.backing(Vector4(8, 1, 8, 1), 4)
	column.add_child(header_backing)
	header_backing.add_child(header)

	var card := CardView.new()
	card.setup(inst, { "size": Vector2(320, 430), "full": true, "interactive": false, "playable": true })
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	column.add_child(card)

	var scope := _play_scope_for(inst)
	var reason := ""
	if not combat.can_play(inst):
		reason = _play_refusal_reason(inst)
	elif not scope.is_empty() and not _scope_has_targets(scope):
		reason = _scope_refusal_text(scope)
	var reason_label := UiTheme.label(reason, 10, UiTheme.AMBER, "medium")
	reason_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	reason_label.visible = not reason.is_empty()
	column.add_child(reason_label)
	column.add_child(UiTheme.vspacer())

	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 10)
	column.add_child(actions)
	var close := UiTheme.ghost_button("FERMER", 12)
	close.custom_minimum_size = Vector2(120, 42)
	close.pressed.connect(_close_card_modal)
	actions.add_child(close)
	var play := UiTheme.primary_button("JOUER", 14)
	play.custom_minimum_size = Vector2(160, 42)
	play.disabled = not reason.is_empty()
	play.tooltip_text = reason if not reason.is_empty() else "Jouer cette carte."
	play.pressed.connect(func(): _play_from_modal(inst, card))
	actions.add_child(play)

	_card_modal = shade
	_card_modal_card = card
	shade.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed:
			_close_card_modal()
	)

func _close_card_modal() -> void:
	if _card_modal != null and is_instance_valid(_card_modal):
		_card_modal.queue_free()
	_card_modal = null
	_card_modal_card = null

func _play_from_modal(inst: CardInstance, card: CardView) -> void:
	if _card_modal == null or combat.ended or _busy:
		return
	var from_rect := Rect2(card.global_position, card.size)
	_close_card_modal()
	var scope := _play_scope_for(inst)
	if not scope.is_empty():
		_begin_targeting(inst, scope)
		return
	var target_rect := _board_center_rect()
	if inst.is_tactic():
		target_rect = _enemy_area_rect()
	_finish_card_play(inst, null, from_rect, target_rect, Rect2())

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
	if not combat.enemy_guards().is_empty():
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
	var guards := combat.enemy_guards()
	if not guards.is_empty() and not guards.has(target):
		return
	var attacker = _selected_model
	var family := _vfx_family(attacker.card.family())
	var from_rect := _model_rect(attacker)
	var to_rect := _enemy_rect(index)
	var damage: int = attacker.attack
	var before := _snapshot_state()
	var guard_mark := " (Garde)" if target.has_keyword("garde") else ""
	_log_event("%s attaque %s%s." % [attacker.name(), target.name(), guard_mark])
	_suppress_changed = true
	combat.attack_with(attacker, "model", index)
	_suppress_changed = false
	_diff_state(before)
	_selected_model = null
	_rebuild()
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
	var intent: Dictionary = combat.enemy_intent.duplicate(true)
	var enemy_turn_start := _snapshot_state()
	_log_event("%s joue %s." % [str(combat.enemy.get("name", "L'ennemi")), str(intent.get("name", "?"))])
	_rebuild()
	Sfx.play("turn", -12.0)
	await _banner("TOUR ADVERSE")
	if not is_inside_tree():
		return
	await _reveal_enemy_action(intent)
	if not is_inside_tree():
		return
	# End-of-turn archetype passives (Cache latent, ...) must resolve before the
	# enemy action. We animate the enemy turn ourselves, so call the public hook.
	var shield_before := combat.player_shield
	var before_passives := _snapshot_state()
	combat.apply_end_of_turn_passives()
	_diff_state(before_passives)
	_rebuild()
	# Let the player see the granted shield before the enemy action lands.
	if combat.player_shield > shield_before and not combat.ended:
		await _wait(0.45)
	if not is_inside_tree():
		return
	var before_intent := _snapshot_state()
	combat.enemy_begin()
	_diff_state(before_intent, _effects_have_op(intent.get("effects", []), "stun"))
	_rebuild()
	var guard := 0
	while not combat.ended and guard < 12:
		guard += 1
		var player_guard = combat._player_guard()
		var guard_rect := Rect2()
		if player_guard != null:
			guard_rect = _model_rect(player_guard)
		var before_hit := _snapshot_state()
		var acted: bool = combat.enemy_attack_next()
		if not acted:
			break
		var hit: Dictionary = combat.last_hit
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
			_fx_float("-%d" % int(hit.get("damage", 0)), guard_rect.get_center(), UiTheme.RED, 24)
		var enemy_family := _enemy_vfx_family(str(combat.enemy.get("id", "")))
		_play_vfx(enemy_family + "_attack", Vector2(160, 40) if hit_operator else guard_rect.get_center())
		await _wait(0.42)
		if not is_inside_tree():
			return
	combat.enemy_end()
	_enemy_phase = false
	var lost_hp: int = int(enemy_turn_start["player_hp"]) - combat.player_hp
	var lost_models: int = int(enemy_turn_start["board"].size()) - combat.board.size()
	if lost_hp > 0 or lost_models > 0:
		_log_event("Bilan : -%d PV, %d Modèle(s) détruit(s)." % [lost_hp, maxi(0, lost_models)])
	else:
		_log_event("Bilan : aucun dégât subi.")
	_rebuild()
	if not combat.ended and is_inside_tree():
		await _banner("À VOUS DE JOUER")
	_busy = false
	# Rebuild after clearing _busy: the last button built while busy was disabled.
	_rebuild()
	if _end_button != null and is_instance_valid(_end_button):
		_end_button.disabled = combat.ended

## Every Model that kept its attack hits once at the end of the player turn:
## Guard first, then the first enemy Model, otherwise the enemy operator.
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
		var guards: Array = combat.enemy_guards()
		var target_kind := "operator"
		var target_index := -1
		var target_rect := _enemy_area_rect()
		if not guards.is_empty():
			target_kind = "model"
			target_index = combat.enemy_board.find(guards[0])
			if target_index >= 0:
				target_rect = _enemy_rect(target_index)
		elif not combat.enemy_board.is_empty():
			target_kind = "model"
			target_index = 0
			target_rect = _enemy_rect(0)
		var damage: int = model.attack
		var family := _vfx_family(model.card.family())
		var target_label := "l'opérateur"
		var guard_mark := ""
		if target_kind == "model" and target_index >= 0 and target_index < combat.enemy_board.size():
			var defender = combat.enemy_board[target_index]
			target_label = defender.name()
			if defender.has_keyword("garde"):
				guard_mark = " (Garde)"
		var before := _snapshot_state()
		_log_event("%s attaque %s%s." % [model.name(), target_label, guard_mark])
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
		await _wait(0.35)
	_auto_attacking = false
	if combat.ended:
		_rebuild()
	elif is_inside_tree():
		_rebuild()

## Keyboard end turn: E, and the End/Fin key.
func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo and key.keycode == KEY_ESCAPE and _card_modal != null:
			_close_card_modal()
			get_viewport().set_input_as_handled()
			return
	if combat == null or combat.ended or _busy:
		return
	if event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo and key.keycode == KEY_ESCAPE and _targeting_card != null:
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
	var panel := CombatUi.panel("mini_plate_a", Vector4(28, 18, 28, 18), Vector4(12, 3, 12, 3))
	panel.position = Vector2(20, 70)
	panel.size = Vector2(268, 32)
	panel.custom_minimum_size = panel.size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.z_index = 900
	var label := UiTheme.label(text, 11, color, "bold")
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
func _reveal_enemy_action(intent: Dictionary) -> void:
	if intent.is_empty() or _fx == null or not is_instance_valid(_fx):
		return
	var kind := str(intent.get("kind", ""))
	var color := _kind_color(kind)

	# Dim the table so the action card is the only thing being read.
	var scrim := ColorRect.new()
	scrim.color = Color(0.02, 0.02, 0.02, 0.38)
	scrim.position = Vector2(_arena_x, 150)
	scrim.size = Vector2(_arena_w, 308)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scrim.modulate.a = 0.0
	_fx.add_child(scrim)

	var card := PanelContainer.new()
	card.position = Vector2(_arena_x + _arena_w * 0.5 - 180, 216)
	card.size = Vector2(360, 176)
	card.custom_minimum_size = card.size
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.z_index = 800
	card.pivot_offset = card.size * 0.5
	card.add_theme_stylebox_override("panel", CombatUi.stylebox("panel_tooltip", Vector4(30, 26, 30, 26), Vector4(16, 12, 16, 12)))
	_fx.add_child(card)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	card.add_child(row)

	var portrait := PanelContainer.new()
	portrait.custom_minimum_size = Vector2(88, 88)
	portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	portrait.clip_contents = true
	var portrait_style := UiTheme.panel_style(UiTheme.BG_2, Color(color.r, color.g, color.b, 0.6), 1, 8)
	portrait_style.content_margin_left = 0
	portrait_style.content_margin_right = 0
	portrait_style.content_margin_top = 0
	portrait_style.content_margin_bottom = 0
	portrait.add_theme_stylebox_override("panel", portrait_style)
	var texture := ArtDB.portrait(str(combat.enemy.get("id", "")))
	if texture == null:
		texture = ArtDB.portrait_fallback(str(combat.enemy.get("id", "")))
	if texture != null:
		var art := TextureRect.new()
		art.texture = texture
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		portrait.add_child(art)
	row.add_child(portrait)

	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 5)
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 7)
	head.add_child(CombatUi.icon(_intent_asset(kind), Vector2(26, 26)))
	head.add_child(UiTheme.overline("L'ADVERSAIRE JOUE", color))
	head.add_child(UiTheme.spacer())
	head.add_child(UiTheme.badge(_kind_word(kind), color, 9))
	info.add_child(head)
	info.add_child(UiTheme.title(str(intent.get("name", "?")), 20, UiTheme.TEXT))
	var body := UiTheme.wrapped(str(intent.get("text", "")), 12, UiTheme.TEXT_DIM, 0)
	body.custom_minimum_size = Vector2(0, 52)
	info.add_child(body)

	card.modulate.a = 0.0
	card.scale = Vector2(0.94, 0.94)
	var tween := create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(card, "modulate:a", 1.0, 0.15)
	tween.parallel().tween_property(card, "scale", Vector2(1.0, 1.0), 0.15)
	tween.parallel().tween_property(scrim, "modulate:a", 1.0, 0.15)
	tween.tween_interval(1.15)
	tween.tween_property(card, "modulate:a", 0.0, 0.22)
	tween.parallel().tween_property(scrim, "modulate:a", 0.0, 0.22)
	await tween.finished
	if is_instance_valid(card):
		card.queue_free()
	if is_instance_valid(scrim):
		scrim.queue_free()

func _open_rules() -> void:
	var view := RulesView.new()
	view.setup()
	add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view.z_index = 1000
	view.closed.connect(view.queue_free)

func _open_journal() -> void:
	var lines: Array = []
	for line in combat.log_lines:
		if not str(line).strip_edges().is_empty():
			lines.append(str(line))
	if lines.is_empty():
		lines.append("Aucun fait consigné pour l'instant.")
	var page_size := 8
	var page_count := maxi(1, int(ceil(float(lines.size()) / float(page_size))))

	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.02, 0.86)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.z_index = 1100
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.add_child(center)
	var frame := CombatUi.panel("panel_modal", Vector4(66, 58, 66, 58), Vector4(80, 58, 80, 58))
	frame.custom_minimum_size = Vector2(660, 470)
	center.add_child(frame)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	frame.add_child(column)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.add_child(CombatUi.icon("btn_journal", Vector2(26, 26)))
	head.add_child(UiTheme.heading("Journal", 20))
	head.add_child(UiTheme.spacer())
	var close := UiTheme.ghost_button("FERMER", 12)
	close.custom_minimum_size = Vector2(110, 44)
	close.pressed.connect(shade.queue_free)
	head.add_child(close)
	column.add_child(head)
	column.add_child(UiTheme.divider(Color(0.72, 0.56, 0.30, 0.40)))

	var body := VBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 4)
	column.add_child(body)

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 8)
	var prev := CombatUi.texture_button("btn_arrow_left", "btn_arrow_left", Vector2(44, 44), "Page précédente")
	var next := CombatUi.texture_button("btn_arrow_right", "btn_arrow_right", Vector2(44, 44), "Page suivante")
	foot.add_child(prev)
	foot.add_child(next)
	var page_label := UiTheme.label("", 10, UiTheme.TEXT_MUTED, "medium")
	page_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	foot.add_child(page_label)
	foot.add_child(UiTheme.spacer())
	foot.add_child(UiTheme.label("Faites défiler le rapport du combat.", 10, UiTheme.TEXT_MUTED))
	column.add_child(foot)

	var state := { "page": page_count - 1 }
	var render := func() -> void:
		for child in body.get_children():
			body.remove_child(child)
			child.queue_free()
		var start: int = int(state["page"]) * page_size
		for i in range(start, mini(start + page_size, lines.size())):
			var row := UiTheme.wrapped(str(lines[i]), 12, UiTheme.TEXT, 492)
			body.add_child(row)
		page_label.text = "PAGE %d / %d" % [int(state["page"]) + 1, page_count]
		prev.disabled = int(state["page"]) <= 0
		next.disabled = int(state["page"]) >= page_count - 1
		prev.modulate.a = 0.42 if prev.disabled else 1.0
		next.modulate.a = 0.42 if next.disabled else 1.0
	prev.pressed.connect(func():
		state["page"] = maxi(0, int(state["page"]) - 1)
		render.call()
	)
	next.pressed.connect(func():
		state["page"] = mini(page_count - 1, int(state["page"]) + 1)
		render.call()
	)
	render.call()
	shade.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed:
			shade.queue_free()
	)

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
		if not combat.enemy_guards().is_empty():
			return "Un Modèle adverse possède Garde : attaquez-le d'abord."
		return "Touchez un Modèle adverse, ou l'Opérateur en haut." if UiTheme.is_touch() else "Cliquez sur un Modèle adverse, ou sur « CIBLER L'OPÉRATEUR »."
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
	var band := CombatUi.panel("banner_hint", Vector4(90, 10, 90, 10), Vector4(110, 0, 110, 0))
	band.anchor_left = 0.0
	band.anchor_right = 1.0
	band.anchor_top = 0.44
	band.anchor_bottom = 0.44
	band.offset_top = -34
	band.offset_bottom = 34
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.add_child(band)
	var label := UiTheme.title(text, 30, UiTheme.AMBER)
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
	if _journal_panel != null and _journal_panel.is_inside_tree():
		result["enemy_card"] = Rect2(_journal_panel.global_position, _journal_panel.size)
		result["journal"] = Rect2(_journal_panel.global_position, _journal_panel.size)
	return result

# --- Card preview ----------------------------------------------------------

func _show_card_preview(inst: CardInstance, source: CardView) -> void:
	_hide_card_preview()
	if _preview_placeholder != null and is_instance_valid(_preview_placeholder):
		_preview_placeholder.visible = false
	if inst == null:
		return

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	box.position = _preview_rect.position
	box.size = _preview_rect.size
	box.custom_minimum_size = _preview_rect.size
	box.z_index = 600
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var card_h := _preview_rect.size.y
	var card_w := minf(_preview_rect.size.x, card_h * (253.0 / 278.0))
	var preview := CardView.new()
	preview.setup(inst, { "size": Vector2(card_w, card_h), "full": true, "interactive": false })
	preview.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(preview)

	add_child(box)
	box.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(box, "modulate:a", 1.0, 0.10)
	_preview = box

func _hide_card_preview() -> void:
	if _preview != null and is_instance_valid(_preview):
		_preview.queue_free()
	_preview = null
	if _preview_placeholder != null and is_instance_valid(_preview_placeholder):
		_preview_placeholder.visible = true

func _build_preview_placeholder() -> Control:
	var frame := CombatUi.panel("panel_tooltip", Vector4(34, 30, 34, 30), Vector4(42, 38, 42, 38))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 5)
	frame.add_child(column)
	column.add_child(UiTheme.overline("APERÇU", UiTheme.GOLD))
	column.add_child(UiTheme.heading("Touchez une carte" if UiTheme.is_touch() else "Survolez une carte", 15))
	column.add_child(UiTheme.divider())
	var hint_copy := "Touchez : jouer · appui long : agrandir." if UiTheme.is_touch() else "Clic : jouer · droit ou appui long : agrandir."
	var hint := UiTheme.wrapped(hint_copy, 11, UiTheme.TEXT_DIM, _preview_rect.size.x - 96)
	hint.max_lines_visible = 4
	column.add_child(hint)
	column.add_child(UiTheme.vspacer())
	var guard := 0
	for model in combat.board:
		if model.has_keyword("garde"):
			guard += 1
	if guard > 0:
		var chip := UiTheme.badge("GARDE · -%d DÉGÂTS DIRECTS" % mini(guard * 2, 4), UiTheme.GOLD, 9)
		chip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		column.add_child(chip)
	return frame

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
