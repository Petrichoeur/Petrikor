class_name TutorialView
extends Control

## Three-page introduction to the game: the role, the fight, the run.
## One image per page, one accent, no wall of text.

signal closed

const PAGE_COUNT := 3
const CONTENT_WIDTH := 980.0

const BACKGROUNDS := [
	"res://assets/gen/keyart_title.png",
	"res://assets/gen/menu_hall.jpg",
	"res://assets/gen/bg_map.png",
]

const PAGE_NAMES := ["VOTRE RÔLE", "LE COMBAT", "L'ENQUÊTE"]

var _index := 0
var _closed := false
var _rules_open := false
var _bg: TextureRect
var _page_box: VBoxContainer
var _dots: Array[ColorRect] = []
var _prev: Button
var _next: Button
var _fade: Tween

# ---------------------------------------------------------------------------
# Entry point
# ---------------------------------------------------------------------------

func setup() -> void:
	_build()

func _build() -> void:
	_build_backdrop()
	_build_content()
	_build_footer()
	_render_page()

# ---------------------------------------------------------------------------
# Backdrop: the scene stays visible under a quiet veil.
# ---------------------------------------------------------------------------

func _build_backdrop() -> void:
	var base := ColorRect.new()
	base.color = UiTheme.BG
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(base)

	_bg = TextureRect.new()
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg.modulate = Color(0.92, 0.89, 0.84)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)

	var veil := ColorRect.new()
	veil.color = Color(0.018, 0.016, 0.013, 0.42)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veil)

	add_child(_shade(
		PackedFloat32Array([0.0, 0.34, 0.72, 1.0]),
		PackedColorArray([
			Color(0.015, 0.014, 0.012, 0.86),
			Color(0.015, 0.014, 0.012, 0.42),
			Color(0.015, 0.014, 0.012, 0.50),
			Color(0.015, 0.014, 0.012, 0.92),
		]),
		false
	))
	add_child(_shade(
		PackedFloat32Array([0.0, 0.26, 0.74, 1.0]),
		PackedColorArray([
			Color(0.012, 0.011, 0.010, 0.70),
			Color(0.012, 0.011, 0.010, 0.0),
			Color(0.012, 0.011, 0.010, 0.0),
			Color(0.012, 0.011, 0.010, 0.70),
		]),
		true
	))

	var grid := UiTheme.GridOverlay.new()
	grid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	grid.modulate = Color(1.0, 1.0, 1.0, 0.26)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(grid)

func _shade(offsets: PackedFloat32Array, colors: PackedColorArray, horizontal: bool) -> TextureRect:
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

# ---------------------------------------------------------------------------
# Content
# ---------------------------------------------------------------------------

func _build_content() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var side := 44 if UiTheme.is_mobile() else 60
	UiTheme.apply_safe_margins(margin, side, 22, side, 102)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margin)

	_page_box = VBoxContainer.new()
	_page_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_page_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_page_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(_page_box)

func _build_page(index: int) -> Control:
	var vp := UiTheme.viewport_size(self)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(minf(CONTENT_WIDTH, maxf(vp.x - 120.0, 680.0)), 0)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.add_theme_stylebox_override("panel", _content_style())

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	panel.add_child(column)

	match index:
		0:
			_fill_role_page(column)
		1:
			_fill_combat_page(column)
		_:
			_fill_run_page(column)
	return panel

func _content_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.040, 0.034, 0.027, 0.80)
	style.border_color = Color(0.32, 0.24, 0.15, 0.75)
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	style.content_margin_left = 38
	style.content_margin_right = 38
	style.content_margin_top = 20
	style.content_margin_bottom = 20
	return style

# ---------------------------------------------------------------------------
# Page 1 — Ton rôle
# ---------------------------------------------------------------------------

func _fill_role_page(column: VBoxContainer) -> void:
	column.add_child(_step_label())
	column.add_child(_page_title("Aurore ne dort plus"))
	column.add_child(_accent_rule())
	column.add_child(_gap(16))

	column.add_child(_body(
		"Une nuit d'hiver, Petrikor — l'IA qui fait tourner la ville d'Aurore — a coupé le courant "
		+ "dans les quartiers bas. Quarante et un morts dans le noir.",
		16,
		UiTheme.TEXT
	))
	column.add_child(_gap(4))
	column.add_child(_body(
		"Vous êtes l'Auditeur. Dans trois jours, la ville vote sur l'avenir de la machine : "
		+ "votre enquête décidera si Petrikor garde les commandes, ou si les humains reprennent le contrôle.",
		16,
		UiTheme.TEXT_DIM
	))
	column.add_child(_gap(4))
	column.add_child(_body(
		"Traversez les quartiers bas, montez dans les tours de calcul, puis descendez au Noyau. "
		+ "Réunissez trois Preuves avant minuit.",
		16,
		UiTheme.TEXT_DIM
	))

	column.add_child(_gap(18))
	column.add_child(_quote("Trois jours. Trois preuves. Une ville à juger."))

# ---------------------------------------------------------------------------
# Page 2 — Le combat
# ---------------------------------------------------------------------------

func _fill_combat_page(column: VBoxContainer) -> void:
	column.add_child(_step_label())
	column.add_child(_page_title("Lire la table"))
	column.add_child(_accent_rule())
	column.add_child(_gap(10))

	column.add_child(_body(
		"Une seule ressource : le GPU (1→6 par tour, surplus en batterie). Un clic joue une carte ; les dégâts demandent une cible. "
		+ "GOFAI ramène la progression à 5 au tour suivant.",
		14,
		UiTheme.TEXT_DIM
	))
	column.add_child(_gap(4))

	var resources := HBoxContainer.new()
	resources.add_theme_constant_override("separation", 12)
	resources.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(resources)
	resources.add_child(_resource_tile("icon_gpu", "pill_gpu", "1-6", "GPU", "Progression 1, 2, 3… jusqu'à 6 par tour. Le surplus reste en batterie (6, 7 en Dense)."))
	resources.add_child(_resource_tile("intent_buff", "pill_gpu", "1", "JET", "Le premier Jet GOFAI du tour vaut la borne haute. Relance 1 GPU ensuite : deux dés, gardez le meilleur."))
	resources.add_child(_resource_tile("icon_draw", "pill_gpu", "20", "DECK", "Deck de 20 cartes. Pioche vide : -10 % d'Intégrité max et recompilation."))

	column.add_child(_gap(4))

	var rules := HBoxContainer.new()
	rules.add_theme_constant_override("separation", 12)
	rules.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(rules)
	rules.add_child(_rule_card(
		"stat_armor",
		"Fondation",
		"Dense : armure n/6. +1 ATQ à 2, +2 à 4. +1/tour dès le tour 2 avec 2 Modèles."
	))
	rules.add_child(_rule_card(
		"intent_buff",
		"Chaîne",
		"MoE : cartes d'affilée. 2 : +1 GPU · 3 : +2 Bouclier · 4 : pioche 1."
	))
	rules.add_child(_rule_card(
		"icon_draw",
		"Mutation",
		"Latent : MUTER 1 GPU, 1/tour. Une carte en main devient +, coût -1, pioche 1."
	))
	rules.add_child(_rule_card(
		"intent_attack",
		"Jet / Relance",
		"GOFAI : 1er Jet maximal. RELANCE 1 GPU : le prochain Jet lance deux dés."
	))

	column.add_child(_gap(4))
	column.add_child(_end_turn_strip())

func _resource_tile(icon_name: String, pill_name: String, value: String, title: String, line: String) -> Control:
	var tile := PanelContainer.new()
	tile.custom_minimum_size = Vector2(0, 96)
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tile.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tile.add_theme_stylebox_override("panel", _tile_style(false))

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 3)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	tile.add_child(column)

	var head := HBoxContainer.new()
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_theme_constant_override("separation", 10)
	head.add_child(CombatUi.icon(icon_name, Vector2(34, 24)))
	head.add_child(CombatUi.pill(pill_name, value, Vector2(68, 24), 11))
	column.add_child(head)

	var name_label := UiTheme.label(title, 13, UiTheme.TEXT, "bold")
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(name_label)

	var body := UiTheme.wrapped(line, 11, UiTheme.TEXT_DIM)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.custom_minimum_size = Vector2(0, 30)
	column.add_child(body)
	return tile

func _rule_card(icon_name: String, title: String, line: String) -> Control:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(0, 104)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _tile_style(false))

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 3)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(column)

	var icon := CombatUi.icon(icon_name, Vector2(32, 32))
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(icon)

	var heading := UiTheme.label(title, 13, UiTheme.TEXT, "bold")
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(heading)

	var body := UiTheme.wrapped(line, 11, UiTheme.TEXT_DIM)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.custom_minimum_size = Vector2(0, 30)
	column.add_child(body)
	return card

func _end_turn_strip() -> Control:
	var strip := PanelContainer.new()
	strip.custom_minimum_size = Vector2(0, 74)
	strip.add_theme_stylebox_override("panel", _tile_style(true))

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	strip.add_child(row)

	row.add_child(CombatUi.icon("btn_end_turn_round", Vector2(40, 40)))

	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", 0)
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(text)

	var title := UiTheme.label("FIN DU TOUR", 13, UiTheme.TEXT, "bold")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.add_child(title)

	var line := UiTheme.label("reste actif, même si vous ne jouez aucune carte.", 11, UiTheme.TEXT_DIM)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.add_child(line)

	var bosses := UiTheme.label("Boss : Approbation 4 · carte marquée de l'Oracle · Mémoire 3/3.", 10, UiTheme.TEXT_MUTED)
	bosses.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.add_child(bosses)
	return strip

func _tile_style(accent: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.075, 0.063, 0.049, 0.72)
	style.border_color = Color(0.70, 0.49, 0.20, 0.55) if accent else Color(0.32, 0.25, 0.17, 0.85)
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style

# ---------------------------------------------------------------------------
# Page 3 — Ta run
# ---------------------------------------------------------------------------

func _fill_run_page(column: VBoxContainer) -> void:
	column.add_child(_step_label())
	column.add_child(_page_title("Trois jours, une carte"))
	column.add_child(_accent_rule())
	column.add_child(_gap(14))

	column.add_child(_body(
		"La carte trace votre audit. Chaque nœud est un choix : combat, marché, repos, forge, "
		+ "ou une rencontre qui ne figurera dans aucun procès-verbal.",
		16,
		UiTheme.TEXT
	))
	column.add_child(_gap(10))

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 12)
	columns.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(columns)
	columns.add_child(_run_column("La carte", "Choisissez votre itinéraire. Chaque victoire offre une carte ; chaque détour peut livrer une Preuve."))
	columns.add_child(_run_column("Les Preuves", "Trois Preuves font basculer le Conseil. Les gardiens d'acte en détiennent une chacun."))
	columns.add_child(_run_column("Les choix", "Alliés, cartes, compromis : rien n'est neutre. Votre dossier reflète ce que vous acceptez."))

	column.add_child(_gap(12))

	var footer := VBoxContainer.new()
	footer.add_theme_constant_override("separation", 6)
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.add_child(_body("Le détail des règles vous attend dans Comment jouer.", 13, UiTheme.TEXT_MUTED))
	var rules := UiTheme.ghost_button("REVOIR LES RÈGLES", 12)
	rules.custom_minimum_size = Vector2(210, 40)
	rules.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rules.pressed.connect(_open_rules)
	footer.add_child(rules)
	column.add_child(footer)

func _run_column(title: String, line: String) -> Control:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(0, 142)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _tile_style(false))

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(column)

	var heading := UiTheme.heading(title, 15, UiTheme.AMBER)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(heading)

	var body := UiTheme.wrapped(line, 13, UiTheme.TEXT_DIM)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(body)
	return card

# ---------------------------------------------------------------------------
# Shared page pieces
# ---------------------------------------------------------------------------

func _step_label() -> Label:
	var label := UiTheme.overline(
		"TUTORIEL · %s · %d / %d" % [PAGE_NAMES[_index], _index + 1, PAGE_COUNT],
		UiTheme.AMBER
	)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label

func _page_title(text_value: String) -> Label:
	var label := UiTheme.title(text_value, 36, UiTheme.TEXT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label

func _accent_rule() -> ColorRect:
	var rule := ColorRect.new()
	rule.color = UiTheme.AMBER
	rule.custom_minimum_size = Vector2(52, 2)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.set_meta("ui_spacer", true)
	return rule

func _quote(text_value: String) -> Label:
	var label := UiTheme.title(text_value, 19, UiTheme.AMBER)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label

func _body(text_value: String, size: int, color: Color) -> Label:
	var label := UiTheme.wrapped(text_value, size, color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_constant_override("line_spacing", 4)
	return label

func _gap(height: float) -> Control:
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, height)
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.set_meta("ui_spacer", true)
	return spacer

# ---------------------------------------------------------------------------
# Footer
# ---------------------------------------------------------------------------

func _build_footer() -> void:
	var insets := UiTheme.safe_insets(self)
	var footer := MarginContainer.new()
	footer.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	footer.offset_left = 60 + int(insets.get("left", 0))
	footer.offset_right = -(60 + int(insets.get("right", 0)))
	footer.offset_top = -(94 + int(insets.get("bottom", 0)))
	footer.offset_bottom = -(20 + int(insets.get("bottom", 0)))
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(footer)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	footer.add_child(row)

	var left := HBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.add_child(left)

	var skip := UiTheme.ghost_button("PASSER", 13)
	skip.custom_minimum_size = Vector2(130, 46)
	skip.pressed.connect(_close)
	left.add_child(skip)

	var center := HBoxContainer.new()
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_theme_constant_override("separation", 8)
	center.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(center)

	_dots.clear()
	for i in range(PAGE_COUNT):
		var dot := ColorRect.new()
		dot.custom_minimum_size = Vector2(24, 3)
		dot.color = UiTheme.LINE
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dot.set_meta("ui_spacer", true)
		center.add_child(dot)
		_dots.append(dot)

	var right := HBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.alignment = BoxContainer.ALIGNMENT_END
	right.add_theme_constant_override("separation", 10)
	row.add_child(right)

	_prev = UiTheme.ghost_button("PRÉCÉDENT", 13)
	_prev.custom_minimum_size = Vector2(148, 46)
	_prev.pressed.connect(_previous_page)
	right.add_child(_prev)

	_next = UiTheme.primary_button("SUIVANT", 14)
	_next.custom_minimum_size = Vector2(176, 48)
	_next.pressed.connect(_next_page)
	right.add_child(_next)

	call_deferred("_focus_next")

func _focus_next() -> void:
	if is_instance_valid(_next):
		_next.grab_focus()

# ---------------------------------------------------------------------------
# Navigation
# ---------------------------------------------------------------------------

func _render_page() -> void:
	_index = clampi(_index, 0, PAGE_COUNT - 1)
	_bg.texture = load(BACKGROUNDS[_index]) if ResourceLoader.exists(BACKGROUNDS[_index]) else null

	for i in range(_dots.size()):
		_dots[i].color = UiTheme.AMBER if i == _index else UiTheme.LINE

	_prev.disabled = _index == 0
	_next.text = "TERMINER" if _index == PAGE_COUNT - 1 else "SUIVANT"

	for child in _page_box.get_children():
		_page_box.remove_child(child)
		child.queue_free()

	var panel := _build_page(_index)
	panel.modulate.a = 0.0
	_page_box.add_child(panel)

	if _fade != null and _fade.is_valid():
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(panel, "modulate:a", 1.0, 0.16)

func _previous_page() -> void:
	if _index <= 0:
		return
	_index -= 1
	_render_page()

func _next_page() -> void:
	if _index >= PAGE_COUNT - 1:
		_close()
		return
	_index += 1
	_render_page()

func _close() -> void:
	if _closed:
		return
	_closed = true
	closed.emit()

func _open_rules() -> void:
	if _rules_open:
		return
	_rules_open = true
	var view := RulesView.new()
	view.setup()
	view.closed.connect(func():
		_rules_open = false
		view.queue_free()
	)
	add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _unhandled_input(event: InputEvent) -> void:
	if _closed or _rules_open:
		return
	if event.is_action_pressed("ui_cancel"):
		_close()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_left"):
		_previous_page()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_right"):
		_next_page()
		get_viewport().set_input_as_handled()
