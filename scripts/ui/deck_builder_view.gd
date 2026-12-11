class_name DeckBuilderView
extends Control

## Reusable deck composer. It knows nothing about RunState: the caller gives it
## the owned card ids, the current deck ids and, optionally, the locked family.
## Usable at the start of a run (pick 20 from the collection) and later from
## the map (edit the deck), then the caller persists `confirmed(deck_ids)`.

signal confirmed(deck_ids: Array)
signal closed

const DECK_SIZE := 20
const COLLECTION_CARD_SIZE := Vector2(118, 152)
const DECK_CARD_SIZE := Vector2(156, 204)
const PREVIEW_CARD_SIZE := Vector2(194, 214)
const COLLECTION_COLUMNS := 4
const TYPE_TARGETS := { "model": 11, "tactic": 6, "upgrade": 3 }
const FILTERS := [
	{ "id": "all", "label": "TOUS" },
	{ "id": "model", "label": "MODÈLES" },
	{ "id": "upgrade", "label": "AMÉLIORATIONS" },
	{ "id": "tactic", "label": "TACTIQUES" },
]

var _collection: Array = []
var _deck: Array = []
var _family := ""
var _filter := "all"
var _sort_asc := true
var _search := ""

## Current preview: { "id": String, "source": "collection"|"deck", "index": int }
var _focus: Dictionary = {}
var _pinned := false

var _collection_grid: GridContainer
var _collection_count_label: Label
var _summary_label: Label
var _collection_tiles: Dictionary = {}
var _deck_grid: GridContainer
var _deck_tiles: Dictionary = {}
var _deck_counter_label: Label
var _deck_panel_count: Label
var _deck_bar: ProgressBar
var _pips_box: HBoxContainer
var _preview_holder: VBoxContainer
var _reason_label: Label
var _validate_button: Button
var _search_edit: LineEdit
var _sort_button: Button
var _filter_buttons: Dictionary = {}

func setup(collection: Array, deck: Array, family: String = "") -> void:
	if CardDB.count() == 0:
		CardDB.load_file("res://data/cards.json")
	if theme == null:
		theme = UiTheme.build_theme()
	_collection = _sanitize(collection)
	_deck = _sanitize(deck)
	if _deck.size() > DECK_SIZE:
		_deck.resize(DECK_SIZE)
	_family = family
	_focus.clear()
	_pinned = false
	_build()
	_rebuild_all()

# ---------------------------------------------------------------------------
# Construction
# ---------------------------------------------------------------------------

func _build() -> void:
	UiTheme.clear(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(UiTheme.background("res://assets/gen/bg_main.png"))

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiTheme.apply_safe_margins(margin, 18, 14, 18, 14)
	add_child(margin)

	var frame := _flat_panel(UiTheme.SURFACE, UiTheme.LINE, 10, 14)
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(frame)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 9)
	frame.add_child(root)
	root.add_child(_build_header())
	root.add_child(_build_filter_bar())

	var main := HBoxContainer.new()
	main.add_theme_constant_override("separation", 10)
	main.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(main)
	main.add_child(_build_collection_panel())
	main.add_child(_build_deck_panel())
	main.add_child(_build_preview_panel())
	root.add_child(_build_footer())

func _build_header() -> Control:
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	head.custom_minimum_size = Vector2(0, 48)

	var titles := VBoxContainer.new()
	titles.add_theme_constant_override("separation", 1)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(titles)

	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 10)
	var title := UiTheme.title("CONSTRUIRE VOTRE DECK", 24)
	title_row.add_child(title)
	var family_badge := UiTheme.badge(_family_label(), _family_color())
	if not _family.is_empty():
		family_badge.tooltip_text = "Archétype verrouillé : %s + cartes neutres." % UiTheme.family_name(_family)
	title_row.add_child(family_badge)
	titles.add_child(title_row)

	_summary_label = UiTheme.label("", 12, UiTheme.TEXT_DIM)
	titles.add_child(_summary_label)

	head.add_child(UiTheme.spacer())

	var counter := CombatUi.panel(
		"panel_tooltip", Vector4(18, 12, 18, 12), Vector4(8, 4, 8, 4)
	)
	counter.custom_minimum_size = Vector2(144, 38)
	var counter_row := HBoxContainer.new()
	counter_row.add_theme_constant_override("separation", 8)
	counter_row.alignment = BoxContainer.ALIGNMENT_CENTER
	counter.add_child(counter_row)
	counter_row.add_child(UiTheme.overline("DECK", UiTheme.TEXT_MUTED))
	_deck_counter_label = UiTheme.number("0 / 20", 17, UiTheme.AMBER)
	_deck_counter_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	counter_row.add_child(_deck_counter_label)
	head.add_child(counter)

	var close := _secondary_button("FERMER", 12, Vector2(106, 44))
	close.pressed.connect(_on_close)
	head.add_child(close)
	return head

func _build_filter_bar() -> Control:
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 6)
	bar.custom_minimum_size = Vector2(0, 42)
	for entry in FILTERS:
		var id := str(entry["id"])
		var button := _filter_button(str(entry["label"]))
		button.custom_minimum_size.y = 40
		button.pressed.connect(_on_filter_pressed.bind(id))
		_filter_buttons[id] = button
		bar.add_child(button)

	bar.add_child(UiTheme.spacer())

	_search_edit = LineEdit.new()
	_search_edit.placeholder_text = "Rechercher une carte"
	_search_edit.custom_minimum_size = Vector2(200, 40)
	_search_edit.add_theme_font_override("font", UiTheme.sans("regular"))
	_search_edit.add_theme_font_size_override("font_size", 13)
	_search_edit.add_theme_color_override("font_color", UiTheme.TEXT)
	_search_edit.add_theme_color_override("font_placeholder_color", UiTheme.TEXT_MUTED)
	_search_edit.add_theme_color_override("caret_color", UiTheme.AMBER)
	_search_edit.add_theme_stylebox_override("normal", _input_style(UiTheme.LINE_SOFT))
	_search_edit.add_theme_stylebox_override("focus", _input_style(UiTheme.AMBER))
	_search_edit.text_changed.connect(_on_search_changed)
	bar.add_child(_search_edit)

	_sort_button = _secondary_button("TRI : COÛT ↑", 11, Vector2(148, 40))
	_sort_button.pressed.connect(_on_sort_pressed)
	bar.add_child(_sort_button)
	return bar

func _build_collection_panel() -> Control:
	var panel := _flat_panel(UiTheme.SURFACE, UiTheme.LINE, 8, 8)
	panel.custom_minimum_size = Vector2(520, 0)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	panel.add_child(column)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.add_child(UiTheme.overline("COLLECTION", UiTheme.TEXT_MUTED))
	head.add_child(UiTheme.spacer())
	_collection_count_label = UiTheme.label("0 carte", 10, UiTheme.TEXT_MUTED)
	head.add_child(_collection_count_label)
	column.add_child(head)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)

	_collection_grid = GridContainer.new()
	_collection_grid.columns = COLLECTION_COLUMNS
	_collection_grid.add_theme_constant_override("h_separation", 5)
	_collection_grid.add_theme_constant_override("v_separation", 6)
	_collection_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_collection_grid)
	return panel

func _build_deck_panel() -> Control:
	var panel := _flat_panel(UiTheme.SURFACE, UiTheme.LINE, 8, 8)
	panel.custom_minimum_size = Vector2(344, 0)
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 5)
	panel.add_child(column)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.add_child(UiTheme.overline("VOTRE DECK", UiTheme.AMBER))
	head.add_child(UiTheme.spacer())
	_deck_panel_count = UiTheme.number("0 / 20", 12, UiTheme.TEXT)
	_deck_panel_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(_deck_panel_count)
	column.add_child(head)

	_pips_box = HBoxContainer.new()
	_pips_box.add_theme_constant_override("separation", 2)
	column.add_child(_pips_box)

	_deck_bar = ProgressBar.new()
	_deck_bar.max_value = DECK_SIZE
	_deck_bar.value = 0
	_deck_bar.show_percentage = false
	_deck_bar.custom_minimum_size = Vector2(0, 4)
	_deck_bar.add_theme_stylebox_override("background", UiTheme.bar_bg())
	_deck_bar.add_theme_stylebox_override("fill", UiTheme.bar_fill(UiTheme.AMBER))
	column.add_child(_deck_bar)

	var hint := UiTheme.label("Touchez une carte puis RETIRER." if UiTheme.is_touch() else "Clic : aperçu puis RETIRER.", 10, UiTheme.TEXT_MUTED)
	column.add_child(hint)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)

	_deck_grid = GridContainer.new()
	_deck_grid.columns = 2
	_deck_grid.add_theme_constant_override("h_separation", 8)
	_deck_grid.add_theme_constant_override("v_separation", 8)
	_deck_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_deck_grid)
	return panel

func _build_preview_panel() -> Control:
	var panel := _flat_panel(UiTheme.SURFACE_2, UiTheme.LINE, 8, 10)
	panel.custom_minimum_size = Vector2(312, 0)
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	panel.add_child(column)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(UiTheme.overline("APERÇU", UiTheme.CYAN))
	head.add_child(UiTheme.spacer())
	head.add_child(UiTheme.label("Appui long : agrandir" if UiTheme.is_touch() else "Clic droit : carte entière", 10, UiTheme.TEXT_MUTED))
	column.add_child(head)

	_preview_holder = VBoxContainer.new()
	_preview_holder.add_theme_constant_override("separation", 5)
	_preview_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_preview_holder)
	return panel

func _build_footer() -> Control:
	var banner := CombatUi.panel(
		"banner_hint", Vector4(104, 10, 104, 10), Vector4(150, 4, 150, 4)
	)
	banner.custom_minimum_size = Vector2(0, 54)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 8)
	banner.add_child(footer)

	var hint := UiTheme.label("Touchez pour sélectionner." if UiTheme.is_touch() else "Survolez pour l'aperçu · cliquez pour sélectionner.", 10, UiTheme.TEXT_MUTED)
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	footer.add_child(hint)
	footer.add_child(UiTheme.spacer())

	_reason_label = UiTheme.label("", 11, UiTheme.TEXT_MUTED)
	_reason_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_reason_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_reason_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	footer.add_child(_reason_label)

	var clear := _secondary_button("TOUT VIDER", 11, Vector2(116, 44))
	clear.pressed.connect(_on_clear)
	footer.add_child(clear)

	var auto := _secondary_button("AUTO", 11, Vector2(96, 44))
	auto.pressed.connect(_on_auto)
	footer.add_child(auto)

	_validate_button = UiTheme.primary_button("VALIDER", 13)
	_validate_button.custom_minimum_size = Vector2(160, 46)
	_validate_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_validate_button.pressed.connect(_on_validate)
	footer.add_child(_validate_button)
	return banner

# ---------------------------------------------------------------------------
# Rebuilds
# ---------------------------------------------------------------------------

func _rebuild_all() -> void:
	_rebuild_collection()
	_rebuild_deck()
	_refresh_counter()
	_refresh_preview()
	_refresh_selection_visuals()
	_update_validate()

func _rebuild_collection() -> void:
	if _collection_grid == null:
		return
	UiTheme.clear(_collection_grid)
	_collection_tiles.clear()
	_apply_filter_button_states()

	var ids := _visible_collection_ids()
	_collection_grid.columns = COLLECTION_COLUMNS if not ids.is_empty() else 1
	if ids.is_empty():
		var empty := UiTheme.wrapped("Aucune carte ne correspond à ce filtre.", 12, UiTheme.TEXT_MUTED, 430)
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.custom_minimum_size = Vector2(430, 60)
		_collection_grid.add_child(empty)
	else:
		for id in ids:
			_collection_grid.add_child(_collection_tile(str(id)))

	var visible_copies := 0
	for card_id in ids:
		visible_copies += _count(_collection, str(card_id))
	var total := _collection.size()
	if visible_copies == total:
		_collection_count_label.text = "%d carte%s" % [total, "" if total <= 1 else "s"]
	else:
		_collection_count_label.text = "%d / %d cartes" % [visible_copies, total]

func _collection_tile(card_id: String) -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = COLLECTION_CARD_SIZE
	holder.size = COLLECTION_CARD_SIZE
	holder.mouse_filter = Control.MOUSE_FILTER_PASS

	var view := CardView.new()
	view.setup(CardInstance.create(card_id), { "size": COLLECTION_CARD_SIZE, "in_scroll": true })
	view.pressed.connect(_on_collection_pressed.bind(card_id))
	view.hovered.connect(_on_collection_hovered.bind(card_id))
	if not _allowed(card_id):
		view.modulate = Color(0.58, 0.58, 0.62, 1.0)
		view.tooltip_text += "\n\nCarte hors archétype : elle ne peut pas rejoindre ce deck."
	holder.add_child(view)
	_collection_tiles[card_id] = view

	var owned := _count(_collection, card_id)
	var available := _available(card_id)
	if owned > 1 or available < owned:
		holder.add_child(_count_badge(available))
	return holder

func _rebuild_deck() -> void:
	if _deck_grid == null:
		return
	UiTheme.clear(_deck_grid)
	_deck_tiles.clear()
	if _deck.is_empty():
		_deck_grid.columns = 1
		var empty := UiTheme.wrapped(
			"Votre deck est vide.\nSélectionnez des cartes dans votre collection puis cliquez sur AJOUTER.",
			12, UiTheme.TEXT_MUTED, 300
		)
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.custom_minimum_size = Vector2(300, 100)
		_deck_grid.add_child(empty)
		return

	_deck_grid.columns = 2
	for index in range(_deck.size()):
		var card_id := str(_deck[index])
		var holder := Control.new()
		holder.custom_minimum_size = DECK_CARD_SIZE
		holder.size = DECK_CARD_SIZE
		holder.mouse_filter = Control.MOUSE_FILTER_PASS

		var view := CardView.new()
		view.setup(CardInstance.create(card_id), { "size": DECK_CARD_SIZE, "in_scroll": true })
		view.pressed.connect(_on_deck_pressed.bind(index))
		view.hovered.connect(_on_deck_hovered.bind(index))
		holder.add_child(view)
		_deck_grid.add_child(holder)
		_deck_tiles[index] = view

func _refresh_counter() -> void:
	var value := "%d / %d" % [_deck.size(), DECK_SIZE]
	if _summary_label != null:
		_summary_label.text = "Collection %d cartes · Deck %d/%d" % [
			_collection.size(), _deck.size(), DECK_SIZE
		]
	if _deck_counter_label != null:
		_deck_counter_label.text = value
		_deck_counter_label.add_theme_color_override(
			"font_color", UiTheme.AMBER if _deck.size() == DECK_SIZE else UiTheme.TEXT
		)
	if _deck_panel_count != null:
		_deck_panel_count.text = value
		_deck_panel_count.add_theme_color_override(
			"font_color", UiTheme.AMBER if _deck.size() == DECK_SIZE else UiTheme.TEXT
		)
	if _deck_bar != null:
		_deck_bar.value = _deck.size()
	_refresh_pips()

func _refresh_pips() -> void:
	if _pips_box == null:
		return
	UiTheme.clear(_pips_box)
	for index in range(DECK_SIZE):
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(12, 4)
		pip.color = UiTheme.AMBER if index < _deck.size() else UiTheme.LINE_SOFT
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_pips_box.add_child(pip)

func _refresh_preview() -> void:
	if _preview_holder == null:
		return
	UiTheme.clear(_preview_holder)
	if _focus.is_empty() or not CardDB.has_card(str(_focus.get("id", ""))):
		_preview_placeholder()
		return

	var card_id := str(_focus["id"])
	var source := str(_focus.get("source", "collection"))
	var inst := CardInstance.create(card_id)

	var type_row := HBoxContainer.new()
	type_row.add_theme_constant_override("separation", 6)
	type_row.add_child(UiTheme.overline(_type_label(inst.type()), UiTheme.type_color(inst.type())))
	type_row.add_child(UiTheme.spacer())
	if source == "deck":
		type_row.add_child(UiTheme.badge("DANS LE DECK", UiTheme.AMBER, 9))
	_preview_holder.add_child(type_row)

	var center := CenterContainer.new()
	center.custom_minimum_size = Vector2(0, PREVIEW_CARD_SIZE.y)
	_preview_holder.add_child(center)
	var card := CardView.new()
	card.setup(inst, { "size": PREVIEW_CARD_SIZE, "full": true, "interactive": false })
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(card)

	var badges := HBoxContainer.new()
	badges.add_theme_constant_override("separation", 5)
	badges.alignment = BoxContainer.ALIGNMENT_CENTER
	badges.add_child(UiTheme.badge("%d GPU" % inst.cost_amount(), UiTheme.AMBER, 9))
	badges.add_child(UiTheme.badge(_type_label(inst.type()), UiTheme.type_color(inst.type()), 9))
	badges.add_child(UiTheme.badge(UiTheme.family_name(inst.family()), _family_color(inst.family()), 9))
	_preview_holder.add_child(badges)

	if inst.is_model():
		var stats := HBoxContainer.new()
		stats.add_theme_constant_override("separation", 5)
		stats.alignment = BoxContainer.ALIGNMENT_CENTER
		stats.add_child(UiTheme.badge("ATQ %d" % inst.attack(), UiTheme.GOLD, 9))
		stats.add_child(UiTheme.badge("VIE %d" % inst.health(), UiTheme.CYAN, 9))
		_preview_holder.add_child(stats)

	var rule_body := inst.text().strip_edges()
	if rule_body.is_empty() and inst.is_model():
		rule_body = "Modèle standard."
	var rules := UiTheme.wrapped(rule_body, 12, UiTheme.TEXT_DIM, 270)
	rules.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rules.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rules.custom_minimum_size = Vector2(0, 60)
	_preview_holder.add_child(rules)
	_preview_holder.add_child(UiTheme.vspacer())

	var reason := ""
	var action: Button
	if source == "deck":
		action = _secondary_button("RETIRER DU DECK", 12, Vector2(0, 46))
		action.add_theme_color_override("font_color", UiTheme.RED)
		action.add_theme_color_override("font_hover_color", UiTheme.RED)
		action.add_theme_color_override("font_pressed_color", UiTheme.AMBER)
		action.pressed.connect(_remove_focus)
		reason = "Cette carte occupe une place du deck."
	else:
		action = UiTheme.primary_button("AJOUTER AU DECK", 13)
		action.custom_minimum_size = Vector2(0, 46)
		action.alignment = HORIZONTAL_ALIGNMENT_CENTER
		reason = _add_block_reason(card_id)
		action.disabled = not reason.is_empty()
		action.tooltip_text = reason
		action.pressed.connect(_add_focus)
	_preview_holder.add_child(action)

	if not reason.is_empty():
		var reason_label := UiTheme.label(reason, 9, UiTheme.AMBER if action.disabled else UiTheme.TEXT_MUTED)
		reason_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		reason_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_preview_holder.add_child(reason_label)

func _preview_placeholder() -> void:
	_preview_holder.add_child(UiTheme.vspacer())
	var mark := UiTheme.title("APERÇU", 20, UiTheme.TEXT_MUTED)
	mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_preview_holder.add_child(mark)
	var text := UiTheme.wrapped(
		"Touchez une carte de votre collection ou de votre deck pour la lire, puis appuyez sur AJOUTER ou RETIRER.\n\nAppui long : agrandir." if UiTheme.is_touch() else "Survolez une carte de votre collection ou de votre deck pour la lire entièrement.\n\nCliquez pour la sélectionner, puis AJOUTER ou RETIRER.",
		11, UiTheme.TEXT_MUTED, 270
	)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_preview_holder.add_child(text)
	_preview_holder.add_child(UiTheme.vspacer())

func _refresh_selection_visuals() -> void:
	var focused_id := str(_focus.get("id", ""))
	var focused_source := str(_focus.get("source", ""))
	var focused_index := int(_focus.get("index", -1))
	for raw_id in _collection_tiles:
		var card_id := str(raw_id)
		var view: CardView = _collection_tiles[raw_id]
		if not is_instance_valid(view):
			continue
		var selected := _pinned and focused_source == "collection" and focused_id == card_id
		view.set_selected(selected)
		if not _allowed(card_id) and not selected:
			view.modulate = Color(0.58, 0.58, 0.62, 1.0)
	for raw_index in _deck_tiles:
		var index := int(raw_index)
		var view: CardView = _deck_tiles[raw_index]
		if is_instance_valid(view):
			view.set_selected(_pinned and focused_source == "deck" and focused_index == index)

func _update_validate() -> void:
	var state := _validation_state()
	if _validate_button != null:
		_validate_button.disabled = not bool(state["ok"])
		_validate_button.text = "COMMENCER" if bool(state["ok"]) else "VALIDER"
		_validate_button.tooltip_text = str(state["reason"])
	if _reason_label != null:
		_reason_label.text = str(state["reason"])
		_reason_label.add_theme_color_override(
			"font_color", UiTheme.GREEN if bool(state["ok"]) else UiTheme.AMBER
		)

func _validation_state() -> Dictionary:
	var invalid := 0
	for card_id in _deck:
		if not _allowed(str(card_id)):
			invalid += 1
	if invalid > 0:
		return {
			"ok": false,
			"reason": "%d carte%s hors archétype." % [invalid, "" if invalid <= 1 else "s"],
		}
	if _deck.size() < DECK_SIZE:
		var missing := DECK_SIZE - _deck.size()
		return {
			"ok": false,
			"reason": "Il manque %d carte%s pour valider." % [missing, "" if missing <= 1 else "s"],
		}
	if _deck.size() > DECK_SIZE:
		return { "ok": false, "reason": "Retire %d carte(s) pour valider." % (_deck.size() - DECK_SIZE) }
	return { "ok": true, "reason": "Deck complet : 20 cartes prêtes." }

# ---------------------------------------------------------------------------
# Interactions
# ---------------------------------------------------------------------------

func _on_collection_pressed(card_id: String) -> void:
	_focus = { "id": card_id, "source": "collection", "index": -1 }
	_pinned = true
	_refresh_preview()
	_refresh_selection_visuals()

func _on_collection_hovered(_view: CardView, card_id: String) -> void:
	if _pinned:
		return
	_focus = { "id": card_id, "source": "collection", "index": -1 }
	_refresh_preview()

func _on_deck_pressed(index: int) -> void:
	if index < 0 or index >= _deck.size():
		return
	_focus = { "id": str(_deck[index]), "source": "deck", "index": index }
	_pinned = true
	_refresh_preview()
	_refresh_selection_visuals()

func _on_deck_hovered(_view: CardView, index: int) -> void:
	if _pinned or index < 0 or index >= _deck.size():
		return
	_focus = { "id": str(_deck[index]), "source": "deck", "index": index }
	_refresh_preview()

func _add_focus() -> void:
	var card_id := str(_focus.get("id", ""))
	if card_id.is_empty() or not _add_block_reason(card_id).is_empty():
		return
	_deck.append(card_id)
	_rebuild_all()

func _remove_focus() -> void:
	var card_id := str(_focus.get("id", ""))
	var index := int(_focus.get("index", -1))
	if index >= 0 and index < _deck.size() and str(_deck[index]) == card_id:
		_deck.remove_at(index)
	else:
		var found := _deck.find(card_id)
		if found >= 0:
			_deck.remove_at(found)
	_focus = { "id": card_id, "source": "collection", "index": -1 }
	_pinned = true
	_rebuild_all()

func _on_filter_pressed(filter_id: String) -> void:
	_filter = filter_id
	_rebuild_collection()
	_refresh_selection_visuals()

func _on_search_changed(value: String) -> void:
	_search = value.strip_edges().to_lower()
	_rebuild_collection()
	_refresh_selection_visuals()

func _on_sort_pressed() -> void:
	_sort_asc = not _sort_asc
	_sort_button.text = "TRI : COÛT ↑" if _sort_asc else "TRI : COÛT ↓"
	_rebuild_collection()
	_refresh_selection_visuals()

func _on_auto() -> void:
	if _deck.size() >= DECK_SIZE:
		return
	var pool := _auto_pool()
	if pool.is_empty():
		return

	var used: Dictionary = {}
	for entry in pool:
		if _deck.size() >= DECK_SIZE:
			break
		var card_type := str(entry["type"])
		if _count_type(_deck, card_type) >= int(TYPE_TARGETS.get(card_type, 0)):
			continue
		var card_id := str(entry["id"])
		if int(used.get(card_id, 0)) >= _available(card_id):
			continue
		_deck.append(card_id)
		used[card_id] = int(used.get(card_id, 0)) + 1

	for entry in pool:
		if _deck.size() >= DECK_SIZE:
			break
		var card_id := str(entry["id"])
		if int(used.get(card_id, 0)) >= _available(card_id):
			continue
		_deck.append(card_id)
		used[card_id] = int(used.get(card_id, 0)) + 1

	_pinned = false
	_focus.clear()
	_rebuild_all()

func _on_clear() -> void:
	_deck.clear()
	_focus.clear()
	_pinned = false
	_rebuild_all()

func _on_validate() -> void:
	if _validation_state()["ok"]:
		confirmed.emit(_deck.duplicate())

func _on_close() -> void:
	closed.emit()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		closed.emit()
		get_viewport().set_input_as_handled()

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

func _auto_pool() -> Array:
	var pool: Array = []
	var seen: Dictionary = {}
	for raw_id in _collection:
		var card_id := str(raw_id)
		if seen.has(card_id):
			continue
		seen[card_id] = true
		if not _allowed(card_id):
			continue
		var available := _available(card_id)
		if available <= 0:
			continue
		var data := CardDB.get_card(card_id)
		for _copy in range(available):
			pool.append({
				"id": card_id,
				"type": str(data.get("type", "")),
				"cost": int(data.get("cost", {}).get("amount", 0)),
				"name": str(data.get("name", "")),
			})
	pool.sort_custom(func(a, b):
		if int(a["cost"]) != int(b["cost"]):
			return int(a["cost"]) < int(b["cost"])
		if str(a["type"]) != str(b["type"]):
			return str(a["type"]) < str(b["type"])
		return str(a["name"]) < str(b["name"])
	)
	return pool

func _visible_collection_ids() -> Array:
	var ids: Array = []
	var seen: Dictionary = {}
	for raw_id in _collection:
		var card_id := str(raw_id)
		if seen.has(card_id):
			continue
		seen[card_id] = true
		var data := CardDB.get_card(card_id)
		if _filter != "all" and str(data.get("type", "")) != _filter:
			continue
		if not _search.is_empty() and not str(data.get("name", "")).to_lower().contains(_search):
			continue
		ids.append(card_id)
	ids.sort_custom(func(a, b):
		var ca := CardDB.get_card(str(a))
		var cb := CardDB.get_card(str(b))
		var cost_a := int(ca.get("cost", {}).get("amount", 0))
		var cost_b := int(cb.get("cost", {}).get("amount", 0))
		if cost_a != cost_b:
			return cost_a < cost_b if _sort_asc else cost_a > cost_b
		return str(ca.get("name", "")) < str(cb.get("name", ""))
	)
	return ids

func _add_block_reason(card_id: String) -> String:
	if not _allowed(card_id):
		return "Hors archétype : neutres uniquement."
	if _deck.size() >= DECK_SIZE:
		return "Deck complet : retire une carte."
	if _available(card_id) <= 0:
		return "Copie déjà dans le deck."
	return ""

func _apply_filter_button_states() -> void:
	for raw_id in _filter_buttons:
		var filter_id := str(raw_id)
		var button: Button = _filter_buttons[raw_id]
		var active := filter_id == _filter
		var style := StyleBoxFlat.new()
		style.bg_color = UiTheme.SURFACE_3 if active else UiTheme.SURFACE
		style.border_color = UiTheme.AMBER if active else UiTheme.LINE_SOFT
		style.set_border_width_all(1)
		style.set_corner_radius_all(5)
		style.content_margin_left = 9
		style.content_margin_right = 9
		style.content_margin_top = 5
		style.content_margin_bottom = 5
		button.add_theme_stylebox_override("normal", style)
		button.add_theme_stylebox_override("hover", style)
		button.add_theme_stylebox_override("pressed", style)
		button.add_theme_color_override("font_color", UiTheme.AMBER if active else UiTheme.TEXT_DIM)
		button.add_theme_color_override("font_hover_color", UiTheme.AMBER if active else UiTheme.TEXT)
		button.add_theme_color_override("font_pressed_color", UiTheme.AMBER)
		button.text = "%s  %d" % [_filter_label(filter_id), _type_count(filter_id)]

func _filter_button(text_value: String) -> Button:
	var button := Button.new()
	button.text = text_value
	button.focus_mode = Control.FOCUS_NONE
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.add_theme_font_override("font", UiTheme.sans("bold"))
	button.add_theme_font_size_override("font_size", 10)
	button.custom_minimum_size = Vector2(0, 32)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return button

func _secondary_button(text_value: String, font_size: int, minimum: Vector2) -> Button:
	var node := Button.new()
	node.text = text_value
	node.focus_mode = Control.FOCUS_NONE
	node.alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	node.custom_minimum_size = minimum
	node.add_theme_font_override("font", UiTheme.sans("bold"))
	node.add_theme_font_size_override("font_size", font_size)
	node.add_theme_stylebox_override(
		"normal", CombatUi.stylebox("btn_sec_normal", Vector4(20, 8, 20, 8), Vector4(12, 4, 12, 4))
	)
	node.add_theme_stylebox_override(
		"hover", CombatUi.stylebox("btn_sec_hover", Vector4(20, 8, 20, 8), Vector4(12, 4, 12, 4))
	)
	node.add_theme_stylebox_override(
		"pressed", CombatUi.stylebox("btn_sec_hover", Vector4(20, 8, 20, 8), Vector4(12, 4, 12, 4))
	)
	var disabled := CombatUi.stylebox(
		"btn_sec_normal", Vector4(20, 8, 20, 8), Vector4(12, 4, 12, 4), Color(0.52, 0.52, 0.52, 1.0)
	)
	node.add_theme_stylebox_override("disabled", disabled)
	node.add_theme_color_override("font_color", UiTheme.TEXT)
	node.add_theme_color_override("font_hover_color", UiTheme.TEXT)
	node.add_theme_color_override("font_pressed_color", UiTheme.AMBER)
	node.add_theme_color_override("font_disabled_color", UiTheme.TEXT_MUTED)
	return node

func _flat_panel(bg: Color, border: Color, radius: int, padding: int) -> PanelContainer:
	var node := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.content_margin_left = padding
	style.content_margin_right = padding
	style.content_margin_top = padding
	style.content_margin_bottom = padding
	node.add_theme_stylebox_override("panel", style)
	return node

func _input_style(border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = UiTheme.SURFACE_2
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	style.content_margin_left = 9
	style.content_margin_right = 9
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	return style

func _count_badge(available: int) -> PanelContainer:
	var color := UiTheme.RED if available <= 0 else UiTheme.AMBER
	var tag := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.035, 0.03, 0.94)
	style.border_color = Color(color.r, color.g, color.b, 0.8)
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.content_margin_left = 4
	style.content_margin_right = 4
	style.content_margin_top = 1
	style.content_margin_bottom = 1
	tag.add_theme_stylebox_override("panel", style)
	tag.position = Vector2(COLLECTION_CARD_SIZE.x - 29, 3)
	tag.size = Vector2(26, 16)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label := UiTheme.label(str(available) if available <= 0 else "×%d" % available, 8, color, "bold")
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tag.add_child(label)
	return tag

func _sanitize(ids: Array) -> Array:
	var result: Array = []
	for raw_id in ids:
		var card_id := str(raw_id)
		if CardDB.has_card(card_id):
			result.append(card_id)
	return result

func _allowed(card_id: String) -> bool:
	if _family.is_empty():
		return true
	var family := str(CardDB.get_card(card_id).get("family", "neutral"))
	return family == _family or family == "neutral"

func _available(card_id: String) -> int:
	return maxi(0, _count(_collection, card_id) - _count(_deck, card_id))

func _count(list: Array, card_id: String) -> int:
	var total := 0
	for raw_id in list:
		if str(raw_id) == card_id:
			total += 1
	return total

func _count_type(list: Array, card_type: String) -> int:
	if card_type == "all":
		return list.size()
	var total := 0
	for raw_id in list:
		if str(CardDB.get_card(str(raw_id)).get("type", "")) == card_type:
			total += 1
	return total

func _type_count(card_type: String) -> int:
	return _count_type(_collection, card_type)

func _type_label(card_type: String) -> String:
	match card_type:
		"model": return "Modèle"
		"upgrade": return "Amélioration"
		"tactic": return "Tactique"
	return UiTheme.type_name(card_type)

func _filter_label(filter_id: String) -> String:
	for entry in FILTERS:
		if str(entry["id"]) == filter_id:
			return str(entry["label"])
	return filter_id.to_upper()

func _family_label() -> String:
	if _family.is_empty():
		return "ARCHÉTYPE LIBRE"
	return UiTheme.family_name(_family).to_upper()

func _family_color(family: String = "") -> Color:
	var value := family if not family.is_empty() else _family
	match value:
		"dense": return UiTheme.AMBER
		"moe": return UiTheme.PURPLE
		"latent": return UiTheme.CYAN
		"gofai": return UiTheme.GREEN
	return UiTheme.TEXT_DIM
