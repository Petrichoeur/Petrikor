class_name CardView
extends Control

## A card drawn with the project's frame art.
##  - compact: name, art, cost and stats only (hand, board)
##  - full:    adds the rules panel (rewards, preview, deck)
## Cost and stats are custom badges so they are always aligned and legible.

signal pressed
signal hovered
signal unhovered
signal swiped_up
signal long_pressed

var inst: CardInstance
var options: Dictionary = {}

const LONG_PRESS_SECONDS := 0.42
const DRAG_THRESHOLD := 14.0
const SWIPE_UP_THRESHOLD := 48.0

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
# tactics and upgrades can use the full lower plate. The hand plate stops just
# above the coin sockets so no effect line ever runs under a stat medallion.
const RULES_MODEL := Rect2(0.160, 0.660, 0.680, 0.205)
const RULES_OTHER := Rect2(0.160, 0.660, 0.680, 0.205)
const RULES_HAND_MODEL := Rect2(0.110, 0.625, 0.780, 0.175)
const RULES_HAND_OTHER := Rect2(0.110, 0.625, 0.780, 0.175)

var _frame: TextureRect
var _art: TextureRect
var _name: Label
var _rules: RichTextLabel
var _rules_backing: Panel
var _compact_rules: Label
var _status_box: VBoxContainer
var _upgrade_halo: Control
var _upgraded_badge: PanelContainer
var _oracle_overlay: Control
var _oracle_badge: PanelContainer
var _mutation_overlay: Control
var _mutation_badge: PanelContainer
var _oracle_marked := false
var _mutation_ready := false
var _cost: Coin
var _attack: Coin
var _health: Coin
var _hover_enabled := false
var _press_active := false
var _press_pos := Vector2.ZERO
var _press_moved := false
var _long_press_fired := false
var _press_seq := 0
## Status strings added by the combat view: INVOCATION, ÉTOURDI, ...
var extra_statuses: Array = []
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
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.pressed:
			var wants_preview: bool = mouse.button_index == MOUSE_BUTTON_RIGHT \
				or (mouse.button_index == MOUSE_BUTTON_LEFT and mouse.double_click and not UiTheme.is_touch())
			if wants_preview and inst != null and not bool(options.get("full", false)):
				_show_full_preview()
				accept_event()
				return
			if mouse.button_index == MOUSE_BUTTON_LEFT:
				_begin_press(mouse.global_position)
		elif mouse.button_index == MOUSE_BUTTON_LEFT and _press_active:
			_end_press(mouse.global_position)
	elif event is InputEventMouseMotion and _press_active:
		var motion := event as InputEventMouseMotion
		if motion.global_position.distance_to(_press_pos) > DRAG_THRESHOLD:
			_press_moved = true

func _begin_press(global_pos: Vector2) -> void:
	_press_active = true
	_press_pos = global_pos
	_press_moved = false
	_long_press_fired = false
	_press_seq += 1
	var seq := _press_seq
	if inst != null and not bool(options.get("full", false)) and bool(options.get("long_press_preview", true)):
		_arm_long_press(seq)

func _arm_long_press(seq: int) -> void:
	var tree := get_tree()
	if tree == null:
		return
	await tree.create_timer(LONG_PRESS_SECONDS).timeout
	if not is_inside_tree() or not _press_active or _press_seq != seq or _press_moved:
		return
	_long_press_fired = true
	_press_active = false
	long_pressed.emit()
	_show_full_preview()

func _end_press(global_pos: Vector2) -> void:
	_press_active = false
	_press_seq += 1
	if _long_press_fired:
		return
	var delta := global_pos - _press_pos
	if delta.y < -SWIPE_UP_THRESHOLD and absf(delta.y) > absf(delta.x) * 1.15:
		swiped_up.emit()
		accept_event()
		return
	if not _press_moved:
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
	_rules_backing = null
	_compact_rules = null
	_status_box = null
	_upgrade_halo = null
	_upgraded_badge = null
	_oracle_overlay = null
	_oracle_badge = null
	_mutation_overlay = null
	_mutation_badge = null
	_oracle_marked = false
	_mutation_ready = false
	_cost = null
	_attack = null
	_health = null

	var full := bool(options.get("full", false))
	var on_board := bool(options.get("board", false))
	var size_option: Vector2 = options.get("size", Vector2(150, 190))
	custom_minimum_size = size_option
	size = size_option
	mouse_filter = Control.MOUSE_FILTER_PASS if bool(options.get("in_scroll", false)) else Control.MOUSE_FILTER_STOP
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

	if inst.upgraded:
		_upgrade_halo = UpgradeHalo.new()
		_upgrade_halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_upgrade_halo)
		if not on_board:
			_upgraded_badge = _make_upgraded_badge()
			add_child(_upgraded_badge)

	_rules_backing = _make_rules_backing()
	add_child(_rules_backing)

	_cost = Coin.new()
	_cost.setup(str(inst.cost_amount()), UiTheme.AMBER, false, "stat_cost", Color("2b1907"))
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
		_rules.text = "[center]%s[/center]" % _display_text(inst)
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
		if on_board:
			_status_box = VBoxContainer.new()
			_status_box.add_theme_constant_override("separation", 1)
			_status_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_status_box.visible = false
			add_child(_status_box)
		else:
			_compact_rules = _make_label(9, Color("efe9dc"), "regular")
			_compact_rules.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_compact_rules.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			_compact_rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_compact_rules.max_lines_visible = 5
			_compact_rules.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.60))
			_compact_rules.add_theme_constant_override("outline_size", 2)
			_compact_rules.add_theme_constant_override("line_spacing", 0)
			_compact_rules.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_compact_rules.text = _display_text(inst)
			add_child(_compact_rules)

	if inst.is_model():
		_attack = Coin.new()
		_attack.setup(str(_display_attack(inst)), UiTheme.AMBER, true, "stat_attack", Color("ffe9d6"))
		add_child(_attack)
		_health = Coin.new()
		_health.setup(str(_display_health(inst)), UiTheme.CYAN, true, "stat_hp", Color("0c2410"))
		add_child(_health)

	if not bool(options.get("playable", true)):
		modulate = Color(0.52, 0.52, 0.55, 1.0)
	elif bool(options.get("interactive", true)):
		_hover_enabled = true
	_layout()

## Fits the complete card text inside the rules plate. We measure with the
## actual font metrics instead of truncating, so no effect is ever cut.
## One-line hand summary; the full text stays in the hover preview/tooltip.
func _short_effect(text_value: String) -> String:
	var value := text_value.strip_edges()
	var cut := value.find(". ")
	if cut > 0 and cut <= 36:
		return value.substr(0, cut + 1)
	if value.length() > 36:
		value = value.substr(0, 36)
		var space := value.rfind(" ")
		if space > 24:
			value = value.substr(0, space)
		value = value.strip_edges() + "…"
	return value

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

## Upgraded cards can expose improved data through CardInstance methods (future)
## or through data keys; fall back to the base values until the data lands.
func _display_text(card: CardInstance) -> String:
	if card == null:
		return ""
	if card.upgraded:
		if card.has_method("upgraded_text"):
			var upgraded := str(card.call("upgraded_text")).strip_edges()
			if not upgraded.is_empty():
				return upgraded
		for key in ["upgraded_text", "text_upgraded", "improved_text"]:
			if card.data.has(key):
				var value := str(card.data[key]).strip_edges()
				if not value.is_empty():
					return value
	var text_value := card.text().strip_edges()
	if text_value.is_empty() and card.is_model():
		return "Modèle standard."
	return text_value

func _display_attack(card: CardInstance) -> int:
	if card != null and card.upgraded:
		if card.has_method("upgraded_attack"):
			return int(card.call("upgraded_attack"))
		for key in ["upgraded_attack", "attack_upgraded"]:
			if card.data.has(key):
				return int(card.data[key])
	return card.attack() if card != null else 0

func _display_health(card: CardInstance) -> int:
	if card != null and card.upgraded:
		if card.has_method("upgraded_health"):
			return int(card.call("upgraded_health"))
		for key in ["upgraded_health", "health_upgraded"]:
			if card.data.has(key):
				return int(card.data[key])
	return card.health() if card != null else 1

func _make_rules_backing() -> Panel:
	var panel := Panel.new()
	var style := StyleBoxFlat.new()
	# A quiet shade over the engraved plate, not a second black card on top.
	style.bg_color = Color(0.020, 0.025, 0.020, 0.42)
	style.border_color = Color(0.62, 0.50, 0.28, 0.18)
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	panel.add_theme_stylebox_override("panel", style)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.visible = false
	return panel

func _make_upgraded_badge() -> PanelContainer:
	var frame := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.045, 0.035, 0.92)
	style.border_color = Color(UiTheme.GOLD.r, UiTheme.GOLD.g, UiTheme.GOLD.b, 0.8)
	style.set_border_width_all(1)
	style.set_corner_radius_all(9)
	style.content_margin_left = 2
	style.content_margin_right = 2
	style.content_margin_top = 0
	style.content_margin_bottom = 0
	frame.add_theme_stylebox_override("panel", style)
	frame.custom_minimum_size = Vector2(18, 18)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label := UiTheme.label("+", 12, UiTheme.GOLD, "bold")
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(label)
	return frame

func _status_color(status: String) -> Color:
	match status:
		"RIPOSTE": return UiTheme.CYAN
		"INVOCATION": return UiTheme.CYAN
		"ÉTOURDI": return UiTheme.PURPLE
		"AMÉLIORÉE": return UiTheme.GOLD
	return UiTheme.TEXT_MUTED

func _status_chip(status: String) -> PanelContainer:
	var color := _status_color(status)
	var frame := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.045, 0.035, 0.92)
	style.border_color = Color(color.r, color.g, color.b, 0.75)
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.content_margin_left = 3
	style.content_margin_right = 3
	style.content_margin_top = 0
	style.content_margin_bottom = 0
	frame.add_theme_stylebox_override("panel", style)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label := UiTheme.label(status, 9, color, "bold")
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(label)
	return frame

func _refresh_statuses(model) -> Array:
	if _status_box == null:
		return []
	for child in _status_box.get_children():
		_status_box.remove_child(child)
		child.queue_free()
	var statuses: Array = []
	if inst != null and inst.upgraded:
		statuses.append("AMÉLIORÉE")
	if model.has_keyword("riposte"):
		statuses.append("RIPOSTE")
	if model.stunned:
		statuses.append("ÉTOURDI")
	for raw_status in extra_statuses:
		var status := str(raw_status).to_upper()
		if not statuses.has(status):
			statuses.append(status)
	if statuses.size() > 3:
		statuses = statuses.slice(0, 3)
	for status in statuses:
		_status_box.add_child(_status_chip(str(status)))
	_status_box.visible = not statuses.is_empty()
	return statuses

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
	var art_rect: Rect2 = CardArt.window_for(inst.family(), inst.type())
	_place(_art, art_rect)
	if _upgrade_halo != null:
		_place(_upgrade_halo, art_rect)
	if _upgraded_badge != null:
		_place(_upgraded_badge, Rect2(0.72, 0.21, 0.11, 0.075))

	var rules_box_for_backing := Rect2()
	if _rules != null:
		rules_box_for_backing = RULES_MODEL if inst.is_model() else RULES_OTHER
	elif _compact_rules != null and size.x >= 132.0 and size.y >= 168.0:
		rules_box_for_backing = RULES_HAND_MODEL if inst.is_model() else RULES_HAND_OTHER
	if _rules_backing != null and rules_box_for_backing.size.x > 0.0:
		_rules_backing.visible = true
		_place(_rules_backing, rules_box_for_backing.grow_individual(-0.004, -0.002, -0.004, -0.002))
	else:
		_rules_backing.visible = false
	var coin_ratio: float = 0.20 if _rules != null or size.y > 240.0 else 0.215
	var coin_diameter: float = min(size.x, size.y) * coin_ratio
	_place_coin(_cost, LAYOUT["cost"], coin_diameter)
	_cost.font_size = int(coin_diameter * 0.52)

	if _name != null:
		var on_board := bool(options.get("board", false))
		var name_max: int = 10 if on_board else clamp(int(round(12.0 * scale)), 10, 15)
		var name_min: int = 7 if on_board else 8
		var name_box := CardArt.name_rect(inst.family(), inst.type())
		if not bool(options.get("full", false)):
			# The hand/board name plate is wider than the illustration window;
			# use it so long model names are not ellipsized on a technicality.
			name_box = Rect2(0.120, name_box.position.y, 0.760, name_box.size.y)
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
		var rules_max: int = min(15, max(12, int(round(13.5 * scale))))
		var rules_size := _fit_font_size(_display_text(inst), UiTheme.sans("regular"), rules_px, rules_max, 9, 1)
		_rules.add_theme_font_size_override("normal_font_size", rules_size)
		_rules.scroll_active = _wrapped_height(_display_text(inst), UiTheme.sans("regular"), 9, rules_px.x, 1) > rules_px.y
		_rules.mouse_filter = Control.MOUSE_FILTER_PASS if _rules.scroll_active else Control.MOUSE_FILTER_IGNORE
		_place(_rules, rules_box)
	if _compact_rules != null:
		var compact_visible := size.x >= 132.0 and size.y >= 168.0
		_compact_rules.visible = compact_visible
		if compact_visible:
			var hand_box: Rect2 = RULES_HAND_MODEL if inst.is_model() else RULES_HAND_OTHER
			var box_px := Vector2(hand_box.size.x * size.x - 6.0, hand_box.size.y * size.y - 2.0)
			var rules_size := _fit_font_size(_display_text(inst), UiTheme.sans("regular"), box_px, 11, 7, 0)
			_compact_rules.add_theme_font_size_override("font_size", rules_size)
			_place(_compact_rules, hand_box)
	if _status_box != null:
		_place(_status_box, Rect2(0.44, 0.15, 0.54, 0.36))

	if _attack != null:
		_place_coin(_attack, LAYOUT["attack"], coin_diameter)
		_attack.font_size = int(coin_diameter * 0.5)
	if _health != null:
		_place_coin(_health, LAYOUT["health"], coin_diameter)
		_health.font_size = int(coin_diameter * 0.5)
	if _oracle_overlay != null:
		_place(_oracle_overlay, Rect2(0.0, 0.0, 1.0, 1.0))
	if _oracle_badge != null:
		_place(_oracle_badge, Rect2(0.305, 0.012, 0.39, 0.068))
	if _mutation_overlay != null:
		_place(_mutation_overlay, Rect2(0.0, 0.0, 1.0, 1.0))
	if _mutation_badge != null:
		_place(_mutation_badge, Rect2(0.02, 0.012, 0.27, 0.068))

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
	if model.has_keyword("riposte"):
		pieces.append("Riposte 2")
	for upgrade in model.upgrades:
		pieces.append(upgrade.name())
	var statuses := _refresh_statuses(model)
	if _rules != null:
		_rules.text = "[center]%s[/center]" % " · ".join(pieces)
	_layout()
	queue_redraw()

func set_selected(selected: bool) -> void:
	modulate = Color(1.18, 1.10, 0.95, 1.0) if selected else Color(1, 1, 1, 1)
	z_index = 10 if selected else 0

## Oracle — Prédiction : the marked card gets a thin violet ring and a
## readable tab, without changing its cost, frame or play behaviour.
func set_oracle_marked(marked: bool) -> void:
	if _oracle_marked == marked and (not marked or _oracle_overlay != null):
		return
	_oracle_marked = marked
	if _oracle_overlay == null:
		_oracle_overlay = _state_overlay(Color("c79bf2"))
		add_child(_oracle_overlay)
	if _oracle_badge == null:
		_oracle_badge = _state_badge("MARQUÉE", Color("c79bf2"))
		add_child(_oracle_badge)
	_oracle_overlay.visible = marked
	_oracle_badge.visible = marked
	_layout()

## Latent — Mutation : during the hand selection, eligible cards carry a cyan
## ring and a MUTABLE tab, so the player knows exactly which clicks will work.
func set_mutation_ready(ready: bool) -> void:
	if _mutation_ready == ready and (not ready or _mutation_overlay != null):
		return
	_mutation_ready = ready
	if _mutation_overlay == null:
		_mutation_overlay = _state_overlay(UiTheme.CYAN)
		add_child(_mutation_overlay)
	if _mutation_badge == null:
		_mutation_badge = _state_badge("MUTABLE", UiTheme.CYAN)
		add_child(_mutation_badge)
	_mutation_overlay.visible = ready
	_mutation_badge.visible = ready
	_layout()

func _state_overlay(color: Color) -> Panel:
	var panel := Panel.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0)
	style.border_color = Color(color.r, color.g, color.b, 0.92)
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	panel.add_theme_stylebox_override("panel", style)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return panel

func _state_badge(text_value: String, color: Color) -> PanelContainer:
	var frame := PanelContainer.new()
	frame.clip_contents = true
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.045, 0.036, 0.055, 0.94)
	style.border_color = Color(color.r, color.g, color.b, 0.88)
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.content_margin_left = 3
	style.content_margin_right = 3
	style.content_margin_top = 0
	style.content_margin_bottom = 0
	frame.add_theme_stylebox_override("panel", style)
	var label := UiTheme.label(text_value, 8, color, "bold")
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_outline_color", Color(0.02, 0.015, 0.03, 0.9))
	label.add_theme_constant_override("outline_size", 2)
	frame.add_child(label)
	return frame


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

## Very light gold/cyan halo around an upgraded card's illustration.
class UpgradeHalo extends Control:
	var _texture: GradientTexture2D

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var gradient := Gradient.new()
		gradient.offsets = PackedFloat32Array([0.0, 0.52, 0.76, 0.92, 1.0])
		gradient.colors = PackedColorArray([
			Color(0.96, 0.88, 0.62, 0.0),
			Color(1.0, 0.88, 0.58, 0.05),
			Color(1.0, 0.86, 0.55, 0.13),
			Color(0.67, 0.95, 1.0, 0.08),
			Color(1.0, 0.86, 0.55, 0.0),
		])
		_texture = GradientTexture2D.new()
		_texture.gradient = gradient
		_texture.fill = GradientTexture2D.FILL_RADIAL
		_texture.fill_from = Vector2(0.5, 0.5)
		_texture.fill_to = Vector2(0.5, 1.0)
		_texture.width = 128
		_texture.height = 128
		resized.connect(queue_redraw)

	func _draw() -> void:
		if _texture != null:
			draw_texture_rect(_texture, Rect2(Vector2.ZERO, size), false)
