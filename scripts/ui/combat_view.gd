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
var _hud_npu: Control
var _hud_cpu: Control
var _turn_pill: Control
var _enemy_panel: Control
var _enemy_card_panel: Control
var _end_button: BaseButton
var _toast_panel: Control
var _preview: Control
var _model_views: Dictionary = {}
var _enemy_views: Dictionary = {}
var _intro_shown := false
var _enemy_phase := false
var _auto_attacking := false
var _suppress_changed := false
var _pulse_tween: Tween
var _theme_installed := false

# Single layout grid: 20 px side margins, aligned bands and a fixed right column.
const HUD_LEFT_RECT := Rect2(20, 8, 660, 56)
const TURN_PILL_RECT := Rect2(712, 8, 548, 56)
const ENEMY_PANEL_RECT := Rect2(20, 70, 960, 100)
const ENEMY_CARD_RECT := Rect2(1040, 70, 220, 90)
const ENEMY_BOARD_RECT := Rect2(20, 180, 1240, 140)
const PLAYER_BOARD_RECT := Rect2(20, 326, 1240, 140)
const HINT_RECT := Rect2(20, 454, 1040, 30)
const HAND_RECT := Rect2(20, 496, 1040, 212)
const END_RECT := Rect2(1070, 520, 190, 60)
const JOURNAL_BTN_RECT := Rect2(1070, 590, 190, 36)
const RULES_BTN_RECT := Rect2(1070, 634, 190, 36)
const BOARD_CARD := Vector2(120, 132)
const BOARD_GAP := 14
const HAND_CARD := Vector2(160, 212)
const PREVIEW_RECT := Rect2(1007, 180, 253, 278)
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

func _ready() -> void:
	_install_theme()
	if combat != null and get_child_count() == 0:
		_rebuild()
	if combat != null:
		call_deferred("_show_start_banner")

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
	_banner("PREMIER CONTACT")
	await _wait(0.85)
	if is_inside_tree() and combat != null and not combat.ended and not _busy and not _enemy_phase:
		_banner("À VOUS DE JOUER")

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
	if _selected_model != null and not combat.board.has(_selected_model):
		_selected_model = null
	if _targeting_card != null and not combat.hand.has(_targeting_card):
		_targeting_card = null
	_overlay = null
	_toast_panel = null
	if _pulse_tween != null and _pulse_tween.is_valid():
		_pulse_tween.kill()
	_pulse_tween = null
	_model_views.clear()
	_enemy_views.clear()
	_install_theme()
	UiTheme.clear(self)
	_add_playmat()

	_hud_left = _build_hud_left()
	_place(_hud_left, HUD_LEFT_RECT)
	add_child(_hud_left)
	_turn_pill = _build_turn_pill()
	_place(_turn_pill, TURN_PILL_RECT)
	add_child(_turn_pill)

	_enemy_panel = _build_enemy_panel()
	_place(_enemy_panel, ENEMY_PANEL_RECT)
	add_child(_enemy_panel)
	if _targeting_card != null and combat.target_scope_for(_targeting_card) == "enemy_model_or_operator":
		_add_operator_target()

	_enemy_card_panel = _build_enemy_card_panel()
	_place(_enemy_card_panel, ENEMY_CARD_RECT)
	add_child(_enemy_card_panel)

	var enemy_row := _build_enemy_board()
	_place(enemy_row, ENEMY_BOARD_RECT)
	add_child(enemy_row)
	_enemy_board_row = enemy_row

	var player_row := _build_player_board()
	_place(player_row, PLAYER_BOARD_RECT)
	add_child(player_row)
	_player_board_row = player_row

	var hint := CombatUi.panel("banner_hint", Vector4(92, 6, 92, 6), Vector4(8, 1, 8, 1))
	_place(hint, HINT_RECT)
	add_child(hint)
	var hint_backing := CombatUi.backing(Vector4(18, 1, 18, 1), 4)
	hint.add_child(hint_backing)
	_hint_label = UiTheme.label(_hint_text(), 12, UiTheme.AMBER, "medium")
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint_backing.add_child(_hint_label)

	var fan := HandFan.new()
	fan.setup(combat.hand, HAND_CARD, _on_card_pressed)
	fan.card_pressed.connect(_on_card_pressed)
	fan.card_hovered.connect(_show_card_preview)
	fan.card_unhovered.connect(_hide_card_preview)
	_place(fan, HAND_RECT)
	add_child(fan)
	_hand_fan = fan

	_end_button = CombatUi.texture_button("btn_end_turn_normal", "btn_end_turn_hover", END_RECT.size, "Termine le tour, même sans jouer de carte.")
	_end_button.disabled = combat.ended or _busy
	_end_button.pressed.connect(_on_end_turn)
	add_child(_end_button)
	_place(_end_button, END_RECT)
	var end_label := UiTheme.label("FIN DU TOUR", 16, Color("fff6e6"), "bold")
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
	_place(journal, JOURNAL_BTN_RECT)

	var rules := _icon_plate_button("btn_rules", "RÈGLES", "Rappel des règles du combat.", _open_rules)
	add_child(rules)
	_place(rules, RULES_BTN_RECT)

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
	hp_box.tooltip_text = "Intégrité de l'opérateur."
	_hud_hp = hp_box
	row.add_child(hp_box)

	# GPU : batterie + capsule de valeur.
	var gpu_box := CombatUi.backing(Vector4(8, 3, 8, 3))
	gpu_box.custom_minimum_size = Vector2(152, 44)
	var gpu_col := VBoxContainer.new()
	gpu_col.add_theme_constant_override("separation", 2)
	var gpu_head := HBoxContainer.new()
	gpu_head.add_theme_constant_override("separation", 5)
	gpu_head.add_child(CombatUi.icon("icon_gpu", Vector2(18, 14)))
	gpu_head.add_child(_hud_overline("GPU", UiTheme.resource_color("gpu")))
	gpu_head.add_child(UiTheme.spacer())
	gpu_head.add_child(_hud_label("+%d/tour" % combat.current_income("gpu"), 9, UiTheme.TEXT_MUTED))
	gpu_col.add_child(gpu_head)
	var gpu_value := HBoxContainer.new()
	gpu_value.add_theme_constant_override("separation", 6)
	var gpu_now := int(combat.resources.get("gpu", 0))
	gpu_value.add_child(_battery(gpu_now, CombatState.GPU_CAP))
	gpu_value.add_child(CombatUi.pill("pill_gpu", "%d/%d" % [gpu_now, CombatState.GPU_CAP], Vector2(52, 24), 11))
	gpu_col.add_child(gpu_value)
	gpu_box.add_child(gpu_col)
	gpu_box.tooltip_text = "Revenu actuel : %d GPU par tour (3, puis 4 au tour 4, 5 au tour 7). La batterie garde le GPU non dépensé, plafond %d." % [combat.current_income("gpu"), CombatState.GPU_CAP]
	_hud_gpu = gpu_box
	row.add_child(gpu_box)

	# NPU et CPU : icône + nombre, sans capsule redondante.
	var npu_group := HBoxContainer.new()
	npu_group.custom_minimum_size = Vector2(84, 44)
	npu_group.add_theme_constant_override("separation", 6)
	npu_group.add_child(CombatUi.icon("icon_npu", Vector2(20, 18)))
	var npu_col := VBoxContainer.new()
	npu_col.add_theme_constant_override("separation", 0)
	npu_col.add_child(_hud_overline("NPU", UiTheme.resource_color("npu")))
	npu_col.add_child(_hud_number(str(int(combat.resources.get("npu", 0))), 15, UiTheme.resource_color("npu")))
	npu_col.add_child(_hud_label("+%d/tour" % combat.current_income("npu"), 8, UiTheme.TEXT_MUTED))
	npu_group.add_child(npu_col)
	npu_group.tooltip_text = "Revenu actuel : %d NPU par tour (1, 2, 3...). Ne se reporte pas." % combat.current_income("npu")
	_hud_npu = npu_group
	row.add_child(npu_group)

	var cpu_group := HBoxContainer.new()
	cpu_group.custom_minimum_size = Vector2(112, 44)
	cpu_group.add_theme_constant_override("separation", 6)
	cpu_group.add_child(CombatUi.icon("icon_cpu", Vector2(20, 18)))
	var cpu_col := VBoxContainer.new()
	cpu_col.add_theme_constant_override("separation", 0)
	var cpu_head := HBoxContainer.new()
	cpu_head.add_theme_constant_override("separation", 5)
	cpu_head.add_child(_hud_overline("CPU", UiTheme.resource_color("cpu")))
	cpu_head.add_child(_hud_label("joker", 9, UiTheme.TEXT_MUTED))
	cpu_col.add_child(cpu_head)
	cpu_col.add_child(_hud_number(str(int(combat.resources.get("cpu", 0))), 15, UiTheme.resource_color("cpu")))
	cpu_col.add_child(_hud_label("+%d/tour" % combat.current_income("cpu"), 8, UiTheme.TEXT_MUTED))
	cpu_group.add_child(cpu_col)
	cpu_group.tooltip_text = "Revenu actuel : %d CPU par tour (1, 2, 3...). Joker : paie n'importe quelle carte, 1 pour 1. Les cartes CPU ne se paient qu'en CPU." % combat.current_income("cpu")
	_hud_cpu = cpu_group
	row.add_child(cpu_group)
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
	top.add_child(_turn_medallion(24))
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
	var passive_color := UiTheme.TEXT_MUTED
	var passive_weight := "medium"
	if not combat.last_archetype.is_empty():
		passive = "DÉCLENCHÉ · %s" % combat.last_archetype
		passive_color = UiTheme.AMBER
		passive_weight = "bold"
	var sub := _hud_label(passive, 9, passive_color, passive_weight)
	sub.clip_text = true
	sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	sub.tooltip_text = CombatState.family_passive(combat.family)
	column.add_child(sub)
	bar.tooltip_text = CombatState.family_passive(combat.family)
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
func _turn_medallion(diameter: float) -> Control:
	var medal := Control.new()
	medal.custom_minimum_size = Vector2(diameter, diameter)
	medal.size = Vector2(diameter, diameter)
	medal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var art := TextureRect.new()
	art.texture = CombatUi.tex("btn_end_turn_round")
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	medal.add_child(art)
	var value := UiTheme.number(str(combat.turn), maxi(9, int(diameter * 0.46)), Color("fff6e6"))
	value.add_theme_color_override("font_outline_color", Color(0.13, 0.07, 0.02, 0.95))
	value.add_theme_constant_override("outline_size", 3)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	value.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	value.mouse_filter = Control.MOUSE_FILTER_IGNORE
	medal.add_child(value)
	return medal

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
	root.custom_minimum_size = ENEMY_PANEL_RECT.size
	root.mouse_filter = Control.MOUSE_FILTER_PASS

	# Full restored header: main plate + intention sub-band at y 0.766-0.984.
	var bg := TextureRect.new()
	bg.texture = CombatUi.atlas("enemy_header", ENEMY_HEADER_CROP)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bg)

	var portrait := PanelContainer.new()
	portrait.name = "EnemyPortrait"
	_place(portrait, Rect2(38, 18, 64, 64))
	portrait.clip_contents = true
	var portrait_style := UiTheme.panel_style(UiTheme.BG_2, Color(0.72, 0.56, 0.30, 0.8), 2, 7)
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
	root.add_child(portrait)

	var ratio := float(combat.enemy["hp"]) / float(max(1, int(combat.enemy["max_hp"])))
	var hp_color := UiTheme.GREEN if ratio > 0.6 else (UiTheme.AMBER if ratio > 0.3 else UiTheme.RED)
	var tier := str(enemy_data.get("tier", "normal")).to_lower()

	# Name + HP on a dark plate in the middle of the header.
	var info_box := CombatUi.backing(Vector4(9, 4, 9, 4))
	_place(info_box, Rect2(206, 10, 566, 58))
	root.add_child(info_box)
	var info := VBoxContainer.new()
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
		name_row.add_child(CombatUi.shield(int(combat.enemy.get("shield", 0))))
	info.add_child(name_row)

	var hp_row := HBoxContainer.new()
	hp_row.add_theme_constant_override("separation", 7)
	hp_row.add_child(CombatUi.hp(int(combat.enemy["hp"]), int(combat.enemy["max_hp"]), "hp_fill_red", Vector2(230, 16)))
	hp_row.add_child(_hud_overline("PV", UiTheme.TEXT_MUTED))
	hp_row.add_child(UiTheme.spacer())
	if _selected_model != null and _pending_needs_enemy():
		hp_row.add_child(_compact_button("CIBLER L'OPÉRATEUR", _on_target_operator))
	info.add_child(hp_row)

	# Complete intention, on its own dark strip inside the sub-band.
	var intent_box := CombatUi.backing(Vector4(7, 2, 7, 2), 4)
	_place(intent_box, Rect2(206, 72, 614, 24))
	root.add_child(intent_box)
	var intent_row := HBoxContainer.new()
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
func _build_enemy_card_panel() -> Control:
	var intent: Dictionary = combat.enemy_intent
	var kind := str(intent.get("kind", ""))
	var color := _kind_color(kind)
	var frame := CombatUi.panel("panel_tooltip", Vector4(28, 24, 28, 24), Vector4(6, 6, 6, 6))
	frame.tooltip_text = "%s — %s" % [str(intent.get("name", "?")), str(intent.get("text", ""))]
	var backing := CombatUi.backing(Vector4(7, 5, 7, 5))
	frame.add_child(backing)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 3)
	backing.add_child(column)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(UiTheme.overline("Carte adverse", UiTheme.AMBER))
	head.add_child(UiTheme.spacer())
	var word := UiTheme.label(_kind_word(kind), 9, color, "bold")
	word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(word)
	column.add_child(head)

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 7)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_intent_medallion(kind, 26))
	var texts := VBoxContainer.new()
	texts.add_theme_constant_override("separation", 1)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var action_name := UiTheme.title(str(intent.get("name", "?")), 13, color)
	action_name.clip_text = true
	action_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	texts.add_child(action_name)
	var action_text := UiTheme.label(str(intent.get("text", "")), 9, UiTheme.TEXT_DIM)
	action_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	action_text.custom_minimum_size = Vector2(0, 26)
	action_text.max_lines_visible = 2
	texts.add_child(action_text)
	body.add_child(texts)
	column.add_child(body)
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

func _empty_slot(enemy_side: bool) -> Control:
	var slot := SlotView.new()
	slot.setup("slot_enemy" if enemy_side else "slot_neutral", "slot_active")
	slot.custom_minimum_size = BOARD_CARD
	return slot

# --- Interaction -----------------------------------------------------------

func _on_card_pressed(inst: CardInstance, source_view: Control) -> void:
	if combat.ended or _busy:
		return
	if _targeting_card != null:
		if _targeting_card == inst:
			_cancel_targeting()
			return
		_targeting_card = null
		if not combat.can_play(inst):
			_refuse_card(inst)
			_rebuild()
			return
	if not combat.can_play(inst):
		_refuse_card(inst)
		return
	# Tactics that need a target enter a dedicated selection step; the card
	# stays in hand and nothing is paid until a valid target is clicked.
	var scope := combat.target_scope_for(inst) if inst.is_tactic() else ""
	if not scope.is_empty() and _scope_has_targets(scope):
		_begin_targeting(inst, scope)
		return
	var from_rect := Rect2(source_view.global_position, source_view.size)
	var target = null
	if inst.is_upgrade():
		target = _selected_model if _selected_model != null else (combat.board[0] if not combat.board.is_empty() else null)
	var target_rect := _board_center_rect()
	if inst.is_tactic():
		target_rect = _enemy_area_rect()
	# Capture the upgraded Model's position before the rebuild clears its view.
	var upgrade_rect := Rect2()
	if target != null:
		upgrade_rect = _model_rect(target)
	_finish_card_play(inst, target, from_rect, target_rect, upgrade_rect)

func _finish_card_play(inst: CardInstance, target, from_rect: Rect2, target_rect: Rect2, upgrade_rect: Rect2) -> void:
	# The view rebuilds manually below; do not let the changed signal queue a
	# second rebuild that would erase the VFX spawned right after it.
	_targeting_card = null
	_suppress_changed = true
	var played: bool = combat.play_card(inst, target)
	_suppress_changed = false
	if not played:
		_rebuild()
		return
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
	_targeting_card = inst
	_selected_model = null
	_hide_card_preview()
	_rebuild()

func _cancel_targeting() -> void:
	if _targeting_card == null:
		return
	_targeting_card = null
	_selected_model = null
	_rebuild()
	_toast("Ciblage annulé.", UiTheme.TEXT_MUTED)

func _scope_has_targets(scope: String) -> bool:
	match scope:
		"enemy_model": return not combat.enemy_board.is_empty()
		"enemy_model_or_operator": return true
		"any_model": return not combat.enemy_board.is_empty() or not combat.board.is_empty()
		"friendly_model": return not combat.board.is_empty()
	return false

func _scope_accepts_model(enemy_side: bool) -> bool:
	if _targeting_card == null:
		return false
	match combat.target_scope_for(_targeting_card):
		"enemy_model", "enemy_model_or_operator": return enemy_side
		"any_model": return true
		"friendly_model": return not enemy_side
	return false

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
	_suppress_changed = true
	combat.attack_with(attacker, "operator")
	_suppress_changed = false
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
	_suppress_changed = true
	combat.attack_with(attacker, "model", index)
	_suppress_changed = false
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
	combat.apply_end_of_turn_passives()
	_rebuild()
	# Let the player see the granted shield before the enemy action lands.
	if combat.player_shield > shield_before and not combat.ended:
		await _wait(0.45)
	if not is_inside_tree():
		return
	combat.enemy_begin()
	_rebuild()
	var guard := 0
	while not combat.ended and guard < 12:
		guard += 1
		var player_guard = combat._player_guard()
		var guard_rect := Rect2()
		if player_guard != null:
			guard_rect = _model_rect(player_guard)
		var acted: bool = combat.enemy_attack_next()
		if not acted:
			break
		var hit: Dictionary = combat.last_hit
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
		_suppress_changed = true
		var acted: bool = combat.attack_with(model, target_kind, target_index)
		_suppress_changed = false
		if not acted:
			continue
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
	var resource := inst.cost_resource()
	var available := int(combat.resources.get(resource, 0))
	if resource != "cpu":
		available += int(combat.resources.get("cpu", 0))
	var missing := maxi(0, inst.cost_amount() - available)
	if missing <= 0:
		_toast("Carte non jouable pour le moment.", UiTheme.AMBER)
		return
	var resource_name := UiTheme.resource_name(resource)
	_toast("%s insuffisant : il te manque %d." % [resource_name, missing], UiTheme.RED)
	var target: Control = null
	match resource:
		"gpu": target = _hud_gpu
		"npu": target = _hud_npu
		"cpu": target = _hud_cpu
	_shake_control(target, 4.0)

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
	scrim.position = Vector2(20, 150)
	scrim.size = Vector2(1240, 308)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scrim.modulate.a = 0.0
	_fx.add_child(scrim)

	var card := PanelContainer.new()
	card.position = Vector2(640 - 180, 216)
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
	var close := UiTheme.ghost_button("FERMER", 11)
	close.pressed.connect(shade.queue_free)
	head.add_child(close)
	column.add_child(head)
	column.add_child(UiTheme.divider(Color(0.72, 0.56, 0.30, 0.40)))

	var body := VBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 4)
	column.add_child(body)

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 6)
	var prev := CombatUi.texture_button("btn_arrow_left", "btn_arrow_left", Vector2(34, 34), "Page précédente")
	var next := CombatUi.texture_button("btn_arrow_right", "btn_arrow_right", Vector2(34, 34), "Page suivante")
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
		return "Tes Modèles qui n'ont pas attaqué frappent automatiquement ; sans défenseur, ils touchent l'adversaire."
	if _busy:
		return "À toi de jouer."
	if _targeting_card != null:
		match combat.target_scope_for(_targeting_card):
			"enemy_model":
				return "CHOISIS UNE CIBLE · %s : un Modèle adverse. Clic droit ou Échap pour annuler." % _targeting_card.name()
			"enemy_model_or_operator":
				return "CHOISIS UNE CIBLE · %s : un Modèle adverse ou l'opérateur. Clic droit ou Échap pour annuler." % _targeting_card.name()
			"any_model":
				return "CHOISIS UNE CIBLE · %s : n'importe quel Modèle. Clic droit ou Échap pour annuler." % _targeting_card.name()
			"friendly_model":
				return "CHOISIS UNE CIBLE · %s : un de tes Modèles. Clic droit ou Échap pour annuler." % _targeting_card.name()
		return "CHOISIS UNE CIBLE · Clic droit ou Échap pour annuler."
	if _selected_model != null:
		if not combat.enemy_guards().is_empty():
			return "Un Modèle adverse a Garde : attaque-le d'abord."
		return "Clique un Modèle adverse, ou « attaquer l'opérateur »."
	for inst in combat.hand:
		if combat.can_play(inst):
			return "Clique une carte de ta main. Le GPU monte avec les tours ; le CPU dépanne en joker."
	for model in combat.board:
		if model.can_attack and model.attack > 0:
			return "Tes Modèles peuvent attaquer : clique-en un. Ceux qui n'ont pas attaqué frappent automatiquement en fin de tour."
	return "FIN DU TOUR : les Modèles non utilisés frappent automatiquement ; sans défenseur, ils touchent l'adversaire."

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
	return Rect2(640 - 50, 378 - 40, 100, 80)

func _enemy_area_rect() -> Rect2:
	return Rect2(640 - 50, 218 - 40, 100, 80)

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
	_fx_float("-%d" % damage, Vector2(86, 42), UiTheme.RED, 26)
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
	if _enemy_card_panel != null and _enemy_card_panel.is_inside_tree():
		result["enemy_card"] = Rect2(_enemy_card_panel.global_position, _enemy_card_panel.size)
	return result

# --- Card preview ----------------------------------------------------------

func _show_card_preview(inst: CardInstance, source: CardView) -> void:
	_hide_card_preview()
	if source == null or not is_instance_valid(source):
		return
	var preview := CardView.new()
	preview.setup(inst, { "size": PREVIEW_RECT.size, "full": true, "interactive": false })
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview.position = PREVIEW_RECT.position
	preview.z_index = 600
	add_child(preview)
	preview.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(preview, "modulate:a", 1.0, 0.10)
	_preview = preview

func _hide_card_preview() -> void:
	if _preview != null and is_instance_valid(_preview):
		_preview.queue_free()
	_preview = null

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
