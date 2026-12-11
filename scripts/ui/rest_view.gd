class_name RestView
extends Control

signal choice_made(key: String)

const OPTIONS := [
	{ "key": "heal", "title": "Reprendre souffle", "desc": "Récupérez 40 % de votre Intégrité maximale.", "color": "8fbf6a" },
	{ "key": "cool", "title": "Refroidir les serveurs", "desc": "Réduisez votre Empreinte de 6.", "color": "6fd0c2" },
	{ "key": "audit", "title": "Vérifier vos protocoles", "desc": "Réduisez votre Emprise de 6.", "color": "b394dc" },
	{ "key": "leave", "title": "Reprendre la route", "desc": "Ne rien faire. Minuit approche.", "color": "a3917a" },
]

func setup(run: RunState) -> void:
	_build(run)

func _build(run: RunState) -> void:
	UiTheme.clear(self)
	add_child(UiTheme.background("res://assets/gen/bg_main.png"))

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiTheme.apply_safe_margins(margin, 24, 16, 24, 16)
	add_child(margin)

	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(center)
	var vp := UiTheme.viewport_size(self)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiTheme.panel_style(UiTheme.SURFACE, UiTheme.LINE, 1, 12))
	frame.custom_minimum_size = Vector2(minf(760.0, maxf(vp.x - 80.0, 600.0)), 0)
	center.add_child(frame)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	frame.add_child(column)

	column.add_child(UiTheme.title("Checkpoint", 26))
	column.add_child(UiTheme.wrapped(_flavor(run), 13, UiTheme.TEXT_DIM, 700))

	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 10)
	stats.add_child(UiTheme.badge("%d / %d intégrité" % [run.hp, run.max_hp], UiTheme.RED))
	stats.add_child(UiTheme.badge("Empreinte %d" % run.empreinte, UiTheme.AMBER))
	stats.add_child(UiTheme.badge("Emprise %d" % run.emprise, UiTheme.PURPLE))
	stats.add_child(UiTheme.badge("Preuves %d / 3" % run.proofs, UiTheme.GOLD))
	column.add_child(stats)
	column.add_child(UiTheme.divider())

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	column.add_child(grid)
	for option in OPTIONS:
		grid.add_child(_option_card(option))

func _flavor(run: RunState) -> String:
	if run.act >= 3:
		if run.route == "cohabitation":
			return "Une serre sur le toit de la tour 3. Des tomates poussent dans des bacs de refroidissement. Le vent sent le sel."
		return "Un parking sous la tour 4. L'air sent le plastique chaud. Un ventilateur tourne encore."
	match run.act:
		1: return "L'arrière-salle du refuge des quartiers bas. L'eau chaude fonctionne encore. La liste des quarante et un morts est punaisée derrière la porte."
		2: return "Un palier technique des tours de calcul. Le sol vibre. Un thermos de café tiède et un mot griffonné : « Ne les croyez pas. »"
	return "Une salle calme, loin des ventilateurs."

func _option_card(option: Dictionary) -> Control:
	var color := Color(str(option["color"]))
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(348, 96)
	var normal := UiTheme.panel_style(UiTheme.SURFACE_2, UiTheme.LINE, 1, 8)
	var hover := UiTheme.panel_style(UiTheme.SURFACE_3, color, 1, 8)
	frame.add_theme_stylebox_override("panel", normal)

	var button := Button.new()
	button.flat = true
	button.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.pressed.connect(func(): choice_made.emit(str(option["key"])))
	for state in ["normal", "hover", "pressed", "focus"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	button.mouse_entered.connect(func(): frame.add_theme_stylebox_override("panel", hover))
	button.mouse_exited.connect(func(): frame.add_theme_stylebox_override("panel", normal))
	button.focus_entered.connect(func(): frame.add_theme_stylebox_override("panel", hover))
	button.focus_exited.connect(func(): frame.add_theme_stylebox_override("panel", normal))
	frame.add_child(button)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(row)
	var marker := ColorRect.new()
	marker.color = color
	marker.custom_minimum_size = Vector2(3, 0)
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(marker)
	var texts := VBoxContainer.new()
	texts.add_theme_constant_override("separation", 3)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.add_child(UiTheme.heading(str(option["title"]), 15))
	texts.add_child(UiTheme.wrapped(str(option["desc"]), 13, UiTheme.TEXT_DIM, 300))
	row.add_child(texts)
	return frame
