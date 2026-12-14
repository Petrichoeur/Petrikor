class_name CombatUi
extends RefCounted

## Small factory for the combat art set. Every texture lives in
## assets/ui/combat and is loaded once. StyleBoxTexture margins are given in
## source pixels and kept below the final drawn size by the callers.

const DIR := "res://assets/ui/combat/"
const CARD_ART: Dictionary = {
	"cost": "stat_cost",
	"attack": "stat_attack",
	"health": "stat_hp",
	"shield": "stat_armor",
}

static var _textures: Dictionary = {}
static var _octagon_shader: Shader = null

static func tex(asset: String) -> Texture2D:
	if _textures.has(asset):
		return _textures[asset]
	var path := DIR + asset + ".png"
	var texture: Texture2D = load(path) if ResourceLoader.exists(path) else null
	_textures[asset] = texture
	return texture

## Cropped view of a texture; used for the enemy header whose lower cables
## are not part of the visible panel.
static func atlas(asset: String, region: Rect2) -> AtlasTexture:
	var slice := AtlasTexture.new()
	slice.atlas = tex(asset)
	slice.region = region
	return slice

static func stylebox(asset: String, margins: Vector4, content: Vector4 = Vector4.ZERO, tint: Color = Color.WHITE, draw_center: bool = true) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = tex(asset)
	box.texture_margin_left = margins.x
	box.texture_margin_top = margins.y
	box.texture_margin_right = margins.z
	box.texture_margin_bottom = margins.w
	box.content_margin_left = content.x
	box.content_margin_top = content.y
	box.content_margin_right = content.z
	box.content_margin_bottom = content.w
	box.modulate_color = tint
	box.draw_center = draw_center
	return box

static func panel(asset: String, margins: Vector4, content: Vector4 = Vector4.ZERO, tint: Color = Color.WHITE, draw_center: bool = true) -> PanelContainer:
	var node := PanelContainer.new()
	node.add_theme_stylebox_override("panel", stylebox(asset, margins, content, tint, draw_center))
	return node

## Dark flat plate placed inside an ornate frame: text always sits on this,
## never directly on a gold border or a bevel.
static func backing(content: Vector4 = Vector4(8, 4, 8, 4), radius: int = 5) -> PanelContainer:
	var node := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.03, 0.025, 0.88)
	style.border_color = UiTheme.LINE_SOFT
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.content_margin_left = content.x
	style.content_margin_top = content.y
	style.content_margin_right = content.z
	style.content_margin_bottom = content.w
	node.add_theme_stylebox_override("panel", style)
	return node

## Clip a square portrait to the octagonal enemy socle.
static func octagon_material() -> ShaderMaterial:
	if _octagon_shader == null:
		_octagon_shader = Shader.new()
		_octagon_shader.code = """
shader_type canvas_item;
void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	float d = max(max(abs(uv.x), abs(uv.y)), (abs(uv.x) + abs(uv.y)) * 0.7071);
	if (d > 0.98) {
		discard;
	}
	COLOR = texture(TEXTURE, UV);
}
"""
	var material := ShaderMaterial.new()
	material.shader = _octagon_shader
	return material

static func icon(asset: String, icon_size: Vector2, tint: Color = Color.WHITE) -> TextureRect:
	var node := TextureRect.new()
	node.texture = tex(asset)
	node.custom_minimum_size = icon_size
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.modulate = tint
	return node

static func art(asset: String, art_size: Vector2) -> TextureRect:
	var node := TextureRect.new()
	node.texture = tex(asset)
	node.custom_minimum_size = art_size
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_SCALE
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node

## Distinct coloured frame with a dark centre: the value stays readable.
static func pill(asset: String, value: String, pill_size: Vector2 = Vector2(54, 24), font_size: int = 12) -> PanelContainer:
	var node := PanelContainer.new()
	node.custom_minimum_size = pill_size
	node.add_theme_stylebox_override("panel", stylebox(asset, Vector4(14, 9, 14, 9), Vector4(8, 1, 8, 1)))
	var label := UiTheme.number(value, font_size, UiTheme.TEXT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	node.add_child(label)
	return node

## HP bar: glowing fill under the segmented frame. A plain ProgressBar keeps
## the huge source texture out of the minimum-size chain.
static func hp(value: int, maximum: int, fill_asset: String, bar_size: Vector2 = Vector2(92, 18)) -> Control:
	var root := Control.new()
	root.custom_minimum_size = bar_size
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var is_enemy := fill_asset.contains("red")
	# The frame art has an opaque dark track: draw it first, then inset the
	# glowing fill on top so the border stays visible and the gauge reads.
	var frame := TextureRect.new()
	frame.texture = tex("hp_frame")
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode = TextureRect.STRETCH_SCALE
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if is_enemy:
		frame.modulate = Color(1.0, 0.62, 0.52, 1.0)
	root.add_child(frame)
	var bar := ProgressBar.new()
	bar.max_value = maxi(1, maximum)
	bar.value = value
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if is_enemy:
		# Red must dominate the frame; the green bar keeps its thinner glow.
		bar.position = Vector2(bar_size.x * 0.05, bar_size.y * 0.15)
		bar.size = Vector2(bar_size.x * 0.90, bar_size.y * 0.70)
	else:
		bar.position = Vector2(bar_size.x * 0.085, bar_size.y * 0.27)
		bar.size = Vector2(bar_size.x * 0.83, bar_size.y * 0.50)
	bar.custom_minimum_size = bar.size
	bar.add_theme_stylebox_override("background", StyleBoxEmpty.new())
	var fill_box := stylebox(fill_asset, Vector4(24, 4, 24, 4), Vector4.ZERO)
	fill_box.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	fill_box.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	bar.add_theme_stylebox_override("fill", fill_box)
	root.add_child(bar)
	return root

static func texture_button(normal: String, hover: String, button_size: Vector2, tip: String = "") -> TextureButton:
	var node := TextureButton.new()
	node.texture_normal = tex(normal)
	node.texture_hover = tex(hover)
	node.texture_pressed = tex(hover)
	node.ignore_texture_size = true
	node.stretch_mode = TextureButton.STRETCH_SCALE
	node.custom_minimum_size = button_size
	node.size = button_size
	node.focus_mode = Control.FOCUS_NONE
	node.tooltip_text = tip
	return node

## Secondary action: dark plate, gold screws, icon + label from the art set.
static func secondary_button(normal: String, hover: String, text_value: String, font_size: int = 10) -> Button:
	var node := Button.new()
	node.text = text_value
	node.add_theme_font_override("font", UiTheme.sans("medium"))
	node.add_theme_font_size_override("font_size", font_size)
	node.add_theme_stylebox_override("normal", stylebox(normal, Vector4(36, 13, 36, 13), Vector4(12, 3, 12, 3)))
	node.add_theme_stylebox_override("hover", stylebox(hover, Vector4(36, 13, 36, 13), Vector4(12, 3, 12, 3)))
	node.add_theme_stylebox_override("pressed", stylebox(hover, Vector4(36, 13, 36, 13), Vector4(12, 3, 12, 3)))
	node.add_theme_color_override("font_color", UiTheme.TEXT)
	node.add_theme_color_override("font_hover_color", UiTheme.TEXT)
	node.add_theme_color_override("font_pressed_color", UiTheme.AMBER)
	node.focus_mode = Control.FOCUS_NONE
	return node

## Small blue-steel badge: shield value, keyword, etc.
static func shield(value: int) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon("stat_armor", Vector2(16, 16)))
	var label := UiTheme.label(str(value), 11, UiTheme.CYAN, "bold")
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)
	row.tooltip_text = "Bouclier : absorbe les dégâts avant l'intégrité."
	return row
