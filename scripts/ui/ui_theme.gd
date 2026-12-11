class_name UiTheme
extends RefCounted

## Petrikor visual language: a calm, flat technical instrument.
## Dark surfaces, one accent per meaning, humanist sans for reading,
## monospace only for numbers and labels. No glow, no noise, no clutter.

const BG := Color("0c0a08")
const BG_2 := Color("14110d")
const SURFACE := Color("1a1611")
const SURFACE_2 := Color("221c15")
const SURFACE_3 := Color("2a2219")
const LINE := Color("4a3a24")
const LINE_SOFT := Color("2e2418")

const TEXT := Color("f0e7d6")
const TEXT_DIM := Color("c3b49a")
const TEXT_MUTED := Color("a3917a")

const AMBER := Color("d9a441")
const CYAN := Color("6fd0c2")
const RED := Color("e06a4c")
const GREEN := Color("8fbf6a")
const PURPLE := Color("b394dc")
const GOLD := Color("e8c877")

const SANS_DIR := "res://assets/fonts/"
static var _fonts: Dictionary = {}
static var force_mobile := false

static func is_mobile() -> bool:
	return force_mobile or OS.has_feature("android") or OS.has_feature("ios") or OS.has_feature("mobile")

static func is_touch() -> bool:
	return is_mobile() or DisplayServer.is_touchscreen_available()

static func viewport_size(control: Control = null) -> Vector2:
	if control != null and control.is_inside_tree():
		var rect := control.get_viewport_rect().size
		if rect.x > 1.0 and rect.y > 1.0:
			return rect
	var loop := Engine.get_main_loop()
	if loop is SceneTree and (loop as SceneTree).root != null:
		var root_size := (loop as SceneTree).root.get_visible_rect().size
		if root_size.x > 1.0 and root_size.y > 1.0:
			return root_size
	return Vector2(1280.0, 720.0)

## Logical safe-area insets (notches / rounded corners / gesture bar) in UI coordinates.
static func safe_insets(control: Control = null) -> Dictionary:
	var vp := viewport_size(control)
	var out := { "left": 0.0, "top": 0.0, "right": 0.0, "bottom": 0.0 }
	if DisplayServer.get_name() == "headless" or not is_mobile():
		return out
	var win_size := Vector2(DisplayServer.window_get_size())
	if win_size.x <= 1.0 or win_size.y <= 1.0:
		return out
	var safe := Rect2(DisplayServer.get_display_safe_area())
	if safe.size.x <= 1.0 or safe.size.y <= 1.0:
		return out
	var sx: float = vp.x / win_size.x
	var sy: float = vp.y / win_size.y
	out["left"] = clampf(safe.position.x * sx, 0.0, 48.0)
	out["top"] = clampf(safe.position.y * sy, 0.0, 32.0)
	out["right"] = clampf((win_size.x - safe.end.x) * sx, 0.0, 48.0)
	out["bottom"] = clampf((win_size.y - safe.end.y) * sy, 0.0, 32.0)
	return out

static func apply_safe_margins(margin: MarginContainer, base_left: int, base_top: int, base_right: int, base_bottom: int) -> void:
	var insets := safe_insets(margin)
	margin.add_theme_constant_override("margin_left", base_left + int(round(float(insets["left"]))))
	margin.add_theme_constant_override("margin_top", base_top + int(round(float(insets["top"]))))
	margin.add_theme_constant_override("margin_right", base_right + int(round(float(insets["right"]))))
	margin.add_theme_constant_override("margin_bottom", base_bottom + int(round(float(insets["bottom"]))))

static func sans(weight: String = "regular") -> FontFile:
	var key := "sans_" + weight
	if _fonts.has(key):
		return _fonts[key]
	var files := {
		"regular": "NotoSans-Regular.ttf",
		"medium": "NotoSans-Bold.ttf",
		"bold": "NotoSans-Bold.ttf",
		"black": "NotoSansDisplay-Bold.ttf",
	}
	var loaded: FontFile = load(SANS_DIR + files.get(weight, files["regular"]))
	_fonts[key] = loaded
	return loaded

static func serif(weight: String = "regular") -> FontFile:
	var key := "serif_" + weight
	if _fonts.has(key):
		return _fonts[key]
	var files := {
		"regular": "NotoSerif-Regular.ttf",
		"bold": "NotoSerif-Bold.ttf",
	}
	var loaded: FontFile = load(SANS_DIR + files.get(weight, files["regular"]))
	_fonts[key] = loaded
	return loaded

static func mono(weight: String = "regular") -> FontFile:
	var key := "mono_" + weight
	if _fonts.has(key):
		return _fonts[key]
	var files := {
		"regular": "JetBrainsMonoNLNerdFont-Regular.ttf",
		"medium": "JetBrainsMonoNLNerdFont-Medium.ttf",
		"bold": "JetBrainsMonoNLNerdFont-Bold.ttf",
	}
	var loaded: FontFile = load(SANS_DIR + files.get(weight, files["regular"]))
	_fonts[key] = loaded
	return loaded

# ---------------------------------------------------------------------------
# Theme
# ---------------------------------------------------------------------------

static func build_theme() -> Theme:
	var theme := Theme.new()
	theme.default_font = sans("regular")
	theme.default_font_size = 14
	theme.set_color("font_color", "Label", TEXT)

	theme.set_stylebox("normal", "Button", button_style(SURFACE_2, LINE, TEXT))
	theme.set_stylebox("hover", "Button", button_style(SURFACE_3, TEXT_DIM, TEXT))
	theme.set_stylebox("pressed", "Button", button_style(SURFACE_3, AMBER, AMBER))
	theme.set_stylebox("disabled", "Button", button_style(SURFACE, LINE_SOFT, TEXT_MUTED))
	theme.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	theme.set_color("font_color", "Button", TEXT)
	theme.set_color("font_hover_color", "Button", TEXT)
	theme.set_color("font_pressed_color", "Button", AMBER)
	theme.set_color("font_disabled_color", "Button", TEXT_MUTED)
	theme.set_font("font", "Button", sans("medium"))
	theme.set_font_size("font_size", "Button", 14)

	theme.set_stylebox("panel", "PanelContainer", panel_style())
	theme.set_stylebox("panel", "Panel", panel_style())
	theme.set_stylebox("background", "ProgressBar", bar_bg())
	theme.set_stylebox("fill", "ProgressBar", bar_fill(CYAN))

	theme.set_color("font_color", "RichTextLabel", TEXT)
	theme.set_font("normal_font", "RichTextLabel", sans("regular"))
	theme.set_font("bold_font", "RichTextLabel", sans("bold"))

	# Native tooltips are deliberately small: a quiet dark card, 11 px, tight
	# margins. Long-form information belongs in the side preview panel instead
	# of a giant popup over the table.
	var tip_style := panel_style(SURFACE_2, LINE, 1, 5)
	tip_style.content_margin_left = 10
	tip_style.content_margin_right = 10
	tip_style.content_margin_top = 7
	tip_style.content_margin_bottom = 7
	theme.set_stylebox("panel", "TooltipPanel", tip_style)
	theme.set_color("font_color", "TooltipLabel", TEXT)
	theme.set_font("font", "TooltipLabel", sans("regular"))
	theme.set_font_size("font_size", "TooltipLabel", 11)

	# Scrollbars must be visible on the dark surfaces: a thin, quiet rail with a
	# brighter grabber so long lists (forge, rules, deck) still read as scrollable.
	for axis in ["VScrollBar", "HScrollBar"]:
		var grab := StyleBoxFlat.new()
		grab.bg_color = Color(TEXT_MUTED.r, TEXT_MUTED.g, TEXT_MUTED.b, 0.65)
		grab.set_corner_radius_all(5)
		grab.content_margin_left = 6
		grab.content_margin_right = 6
		grab.content_margin_top = 6
		grab.content_margin_bottom = 6
		var grab_hot := grab.duplicate() as StyleBoxFlat
		grab_hot.bg_color = Color(AMBER.r, AMBER.g, AMBER.b, 0.78)
		var scroll_bg := StyleBoxFlat.new()
		scroll_bg.bg_color = Color(LINE_SOFT.r, LINE_SOFT.g, LINE_SOFT.b, 0.45)
		scroll_bg.set_corner_radius_all(5)
		scroll_bg.content_margin_left = 6
		scroll_bg.content_margin_right = 6
		theme.set_stylebox("grabber", axis, grab)
		theme.set_stylebox("grabber_highlight", axis, grab_hot)
		theme.set_stylebox("grabber_pressed", axis, grab_hot)
		theme.set_stylebox("scroll", axis, scroll_bg)
	return theme

# ---------------------------------------------------------------------------
# Styles
# ---------------------------------------------------------------------------

static func panel_style(bg: Color = SURFACE, border: Color = LINE, width: int = 1, radius: int = 6) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	return style

static func button_style(bg: Color, border: Color, text_color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 9
	style.content_margin_bottom = 9
	return style

static func bar_bg() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("0a0f14")
	style.border_color = LINE_SOFT
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	return style

static func bar_fill(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(3)
	return style

# ---------------------------------------------------------------------------
# Text
# ---------------------------------------------------------------------------

static func label(text_value: String, size: int = 14, color: Color = TEXT, weight: String = "regular") -> Label:
	var node := Label.new()
	node.text = text_value
	node.add_theme_font_override("font", sans(weight))
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", color)
	return node

static func title(text_value: String, size: int = 26, color: Color = TEXT) -> Label:
	var node := Label.new()
	node.text = text_value
	node.add_theme_font_override("font", serif("bold"))
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", color)
	return node

static func heading(text_value: String, size: int = 17, color: Color = TEXT) -> Label:
	return label(text_value, size, color, "bold")

## Small uppercase label, used for panel headers and metadata.
static func overline(text_value: String, color: Color = TEXT_MUTED) -> Label:
	var node := label(text_value.to_upper(), 10, color, "bold")
	node.add_theme_constant_override("outline_size", 0)
	return node

static func number(value: String, size: int = 18, color: Color = TEXT) -> Label:
	var node := Label.new()
	node.text = value
	node.add_theme_font_override("font", mono("bold"))
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", color)
	return node

static func wrapped(text_value: String, size: int = 14, color: Color = TEXT_DIM, width: float = 0.0) -> Label:
	var node := label(text_value, size, color)
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if width > 0.0:
		node.custom_minimum_size = Vector2(width, 0)
	return node

## A bounded text block: never pushes its container, clips what does not fit.
static func text_block(text_value: String, size: int, color: Color, height: float, line_spacing: int = 2) -> RichTextLabel:
	var node := RichTextLabel.new()
	node.bbcode_enabled = false
	node.text = text_value
	node.fit_content = false
	node.scroll_active = false
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.add_theme_font_override("normal_font", sans("regular"))
	node.add_theme_font_size_override("normal_font_size", size)
	node.add_theme_color_override("default_color", color)
	node.add_theme_constant_override("line_separation", line_spacing)
	node.custom_minimum_size = Vector2(0, height)
	node.size_flags_vertical = Control.SIZE_EXPAND_FILL
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node

# ---------------------------------------------------------------------------
# Widgets
# ---------------------------------------------------------------------------

static func button(text_value: String, size: int = 14) -> Button:
	var node := Button.new()
	node.text = text_value
	node.add_theme_font_override("font", sans("medium"))
	node.add_theme_font_size_override("font_size", size)
	node.custom_minimum_size = Vector2(0, 44)
	node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return node

static func primary_button(text_value: String, size: int = 15) -> Button:
	var node := button(text_value.to_upper(), size)
	node.add_theme_font_override("font", sans("bold"))
	node.custom_minimum_size = Vector2(0, 54)
	var normal := button_style(AMBER, AMBER, Color("141a21"))
	normal.set_corner_radius_all(8)
	var hover := button_style(Color("ffc477"), Color("ffc477"), Color("141a21"))
	hover.set_corner_radius_all(8)
	node.add_theme_stylebox_override("normal", normal)
	node.add_theme_stylebox_override("hover", hover)
	node.add_theme_stylebox_override("pressed", hover)
	node.add_theme_color_override("font_color", Color("141a21"))
	node.add_theme_color_override("font_hover_color", Color("141a21"))
	node.add_theme_color_override("font_pressed_color", Color("141a21"))
	node.add_theme_color_override("font_disabled_color", Color("4a5560"))
	return node

static func ghost_button(text_value: String, size: int = 13) -> Button:
	var node := button(text_value, size)
	var normal := button_style(SURFACE, LINE_SOFT, TEXT_DIM)
	var hover := button_style(SURFACE_2, LINE, TEXT)
	node.add_theme_stylebox_override("normal", normal)
	node.add_theme_stylebox_override("hover", hover)
	node.add_theme_stylebox_override("pressed", hover)
	node.add_theme_color_override("font_color", TEXT_DIM)
	node.add_theme_color_override("font_hover_color", TEXT)
	return node

static func panel(bg: Color = SURFACE, border: Color = LINE) -> PanelContainer:
	var node := PanelContainer.new()
	node.add_theme_stylebox_override("panel", panel_style(bg, border))
	return node

static func card_panel(bg: Color = SURFACE) -> PanelContainer:
	var node := PanelContainer.new()
	node.add_theme_stylebox_override("panel", panel_style(bg, LINE, 1, 10))
	return node

## A section: header line + content, inside a flat surface. Returns the content VBox.
static func section(title_text: String, accent: Color = TEXT_MUTED) -> VBoxContainer:
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", panel_style(SURFACE, LINE, 1, 8))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	frame.add_child(column)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.add_child(overline(title_text, accent))
	head.add_child(spacer())
	column.add_child(head)
	return column

static func divider(color: Color = LINE, height: int = 1) -> ColorRect:
	var node := ColorRect.new()
	node.color = color
	node.custom_minimum_size = Vector2(0, height)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.set_meta("ui_spacer", true)
	return node

static func vdivider(color: Color = LINE, width: int = 1) -> ColorRect:
	var node := ColorRect.new()
	node.color = color
	node.custom_minimum_size = Vector2(width, 0)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.set_meta("ui_spacer", true)
	return node

static func spacer() -> Control:
	var node := Control.new()
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.set_meta("ui_spacer", true)
	return node

static func vspacer() -> Control:
	var node := Control.new()
	node.size_flags_vertical = Control.SIZE_EXPAND_FILL
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.set_meta("ui_spacer", true)
	return node

static func clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()

## Flat dark background with a faint technical grid. Quiet by design.
static func background(path: String = "") -> Control:
	var holder := Control.new()
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var base := ColorRect.new()
	base.color = BG
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(base)
	if not path.is_empty() and ResourceLoader.exists(path):
		var texture := TextureRect.new()
		texture.texture = load(path)
		texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		texture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		texture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		texture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture.modulate = Color(1.0, 0.82, 0.58, 0.20)
		holder.add_child(texture)
	var grid := GridOverlay.new()
	grid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(grid)
	return holder

static func hp_bar(value: int, maximum: int, color: Color = RED, width: int = 220) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.max_value = max(1, maximum)
	bar.value = value
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(width, 10)
	bar.add_theme_stylebox_override("background", bar_bg())
	bar.add_theme_stylebox_override("fill", bar_fill(color))
	return bar

static func badge(text_value: String, color: Color, size: int = 11) -> Control:
	var frame := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(color.r, color.g, color.b, 0.14)
	style.border_color = Color(color.r, color.g, color.b, 0.55)
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 2
	style.content_margin_bottom = 2
	frame.add_theme_stylebox_override("panel", style)
	frame.add_child(label(text_value, size, color, "medium"))
	return frame

# ---------------------------------------------------------------------------
# Domain colours
# ---------------------------------------------------------------------------

static func type_color(card_type: String) -> Color:
	match card_type:
		"model": return GOLD
		"upgrade": return PURPLE
		"tactic": return CYAN
		"enemy": return TEXT_DIM
	return TEXT_DIM

static func type_name(card_type: String) -> String:
	match card_type:
		"hardware": return "Matériel"
		"model": return "Modèle"
		"harness": return "Harnais"
		"service": return "Service"
		"optimization": return "Optimisation"
		"data": return "Donnée"
		"incident": return "Incident"
	return card_type.capitalize()

static func family_name(family: String) -> String:
	match family:
		"dense": return "Dense"
		"moe": return "MoE"
		"latent": return "Latent"
		"gofai": return "GOFAI"
	return "Neutre"

static func resource_color(resource: String) -> Color:
	match resource:
		"gpu": return AMBER
		"npu": return CYAN
		"cpu": return Color("c0b39c")
	return TEXT_DIM

## First meaningful letter of a name, skipping French articles.
static func initial_for(name: String) -> String:
	var value := name.strip_edges()
	for prefix in ["Le ", "La ", "Les ", "L'", "L’"]:
		if value.begins_with(prefix):
			value = value.substr(prefix.length())
			break
	if value.is_empty():
		value = name
	return value.substr(0, 1).to_upper()

static func resource_name(resource: String) -> String:
	match resource:
		"gpu": return "GPU"
		"npu": return "NPU"
		"cpu": return "CPU"
	return resource.to_upper()

## A thin technical grid, drawn once.
class GridOverlay extends Control:
	func _draw() -> void:
		var step := 48.0
		var color := Color(1.0, 0.86, 0.62, 0.03)
		var x := 0.0
		while x < size.x:
			draw_line(Vector2(x, 0), Vector2(x, size.y), color, 1.0)
			x += step
		var y := 0.0
		while y < size.y:
			draw_line(Vector2(0, y), Vector2(size.x, y), color, 1.0)
			y += step
