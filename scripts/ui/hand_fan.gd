class_name HandFan
extends Control

## A fanned hand: cards overlap so they stay large. The hovered card rises
## above its neighbours. Positions are recomputed whenever the control is
## resized, so the fan always centres itself in its area.

var card_views: Array = []
var card_size := Vector2(200, 252)
var spacing := 170.0

signal card_pressed(inst: CardInstance, card_view: CardView)
signal card_hovered(inst: CardInstance, card_view: CardView)
signal card_unhovered

func setup(instances: Array, size_per_card: Vector2, on_press: Callable) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	card_views.clear()
	card_size = size_per_card
	for inst in instances:
		var card_inst: CardInstance = inst
		var view := CardView.new()
		view.setup(card_inst, { "size": card_size, "playable": true, "compact_rules": true })
		view.pressed.connect(func(): card_pressed.emit(card_inst, view))
		view.hovered.connect(func(v): _raise(v, true); card_hovered.emit(card_inst, v))
		view.unhovered.connect(func(v): _raise(v, false); card_unhovered.emit())
		add_child(view)
		card_views.append(view)
	_layout_cards()
	if not resized.is_connected(_layout_cards):
		resized.connect(_layout_cards)

func _layout_cards() -> void:
	var count := card_views.size()
	if count == 0:
		custom_minimum_size = Vector2(0, card_size.y)
		return
	var available: float = max(240.0, size.x if size.x > 1.0 else 1000.0)
	if count > 1:
		spacing = clamp((available - card_size.x) / float(count - 1), 46.0, card_size.x - 6.0)
	else:
		spacing = card_size.x
	var total: float = (count - 1) * spacing + card_size.x
	if total < available:
		spacing = min(card_size.x - 6.0, spacing + (available - total) / max(1.0, count - 1) * 0.0)
	total = (count - 1) * spacing + card_size.x
	var start_x: float = max(0.0, (available - total) * 0.5)
	for i in range(count):
		var view: CardView = card_views[i]
		view.position = Vector2(start_x + i * spacing, 0)
		view.z_index = i
	custom_minimum_size = Vector2(available, card_size.y)

func _raise(view: CardView, raised: bool) -> void:
	if not is_instance_valid(view):
		return
	var tween := create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(view, "position:y", -14.0 if raised else 0.0, 0.12)
	view.z_index = 100 + card_views.find(view) if raised else card_views.find(view)
