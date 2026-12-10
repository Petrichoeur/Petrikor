class_name ShopView
extends Control

## Le marché de Sorel. Three cards on dark supports, services kept apart,
## a persistent balance and a single amber action colour. Buying stays a
## clear, deliberate click: price, consequence and reason are on screen.

signal buy(index: int)
signal leave

const HELPFUL_LINE := "Les FLOPS servent uniquement au marché. Achète des cartes pour ton deck, ou paie un service."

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
	margin.add_theme_constant_override("margin_left", 30)
	margin.add_theme_constant_override("margin_right", 30)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	add_child(margin)

	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 10)
	margin.add_child(page)

	page.add_child(_header())

	var hint := _banner("banner_hint", Vector4(104, 8, 104, 8), Vector4(24, 3, 24, 3))
	hint.custom_minimum_size = Vector2(0, 40)
	var hint_label := UiTheme.label(HELPFUL_LINE, 13, UiTheme.TEXT_DIM)
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint.add_child(hint_label)
	page.add_child(hint)

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 20)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(body)
	body.add_child(_cards_section())
	body.add_child(_services_panel())

	page.add_child(_footer())

func _header() -> Control:
	var banner := _banner("banner_hint", Vector4(112, 7, 112, 7), Vector4(128, 9, 128, 9))
	banner.custom_minimum_size = Vector2(0, 86)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	banner.add_child(row)

	var titles := VBoxContainer.new()
	titles.add_theme_constant_override("separation", 1)
	titles.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var overline := UiTheme.overline("Cimier · dépôt open-source", UiTheme.AMBER)
	titles.add_child(overline)
	var title := UiTheme.title("MARCHÉ", 32)
	titles.add_child(title)
	row.add_child(titles)
	row.add_child(UiTheme.spacer())
	row.add_child(_balance_plate())
	return banner

func _balance_plate() -> Control:
	var plate := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.028, 0.020, 0.94)
	style.border_color = Color(UiTheme.AMBER.r, UiTheme.AMBER.g, UiTheme.AMBER.b, 0.55)
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.content_margin_left = 14
	style.content_margin_right = 16
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	plate.add_theme_stylebox_override("panel", style)
	plate.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	plate.add_child(row)
	row.add_child(CombatUi.icon("icon_gpu", Vector2(36, 24)))

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", -2)
	column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	column.add_child(UiTheme.overline("Ton solde", UiTheme.TEXT_MUTED))
	var value := HBoxContainer.new()
	value.add_theme_constant_override("separation", 6)
	value.add_child(UiTheme.number(str(_run.flops), 27, UiTheme.AMBER))
	var unit := UiTheme.label("FLOPS", 11, UiTheme.TEXT_DIM, "bold")
	unit.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	value.add_child(unit)
	column.add_child(value)
	row.add_child(column)
	return plate

func _cards_section() -> Control:
	var section := VBoxContainer.new()
	section.add_theme_constant_override("separation", 8)
	section.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.add_child(UiTheme.overline("Cartes proposées", UiTheme.AMBER))
	head.add_child(UiTheme.spacer())
	var count := _card_offer_count()
	head.add_child(UiTheme.label("%d offre%s du jour" % [count, "s" if count > 1 else ""], 11, UiTheme.TEXT_MUTED))
	section.add_child(head)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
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
		var text := UiTheme.wrapped("Aucune carte sur le comptoir aujourd'hui.", 13, UiTheme.TEXT_MUTED)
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

	var stall := _flat_panel(UiTheme.SURFACE, UiTheme.LINE_SOFT, 10, 10)
	stall.custom_minimum_size = Vector2(250, 0)
	stall.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stall.size_flags_vertical = Control.SIZE_EXPAND_FILL

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	stall.add_child(column)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(UiTheme.overline("Offre %02d" % number, UiTheme.TEXT_MUTED))
	head.add_child(UiTheme.spacer())
	head.add_child(_tag(UiTheme.type_name(card_type), UiTheme.TEXT_DIM))
	if rarity == "rare":
		head.add_child(_tag("Rare", UiTheme.AMBER))
	column.add_child(head)

	var holder := Control.new()
	holder.custom_minimum_size = Vector2(224, 246)
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(holder)

	var view := CardView.new()
	view.setup(card_inst, { "size": Vector2(224, 246), "full": true, "interactive": not sold })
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
		stamp_style.border_color = Color(UiTheme.AMBER.r, UiTheme.AMBER.g, UiTheme.AMBER.b, 0.78)
		stamp_style.set_border_width_all(1)
		stamp_style.set_corner_radius_all(4)
		stamp_style.content_margin_left = 18
		stamp_style.content_margin_right = 18
		stamp_style.content_margin_top = 7
		stamp_style.content_margin_bottom = 7
		stamp.add_theme_stylebox_override("panel", stamp_style)
		stamp.custom_minimum_size = Vector2(224, 46)
		stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var stamp_label := UiTheme.label("VENDU", 21, UiTheme.AMBER, "bold")
		stamp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stamp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		stamp.add_child(stamp_label)
		center.add_child(stamp)

	column.add_child(UiTheme.divider(UiTheme.LINE_SOFT))
	column.add_child(_price_row(price))
	column.add_child(UiTheme.spacer())

	var button := _action_button("VENDU" if sold else "ACHETER", true)
	button.disabled = sold or missing > 0
	button.pressed.connect(func(): _on_buy_pressed(index, stall))
	_buy_buttons.append(button)
	column.add_child(button)

	var reason_text := ""
	var reason_color := UiTheme.TEXT_MUTED
	if sold:
		reason_text = "Déjà vendu."
	elif missing > 0:
		reason_text = "Il te manque %d FLOPS." % missing
		reason_color = UiTheme.RED
	else:
		reason_text = "Après achat : %d FLOPS." % (_run.flops - price)
	var reason := UiTheme.label(reason_text, 11, reason_color)
	reason.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(reason)
	return stall

func _services_panel() -> Control:
	var frame := _banner("panel_modal", Vector4(54, 42, 54, 42), Vector4(74, 70, 74, 84))
	frame.custom_minimum_size = Vector2(380, 0)
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	frame.add_child(column)

	column.add_child(UiTheme.overline("Services", UiTheme.AMBER))
	column.add_child(UiTheme.heading("Le comptoir de Sorel", 18))
	var intro := UiTheme.wrapped("Sorel répare ton intégrité et allège ton deck.", 11, UiTheme.TEXT_MUTED)
	column.add_child(intro)
	column.add_child(UiTheme.divider(Color(0.72, 0.56, 0.30, 0.36)))

	var service_count := 0
	for index in range(_offers.size()):
		var offer: Dictionary = _offers[index]
		if str(offer.get("kind", "")) == "card":
			continue
		service_count += 1
		column.add_child(_service_offer(index, offer))

	if service_count == 0:
		column.add_child(UiTheme.wrapped("Aucun service disponible aujourd'hui.", 12, UiTheme.TEXT_MUTED))

	column.add_child(UiTheme.vspacer())
	column.add_child(UiTheme.divider(UiTheme.LINE_SOFT))
	var deck_line := UiTheme.label("Deck : %d cartes." % _run.deck.size(), 11, UiTheme.TEXT_DIM, "medium")
	column.add_child(deck_line)
	var reminder := UiTheme.label("Achats immédiats, solde conservé.", 10, UiTheme.TEXT_MUTED)
	column.add_child(reminder)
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
	elif sold:
		reason_text = "Déjà vendu."
	elif missing > 0:
		reason_text = "Il te manque %d FLOPS." % missing
		reason_color = UiTheme.RED

	var box := CombatUi.backing(Vector4(10, 9, 10, 9), 6)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 7)
	box.add_child(column)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 9)
	column.add_child(head)
	var icon := CombatUi.icon(str(copy["icon"]), Vector2(38, 38))
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(icon)

	var texts := VBoxContainer.new()
	texts.add_theme_constant_override("separation", 1)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(texts)
	var title := UiTheme.label(str(copy["title"]), 14, UiTheme.TEXT if not sold else UiTheme.TEXT_MUTED, "bold")
	texts.add_child(title)
	var effect := UiTheme.wrapped(str(copy["effect"]), 11, UiTheme.TEXT_DIM)
	texts.add_child(effect)
	var detail := str(copy.get("detail", ""))
	if not detail.is_empty():
		texts.add_child(UiTheme.label(detail, 10, UiTheme.TEXT_MUTED))

	column.add_child(_price_row(price, 18, 22))

	var button := _action_button("VENDU" if sold else "ACHETER", true, 13)
	button.custom_minimum_size = Vector2(0, 38)
	button.disabled = unavailable
	button.pressed.connect(func(): _on_buy_pressed(index, box))
	_buy_buttons.append(button)
	column.add_child(button)

	if not reason_text.is_empty():
		var reason := UiTheme.label(reason_text, 10, reason_color)
		reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(reason)
	elif not sold:
		var after := UiTheme.label("Après achat : %d FLOPS." % (_run.flops - price), 10, UiTheme.TEXT_MUTED)
		column.add_child(after)
	return box

func _service_copy(kind: String, offer: Dictionary) -> Dictionary:
	match kind:
		"heal":
			return {
				"title": "Réparation",
				"effect": "Rend 8 points d'intégrité.",
				"detail": "Intégrité actuelle : %d / %d." % [_run.hp, _run.max_hp],
				"icon": "stat_hp",
			}
		"remove", "remove_card", "purge":
			return {
				"title": "Retrait de carte",
				"effect": "Retire une carte de ton deck.",
				"icon": "icon_discard",
			}
	var fallback_title := str(offer.get("name", "Service du dépôt"))
	var fallback_effect := str(offer.get("text", "Sorel s'occupe du reste."))
	return { "title": fallback_title, "effect": fallback_effect, "icon": "icon_discard" }

func _footer() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.custom_minimum_size = Vector2(0, 48)
	row.size_flags_vertical = Control.SIZE_SHRINK_END

	var status := VBoxContainer.new()
	status.add_theme_constant_override("separation", 1)
	status.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var balance := UiTheme.label("Il te reste %d FLOPS." % _run.flops, 13, UiTheme.TEXT_DIM, "medium")
	status.add_child(balance)
	status.add_child(UiTheme.label("Les achats sont immédiats et définitifs.", 10, UiTheme.TEXT_MUTED))
	row.add_child(status)
	row.add_child(UiTheme.spacer())

	var quit := CombatUi.secondary_button("btn_sec_normal", "btn_sec_hover", "QUITTER LE MARCHÉ", 13)
	quit.custom_minimum_size = Vector2(244, 48)
	quit.add_theme_color_override("font_color", UiTheme.TEXT)
	quit.add_theme_color_override("font_hover_color", UiTheme.TEXT)
	quit.tooltip_text = "Quitte le marché et revient à la carte. Raccourci : Échap."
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

func _tag(text_value: String, color: Color, font_size: int = 9, minimum: Vector2 = Vector2.ZERO) -> PanelContainer:
	var tag := CombatUi.panel("badge_tag", Vector4(30, 12, 30, 12), Vector4(7, 1, 7, 1))
	if minimum != Vector2.ZERO:
		tag.custom_minimum_size = minimum
	var label := UiTheme.label(text_value.to_upper(), font_size, color, "bold")
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tag.add_child(label)
	return tag

func _price_row(price: int, font_size: int = 22, icon_height: int = 20) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(CombatUi.icon("icon_gpu", Vector2(int(icon_height * 1.5), icon_height)))
	row.add_child(UiTheme.number(str(price), font_size, UiTheme.AMBER))
	var unit := UiTheme.label("FLOPS", 10, UiTheme.TEXT_MUTED, "bold")
	unit.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(unit)
	return row

func _action_button(text_value: String, primary: bool, font_size: int = 15, compact: bool = false) -> Button:
	var node := Button.new()
	node.text = text_value
	node.add_theme_font_override("font", UiTheme.sans("bold"))
	node.add_theme_font_size_override("font_size", font_size)
	node.custom_minimum_size = Vector2(0, 42)
	node.focus_mode = Control.FOCUS_NONE
	node.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var margins := Vector4(28, 8, 28, 8) if compact else Vector4(42, 12, 42, 12)
	var content := Vector4(8, 3, 8, 3) if compact else Vector4(14, 4, 14, 4)
	if primary:
		node.add_theme_stylebox_override("normal", CombatUi.stylebox("btn_end_turn_normal", margins, content))
		node.add_theme_stylebox_override("hover", CombatUi.stylebox("btn_end_turn_hover", margins, content))
		node.add_theme_stylebox_override("pressed", CombatUi.stylebox("btn_end_turn_hover", margins, content))
		node.add_theme_color_override("font_color", Color("1b1207"))
		node.add_theme_color_override("font_hover_color", Color("120c05"))
		node.add_theme_color_override("font_pressed_color", Color("120c05"))
	else:
		node.add_theme_stylebox_override("normal", CombatUi.stylebox("btn_sec_normal", margins, content))
		node.add_theme_stylebox_override("hover", CombatUi.stylebox("btn_sec_hover", margins, content))
		node.add_theme_stylebox_override("pressed", CombatUi.stylebox("btn_sec_hover", margins, content))
		node.add_theme_color_override("font_color", UiTheme.TEXT)
		node.add_theme_color_override("font_hover_color", UiTheme.TEXT)
		node.add_theme_color_override("font_pressed_color", UiTheme.AMBER)
	var disabled := CombatUi.stylebox("btn_sec_normal", margins, content, Color(0.52, 0.52, 0.52, 1.0))
	node.add_theme_stylebox_override("disabled", disabled)
	node.add_theme_color_override("font_disabled_color", UiTheme.TEXT_MUTED)
	return node

func _card_offer_count() -> int:
	var count := 0
	for offer in _offers:
		if str(offer.get("kind", "")) == "card":
			count += 1
	return count
