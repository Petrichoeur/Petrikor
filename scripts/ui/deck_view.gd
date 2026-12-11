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
	add_child(UiTheme.background("res://assets/gen/bg_main.png"))

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiTheme.apply_safe_margins(margin, 24, 18, 24, 18)
	add_child(margin)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiTheme.panel_style(UiTheme.SURFACE, UiTheme.LINE, 1, 12))
	margin.add_child(frame)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	frame.add_child(column)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 14)
	column.add_child(header)
	var titles := VBoxContainer.new()
	titles.add_theme_constant_override("separation", 2)
	titles.add_child(UiTheme.overline("Forge" if _selectable else "Collection", UiTheme.AMBER))
	titles.add_child(UiTheme.title("Station de synthèse" if _selectable else "Deck", 26))
	var summary := "%d cartes · %s · %s · %s" % [
		_run.deck.size(),
		_plural(_count_type("model"), "Modèle", "Modèles"),
		_plural(_count_type("upgrade"), "Amélioration", "Améliorations"),
		_plural(_count_type("tactic"), "Tactique", "Tactiques"),
	]
	titles.add_child(UiTheme.label(summary, 12, UiTheme.TEXT_MUTED))
	header.add_child(titles)
	header.add_child(UiTheme.spacer())
	var close := UiTheme.ghost_button("FERMER", 13)
	close.custom_minimum_size = Vector2(124, 46)
	close.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(func(): closed.emit())
	header.add_child(close)

	if _selectable:
		column.add_child(UiTheme.label("Choisis une carte à retirer définitivement de ton deck.", 13, UiTheme.AMBER, "medium"))
	column.add_child(UiTheme.divider())

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	var vp := UiTheme.viewport_size(self)
	var insets := UiTheme.safe_insets(self)
	var avail_w := vp.x - float(insets.get("left", 0) + insets.get("right", 0)) - 96.0
	var grid := GridContainer.new()
	grid.columns = clampi(int(avail_w / 228.0), 4, 6)
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	center.add_child(grid)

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
		view.setup(inst, { "size": Vector2(204, 252), "full": true, "interactive": _selectable, "in_scroll": true })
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
