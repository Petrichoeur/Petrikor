class_name ForgeView
extends Control

## Forge / upgrade picker. The caller owns the run and applies the upgrade on
## `card_chosen`; the view only lists the non-upgraded copies present in the
## collection. `closed` fires when the player backs out.

signal card_chosen(card_id: String)
signal closed

var _cards: Array = []

func setup(collection: Array) -> void:
	if CardDB.count() == 0:
		CardDB.load_file("res://data/cards.json")
	if theme == null:
		theme = UiTheme.build_theme()
	_cards.clear()
	var seen: Dictionary = {}
	for raw_id in collection:
		var card_id := str(raw_id)
		if CardDB.is_upgraded_id(card_id) or seen.has(card_id):
			continue
		if not CardDB.has_card(card_id + CardDB.UPGRADE_SUFFIX):
			continue
		seen[card_id] = true
		_cards.append(card_id)
	_build()

func _build() -> void:
	UiTheme.clear(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(UiTheme.background("res://assets/gen/bg_main.png"))

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	add_child(margin)

	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiTheme.panel_style(UiTheme.SURFACE, UiTheme.LINE, 1, 12))
	margin.add_child(frame)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	frame.add_child(column)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 14)
	column.add_child(header)
	var titles := VBoxContainer.new()
	titles.add_theme_constant_override("separation", 2)
	titles.add_child(UiTheme.overline("Forge", UiTheme.AMBER))
	titles.add_child(UiTheme.title("Améliorer une carte", 26))
	titles.add_child(UiTheme.label("Choisissez une carte de votre collection. Elle passe en version « + » avec des effets renforcés.", 12, UiTheme.TEXT_MUTED))
	header.add_child(titles)
	header.add_child(UiTheme.spacer())
	var count_text := "%d carte%s améliorable%s" % [
		_cards.size(),
		"" if _cards.size() == 1 else "s",
		"" if _cards.size() == 1 else "s",
	]
	var count := UiTheme.label(count_text, 12, UiTheme.TEXT_MUTED)
	count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(count)
	var close := UiTheme.ghost_button("ANNULER", 12)
	close.custom_minimum_size = Vector2(120, 38)
	close.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(func(): closed.emit())
	header.add_child(close)
	column.add_child(UiTheme.divider())

	if _cards.is_empty():
		var empty := CenterContainer.new()
		empty.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var empty_text := UiTheme.wrapped("Aucune carte ne peut être améliorée pour le moment.", 15, UiTheme.TEXT_MUTED, 600)
		empty_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.add_child(empty_text)
		column.add_child(empty)
		return

	var grid := GridContainer.new()
	grid.columns = 4 if _cards.size() <= 8 else 5
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	for card_id in _cards:
		grid.add_child(_card_pick(card_id))

	if _cards.size() <= 10:
		var center := CenterContainer.new()
		center.size_flags_vertical = Control.SIZE_EXPAND_FILL
		center.add_child(grid)
		column.add_child(center)
		return

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	center.add_child(grid)

func _card_pick(card_id: String) -> Control:
	var holder := VBoxContainer.new()
	holder.add_theme_constant_override("separation", 6)
	holder.custom_minimum_size = Vector2(204, 0)

	var inst := CardInstance.create(card_id + CardDB.UPGRADE_SUFFIX)
	var view := CardView.new()
	view.setup(inst, { "size": Vector2(204, 252), "full": true, "interactive": true })
	view.pressed.connect(func(): card_chosen.emit(card_id))
	holder.add_child(view)

	var note := UiTheme.label("APRÈS AMÉLIORATION", 10, UiTheme.AMBER, "bold")
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	holder.add_child(note)
	return holder

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		closed.emit()
		get_viewport().set_input_as_handled()
