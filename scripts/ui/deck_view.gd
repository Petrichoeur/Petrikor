class_name DeckView
extends Control

signal closed
signal card_selected(card_id: String)

var _run: RunState
var _selectable := false

func setup(run_state: RunState, selectable: bool = false) -> void:
	_run = run_state
	_selectable = selectable
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()

func _build() -> void:
	UiTheme.clear(self)
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.03, 0.04, 0.88)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiTheme.panel_style(UiTheme.SURFACE, UiTheme.LINE, 1, 12))
	frame.custom_minimum_size = Vector2(1120, 600)
	center.add_child(frame)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	frame.add_child(column)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	column.add_child(header)
	var titles := VBoxContainer.new()
	titles.add_theme_constant_override("separation", 2)
	titles.add_child(UiTheme.title("Station de synthèse" if _selectable else "Deck", 24))
	var summary := "%d cartes · %s · %s · %s" % [
		_run.deck.size(),
		_plural(_count_type("model"), "Modèle", "Modèles"),
		_plural(_count_type("upgrade"), "Amélioration", "Améliorations"),
		_plural(_count_type("tactic"), "Tactique", "Tactiques"),
	]
	titles.add_child(UiTheme.label(summary, 12, UiTheme.TEXT_MUTED))
	header.add_child(titles)
	header.add_child(UiTheme.spacer())
	var close := UiTheme.ghost_button("FERMER", 12)
	close.custom_minimum_size = Vector2(110, 36)
	close.pressed.connect(func(): closed.emit())
	header.add_child(close)

	if _selectable:
		column.add_child(UiTheme.label("Choisis une carte à retirer définitivement de ton deck.", 13, UiTheme.AMBER, "medium"))
	column.add_child(UiTheme.divider())

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(grid)

	var ids: Array = _run.deck.duplicate()
	ids.sort_custom(func(a, b):
		var ca := CardDB.get_card(str(a))
		var cb := CardDB.get_card(str(b))
		if str(ca.get("type", "")) != str(cb.get("type", "")):
			return str(ca.get("type", "")) < str(cb.get("type", ""))
		return str(ca.get("name", "")) < str(cb.get("name", ""))
	)
	for card_id in ids:
		var inst := CardInstance.create(str(card_id))
		var view := CardView.new()
		view.setup(inst, { "size": Vector2(228, 294), "full": true, "interactive": _selectable })
		if _selectable:
			view.pressed.connect(func(): card_selected.emit(str(card_id)))
		grid.add_child(view)

func _plural(count: int, singular: String, plural: String) -> String:
	return "%d %s" % [count, singular if count <= 1 else plural]

func _count_type(card_type: String) -> int:
	var total := 0
	for card_id in _run.deck:
		if str(CardDB.get_card(str(card_id)).get("type", "")) == card_type:
			total += 1
	return total
