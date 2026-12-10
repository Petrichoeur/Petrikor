class_name CardView
extends Control

## A card drawn with the project's frame art.
##  - compact: name, art, cost and stats only (hand, board)
##  - full:    adds the rules panel (rewards, preview, deck)
## Cost and stats are custom badges so they are always aligned and legible.

signal pressed
signal hovered
signal unhovered

var inst: CardInstance
var options: Dictionary = {}

const FRAME_DIR := "res://assets/cards/"
const LAYOUT := {
	"art": Rect2(0.155, 0.155, 0.690, 0.380),
	"name": Rect2(0.155, 0.520, 0.69, 0.100),
	"rules": Rect2(0.170, 0.614, 0.660, 0.245),
	"cost": Vector2(0.150, 0.130),
	"attack": Vector2(0.235, 0.882),
	"health": Vector2(0.765, 0.882),
}

# Rules text areas. Model cards keep the last lines above the stat coins;
# tactics and upgrades can use the full lower plate.
const RULES_MODEL := Rect2(0.170, 0.622, 0.660, 0.174)
const RULES_OTHER := Rect2(0.170, 0.622, 0.660, 0.308)
const RULES_HAND_MODEL := Rect2(0.085, 0.622, 0.830, 0.176)
const RULES_HAND_OTHER := Rect2(0.085, 0.622, 0.830, 0.304)

var _frame: TextureRect
var _art: TextureRect
var _name: Label
var _rules: RichTextLabel
var _compact_rules: Label
var _keyword_badge: PanelContainer
var _cost: Coin
var _attack: Coin
var _health: Coin
var _hover_enabled := false
static var _preview_layer: CanvasLayer = null

func setup(card_inst: CardInstance, view_options: Dictionary = {}) -> void:
	inst = card_inst
	options = view_options
	_build()

func _ready() -> void:
	mouse_entered.connect(_on_enter)
	mouse_exited.connect(_on_exit)
	resized.connect(_layout)
	_layout()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		var wants_preview: bool = event.button_index == MOUSE_BUTTON_RIGHT \
			or (event.button_index == MOUSE_BUTTON_LEFT and event.double_click)
		if wants_preview and inst != null and not bool(options.get("full", false)):
			_show_full_preview()
			accept_event()
			return
		if event.button_index == MOUSE_BUTTON_LEFT:
			pressed.emit()
			accept_event()

## Right-click (or double-click) opens a large, complete copy of the card
## without touching combat_view. Left-click keeps playing/targeting normally.
func _show_full_preview() -> void:
	if is_instance_valid(_preview_layer):
		_preview_layer.queue_free()
		_preview_layer = null
	var layer := CanvasLayer.new()
	layer.layer = 220
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.02, 0.015, 0.01, 0.72)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(backdrop)
	var close := Button.new()
	close.flat = true
	close.focus_mode = Control.FOCUS_NONE
	close.mouse_filter = Control.MOUSE_FILTER_STOP
	close.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	close.tooltip_text = "Fermer l'aperçu."
	close.pressed.connect(func(): layer.queue_free())
	backdrop.add_child(close)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.add_child(center)
	var card := CardView.new()
	var preview_size := Vector2(340, 374)
	if is_inside_tree():
		var viewport_size := get_viewport_rect().size
		var max_height: float = max(260.0, viewport_size.y * 0.72)
		preview_size = Vector2(max_height * (253.0 / 278.0), max_height)
	card.setup(inst, { "size": preview_size, "full": true, "interactive": false })
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.modulate.a = 0.0
	center.add_child(card)
	get_tree().root.add_child(layer)
	_preview_layer = layer
	layer.tree_exited.connect(func():
		if _preview_layer == layer:
			_preview_layer = null
	)
	var tween := layer.create_tween()
	tween.tween_property(card, "modulate:a", 1.0, 0.10)

func _on_enter() -> void:
	hovered.emit(self)

func _on_exit() -> void:
	unhovered.emit(self)

func _build() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	if inst == null:
		return

	_frame = null
	_art = null
	_name = null
	_rules = null
	_compact_rules = null
	_keyword_badge = null
	_cost = null
	_attack = null
	_health = null

	var full := bool(options.get("full", false))
	var size_option: Vector2 = options.get("size", Vector2(150, 190))
	custom_minimum_size = size_option
	size = size_option
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	clip_contents = false

	_art = TextureRect.new()
	_art.texture = ArtDB.card_art(inst.card_id, inst.type(), inst.family())
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_art)

	_frame = TextureRect.new()
	_frame.texture = _frame_texture()
	_frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_frame.stretch_mode = TextureRect.STRETCH_SCALE
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)

	_cost = Coin.new()
	_cost.setup(str(inst.cost_amount()), UiTheme.resource_color(inst.cost_resource()), false, "stat_cost", Color("2b1907"))
	add_child(_cost)

	_name = _make_label(13, Color("1a1510"), "bold")
	_name.add_theme_font_override("font", UiTheme.serif("bold"))
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_name.text = inst.name()
	_name.clip_text = true
	_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	# Latent frames carry a dark indigo name plate; all other families use a
	# bright metal/gold plate. Keep the name readable on both.
	if inst.family() == "latent":
		_name.add_theme_color_override("font_color", Color("efe9ff"))
		_name.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.08, 0.75))
		_name.add_theme_constant_override("outline_size", 2)
	else:
		_name.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.0))
		_name.add_theme_constant_override("outline_size", 0)
	add_child(_name)

	if full:
		_rules = RichTextLabel.new()
		_rules.bbcode_enabled = true
		_rules.fit_content = false
		_rules.scroll_active = false
		_rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_rules.text = "[center]%s[/center]" % inst.text()
		_rules.add_theme_font_override("normal_font", UiTheme.sans("regular"))
		_rules.add_theme_font_override("bold_font", UiTheme.sans("bold"))
		_rules.add_theme_color_override("default_color", Color("efe9dc"))
		_rules.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.45))
		_rules.add_theme_constant_override("outline_size", 2)
		_rules.add_theme_constant_override("line_separation", 1)
		_rules.custom_minimum_size = Vector2.ZERO
		_rules.clip_contents = true
		_rules.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_rules)

	if not full:
		var on_board := bool(options.get("board", false))
		if on_board:
			_keyword_badge = _make_keyword_badge()
			add_child(_keyword_badge)
		else:
			_compact_rules = _make_label(9, Color("efe9dc"), "regular")
			_compact_rules.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_compact_rules.vertical_alignment = VERTICAL_ALIGNMENT_TOP
			_compact_rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_compact_rules.max_lines_visible = -1
			_compact_rules.clip_text = true
			_compact_rules.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
			_compact_rules.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.60))
			_compact_rules.add_theme_constant_override("outline_size", 2)
			_compact_rules.add_theme_constant_override("line_spacing", 0)
			_compact_rules.mouse_filter = Control.MOUSE_FILTER_IGNORE
			# The whole effect is shown; the font size adapts to the text in
			# _layout() instead of truncating it to a fixed character count.
			_compact_rules.text = inst.text()
			add_child(_compact_rules)

	if inst.is_model():
		_attack = Coin.new()
		_attack.setup(str(inst.attack()), UiTheme.AMBER, true, "stat_attack", Color("ffe9d6"))
		add_child(_attack)
		_health = Coin.new()
		_health.setup(str(inst.health()), UiTheme.CYAN, true, "stat_hp", Color("0c2410"))
		add_child(_health)

	if not bool(options.get("playable", true)):
		modulate = Color(0.52, 0.52, 0.55, 1.0)
	elif bool(options.get("interactive", true)):
		_hover_enabled = true
	tooltip_text = "%s\n\n%s" % [inst.name(), Glossary.tooltip_for(inst.text())]
	if not full and not bool(options.get("board", false)):
		tooltip_text += "\n\nClic droit : voir la carte entière."
	_layout()

## Fits the complete card text inside the rules plate. We measure with the
## actual font metrics instead of truncating, so no effect is ever cut.
func _fit_font_size(text_value: String, font: Font, box: Vector2, max_size: int, min_size: int, line_spacing: int) -> int:
	var size := max_size
	while size > min_size:
		if _wrapped_height(text_value, font, size, box.x, line_spacing) <= box.y + 1.0:
			return size
		size -= 1
	return min_size

func _fit_line_size(text_value: String, font: Font, max_width: float, max_size: int, min_size: int) -> int:
	var size := max_size
	while size > min_size:
		if font.get_string_size(text_value, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= max_width:
			return size
		size -= 1
	return min_size

func _wrapped_height(text_value: String, font: Font, font_size: int, max_width: float, line_spacing: int) -> float:
	var line_height := font.get_height(font_size) + float(line_spacing)
	var lines := 0
	for paragraph in text_value.split("\n"):
		lines += _wrap_line_count(str(paragraph), font, font_size, max_width)
	if lines <= 0:
		lines = 1
	return float(lines) * line_height - float(line_spacing)

func _wrap_line_count(paragraph: String, font: Font, font_size: int, max_width: float) -> int:
	var words := paragraph.split(" ", false)
	if words.is_empty():
		return 1
	var space := font.get_string_size(" ", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var line_width := 0.0
	var lines := 1
	for raw_word in words:
		var word := str(raw_word)
		var word_width := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		if line_width > 0.0 and line_width + space + word_width > max_width:
			lines += 1
			line_width = word_width
		else:
			line_width += (space if line_width > 0.0 else 0.0) + word_width
	return lines

func _make_keyword_badge() -> PanelContainer:
	var frame := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.045, 0.035, 0.9)
	style.border_color = Color(0.72, 0.56, 0.30, 0.6)
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.content_margin_left = 6
	style.content_margin_right = 6
	style.content_margin_top = 1
	style.content_margin_bottom = 1
	frame.add_theme_stylebox_override("panel", style)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.visible = false
	var label := UiTheme.label("GARDE", 9, UiTheme.GOLD, "bold")
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(label)
	return frame

func _make_label(font_size: int, color: Color, weight: String) -> Label:
	var label := Label.new()
	label.add_theme_font_override("font", UiTheme.sans(weight))
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	label.add_theme_constant_override("outline_size", 3)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _frame_texture() -> Texture2D:
	var family := inst.family()
	if family == "neutral" or family == "enemy":
		family = "base"
	var card_type := inst.type()
	var path := "%sframe_%s_%s.png" % [FRAME_DIR, family, card_type]
	if ResourceLoader.exists(path):
		return load(path)
	var fallback := "%sframe_base_%s.png" % [FRAME_DIR, card_type]
	if ResourceLoader.exists(fallback):
		return load(fallback)
	return null

func _layout() -> void:
	if _frame == null or size.x <= 1.0 or size.y <= 1.0:
		return
	var scale: float = clamp(size.y / 190.0, 0.82, 1.32)
	_frame.position = Vector2.ZERO
	_frame.size = size
	_place(_art, CardArt.window_for(inst.family(), inst.type()))

	var coin_ratio: float = 0.20 if _rules != null or size.y > 240.0 else 0.215
	var coin_diameter: float = min(size.x, size.y) * coin_ratio
	_place_coin(_cost, LAYOUT["cost"], coin_diameter)
	_cost.font_size = int(coin_diameter * 0.52)

	if _name != null:
		var on_board := bool(options.get("board", false))
		var name_max: int = 9 if on_board else clamp(int(round(11.0 * scale)), 9, 14)
		var name_min: int = 7 if on_board else 8
		var name_box := CardArt.name_rect(inst.family(), inst.type())
		var fitted_name := _fit_line_size(
			inst.name(),
			UiTheme.serif("bold"),
			name_box.size.x * size.x - 6.0,
			name_max,
			name_min
		)
		_name.add_theme_font_size_override("font_size", fitted_name)
		_place(_name, name_box)
	if _rules != null:
		var rules_box: Rect2 = RULES_MODEL if inst.is_model() else RULES_OTHER
		var rules_px := Vector2(rules_box.size.x * size.x - 4.0, rules_box.size.y * size.y - 2.0)
		var rules_max: int = min(13, max(11, int(round(12.5 * scale))))
		var rules_size := _fit_font_size(inst.text(), UiTheme.sans("regular"), rules_px, rules_max, 8, 1)
		_rules.add_theme_font_size_override("normal_font_size", rules_size)
		_rules.scroll_active = _wrapped_height(inst.text(), UiTheme.sans("regular"), 8, rules_px.x, 1) > rules_px.y
		_rules.mouse_filter = Control.MOUSE_FILTER_PASS if _rules.scroll_active else Control.MOUSE_FILTER_IGNORE
		_place(_rules, rules_box)
	if _compact_rules != null:
		var hand_box: Rect2 = RULES_HAND_MODEL if inst.is_model() else RULES_HAND_OTHER
		var hand_px := Vector2(hand_box.size.x * size.x - 4.0, hand_box.size.y * size.y - 1.0)
		var hand_size := _fit_font_size(inst.text(), UiTheme.sans("regular"), hand_px, 10, 8, 0)
		_compact_rules.add_theme_font_size_override("font_size", hand_size)
		_place(_compact_rules, hand_box)
	if _keyword_badge != null:
		_place(_keyword_badge, Rect2(0.29, 0.625, 0.42, 0.13))

	if _attack != null:
		_place_coin(_attack, LAYOUT["attack"], coin_diameter)
		_attack.font_size = int(coin_diameter * 0.5)
	if _health != null:
		_place_coin(_health, LAYOUT["health"], coin_diameter)
		_health.font_size = int(coin_diameter * 0.5)

func _place(control: Control, rect: Rect2) -> void:
	if control == null:
		return
	control.position = Vector2(rect.position.x * size.x, rect.position.y * size.y)
	control.size = Vector2(rect.size.x * size.x, rect.size.y * size.y)

func _place_coin(coin: Coin, center: Vector2, diameter: float) -> void:
	if coin == null:
		return
	coin.position = Vector2(center.x * size.x - diameter * 0.5, center.y * size.y - diameter * 0.5)
	coin.size = Vector2(diameter, diameter)
	coin.queue_redraw()

## Displays a Model in play, with its current stats.
func show_model(model) -> void:
	_build()
	if _attack != null:
		_attack.value = str(model.attack)
	if _health != null:
		_health.value = str(model.health)
		var ratio := float(model.health) / float(max(1, model.max_health))
		_health.color = UiTheme.CYAN if ratio > 0.5 else (UiTheme.AMBER if ratio > 0.25 else UiTheme.RED)
	var pieces: Array = []
	if model.has_keyword("garde"):
		pieces.append("Garde")
	for upgrade in model.upgrades:
		pieces.append(upgrade.name())
	if _keyword_badge != null:
		_keyword_badge.visible = model.has_keyword("garde")
	if _rules != null:
		_rules.text = "[center]%s[/center]" % " · ".join(pieces)
	tooltip_text = "%s — ATQ %d · VIE %d/%d\n%s\n\n%s" % [
		model.name(),
		model.attack,
		model.health,
		model.max_health,
		" · ".join(pieces) if not pieces.is_empty() else "Aucun mot-clé.",
		Glossary.tooltip_for(model.card.text()),
	]
	_layout()
	queue_redraw()

func set_selected(selected: bool) -> void:
	modulate = Color(1.18, 1.10, 0.95, 1.0) if selected else Color(1, 1, 1, 1)
	z_index = 10 if selected else 0


## A round badge: dark disc, brass ring, mono number.
class Coin extends Control:
	var value: String = "0"
	var color: Color = UiTheme.AMBER
	var font_size: int = 18
	var large: bool = false
	var texture_name: String = ""
	var text_color: Color = Color.WHITE

	func setup(p_value: String, p_color: Color, p_large: bool, p_texture: String = "", p_text_color: Color = Color.WHITE) -> void:
		value = p_value
		color = p_color
		large = p_large
		texture_name = p_texture
		text_color = p_text_color
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var center := size * 0.5
		var radius: float = min(size.x, size.y) * 0.5
		var texture := CombatUi.tex(texture_name) if not texture_name.is_empty() else null
		if texture != null:
			draw_texture_rect(texture, Rect2(Vector2.ZERO, size), false)
		else:
			draw_circle(center + Vector2(1, 1), radius, Color(0, 0, 0, 0.55))
			draw_circle(center, radius, Color(0.07, 0.06, 0.05, 0.96))
			var ring: float = maxf(1.2, radius * 0.07)
			draw_arc(center, maxf(1.0, radius - ring * 0.5), 0, TAU, 40, Color(0.72, 0.56, 0.30), ring, true)
			draw_arc(center, maxf(1.0, radius - ring * 2.2), 0, TAU, 40, Color(color.r, color.g, color.b, 0.55), maxf(1.0, ring * 0.55), true)
		var font := UiTheme.mono("bold")
		# Shrink two- or three-digit values so they always stay inside the disc.
		var fitted: int = font_size
		var max_width: float = radius * 1.30
		var text_size := font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, fitted)
		while fitted > 8 and text_size.x > max_width:
			fitted -= 1
			text_size = font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, fitted)
		# draw_string takes a baseline: centre using the font ascent/descent.
		var ascent := font.get_ascent(fitted)
		var descent := font.get_descent(fitted)
		var origin := Vector2(center.x - text_size.x * 0.5, center.y + (ascent - descent) * 0.5 + 1.0)
		if texture != null and text_color.get_luminance() > 0.55:
			draw_string_outline(font, origin, value, HORIZONTAL_ALIGNMENT_LEFT, -1, fitted, 3, Color(0.10, 0.05, 0.03, 0.85))
		draw_string(font, origin, value, HORIZONTAL_ALIGNMENT_LEFT, -1, fitted, text_color)
