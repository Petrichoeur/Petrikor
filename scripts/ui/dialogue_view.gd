class_name DialogueView
extends Control

signal choice_selected(index: int)

var _choices: Array = []
var _accent: Color = UiTheme.AMBER
var _body_label: Label = null
var _typing_tween: Tween = null

static var instant := false

func setup(title: String, text: String, choices: Array, portrait: String = "") -> void:
	_choices = choices
	_accent = _accent_for(portrait)
	_build(title, text, portrait)

func _build(title: String, text: String, portrait: String) -> void:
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
	var frame_w := minf(860.0, maxf(vp.x - 80.0, 620.0))
	var body_w := int(frame_w - 60.0)

	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiTheme.panel_style(UiTheme.SURFACE, UiTheme.LINE, 1, 12))
	frame.custom_minimum_size = Vector2(frame_w, 0)
	center.add_child(frame)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	frame.add_child(column)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 16)
	column.add_child(head)
	head.add_child(_portrait(portrait, _accent))

	var titles := VBoxContainer.new()
	titles.add_theme_constant_override("separation", 4)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(titles)
	titles.add_child(UiTheme.overline("Dossier d'audit · Aurore, 2099", _accent))
	titles.add_child(UiTheme.title(title, 26))

	column.add_child(UiTheme.divider())

	var body := UiTheme.wrapped(text, 16, UiTheme.TEXT, body_w)
	body.custom_minimum_size = Vector2(body_w, 0)
	body.add_theme_constant_override("line_spacing", 4)
	column.add_child(body)
	_typewrite(body)

	column.add_child(UiTheme.divider(UiTheme.LINE_SOFT))

	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	column.add_child(list)

	for i in range(_choices.size()):
		var choice = _choices[i]
		var choice_text := ""
		var disabled := false
		if choice is Dictionary:
			choice_text = str(choice.get("text", ""))
			disabled = bool(choice.get("disabled", false))
		else:
			choice_text = str(choice)
		var button := UiTheme.button(choice_text, 15)
		button.custom_minimum_size = Vector2(0, 50)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.disabled = disabled
		button.pressed.connect(func(): choice_selected.emit(i))
		list.add_child(button)
	if _choices.is_empty():
		var button := UiTheme.primary_button("Continuer", 15)
		button.custom_minimum_size = Vector2(0, 52)
		button.pressed.connect(func(): choice_selected.emit(0))
		list.add_child(button)

func _portrait(portrait: String, accent: Color) -> Control:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(96, 96)
	frame.add_theme_stylebox_override("panel", UiTheme.panel_style(UiTheme.BG_2, accent, 1, 8))
	var texture := ArtDB.portrait(portrait)
	var generated := texture != null
	if texture == null:
		texture = ArtDB.portrait_fallback(portrait)
	if texture != null:
		var art := TextureRect.new()
		art.texture = texture
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		art.modulate = Color(0.95, 0.97, 1.0, 1.0) if generated else Color(0.55, 0.6, 0.66, 1.0)
		frame.add_child(art)
	if not generated:
		var center := CenterContainer.new()
		center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		frame.add_child(center)
		center.add_child(UiTheme.label(UiTheme.initial_for(portrait), 28, UiTheme.TEXT_DIM, "black"))
	return frame

func _typewrite(label: Label) -> void:
	_body_label = label
	if instant:
		label.visible_ratio = 1.0
		return
	label.visible_ratio = 0.0
	_typing_tween = create_tween()
	_typing_tween.tween_property(label, "visible_ratio", 1.0, clamp(label.text.length() * 0.004, 0.2, 1.2))

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and _body_label != null:
		if _typing_tween != null:
			_typing_tween.kill()
			_typing_tween = null
		_body_label.visible_ratio = 1.0

func _accent_for(portrait: String) -> Color:
	match portrait:
		"sycophante", "noyau", "oracle", "ferme_calcul", "benchmark": return UiTheme.RED
		"archive", "datacenter", "ledger", "market": return UiTheme.AMBER
		"summit", "sommet", "office", "court": return UiTheme.PURPLE
		"elder", "tunnel", "blackout", "debranchee": return UiTheme.GREEN
	return UiTheme.CYAN
