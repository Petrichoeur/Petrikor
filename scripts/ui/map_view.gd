class_name MapView
extends Control

## Act map: a braided audit tree drawn as a vertical plate. Two entrances
## divide into three or four boughs, one central three-way carrefour opens the
## middle of the act, the boughs merge again and two gateways close on the
## Gardien. Available seals and the routes leading to them are the only bright
## elements; everything already crossed stays ivory, everything else is quiet.

signal node_selected(node_id: String)
signal deck_requested
signal menu_requested

const LEFT_W := 200
const RIGHT_W := 320
const CAMERA_DEADZONE := 24.0
const CAMERA_FOLLOW := 4.6
const START_ZOOM := 1.12
const END_ZOOM := 1.0

static var _last_act := -1
static var _last_row := -1
static var _last_cam_y := 0.0
static var _last_zoom := START_ZOOM

const TEX_BTN_NORMAL := "res://assets/ui/combat/btn_sec_normal.png"
const TEX_BTN_HOVER := "res://assets/ui/combat/btn_sec_hover.png"
const TEX_PANEL := "res://assets/ui/combat/panel_tooltip.png"
const TEX_PLATE := "res://assets/menu/plate_act.png"
const TEX_CORNER := "res://assets/menu/corner_ornament.png"
const TEX_SEAL := "res://assets/menu/seal_dial.png"

var run: RunState
var _details: VBoxContainer
var _choices: VBoxContainer
var _choice_count: Label
var _choice_cards: Dictionary = {}
var _selected: String = ""
var _hovered_id: String = ""
var _viewport: Control
var _beats: Array = []
var _canvas: MapCanvas
var _cam_y := 0.0
var _cam_target_y := 0.0
var _zoom := START_ZOOM
var _zoom_target := START_ZOOM
var _cam_ready := false
var _manual_pan := false
var _pan_active := false
var _pan_last_y := 0.0
var _audio_btn: Button = null
var _legend_modal: Control = null

func setup(run_state: RunState, beats: Array = []) -> void:
	run = run_state
	_beats = beats
	_build()

func _build() -> void:
	UiTheme.clear(self)
	focus_mode = Control.FOCUS_ALL
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())

	if _selected.is_empty() and run != null:
		var next_id := _first_reachable_id()
		if not next_id.is_empty():
			_selected = next_id
		elif not run.current_node_id.is_empty():
			_selected = run.current_node_id

	_build_backdrop()

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiTheme.apply_safe_margins(margin, 12, 8, 12, 8)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 7)
	margin.add_child(root)
	root.add_child(_build_header())

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)
	if not UiTheme.is_mobile():
		body.add_child(_build_left())
	var center := VBoxContainer.new()
	center.add_theme_constant_override("separation", 6)
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.add_child(_build_path())
	center.add_child(_build_voice())
	body.add_child(center)
	body.add_child(_build_right())

func _build_backdrop() -> void:
	var holder := Control.new()
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)
	var base := ColorRect.new()
	base.color = UiTheme.BG
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(base)
	var path := "res://assets/gen/bg_map.png"
	if ResourceLoader.exists(path):
		var image := TextureRect.new()
		image.texture = load(path)
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		image.modulate = Color(1.0, 0.84, 0.64, 0.30)
		image.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(image)
	var grid := UiTheme.GridOverlay.new()
	grid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	grid.modulate = Color(1.0, 1.0, 1.0, 0.45)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(grid)

func _tex_style(path: String, margins: Vector4, content: Vector4, tint: Color = Color.WHITE) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	if ResourceLoader.exists(path):
		box.texture = load(path)
	box.texture_margin_left = margins.x
	box.texture_margin_top = margins.y
	box.texture_margin_right = margins.z
	box.texture_margin_bottom = margins.w
	box.content_margin_left = content.x
	box.content_margin_top = content.y
	box.content_margin_right = content.z
	box.content_margin_bottom = content.w
	box.modulate_color = tint
	box.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	box.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	return box

func _path_texture() -> String:
	var node := run.current_node()
	if not node.is_empty() and str(node.get("type", "")) == "boss":
		var boss := "res://assets/gen/boss_%d.jpg" % clamp(run.act, 1, 3)
		if ResourceLoader.exists(boss):
			return boss
	var act := run.act
	if act >= 3:
		act = 4 if run.route == "cohabitation" else 3
	var path := "res://assets/gen/path_%d.jpg" % clamp(act, 1, 4)
	return path if ResourceLoader.exists(path) else "res://assets/gen/path_1.jpg"

func _layer_count() -> int:
	return max(1, run.map_data.get("rows", []).size())

func _layer_number() -> int:
	var node := run.current_node()
	if not node.is_empty():
		return int(node.get("row", 0)) + 1
	if not run.reachable.is_empty():
		var next := MapGenerator.node_by_id(run.map_data, str(run.reachable[0]))
		if not next.is_empty():
			return int(next.get("row", 0)) + 1
	return 1

func _is_ascending() -> bool:
	var direction := str(run.map_data.get("direction", "descente" if run.act >= 3 else "ascension"))
	return direction != "descente"

func _expected_choice_row() -> int:
	var current := run.current_node()
	if not current.is_empty():
		return int(current.get("row", 0)) + 1
	var best := -1
	for node_id in run.reachable:
		var node := MapGenerator.node_by_id(run.map_data, str(node_id))
		if node.is_empty():
			continue
		var row := int(node.get("row", 0))
		if best < 0 or row < best:
			best = row
	return best

func _valid_reachable_ids() -> Array:
	var ids: Array = []
	var expected := _expected_choice_row()
	if expected < 0:
		return ids
	var candidates: Array = run.reachable
	if not run.current_node_id.is_empty():
		var current := MapGenerator.node_by_id(run.map_data, run.current_node_id)
		if not current.is_empty() and not current.get("next", []).is_empty():
			candidates = current.get("next", [])
	for node_id in candidates:
		var id := str(node_id)
		if ids.has(id):
			continue
		var node := MapGenerator.node_by_id(run.map_data, id)
		if node.is_empty():
			continue
		if int(node.get("row", 0)) != expected:
			continue
		ids.append(id)
	ids.sort_custom(func(a: String, b: String) -> bool:
		var left := MapGenerator.node_by_id(run.map_data, a)
		var right := MapGenerator.node_by_id(run.map_data, b)
		return float(left.get("x", 0.5)) < float(right.get("x", 0.5))
	)
	return ids

func _first_reachable_id() -> String:
	var ids := _valid_reachable_ids()
	return str(ids[0]) if not ids.is_empty() else ""

func _is_choice(node_id: String) -> bool:
	return _valid_reachable_ids().has(node_id)

func _direction_label() -> String:
	return "ASCENSION" if _is_ascending() else "DESCENTE"

# ---------------------------------------------------------------------------
# Header: act plaque, direction seal, then three image-plate buttons.
# ---------------------------------------------------------------------------

func _build_header() -> Control:
	var bar := VBoxContainer.new()
	bar.add_theme_constant_override("separation", 4)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.custom_minimum_size = Vector2(0, 52)
	bar.add_child(row)

	var titles := _act_plate()
	titles.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(titles)

	var direction := UiTheme.badge(_direction_label(), UiTheme.GOLD if _is_ascending() else UiTheme.PURPLE, 9)
	direction.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(direction)

	row.add_child(UiTheme.spacer())

	if UiTheme.is_mobile():
		var legend_btn := _header_button("LÉGENDE", 98)
		legend_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		legend_btn.pressed.connect(_open_legend_modal)
		row.add_child(legend_btn)

	_audio_btn = _header_button("SON : MUET" if Music.is_muted() else "SON : ACTIF", 118)
	_audio_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_audio_btn.pressed.connect(_on_toggle_audio)
	row.add_child(_audio_btn)

	var deck := _header_button("DECK · %d" % run.deck.size(), 112, true)
	deck.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	deck.pressed.connect(func(): deck_requested.emit())
	row.add_child(deck)
	var menu := _header_button("MENU", 88)
	menu.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	menu.pressed.connect(func(): menu_requested.emit())
	row.add_child(menu)

	var rule := ColorRect.new()
	rule.color = Color(0.58, 0.44, 0.23, 0.28)
	rule.custom_minimum_size = Vector2(0, 1)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(rule)
	return bar

func _act_plate() -> Control:
	var plate := Control.new()
	plate.custom_minimum_size = Vector2(430, 56)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame := NinePatchRect.new()
	frame.texture = load(TEX_PLATE) if ResourceLoader.exists(TEX_PLATE) else null
	frame.patch_margin_left = 28
	frame.patch_margin_top = 18
	frame.patch_margin_right = 28
	frame.patch_margin_bottom = 18
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(frame)
	var inset := MarginContainer.new()
	inset.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inset.add_theme_constant_override("margin_left", 24)
	inset.add_theme_constant_override("margin_right", 24)
	inset.add_theme_constant_override("margin_top", 7)
	inset.add_theme_constant_override("margin_bottom", 7)
	inset.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(inset)
	var backing := PanelContainer.new()
	var style := UiTheme.panel_style(Color(0.030, 0.027, 0.023, 0.88), Color(0.36, 0.27, 0.15, 0.55), 1, 3)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 2
	style.content_margin_bottom = 2
	backing.add_theme_stylebox_override("panel", style)
	backing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inset.add_child(backing)
	var titles := VBoxContainer.new()
	titles.add_theme_constant_override("separation", 0)
	titles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backing.add_child(titles)
	var act_name := _act_name(run.act)
	if run.act >= 3:
		act_name += " · " + ("Cohabitation" if run.route == "cohabitation" else "Apocalypse")
	var act_label := UiTheme.label("ACTE %s · %s" % [_roman(run.act), act_name.to_upper()], 12, UiTheme.GOLD, "bold")
	act_label.clip_text = true
	act_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	titles.add_child(act_label)
	var objective := UiTheme.label("COUCHE %d / %d · %s" % [_layer_number(), _layer_count(), _objective().to_upper()], 8, UiTheme.TEXT_MUTED)
	objective.clip_text = true
	objective.mouse_filter = Control.MOUSE_FILTER_IGNORE
	titles.add_child(objective)
	titles.add_child(_gauge_chip("EMPREINTE %d" % run.empreinte, UiTheme.CYAN,
		"L'humanité que votre audit laisse derrière lui.\nEmpreinte ≥ 50 : main de départ +1 carte en combat."))
	titles.add_child(_gauge_chip("EMPRISE %d" % run.emprise, UiTheme.PURPLE,
		"Ce que Petrikor vous accorde en retour.\nEmprise ≥ 50 : +1 GPU au premier tour de chaque combat."))
	return plate

## Jauges visibles : chaque choix narratif pèse, et le joueur voit ce que
## ça lui offre en combat.
func _gauge_chip(text_value: String, color: Color, tip: String) -> Control:
	var chip := UiTheme.label(text_value, 9, color, "bold")
	chip.clip_text = true
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.tooltip_text = tip
	return chip

func _header_button(text_value: String, width: int, accent: bool = false) -> Button:
	var node := Button.new()
	node.text = text_value
	node.custom_minimum_size = Vector2(width, 38)
	node.focus_mode = Control.FOCUS_NONE
	node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	node.add_theme_font_override("font", UiTheme.sans("bold"))
	node.add_theme_font_size_override("font_size", 10)
	var tint := Color(1.08, 1.02, 0.88, 1.0) if accent else Color.WHITE
	node.add_theme_stylebox_override("normal", _tex_style(TEX_BTN_NORMAL, Vector4(14, 7, 14, 7), Vector4(8, 2, 8, 2), tint))
	node.add_theme_stylebox_override("hover", _tex_style(TEX_BTN_HOVER, Vector4(14, 7, 14, 7), Vector4(8, 2, 8, 2), tint))
	node.add_theme_stylebox_override("pressed", _tex_style(TEX_BTN_HOVER, Vector4(14, 7, 14, 7), Vector4(8, 2, 8, 2), tint))
	node.add_theme_color_override("font_color", UiTheme.TEXT if accent else UiTheme.TEXT_DIM)
	node.add_theme_color_override("font_hover_color", UiTheme.GOLD)
	node.add_theme_color_override("font_pressed_color", UiTheme.GOLD)
	return node

func _on_toggle_audio() -> void:
	var main := get_parent()
	var muted := false
	if main != null and main.has_method("toggle_audio_muted"):
		muted = bool(main.call("toggle_audio_muted"))
	else:
		muted = not Music.is_muted()
		Music.set_muted(muted)
		Sfx.set_muted(muted)
	if is_instance_valid(_audio_btn):
		_audio_btn.text = "SON : MUET" if muted else "SON : ACTIF"

func _open_legend_modal() -> void:
	if is_instance_valid(_legend_modal):
		_legend_modal.queue_free()
		_legend_modal = null
		return
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.02, 0.84)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.z_index = 1200
	add_child(shade)
	_legend_modal = shade
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.add_child(center)
	var box := _build_left()
	box.custom_minimum_size = Vector2(380, 500)
	center.add_child(box)
	shade.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed:
			shade.queue_free()
	)

# ---------------------------------------------------------------------------
# Left rail: legend, route key, voice of the act.
# ---------------------------------------------------------------------------

func _build_left() -> Control:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(LEFT_W, 0)
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.add_theme_stylebox_override("panel", UiTheme.panel_style(Color(0.035, 0.031, 0.026, 0.78), Color(0.36, 0.29, 0.18, 0.75), 1, 8))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 5)
	frame.add_child(column)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(UiTheme.heading("Légende", 14))
	head.add_child(UiTheme.spacer())
	head.add_child(UiTheme.overline("CARTE D'AUDIT", UiTheme.TEXT_MUTED))
	column.add_child(head)
	column.add_child(UiTheme.divider())
	var entries := [
		["combat", "Inférence · combat"],
		["elite", "Benchmark · élite"],
		["event", "Espace latent · choix"],
		["market", "Dépôt · marché"],
		["rest", "Checkpoint · repos"],
		["forge", "Synthèse · forge"],
		["boss", "Gardien · boss"],
	]
	for entry in entries:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 7)
		row.custom_minimum_size = Vector2(0, 20)
		var seal := Seal.new()
		seal.setup(str(entry[0]), 8)
		seal.state = "legend"
		seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
		seal.custom_minimum_size = Vector2(20, 20)
		seal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(seal)
		var label := UiTheme.label(str(entry[1]), 10, UiTheme.TEXT_DIM)
		label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(label)
		column.add_child(row)
	column.add_child(UiTheme.divider())
	column.add_child(UiTheme.overline("LECTURE DES ROUTES", UiTheme.GOLD))
	column.add_child(_route_key(Color(0.95, 0.78, 0.40, 1.0), "Sceaux accessibles"))
	column.add_child(_route_key(Color(0.88, 0.70, 0.38, 0.75), "Tronc principal"))
	column.add_child(_route_key(Color(0.78, 0.72, 0.58, 0.9), "Route déjà traversée"))
	column.add_child(_route_key(Color(0.38, 0.30, 0.20, 0.9), "Branche fermée"))
	column.add_child(UiTheme.vspacer())
	var seal_art := TextureRect.new()
	if ResourceLoader.exists(TEX_SEAL):
		seal_art.texture = load(TEX_SEAL)
	seal_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	seal_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	seal_art.custom_minimum_size = Vector2(0, 76)
	seal_art.modulate = Color(1.0, 0.94, 0.84, 0.55)
	seal_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(seal_art)
	var hint := UiTheme.wrapped("Cliquez un sceau ou un choix. Flèches + Entrée au clavier. La carte se révèle sur deux couches ; la caméra suit l'auditeur jusqu'au Gardien. Les sceaux dorés ouvrent la suite.", 9, UiTheme.TEXT_MUTED, LEFT_W - 40)
	column.add_child(hint)
	return frame

func _route_key(color: Color, text_value: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	row.custom_minimum_size = Vector2(0, 17)
	var bar := ColorRect.new()
	bar.color = color
	bar.custom_minimum_size = Vector2(24, 2)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(bar)
	var label := UiTheme.label(text_value, 9, UiTheme.TEXT_MUTED)
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(label)
	return row

# ---------------------------------------------------------------------------
# Centre: the painted map plate, then a slim voice line.
# ---------------------------------------------------------------------------

func _build_path() -> Control:
	var frame := PanelContainer.new()
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.add_theme_stylebox_override("panel", UiTheme.panel_style(Color(0.022, 0.024, 0.026, 0.84), Color(0.50, 0.38, 0.20, 0.90), 1, 8))
	var overlay := Control.new()
	overlay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	overlay.size_flags_vertical = Control.SIZE_EXPAND_FILL
	overlay.mouse_filter = Control.MOUSE_FILTER_PASS
	frame.add_child(overlay)
	# The engraved table: the painted backdrop is laid under a deep plate of
	# dark lacquer, so the map reads as one quiet carved surface instead of
	# a bright illustration. Seals, edges and labels all sit on it.
	var lacquer := ColorRect.new()
	lacquer.color = Color(0.028, 0.024, 0.019, 0.62)
	lacquer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lacquer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(lacquer)
	_viewport = Control.new()
	_viewport.clip_contents = true
	_viewport.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_viewport.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_viewport.mouse_filter = Control.MOUSE_FILTER_PASS
	_viewport.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_viewport.gui_input.connect(_on_viewport_gui_input)
	overlay.add_child(_viewport)
	_canvas = MapCanvas.new()
	_canvas.setup(run, self)
	_canvas.node_selected.connect(_on_node_selected)
	_viewport.add_child(_canvas)
	overlay.add_child(_edge_fade(true))
	overlay.add_child(_edge_fade(false))
	_add_map_corner(overlay, false)
	_add_map_corner(overlay, true)
	return frame

func _edge_fade(top: bool) -> Control:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.60, 1.0])
	if top:
		gradient.colors = PackedColorArray([
			Color(0.018, 0.017, 0.015, 0.98),
			Color(0.018, 0.017, 0.015, 0.78),
			Color(0.018, 0.017, 0.015, 0.0),
		])
	else:
		gradient.colors = PackedColorArray([
			Color(0.018, 0.017, 0.015, 0.0),
			Color(0.018, 0.017, 0.015, 0.78),
			Color(0.018, 0.017, 0.015, 0.98),
		])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_LINEAR
	texture.fill_from = Vector2(0.0, 0.0)
	texture.fill_to = Vector2(0.0, 1.0)
	texture.width = 8
	texture.height = 64
	var fade := TextureRect.new()
	fade.texture = texture
	fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fade.stretch_mode = TextureRect.STRETCH_SCALE
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.z_index = 15
	if top:
		fade.set_anchors_preset(Control.PRESET_TOP_WIDE)
		fade.offset_bottom = 84.0
	else:
		fade.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		fade.offset_top = -84.0
	return fade

func _add_map_corner(overlay: Control, bottom_right: bool) -> void:
	if not ResourceLoader.exists(TEX_CORNER):
		return
	var corner := TextureRect.new()
	corner.texture = load(TEX_CORNER)
	corner.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	corner.stretch_mode = TextureRect.STRETCH_SCALE
	corner.modulate = Color(1.0, 0.92, 0.78, 0.40)
	corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	corner.flip_h = bottom_right
	corner.flip_v = bottom_right
	corner.z_index = 20
	if bottom_right:
		corner.anchor_left = 1.0
		corner.anchor_top = 1.0
		corner.anchor_right = 1.0
		corner.anchor_bottom = 1.0
		corner.offset_left = -104.0
		corner.offset_top = -55.0
		corner.offset_right = -12.0
		corner.offset_bottom = -10.0
	else:
		corner.anchor_left = 0.0
		corner.anchor_top = 0.0
		corner.anchor_right = 0.0
		corner.anchor_bottom = 0.0
		corner.offset_left = -12.0
		corner.offset_top = -10.0
		corner.offset_right = 80.0
		corner.offset_bottom = 35.0
	overlay.add_child(corner)

func _build_voice() -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	column.add_child(UiTheme.divider(Color(0.40, 0.31, 0.19, 0.55)))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	column.add_child(row)
	var tag := UiTheme.overline("PETRIKOR", UiTheme.RED)
	tag.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(tag)
	row.add_child(UiTheme.vdivider(UiTheme.LINE_SOFT))
	var line := "…"
	if not _beats.is_empty():
		var beat: Dictionary = _beats[run.floor_index % _beats.size()]
		line = str(beat.get("text", ""))
	var label := UiTheme.text_block("« %s »" % line, 11, UiTheme.TEXT_DIM, 30, 2)
	label.custom_minimum_size = Vector2(0, 30)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	return column

# ---------------------------------------------------------------------------
# Right rail: compact audit state, explicit choices, detail on hover.
# ---------------------------------------------------------------------------

func _build_right() -> Control:
	var root := Control.new()
	root.custom_minimum_size = Vector2(RIGHT_W, 0)
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var frame := NinePatchRect.new()
	if ResourceLoader.exists(TEX_PANEL):
		frame.texture = load(TEX_PANEL)
	frame.patch_margin_left = 30
	frame.patch_margin_top = 26
	frame.patch_margin_right = 30
	frame.patch_margin_bottom = 26
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.modulate = Color(0.88, 0.88, 0.88, 1.0)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(frame)
	var inset := MarginContainer.new()
	inset.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inset.add_theme_constant_override("margin_left", 22)
	inset.add_theme_constant_override("margin_right", 22)
	inset.add_theme_constant_override("margin_top", 54)
	inset.add_theme_constant_override("margin_bottom", 34)
	root.add_child(inset)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 3)
	inset.add_child(column)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(UiTheme.heading("Audit en cours", 15))
	head.add_child(UiTheme.spacer())
	column.add_child(head)
	column.add_child(UiTheme.overline("ACTE %s · %s · COUCHE %d / %d" % [_roman(run.act), _direction_label(), _layer_number(), _layer_count()], UiTheme.TEXT_MUTED))
	column.add_child(UiTheme.divider())

	var row_one := HBoxContainer.new()
	row_one.add_theme_constant_override("separation", 5)
	row_one.add_child(_stat_chip("PV", "%d / %d" % [run.hp, run.max_hp], UiTheme.RED if run.hp <= run.max_hp / 3 else UiTheme.GREEN))
	row_one.add_child(_stat_chip("PREUVES", "%d / 3" % run.proofs, UiTheme.GOLD))
	row_one.add_child(_stat_chip("FLOPs", str(run.flops), UiTheme.AMBER))
	column.add_child(row_one)
	var row_two := HBoxContainer.new()
	row_two.add_theme_constant_override("separation", 5)
	row_two.add_child(_stat_chip("EMPREINTE", str(run.empreinte), UiTheme.RED if run.empreinte > 50 else UiTheme.TEXT_DIM))
	row_two.add_child(_stat_chip("EMPRISE", str(run.emprise), UiTheme.PURPLE if run.emprise > 50 else UiTheme.TEXT_DIM))
	column.add_child(row_two)
	column.add_child(UiTheme.divider())

	var choice_head := HBoxContainer.new()
	choice_head.add_theme_constant_override("separation", 6)
	choice_head.add_child(UiTheme.overline("CHOIX ACCESSIBLES", UiTheme.GOLD))
	choice_head.add_child(UiTheme.spacer())
	_choice_count = UiTheme.overline("", UiTheme.TEXT_MUTED)
	choice_head.add_child(_choice_count)
	column.add_child(choice_head)

	_choices = VBoxContainer.new()
	_choices.add_theme_constant_override("separation", 5)
	column.add_child(_choices)
	_build_choices()
	column.add_child(UiTheme.divider())

	_details = VBoxContainer.new()
	_details.add_theme_constant_override("separation", 3)
	column.add_child(_details)
	_refresh_details()
	return root

func _stat_chip(title: String, value: String, color: Color) -> Control:
	var chip := PanelContainer.new()
	chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chip.custom_minimum_size = Vector2(0, 30)
	var style := UiTheme.panel_style(Color(0.035, 0.030, 0.024, 0.82), UiTheme.LINE_SOFT, 1, 4)
	style.content_margin_left = 6
	style.content_margin_right = 6
	style.content_margin_top = 3
	style.content_margin_bottom = 3
	chip.add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	chip.add_child(column)
	column.add_child(UiTheme.overline(title, UiTheme.TEXT_MUTED))
	var number := UiTheme.number(value, 12, color)
	number.clip_text = true
	column.add_child(number)
	return chip

func _build_choices() -> void:
	if _choices == null:
		return
	UiTheme.clear(_choices)
	_choice_cards.clear()
	var ids := _valid_reachable_ids()
	if _choice_count != null:
		_choice_count.text = "%d VOIE%s" % [ids.size(), "S" if ids.size() != 1 else ""]
	if ids.is_empty():
		var empty := UiTheme.wrapped("Aucun sceau accessible. Terminez le nœud courant.", 10, UiTheme.TEXT_MUTED, RIGHT_W - 70)
		_choices.add_child(empty)
		return
	for node_id in ids:
		var node := MapGenerator.node_by_id(run.map_data, str(node_id))
		var card := _build_choice_card(node)
		_choices.add_child(card)
		_choice_cards[str(node_id)] = card
	_update_choice_styles()

func _build_choice_card(node: Dictionary) -> PanelContainer:
	var node_id := str(node["id"])
	var node_type := str(node.get("type", ""))
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(0, 56)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_choose(node_id)
			card.accept_event()
	)
	card.mouse_entered.connect(func(): _on_choice_hover(node_id))
	card.mouse_exited.connect(func(): _on_choice_unhover(node_id))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(row)
	var accent := ColorRect.new()
	accent.color = Color(_node_color(node_type), 0.85)
	accent.custom_minimum_size = Vector2(3, 0)
	accent.size_flags_vertical = Control.SIZE_EXPAND_FILL
	accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(accent)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(column)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var seal := Seal.new()
	seal.setup(node_type, 9)
	seal.state = "legend"
	seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seal.custom_minimum_size = Vector2(20, 20)
	seal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(seal)
	var title := UiTheme.label(_display_name(node), 12, _node_color(node_type), "bold")
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.clip_text = true
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(title)
	var fork := _fork_mark(node)
	if fork != null:
		top.add_child(fork)
	var arrow := UiTheme.label("›", 17, UiTheme.GOLD, "bold")
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(arrow)
	column.add_child(top)

	var info := UiTheme.label(_choice_line(node_type), 10, UiTheme.TEXT_DIM)
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.clip_text = true
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(info)
	return card

func _fork_mark(node: Dictionary) -> Control:
	var exits: int = node.get("next", []).size()
	if int(node.get("row", 0)) == MapGenerator.rows_for(int(run.act)) - 2:
		return UiTheme.label("CONVERGENCE", 8, UiTheme.CYAN, "bold")
	if exits >= 3:
		return UiTheme.label("CARREFOUR", 8, UiTheme.GOLD, "bold")
	return null

func _risk_line(node_type: String) -> String:
	match node_type:
		"combat": return "Risque modéré · attrition"
		"elite": return "Risque élevé · combat d'élite"
		"event": return "Risque variable · choix moral"
		"market": return "Sans risque · dépense de FLOPs"
		"rest": return "Sans risque · récupération"
		"forge": return "Coût · une carte retirée"
		"boss": return "Risque maximal · Gardien"
	return ""

func _choice_line(node_type: String) -> String:
	match node_type:
		"combat": return "Gain : une carte"
		"elite": return "Gain : carte rare garantie + FLOPs"
		"event": return "Gain : Preuve / compteurs"
		"market": return "Gain : cartes et artefacts"
		"rest": return "Gain : PV / Empreinte / Emprise"
		"forge": return "Gain : retirer une carte"
		"boss": return "Gain : une Preuve + carte rare"
	return ""

func _risk_color(node_type: String) -> Color:
	match node_type:
		"elite", "boss": return UiTheme.RED
		"combat", "forge": return UiTheme.AMBER
		"event": return UiTheme.PURPLE
	return UiTheme.TEXT_MUTED

func _card_style(bg: Color, border: Color, width: int) -> StyleBoxFlat:
	var style := UiTheme.panel_style(bg, border, width, 6)
	style.content_margin_left = 7
	style.content_margin_right = 7
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	return style

func _update_choice_styles() -> void:
	for node_id in _choice_cards.keys():
		var card: PanelContainer = _choice_cards[node_id]
		if not is_instance_valid(card):
			continue
		var selected := str(node_id) == _selected
		var hovered := str(node_id) == _hovered_id
		var bg := Color(0.045, 0.040, 0.032, 0.92)
		var border := Color(0.27, 0.22, 0.15, 0.9)
		var width := 1
		if hovered:
			bg = Color(0.085, 0.070, 0.048, 0.98)
			border = UiTheme.AMBER
		if selected:
			bg = Color(0.10, 0.082, 0.052, 1.0)
			border = UiTheme.GOLD
			width = 2
		card.add_theme_stylebox_override("panel", _card_style(bg, border, width))

func _on_choice_hover(node_id: String) -> void:
	_hovered_id = node_id
	if _canvas != null:
		_canvas.set_highlight(node_id)
	_update_choice_styles()
	_refresh_details()

func _on_choice_unhover(node_id: String) -> void:
	if _hovered_id == node_id:
		_hovered_id = ""
		if _canvas != null:
			_canvas.set_highlight(_selected)
		_update_choice_styles()
		_refresh_details()

func _on_node_hovered(node_id: String) -> void:
	_on_choice_hover(node_id)

func _on_node_unhovered(node_id: String) -> void:
	_on_choice_unhover(node_id)

func _select_node(node_id: String) -> void:
	if _canvas == null or _canvas.walking:
		return
	if MapGenerator.node_by_id(run.map_data, node_id).is_empty():
		return
	_selected = node_id
	_hovered_id = ""
	if _canvas != null:
		_canvas.set_selected(node_id)
		_canvas.set_highlight(node_id)
	_update_choice_styles()
	_refresh_details()

func _choose(node_id: String) -> void:
	if _canvas == null or _canvas.walking:
		return
	if not _is_choice(node_id):
		return
	_selected = node_id
	_hovered_id = ""
	_canvas.set_selected(node_id)
	_canvas.set_highlight(node_id)
	_update_choice_styles()
	_refresh_details()
	_walk_and_enter(node_id)

func _detail_node_id() -> String:
	if not _hovered_id.is_empty() and not MapGenerator.node_by_id(run.map_data, _hovered_id).is_empty():
		return _hovered_id
	if not _selected.is_empty() and not MapGenerator.node_by_id(run.map_data, _selected).is_empty():
		return _selected
	var first := _first_reachable_id()
	if not first.is_empty():
		return first
	return run.current_node_id

func _is_walking() -> bool:
	return _canvas != null and _canvas.walking

func _unhandled_input(event: InputEvent) -> void:
	if _is_walking():
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.keycode:
		KEY_LEFT, KEY_UP:
			_cycle_choice(-1)
			get_viewport().set_input_as_handled()
		KEY_RIGHT, KEY_DOWN:
			_cycle_choice(1)
			get_viewport().set_input_as_handled()
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			if not _selected.is_empty() and _is_choice(_selected):
				_choose(_selected)
				get_viewport().set_input_as_handled()

func _cycle_choice(step: int) -> void:
	var ids := _valid_reachable_ids()
	if ids.is_empty():
		return
	var index := ids.find(_selected)
	if index < 0:
		index = 0 if step > 0 else ids.size() - 1
	else:
		index = posmod(index + step, ids.size())
	_select_node(str(ids[index]))

func _refresh_details() -> void:
	if _details == null:
		return
	UiTheme.clear(_details)
	var node_id := _detail_node_id()
	var node := MapGenerator.node_by_id(run.map_data, node_id)
	if node.is_empty():
		_details.add_child(UiTheme.heading("Aucun sceau", 14, UiTheme.TEXT_MUTED))
		_details.add_child(UiTheme.wrapped("Les sceaux de la couche sont encore fermés.", 10, UiTheme.TEXT_MUTED, RIGHT_W - 70))
		return
	var node_type := str(node.get("type", ""))
	var color := _node_color(node_type)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	var seal := Seal.new()
	seal.setup(node_type, 10)
	seal.state = "legend"
	seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seal.custom_minimum_size = Vector2(22, 22)
	seal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(seal)
	var title := UiTheme.heading(_display_name(node), 14, color)
	title.clip_text = true
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var badge_text := _node_role_text(node)
	var badge_color := _node_role_color(node)
	var role_badge := UiTheme.badge(badge_text, badge_color, 8)
	role_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(role_badge)
	_details.add_child(head)

	var risk := UiTheme.wrapped("%s · %s" % [str(node.get("risk", "")), str(node.get("reward", ""))], 9, UiTheme.TEXT_MUTED, RIGHT_W - 70)
	risk.max_lines_visible = 2
	_details.add_child(risk)
	var desc := UiTheme.wrapped(_node_description(node_type), 9, UiTheme.TEXT_DIM, RIGHT_W - 70)
	desc.max_lines_visible = 1
	_details.add_child(desc)

	var walking := _is_walking()
	var is_current := not run.current_node_id.is_empty() and run.current_node_id == node_id
	var reachable := _is_choice(node_id)
	var status_text := ""
	var status_color := UiTheme.TEXT_MUTED
	if walking and reachable:
		status_text = "En route vers ce sceau…"
		status_color = UiTheme.GOLD
	elif is_current:
		status_text = "Vous êtes ici."
		status_color = UiTheme.GOLD
	elif reachable:
		status_text = "Accessible · cliquez ou appuyez sur Entrée."
		status_color = UiTheme.GREEN
	elif run.visited.has(node_id):
		status_text = "Déjà traversé."
	else:
		status_text = "Hors de portée."
	var status := UiTheme.label(status_text, 9, status_color)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_details.add_child(status)

func _node_role_text(node: Dictionary) -> String:
	if str(node.get("type", "")) == "boss":
		return "GARDIEN"
	if int(node.get("row", 0)) == 0:
		return "ENTRÉE"
	var exits: int = node.get("next", []).size()
	if exits >= 3:
		return "CARREFOUR"
	if int(node.get("row", 0)) == MapGenerator.rows_for(int(run.act)) - 2:
		return "CONVERGENCE"
	if exits <= 1:
		return "PASSAGE"
	return "EMBRANCHEMENT"

func _node_role_color(node: Dictionary) -> Color:
	if str(node.get("type", "")) == "boss":
		return UiTheme.RED
	if int(node.get("row", 0)) == 0:
		return UiTheme.CYAN
	var exits: int = node.get("next", []).size()
	if exits >= 3:
		return UiTheme.GOLD
	if int(node.get("row", 0)) == MapGenerator.rows_for(int(run.act)) - 2:
		return UiTheme.CYAN
	return UiTheme.AMBER

func _on_node_selected(node_id: String) -> void:
	if _canvas == null or _canvas.walking:
		return
	if _is_choice(node_id):
		_choose(node_id)
	else:
		_select_node(node_id)

func _walk_and_enter(node_id: String) -> void:
	if _canvas == null or _canvas.walking:
		return
	if run == null or not _is_choice(node_id):
		return
	_manual_pan = false
	_selected = node_id
	_hovered_id = ""
	_canvas.set_selected(node_id)
	_canvas.set_highlight(node_id)
	_update_choice_styles()
	_canvas.walk_to(node_id, func(): node_selected.emit(node_id))
	if _canvas.walking:
		_refresh_details()

func _on_viewport_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.button_index == MOUSE_BUTTON_LEFT:
			if mouse.pressed:
				_pan_active = true
				_pan_last_y = mouse.global_position.y
			else:
				_pan_active = false
		elif mouse.button_index == MOUSE_BUTTON_WHEEL_UP and mouse.pressed:
			_pan_by(36.0)
		elif mouse.button_index == MOUSE_BUTTON_WHEEL_DOWN and mouse.pressed:
			_pan_by(-36.0)
	elif event is InputEventMouseMotion and _pan_active:
		var motion := event as InputEventMouseMotion
		var dy := motion.global_position.y - _pan_last_y
		if absf(dy) > 1.0:
			_pan_by(dy)
			_pan_last_y = motion.global_position.y

func _pan_by(delta_y: float) -> void:
	if _viewport == null or _canvas == null:
		return
	_manual_pan = true
	var bounds := _camera_bounds()
	_cam_target_y = clampf(_cam_target_y + delta_y, bounds.x, bounds.y)
	_cam_y = clampf(_cam_y + delta_y, bounds.x, bounds.y)
	_canvas.position = Vector2(_camera_x(), _cam_y)

# ---------------------------------------------------------------------------
# Camera: a soft dead zone, per-frame damping, no queued tweens.
# ---------------------------------------------------------------------------

func _camera_bounds() -> Vector2:
	var vp := _viewport.size
	var map_height: float = _canvas.size.y * _zoom
	var bottom: float = minf(0.0, vp.y - map_height - 8.0)
	return Vector2(bottom, 8.0)

func _camera_x() -> float:
	return (_viewport.size.x - _canvas.size.x * _zoom) * 0.5

func _camera_desired_y(walker_y: float) -> float:
	var vp := _viewport.size
	var ratio := 0.66 if _is_ascending() else 0.34
	var focus := (walker_y + 40.0) * _zoom
	var desired: float = vp.y * ratio - focus
	var bounds := _camera_bounds()
	return clamp(desired, bounds.x, bounds.y)

func _target_zoom() -> float:
	var denominator := maxf(1.0, float(_canvas.row_count() - 1))
	var progress := clampf(float(_canvas.focus_row()) / denominator, 0.0, 1.0)
	return lerpf(START_ZOOM, END_ZOOM, progress)

func _ready() -> void:
	set_process(true)
	set_process_unhandled_input(true)
	grab_focus.call_deferred()
	if _viewport != null and is_instance_valid(_viewport):
		_viewport.resized.connect(_on_viewport_resized)
	_on_viewport_resized()

func _on_viewport_resized() -> void:
	if _viewport == null or _canvas == null or not is_inside_tree():
		return
	if _viewport.size.x <= 1.0 or _viewport.size.y <= 1.0:
		return
	_canvas.set_width(maxf(520.0, _viewport.size.x - 14.0))
	if not _cam_ready:
		_place_canvas()
		return
	var bounds := _camera_bounds()
	_cam_target_y = clamp(_cam_target_y, bounds.x, bounds.y)
	_cam_y = clamp(_cam_y, bounds.x, bounds.y)
	_canvas.position = Vector2(_camera_x(), _cam_y)

func _place_canvas() -> void:
	if _viewport == null or _canvas == null:
		return
	if _viewport.size.x <= 1.0 or _viewport.size.y <= 1.0:
		return
	_zoom_target = _target_zoom()
	var row_now := _canvas.focus_row()
	var target := _camera_desired_y(_canvas.walker.position.y)
	var resume := _last_act == run.act and _last_row >= 0 and row_now - _last_row == 1
	if resume:
		_zoom = clampf(_last_zoom, END_ZOOM, START_ZOOM)
	else:
		_zoom = _zoom_target
	_canvas.scale = Vector2(_zoom, _zoom)
	_cam_target_y = target
	var bounds := _camera_bounds()
	if resume and absf(_last_cam_y - target) > 4.0:
		_cam_y = clampf(_last_cam_y, bounds.x, bounds.y)
	else:
		_cam_y = target
	_canvas.position = Vector2(_camera_x(), _cam_y)
	_cam_ready = true
	_last_act = run.act
	_last_row = row_now
	_last_cam_y = _cam_y
	_last_zoom = _zoom

func _process(delta: float) -> void:
	if not _cam_ready or _viewport == null or _canvas == null or _canvas.walker == null:
		return
	if not is_inside_tree():
		return
	var vp := _viewport.size
	if vp.x <= 1.0 or vp.y <= 1.0:
		return
	_zoom_target = _target_zoom()
	if absf(_zoom - _zoom_target) > 0.0005:
		_zoom = lerpf(_zoom, _zoom_target, 1.0 - exp(-2.4 * delta))
		_canvas.scale = Vector2(_zoom, _zoom)
	if not _manual_pan:
		var desired := _camera_desired_y(_canvas.walker.position.y)
		if desired > _cam_target_y + CAMERA_DEADZONE:
			_cam_target_y = desired - CAMERA_DEADZONE
		elif desired < _cam_target_y - CAMERA_DEADZONE:
			_cam_target_y = desired + CAMERA_DEADZONE
	var bounds := _camera_bounds()
	_cam_target_y = clamp(_cam_target_y, bounds.x, bounds.y)
	var alpha: float = 1.0 - exp(-CAMERA_FOLLOW * delta)
	_cam_y = lerp(_cam_y, _cam_target_y, alpha)
	if abs(_cam_y - _cam_target_y) < 0.1:
		_cam_y = _cam_target_y
	_canvas.position = Vector2(_camera_x(), _cam_y)
	_last_act = run.act
	_last_row = _canvas.focus_row()
	_last_cam_y = _cam_y
	_last_zoom = _zoom

func _roman(act: int) -> String:
	return ["I", "II", "III"][clamp(act - 1, 0, 2)]

func _act_name(act: int) -> String:
	match act:
		1: return "Les quartiers bas"
		2: return "Les tours de calcul"
		3: return "Le Noyau de Petrikor"
	return "Audit"

func _objective() -> String:
	match run.act:
		1: return "Enquêter sur la nuit de la coupure"
		2: return "Trouver qui a modifié les ordres"
		3: return "Affronter Petrikor et rendre votre verdict"
	return "Audit"

func _node_label(node_type: String) -> String:
	match node_type:
		"combat": return "Inférence"
		"elite": return "Benchmark"
		"event": return "Espace latent"
		"market": return "Dépôt open-source"
		"rest": return "Checkpoint"
		"forge": return "Station de synthèse"
		"boss": return "Gardien"
	return node_type.capitalize()

func _display_name(node: Dictionary) -> String:
	var base := _node_label(str(node.get("type", "")))
	var variant := str(node.get("variant", ""))
	if variant.is_empty():
		return base
	return "%s · %s" % [base, variant]

func _node_description(node_type: String) -> String:
	match node_type:
		"combat": return "Un Opérateur garde ce secteur."
		"elite": return "Élite · carte rare garantie."
		"event": return "Enquête à choix : Preuve ou compteurs."
		"market": return "Dépensez vos FLOPs en cartes."
		"rest": return "Repos : PV, Empreinte, Emprise."
		"forge": return "Retirez une carte du deck."
		"boss": return "Boss · Preuve + carte rare."
	return ""

func _node_color(node_type: String) -> Color:
	match node_type:
		"combat": return UiTheme.CYAN
		"elite": return UiTheme.RED
		"event": return UiTheme.PURPLE
		"market": return UiTheme.AMBER
		"rest": return UiTheme.GREEN
		"forge": return Color("d8a878")
		"boss": return UiTheme.RED
	return UiTheme.TEXT_DIM


# ===========================================================================
# Map canvas: painted plate, edge braid, seals, labels and walker.
# ===========================================================================

class MapCanvas extends Control:
	signal node_selected(node_id: String)

	const TOP := 92.0
	const STEP := 104.0
	const BOTTOM := 98.0
	const DEFAULT_WIDTH := 680.0
	const SIDE := 24.0
	const SEAL_W := 120.0
	const NODE_R := 24.0
	const BOSS_R := 32.0

	var run: RunState
	var view: MapView
	var nodes: Array = []
	var walker: Walker
	var walking := false
	var selected_id := ""
	var _row_count := 8
	var _height := 560.0
	var _width := DEFAULT_WIDTH
	var _descending := false
	var _walk_tween: Tween
	var _route_edges: Dictionary = {}
	var _route_target := ""
	var _travelled: Dictionary = {}
	var _travelled_edges: Dictionary = {}
	var _reachable: Dictionary = {}
	var _visible: Dictionary = {}
	var _backdrop: TextureRect
	var _veil: ColorRect
	var _watermark: TextureRect
	var _shade: TextureRect

	func setup(run_state: RunState, parent_view: MapView) -> void:
		run = run_state
		view = parent_view
		var direction := str(run.map_data.get("direction", "descente" if run.act >= 3 else "ascension"))
		_descending = direction == "descente"
		_row_count = max(1, run.map_data.get("rows", []).size())
		_height = TOP + float(_row_count - 1) * STEP + BOTTOM
		_width = DEFAULT_WIDTH
		custom_minimum_size = Vector2(_width, _height)
		size = custom_minimum_size
		mouse_filter = Control.MOUSE_FILTER_PASS
		_build_backdrop()
		_compute_travelled_path()
		_compute_reachable()
		_compute_visibility()
		_build_nodes()
		_relayout()

	func _build_backdrop() -> void:
		_backdrop = TextureRect.new()
		_backdrop.texture = load(view._path_texture())
		_backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_backdrop.size = Vector2(_width, _height)
		_backdrop.modulate = Color(0.46, 0.42, 0.36, 1.0)
		_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_backdrop.show_behind_parent = true
		add_child(_backdrop)
		_veil = ColorRect.new()
		_veil.color = Color(0.024, 0.021, 0.017, 0.55)
		_veil.size = Vector2(_width, _height)
		_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_veil.show_behind_parent = true
		add_child(_veil)
		_shade = TextureRect.new()
		_shade.texture = _radial_shade()
		_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_shade.stretch_mode = TextureRect.STRETCH_SCALE
		_shade.size = Vector2(_width, _height)
		_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_shade.show_behind_parent = true
		add_child(_shade)
		_watermark = TextureRect.new()
		if ResourceLoader.exists(MapView.TEX_SEAL):
			_watermark.texture = load(MapView.TEX_SEAL)
		_watermark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_watermark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_watermark.size = Vector2(430, 224)
		_watermark.position = Vector2((_width - 430) * 0.5, _height * 0.46)
		_watermark.modulate = Color(1.0, 0.94, 0.82, 0.08)
		_watermark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_watermark.show_behind_parent = true
		add_child(_watermark)

	func set_width(p_width: float) -> void:
		var target := maxf(560.0, p_width)
		if absf(target - _width) < 0.5:
			return
		_width = target
		size = Vector2(_width, _height)
		custom_minimum_size = Vector2(_width, _height)
		if _backdrop != null:
			_backdrop.size = Vector2(_width, _height)
		if _veil != null:
			_veil.size = Vector2(_width, _height)
		if _shade != null:
			_shade.size = Vector2(_width, _height)
		if _watermark != null:
			_watermark.position = Vector2((_width - 430) * 0.5, _height * 0.46)
		_relayout()
		queue_redraw()

	func _radial_shade() -> Texture2D:
		var gradient := Gradient.new()
		gradient.offsets = PackedFloat32Array([0.0, 0.62, 1.0])
		gradient.colors = PackedColorArray([
			Color(0.022, 0.020, 0.017, 0.48),
			Color(0.022, 0.020, 0.017, 0.26),
			Color(0.022, 0.020, 0.017, 0.02),
		])
		var texture := GradientTexture2D.new()
		texture.gradient = gradient
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = Vector2(0.5, 0.5)
		texture.fill_to = Vector2(1.0, 0.5)
		texture.width = 512
		texture.height = 512
		return texture

	func _node_tag(node_type: String) -> String:
		match node_type:
			"combat": return "COMBAT"
			"elite": return "ÉLITE"
			"event": return "ÉVÉNEMENT"
			"market": return "MARCHÉ"
			"rest": return "REPOS"
			"forge": return "FORGE"
			"boss": return "GARDIEN"
		return ""

	func _position_for(node: Dictionary) -> Vector2:
		var row := int(node.get("row", 0))
		var depth := row if _descending else (_row_count - 1 - row)
		var norm := float(node.get("x", -1.0))
		if norm < 0.0:
			norm = 0.12 + clampf(float(node.get("col", 0)) / 4.0, 0.0, 1.0) * 0.76
		# The trail winds: a slow lateral drift per layer and a vertical
		# stagger per column break the parallel rails of a plain grid.
		var wave := sin(float(row) * 0.85) * 0.045
		var x := SIDE + clampf(norm + wave, 0.0, 1.0) * (_width - SIDE * 2.0)
		var col := int(node.get("col", 0))
		var column_count := 1
		var rows: Array = run.map_data.get("rows", [])
		if row >= 0 and row < rows.size():
			column_count = maxi(1, (rows[row] as Array).size())
		var stagger := 0.0
		if column_count == 2:
			stagger = 18.0 if col == 0 else -18.0
		elif column_count >= 3:
			stagger = (float(col) - float(column_count - 1) * 0.5) * 22.0
		var y := TOP + float(depth) * STEP + stagger + float(node.get("y_jitter", 0.0)) * 0.6
		return Vector2(x, y)

	func row_count() -> int:
		return _row_count

	func focus_row() -> int:
		if not run.current_node_id.is_empty():
			var current := MapGenerator.node_by_id(run.map_data, run.current_node_id)
			if not current.is_empty():
				return int(current.get("row", 0))
		for node_id in run.reachable:
			var next := MapGenerator.node_by_id(run.map_data, str(node_id))
			if not next.is_empty():
				return int(next.get("row", 0))
		return 0

	func center_y_for_row(row: int) -> float:
		var depth := clampi(row, 0, _row_count - 1) if _descending else (_row_count - 1 - clampi(row, 0, _row_count - 1))
		return TOP + float(depth) * STEP + 40.0

	func _radius_for(node_type: String) -> float:
		match node_type:
			"boss": return BOSS_R
			"elite": return 27.0
			"combat": return NODE_R
		return 25.0

	func _display_radius(node_type: String, state: String) -> float:
		var base := _radius_for(node_type)
		if state == "reachable":
			return base + 3.5
		if state == "current":
			return base + 2.0
		return base

	## Reconstruct the single travelled route leading to the current seal. The
	## tour and old saves can mark every node of a layer as visited; only the
	## chain that actually reaches the current node is drawn as travelled.
	func _compute_travelled_path() -> void:
		_travelled.clear()
		_travelled_edges.clear()
		var cursor := run.current_node_id
		if cursor.is_empty() and not run.visited.is_empty():
			for index in range(run.visited.size() - 1, -1, -1):
				var candidate_id := str(run.visited[index])
				if not MapGenerator.node_by_id(run.map_data, candidate_id).is_empty():
					cursor = candidate_id
					break
		if cursor.is_empty():
			return
		var chain: Array = []
		var guard := 0
		while not cursor.is_empty() and guard < _row_count:
			guard += 1
			var node := MapGenerator.node_by_id(run.map_data, cursor)
			if node.is_empty():
				break
			chain.push_front(cursor)
			_travelled[cursor] = true
			var row := int(node.get("row", 0))
			if row <= 0:
				break
			var parent := {}
			for candidate in run.map_data["rows"][row - 1]:
				if candidate.get("next", []).has(cursor):
					if parent.is_empty() or run.visited.has(str(candidate["id"])):
						parent = candidate
						if run.visited.has(str(candidate["id"])):
							break
			if parent.is_empty():
				break
			cursor = str(parent["id"])
		for index in range(chain.size() - 1):
			_travelled_edges[_edge_key(str(chain[index]), str(chain[index + 1]))] = true

	func _compute_reachable() -> void:
		_reachable.clear()
		var ids: Array = run.reachable
		if not run.current_node_id.is_empty():
			var current := MapGenerator.node_by_id(run.map_data, run.current_node_id)
			if not current.is_empty() and not current.get("next", []).is_empty():
				ids = current.get("next", [])
		for node_id in ids:
			_reachable[str(node_id)] = true

	## Fog of war: only visited seals, reachable seals, and two layers ahead
	## stay illustrated. The rest is a sparse dust of uncharted points.
	func _compute_visibility() -> void:
		_visible.clear()
		var frontier := focus_row()
		for row_index in range(_row_count):
			if row_index > frontier + 2:
				continue
			for node in run.map_data["rows"][row_index]:
				_visible[str(node["id"])] = true
		for node_id in run.visited:
			_visible[str(node_id)] = true
		for node_id in _reachable.keys():
			_visible[str(node_id)] = true
		if not run.current_node_id.is_empty():
			_visible[run.current_node_id] = true

	func _build_nodes() -> void:
		for row in run.map_data.get("rows", []):
			for node in row:
				var node_id := str(node["id"])
				var node_type := str(node["type"])
				if not _visible.has(node_id):
					nodes.append({ "id": node_id, "node": node, "pos": Vector2.ZERO, "seal": null, "radius": _radius_for(node_type) })
					continue
				var node_state := _state_for(node_id)
				var radius := _display_radius(node_type, node_state)
				var seal := Seal.new()
				seal.setup(node_type, radius)
				seal.node_id = node_id
				seal.state = node_state
				seal.label_text = _node_tag(node_type)
				seal.label_font_size = 10
				seal.tooltip_text = "%s · %s" % [view._display_name(node), str(node.get("type", ""))]
				seal.size = Vector2(SEAL_W, radius * 2.0 + 24.0)
				seal.pressed.connect(func(): view._on_node_selected(node_id))
				seal.hovered.connect(func(): view._on_node_hovered(node_id))
				seal.unhovered.connect(func(): view._on_node_unhovered(node_id))
				add_child(seal)
				nodes.append({ "id": node_id, "node": node, "pos": Vector2.ZERO, "seal": seal, "radius": radius })

		walker = Walker.new()
		walker.size = Vector2(108, 81)
		walker.z_index = 40
		add_child(walker)

	func _relayout() -> void:
		for entry in nodes:
			var node: Dictionary = entry["node"]
			var radius: float = entry["radius"]
			var pos := _position_for(node)
			entry["pos"] = pos
			var seal = entry.get("seal")
			if seal != null and is_instance_valid(seal):
				seal.size = Vector2(SEAL_W, radius * 2.0 + 24.0)
				seal.position = pos - Vector2(SEAL_W * 0.5, radius + 3.0)
		if walker != null and not walking:
			var anchor = _walker_anchor()
			if anchor != null:
				walker.position = _walker_target(anchor)
		queue_redraw()

	func _walker_anchor():
		if not run.current_node_id.is_empty():
			var current = _find(run.current_node_id)
			if current != null:
				return current
		if not run.reachable.is_empty():
			var next = _find(str(run.reachable[0]))
			if next != null:
				return next
		for entry in nodes:
			if entry["node"].get("row", 0) == 0:
				return entry
		return nodes[0] if not nodes.is_empty() else null

	func _walker_target(entry: Dictionary) -> Vector2:
		var node: Dictionary = entry["node"]
		var pos: Vector2 = entry["pos"]
		var node_type := str(node.get("type", ""))
		var offset_y := 10.0 if _descending else -66.0
		if node_type == "boss":
			offset_y = -82.0 if _descending else 12.0
		elif _descending and pos.y > _height - 130.0:
			offset_y = -66.0
		elif not _descending and pos.y < 130.0:
			offset_y = 12.0
		var target := Vector2(pos.x - walker.size.x * 0.5, pos.y + offset_y)
		target.x = clampf(target.x, 0.0, _width - walker.size.x)
		target.y = clampf(target.y, 2.0, _height - walker.size.y)
		return target

	func _state_for(node_id: String) -> String:
		if not run.current_node_id.is_empty() and node_id == run.current_node_id:
			return "current"
		if _travelled.has(node_id):
			return "visited"
		if _reachable.has(node_id):
			return "reachable"
		var node := MapGenerator.node_by_id(run.map_data, node_id)
		if not node.is_empty() and int(node.get("row", 0)) == focus_row() + 1:
			return "preview"
		return "locked"

	func set_selected(node_id: String) -> void:
		selected_id = node_id
		for entry in nodes:
			var seal: Seal = entry.get("seal")
			if is_instance_valid(seal):
				seal.set_selected(str(entry["id"]) == node_id)

	func set_highlight(node_id: String) -> void:
		_route_target = node_id
		_route_edges.clear()
		if not node_id.is_empty() and (_reachable.has(node_id) or run.visited.has(node_id)):
			var path := _route_path(node_id)
			for index in range(path.size() - 1):
				_route_edges[_edge_key(str(path[index]), str(path[index + 1]))] = true
		for entry in nodes:
			var seal: Seal = entry.get("seal")
			if is_instance_valid(seal):
				seal.set_route_highlight(str(entry["id"]) == node_id)
		queue_redraw()

	func _edge_key(from_id: String, to_id: String) -> String:
		return from_id + ">" + to_id

	func _route_path(target_id: String) -> Array:
		if target_id == run.current_node_id:
			return _ancestry_path(target_id)
		if _reachable.has(target_id):
			if run.current_node_id.is_empty():
				return [target_id]
			var path := _ancestry_path(run.current_node_id)
			if path.is_empty():
				return [target_id]
			path.append(target_id)
			return path
		if run.visited.has(target_id):
			return _ancestry_path(target_id)
		return _bfs_path(target_id)

	func _ancestry_path(node_id: String) -> Array:
		var path: Array = []
		var cursor := node_id
		var guard := 0
		while not cursor.is_empty() and guard < _row_count:
			guard += 1
			var node := MapGenerator.node_by_id(run.map_data, cursor)
			if node.is_empty():
				break
			path.push_front(cursor)
			var row := int(node.get("row", 0))
			if row <= 0:
				break
			var parent := {}
			for candidate in run.map_data["rows"][row - 1]:
				if candidate.get("next", []).has(cursor):
					if parent.is_empty() or run.visited.has(str(candidate["id"])):
						parent = candidate
						if run.visited.has(str(candidate["id"])):
							break
			if parent.is_empty():
				break
			cursor = str(parent["id"])
		return path

	func _bfs_path(target_id: String) -> Array:
		var rows: Array = run.map_data.get("rows", [])
		if rows.is_empty():
			return []
		var parents := {}
		var queue: Array = []
		for node in rows[0]:
			var id := str(node["id"])
			parents[id] = ""
			queue.append(id)
		while not queue.is_empty():
			var node_id: String = queue.pop_front()
			if node_id == target_id:
				break
			var node := MapGenerator.node_by_id(run.map_data, node_id)
			for next_id in node.get("next", []):
				var next_key := str(next_id)
				if not parents.has(next_key):
					parents[next_key] = node_id
					queue.append(next_key)
		if not parents.has(target_id):
			return []
		var path: Array = []
		var cursor := target_id
		while true:
			path.push_front(cursor)
			cursor = str(parents.get(cursor, ""))
			if cursor.is_empty():
				break
		return path

	func walk_to(node_id: String, on_done: Callable) -> void:
		if walking:
			return
		var entry = _find(node_id)
		if entry == null or not _reachable.has(node_id):
			return
		walking = true
		if _walk_tween != null and _walk_tween.is_valid():
			_walk_tween.kill()
		var target: Vector2 = _walker_target(entry)
		var distance := walker.position.distance_to(target)
		var duration: float = clamp(distance / 280.0, 0.34, 0.72)
		var delta_x: float = target.x - walker.position.x
		var delta_y: float = target.y - walker.position.y
		var direction := "back"
		var flip := false
		if abs(delta_x) > abs(delta_y) * 1.3:
			direction = "sideA"
			flip = delta_x < 0.0
		elif delta_y > 10.0:
			direction = "front"
		walker.start_walk(direction, flip)
		Sfx.play("step", -12.0)
		_walk_tween = create_tween().set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
		_walk_tween.tween_property(walker, "position", target, duration)
		_walk_tween.tween_callback(func():
			if not walking:
				return
			walking = false
			_walk_tween = null
			walker.stop_walk()
			Sfx.play("click", -18.0)
			on_done.call()
		)

	func _draw() -> void:
		# The engraved plate first: quiet dark field, double gold rule.
		_draw_engraved_frame()
		# Quiet expedition routes, then accessible branches, then the lit route.
		_draw_fog_marks()
		_draw_edges(0)
		_draw_edges(1)
		_draw_edges(2)

	## The plate of the engraved table: a dark lacquered field with a
	## double gold rule inset and corner ticks, under every seal and route.
	func _draw_engraved_frame() -> void:
		var frame := Rect2(10, 10, _width - 20.0, _height - 20.0)
		draw_rect(frame, Color(0.78, 0.62, 0.33, 0.34), false, 1.2)
		var inner := Rect2(16, 16, _width - 32.0, _height - 32.0)
		draw_rect(inner, Color(0.78, 0.62, 0.33, 0.16), false, 1.0)
		for corner in [Vector2(10, 10), Vector2(_width - 10.0, 10), Vector2(10, _height - 10.0), Vector2(_width - 10.0, _height - 10.0)]:
			var dir_x := -1.0 if corner.x < _width * 0.5 else 1.0
			var dir_y := -1.0 if corner.y < _height * 0.5 else 1.0
			draw_line(corner, corner + Vector2(16.0 * dir_x, 0), Color(0.86, 0.70, 0.38, 0.55), 2.0, true)
			draw_line(corner, corner + Vector2(0, 16.0 * dir_y), Color(0.86, 0.70, 0.38, 0.55), 2.0, true)
		var band := Color(0.02, 0.017, 0.013, 0.16)
		draw_rect(Rect2(0, 0, _width, 26), band, true)
		draw_rect(Rect2(0, _height - 26.0, _width, 26), band, true)

	func _draw_fog_marks() -> void:
		for entry in nodes:
			if _visible.has(str(entry["id"])):
				continue
			var pos: Vector2 = entry["pos"]
			draw_circle(pos, 3.4, Color(0.78, 0.66, 0.46, 0.10))
			draw_circle(pos, 1.4, Color(1.0, 0.90, 0.70, 0.16))

	func _draw_edges(priority_pass: int) -> void:
		for entry in nodes:
			var node: Dictionary = entry["node"]
			var from_node_id := str(entry["id"])
			if not _visible.has(from_node_id):
				continue
			for next_id in node.get("next", []):
				var target_id := str(next_id)
				if not _visible.has(target_id):
					continue
				var target = _find(target_id)
				if target == null:
					continue
				var on_route := _route_edges.has(_edge_key(from_node_id, str(next_id)))
				var from_current := (not run.current_node_id.is_empty() and run.current_node_id == from_node_id) or (run.current_node_id.is_empty() and _reachable.has(from_node_id))
				var main_edge := str(node.get("main_next", "")) == str(next_id)
				var priority := 2 if on_route else (1 if from_current else 0)
				if priority != priority_pass:
					continue
				var from: Vector2 = entry["pos"]
				var to: Vector2 = target["pos"]
				var points := _edge_points(from, to, float(entry["radius"]), float(target["radius"]))
				if on_route:
					draw_polyline(points, Color(1.0, 0.86, 0.48, 0.16), 11.0, true)
					draw_polyline(points, Color(1.0, 0.94, 0.70, 1.0), 2.6, true)
					_draw_arrow(points, Color(1.0, 0.94, 0.70, 1.0), 1.1)
				elif from_current:
					draw_polyline(points, Color(0.95, 0.73, 0.32, 0.14), 7.0, true)
					draw_polyline(points, Color(0.97, 0.80, 0.44, 0.96), 2.2, true)
					_draw_arrow(points, Color(0.97, 0.80, 0.44, 0.96), 1.0)
				elif _travelled_edges.has(_edge_key(from_node_id, str(next_id))):
					draw_polyline(points, Color(0.10, 0.085, 0.065, 0.28), 3.2, true)
					_draw_dashed(points, Color(0.86, 0.80, 0.67, 0.62), 1.9)
				elif main_edge:
					draw_polyline(points, Color(0.10, 0.08, 0.05, 0.35), 3.4, true)
					_draw_dashed(points, Color(0.88, 0.70, 0.38, 0.60), 1.9)
				else:
					draw_polyline(points, Color(0.08, 0.07, 0.055, 0.26), 3.0, true)
					_draw_dashed(points, Color(0.64, 0.52, 0.34, 0.62), 1.6)

	func _draw_dashed(points: PackedVector2Array, color: Color, width: float) -> void:
		for index in range(points.size() - 1):
			if index % 3 == 2:
				continue
			draw_line(points[index], points[index + 1], color, width, true)

	func _edge_points(from: Vector2, to: Vector2, from_radius: float, to_radius: float) -> PackedVector2Array:
		var dir := 1.0 if to.y > from.y else -1.0
		var start := from + Vector2(0, dir * (from_radius + 4.0))
		var end := to - Vector2(0, dir * (to_radius + 4.0))
		var delta := end - start
		var perpendicular := Vector2(-delta.y, delta.x).normalized()
		var bow := clampf(delta.x * 0.08, -11.0, 11.0)
		var control_one := start + Vector2(0, delta.y * 0.38) + perpendicular * bow
		var control_two := end - Vector2(0, delta.y * 0.38) + perpendicular * bow
		var points := PackedVector2Array()
		for step in range(21):
			var t := float(step) / 20.0
			var inv := 1.0 - t
			points.append(start * inv * inv * inv + control_one * 3.0 * inv * inv * t + control_two * 3.0 * inv * t * t + end * t * t * t)
		return points

	func _draw_arrow(points: PackedVector2Array, color: Color, arrow_scale: float = 1.0) -> void:
		if points.size() < 3:
			return
		var index := clampi(int(round(float(points.size() - 1) * 0.56)), 1, points.size() - 2)
		var direction := (points[index + 1] - points[index - 1]).normalized()
		if direction == Vector2.ZERO:
			return
		var side := Vector2(-direction.y, direction.x)
		var tip := points[index] + direction * 5.5 * arrow_scale
		var base := points[index] - direction * 3.5 * arrow_scale
		var triangle := PackedVector2Array([tip, base + side * 3.6 * arrow_scale, base - side * 3.6 * arrow_scale])
		draw_colored_polygon(triangle, color)

	func _find(node_id):
		for entry in nodes:
			if str(entry["id"]) == str(node_id):
				return entry
		return null


# ===========================================================================
# Seal: circular audit medallion with a drawn icon, state ring and short tag.
# ===========================================================================

class Seal extends Control:
	signal pressed
	signal hovered
	signal unhovered

	const COLORS := {
		"combat": "6fd0c2", "elite": "e06a4c", "event": "b394dc",
		"market": "d9a441", "rest": "8fbf6a", "forge": "d8a878", "boss": "e06a4c",
	}

	var node_type: String = "combat"
	var node_id: String = ""
	var state: String = "locked"
	var radius: float = 20.0
	var label_text: String = ""
	var label_font_size: int = 9
	var selected := false
	var route_highlight := false
	var _hover := false
	var _press_active := false
	var _press_pos := Vector2.ZERO

	func setup(p_type: String, p_radius: float) -> void:
		node_type = p_type
		radius = p_radius
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mouse_entered.connect(func(): _hover = true; hovered.emit(); queue_redraw())
		mouse_exited.connect(func(): _hover = false; unhovered.emit(); queue_redraw())

	func set_selected(value: bool) -> void:
		if selected == value:
			return
		selected = value
		queue_redraw()

	func set_route_highlight(value: bool) -> void:
		if route_highlight == value:
			return
		route_highlight = value
		queue_redraw()

	func _process(_delta: float) -> void:
		if state == "reachable" or state == "current" or _hover or selected or route_highlight:
			queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_press_pos = event.global_position
				_press_active = true
			elif _press_active:
				_press_active = false
				if event.global_position.distance_to(_press_pos) <= 16.0:
					hovered.emit()
					pressed.emit()
					accept_event()

	func _center() -> Vector2:
		return Vector2(size.x * 0.5, radius + 3.0)

	func _draw() -> void:
		var color: Color = Color(COLORS.get(node_type, "d9a441"))
		var locked := state == "locked"
		var preview := state == "preview"
		var visited := state == "visited"
		var alpha := 1.0
		if locked:
			alpha = 0.30
		elif preview:
			alpha = 0.50
		elif visited:
			alpha = 0.62
		var center := _center()
		var r: float = min(radius, size.x * 0.5 - 2.0)
		var compact := r < 14.0
		var reachable := state == "reachable"
		var current := state == "current"

		_ellipse(center + Vector2(0, r * 0.74), r * 0.94, r * 0.34, Color(0, 0, 0, 0.34 * alpha))

		if reachable and not compact:
			var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 420.0)
			draw_circle(center, r + 9.0, Color(0.95, 0.76, 0.38, 0.12 + 0.08 * pulse))
			draw_arc(center, r + 4.5, 0, TAU, 40, Color(0.98, 0.80, 0.42, 0.92), 2.2, true)
		if current and not compact:
			draw_circle(center, r + 7.0, Color(0.56, 0.75, 0.42, 0.16))
			draw_arc(center, r + 3.0, 0, TAU, 44, Color(0.62, 0.82, 0.46, 0.98), 2.4, true)
		if node_type == "boss" and not compact:
			draw_arc(center, r + 7.0, 0, TAU, 48, Color(0.88, 0.34, 0.25, 0.46 * alpha), 2.0, true)

		var body := Color(0.048, 0.043, 0.035, 0.96)
		var inner := Color(0.075, 0.063, 0.048, 0.94)
		if reachable:
			body = Color(0.060, 0.052, 0.038, 0.98)
			inner = Color(0.105, 0.084, 0.052, 0.98)
		draw_circle(center, r, Color(body.r, body.g, body.b, body.a * maxf(alpha, 0.55)))
		draw_circle(center, maxf(1.0, r - 3.5), Color(inner.r, inner.g, inner.b, inner.a * maxf(alpha, 0.55)))
		var ring := Color(0.72, 0.57, 0.32, alpha)
		if reachable:
			ring = Color(0.98, 0.80, 0.42, 1.0)
		elif current:
			ring = Color(0.62, 0.82, 0.46, 1.0)
		elif visited:
			ring = Color(0.80, 0.75, 0.63, 0.72)
		draw_arc(center, r, 0, TAU, 44, ring, 2.3, true)
		draw_arc(center, r - 4.0, 0, TAU, 44, Color(color.r, color.g, color.b, (0.72 if reachable or current else 0.50) * maxf(alpha, 0.50)), 1.1, true)
		if not compact:
			draw_arc(center, r - 7.0, PI * 1.12, PI * 1.78, 16, Color(1.0, 0.93, 0.78, 0.24 * maxf(alpha, 0.55)), 1.2, true)

		if _hover:
			draw_arc(center, r + 5.0, 0, TAU, 44, Color(0.96, 0.92, 0.82, 0.48 if locked else 0.72), 1.4, true)
		if selected:
			draw_arc(center, r + 7.5, 0, TAU, 48, Color(0.98, 0.95, 0.88, 0.96), 2.0, true)
			draw_arc(center, r + 10.0, 0, TAU, 48, Color(0.98, 0.95, 0.88, 0.28), 1.0, true)
		if route_highlight:
			var glow := 0.55 + 0.45 * sin(Time.get_ticks_msec() / 320.0)
			draw_circle(center, r + 6.0, Color(1.0, 0.86, 0.45, 0.09 + 0.05 * glow))
			draw_arc(center, r + 12.0, 0, TAU, 48, Color(1.0, 0.90, 0.58, 0.88), 2.2, true)

		var icon_alpha := 1.0
		if locked:
			icon_alpha = 0.38
		elif preview:
			icon_alpha = 0.58
		elif visited:
			icon_alpha = 0.66
		_draw_icon(center, r, Color(color.r, color.g, color.b, icon_alpha), compact)
		if visited or current:
			_draw_check(center + Vector2(r * 0.70, r * 0.70), maxf(alpha, 0.70), compact)

		if current and not compact:
			var font := UiTheme.mono("bold")
			var text := "VOUS"
			var plaque_w := 36.0
			var plaque_x := center.x + r + 6.0
			if plaque_x + plaque_w > size.x - 2.0:
				plaque_x = center.x - r - 6.0 - plaque_w
			draw_rect(Rect2(plaque_x, center.y - 6.0, plaque_w, 12.0), Color(0.04, 0.035, 0.03, 0.86), true)
			draw_string(font, Vector2(plaque_x, center.y + 3.5), text, HORIZONTAL_ALIGNMENT_CENTER, plaque_w, 8, UiTheme.GOLD)

		if label_text != "" and not compact:
			var font := UiTheme.sans("bold")
			var font_size := label_font_size
			var baseline := center.y + r + 14.0
			var tag_color := Color(color.r, color.g, color.b, 0.98)
			if reachable:
				tag_color = Color(color.r, color.g, color.b, 1.0)
			elif current:
				tag_color = UiTheme.GREEN
			elif visited:
				tag_color = Color(0.78, 0.73, 0.61, 0.72)
			elif preview:
				tag_color = Color(color.r, color.g, color.b, 0.55)
			elif locked:
				tag_color = Color(color.r, color.g, color.b, 0.26)
			for offset in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
				draw_string(font, Vector2(0, baseline) + offset, label_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, Color(0.018, 0.018, 0.016, 0.92))
			draw_string(font, Vector2(0, baseline), label_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, tag_color)

	func _draw_check(center: Vector2, alpha: float, compact: bool) -> void:
		var badge := 4.2 if compact else 5.6
		draw_circle(center, badge, Color(0.035, 0.04, 0.03, 0.94))
		draw_arc(center, badge, 0, TAU, 24, Color(0.62, 0.82, 0.46, 0.85 * alpha), 1.1, true)
		draw_line(center + Vector2(-2.4, 0.0), center + Vector2(-0.5, 2.0), UiTheme.GREEN, 1.3, true)
		draw_line(center + Vector2(-0.5, 2.0), center + Vector2(2.7, -2.0), UiTheme.GREEN, 1.3, true)

	func _ellipse(center: Vector2, rx: float, ry: float, color: Color) -> void:
		draw_set_transform(center, 0.0, Vector2(1.0, maxf(0.01, ry / maxf(rx, 0.01))))
		draw_circle(Vector2.ZERO, rx, color)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func _draw_icon(center: Vector2, r: float, color: Color, compact: bool) -> void:
		var s := r * (0.62 if compact else 0.58)
		match node_type:
			"combat":
				draw_line(center + Vector2(-s, -s), center + Vector2(s, s), color, 1.9, true)
				draw_line(center + Vector2(s, -s), center + Vector2(-s, s), color, 1.9, true)
				draw_line(center + Vector2(-s * 0.70, -s * 0.10), center + Vector2(-s * 0.10, -s * 0.70), color, 1.3, true)
				draw_line(center + Vector2(s * 0.70, s * 0.10), center + Vector2(s * 0.10, s * 0.70), color, 1.3, true)
			"elite":
				var points := PackedVector2Array()
				for index in range(10):
					var angle := -PI * 0.5 + float(index) * PI / 5.0
					var length := s * (1.0 if index % 2 == 0 else 0.42)
					points.append(center + Vector2(cos(angle), sin(angle)) * length)
				draw_colored_polygon(points, color)
			"event":
				var eye := PackedVector2Array([
					center + Vector2(-s * 1.05, 0),
					center + Vector2(0, -s * 0.58),
					center + Vector2(s * 1.05, 0),
					center + Vector2(0, s * 0.58),
					center + Vector2(-s * 1.05, 0),
				])
				draw_polyline(eye, color, 1.5, true)
				draw_circle(center, s * 0.20, color)
			"market":
				draw_arc(center, s * 0.78, 0, TAU, 26, color, 1.6, true)
				var diamond := PackedVector2Array([
					center + Vector2(0, -s * 0.34),
					center + Vector2(s * 0.34, 0),
					center + Vector2(0, s * 0.34),
					center + Vector2(-s * 0.34, 0),
					center + Vector2(0, -s * 0.34),
				])
				draw_polyline(diamond, color, 1.3, true)
			"rest":
				var tent := PackedVector2Array([
					center + Vector2(-s * 0.92, s * 0.62),
					center + Vector2(0, -s * 0.72),
					center + Vector2(s * 0.92, s * 0.62),
				])
				draw_polyline(tent, color, 1.7, true)
				draw_line(center + Vector2(-s * 1.05, s * 0.62), center + Vector2(s * 1.05, s * 0.62), color, 1.4, true)
				draw_line(center + Vector2(0, s * 0.62), center + Vector2(0, s * 0.05), color, 1.2, true)
			"forge":
				draw_line(center + Vector2(-s * 0.62, s * 0.74), center + Vector2(s * 0.18, -s * 0.10), color, 2.0, true)
				draw_line(center + Vector2(-s * 0.05, -s * 0.62), center + Vector2(s * 0.66, s * 0.02), color, 4.2, true)
				draw_line(center + Vector2(s * 0.12, -s * 0.55), center + Vector2(s * 0.58, -s * 0.10), Color(0.98, 0.92, 0.80, color.a * 0.65), 1.1, true)
			"boss":
				var crown := PackedVector2Array([
					center + Vector2(-s * 0.92, s * 0.50),
					center + Vector2(-s * 0.92, -s * 0.16),
					center + Vector2(-s * 0.48, s * 0.08),
					center + Vector2(-s * 0.20, -s * 0.64),
					center + Vector2(0, -s * 0.12),
					center + Vector2(s * 0.20, -s * 0.64),
					center + Vector2(s * 0.48, s * 0.08),
					center + Vector2(s * 0.92, -s * 0.16),
					center + Vector2(s * 0.92, s * 0.50),
				])
				draw_colored_polygon(crown, Color(color.r, color.g, color.b, color.a * 0.92))
				var outline := crown.duplicate()
				outline.append(crown[0])
				draw_polyline(outline, Color(1.0, 0.90, 0.78, color.a * 0.75), 1.1, true)


## The auditor: a small isometric walker with a coat, a hat and a lantern.
class Walker extends Control:
	var walking := false
	var _direction := "front"
	var _frame := 0
	var _timer := 0.0
	var _flip := false

	func start_walk(direction: String, flip: bool = false) -> void:
		walking = true
		_direction = direction
		_flip = flip
		_frame = 0
		_timer = 0.0

	func stop_walk() -> void:
		walking = false
		_frame = 0
		queue_redraw()

	func _process(delta: float) -> void:
		if not walking:
			return
		_timer += delta
		if _timer >= 0.11:
			_timer = 0.0
			_frame = (_frame + 1) % 4
			queue_redraw()

	func _draw() -> void:
		var set := Persona.frames(_direction)
		if set.is_empty():
			return
		var texture: Texture2D = set[_frame % set.size()] if walking else Persona.idle()
		if texture == null:
			return
		var feet := Vector2(size.x * 0.5, size.y * 0.9)
		var shadow := PackedVector2Array()
		for i in range(22):
			var a := TAU * i / 22.0
			shadow.append(feet + Vector2(cos(a) * 22, sin(a) * 6))
		draw_colored_polygon(shadow, Color(0, 0, 0, 0.38))
		if _flip and walking:
			draw_set_transform(Vector2(size.x, 0), 0, Vector2(-1, 1))
		draw_texture_rect(texture, Rect2(Vector2.ZERO, size), false)
		if _flip and walking:
			draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
