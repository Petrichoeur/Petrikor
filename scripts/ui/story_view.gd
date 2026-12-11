class_name StoryView
extends Control

## Plays a story sequence one line at a time. The current line is the focal
## point; the two previous lines stay visible as a quiet transcript, so the
## reader keeps the thread without being flooded by the whole scene.
##
## Advance by clicking anywhere, pressing Entrée/Espace, or using the button.
## The optional act_title names the chapter in the header when the caller has
## one; otherwise the header stays neutral ("Introduction").

signal finished

const PANEL_WIDTH := 1040.0
const PORTRAIT_SIZE := 128.0
const BODY_SIZE := 22
const HISTORY_DEPTH := 2
const HISTORY_EXCERPT := 104
const DEFAULT_TITLE := "Introduction"

var _lines: Array = []
var _index := 0
var _title := DEFAULT_TITLE
var _finished := false
var _accent: Color = UiTheme.AMBER

var _speaker: Label
var _role: Label
var _text: Label
var _counter: Label
var _portrait: TextureRect
var _portrait_frame: PanelContainer
var _speaker_rule: ColorRect
var _history_box: VBoxContainer
var _history_rule: ColorRect
var _progress: ProgressBar

func setup(lines: Array, act_title: String = "") -> void:
	_lines = lines
	_index = 0
	_finished = false
	_title = act_title.strip_edges()
	if _title.is_empty():
		_title = DEFAULT_TITLE
	_build()
	_render()

# ---------------------------------------------------------------------------
# Layout
# ---------------------------------------------------------------------------

func _build() -> void:
	UiTheme.clear(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(UiTheme.background("res://assets/gen/bg_main.png"))

	# Quiet scrim: keeps the background texture from competing with the text.
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.018, 0.014, 0.38)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var side_pad := 40 if UiTheme.is_mobile() else 56
	UiTheme.apply_safe_margins(margin, side_pad, 26, side_pad, 24)
	add_child(margin)

	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 14)
	margin.add_child(page)

	page.add_child(_build_header())

	var middle := CenterContainer.new()
	middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(middle)

	var vp := UiTheme.viewport_size(self)
	var panel_w := minf(PANEL_WIDTH, maxf(vp.x - 112.0, 680.0))
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(panel_w, 0)
	panel.add_theme_stylebox_override("panel", UiTheme.panel_style(UiTheme.SURFACE, UiTheme.LINE, 1, 14))
	middle.add_child(panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	panel.add_child(column)

	_history_box = VBoxContainer.new()
	_history_box.add_theme_constant_override("separation", 5)
	column.add_child(_history_box)

	_history_rule = UiTheme.divider(UiTheme.LINE_SOFT)
	column.add_child(_history_rule)

	column.add_child(_build_current_line())

	page.add_child(_build_footer())

	# Every decorative control lets clicks reach the screen root, so "click
	# anywhere" stays true; real buttons keep their own input.
	_make_click_through(self)

func _build_header() -> Control:
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 16)

	var titles := VBoxContainer.new()
	titles.add_theme_constant_override("separation", 2)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(titles)
	titles.add_child(UiTheme.overline("Récit", UiTheme.TEXT_MUTED))
	titles.add_child(UiTheme.title(_title, 24))

	var skip := UiTheme.ghost_button("Passer", 13)
	skip.custom_minimum_size = Vector2(140, 46)
	skip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	skip.pressed.connect(_finish)
	head.add_child(skip)
	return head

func _build_current_line() -> Control:
	var current := HBoxContainer.new()
	current.add_theme_constant_override("separation", 22)

	_portrait_frame = PanelContainer.new()
	_portrait_frame.custom_minimum_size = Vector2(PORTRAIT_SIZE, PORTRAIT_SIZE)
	_portrait_frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	current.add_child(_portrait_frame)

	_portrait = TextureRect.new()
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_portrait.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_portrait_frame.add_child(_portrait)

	var copy := VBoxContainer.new()
	copy.add_theme_constant_override("separation", 7)
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	current.add_child(copy)

	var who := VBoxContainer.new()
	who.add_theme_constant_override("separation", 1)
	copy.add_child(who)

	_speaker = UiTheme.title("", 28, UiTheme.TEXT)
	who.add_child(_speaker)

	_role = UiTheme.label("", 11, UiTheme.TEXT_MUTED, "bold")
	who.add_child(_role)

	_speaker_rule = ColorRect.new()
	_speaker_rule.color = UiTheme.AMBER
	_speaker_rule.custom_minimum_size = Vector2(64, 2)
	_speaker_rule.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_speaker_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	copy.add_child(_speaker_rule)

	_text = UiTheme.wrapped("", BODY_SIZE, UiTheme.TEXT)
	_text.custom_minimum_size = Vector2(0, 92)
	_text.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_text.add_theme_constant_override("line_spacing", 6)
	copy.add_child(_text)
	return current

func _build_footer() -> Control:
	var footer := VBoxContainer.new()
	footer.add_theme_constant_override("separation", 8)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	footer.add_child(row)

	var hint_text := "Touchez n'importe où pour continuer" if UiTheme.is_touch() else "Clic, Entrée ou Espace pour continuer"
	var hint := UiTheme.label(hint_text, 12, UiTheme.TEXT_MUTED)
	hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(hint)
	row.add_child(UiTheme.spacer())

	_counter = UiTheme.number("", 13, UiTheme.TEXT_MUTED)
	_counter.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_counter)

	var next := UiTheme.primary_button("Continuer", 15)
	next.custom_minimum_size = Vector2(210, 52)
	next.pressed.connect(_advance)
	row.add_child(next)

	_progress = ProgressBar.new()
	_progress.show_percentage = false
	_progress.max_value = 1
	_progress.value = 0
	_progress.custom_minimum_size = Vector2(0, 4)
	_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_progress.add_theme_stylebox_override("background", UiTheme.bar_bg())
	_progress.add_theme_stylebox_override("fill", UiTheme.bar_fill(_accent))
	footer.add_child(_progress)
	return footer

# ---------------------------------------------------------------------------
# Rendering
# ---------------------------------------------------------------------------

func _render() -> void:
	if _lines.is_empty():
		_finish()
		return
	_index = clampi(_index, 0, _lines.size() - 1)
	var line: Dictionary = _lines[_index]
	var speaker := str(line.get("speaker", ""))
	var name := speaker
	var role := ""
	var parts := speaker.split("·", false)
	if parts.size() > 0:
		name = parts[0].strip_edges()
	if parts.size() > 1:
		role = parts[1].strip_edges()

	_accent = _accent_for(speaker)
	_speaker.text = name
	_speaker.visible = not name.is_empty()
	_speaker.add_theme_color_override("font_color", _accent)
	_role.text = role.to_upper()
	_role.visible = not role.is_empty()
	_speaker_rule.color = _accent
	_speaker_rule.visible = not name.is_empty()

	_text.text = str(line.get("text", ""))
	_counter.text = "%d / %d" % [_index + 1, _lines.size()]
	_progress.max_value = max(1, _lines.size())
	_progress.value = _index + 1
	_progress.add_theme_stylebox_override("fill", UiTheme.bar_fill(_accent))

	_portrait_frame.add_theme_stylebox_override("panel", UiTheme.panel_style(UiTheme.BG_2, _accent, 1, 10))
	_update_portrait(speaker)
	_render_history()

func _render_history() -> void:
	for child in _history_box.get_children():
		_history_box.remove_child(child)
		child.queue_free()

	var start: int = maxi(0, _index - HISTORY_DEPTH)
	var count := _index - start
	_history_box.visible = count > 0
	_history_rule.visible = count > 0
	for i in range(start, _index):
		_history_box.add_child(_history_row(_lines[i]))

func _history_row(line: Dictionary) -> Control:
	var speaker := str(line.get("speaker", ""))
	var name := speaker
	var parts := speaker.split("·", false)
	if parts.size() > 0:
		name = parts[0].strip_edges()

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)

	var who := UiTheme.label(name, 12, _accent_for(speaker), "medium")
	who.custom_minimum_size = Vector2(96, 0)
	who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	who.clip_text = true
	row.add_child(who)

	var body := UiTheme.label(_excerpt(str(line.get("text", "")), HISTORY_EXCERPT), 13, UiTheme.TEXT_MUTED)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	body.clip_text = true
	row.add_child(body)
	return row

func _excerpt(value: String, limit: int) -> String:
	var clean := value.replace("\n", " ").strip_edges()
	if clean.length() <= limit:
		return clean
	return clean.substr(0, limit).strip_edges() + "…"

func _update_portrait(speaker: String) -> void:
	var texture: Texture2D = null
	var upper := speaker.to_upper()
	if upper.contains("PETRIKOR") or upper.contains("NOYAU"):
		texture = ArtDB.portrait("noyau")
	elif upper.contains("CYRUS") or upper.contains("VALE") or upper.contains("TOURS") or upper.contains("KORTEX"):
		texture = ArtDB.portrait("agent_autonome")
	elif upper.contains("SOKHNA") or upper.contains("ANTHEA"):
		texture = ArtDB.portrait("oracle")
	elif upper.contains("SOREL") or upper.contains("CIMIER"):
		texture = ArtDB.portrait("procureur")
	elif upper.contains("MARA") or upper.contains("QUINTERO") or upper.contains("POND") or upper.contains("QUARTIERS"):
		texture = ArtDB.portrait("debranchee")
	elif upper.contains("LIND") or upper.contains("VERA"):
		texture = ArtDB.portrait("archive")
	elif upper.contains("NADIA") or upper.contains("CONSEIL"):
		texture = ArtDB.portrait("moderateur")
	else:
		texture = ArtDB.portrait("sycophante")
	if texture == null:
		texture = ArtDB.portrait_fallback(speaker)
	_portrait.texture = texture
	_portrait.modulate = Color(0.95, 0.97, 1.0, 1.0)

func _accent_for(speaker: String) -> Color:
	var upper := speaker.to_upper()
	if upper.contains("PETRIKOR") or upper.contains("NOYAU"):
		return UiTheme.RED
	if upper.contains("NADIA") or upper.contains("CONSEIL"):
		return UiTheme.CYAN
	if upper.contains("CYRUS") or upper.contains("VALE") or upper.contains("TOURS") or upper.contains("KORTEX"):
		return UiTheme.AMBER
	if upper.contains("SOKHNA") or upper.contains("ANTHEA"):
		return UiTheme.CYAN
	if upper.contains("SOREL") or upper.contains("CIMIER"):
		return UiTheme.GOLD
	if upper.contains("MARA") or upper.contains("QUINTERO") or upper.contains("POND") or upper.contains("QUARTIERS"):
		return UiTheme.GREEN
	if upper.contains("LIND") or upper.contains("VERA"):
		return UiTheme.GOLD
	return UiTheme.TEXT_DIM

# ---------------------------------------------------------------------------
# Input
# ---------------------------------------------------------------------------

func _advance() -> void:
	if _finished or _lines.is_empty():
		return
	if _index >= _lines.size() - 1:
		_finish()
		return
	_index += 1
	_render()

func _finish() -> void:
	if _finished:
		return
	_finished = true
	finished.emit()

func _make_click_through(node: Node) -> void:
	for child in node.get_children():
		if child is Button:
			continue
		if child is Control:
			(child as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		_make_click_through(child)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_advance()
		accept_event()
	elif event is InputEventScreenTouch and event.pressed:
		_advance()
		accept_event()

func _unhandled_key_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER or event.keycode == KEY_SPACE:
			_advance()
			get_viewport().set_input_as_handled()
