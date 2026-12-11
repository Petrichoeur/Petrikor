class_name TutorialOverlay
extends Control

## A short, skippable guided tour. Each step highlights one region of the
## screen and explains it in one sentence. No walls of text.

signal finished

var _steps: Array = []
var _index := 0
var _dim: ColorRect
var _highlight: Control
var _panel: PanelContainer
var _title: Label
var _text: Label
var _counter: Label
var _next: Button

func show_steps(steps: Array) -> void:
	_steps = steps
	_index = 0
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	_render()

func _build() -> void:
	_dim = ColorRect.new()
	_dim.color = Color(0.02, 0.018, 0.014, 0.78)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_dim)

	_highlight = HighlightBox.new()
	_highlight.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_highlight)

	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UiTheme.panel_style(UiTheme.SURFACE_2, UiTheme.AMBER, 2, 10))
	add_child(_panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	column.custom_minimum_size = Vector2(380, 0)
	_panel.add_child(column)

	_counter = UiTheme.overline("ÉTAPE 1", UiTheme.AMBER)
	column.add_child(_counter)
	_title = UiTheme.heading("", 19)
	column.add_child(_title)
	_text = UiTheme.wrapped("", 14, UiTheme.TEXT_DIM, 350)
	column.add_child(_text)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	column.add_child(row)
	var skip := UiTheme.ghost_button("PASSER", 13)
	skip.custom_minimum_size = Vector2(118, 46)
	skip.pressed.connect(_finish)
	row.add_child(skip)
	row.add_child(UiTheme.spacer())
	_next = UiTheme.primary_button("SUIVANT", 14)
	_next.custom_minimum_size = Vector2(156, 46)
	_next.pressed.connect(_advance)
	row.add_child(_next)

func _render() -> void:
	if _steps.is_empty():
		_finish()
		return
	var step: Dictionary = _steps[_index]
	_counter.text = "ÉTAPE %d / %d" % [_index + 1, _steps.size()]
	_title.text = str(step.get("title", ""))
	_text.text = str(step.get("text", ""))
	_next.text = "TERMINER" if _index == _steps.size() - 1 else "SUIVANT"
	_counter.add_theme_color_override("font_color", UiTheme.AMBER)

	var rect: Rect2 = step.get("rect", Rect2())
	if rect.size.x > 0 and rect.size.y > 0:
		_highlight.visible = true
		_highlight.set_rect(rect)
		_highlight.queue_redraw()
	else:
		_highlight.visible = false

	# place the panel below the highlight when possible, above otherwise
	var panel_size := Vector2(404, 0)
	_panel.size = panel_size
	_panel.reset_size()
	await get_tree().process_frame
	var actual := _panel.get_combined_minimum_size()
	var pos := Vector2((size.x - actual.x) / 2.0, size.y - actual.y - 28)
	if rect.size.x > 0:
		var below := rect.position.y + rect.size.y + 16
		var above := rect.position.y - actual.y - 16
		if below + actual.y < size.y - 16:
			pos = Vector2(clamp(rect.position.x + rect.size.x / 2.0 - actual.x / 2.0, 16, size.x - actual.x - 16), below)
		elif above > 16:
			pos = Vector2(clamp(rect.position.x + rect.size.x / 2.0 - actual.x / 2.0, 16, size.x - actual.x - 16), above)
	_panel.position = pos
	_panel.size = actual

func _advance() -> void:
	_index += 1
	if _index >= _steps.size():
		_finish()
		return
	_render()

func _finish() -> void:
	finished.emit()
	queue_free()


class HighlightBox extends Control:
	var _rect := Rect2()

	func set_rect(rect: Rect2) -> void:
		_rect = rect.grow(6)

	func _draw() -> void:
		if _rect.size.x <= 0:
			return
		var color := UiTheme.AMBER
		draw_rect(_rect, Color(color.r, color.g, color.b, 0.06), true)
		draw_rect(_rect, color, false, 2.0)
		var l := 14.0
		draw_line(_rect.position, _rect.position + Vector2(l, 0), color, 3.0)
		draw_line(_rect.position, _rect.position + Vector2(0, l), color, 3.0)
		draw_line(_rect.position + Vector2(_rect.size.x, 0), _rect.position + Vector2(_rect.size.x - l, 0), color, 3.0)
		draw_line(_rect.position + Vector2(_rect.size.x, 0), _rect.position + Vector2(_rect.size.x, l), color, 3.0)
		draw_line(_rect.position + Vector2(0, _rect.size.y), _rect.position + Vector2(l, _rect.size.y), color, 3.0)
		draw_line(_rect.position + Vector2(0, _rect.size.y), _rect.position + Vector2(0, _rect.size.y - l), color, 3.0)
		draw_line(_rect.position + Vector2(_rect.size.x, _rect.size.y), _rect.position + Vector2(_rect.size.x - l, _rect.size.y), color, 3.0)
		draw_line(_rect.position + Vector2(_rect.size.x, _rect.size.y), _rect.position + Vector2(_rect.size.x, _rect.size.y - l), color, 3.0)
