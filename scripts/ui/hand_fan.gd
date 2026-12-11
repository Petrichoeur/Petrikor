class_name HandFan
extends Control

## A fanned hand, paginated five cards at a time. Supports hover raise on
## desktop, tap-to-select & swipe-up-to-play on touchscreens, and horizontal
## swipe to flip pages.

var card_views: Array = []
var card_size := Vector2(200, 252)
var spacing := 170.0
var page := 0
var page_size := 5

var _instances: Array = []
var _selected_inst: CardInstance = null
var _swipe_active := false
var _swipe_start := Vector2.ZERO

signal card_pressed(inst: CardInstance, card_view: CardView)
signal card_swiped_up(inst: CardInstance, card_view: CardView)
signal card_hovered(inst: CardInstance, card_view: CardView)
signal card_unhovered
signal page_changed(page_number: int, page_count: int)
signal page_swiped(delta: int)

func setup(instances: Array, size_per_card: Vector2, _on_press: Callable, initial_page: int = 0) -> void:
	_instances = instances.duplicate()
	card_size = size_per_card
	page = clampi(initial_page, 0, maxi(0, page_count() - 1))
	_build_page()
	if not resized.is_connected(_layout_cards):
		resized.connect(_layout_cards)

func set_selected_card(inst: CardInstance) -> void:
	_selected_inst = inst
	for view in card_views:
		var card := view as CardView
		if is_instance_valid(card):
			var selected := card.inst == _selected_inst and _selected_inst != null
			card.set_selected(selected)
			_raise(card, selected)

func set_page(page_number: int) -> void:
	var clamped := clampi(page_number, 0, maxi(0, page_count() - 1))
	if clamped == page and not card_views.is_empty():
		return
	page = clamped
	_build_page()
	page_changed.emit(page, page_count())

func page_count() -> int:
	return maxi(1, int(ceil(float(_instances.size()) / float(page_size))))

func _build_page() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	card_views.clear()
	var start := page * page_size
	var stop := mini(start + page_size, _instances.size())
	for index in range(start, stop):
		var card_inst: CardInstance = _instances[index]
		var view := CardView.new()
		view.setup(card_inst, { "size": card_size, "playable": true, "compact_rules": true })
		view.pressed.connect(func(): card_pressed.emit(card_inst, view))
		view.swiped_up.connect(func(): card_swiped_up.emit(card_inst, view))
		view.hovered.connect(func(v):
			if _selected_inst == null:
				_raise(v, true)
				card_hovered.emit(card_inst, v)
		)
		view.unhovered.connect(func(v):
			if _selected_inst == null:
				_raise(v, false)
				card_unhovered.emit()
		)
		add_child(view)
		card_views.append(view)
	_layout_cards()
	if _selected_inst != null:
		set_selected_card(_selected_inst)

func _layout_cards() -> void:
	var count := card_views.size()
	if count == 0:
		custom_minimum_size = Vector2(0, card_size.y)
		return
	var available: float = max(240.0, size.x if size.x > 1.0 else 1000.0)
	if count > 1:
		# Prefer real gutters between cards; only overlap when the screen is
		# genuinely too narrow. Five cards must read as five distinct cards.
		spacing = clamp((available - card_size.x) / float(count - 1), 40.0, card_size.x + 14.0)
	else:
		spacing = card_size.x
	var total: float = (count - 1) * spacing + card_size.x
	var start_x: float = max(0.0, (available - total) * 0.5)
	for i in range(count):
		var view: CardView = card_views[i]
		var is_sel := _selected_inst != null and view.inst == _selected_inst
		view.position = Vector2(start_x + i * spacing, -10.0 if is_sel else 0.0)
		view.z_index = (100 + i) if is_sel else i
	custom_minimum_size = Vector2(available, card_size.y)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.button_index == MOUSE_BUTTON_LEFT:
			if mouse.pressed:
				_swipe_active = true
				_swipe_start = mouse.global_position
			elif _swipe_active:
				_swipe_active = false
				var dx := mouse.global_position.x - _swipe_start.x
				var dy := mouse.global_position.y - _swipe_start.y
				if absf(dx) > 55.0 and absf(dx) > absf(dy) * 1.3:
					var delta := 1 if dx < 0.0 else -1
					set_page(page + delta)
					page_swiped.emit(delta)
					accept_event()

func _raise(view: CardView, raised: bool) -> void:
	if not is_instance_valid(view):
		return
	var tween := create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(view, "position:y", -10.0 if raised else 0.0, 0.12)
	var idx := card_views.find(view)
	view.z_index = (100 + idx) if raised else idx
