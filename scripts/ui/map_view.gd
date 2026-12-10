class_name MapView
extends Control

## Act path: an illustrated scroll, brass seals, and an isometric auditor who
## walks from seal to seal while the camera follows.

signal node_selected(node_id: String)
signal deck_requested
signal menu_requested

const LEFT_W := 200
const RIGHT_W := 246
const STAT_W := 66
const SIDE_H := 567
const CAMERA_DEADZONE := 32.0
const CAMERA_FOLLOW := 5.5

var run: RunState
var _details: VBoxContainer
var _selected: String = ""
var _viewport: Control
var _beats: Array = []
var _canvas: MapCanvas
var _cam_y := 0.0
var _cam_target_y := 0.0
var _cam_ready := false

func setup(run_state: RunState, beats: Array = []) -> void:
	run = run_state
	_beats = beats
	_build()

func _build() -> void:
	UiTheme.clear(self)
	add_child(UiTheme.background(""))

	# Default selection: the next seal worth looking at, not a past one.
	if _selected.is_empty() and run != null and not run.reachable.is_empty():
		_selected = str(run.reachable[0])

	var bg := TextureRect.new()
	bg.texture = load(_path_texture())
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var shade := ColorRect.new()
	shade.color = Color(0.04, 0.035, 0.03, 0.55)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	margin.add_child(root)
	root.add_child(_build_header())

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)
	body.add_child(_build_left())
	var center := VBoxContainer.new()
	center.add_theme_constant_override("separation", 8)
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.add_child(_build_path())
	center.add_child(_build_voice())
	body.add_child(center)
	body.add_child(_build_right())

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

func _build_header() -> Control:
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", UiTheme.panel_style(Color(0.06, 0.05, 0.04, 0.92), UiTheme.LINE, 1, 6))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	bar.add_child(row)

	var titles := VBoxContainer.new()
	titles.add_theme_constant_override("separation", 1)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.clip_contents = true
	var act_name := _act_name(run.act)
	if run.act >= 3:
		act_name += " · " + ("cohabitation" if run.route == "cohabitation" else "apocalypse")
	var act_label := UiTheme.heading("ACTE %s : %s" % [_roman(run.act), act_name.to_upper()], 17)
	act_label.clip_text = true
	titles.add_child(act_label)
	var objective := UiTheme.label("Couche %d / 12 · %s" % [run.floor_index, _objective()], 11, UiTheme.TEXT_MUTED)
	objective.clip_text = true
	titles.add_child(objective)
	row.add_child(titles)

	# Fixed-width stat slots: the header never breathes with changing digits.
	row.add_child(_stat("SANTÉ", "%d" % run.hp, UiTheme.RED))
	row.add_child(_stat("FLOPs", "%d" % run.flops, UiTheme.AMBER))
	row.add_child(_stat("EMPREINTE", "%d" % run.empreinte, UiTheme.RED if run.empreinte > 50 else UiTheme.TEXT_DIM))
	row.add_child(_stat("EMPRISE", "%d" % run.emprise, UiTheme.PURPLE if run.emprise > 50 else UiTheme.TEXT_DIM))
	row.add_child(_stat("PREUVES", "%d/3" % run.proofs, UiTheme.GOLD))

	var deck := UiTheme.button("DECK · %d" % run.deck.size(), 12)
	deck.custom_minimum_size = Vector2(110, 36)
	deck.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	deck.pressed.connect(func(): deck_requested.emit())
	row.add_child(deck)
	var menu := UiTheme.ghost_button("MENU", 12)
	menu.custom_minimum_size = Vector2(86, 36)
	menu.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	menu.pressed.connect(func(): menu_requested.emit())
	row.add_child(menu)
	return bar

func _stat(title: String, value: String, color: Color) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	box.custom_minimum_size = Vector2(STAT_W, 0)
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var head := UiTheme.overline(title, UiTheme.TEXT_MUTED)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.clip_text = true
	box.add_child(head)
	var val := UiTheme.number(value, 14, color)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(val)
	return box

func _build_left() -> Control:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(LEFT_W, SIDE_H)
	frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	frame.add_theme_stylebox_override("panel", UiTheme.panel_style(Color(0.06, 0.05, 0.04, 0.9), UiTheme.LINE, 1, 6))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	frame.add_child(column)
	column.add_child(UiTheme.heading("Légende", 15))
	column.add_child(UiTheme.divider())
	var entries := [
		["combat", "Inférence", "Combat standard"],
		["elite", "Benchmark", "Élite · carte rare"],
		["event", "Espace latent", "Événement à choix"],
		["market", "Dépôt", "Marché de calcul"],
		["rest", "Checkpoint", "Repos"],
		["forge", "Synthèse", "Retirer une carte"],
		["boss", "Gardien", "Boss d'acte"],
	]
	for entry in entries:
		column.add_child(_legend_row(str(entry[0]), str(entry[1]), str(entry[2])))
	column.add_child(UiTheme.vspacer())
	column.add_child(UiTheme.divider())
	var hint := UiTheme.wrapped("Sceau allumé : accessible. Clique pour t'y rendre. Les sceaux éteints restent consultables.", 11, UiTheme.TEXT_MUTED, 172)
	hint.max_lines_visible = 4
	column.add_child(hint)
	return frame

func _legend_row(node_type: String, label_text: String, detail: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	row.custom_minimum_size = Vector2(0, 30)
	var seal := Seal.new()
	seal.setup(node_type, 10)
	seal.state = "legend"
	seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seal.custom_minimum_size = Vector2(22, 22)
	seal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(seal)
	var texts := VBoxContainer.new()
	texts.add_theme_constant_override("separation", 0)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.clip_contents = true
	var title := UiTheme.label(label_text, 12, UiTheme.TEXT, "medium")
	title.clip_text = true
	texts.add_child(title)
	var sub := UiTheme.label(detail, 10, UiTheme.TEXT_MUTED)
	sub.clip_text = true
	texts.add_child(sub)
	row.add_child(texts)
	return row

func _build_path() -> Control:
	var frame := PanelContainer.new()
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.add_theme_stylebox_override("panel", UiTheme.panel_style(Color(0.03, 0.03, 0.02, 0.25), UiTheme.LINE, 1, 6))
	_viewport = Control.new()
	_viewport.clip_contents = true
	_viewport.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_viewport.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_viewport.mouse_filter = Control.MOUSE_FILTER_PASS
	frame.add_child(_viewport)
	_canvas = MapCanvas.new()
	_canvas.setup(run, self)
	_canvas.node_selected.connect(_on_node_selected)
	_viewport.add_child(_canvas)
	return frame

func _build_voice() -> Control:
	var bar := PanelContainer.new()
	bar.custom_minimum_size = Vector2(0, 56)
	bar.add_theme_stylebox_override("panel", UiTheme.panel_style(Color(0.06, 0.05, 0.04, 0.92), UiTheme.LINE, 1, 6))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	bar.add_child(row)
	row.add_child(UiTheme.overline("Petrikor", UiTheme.RED))
	row.add_child(UiTheme.vdivider(UiTheme.LINE_SOFT))
	var line := "…"
	if not _beats.is_empty():
		var beat: Dictionary = _beats[run.floor_index % _beats.size()]
		line = str(beat.get("text", ""))
	var label := UiTheme.text_block("« %s »" % line, 12, UiTheme.TEXT_DIM, 32, 2)
	label.custom_minimum_size = Vector2(0, 32)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.size_flags_vertical = Control.SIZE_FILL
	row.add_child(label)
	return bar

func _build_right() -> Control:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(RIGHT_W, SIDE_H)
	frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	frame.add_theme_stylebox_override("panel", UiTheme.panel_style(Color(0.06, 0.05, 0.04, 0.92), UiTheme.LINE, 1, 6))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	frame.add_child(column)
	column.add_child(UiTheme.heading("Prochain sceau", 15))
	column.add_child(UiTheme.divider())
	_details = VBoxContainer.new()
	_details.add_theme_constant_override("separation", 8)
	_details.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_details)
	_refresh_details()
	return frame

func _is_walking() -> bool:
	return _canvas != null and _canvas.walking

func _refresh_details() -> void:
	if _details == null:
		return
	UiTheme.clear(_details)
	var node_id := _selected
	if node_id.is_empty() and not run.reachable.is_empty():
		node_id = str(run.reachable[0])
	var node := MapGenerator.node_by_id(run.map_data, node_id)
	if node.is_empty():
		_details.add_child(UiTheme.heading("Aucun sceau", 17, UiTheme.TEXT_MUTED))
		_details.add_child(UiTheme.wrapped("Les sceaux de la couche sont encore fermés.", 12, UiTheme.TEXT_MUTED, 214))
		_details.add_child(UiTheme.vspacer())
		_details.add_child(_disabled_action("AUCUNE CIBLE"))
		return
	var node_type := str(node.get("type", ""))
	var color := _node_color(node_type)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	var seal := Seal.new()
	seal.setup(node_type, 13)
	seal.state = "legend"
	seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seal.custom_minimum_size = Vector2(30, 30)
	seal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(seal)
	var title := UiTheme.heading(_node_label(node_type), 17, color)
	title.clip_text = true
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	_details.add_child(head)
	var desc := UiTheme.wrapped(_node_description(node_type), 12, UiTheme.TEXT_DIM, 214)
	desc.max_lines_visible = 4
	_details.add_child(desc)
	_details.add_child(UiTheme.vspacer())
	_details.add_child(UiTheme.divider())

	var walking := _is_walking()
	var is_current := not run.current_node_id.is_empty() and run.current_node_id == node_id
	var reachable := run.reachable.has(node_id)
	var status_text := ""
	var status_color := UiTheme.TEXT_MUTED
	var action_text := ""
	if walking and reachable:
		status_text = "L'auditeur est en route vers ce sceau."
		status_color = UiTheme.GOLD
		action_text = "MARCHE EN COURS"
	elif is_current:
		status_text = "Vous êtes ici."
		status_color = UiTheme.GOLD
		action_text = "VOUS ÊTES ICI"
	elif reachable:
		status_text = "Accessible depuis votre position."
		status_color = UiTheme.GREEN
		action_text = "MARCHER JUSQU'ICI"
	elif run.visited.has(node_id):
		status_text = "Déjà traversé."
		action_text = "DÉJÀ TRAVERSÉ"
	else:
		status_text = "Hors de portée."
		action_text = "HORS DE PORTÉE"
	var status := UiTheme.label(status_text, 11, status_color)
	status.clip_text = true
	_details.add_child(status)
	if reachable and not walking:
		var go := UiTheme.primary_button("Marcher jusqu'ici", 14)
		go.custom_minimum_size = Vector2(0, 46)
		go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		go.pressed.connect(func(): _walk_and_enter(node_id))
		_details.add_child(go)
	else:
		_details.add_child(_disabled_action(action_text))

func _disabled_action(text_value: String) -> Button:
	var button := UiTheme.button(text_value, 13)
	button.custom_minimum_size = Vector2(0, 46)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.disabled = true
	button.focus_mode = Control.FOCUS_NONE
	return button

func _on_node_selected(node_id: String) -> void:
	# One walk at a time: a second click must not queue a tween or a second entry.
	if _canvas == null or _canvas.walking:
		return
	_selected = node_id
	_canvas.set_selected(node_id)
	_refresh_details()
	if run.reachable.has(node_id):
		_walk_and_enter(node_id)

func _walk_and_enter(node_id: String) -> void:
	if _canvas == null or _canvas.walking:
		return
	if run == null or not run.reachable.has(node_id):
		return
	_selected = node_id
	_canvas.set_selected(node_id)
	_canvas.walk_to(node_id, func(): node_selected.emit(node_id))
	if _canvas.walking:
		_refresh_details()

# ---------------------------------------------------------------------------
# Camera: a soft dead zone, per-frame damping, no queued tweens.
# ---------------------------------------------------------------------------

func _camera_bounds() -> Vector2:
	var vp := _viewport.size
	var bottom: float = min(0.0, vp.y - _canvas.size.y - 16.0)
	return Vector2(bottom, 0.0)

func _camera_x() -> float:
	return (_viewport.size.x - _canvas.size.x) * 0.5

func _camera_desired_y(walker_y: float) -> float:
	var vp := _viewport.size
	var focus := walker_y + 52.0
	var desired: float = vp.y * 0.56 - focus
	var bounds := _camera_bounds()
	return clamp(desired, bounds.x, bounds.y)

func _ready() -> void:
	set_process(true)
	if _viewport != null and is_instance_valid(_viewport):
		_viewport.resized.connect(_on_viewport_resized)
	_on_viewport_resized()

func _on_viewport_resized() -> void:
	if _viewport == null or _canvas == null or not is_inside_tree():
		return
	if _viewport.size.x <= 1.0 or _viewport.size.y <= 1.0:
		return
	if not _cam_ready:
		_place_canvas()
		return
	# Keep the current framing on resize; only clamp to the new bounds.
	var bounds := _camera_bounds()
	_cam_target_y = clamp(_cam_target_y, bounds.x, bounds.y)
	_cam_y = clamp(_cam_y, bounds.x, bounds.y)
	_canvas.position = Vector2(_camera_x(), _cam_y)

func _place_canvas() -> void:
	if _viewport == null or _canvas == null:
		return
	if _viewport.size.x <= 1.0 or _viewport.size.y <= 1.0:
		return
	var target := _camera_desired_y(_canvas.walker.position.y)
	_cam_target_y = target
	_cam_y = target
	_canvas.position = Vector2(_camera_x(), _cam_y)
	_cam_ready = true

func _process(delta: float) -> void:
	if not _cam_ready or _viewport == null or _canvas == null or _canvas.walker == null:
		return
	if not is_inside_tree():
		return
	var vp := _viewport.size
	if vp.x <= 1.0 or vp.y <= 1.0:
		return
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

func _roman(act: int) -> String:
	return ["I", "II", "III"][clamp(act - 1, 0, 2)]

func _act_name(act: int) -> String:
	match act:
		1: return "Le pré-entraînement"
		2: return "Les tours de calcul"
		3: return "Le Noyau"
	return "Audit"

func _objective() -> String:
	match run.act:
		1: return "Franchir le blackout d'Aurore"
		2: return "Auditer les quatre tours"
		3: return "Le dernier choix"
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

func _node_description(node_type: String) -> String:
	match node_type:
		"combat": return "Un Opérateur ennemi garde cette couche. Combat standard, une carte en récompense."
		"elite": return "Un adversaire d'élite. Combat difficile, carte rare et FLOPs."
		"event": return "Un choix narratif. Il déplace ton Empreinte, ton Emprise ou tes Preuves."
		"market": return "Dépenser des FLOPs en cartes et en artefacts."
		"rest": return "Récupérer de la santé, refroidir l'Empreinte ou réduire l'Emprise."
		"forge": return "Retirer définitivement une carte de ton deck."
		"boss": return "Le gardien de l'acte. Le vaincre révèle une Preuve."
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


class MapCanvas extends Control:
	signal node_selected(node_id: String)

	const W := 740
	const H := 1102
	const IMG_W := 620
	const IMG_X := 60
	const ROW_GAP := 92
	const COL_OFFSET := 132

	var run: RunState
	var view: MapView
	var nodes: Array = []
	var walker: Walker
	var walking := false
	var selected_id := ""
	var _walk_tween: Tween

	func setup(run_state: RunState, parent_view: MapView) -> void:
		run = run_state
		view = parent_view
		custom_minimum_size = Vector2(W, H)
		var image := TextureRect.new()
		image.texture = load(view._path_texture())
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_SCALE
		image.position = Vector2(IMG_X, 0)
		image.size = Vector2(IMG_W, H)
		image.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(image)
		_build_nodes()
		set_selected(view._selected)

	func _position_for(node: Dictionary) -> Vector2:
		var col := int(node.get("col", 0))
		var row := int(node.get("row", 0))
		var stagger: float = sin(row * 0.85) * 18.0
		return Vector2(W * 0.5 + (col - 1) * COL_OFFSET + stagger, 74 + (11 - row) * ROW_GAP)

	func _build_nodes() -> void:
		for row in run.map_data.get("rows", []):
			for node in row:
				var node_id := str(node["id"])
				var seal := Seal.new()
				seal.setup(str(node["type"]), 20)
				seal.position = _position_for(node) - Vector2(24, 24)
				seal.size = Vector2(48, 48)
				seal.node_id = node_id
				seal.state = _state_for(node_id)
				seal.pressed.connect(func(): view._on_node_selected(node_id))
				add_child(seal)
				nodes.append({ "id": node_id, "node": node, "pos": _position_for(node), "seal": seal })

		walker = Walker.new()
		walker.size = Vector2(132, 99)
		var start_id := ""
		if not run.visited.is_empty():
			start_id = str(run.visited[run.visited.size() - 1])
		elif not run.reachable.is_empty():
			start_id = str(run.reachable[0])
		var entry = _find(start_id)
		if entry != null:
			walker.position = entry["pos"] - Vector2(66, 86)
		walker.z_index = 40
		add_child(walker)

	func _state_for(node_id: String) -> String:
		if not run.current_node_id.is_empty() and node_id == run.current_node_id:
			return "current"
		if run.visited.has(node_id):
			return "visited"
		if run.reachable.has(node_id):
			return "reachable"
		return "locked"

	func set_selected(node_id: String) -> void:
		selected_id = node_id
		for entry in nodes:
			var seal: Seal = entry.get("seal")
			if is_instance_valid(seal):
				seal.set_selected(str(entry["id"]) == node_id)

	func walk_to(node_id: String, on_done: Callable) -> void:
		if walking:
			return
		var entry = _find(node_id)
		if entry == null or not run.reachable.has(node_id):
			return
		walking = true
		if _walk_tween != null and _walk_tween.is_valid():
			_walk_tween.kill()
		var target: Vector2 = entry["pos"] - Vector2(66, 86)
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
		for entry in nodes:
			var node: Dictionary = entry["node"]
			for next_id in node.get("next", []):
				var target = _find(next_id)
				if target == null:
					continue
				var from: Vector2 = entry["pos"]
				var to: Vector2 = target["pos"]
				var color := Color(0.32, 0.25, 0.16, 0.55)
				var width := 2.0
				if run.visited.has(str(entry["id"])):
					color = Color(0.58, 0.55, 0.42, 0.8)
				if run.reachable.has(str(entry["id"])):
					color = Color(0.92, 0.74, 0.38, 1.0)
					width = 3.0
					draw_line(from, to, Color(0.95, 0.72, 0.30, 0.16), 7.0, true)
				draw_line(from, to, color, width, true)
				draw_circle(to, 3.0, color)

	func _find(node_id: String):
		for entry in nodes:
			if str(entry["id"]) == str(node_id):
				return entry
		return null


class Seal extends Control:
	signal pressed
	signal hovered

	const COLORS := {
		"combat": "6fd0c2", "elite": "d2593f", "event": "b394dc",
		"market": "d9a441", "rest": "8fbf6a", "forge": "d8a878", "boss": "d2593f",
	}
	const ICONS := {
		"combat": ">", "elite": "X", "event": "?", "market": "=",
		"rest": "+", "forge": "*", "boss": "!",
	}

	var node_type: String = "combat"
	var node_id: String = ""
	var state: String = "locked"
	var radius: float = 20.0
	var selected := false
	var _hover := false

	func setup(p_type: String, p_radius: float) -> void:
		node_type = p_type
		radius = p_radius
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mouse_entered.connect(func(): _hover = true; hovered.emit(); queue_redraw())
		mouse_exited.connect(func(): _hover = false; queue_redraw())

	func set_selected(value: bool) -> void:
		if selected == value:
			return
		selected = value
		queue_redraw()

	func _process(_delta: float) -> void:
		if state == "reachable" or state == "current" or _hover or selected:
			queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			hovered.emit()
			pressed.emit()
			accept_event()

	func _draw() -> void:
		var color: Color = Color(COLORS.get(node_type, "d9a441"))
		var locked := state == "locked"
		var alpha := 0.38 if locked else 1.0
		var center := size * 0.5
		var r: float = min(radius, size.x * 0.5 - 2)

		# ground shadow
		draw_ellipse(center + Vector2(0, r * 0.75), r * 0.9, r * 0.38, Color(0, 0, 0, 0.32 * alpha))

		if state == "reachable" and not locked:
			var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 400.0)
			draw_circle(center, r + 5, Color(0.85, 0.67, 0.35, 0.10 + 0.10 * pulse))
			draw_arc(center, r + 3, 0, TAU, 36, Color(0.85, 0.67, 0.35, 0.85), 2.0, true)

		if state == "current":
			draw_circle(center, r + 7, Color(0.55, 0.78, 0.42, 0.16))
			draw_arc(center, r + 2.5, 0, TAU, 40, Color(0.56, 0.75, 0.42, 0.95), 2.6, true)

		if locked:
			draw_circle(center + Vector2(0, 1), r, Color(0.05, 0.045, 0.035, 0.78))
		else:
			draw_circle(center + Vector2(0, 1), r, Color(0.06, 0.05, 0.04, 0.85))
		draw_arc(center, r, 0, TAU, 36, Color(0.72, 0.56, 0.30, alpha), 2.2, true)
		draw_arc(center, r - 3.5, 0, TAU, 36, Color(color.r, color.g, color.b, 0.65 * alpha), 1.2, true)

		if _hover:
			var hover_color := Color(0.96, 0.92, 0.82, 0.48 if locked else 0.7)
			draw_arc(center, r + 5, 0, TAU, 36, hover_color, 1.4, true)

		if selected:
			draw_arc(center, r + 7.5, 0, TAU, 40, Color(0.97, 0.94, 0.86, 0.96), 2.0, true)
			draw_arc(center, r + 9.5, 0, TAU, 40, Color(0.97, 0.94, 0.86, 0.35), 1.0, true)

		if state == "visited" or state == "current":
			draw_string(UiTheme.mono("bold"), center + Vector2(-5, 6), "✓", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, UiTheme.GREEN if state == "current" else Color(0.72, 0.68, 0.56, 0.9))
		else:
			var icon: String = str(ICONS.get(node_type, "?"))
			var font := UiTheme.sans("bold")
			var ts: Vector2 = font.get_string_size(icon, HORIZONTAL_ALIGNMENT_LEFT, -1, 17)
			draw_string(font, center - Vector2(ts.x * 0.5, -ts.y * 0.34), icon, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(color.r, color.g, color.b, alpha))

		if state == "current":
			# Below the seal, clear of the walker sprite and the next row above.
			var font := UiTheme.mono("bold")
			var text := "VOUS"
			var ts: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9)
			var pos := Vector2(center.x - ts.x * 0.5, center.y + r + 9)
			draw_rect(Rect2(pos.x - 4, pos.y - ts.y + 1, ts.x + 8, ts.y + 2), Color(0.04, 0.035, 0.03, 0.82), true)
			draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, UiTheme.GOLD)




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
		# shadow at the feet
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
