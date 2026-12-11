class_name IntroView
extends Control

## Continuous cinematic opening. A short title card gives way to a single
## credits sequence: four game backdrops crossfade behind a vertical column
## of factual text, with a small changing scene title at the bottom.
##
## The text scrolls without perspective. A visible speed button cycles
## ×1 → ×2 → ×4 and holding Space or the left mouse button adds a temporary
## boost. The same multiplier drives the text, the Ken Burns move and the
## scene crossfades. `finished` is emitted exactly once.

signal finished

enum Phase { TITLE, CREDITS, CLOSING }

const SCREEN := Vector2(1280.0, 720.0)
const TEXT_WIDTH := 820.0
const TEXT_X := 230.0
const TEXT_COLUMN_TOP := 140.0
const TEXT_AREA_HEIGHT := 580.0

const CREDITS_START_Y := 380.0
const CREDITS_SPEED := 27.0
const TEXT_TOP_FADE := 100.0
const TEXT_BOTTOM_FADE := 240.0

const SCENE_FADE := 0.8
const SCENE_ZOOM := 1.06
const TITLE_FADE_IN := 1.0
const TITLE_HOLD := 0.8
const CLOSE_FADE := 0.7
const HOLD_BOOST := 2.0
const MAX_SPEED := 8.0

## Additive veil used behind the title and, very faintly, over the scenes.
## Two slow diagonal sweeps of cyan, amber and violet, no stars or particles.
const LIGHT_BANDS_SHADER := """
shader_type canvas_item;
render_mode blend_add;

uniform float intensity = 1.0;
uniform float phase = 0.0;

float soft_band(float value, float center, float width) {
	float d = (value - center) / width;
	return exp(-d * d);
}

void fragment() {
	vec2 uv = UV;
	vec2 p = uv - vec2(0.5);
	float d = length(p);
	float t = TIME;

	vec3 cyan = vec3(0.435, 0.816, 0.760);
	vec3 amber = vec3(0.851, 0.643, 0.255);
	vec3 violet = vec3(0.702, 0.580, 0.863);

	// Ambient ring: always on, breathing slowly. Cyan on the left, violet
	// on the right, amber low; the middle stays quiet enough for text.
	float ring = exp(-pow((d - 0.40) / 0.34, 2.0));
	float fill = exp(-d * d * 2.6);
	vec3 ambient_tint = mix(cyan, violet, smoothstep(0.10, 0.90, uv.x));
	ambient_tint = mix(ambient_tint, amber, smoothstep(0.35, 0.95, uv.y) * 0.75);
	float breathe = 0.13 + 0.04 * sin(t * 0.075 + phase);
	vec3 light = ambient_tint * (ring * breathe + fill * 0.055);

	// Three slow diagonal sweeps. Their offsets keep at least one band
	// crossing the screen while the ambient ring holds the rest.
	float axis_a = uv.x * 0.78 + uv.y * 0.42;
	float axis_b = (1.0 - uv.x) * 0.72 + uv.y * 0.30;
	float axis_c = uv.x * 0.50 - uv.y * 0.55 + 0.50;
	float sweep = t * 0.016;
	float center_a = mod(sweep + phase * 0.31, 1.0) * 1.70 - 0.35;
	float center_b = mod(sweep + phase * 0.57 + 0.34, 1.0) * 1.70 - 0.35;
	float center_c = mod(sweep + phase * 0.83 + 0.68, 1.0) * 1.70 - 0.35;

	float pulse = 0.86 + 0.14 * sin(t * 0.11 + phase * 1.7);
	float core_a = soft_band(axis_a, center_a, 0.12);
	float halo_a = soft_band(axis_a, center_a, 0.38);
	float core_b = soft_band(axis_b, center_b, 0.11);
	float halo_b = soft_band(axis_b, center_b, 0.36);
	float core_c = soft_band(axis_c, center_c, 0.13);
	float halo_c = soft_band(axis_c, center_c, 0.40);

	light += cyan * (core_a * 0.24 + halo_a * 0.085);
	light += amber * (core_b * 0.21 + halo_b * 0.080);
	light += violet * (core_c * 0.19 + halo_c * 0.075);
	light *= pulse * intensity;

	// Keep the middle calm for the crawl and the text panels.
	float edge = smoothstep(0.06, 0.52, d);
	light *= mix(0.58, 1.0, edge);

	// Very faint horizontal scan, barely there.
	light *= 0.95 + 0.05 * sin(uv.y * 900.0 + t * 0.55);

	COLOR = vec4(light, 1.0);
}
"""

## Soft dark column in which the credits text sits. Transparent at the
## sides so the scenery stays visible, and faded at the top and bottom.
const COLUMN_SHADER := """
shader_type canvas_item;

uniform float strength = 0.50;

void fragment() {
	float x = smoothstep(0.0, 0.24, UV.x) * (1.0 - smoothstep(0.76, 1.0, UV.x));
	float y = smoothstep(0.0, 0.20, UV.y) * (1.0 - smoothstep(0.80, 1.0, UV.y));
	COLOR = vec4(0.008, 0.010, 0.014, strength * x * y);
}
"""

## Fades the glyphs themselves, never a dark strip behind the text.
const TEXT_FADE_SHADER := """
shader_type canvas_item;

uniform float screen_h = 720.0;
uniform float fade_top_start = 140.0;
uniform float fade_top_end = 240.0;
uniform float fade_bottom_start = 480.0;
uniform float fade_bottom_end = 720.0;

void fragment() {
	vec4 col = texture(TEXTURE, UV);
	float y = SCREEN_UV.y * screen_h;
	float a = smoothstep(fade_top_start, fade_top_end, y)
		* (1.0 - smoothstep(fade_bottom_start, fade_bottom_end, y));
	col.a *= a;
	COLOR = col;
}
"""

var _crawl_text := ""
var _scenes: Array[Dictionary] = []

var _phase: int = Phase.TITLE
var _built := false
var _started := false
var _closing := false
var _emitted := false

var _base_speed := 1
var _holding := false
var _scrolled := 0.0
var _scroll_distance := 1.0
var _current_scene := -1
var _current_layer: Control = null
var _current_image: TextureRect = null

var _fades: Array[Tween] = []
var _title_tween: Tween = null

var _scrim: ColorRect = null
var _bottom_fade: TextureRect = null
var _scene_header_bg: TextureRect = null
var _scene_header: Control = null
var _text_fade_material: ShaderMaterial = null
var _light_shader: Shader
var _title_layer: Control
var _credits_root: Control
var _scene_root: Control
var _text_column: Control
var _credits_label: RichTextLabel
var _scene_overline: Label
var _scene_title: Label
var _dots: Array[PanelContainer] = []
var _controls: Control
var _speed_button: Button
var _skip_button: Button
var _fade_layer: ColorRect

# ---------------------------------------------------------------------------
# Public API
# ---------------------------------------------------------------------------

func setup(data: Dictionary) -> void:
	_crawl_text = str(data.get("crawl", ""))
	_scenes.clear()
	var raw: Variant = data.get("scenes", [])
	if raw is Array:
		for item: Variant in raw:
			if item is Dictionary:
				var scene: Dictionary = item
				_scenes.append(scene)
	_build()
	_built = true
	if is_inside_tree():
		_start_intro()

func _ready() -> void:
	if _built:
		_start_intro()

func _start_intro() -> void:
	if _started or not _built:
		return
	_started = true
	_start_title()

# ---------------------------------------------------------------------------
# Build
# ---------------------------------------------------------------------------

func _build() -> void:
	UiTheme.clear(self)
	_scrim = null
	_bottom_fade = null
	_scene_header_bg = null
	_scene_header = null
	_text_fade_material = null
	_dots.clear()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	if not resized.is_connected(_relayout):
		resized.connect(_relayout)

	_build_space()
	_build_title_layer()
	_build_credits_root()
	_build_controls()
	_build_fade_layer()

	_make_click_through(_title_layer)
	_make_click_through(_credits_root)
	_relayout()

func _build_space() -> void:
	_light_shader = Shader.new()
	_light_shader.code = LIGHT_BANDS_SHADER

	var base := ColorRect.new()
	base.color = Color("05070a")
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(base)

	add_child(_build_light_veil(1.0, 0.0))

func _build_title_layer() -> void:
	_title_layer = Control.new()
	_title_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_title_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_layer.modulate = Color(1.0, 1.0, 1.0, 0.0)
	add_child(_title_layer)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_layer.add_child(center)

	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 12)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(column)

	var title := UiTheme.label("PETRIKOR", 104, Color("f6ecd6"), "black")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.04, 0.9))
	title.add_theme_constant_override("outline_size", 8)
	title.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.65))
	title.add_theme_constant_override("shadow_offset_x", 0)
	title.add_theme_constant_override("shadow_offset_y", 4)
	column.add_child(title)

	var subtitle := UiTheme.label("AURORE · 2099", 21, UiTheme.TEXT_DIM, "medium")
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(subtitle)

	var rule := ColorRect.new()
	rule.color = Color(UiTheme.AMBER.r, UiTheme.AMBER.g, UiTheme.AMBER.b, 0.75)
	rule.custom_minimum_size = Vector2(132, 2)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(rule)

func _build_credits_root() -> void:
	_credits_root = Control.new()
	_credits_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_credits_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_credits_root.modulate = Color(1.0, 1.0, 1.0, 0.0)
	add_child(_credits_root)

	_scene_root = Control.new()
	_scene_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scene_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_credits_root.add_child(_scene_root)

	var column_shader := Shader.new()
	column_shader.code = COLUMN_SHADER
	var scrim_material := ShaderMaterial.new()
	scrim_material.shader = column_shader
	_scrim = ColorRect.new()
	_scrim.material = scrim_material
	_scrim.color = Color(1.0, 1.0, 1.0, 1.0)
	_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_credits_root.add_child(_scrim)

	_text_column = Control.new()
	_text_column.position = Vector2(TEXT_X, TEXT_COLUMN_TOP)
	_text_column.size = Vector2(TEXT_WIDTH, TEXT_AREA_HEIGHT)
	_text_column.clip_contents = true
	_text_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_credits_root.add_child(_text_column)

	_credits_label = RichTextLabel.new()
	_credits_label.bbcode_enabled = true
	_credits_label.fit_content = false
	_credits_label.scroll_active = false
	_credits_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_credits_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_credits_label.position = Vector2(0.0, CREDITS_START_Y - TEXT_COLUMN_TOP)
	_credits_label.size = Vector2(TEXT_WIDTH, SCREEN.y)
	_credits_label.text = _compose_credits()
	_credits_label.add_theme_font_override("normal_font", UiTheme.serif("regular"))
	_credits_label.add_theme_font_override("bold_font", UiTheme.serif("bold"))
	_credits_label.add_theme_font_size_override("normal_font_size", 27)
	_credits_label.add_theme_font_size_override("bold_font_size", 27)
	_credits_label.add_theme_color_override("default_color", UiTheme.TEXT)
	_credits_label.add_theme_constant_override("line_separation", 16)
	_credits_label.add_theme_stylebox_override("normal", StyleBoxEmpty.new())

	var fade_shader := Shader.new()
	fade_shader.code = TEXT_FADE_SHADER
	_text_fade_material = ShaderMaterial.new()
	_text_fade_material.shader = fade_shader
	_text_fade_material.set_shader_parameter("screen_h", SCREEN.y)
	_text_fade_material.set_shader_parameter("fade_top_start", TEXT_COLUMN_TOP)
	_text_fade_material.set_shader_parameter("fade_top_end", TEXT_COLUMN_TOP + TEXT_TOP_FADE)
	_text_fade_material.set_shader_parameter("fade_bottom_start", SCREEN.y - TEXT_BOTTOM_FADE)
	_text_fade_material.set_shader_parameter("fade_bottom_end", SCREEN.y)
	_credits_label.material = _text_fade_material
	_text_column.add_child(_credits_label)

	_bottom_fade = _build_bottom_fade()
	_credits_root.add_child(_bottom_fade)
	_scene_header_bg = _build_scene_header_backdrop()
	_credits_root.add_child(_scene_header_bg)
	_build_scene_header()

func _build_bottom_fade() -> TextureRect:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0.004, 0.005, 0.008, 0.0))
	gradient.set_color(1, Color(0.004, 0.005, 0.008, 0.88))

	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_from = Vector2(0.5, 0.0)
	texture.fill_to = Vector2(0.5, 1.0)
	texture.width = 8
	texture.height = 256

	var rect := TextureRect.new()
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.position = Vector2(0.0, SCREEN.y - 280.0)
	rect.size = Vector2(SCREEN.x, 280.0)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect

func _build_scene_header_backdrop() -> TextureRect:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0.004, 0.005, 0.008, 0.64))
	gradient.set_color(1, Color(0.004, 0.005, 0.008, 0.0))

	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.18, 0.20)
	texture.fill_to = Vector2(1.0, 1.0)
	texture.width = 256
	texture.height = 128

	var rect := TextureRect.new()
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.position = Vector2(0.0, 0.0)
	rect.size = Vector2(640.0, 240.0)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect

func _build_scene_header() -> void:
	var header := Control.new()
	header.position = Vector2(48.0, 54.0)
	header.size = Vector2(560.0, 130.0)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_credits_root.add_child(header)
	_scene_header = header

	var align := VBoxContainer.new()
	align.position = Vector2(0.0, 0.0)
	align.size = Vector2(560.0, 130.0)
	align.add_theme_constant_override("separation", 6)
	align.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(align)

	_scene_overline = UiTheme.overline("", UiTheme.AMBER)
	_scene_overline.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_scene_overline.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
	_scene_overline.add_theme_constant_override("shadow_offset_y", 1)
	_scene_overline.add_theme_constant_override("shadow_outline_size", 2)
	align.add_child(_scene_overline)

	_scene_title = Label.new()
	_scene_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_scene_title.add_theme_font_override("font", UiTheme.serif("regular"))
	_scene_title.add_theme_font_size_override("font_size", 30)
	_scene_title.add_theme_color_override("font_color", UiTheme.TEXT)
	_scene_title.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
	_scene_title.add_theme_constant_override("shadow_offset_y", 2)
	_scene_title.add_theme_constant_override("shadow_outline_size", 3)
	_scene_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	align.add_child(_scene_title)

	var dots := HBoxContainer.new()
	dots.alignment = BoxContainer.ALIGNMENT_BEGIN
	dots.add_theme_constant_override("separation", 6)
	dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	align.add_child(dots)

	for i in range(_scenes.size()):
		var dot := PanelContainer.new()
		dot.custom_minimum_size = Vector2(7, 7)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dots.add_child(dot)
		_dots.append(dot)

func _build_controls() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	margin.offset_left = -390.0
	margin.offset_top = 16.0
	margin.offset_right = -16.0
	margin.offset_bottom = 62.0
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margin)
	_controls = margin

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(row)

	var speed_label := UiTheme.overline("Vitesse", UiTheme.TEXT_MUTED)
	speed_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	speed_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(speed_label)

	_speed_button = _build_speed_button()
	row.add_child(_speed_button)

	_skip_button = UiTheme.ghost_button("PASSER L'INTRO", 12)
	_skip_button.custom_minimum_size = Vector2(190, 46)
	_skip_button.focus_mode = Control.FOCUS_NONE
	_skip_button.pressed.connect(_close_intro)
	row.add_child(_skip_button)

func _build_speed_button() -> Button:
	var button := Button.new()
	button.text = "×1"
	button.custom_minimum_size = Vector2(68, 46)
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_override("font", UiTheme.sans("bold"))
	button.add_theme_font_size_override("font_size", 15)
	button.add_theme_stylebox_override("normal", UiTheme.button_style(UiTheme.SURFACE_2, UiTheme.AMBER, UiTheme.AMBER))
	button.add_theme_stylebox_override("hover", UiTheme.button_style(UiTheme.SURFACE_3, UiTheme.GOLD, UiTheme.GOLD))
	button.add_theme_stylebox_override("pressed", UiTheme.button_style(UiTheme.SURFACE_3, UiTheme.GOLD, UiTheme.GOLD))
	button.add_theme_color_override("font_color", UiTheme.AMBER)
	button.add_theme_color_override("font_hover_color", UiTheme.GOLD)
	button.add_theme_color_override("font_pressed_color", UiTheme.GOLD)
	button.tooltip_text = "Maintenir le doigt pour accélérer" if UiTheme.is_touch() else "Maintenir Espace ou clic pour accélérer"
	button.pressed.connect(_cycle_speed)
	return button

func _build_fade_layer() -> void:
	_fade_layer = ColorRect.new()
	_fade_layer.color = Color(0.0, 0.0, 0.0, 1.0)
	_fade_layer.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_fade_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade_layer)

# ---------------------------------------------------------------------------
# Title card
# ---------------------------------------------------------------------------

func _start_title() -> void:
	_phase = Phase.TITLE
	_title_layer.visible = true
	_title_layer.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_title_tween = create_tween()
	_title_tween.tween_property(_title_layer, "modulate:a", 1.0, TITLE_FADE_IN)
	_title_tween.tween_interval(TITLE_HOLD)
	_title_tween.tween_callback(_on_title_done)

func _on_title_done() -> void:
	_title_tween = null
	_start_credits()

func _start_credits() -> void:
	if _closing or _phase != Phase.TITLE:
		return
	_phase = Phase.CREDITS
	if _title_tween != null:
		_title_tween.kill()
		_title_tween = null

	_credits_root.modulate = Color(1.0, 1.0, 1.0, 0.0)
	# One frame lets the RichTextLabel measure its content even when the
	# player skipped the title on the very first frame.
	await get_tree().process_frame
	if _closing or _phase != Phase.CREDITS:
		return

	var col_w := _text_column.size.x if _text_column != null and _text_column.size.x > 0.0 else TEXT_WIDTH
	var content_h: float = maxf(float(_credits_label.get_content_height()), 200.0)
	_credits_label.size = Vector2(col_w, content_h)
	_credits_label.position = Vector2(0.0, CREDITS_START_Y - TEXT_COLUMN_TOP)
	_scroll_distance = (CREDITS_START_Y - TEXT_COLUMN_TOP) + content_h
	_scrolled = 0.0
	_current_scene = -1

	_set_scene(0, true)
	_update_scene_panel(0)

	var fade := create_tween()
	fade.tween_property(_credits_root, "modulate:a", 1.0, SCENE_FADE)
	fade.tween_callback(_hide_title)
	fade.set_speed_scale(_effective_speed())
	_fades.append(fade)

func _hide_title() -> void:
	if _title_layer != null:
		_title_layer.visible = false

# ---------------------------------------------------------------------------
# Credits
# ---------------------------------------------------------------------------

func _process(delta: float) -> void:
	_refresh_fades()
	if _phase != Phase.CREDITS or _closing:
		return

	var effective := _effective_speed()
	_scrolled += CREDITS_SPEED * effective * delta
	var progress := clampf(_scrolled / maxf(_scroll_distance, 1.0), 0.0, 1.0)
	_credits_label.position.y = (CREDITS_START_Y - TEXT_COLUMN_TOP) - _scrolled

	var count := maxi(_scenes.size(), 1)
	var index := clampi(int(progress * float(count)), 0, maxi(_scenes.size() - 1, 0))
	if index != _current_scene:
		_set_scene(index, false)
		_update_scene_panel(index)

	_update_ken_burns(progress)
	if progress >= 1.0:
		_close_intro()

func _set_scene(index: int, instant: bool) -> void:
	if index < 0 or index >= _scenes.size():
		return
	if index == _current_scene:
		return
	_current_scene = index
	var data: Dictionary = _scenes[index]

	var layer := Control.new()
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.modulate = Color(1.0, 1.0, 1.0, 1.0) if instant else Color(1.0, 1.0, 1.0, 0.0)
	_scene_root.add_child(layer)

	var image := TextureRect.new()
	var path := str(data.get("image", ""))
	if not path.is_empty() and ResourceLoader.exists(path):
		var resource: Resource = load(path)
		if resource is Texture2D:
			image.texture = resource as Texture2D
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vp := UiTheme.viewport_size(self)
	image.pivot_offset = vp * 0.5
	layer.add_child(image)
	_current_image = image

	var shade := ColorRect.new()
	shade.color = Color(0.015, 0.016, 0.020, 0.16)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(shade)

	layer.add_child(_build_light_veil(0.22, float(index) * 0.73))

	var previous := _current_layer
	_current_layer = layer
	if previous != null and is_instance_valid(previous):
		var out := create_tween()
		out.tween_property(previous, "modulate:a", 0.0, SCENE_FADE)
		out.tween_callback(previous.queue_free)
		out.set_speed_scale(_effective_speed())
		_fades.append(out)

	if not instant:
		var fade := create_tween()
		fade.tween_property(layer, "modulate:a", 1.0, SCENE_FADE)
		fade.set_speed_scale(_effective_speed())
		_fades.append(fade)

func _update_scene_panel(index: int) -> void:
	if index < 0 or index >= _scenes.size():
		return
	var data: Dictionary = _scenes[index]
	_scene_overline.text = str(data.get("overline", "")).to_upper()
	_scene_title.text = str(data.get("title", ""))
	for i in range(_dots.size()):
		var style := StyleBoxFlat.new()
		style.bg_color = UiTheme.AMBER if i == index else UiTheme.LINE
		style.set_corner_radius_all(4)
		_dots[i].add_theme_stylebox_override("panel", style)

func _update_ken_burns(progress: float) -> void:
	if _current_image == null or not is_instance_valid(_current_image) or _scenes.is_empty():
		return
	var count := _scenes.size()
	var span := 1.0 / float(count)
	var local := clampf((progress - float(_current_scene) * span) / span, 0.0, 1.0)
	var zoom := 1.0 + (SCENE_ZOOM - 1.0) * local
	_current_image.scale = Vector2(zoom, zoom)

func _refresh_fades() -> void:
	var effective := _effective_speed()
	for i in range(_fades.size() - 1, -1, -1):
		var tween: Tween = _fades[i]
		if tween.is_valid():
			tween.set_speed_scale(effective)
		else:
			_fades.remove_at(i)

func _effective_speed() -> float:
	var speed := float(_base_speed)
	if _holding:
		speed *= HOLD_BOOST
	return minf(speed, MAX_SPEED)

func _cycle_speed() -> void:
	if _closing:
		return
	_base_speed = 1 if _base_speed >= 4 else _base_speed * 2
	_speed_button.text = "×%d" % _base_speed

# ---------------------------------------------------------------------------
# Text composition and gradients
# ---------------------------------------------------------------------------

func _compose_credits() -> String:
	return "[center]" + _crawl_text + "[/center]"

func _build_light_veil(strength: float, offset: float) -> ColorRect:
	var material := ShaderMaterial.new()
	material.shader = _light_shader
	material.set_shader_parameter("intensity", strength)
	material.set_shader_parameter("phase", offset)

	var veil := ColorRect.new()
	veil.material = material
	veil.color = Color(1.0, 1.0, 1.0, 1.0)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return veil

# ---------------------------------------------------------------------------
# End of sequence
# ---------------------------------------------------------------------------

func _close_intro() -> void:
	if _closing:
		return
	_closing = true
	_phase = Phase.CLOSING
	_holding = false
	if _title_tween != null:
		_title_tween.kill()
		_title_tween = null
	for tween in _fades:
		if tween.is_valid():
			tween.kill()
	_fades.clear()
	if _controls != null:
		_controls.visible = false

	var fade := create_tween()
	fade.tween_property(_fade_layer, "modulate:a", 1.0, CLOSE_FADE)
	fade.tween_callback(_emit_finished)

func _emit_finished() -> void:
	if _emitted:
		return
	_emitted = true
	finished.emit()

# ---------------------------------------------------------------------------
# Input
# ---------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if _closing:
		_holding = false
		return
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.button_index != MOUSE_BUTTON_LEFT:
			return
		if mouse.pressed:
			_holding = false
			if _over_controls(mouse.position):
				return
			if _phase == Phase.TITLE:
				_start_credits()
			_holding = true
		else:
			_holding = false
	elif event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_holding = false
			if _over_controls(touch.position):
				return
			if _phase == Phase.TITLE:
				_start_credits()
			_holding = true
		else:
			_holding = false
	elif event is InputEventKey:
		var key := event as InputEventKey
		if key.keycode != KEY_SPACE:
			return
		if key.pressed and not key.echo:
			if _phase == Phase.TITLE:
				_start_credits()
			_holding = true
		elif not key.pressed:
			_holding = false

func _over_controls(pos: Vector2) -> bool:
	if _speed_button != null and _speed_button.is_visible_in_tree() and _speed_button.get_global_rect().has_point(pos):
		return true
	if _skip_button != null and _skip_button.is_visible_in_tree() and _skip_button.get_global_rect().has_point(pos):
		return true
	return false

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_holding = false

func _relayout() -> void:
	var vp := UiTheme.viewport_size(self)
	var insets := UiTheme.safe_insets(self)
	var col_width := minf(TEXT_WIDTH, vp.x - float(insets.get("left", 0) + insets.get("right", 0)) - 96.0)
	col_width = maxf(col_width, 520.0)
	var col_top := TEXT_COLUMN_TOP + float(insets.get("top", 0)) * 0.5
	var col_height := maxf(vp.y - col_top, 360.0)
	if _text_column != null:
		_text_column.position = Vector2((vp.x - col_width) * 0.5, col_top)
		_text_column.size = Vector2(col_width, col_height)
	if _credits_label != null:
		_credits_label.size.x = col_width
	if _text_fade_material != null:
		_text_fade_material.set_shader_parameter("screen_h", vp.y)
		_text_fade_material.set_shader_parameter("fade_top_start", col_top)
		_text_fade_material.set_shader_parameter("fade_top_end", col_top + TEXT_TOP_FADE)
		_text_fade_material.set_shader_parameter("fade_bottom_start", vp.y - TEXT_BOTTOM_FADE)
		_text_fade_material.set_shader_parameter("fade_bottom_end", vp.y)
	if _bottom_fade != null:
		_bottom_fade.position = Vector2(0.0, vp.y - 280.0)
		_bottom_fade.size = Vector2(vp.x, 280.0)
	if _scene_header != null:
		_scene_header.position = Vector2(48.0 + float(insets.get("left", 0)), 54.0 + float(insets.get("top", 0)))
	if _scene_header_bg != null:
		_scene_header_bg.position = Vector2(float(insets.get("left", 0)), float(insets.get("top", 0)))
	if _controls != null:
		var right_m := 16.0 + float(insets.get("right", 0))
		var top_m := 16.0 + float(insets.get("top", 0))
		_controls.offset_right = -right_m
		_controls.offset_top = top_m
		_controls.offset_left = -(right_m + 390.0)
		_controls.offset_bottom = top_m + 52.0
	if _current_image != null and is_instance_valid(_current_image):
		_current_image.pivot_offset = vp * 0.5

## Compatibility with the screenshot tour and older callers.
func _advance_phase() -> void:
	if _closing:
		return
	if _phase == Phase.TITLE:
		_start_credits()
	elif _phase == Phase.CREDITS:
		_close_intro()

func _make_click_through(node: Node) -> void:
	for child in node.get_children():
		if child is Button:
			continue
		if child is Control:
			(child as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		_make_click_through(child)
