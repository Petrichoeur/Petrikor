class_name EndingView
extends Control

signal restart
signal menu

## Only the defeat is local: the three story endings live in data/story.json.
const EPILOGUES := {
	"DEFEAT": "Votre rapport est classé sans suite avant même d'atteindre la salle du Conseil. À midi, un autre Auditeur débarque sur le quai. Sur la table, il ne reste que votre badge et une tasse froide.",
}

const COLORS := {
	"DOOMED BY AI": "b394dc",
	"ECOLOGIC FAILURE": "d9a441",
	"STABILITY": "8fbf6a",
	"DEFEAT": "e06a4c",
}

const LABELS := {
	"DOOMED BY AI": "Doomed by AI",
	"ECOLOGIC FAILURE": "Ecologic Failure",
	"STABILITY": "Stability",
	"DEFEAT": "Audit compromis",
}

func setup(ending: String, run: RunState, epilogue_text: String = "", note: String = "") -> void:
	_build(ending, run, epilogue_text, note)

func _build(ending: String, run: RunState, epilogue_text: String = "", note: String = "") -> void:
	UiTheme.clear(self)
	add_child(UiTheme.background("res://assets/gen/bg_main.png"))

	var color := Color(str(COLORS.get(ending, "6fd0c2")))
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiTheme.apply_safe_margins(margin, 24, 16, 24, 16)
	add_child(margin)

	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(center)

	var vp := UiTheme.viewport_size(self)
	var frame_w := minf(860.0, maxf(vp.x - 80.0, 620.0))
	var body_w := int(frame_w - 60.0)

	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiTheme.panel_style(UiTheme.SURFACE, UiTheme.LINE, 1, 12))
	frame.custom_minimum_size = Vector2(frame_w, 0)
	center.add_child(frame)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	frame.add_child(column)

	column.add_child(UiTheme.overline("Fin d'audit", UiTheme.TEXT_MUTED))
	column.add_child(UiTheme.title(str(LABELS.get(ending, ending)), 42))
	var rule := ColorRect.new()
	rule.color = color
	rule.custom_minimum_size = Vector2(64, 3)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(rule)

	if not note.is_empty():
		var note_badge := UiTheme.badge(note, color, 10)
		note_badge.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		column.add_child(note_badge)

	var body := epilogue_text if not epilogue_text.is_empty() else str(EPILOGUES.get(ending, "L'audit se termine sans conclusion."))
	var epilogue := UiTheme.wrapped(body, 16, UiTheme.TEXT, body_w)
	epilogue.custom_minimum_size = Vector2(body_w, 0)
	epilogue.add_theme_constant_override("line_spacing", 4)
	column.add_child(epilogue)
	column.add_child(UiTheme.divider())

	if run != null:
		var stats := HFlowContainer.new()
		stats.add_theme_constant_override("h_separation", 8)
		stats.add_theme_constant_override("v_separation", 6)
		stats.add_child(UiTheme.badge(run.family_label(), UiTheme.CYAN))
		stats.add_child(UiTheme.badge("Empreinte %d" % run.empreinte, UiTheme.AMBER))
		stats.add_child(UiTheme.badge("Emprise %d" % run.emprise, UiTheme.PURPLE))
		stats.add_child(UiTheme.badge("Preuves %d / 3" % run.proofs, UiTheme.GOLD))
		stats.add_child(UiTheme.badge("Couche %d" % run.floor_index, UiTheme.TEXT_DIM))
		column.add_child(stats)

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	column.add_child(buttons)
	var restart_button := UiTheme.primary_button("Nouvelle run", 15)
	restart_button.custom_minimum_size = Vector2(240, 52)
	restart_button.pressed.connect(func(): restart.emit())
	buttons.add_child(restart_button)
	var menu_button := UiTheme.ghost_button("MENU", 13)
	menu_button.custom_minimum_size = Vector2(160, 52)
	menu_button.pressed.connect(func(): menu.emit())
	buttons.add_child(menu_button)
