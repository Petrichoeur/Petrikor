class_name ShopView
extends Control

## Le marché de Sorel. Large cards on dark supports follow the offer count
## (three in Act I, four afterwards), services kept apart, a persistent
## balance and a single amber action colour. Prices, consequences and
## refusal reasons stay legible without hovering.

signal buy(index: int)
signal leave

const HELPFUL_LINE := "Les FLOPs se dépensent au marché noir. Achetez des cartes pour votre collection ou un service au comptoir."

var _run: RunState
var _offers: Array = []

var _buy_buttons: Array[Button] = []
var _purchase_locked := false
var _leaving := false

func setup(run_state: RunState, offers: Array) -> void:
	_run = run_state
	_offers = offers
	_build()

func _build() -> void:
	UiTheme.clear(self)
	_buy_buttons.clear()
	_purchase_locked = false
	_leaving = false
	add_child(UiTheme.background("res://assets/gen/bg_main.png"))

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiTheme.apply_safe_margins(margin, 24, 14, 24, 14)
	add_child(margin)

	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 8)
	margin.add_child(page)

	page.add_child(_header())

	var hint := _banner("banner_hint", Vector4(104, 6, 104, 6), Vector4(24, 2, 24, 2))
	hint.custom_minimum_size = Vector2(0, 34)
	var hint_label := UiTheme.label(HELPFUL_LINE, 14, UiTheme.TEXT_DIM)
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint.add_child(hint_label)
	page.add_child(hint)

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 18)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(body)
	body.add_child(_cards_section())
	body.add_child(_services_panel())

	page.add_child(_footer())

func _header() -> Control:
	var banner := _banner("banner_hint", Vector4(112, 7, 112, 7), Vector4(126, 7, 126, 7))
	banner.custom_minimum_size = Vector2(0, 78)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	banner.add_child(row)

	var titles := VBoxContainer.new()
	titles.add_theme_constant_override("separation", 0)
	titles.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	titles.add_child(_section_label("Quartiers bas · marché noir", UiTheme.AMBER))
	titles.add_child(UiTheme.title("MARCHÉ", 33))
	row.add_child(titles)
	row.add_child(UiTheme.spacer())
	row.add_child(_balance_plate())
	return banner

func _balance_plate() -> Control:
	var plate := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.028, 0.020, 0.96)
	style.border_color = Color(UiTheme.AMBER.r, UiTheme.AMBER.g, UiTheme.AMBER.b, 0.60)
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.content_margin_left = 16
	style.content_margin_right = 18
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	plate.add_theme_stylebox_override("panel", style)
	plate.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 11)
	plate.add_child(row)
	row.add_child(CombatUi.icon("icon_gpu", Vector2(40, 26)))

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", -1)
	column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	column.add_child(UiTheme.label("VOTRE SOLDE", 11, UiTheme.TEXT_MUTED, "bold"))
	var value := HBoxContainer.new()
	value.add_theme_constant_override("separation", 7)
	value.add_child(UiTheme.number(str(_run.flops), 32, UiTheme.AMBER))
	var unit := UiTheme.label("FLOPS", 12, UiTheme.TEXT_DIM, "bold")
	unit.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	value.add_child(unit)
	column.add_child(value)
	row.add_child(column)
	return plate

func _cards_section() -> Control:
	var section := VBoxContainer.new()
	section.add_theme_constant_override("separation", 6)
	section.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.add_child(_section_label("Cartes proposées", UiTheme.AMBER))
	head.add_child(UiTheme.spacer())
	var count := _card_offer_count()
	head.add_child(UiTheme.label("%d offres · achat immédiat" % count, 12, UiTheme.TEXT_MUTED))
	section.add_child(head)

	var row: Control
	var card_count := _card_offer_count()
	if card_count >= 4:
		# Quatre offres : comptoir en deux étages, jamais de débordement.
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 10)
		row = grid
	else:
		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 10)
		row = hbox
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	section.add_child(row)

	var shown := 0
	for index in range(_offers.size()):
		var offer: Dictionary = _offers[index]
		if str(offer.get("kind", "")) != "card":
			continue
		shown += 1
		row.add_child(_card_offer(index, shown, offer))

	if shown == 0:
		var empty := _flat_panel(UiTheme.SURFACE, UiTheme.LINE_SOFT, 10, 16)
		empty.custom_minimum_size = Vector2(0, 120)
		var text := UiTheme.wrapped("Aucune carte sur le comptoir aujourd'hui.", 14, UiTheme.TEXT_MUTED)
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		empty.add_child(text)
		row.add_child(empty)
	return section

func _card_offer(index: int, number: int, offer: Dictionary) -> Control:
	var sold := bool(offer.get("sold", false))
	var price := int(offer.get("price", 0))
	var missing := maxi(0, price - _run.flops)
	var data := CardDB.get_card(str(offer.get("id", "")))
	var card_inst := CardInstance.create(str(offer.get("id", "")))
	var card_type := str(data.get("type", ""))
	var rarity := str(data.get("rarity", "common"))
	var display_size := _card_offer_size()

	var stall := _flat_panel(UiTheme.SURFACE, UiTheme.LINE_SOFT, 10, 8)
	stall.custom_minimum_size = Vector2(display_size.x + 16, 0)
	stall.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	stall.add_child(column)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(UiTheme.label("OFFRE %02d" % number, 11, UiTheme.TEXT_MUTED, "bold"))
	head.add_child(UiTheme.spacer())
	head.add_child(_tag(UiTheme.type_name(card_type), UiTheme.TEXT_DIM))
	if rarity == "rare":
		head.add_child(_tag("Rare", UiTheme.AMBER))
	column.add_child(head)

	var holder := Control.new()
	holder.custom_minimum_size = display_size
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(holder)

	var view := CardView.new()
	view.setup(card_inst, { "size": display_size, "full": true, "interactive": not sold })
	holder.add_child(view)

	if sold:
		var shade := ColorRect.new()
		shade.color = Color(0.025, 0.020, 0.015, 0.62)
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		holder.add_child(shade)
		var center := CenterContainer.new()
		center.mouse_filter = Control.MOUSE_FILTER_IGNORE
		center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		holder.add_child(center)
		var stamp := PanelContainer.new()
		var stamp_style := StyleBoxFlat.new()
		stamp_style.bg_color = Color(0.035, 0.028, 0.020, 0.96)
		stamp_style.border_color = Color(UiTheme.AMBER.r, UiTheme.AMBER.g, UiTheme.AMBER.b, 0.80)
		stamp_style.set_border_width_all(1)
		stamp_style.set_corner_radius_all(4)
		stamp_style.content_margin_left = 18
		stamp_style.content_margin_right = 18
		stamp_style.content_margin_top = 8
		stamp_style.content_margin_bottom = 8
		stamp.add_theme_stylebox_override("panel", stamp_style)
		stamp.custom_minimum_size = Vector2(display_size.x, 52)
		stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var stamp_label := UiTheme.label("VENDU", 24, UiTheme.AMBER, "bold")
		stamp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stamp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		stamp.add_child(stamp_label)
		center.add_child(stamp)

	column.add_child(UiTheme.divider(UiTheme.LINE_SOFT))
	column.add_child(_price_row(price, 28, 22))

	var button := _action_button("VENDU" if sold else "ACHETER", true, 16)
	button.custom_minimum_size = Vector2(0, 46)
	button.disabled = sold or missing > 0
	button.pressed.connect(func(): _on_buy_pressed(index, stall))
	_buy_buttons.append(button)
	column.add_child(button)

	var reason_text := ""
	var reason_color := UiTheme.TEXT_MUTED
	if sold:
		reason_text = "Déjà vendu."
	elif missing > 0:
		reason_text = "Il vous manque %d FLOPs." % missing
		reason_color = UiTheme.RED
	else:
		reason_text = "Après achat : %d FLOPS." % (_run.flops - price)
	var reason := UiTheme.label(reason_text, 13, reason_color)
	reason.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(reason)
	return stall

func _services_panel() -> Control:
	var frame := _banner("panel_modal", Vector4(54, 42, 54, 42), Vector4(26, 20, 26, 20))
	frame.custom_minimum_size = Vector2(300, 0)
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	frame.add_child(column)

	column.add_child(_section_label("Services", UiTheme.AMBER))
	column.add_child(UiTheme.heading("Le comptoir", 22))
	var intro := UiTheme.wrapped("Le comptoir répare votre Intégrité et allège votre deck.", 12, UiTheme.TEXT_MUTED, 240)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(intro)
	column.add_child(UiTheme.divider(Color(0.72, 0.56, 0.30, 0.36)))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)

	var service_count := 0
	for index in range(_offers.size()):
		var offer: Dictionary = _offers[index]
		if str(offer.get("kind", "")) == "card":
			continue
		service_count += 1
		list.add_child(_service_offer(index, offer))

	if service_count == 0:
		list.add_child(UiTheme.wrapped("Aucun service disponible aujourd'hui.", 13, UiTheme.TEXT_MUTED))

	column.add_child(UiTheme.divider(UiTheme.LINE_SOFT))
	column.add_child(UiTheme.label("Deck : %d cartes." % _run.deck.size(), 12, UiTheme.TEXT_DIM, "medium"))
	var note := UiTheme.wrapped("Achats immédiats, solde conservé.", 11, UiTheme.TEXT_MUTED, 240)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(note)
	return frame

func _service_offer(index: int, offer: Dictionary) -> Control:
	var sold := bool(offer.get("sold", false))
	var price := int(offer.get("price", 0))
	var missing := maxi(0, price - _run.flops)
	var kind := str(offer.get("kind", ""))
	var copy := _service_copy(kind, offer)
	var unavailable := sold or missing > 0
	var reason_text := ""
	var reason_color := UiTheme.TEXT_MUTED

	if kind == "heal" and _run.hp >= _run.max_hp:
		unavailable = true
		reason_text = "Intégrité déjà au maximum."
		reason_color = UiTheme.TEXT_MUTED
	elif kind == "purge" and _run.deck.size() <= 8:
		unavailable = true
		reason_text = "Deck déjà au minimum (8 cartes)."
		reason_color = UiTheme.TEXT_MUTED
	elif sold:
		reason_text = "Déjà vendu."
	elif missing > 0:
		reason_text = "Il vous manque %d FLOPs." % missing
		reason_color = UiTheme.RED

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 7)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 9)
	column.add_child(head)
	var icon := CombatUi.icon(str(copy["icon"]), Vector2(42, 42))
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(icon)

	var texts := VBoxContainer.new()
	texts.add_theme_constant_override("separation", 1)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(texts)
	texts.add_child(UiTheme.label(str(copy["title"]), 15, UiTheme.TEXT if not sold else UiTheme.TEXT_MUTED, "bold"))
	texts.add_child(UiTheme.wrapped(str(copy["effect"]), 13, UiTheme.TEXT_DIM))
	var detail := str(copy.get("detail", ""))
	if not detail.is_empty():
		texts.add_child(UiTheme.label(detail, 12, UiTheme.TEXT_MUTED))

	column.add_child(_price_row(price, 24, 20))

	var button := _action_button("VENDU" if sold else "ACHETER", true, 15)
	button.custom_minimum_size = Vector2(0, 46)
	button.disabled = unavailable
	button.pressed.connect(func(): _on_buy_pressed(index, column))
	_buy_buttons.append(button)
	column.add_child(button)

	if not reason_text.is_empty():
		var reason := UiTheme.label(reason_text, 12, reason_color)
		reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(reason)
	elif not sold:
		column.add_child(UiTheme.label("Après achat : %d FLOPS." % (_run.flops - price), 12, UiTheme.TEXT_MUTED))
	return column

func _service_copy(kind: String, offer: Dictionary) -> Dictionary:
	match kind:
		"heal":
			return {
				"title": "Réparation",
				"effect": "Rend 8 points d'intégrité.",
				"detail": "Intégrité actuelle : %d / %d." % [_run.hp, _run.max_hp],
				"icon": "stat_hp",
			}
		"purge":
			return {
				"title": "Retrait de carte",
				"effect": "Retire une carte de votre deck actif.",
				"detail": "Deck : %d cartes · plancher 8." % _run.deck.size(),
				"icon": "icon_discard",
			}
		"remove", "remove_card":
			return {
				"title": "Retrait de carte",
				"effect": "Retire une carte de votre deck.",
				"icon": "icon_discard",
			}
	var fallback_title := str(offer.get("name", "Service du dépôt"))
	var fallback_effect := str(offer.get("text", "Le comptoir s'occupe du reste."))
	return { "title": fallback_title, "effect": fallback_effect, "icon": "icon_discard" }

func _footer() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.custom_minimum_size = Vector2(0, 46)
	row.size_flags_vertical = Control.SIZE_SHRINK_END

	var status := VBoxContainer.new()
	status.add_theme_constant_override("separation", 1)
	status.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	status.add_child(UiTheme.label("Il vous reste %d FLOPs." % _run.flops, 15, UiTheme.TEXT_DIM, "medium"))
	status.add_child(UiTheme.label("Les achats sont immédiats et définitifs.", 12, UiTheme.TEXT_MUTED))
	row.add_child(status)
	row.add_child(UiTheme.spacer())

	var quit := CombatUi.secondary_button("btn_sec_normal", "btn_sec_hover", "QUITTER LE MARCHÉ", 15)
	quit.custom_minimum_size = Vector2(262, 46)
	quit.add_theme_color_override("font_color", UiTheme.TEXT)
	quit.add_theme_color_override("font_hover_color", UiTheme.TEXT)
	quit.tooltip_text = "Quitte le marché et revient à la carte." if UiTheme.is_touch() else "Quitte le marché et revient à la carte. Raccourci : Échap."
	quit.pressed.connect(_leave)
	row.add_child(quit)
	return row

# ---------------------------------------------------------------------------
# Purchase feedback
# ---------------------------------------------------------------------------

func _on_buy_pressed(index: int, stall: Control) -> void:
	if _purchase_locked or _leaving or index < 0 or index >= _offers.size():
		return
	var offer: Dictionary = _offers[index]
	var price := int(offer.get("price", 0))
	if bool(offer.get("sold", false)) or _run.flops < price:
		return
	if str(offer.get("kind", "")) == "heal" and _run.hp >= _run.max_hp:
		return
	if str(offer.get("kind", "")) == "purge" and _run.deck.size() <= 8:
		return

	_purchase_locked = true
	for button in _buy_buttons:
		if is_instance_valid(button):
			button.disabled = true
	Sfx.play("card", -6.0)

	if is_instance_valid(stall):
		var tween := create_tween()
		tween.tween_property(stall, "modulate", Color(1.28, 1.16, 0.92, 1.0), 0.07)
		tween.tween_property(stall, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.10)
		await tween.finished
	else:
		await get_tree().process_frame
	if is_inside_tree() and not _leaving:
		buy.emit(index)

func _leave() -> void:
	if _leaving:
		return
	_leaving = true
	for button in _buy_buttons:
		if is_instance_valid(button):
			button.disabled = true
	Sfx.play("click", -10.0)
	leave.emit()

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_leave()
		get_viewport().set_input_as_handled()

# ---------------------------------------------------------------------------
# Small factories
# ---------------------------------------------------------------------------

func _banner(asset: String, margins: Vector4, content: Vector4) -> PanelContainer:
	return CombatUi.panel(asset, margins, content)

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

func _section_label(text_value: String, color: Color) -> Label:
	return UiTheme.label(text_value.to_upper(), 12, color, "bold")

func _tag(text_value: String, color: Color, font_size: int = 11) -> PanelContainer:
	var tag := CombatUi.panel("badge_tag", Vector4(30, 12, 30, 12), Vector4(8, 2, 8, 2))
	var label := UiTheme.label(text_value.to_upper(), font_size, color, "bold")
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tag.add_child(label)
	return tag

func _price_row(price: int, font_size: int = 28, icon_height: int = 22) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(CombatUi.icon("icon_gpu", Vector2(int(icon_height * 1.5), icon_height)))
	row.add_child(UiTheme.number(str(price), font_size, UiTheme.AMBER))
	var unit := UiTheme.label("FLOPS", 12, UiTheme.TEXT_MUTED, "bold")
	unit.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(unit)
	return row

func _action_button(text_value: String, primary: bool, font_size: int = 16) -> Button:
	var node := Button.new()
	node.text = text_value
	node.add_theme_font_override("font", UiTheme.sans("bold"))
	node.add_theme_font_size_override("font_size", font_size)
	node.custom_minimum_size = Vector2(0, 46)
	node.focus_mode = Control.FOCUS_NONE
	node.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	if primary:
		node.add_theme_stylebox_override("normal", _primary_style(UiTheme.AMBER, Color("f2c568")))
		node.add_theme_stylebox_override("hover", _primary_style(Color("ffc477"), Color("ffe0a3")))
		node.add_theme_stylebox_override("pressed", _primary_style(Color("c99235"), Color("e6b45e")))
		node.add_theme_color_override("font_color", Color("171008"))
		node.add_theme_color_override("font_hover_color", Color("120c05"))
		node.add_theme_color_override("font_pressed_color", Color("120c05"))
	else:
		var margins := Vector4(42, 12, 42, 12)
		var content := Vector4(14, 4, 14, 4)
		node.add_theme_stylebox_override("normal", CombatUi.stylebox("btn_sec_normal", margins, content))
		node.add_theme_stylebox_override("hover", CombatUi.stylebox("btn_sec_hover", margins, content))
		node.add_theme_stylebox_override("pressed", CombatUi.stylebox("btn_sec_hover", margins, content))
		node.add_theme_color_override("font_color", UiTheme.TEXT)
		node.add_theme_color_override("font_hover_color", UiTheme.TEXT)
		node.add_theme_color_override("font_pressed_color", UiTheme.AMBER)
	var disabled := StyleBoxFlat.new()
	disabled.bg_color = UiTheme.SURFACE_2
	disabled.border_color = UiTheme.LINE_SOFT
	disabled.set_border_width_all(1)
	disabled.set_corner_radius_all(6)
	disabled.content_margin_left = 14
	disabled.content_margin_right = 14
	disabled.content_margin_top = 8
	disabled.content_margin_bottom = 8
	node.add_theme_stylebox_override("disabled", disabled)
	node.add_theme_color_override("font_disabled_color", UiTheme.TEXT_MUTED)
	return node

func _primary_style(bg: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style

func _card_offer_count() -> int:
	var count := 0
	for offer in _offers:
		if str(offer.get("kind", "")) == "card":
			count += 1
	return count

## Les présentoirs suivent le nombre d'offres : trois grandes cartes en acte I,
## quatre plus compactes dès l'acte II, calculées sur la largeur disponible.
func _card_offer_size() -> Vector2:
	var count := maxi(1, _card_offer_count())
	var viewport_width := UiTheme.viewport_size(self).x
	var available := maxf(560.0, viewport_width - 48.0 - 300.0 - 18.0)
	var stall_width := clampi(int((available - 10.0 * float(count - 1)) / float(count)), 212, 284 if count <= 3 else 260)
	var inner := stall_width - 16
	return Vector2(inner, int(float(inner) * 300.0 / 268.0))
