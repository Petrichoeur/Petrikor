class_name MenuView
extends Control

signal play_requested
signal continue_requested
signal rules_requested
signal moto_test_requested
signal moe_test_requested
signal gofai_test_requested
signal quit_requested

const BG_PATH := "res://assets/menu/hall.jpg"
const TITLE_PLATE := "res://assets/menu/plate_title.png"
const SUBTITLE_PLATE := "res://assets/menu/plate_subtitle.png"
const ACT_PLATE := "res://assets/menu/plate_act.png"
const VERSION_PLATE := "res://assets/menu/plate_version.png"
const SEAL := "res://assets/menu/seal_dial.png"
const CORNER := "res://assets/menu/corner_ornament.png"

const COLUMN_WIDTH := 530.0
const BUTTON_WIDTH := 325.0
const BUTTON_HEIGHT := 76.0

var _has_save := false
var _seal: TextureRect = null
var _corners: Array[Dictionary] = []
var _column_margin: MarginContainer = null
var _controls_margin: MarginContainer = null
var _audio_button: Button = null

func setup(has_save: bool) -> void:
	_has_save = has_save
	_build()

func _build() -> void:
	UiTheme.clear(self)
	_corners.clear()
	_seal = null
	_column_margin = null
	_controls_margin = null
	_audio_button = null
	if not resized.is_connected(_relayout):
		resized.connect(_relayout)
	_build_backdrop()
	_build_ornaments()
	_build_column()
	_build_top_controls()
	_relayout()

# ---------------------------------------------------------------------------
# Backdrop
# ---------------------------------------------------------------------------

func _build_backdrop() -> void:
	if ResourceLoader.exists(BG_PATH):
		var hall := TextureRect.new()
		hall.texture = load(BG_PATH)
		hall.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		hall.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		hall.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		hall.modulate = Color(0.96, 0.93, 0.89)
		hall.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(hall)

	var shade := ColorRect.new()
	shade.color = Color(0.018, 0.020, 0.024, 0.24)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	# Quiet the edges, keep the centre readable.
	add_child(_linear_shade(
		PackedFloat32Array([0.0, 0.26, 0.74, 1.0]),
		PackedColorArray([
			Color(0.010, 0.012, 0.016, 0.62),
			Color(0.0, 0.0, 0.0, 0.0),
			Color(0.0, 0.0, 0.0, 0.0),
			Color(0.010, 0.012, 0.016, 0.62),
		]),
		true
	))
	add_child(_linear_shade(
		PackedFloat32Array([0.0, 0.22, 0.78, 1.0]),
		PackedColorArray([
			Color(0.010, 0.012, 0.016, 0.50),
			Color(0.0, 0.0, 0.0, 0.0),
			Color(0.0, 0.0, 0.0, 0.0),
			Color(0.010, 0.012, 0.016, 0.50),
		]),
		false
	))

	var grid := UiTheme.GridOverlay.new()
	grid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	grid.modulate = Color(1.0, 1.0, 1.0, 0.34)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(grid)

	# Faint Aurore seal behind the whole column, so the four supplied pieces
	# read as one set rather than separate stickers.
	_seal = TextureRect.new()
	_seal.texture = load(SEAL)
	_seal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_seal.stretch_mode = TextureRect.STRETCH_SCALE
	_seal.size = Vector2(480.0, 276.0)
	_seal.modulate = Color(1.0, 0.94, 0.82, 0.16)
	_seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_seal)

func _linear_shade(offsets: PackedFloat32Array, colors: PackedColorArray, horizontal: bool) -> TextureRect:
	var gradient := Gradient.new()
	gradient.offsets = offsets
	gradient.colors = colors
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_LINEAR
	texture.fill_from = Vector2(0.0, 0.5) if horizontal else Vector2(0.5, 0.0)
	texture.fill_to = Vector2(1.0, 0.5) if horizontal else Vector2(0.5, 1.0)
	texture.width = 512 if horizontal else 8
	texture.height = 8 if horizontal else 512
	var rect := TextureRect.new()
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect

func _build_ornaments() -> void:
	var ornament_size := Vector2(220.0, 107.0)
	var alpha := 0.52
	_add_corner(ornament_size, false, false, false, true, alpha)
	_add_corner(ornament_size, true, false, true, true, alpha)
	_add_corner(ornament_size, false, true, false, false, alpha)
	_add_corner(ornament_size, true, true, true, false, alpha)

func _add_corner(corner_size: Vector2, align_right: bool, align_bottom: bool, flip_h: bool, flip_v: bool, alpha: float) -> void:
	var corner := TextureRect.new()
	corner.texture = load(CORNER)
	corner.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	corner.stretch_mode = TextureRect.STRETCH_SCALE
	corner.flip_h = flip_h
	corner.flip_v = flip_v
	corner.size = corner_size
	corner.modulate = Color(1.0, 0.98, 0.94, alpha)
	corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(corner)
	_corners.append({
		"node": corner,
		"right": align_right,
		"bottom": align_bottom,
		"size": corner_size,
	})

# ---------------------------------------------------------------------------
# Centred column
# ---------------------------------------------------------------------------

func _build_column() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiTheme.apply_safe_margins(margin, 24, 8, 24, 8)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margin)
	_column_margin = margin

	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 0)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(column)

	# Chapter / act tagline.
	var act_text := "LE DERNIER AUDIT"
	var act_color := UiTheme.TEXT_MUTED
	var settings := SaveManager.load_settings()
	if bool(settings.get("act3_unlocked", false)):
		act_text = "ACTE III · LE NOYAU"
		act_color = UiTheme.GOLD
	var act := _plate(ACT_PLATE, Vector2(190.0, 50.0))
	var act_label := UiTheme.overline(act_text, act_color)
	act_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	act_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_add_text_shadow(act_label, 3, Color(0, 0, 0, 0.8))
	_fill(act, act_label)
	column.add_child(act)
	column.add_child(_gap(6.0))

	# Title, on its own plaque.
	var title_plate := _plate(TITLE_PLATE, Vector2(COLUMN_WIDTH, 140.0))
	var title := UiTheme.title("PETRIKOR", 52, Color("f6ecd6"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_outline_color", Color(0.06, 0.045, 0.03, 0.92))
	title.add_theme_constant_override("outline_size", 3)
	_add_text_shadow(title, 5, Color(0, 0, 0, 0.85))
	_fill(title_plate, title)
	column.add_child(title_plate)
	column.add_child(_gap(4.0))

	# Subtitle, centred in the smaller plaque.
	var subtitle_plate := _plate(SUBTITLE_PLATE, Vector2(350.0, 89.0))
	var subtitle := UiTheme.title("Aurore, 2099", 19, Color("eadcc0"))
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_add_text_shadow(subtitle, 4, Color(0, 0, 0, 0.8))
	_fill(subtitle_plate, subtitle)
	column.add_child(subtitle_plate)
	column.add_child(_gap(6.0))

	# Button stack: identical width, height and spacing for every entry.
	var buttons := VBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	buttons.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(buttons)

	var play := _menu_button(
		"Jouer", "res://assets/menu/btn_frame_jouer.png",
		Color("fff4d8"), 22, Color(1.0, 1.0, 1.0, 1.0),
		Color(1.14, 1.08, 0.96, 1.0),
		func(): play_requested.emit()
	)
	buttons.add_child(play)

	if _has_save:
		var cont := _menu_button(
			"Continuer", "res://assets/menu/btn_frame_continuer.png",
			Color("f0e6d2"), 17, Color(0.92, 0.93, 0.96, 1.0),
			Color(1.06, 1.06, 1.05, 1.0),
			func(): continue_requested.emit()
		)
		buttons.add_child(cont)

	var rules := _menu_button(
		"Comment jouer", "res://assets/menu/btn_frame_comment.png",
		Color("d9ccb5"), 17, Color(0.84, 0.85, 0.88, 1.0),
		Color(1.0, 1.0, 1.0, 1.0),
		func(): rules_requested.emit()
	)
	buttons.add_child(rules)

	var quit_button := _menu_button(
		"Quitter", "res://assets/menu/btn_frame_quitter.png",
		Color("c4b69f"), 16, Color(0.74, 0.74, 0.78, 0.96),
		Color(0.94, 0.94, 0.95, 1.0),
		func(): quit_requested.emit()
	)
	buttons.add_child(quit_button)

	column.add_child(_gap(6.0))

	# Version plate.
	var version_plate := _plate(VERSION_PLATE, Vector2(150.0, 52.0))
	var version := UiTheme.label("v0.6 · Godot 4 · MIT", 10, Color("c9b89d"), "medium")
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	version.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_add_text_shadow(version, 2, Color(0, 0, 0, 0.75))
	_fill(version_plate, version)
	column.add_child(version_plate)

	var play_button: Button = play.get_node("MenuButton")
	play_button.call_deferred("grab_focus")

func _build_top_controls() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	margin.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margin)
	_controls_margin = margin

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.alignment = BoxContainer.ALIGNMENT_END
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(row)

	var gofai_btn := UiTheme.ghost_button("TEST GOFAI", 12)
	gofai_btn.custom_minimum_size = Vector2(128, 44)
	gofai_btn.focus_mode = Control.FOCUS_NONE
	gofai_btn.pressed.connect(func(): gofai_test_requested.emit())
	row.add_child(gofai_btn)

	var moe_btn := UiTheme.ghost_button("TEST MOE", 12)
	moe_btn.custom_minimum_size = Vector2(118, 44)
	moe_btn.focus_mode = Control.FOCUS_NONE
	moe_btn.pressed.connect(func(): moe_test_requested.emit())
	row.add_child(moe_btn)

	var moto_btn := UiTheme.ghost_button("TEST MOTO", 12)
	moto_btn.custom_minimum_size = Vector2(124, 44)
	moto_btn.focus_mode = Control.FOCUS_NONE
	moto_btn.pressed.connect(func(): moto_test_requested.emit())
	row.add_child(moto_btn)

	_audio_button = UiTheme.ghost_button("", 12)
	_audio_button.custom_minimum_size = Vector2(138, 44)
	_audio_button.focus_mode = Control.FOCUS_NONE
	_audio_button.pressed.connect(_on_audio_toggled)
	row.add_child(_audio_button)
	_refresh_audio_button()

func _on_audio_toggled() -> void:
	var host := get_parent()
	if host != null and host.has_method("toggle_audio_muted"):
		host.toggle_audio_muted()
	else:
		var next := not Sfx.is_muted()
		Sfx.set_muted(next)
		Music.set_muted(next)
	_refresh_audio_button()

func _refresh_audio_button() -> void:
	if _audio_button == null:
		return
	var host := get_parent()
	var muted := false
	if host != null and host.has_method("is_audio_muted"):
		muted = bool(host.is_audio_muted())
	else:
		muted = Sfx.is_muted()
	_audio_button.text = "SON : MUET" if muted else "SON : ACTIF"

func _relayout() -> void:
	var vp := UiTheme.viewport_size(self)
	var insets := UiTheme.safe_insets(self)
	if _seal != null:
		_seal.position = Vector2((vp.x - _seal.size.x) * 0.5, maxf(vp.y * 0.40, 220.0))
	for entry: Dictionary in _corners:
		var corner := entry.get("node") as TextureRect
		if corner == null:
			continue
		var csize: Vector2 = entry.get("size", Vector2(220.0, 107.0))
		var left_pad := 16.0 + float(insets.get("left", 0))
		var right_pad := 16.0 + float(insets.get("right", 0))
		var top_pad := 16.0 + float(insets.get("top", 0))
		var bottom_pad := 16.0 + float(insets.get("bottom", 0))
		var x := vp.x - right_pad - csize.x if bool(entry.get("right", false)) else left_pad
		var y := vp.y - bottom_pad - csize.y if bool(entry.get("bottom", false)) else top_pad
		corner.position = Vector2(x, y)
	if _column_margin != null:
		UiTheme.apply_safe_margins(_column_margin, 24, 8, 24, 8)
	if _controls_margin != null:
		var right_m := 24 + int(insets.get("right", 0))
		var top_m := 20 + int(insets.get("top", 0))
		_controls_margin.offset_right = -float(right_m)
		_controls_margin.offset_top = float(top_m)
		_controls_margin.offset_left = -float(right_m + 286)
		_controls_margin.offset_bottom = float(top_m + 48)

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

func _plate(path: String, plate_size: Vector2) -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = plate_size
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var texture := TextureRect.new()
	texture.texture = load(path)
	texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	texture.stretch_mode = TextureRect.STRETCH_SCALE
	texture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(texture)
	return holder

func _fill(holder: Control, label: Control) -> void:
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(label)

func _menu_button(
	text_value: String,
	frame_path: String,
	text_color: Color,
	font_size: int,
	base_tint: Color,
	hover_tint: Color,
	on_pressed: Callable
) -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(BUTTON_WIDTH, BUTTON_HEIGHT)
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var frame := TextureRect.new()
	frame.texture = load(frame_path)
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode = TextureRect.STRETCH_SCALE
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.modulate = base_tint
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(frame)

	var button := Button.new()
	button.name = "MenuButton"
	button.text = text_value
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	button.add_theme_font_override("font", UiTheme.sans("bold") if font_size >= 20 else UiTheme.sans("medium"))
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", text_color)
	button.add_theme_color_override("font_hover_color", Color("fff5df"))
	button.add_theme_color_override("font_pressed_color", Color("fff5df"))
	button.add_theme_color_override("font_focus_color", Color("fff5df"))
	button.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	button.add_theme_constant_override("shadow_offset_x", 0)
	button.add_theme_constant_override("shadow_offset_y", 2)
	button.add_theme_constant_override("shadow_outline_size", 5)
	button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	button.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	button.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.add_theme_stylebox_override("disabled", StyleBoxEmpty.new())
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.mouse_filter = Control.MOUSE_FILTER_STOP

	var apply := func(tint: Color) -> void:
		frame.modulate = tint
	button.mouse_entered.connect(func(): apply.call(hover_tint))
	button.mouse_exited.connect(func(): apply.call(hover_tint if button.has_focus() else base_tint))
	button.focus_entered.connect(func(): apply.call(hover_tint))
	button.focus_exited.connect(func(): apply.call(hover_tint if button.is_hovered() else base_tint))
	button.button_down.connect(func(): apply.call(hover_tint))
	button.button_up.connect(func(): apply.call(hover_tint))
	button.pressed.connect(on_pressed)
	holder.add_child(button)
	return holder

func _gap(height: float) -> Control:
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0.0, height)
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.set_meta("ui_spacer", true)
	return spacer

func _add_text_shadow(label: Label, outline: int, color: Color) -> void:
	label.add_theme_color_override("font_shadow_color", color)
	label.add_theme_constant_override("shadow_offset_x", 0)
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.add_theme_constant_override("shadow_outline_size", outline)
