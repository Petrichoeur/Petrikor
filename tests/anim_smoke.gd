extends Node

## Animation smoke test: drives the view through a full enemy turn with the
## real async path and reports script errors if any.

func _ready() -> void:
	CardDB.load_file("res://data/cards.json")
	ContentDB.load_enemies("res://data/enemies.json")
	var main = load("res://scenes/Main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main._start_run("dense")
	await get_tree().process_frame
	var enemy: Dictionary = ContentDB.enemy("drone_federation")
	var combat := CombatState.new()
	combat.setup(main.run.deck, enemy, 30, 30, 5)
	combat.summon_model("enemy_drone", "enemy")
	var view := CombatView.new()
	view.setup(combat, enemy)
	main._set_screen(view)
	await get_tree().process_frame
	await get_tree().process_frame
	# Play a card through the view (ghost animation path)
	for inst in combat.hand:
		if combat.can_play(inst):
			var card_view = null
			for node in view.find_children("*", "CardView", true, false):
				if node.inst == inst:
					card_view = node
					break
			if card_view != null:
				view._on_card_pressed(inst, card_view)
			break
	await get_tree().create_timer(0.5).timeout
	# Full enemy turn through the async path
	view._on_end_turn()
	await get_tree().create_timer(3.0).timeout
	print("ANIM: tour=%d pv=%d board=%d ennemis=%d" % [combat.turn, combat.player_hp, combat.board.size(), combat.enemy_board.size()])
	print("ANIM: OK")
	get_tree().quit()
