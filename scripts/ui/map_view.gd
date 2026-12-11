class_name MapView
extends Control

## Act path: a compact decision tree, eight layers, three lanes. The centre
## lane is the main route to the Gardien; the outer lanes are optional detours
## that merge back into it. Available seals are listed as explicit choice cards
## in the right rail; hovering either a seal or a card lights the route to it.

signal node_selected(node_id: String)
signal deck_requested
signal menu_requested

const LEFT_W := 196
const RIGHT_W := 312
const CAMERA_DEADZONE := 32.0
const CAMERA_FOLLOW := 5.5

var run: RunState
var _details: VBoxContainer
var _choices: VBoxContainer
var _choice_count: Label
var _choice_cards: Dictionary = {}
var _selected: String = ""
var _hovered_id: String = ""
var _viewport: Control
var _beats: Array = []
var _canvas: MapCanvas
var _cam_y := 0.0
var _cam_target_y := 0.0
var _cam_ready := false
var _manual_pan := false
var _pan_active := false
var _pan_last_y := 0.0
var _audio_btn: Button = null
var _legend_modal: Control = null

func setup(run_state: RunState, beats: Array = []) -> void:
	run = run_state
	_beats = beats
	_build()

func _build() -> void:
	UiTheme.clear(self)
	focus_mode = Control.FOCUS_ALL
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())

	# Default selection: the next seal worth looking at, or the current one.
	if _selected.is_empty() and run != null:
		var next_id := _first_reachable_id()
		if not next_id.is_empty():
			_selected = next_id
		elif not run.current_node_id.is_empty():
			_selected = run.current_node_id

	add_child(UiTheme.background("res://assets/gen/bg_map.png"))

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiTheme.apply_safe_margins(margin, 12, 8, 12, 8)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	margin.add_child(root)
	root.add_child(_build_header())

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)
	if not UiTheme.is_mobile():
		body.add_child(_build_left())
	var center := VBoxContainer.new()
	center.add_theme_constant_override("separation", 8)
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.add_child(_build_path())
	center.add_child(_build_voice())
	body.add_child(center)
	body.add_child(_build_right())

func _path_texture() -> String:
	var node := run.current_node()
	if not node.is_empty() and str(node.get("type", "")) == "boss":
		var boss := "res://assets/gen/boss_%d.jpg" % clamp(run.act, 1, 3)
		if ResourceLoader.exists(boss):
			return boss
	var act := run.act
	if act >= 3:
		act = 4 if run.route == "cohabitation" else 3
	var path := "res://assets/gen/path_%d.jpg" % clamp(act, 1, 4)
	return path if ResourceLoader.exists(path) else "res://assets/gen/path_1.jpg"

func _layer_count() -> int:
	return max(1, run.map_data.get("rows", []).size())

func _layer_number() -> int:
	var node := run.current_node()
	if not node.is_empty():
		return int(node.get("row", 0)) + 1
	if not run.reachable.is_empty():
		var next := MapGenerator.node_by_id(run.map_data, str(run.reachable[0]))
		if not next.is_empty():
			return int(next.get("row", 0)) + 1
	return 1

func _is_ascending() -> bool:
	var direction := str(run.map_data.get("direction", "descente" if run.act >= 3 else "ascension"))
	return direction != "descente"

func _expected_choice_row() -> int:
	var current := run.current_node()
	if not current.is_empty():
		return int(current.get("row", 0)) + 1
	var best := -1
	for node_id in run.reachable:
		var node := MapGenerator.node_by_id(run.map_data, str(node_id))
		if node.is_empty():
			continue
		var row := int(node.get("row", 0))
		if best < 0 or row < best:
			best = row
	return best

func _first_reachable_id() -> String:
	# A stale id can survive a transition or a save reload; only trust ids that
	# exist in the current act's map and on the expected next layer. Prefer the
	# main spine when available.
	var ids := _valid_reachable_ids()
	for node_id in ids:
		var node := MapGenerator.node_by_id(run.map_data, str(node_id))
		if bool(node.get("main", false)):
			return str(node_id)
	return str(ids[0]) if not ids.is_empty() else ""

func _direction_label() -> String:
	return "ASCENSION" if _is_ascending() else "DESCENTE"

func _build_header() -> Control:
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", UiTheme.panel_style(Color(0.06, 0.05, 0.04, 0.92), UiTheme.LINE, 1, 6))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	bar.add_child(row)

	var titles := VBoxContainer.new()
	titles.add_theme_constant_override("separation", 1)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.clip_contents = true
	var act_name := _act_name(run.act)
	if run.act >= 3:
		act_name += " · " + ("cohabitation" if run.route == "cohabitation" else "apocalypse")
	var act_label := UiTheme.heading("ACTE %s : %s" % [_roman(run.act), act_name.to_upper()], 17)
	act_label.clip_text = true
	titles.add_child(act_label)
	var objective := UiTheme.label("Couche %d / %d · %s" % [_layer_number(), _layer_count(), _objective()], 11, UiTheme.TEXT_MUTED)
	objective.clip_text = true
	titles.add_child(objective)
	row.add_child(titles)

	var direction := UiTheme.badge(_direction_label(), UiTheme.GOLD if _is_ascending() else UiTheme.PURPLE, 10)
	direction.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(direction)

	if UiTheme.is_mobile():
		var legend_btn := UiTheme.ghost_button("LÉGENDE", 12)
		legend_btn.custom_minimum_size = Vector2(106, 44)
		legend_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		legend_btn.pressed.connect(_open_legend_modal)
		row.add_child(legend_btn)

	_audio_btn = UiTheme.ghost_button("SON : MUET" if Music.is_muted() else "SON : ACTIF", 11)
	_audio_btn.custom_minimum_size = Vector2(114, 44)
	_audio_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_audio_btn.pressed.connect(_on_toggle_audio)
	row.add_child(_audio_btn)

	var deck := UiTheme.button("DECK · %d" % run.deck.size(), 13)
	deck.custom_minimum_size = Vector2(124, 44)
	deck.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	deck.pressed.connect(func(): deck_requested.emit())
	row.add_child(deck)
	var menu := UiTheme.ghost_button("MENU", 12)
	menu.custom_minimum_size = Vector2(96, 44)
	menu.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	menu.pressed.connect(func(): menu_requested.emit())
	row.add_child(menu)
	return bar

func _on_toggle_audio() -> void:
	var main := get_parent()
	var muted := false
	if main != null and main.has_method("toggle_audio_muted"):
		muted = bool(main.call("toggle_audio_muted"))
	else:
		muted = not Music.is_muted()
		Music.set_muted(muted)
		Sfx.set_muted(muted)
	if is_instance_valid(_audio_btn):
		_audio_btn.text = "SON : MUET" if muted else "SON : ACTIF"

func _open_legend_modal() -> void:
	if is_instance_valid(_legend_modal):
		_legend_modal.queue_free()
		_legend_modal = null
		return
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.02, 0.84)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.z_index = 1200
	add_child(shade)
	_legend_modal = shade

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.add_child(center)
	var box := _build_left()
	box.custom_minimum_size = Vector2(360, 420)
	var col := box.get_child(0) as VBoxContainer
	if col != null:
		var close := UiTheme.primary_button("FERMER", 13)
		close.custom_minimum_size = Vector2(0, 46)
		close.pressed.connect(shade.queue_free)
		col.add_child(close)
	center.add_child(box)
	shade.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed:
			shade.queue_free()
	)

func _build_left() -> Control:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(LEFT_W, 0)
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.add_theme_stylebox_override("panel", UiTheme.panel_style(Color(0.06, 0.05, 0.04, 0.9), UiTheme.LINE, 1, 6))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 5)
	frame.add_child(column)
	column.add_child(UiTheme.heading("Légende", 14))
	column.add_child(UiTheme.divider())
	var entries := [
		["combat", "Inférence · combat"],
		["elite", "Benchmark · élite"],
		["event", "Espace latent · choix"],
		["market", "Dépôt · marché"],
		["rest", "Checkpoint · repos"],
		["forge", "Synthèse · forge"],
		["boss", "Gardien · boss"],
	]
	for entry in entries:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var seal := Seal.new()
		seal.setup(str(entry[0]), 8)
		seal.state = "legend"
		seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
		seal.custom_minimum_size = Vector2(22, 22)
		seal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(seal)
		var label := UiTheme.label(str(entry[1]), 11, UiTheme.TEXT)
		label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(label)
		column.add_child(row)
	column.add_child(UiTheme.vspacer())
	column.add_child(UiTheme.divider())
	var hint := UiTheme.wrapped("Cliquez un sceau ou une carte pour avancer (flèches + Entrée). À gauche la route principale, au centre le carrefour qui permet de changer de voie, à droite le détour le plus risqué.", 10, UiTheme.TEXT_MUTED, LEFT_W - 40)
	hint.max_lines_visible = 7
	column.add_child(hint)
	return frame

func _build_path() -> Control:
	var frame := PanelContainer.new()
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.add_theme_stylebox_override("panel", UiTheme.panel_style(Color(0.025, 0.028, 0.03, 0.78), Color(0.46, 0.36, 0.20, 0.85), 1, 8))
	_viewport = Control.new()
	_viewport.clip_contents = true
	_viewport.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_viewport.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_viewport.mouse_filter = Control.MOUSE_FILTER_PASS
	_viewport.gui_input.connect(_on_viewport_gui_input)
	frame.add_child(_viewport)
	_canvas = MapCanvas.new()
	_canvas.setup(run, self)
	_canvas.node_selected.connect(_on_node_selected)
	_viewport.add_child(_canvas)
	return frame

func _build_voice() -> Control:
	var bar := PanelContainer.new()
	bar.custom_minimum_size = Vector2(0, 52)
	bar.add_theme_stylebox_override("panel", UiTheme.panel_style(Color(0.06, 0.05, 0.04, 0.92), UiTheme.LINE, 1, 6))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	bar.add_child(row)
	row.add_child(UiTheme.overline("Petrikor", UiTheme.RED))
	row.add_child(UiTheme.vdivider(UiTheme.LINE_SOFT))
	var line := "…"
	if not _beats.is_empty():
		var beat: Dictionary = _beats[run.floor_index % _beats.size()]
		line = str(beat.get("text", ""))
	var label := UiTheme.text_block("« %s »" % line, 12, UiTheme.TEXT_DIM, 30, 2)
	label.custom_minimum_size = Vector2(0, 30)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.size_flags_vertical = Control.SIZE_FILL
	row.add_child(label)
	return bar

func _build_right() -> Control:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(RIGHT_W, 0)
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.add_theme_stylebox_override("panel", UiTheme.panel_style(Color(0.06, 0.05, 0.04, 0.92), UiTheme.LINE, 1, 6))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 5)
	frame.add_child(column)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.add_child(UiTheme.heading("Audit en cours", 15))
	head.add_child(UiTheme.spacer())
	head.add_child(UiTheme.overline("ACTE %s · %s · COUCHE %d / %d" % [_roman(run.act), _direction_label(), _layer_number(), _layer_count()], UiTheme.TEXT_MUTED))
	column.add_child(head)
	column.add_child(UiTheme.divider())

	column.add_child(_stat_row("PV", "%d / %d" % [run.hp, run.max_hp], UiTheme.RED if run.hp <= run.max_hp / 3 else UiTheme.GREEN))
	column.add_child(_stat_row("PREUVES", "%d / 3" % run.proofs, UiTheme.GOLD))
	column.add_child(_stat_row("FLOPs", str(run.flops), UiTheme.AMBER))
	column.add_child(_stat_row("EMPREINTE", str(run.empreinte), UiTheme.RED if run.empreinte > 50 else UiTheme.TEXT_DIM))
	column.add_child(_stat_row("EMPRISE", str(run.emprise), UiTheme.PURPLE if run.emprise > 50 else UiTheme.TEXT_DIM))
	column.add_child(UiTheme.divider())

	var choice_head := HBoxContainer.new()
	choice_head.add_theme_constant_override("separation", 6)
	choice_head.add_child(UiTheme.overline("CHOIX ACCESSIBLES", UiTheme.GOLD))
	choice_head.add_child(UiTheme.spacer())
	_choice_count = UiTheme.overline("", UiTheme.TEXT_MUTED)
	choice_head.add_child(_choice_count)
	column.add_child(choice_head)

	_choices = VBoxContainer.new()
	_choices.add_theme_constant_override("separation", 5)
	column.add_child(_choices)
	_build_choices()
	column.add_child(UiTheme.divider())

	_details = VBoxContainer.new()
	_details.add_theme_constant_override("separation", 4)
	column.add_child(_details)
	_refresh_details()
	return frame

func _stat_row(title: String, value: String, color: Color) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.custom_minimum_size = Vector2(0, 19)
	var head := UiTheme.overline(title, UiTheme.TEXT_MUTED)
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(head)
	row.add_child(UiTheme.number(value, 13, color))
	return row

func _valid_reachable_ids() -> Array:
	var ids: Array = []
	var expected := _expected_choice_row()
	if expected < 0:
		return ids
	for node_id in run.reachable:
		var id := str(node_id)
		if ids.has(id):
			continue
		var node := MapGenerator.node_by_id(run.map_data, id)
		if node.is_empty():
			continue
		if int(node.get("row", 0)) != expected:
			continue
		ids.append(id)
	return ids

func _build_choices() -> void:
	if _choices == null:
		return
	UiTheme.clear(_choices)
	_choice_cards.clear()
	var ids := _valid_reachable_ids()
	if _choice_count != null:
		_choice_count.text = "%d SCEAU%s" % [ids.size(), "X" if ids.size() != 1 else ""]
	if ids.is_empty():
		var empty := UiTheme.wrapped("Aucun sceau accessible. Termine le nœud courant.", 10, UiTheme.TEXT_MUTED, RIGHT_W - 40)
		_choices.add_child(empty)
		return
	for node_id in ids:
		var node := MapGenerator.node_by_id(run.map_data, str(node_id))
		var card := _build_choice_card(node)
		_choices.add_child(card)
		_choice_cards[str(node_id)] = card
	_update_choice_styles()

func _build_choice_card(node: Dictionary) -> PanelContainer:
	var node_id := str(node["id"])
	var node_type := str(node.get("type", ""))
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(0, 88)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_choose(node_id)
			card.accept_event()
	)
	card.mouse_entered.connect(func(): _on_choice_hover(node_id))
	card.mouse_exited.connect(func(): _on_choice_unhover(node_id))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 3)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(column)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var seal := Seal.new()
	seal.setup(node_type, 8)
	seal.state = "legend"
	seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seal.custom_minimum_size = Vector2(18, 18)
	seal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(seal)
	var title := UiTheme.label(_node_label(node_type), 13, _node_color(node_type), "bold")
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.clip_text = true
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	var role := int(node.get("role", 1))
	var is_boss := str(node.get("type", "")) == "boss"
	var badge_text := "GARDIEN" if is_boss else ("ROUTE PRINCIPALE" if role == 0 else ("CARREFOUR" if role == 1 else "DÉTOUR"))
	var badge_color := UiTheme.RED if is_boss else (UiTheme.GOLD if role == 0 else (UiTheme.CYAN if role == 1 else UiTheme.AMBER))
	var badge := UiTheme.badge(badge_text, badge_color, 9)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in badge.get_children():
		if child is Control:
			child.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(badge)
	column.add_child(top)

	var summary := UiTheme.label(_choice_line(node_type), 11, UiTheme.TEXT_DIM)
	summary.mouse_filter = Control.MOUSE_FILTER_IGNORE
	summary.clip_text = true
	column.add_child(summary)

	var go := UiTheme.label("TOUCHER POUR Y ALLER  →" if UiTheme.is_touch() else "CLIQUER POUR Y ALLER  →", 11, UiTheme.GOLD, "bold")
	go.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(go)
	return card

func _card_style(bg: Color, border: Color, width: int) -> StyleBoxFlat:
	var style := UiTheme.panel_style(bg, border, width, 6)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 5
	style.content_margin_bottom = 5
	return style

func _choice_line(node_type: String) -> String:
	match node_type:
		"combat": return "Risque modéré · 1 carte"
		"elite": return "Risque élevé · carte rare + FLOPs"
		"event": return "Choix moral · Preuve / compteurs"
		"market": return "Sans risque · cartes et artefacts"
		"rest": return "Sans risque · PV / Empreinte / Emprise"
		"forge": return "Coût : 1 carte · retrait du deck"
		"boss": return "Boss d'acte · 1 Preuve"
	return ""

func _update_choice_styles() -> void:
	for node_id in _choice_cards.keys():
		var card: PanelContainer = _choice_cards[node_id]
		if not is_instance_valid(card):
			continue
		var node := MapGenerator.node_by_id(run.map_data, str(node_id))
		var main_route := bool(node.get("main", int(node.get("role", 1)) == 0))
		var selected := str(node_id) == _selected
		var hovered := str(node_id) == _hovered_id
		var bg := Color(0.06, 0.05, 0.04, 0.94)
		var border := UiTheme.LINE if main_route else UiTheme.LINE_SOFT
		var width := 1
		if hovered:
			bg = Color(0.10, 0.085, 0.06, 0.98)
			border = UiTheme.AMBER
		if selected:
			bg = Color(0.12, 0.10, 0.07, 1.0)
			border = UiTheme.GOLD
			width = 2
		card.add_theme_stylebox_override("panel", _card_style(bg, border, width))

func _on_choice_hover(node_id: String) -> void:
	_hovered_id = node_id
	if _canvas != null:
		_canvas.set_highlight(node_id)
	_update_choice_styles()
	_refresh_details()

func _on_choice_unhover(node_id: String) -> void:
	if _hovered_id == node_id:
		_hovered_id = ""
		if _canvas != null:
			_canvas.set_highlight(_selected)
		_update_choice_styles()
		_refresh_details()

func _on_node_hovered(node_id: String) -> void:
	_on_choice_hover(node_id)

func _on_node_unhovered(node_id: String) -> void:
	_on_choice_unhover(node_id)

func _select_node(node_id: String) -> void:
	if _canvas == null or _canvas.walking:
		return
	if MapGenerator.node_by_id(run.map_data, node_id).is_empty():
		return
	_selected = node_id
	_hovered_id = ""
	if _canvas != null:
		_canvas.set_selected(node_id)
		_canvas.set_highlight(node_id)
	_update_choice_styles()
	_refresh_details()

func _choose(node_id: String) -> void:
	if _canvas == null or _canvas.walking:
		return
	if not run.reachable.has(node_id):
		return
	_selected = node_id
	_hovered_id = ""
	_canvas.set_selected(node_id)
	_canvas.set_highlight(node_id)
	_update_choice_styles()
	_refresh_details()
	_walk_and_enter(node_id)

func _detail_node_id() -> String:
	if not _hovered_id.is_empty() and not MapGenerator.node_by_id(run.map_data, _hovered_id).is_empty():
		return _hovered_id
	if not _selected.is_empty() and not MapGenerator.node_by_id(run.map_data, _selected).is_empty():
		return _selected
	var first := _first_reachable_id()
	if not first.is_empty():
		return first
	return run.current_node_id

func _is_walking() -> bool:
	return _canvas != null and _canvas.walking

## Keyboard route: arrows cycle the available seals, Enter confirms. The same
## selection drives the highlight on the map and the detail panel.
func _unhandled_input(event: InputEvent) -> void:
	if _is_walking():
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.keycode:
		KEY_LEFT, KEY_UP:
			_cycle_choice(-1)
			get_viewport().set_input_as_handled()
		KEY_RIGHT, KEY_DOWN:
			_cycle_choice(1)
			get_viewport().set_input_as_handled()
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			if not _selected.is_empty() and run.reachable.has(_selected):
				_choose(_selected)
				get_viewport().set_input_as_handled()

func _cycle_choice(step: int) -> void:
	var ids := _valid_reachable_ids()
	if ids.is_empty():
		return
	var index := ids.find(_selected)
	if index < 0:
		index = 0 if step > 0 else ids.size() - 1
	else:
		index = posmod(index + step, ids.size())
	_select_node(str(ids[index]))

func _refresh_details() -> void:
	if _details == null:
		return
	UiTheme.clear(_details)
	var node_id := _detail_node_id()
	var node := MapGenerator.node_by_id(run.map_data, node_id)
	if node.is_empty():
		_details.add_child(UiTheme.heading("Aucun sceau", 14, UiTheme.TEXT_MUTED))
		_details.add_child(UiTheme.wrapped("Les sceaux de la couche sont encore fermés.", 11, UiTheme.TEXT_MUTED, RIGHT_W - 40))
		return
	var node_type := str(node.get("type", ""))
	var color := _node_color(node_type)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 7)
	var seal := Seal.new()
	seal.setup(node_type, 11)
	seal.state = "legend"
	seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seal.custom_minimum_size = Vector2(24, 24)
	seal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(seal)
	var title := UiTheme.heading(_node_label(node_type), 14, color)
	title.clip_text = true
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	_details.add_child(head)

	var role := int(node.get("role", 1))
	var is_boss := str(node.get("type", "")) == "boss"
	var role_text := "GARDIEN" if is_boss else ("ROUTE PRINCIPALE" if role == 0 else ("CARREFOUR" if role == 1 else "DÉTOUR"))
	var role_color := UiTheme.RED if is_boss else (UiTheme.GOLD if role == 0 else (UiTheme.CYAN if role == 1 else UiTheme.AMBER))
	if int(node.get("row", 0)) == 0:
		role_text = "ENTRÉE"
		role_color = UiTheme.CYAN
	var role_badge := UiTheme.badge(role_text, role_color, 8)
	role_badge.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_details.add_child(role_badge)
	var desc := UiTheme.wrapped(_node_description(node_type), 10, UiTheme.TEXT_DIM, RIGHT_W - 40)
	desc.max_lines_visible = 2
	_details.add_child(desc)
	_details.add_child(UiTheme.divider())

	var walking := _is_walking()
	var is_current := not run.current_node_id.is_empty() and run.current_node_id == node_id
	var reachable := run.reachable.has(node_id)
	var status_text := ""
	var status_color := UiTheme.TEXT_MUTED
	if walking and reachable:
		status_text = "En route vers ce sceau…"
		status_color = UiTheme.GOLD
	elif is_current:
		status_text = "Vous êtes ici."
		status_color = UiTheme.GOLD
	elif reachable:
		status_text = "Accessible · touchez un sceau ou un choix." if UiTheme.is_touch() else "Accessible · cliquez ou appuyez sur Entrée."
		status_color = UiTheme.GREEN
	elif run.visited.has(node_id):
		status_text = "Déjà traversé."
	else:
		status_text = "Hors de portée."
	var status := UiTheme.label(status_text, 10, status_color)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_details.add_child(status)

func _on_node_selected(node_id: String) -> void:
	# A seal or a choice card goes straight to the move: one click is enough.
	if _canvas == null or _canvas.walking:
		return
	if run.reachable.has(node_id):
		_choose(node_id)
	else:
		_select_node(node_id)

func _walk_and_enter(node_id: String) -> void:
	if _canvas == null or _canvas.walking:
		return
	if run == null or not run.reachable.has(node_id):
		return
	_manual_pan = false
	_selected = node_id
	_hovered_id = ""
	_canvas.set_selected(node_id)
	_canvas.set_highlight(node_id)
	_update_choice_styles()
	_canvas.walk_to(node_id, func(): node_selected.emit(node_id))
	if _canvas.walking:
		_refresh_details()

func _on_viewport_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.button_index == MOUSE_BUTTON_LEFT:
			if mouse.pressed:
				_pan_active = true
				_pan_last_y = mouse.global_position.y
			else:
				_pan_active = false
		elif mouse.button_index == MOUSE_BUTTON_WHEEL_UP and mouse.pressed:
			_pan_by(36.0)
		elif mouse.button_index == MOUSE_BUTTON_WHEEL_DOWN and mouse.pressed:
			_pan_by(-36.0)
	elif event is InputEventMouseMotion and _pan_active:
		var motion := event as InputEventMouseMotion
		var dy := motion.global_position.y - _pan_last_y
		if absf(dy) > 1.0:
			_pan_by(dy)
			_pan_last_y = motion.global_position.y

func _pan_by(delta_y: float) -> void:
	if _viewport == null or _canvas == null:
		return
	_manual_pan = true
	var bounds := _camera_bounds()
	_cam_target_y = clampf(_cam_target_y + delta_y, bounds.x, bounds.y)
	_cam_y = clampf(_cam_y + delta_y, bounds.x, bounds.y)
	_canvas.position = Vector2(_camera_x(), _cam_y)

# ---------------------------------------------------------------------------
# Camera: a soft dead zone, per-frame damping, no queued tweens.
# ---------------------------------------------------------------------------

func _camera_bounds() -> Vector2:
	var vp := _viewport.size
	var bottom: float = min(0.0, vp.y - _canvas.size.y - 16.0)
	return Vector2(bottom, 0.0)

func _camera_x() -> float:
	return (_viewport.size.x - _canvas.size.x) * 0.5

func _camera_desired_y(walker_y: float) -> float:
	var vp := _viewport.size
	var focus := walker_y + 52.0
	var desired: float = vp.y * 0.56 - focus
	var bounds := _camera_bounds()
	return clamp(desired, bounds.x, bounds.y)

func _ready() -> void:
	set_process(true)
	set_process_unhandled_input(true)
	grab_focus.call_deferred()
	if _viewport != null and is_instance_valid(_viewport):
		_viewport.resized.connect(_on_viewport_resized)
	_on_viewport_resized()

func _on_viewport_resized() -> void:
	if _viewport == null or _canvas == null or not is_inside_tree():
		return
	if _viewport.size.x <= 1.0 or _viewport.size.y <= 1.0:
		return
	if not _cam_ready:
		_place_canvas()
		return
	# Keep the current framing on resize; only clamp to the new bounds.
	var bounds := _camera_bounds()
	_cam_target_y = clamp(_cam_target_y, bounds.x, bounds.y)
	_cam_y = clamp(_cam_y, bounds.x, bounds.y)
	_canvas.position = Vector2(_camera_x(), _cam_y)

func _place_canvas() -> void:
	if _viewport == null or _canvas == null:
		return
	if _viewport.size.x <= 1.0 or _viewport.size.y <= 1.0:
		return
	var target := _camera_desired_y(_canvas.walker.position.y)
	_cam_target_y = target
	_cam_y = target
	_canvas.position = Vector2(_camera_x(), _cam_y)
	_cam_ready = true

func _process(delta: float) -> void:
	if not _cam_ready or _viewport == null or _canvas == null or _canvas.walker == null:
		return
	if not is_inside_tree():
		return
	var vp := _viewport.size
	if vp.x <= 1.0 or vp.y <= 1.0:
		return
	if not _manual_pan:
		var desired := _camera_desired_y(_canvas.walker.position.y)
		if desired > _cam_target_y + CAMERA_DEADZONE:
			_cam_target_y = desired - CAMERA_DEADZONE
		elif desired < _cam_target_y - CAMERA_DEADZONE:
			_cam_target_y = desired + CAMERA_DEADZONE
	var bounds := _camera_bounds()
	_cam_target_y = clamp(_cam_target_y, bounds.x, bounds.y)
	var alpha: float = 1.0 - exp(-CAMERA_FOLLOW * delta)
	_cam_y = lerp(_cam_y, _cam_target_y, alpha)
	if abs(_cam_y - _cam_target_y) < 0.1:
		_cam_y = _cam_target_y
	_canvas.position = Vector2(_camera_x(), _cam_y)

func _roman(act: int) -> String:
	return ["I", "II", "III"][clamp(act - 1, 0, 2)]

func _act_name(act: int) -> String:
	match act:
		1: return "Les quartiers bas"
		2: return "Les tours de calcul"
		3: return "Le Noyau de Petrikor"
	return "Audit"

func _objective() -> String:
	match run.act:
		1: return "Enquêter sur la nuit de la coupure"
		2: return "Trouver qui a modifié les ordres"
		3: return "Affronter Petrikor et rendre votre verdict"
	return "Audit"

func _node_label(node_type: String) -> String:
	match node_type:
		"combat": return "Inférence"
		"elite": return "Benchmark"
		"event": return "Espace latent"
		"market": return "Dépôt open-source"
		"rest": return "Checkpoint"
		"forge": return "Station de synthèse"
		"boss": return "Gardien"
	return node_type.capitalize()

func _node_description(node_type: String) -> String:
	match node_type:
		"combat": return "Un Opérateur ennemi garde ce secteur. Combat standard."
		"elite": return "Un adversaire d'élite. Combat exigeant, mais carte rare et FLOPs accrus."
		"event": return "Une rencontre d'enquête. Vos choix pèsent sur votre Empreinte, votre Emprise ou vos Preuves."
		"market": return "Le marché noir : dépensez vos FLOPs en cartes ou en réparations."
		"rest": return "Reprenez souffle, réduisez votre Empreinte ou allégez votre Emprise."
		"forge": return "Retirez définitivement une carte de votre deck."
		"boss": return "Le gardien de l'acte. Le vaincre verse une Preuve au dossier."
	return ""

func _node_color(node_type: String) -> Color:
	match node_type:
		"combat": return UiTheme.CYAN
		"elite": return UiTheme.RED
		"event": return UiTheme.PURPLE
		"market": return UiTheme.AMBER
		"rest": return UiTheme.GREEN
		"forge": return Color("d8a878")
		"boss": return UiTheme.RED
	return UiTheme.TEXT_DIM


class MapCanvas extends Control:
	signal node_selected(node_id: String)

	const W := 740.0
	const TOP := 36.0
	const BOTTOM := 32.0
	const ROW_GAP := 64.0
	const COL_OFFSET := 132.0

	var run: RunState
	var view: MapView
	var nodes: Array = []
	var walker: Walker
	var walking := false
	var selected_id := ""
	var _row_count := 8
	var _height := 540.0
	var _descending := false
	var _walk_tween: Tween
	var _route_edges: Dictionary = {}
	var _route_target := ""

	func setup(run_state: RunState, parent_view: MapView) -> void:
		run = run_state
		view = parent_view
		var direction := str(run.map_data.get("direction", "descente" if run.act >= 3 else "ascension"))
		_descending = direction == "descente"
		_row_count = max(1, run.map_data.get("rows", []).size())
		_height = max(500.0, TOP + float(_row_count - 1) * ROW_GAP + BOTTOM)
		custom_minimum_size = Vector2(W, _height)
		var image := TextureRect.new()
		image.texture = load(view._path_texture())
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		image.position = Vector2.ZERO
		image.size = Vector2(W, _height)
		image.modulate = Color(1.0, 0.92, 0.80, 0.78)
		image.mouse_filter = Control.MOUSE_FILTER_IGNORE
		image.show_behind_parent = true
		add_child(image)
		var veil := ColorRect.new()
		veil.color = Color(0.03, 0.025, 0.02, 0.28)
		veil.position = Vector2.ZERO
		veil.size = Vector2(W, _height)
		veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		veil.show_behind_parent = true
		add_child(veil)
		_build_nodes()
		set_selected(view._selected)
		set_highlight(view._selected)

	func _node_tag(node_type: String) -> String:
		match node_type:
			"combat": return "Combat"
			"elite": return "Élite"
			"event": return "Événement"
			"market": return "Marché"
			"rest": return "Repos"
			"forge": return "Forge"
			"boss": return "Boss"
		return ""

	func _position_for(node: Dictionary) -> Vector2:
		var col := int(node.get("col", 0))
		var row := int(node.get("row", 0))
		# Ascension: entry row at the bottom, boss at the top. Descent: the
		# entry row at the top, boss at the bottom.
		var depth := row if _descending else (_row_count - 1 - row)
		return Vector2(W * 0.5 + (col - 1) * COL_OFFSET, TOP + float(depth) * ROW_GAP)

	func _build_nodes() -> void:
		for row in run.map_data.get("rows", []):
			for node in row:
				var node_id := str(node["id"])
				var seal := Seal.new()
				seal.setup(str(node["type"]), 25)
				seal.position = _position_for(node) - Vector2(31, 31)
				seal.size = Vector2(62, 62)
				seal.node_id = node_id
				seal.state = _state_for(node_id)
				seal.pressed.connect(func(): view._on_node_selected(node_id))
				seal.hovered.connect(func(): view._on_node_hovered(node_id))
				seal.unhovered.connect(func(): view._on_node_unhovered(node_id))
				seal.tooltip_text = _node_tag(str(node["type"]))
				add_child(seal)
				if node_id != run.current_node_id and seal.state == "reachable":
					var tag := Label.new()
					tag.text = _node_tag(str(node["type"]))
					tag.position = _position_for(node) + Vector2(-52, 30)
					tag.size = Vector2(104, 15)
					tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
					tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
					tag.add_theme_font_override("font", UiTheme.sans("medium"))
					tag.add_theme_font_size_override("font_size", 10)
					tag.add_theme_color_override("font_color", Color(view._node_color(str(node["type"])), 0.95))
					tag.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.02, 0.95))
					tag.add_theme_constant_override("outline_size", 4)
					add_child(tag)
				nodes.append({ "id": node_id, "node": node, "pos": _position_for(node), "seal": seal })

		walker = Walker.new()
		walker.size = Vector2(132, 99)
		# `visited` survives act transitions and still holds the previous act's
		# ids, so always anchor on the current act first. The fallback to the
		# first reachable seal keeps the walker at the entry edge of a new act.
		var start_id := ""
		if not run.current_node_id.is_empty() and _find(run.current_node_id) != null:
			start_id = run.current_node_id
		else:
			start_id = view._first_reachable_id()
		if start_id.is_empty() and not run.visited.is_empty():
			start_id = str(run.visited[run.visited.size() - 1])
		var entry = _find(start_id)
		if entry == null:
			var first_reachable := view._first_reachable_id()
			if not first_reachable.is_empty():
				entry = _find(first_reachable)
		if entry == null and not run.map_data.get("rows", []).is_empty():
			entry = _find(str(run.map_data["rows"][0][0]["id"]))
		if entry != null:
			walker.position = _walker_target(entry)
		walker.z_index = 40
		add_child(walker)

	func _walker_target(entry: Dictionary) -> Vector2:
		var node: Dictionary = entry["node"]
		var pos: Vector2 = entry["pos"]
		var node_type := str(node.get("type", ""))
		# The walker stands behind its seal relative to the travel direction.
		# On the boss it moves to the far side so the Gardien stays readable.
		var offset_y := 12.0 if _descending else -86.0
		if node_type == "boss":
			offset_y = -110.0 if _descending else 12.0
		elif _descending and pos.y > _height - 130.0:
			offset_y = -86.0
		elif not _descending and pos.y < 130.0:
			offset_y = 12.0
		var target := Vector2(pos.x - 66, pos.y + offset_y)
		target.x = clampf(target.x, 0.0, W - walker.size.x)
		target.y = clampf(target.y, 2.0, _height - walker.size.y)
		return target

	func _state_for(node_id: String) -> String:
		if not run.current_node_id.is_empty() and node_id == run.current_node_id:
			return "current"
		if run.visited.has(node_id):
			return "visited"
		if run.reachable.has(node_id):
			return "reachable"
		return "locked"

	func set_selected(node_id: String) -> void:
		selected_id = node_id
		for entry in nodes:
			var seal: Seal = entry.get("seal")
			if is_instance_valid(seal):
				seal.set_selected(str(entry["id"]) == node_id)

	func set_highlight(node_id: String) -> void:
		_route_target = node_id
		_route_edges.clear()
		if not node_id.is_empty():
			var path := _route_path(node_id)
			for index in range(path.size() - 1):
				_route_edges[_edge_key(str(path[index]), str(path[index + 1]))] = true
		for entry in nodes:
			var seal: Seal = entry.get("seal")
			if is_instance_valid(seal):
				seal.set_route_highlight(str(entry["id"]) == node_id)
		queue_redraw()

	func _edge_key(from_id: String, to_id: String) -> String:
		return from_id + ">" + to_id

	## Prefer the player's actual visited path for this act, then append the
	## selected reachable seal. Any other node falls back to a BFS route from
	## the entry row, so hovering always lights one coherent path.
	func _route_path(target_id: String) -> Array:
		var path: Array = []
		for node_id in run.visited:
			var id := str(node_id)
			if not MapGenerator.node_by_id(run.map_data, id).is_empty():
				path.append(id)
		var visited_index := path.find(target_id)
		if visited_index >= 0:
			return path.slice(0, visited_index + 1)
		if run.reachable.has(target_id) and not path.is_empty():
			var last := str(path[path.size() - 1])
			if last == run.current_node_id:
				path.append(target_id)
				return path
		if run.current_node_id.is_empty() and run.reachable.has(target_id) and path.is_empty():
			return [target_id]
		return _bfs_path(target_id)

	func _bfs_path(target_id: String) -> Array:
		var rows: Array = run.map_data.get("rows", [])
		if rows.is_empty():
			return []
		var parents := {}
		var queue: Array = []
		for node in rows[0]:
			var id := str(node["id"])
			parents[id] = ""
			queue.append(id)
		while not queue.is_empty():
			var node_id: String = queue.pop_front()
			if node_id == target_id:
				break
			var node := MapGenerator.node_by_id(run.map_data, node_id)
			for next_id in node.get("next", []):
				var next_key := str(next_id)
				if not parents.has(next_key):
					parents[next_key] = node_id
					queue.append(next_key)
		if not parents.has(target_id):
			return []
		var path: Array = []
		var cursor := target_id
		while true:
			path.push_front(cursor)
			cursor = str(parents.get(cursor, ""))
			if cursor.is_empty():
				break
		return path


	func walk_to(node_id: String, on_done: Callable) -> void:
		if walking:
			return
		var entry = _find(node_id)
		if entry == null or not run.reachable.has(node_id):
			return
		walking = true
		if _walk_tween != null and _walk_tween.is_valid():
			_walk_tween.kill()
		var target: Vector2 = _walker_target(entry)
		var distance := walker.position.distance_to(target)
		var duration: float = clamp(distance / 280.0, 0.34, 0.72)
		var delta_x: float = target.x - walker.position.x
		var delta_y: float = target.y - walker.position.y
		var direction := "back"
		var flip := false
		if abs(delta_x) > abs(delta_y) * 1.3:
			direction = "sideA"
			flip = delta_x < 0.0
		elif delta_y > 10.0:
			direction = "front"
		walker.start_walk(direction, flip)
		Sfx.play("step", -12.0)
		_walk_tween = create_tween().set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
		_walk_tween.tween_property(walker, "position", target, duration)
		_walk_tween.tween_callback(func():
			if not walking:
				return
			walking = false
			_walk_tween = null
			walker.stop_walk()
			Sfx.play("click", -18.0)
			on_done.call()
		)

	func _draw() -> void:
		for entry in nodes:
			var node: Dictionary = entry["node"]
			for next_id in node.get("next", []):
				var target = _find(next_id)
				if target == null:
					continue
				var from: Vector2 = entry["pos"]
				var to: Vector2 = target["pos"]
				var points := _edge_points(from, to)
				var on_route := _route_edges.has(_edge_key(str(entry["id"]), str(next_id)))
				var main_edge := bool(node.get("main", false)) and bool(target["node"].get("main", false))
				if main_edge:
					draw_polyline(points, Color(0.62, 0.47, 0.20, 0.30), 7.0, true)
				var color := Color(0.32, 0.25, 0.16, 0.55)
				var width := 2.0
				if run.visited.has(str(entry["id"])):
					color = Color(0.58, 0.55, 0.42, 0.8)
				if run.reachable.has(str(entry["id"])):
					color = Color(0.92, 0.74, 0.38, 1.0)
					width = 3.0
					draw_polyline(points, Color(0.95, 0.72, 0.30, 0.16), 7.0, true)
				if on_route:
					draw_polyline(points, Color(1.0, 0.88, 0.52, 0.20), 11.0, true)
					color = Color(1.0, 0.93, 0.66, 1.0)
					width = 3.8
				draw_polyline(points, color, width, true)
				_draw_arrow(points, color, 1.25 if on_route else 1.0)
				draw_circle(to, 3.0, color)

	func _edge_points(from: Vector2, to: Vector2) -> PackedVector2Array:
		if abs(from.x - to.x) < 2.0:
			return PackedVector2Array([from, to])
		# The two cross-edges of a diamond bow in opposite directions, so the
		# choice reads as two distinct routes instead of a single X.
		var bow := -17.0 if from.x < to.x else 17.0
		var control := from.lerp(to, 0.5) + Vector2(0, bow)
		var points := PackedVector2Array()
		for step in range(13):
			var t := float(step) / 12.0
			var inv := 1.0 - t
			points.append(from * inv * inv + control * 2.0 * inv * t + to * t * t)
		return points

	func _draw_arrow(points: PackedVector2Array, color: Color, arrow_scale: float = 1.0) -> void:
		if points.size() < 2:
			return
		var index := clampi(int(round(float(points.size() - 1) * 0.62)), 1, points.size() - 1)
		var direction := (points[index] - points[index - 1]).normalized()
		if direction == Vector2.ZERO:
			return
		var side := Vector2(-direction.y, direction.x)
		var tip := points[index] + direction * 5.5 * arrow_scale
		var base := points[index] - direction * 3.5 * arrow_scale
		var triangle := PackedVector2Array([tip, base + side * 4.0 * arrow_scale, base - side * 4.0 * arrow_scale])
		draw_colored_polygon(triangle, color)

	func _find(node_id):
		for entry in nodes:
			if str(entry["id"]) == str(node_id):
				return entry
		return null


class Seal extends Control:
	signal pressed
	signal hovered
	signal unhovered

	const COLORS := {
		"combat": "6fd0c2", "elite": "d2593f", "event": "b394dc",
		"market": "d9a441", "rest": "8fbf6a", "forge": "d8a878", "boss": "d2593f",
	}
	const ICONS := {
		"combat": ">", "elite": "X", "event": "?", "market": "=",
		"rest": "+", "forge": "*", "boss": "!",
	}

	var node_type: String = "combat"
	var node_id: String = ""
	var state: String = "locked"
	var radius: float = 20.0
	var selected := false
	var route_highlight := false
	var _hover := false
	var _press_active := false
	var _press_pos := Vector2.ZERO

	func setup(p_type: String, p_radius: float) -> void:
		node_type = p_type
		radius = p_radius
		mouse_filter = Control.MOUSE_FILTER_PASS
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mouse_entered.connect(func(): _hover = true; hovered.emit(); queue_redraw())
		mouse_exited.connect(func(): _hover = false; unhovered.emit(); queue_redraw())

	func set_selected(value: bool) -> void:
		if selected == value:
			return
		selected = value
		queue_redraw()

	func set_route_highlight(value: bool) -> void:
		if route_highlight == value:
			return
		route_highlight = value
		queue_redraw()

	func _process(_delta: float) -> void:
		if state == "reachable" or state == "current" or _hover or selected or route_highlight:
			queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_press_pos = event.global_position
				_press_active = true
			elif _press_active:
				_press_active = false
				if event.global_position.distance_to(_press_pos) <= 14.0:
					hovered.emit()
					pressed.emit()
					accept_event()

	func _draw() -> void:
		var color: Color = Color(COLORS.get(node_type, "d9a441"))
		var locked := state == "locked"
		var alpha := 0.38 if locked else 1.0
		var center := size * 0.5
		var r: float = min(radius, size.x * 0.5 - 2)

		# ground shadow
		draw_ellipse(center + Vector2(0, r * 0.75), r * 0.9, r * 0.38, Color(0, 0, 0, 0.32 * alpha))

		if state == "reachable" and not locked:
			var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 400.0)
			draw_circle(center, r + 5, Color(0.85, 0.67, 0.35, 0.10 + 0.10 * pulse))
			draw_arc(center, r + 3, 0, TAU, 36, Color(0.85, 0.67, 0.35, 0.85), 2.0, true)

		if state == "current":
			draw_circle(center, r + 7, Color(0.55, 0.78, 0.42, 0.16))
			draw_arc(center, r + 2.5, 0, TAU, 40, Color(0.56, 0.75, 0.42, 0.95), 2.6, true)

		if node_type == "boss":
			draw_arc(center, r + 8, 0, TAU, 44, Color(0.84, 0.34, 0.25, 0.42 * alpha), 2.0, true)

		if locked:
			draw_circle(center + Vector2(0, 1), r, Color(0.05, 0.045, 0.035, 0.78))
		else:
			draw_circle(center + Vector2(0, 1), r, Color(0.06, 0.05, 0.04, 0.85))
		draw_arc(center, r, 0, TAU, 36, Color(0.72, 0.56, 0.30, alpha), 2.2, true)
		draw_arc(center, r - 3.5, 0, TAU, 36, Color(color.r, color.g, color.b, 0.65 * alpha), 1.2, true)

		if _hover:
			var hover_color := Color(0.96, 0.92, 0.82, 0.48 if locked else 0.7)
			draw_arc(center, r + 5, 0, TAU, 36, hover_color, 1.4, true)

		if selected:
			draw_arc(center, r + 7.5, 0, TAU, 40, Color(0.97, 0.94, 0.86, 0.96), 2.0, true)
			draw_arc(center, r + 9.5, 0, TAU, 40, Color(0.97, 0.94, 0.86, 0.35), 1.0, true)

		if route_highlight:
			var pulse := 0.55 + 0.45 * sin(Time.get_ticks_msec() / 320.0)
			draw_circle(center, r + 6, Color(1.0, 0.86, 0.45, 0.10 + 0.06 * pulse))
			draw_arc(center, r + 12, 0, TAU, 44, Color(1.0, 0.90, 0.58, 0.92), 2.4, true)

		if state == "visited" or state == "current":
			draw_string(UiTheme.mono("bold"), center + Vector2(-5, 6), "✓", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, UiTheme.GREEN if state == "current" else Color(0.72, 0.68, 0.56, 0.9))
		else:
			var icon: String = str(ICONS.get(node_type, "?"))
			var font := UiTheme.sans("bold")
			var text_size: Vector2 = font.get_string_size(icon, HORIZONTAL_ALIGNMENT_LEFT, -1, 17)
			draw_string(font, center - Vector2(text_size.x * 0.5, -text_size.y * 0.34), icon, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(color.r, color.g, color.b, alpha))

		if state == "current":
			var font := UiTheme.mono("bold")
			var text := "VOUS"
			var text_size: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9)
			var pos := Vector2(center.x - text_size.x * 0.5, center.y + r + 9)
			draw_rect(Rect2(pos.x - 4, pos.y - text_size.y + 1, text_size.x + 8, text_size.y + 2), Color(0.04, 0.035, 0.03, 0.82), true)
			draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, UiTheme.GOLD)


## The auditor: a small isometric walker with a coat, a hat and a lantern.
class Walker extends Control:
	var walking := false
	var _direction := "front"
	var _frame := 0
	var _timer := 0.0
	var _flip := false

	func start_walk(direction: String, flip: bool = false) -> void:
		walking = true
		_direction = direction
		_flip = flip
		_frame = 0
		_timer = 0.0

	func stop_walk() -> void:
		walking = false
		_frame = 0
		queue_redraw()

	func _process(delta: float) -> void:
		if not walking:
			return
		_timer += delta
		if _timer >= 0.11:
			_timer = 0.0
			_frame = (_frame + 1) % 4
			queue_redraw()

	func _draw() -> void:
		var set := Persona.frames(_direction)
		if set.is_empty():
			return
		var texture: Texture2D = set[_frame % set.size()] if walking else Persona.idle()
		if texture == null:
			return
		# shadow at the feet
		var feet := Vector2(size.x * 0.5, size.y * 0.9)
		var shadow := PackedVector2Array()
		for i in range(22):
			var a := TAU * i / 22.0
			shadow.append(feet + Vector2(cos(a) * 22, sin(a) * 6))
		draw_colored_polygon(shadow, Color(0, 0, 0, 0.38))
		if _flip and walking:
			draw_set_transform(Vector2(size.x, 0), 0, Vector2(-1, 1))
		draw_texture_rect(texture, Rect2(Vector2.ZERO, size), false)
		if _flip and walking:
			draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
