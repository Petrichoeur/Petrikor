class_name RewardView
extends Control

signal chosen(card_id: String)
signal skipped

func setup(card_ids: Array, gold: int, defeat_line: String = "") -> void:
	_build(card_ids, gold, defeat_line)

func _build(card_ids: Array, gold: int, defeat_line: String) -> void:
	UiTheme.clear(self)
	add_child(UiTheme.background("res://assets/gen/bg_main.png"))

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiTheme.panel_style(UiTheme.SURFACE, UiTheme.LINE, 1, 12))
	center.add_child(frame)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	column.custom_minimum_size = Vector2(820, 0)
	frame.add_child(column)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	column.add_child(head)
	var titles := VBoxContainer.new()
	titles.add_theme_constant_override("separation", 3)
	titles.add_child(UiTheme.title("Choisissez une carte", 26))
	titles.add_child(UiTheme.label("Ajoutée à votre collection — ouvrez DECK pour l'intégrer.", 13, UiTheme.TEXT_DIM))
	head.add_child(titles)
	head.add_child(UiTheme.spacer())
	head.add_child(UiTheme.badge("+ %d FLOPS" % gold, UiTheme.AMBER))

	if not defeat_line.is_empty():
		column.add_child(UiTheme.wrapped("« %s »" % defeat_line, 13, UiTheme.TEXT_MUTED, 780))
	column.add_child(UiTheme.divider())

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	column.add_child(row)
	for card_id in card_ids:
		var inst := CardInstance.create(str(card_id))
		var view := CardView.new()
		view.setup(inst, { "size": Vector2(240, 310), "full": true })
		view.pressed.connect(func(): chosen.emit(str(card_id)))
		row.add_child(view)

	var skip := UiTheme.ghost_button("Passer cette récompense", 12)
	skip.custom_minimum_size = Vector2(280, 38)
	skip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	skip.pressed.connect(func(): skipped.emit())
	column.add_child(skip)
