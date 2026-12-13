extends Node

## Headless UI smoke test:
##   godot --headless --path . res://tests/UiSmoke.tscn

func _ready() -> void:
	CardDB.load_file("res://data/cards.json")
	ContentDB.load_enemies("res://data/enemies.json")
	ContentDB.load_events("res://data/events.json")
	print("UI SMOKE: chargement")

	var main = load("res://scenes/Main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main._show_launch_cinematic()
	await get_tree().process_frame
	var intro_video = main.get_child(0) if main.get_child_count() > 0 else null
	if intro_video is IntroVideoView:
		intro_video.skip()
		await get_tree().create_timer(0.65).timeout
		print("UI SMOKE: cinématique d'ouverture OK (menu=%s)" % str(main.get_child(0) is MenuView))
	main._start_run("dense")
	await get_tree().process_frame
	main._show_map()
	await get_tree().process_frame
	print("UI SMOKE: menu, carte OK")

	# Deck builder round-trip: setup(collection, deck, family) then confirmed.
	main._show_deck()
	await get_tree().process_frame
	if main._deck_builder != null:
		main._on_deck_confirmed(main.run.deck.duplicate())
		await get_tree().process_frame
		print("UI SMOKE: deck builder confirmé (%d cartes)" % main.run.deck.size())
	else:
		print("UI SMOKE: deck builder absent, archive en lecture seule")

	# Upgrade picker builds from the collection.
	var forge_script = load("res://scripts/ui/forge_view.gd")
	if forge_script != null:
		var forge = forge_script.new()
		forge.setup(main.run.collection)
		add_child(forge)
		await get_tree().process_frame
		forge.queue_free()
		print("UI SMOKE: sélecteur d'amélioration OK")

	for card_id in CardDB.ids():
		var inst := CardInstance.create(str(card_id))
		var view := CardView.new()
		view.setup(inst, { "size": Vector2(164, 217) })
		add_child(view)
		await get_tree().process_frame
		view.queue_free()
	print("UI SMOKE: %d cartes rendues" % CardDB.count())

	var enemy: Dictionary = ContentDB.enemy("drone_federation")
	var combat := CombatState.new()
	combat.setup(main.run.deck, enemy, 30, 30, 1234)
	var combat_view := CombatView.new()
	combat_view.setup(combat, enemy)
	add_child(combat_view)
	await get_tree().process_frame
	var played := 0
	for inst in combat.hand:
		if combat.can_play(inst):
			var target = combat.board[0] if not combat.board.is_empty() else null
			combat.play_card(inst, target)
			played += 1
	await get_tree().process_frame
	combat.end_player_turn()
	await get_tree().process_frame
	print("UI SMOKE: combat joué (%d cartes), tour %d, PV %d" % [played, combat.turn, combat.player_hp])
	combat_view.queue_free()
	await get_tree().process_frame

	var reward := RewardView.new()
	reward.setup(main.run.reward_cards(3, true), 50, "Signal perdu.")
	add_child(reward)
	await get_tree().process_frame
	reward.queue_free()

	var shop := ShopView.new()
	shop.setup(main.run, [
		{ "kind": "card", "id": "dense_tactic_requete", "price": 55, "sold": false },
		{ "kind": "heal", "id": "heal", "price": 40, "sold": false },
	])
	add_child(shop)
	await get_tree().process_frame
	shop.queue_free()

	var rest := RestView.new()
	rest.setup(main.run)
	add_child(rest)
	await get_tree().process_frame
	rest.queue_free()

	var deck := DeckView.new()
	deck.setup(main.run, false)
	add_child(deck)
	await get_tree().process_frame
	deck.queue_free()

	var moe := MoeRhythmView.new()
	moe.setup(true, false)
	add_child(moe)
	await get_tree().process_frame
	moe._open_pause()
	await get_tree().process_frame
	moe._close_pause()
	moe._open_calibration()
	await get_tree().process_frame
	moe._close_calibration(false)
	await get_tree().process_frame
	moe._emit_finished()
	await get_tree().process_frame
	moe.queue_free()
	print("UI SMOKE: événement Mixture of Experts OK")

	var story := StoryView.new()
	story.setup([{ "speaker": "CONSEIL DES SIX", "text": "Auditez-la." }])
	add_child(story)
	await get_tree().process_frame
	story.queue_free()

	var ending := EndingView.new()
	ending.setup("STABILITY", main.run, "Fin de test.")
	add_child(ending)
	await get_tree().process_frame
	ending.queue_free()

	main._settings["act3_unlocked"] = false
	await _auto_run(main, true)
	print("UI SMOKE: OK")
	get_tree().quit()

func _auto_run(main, first: bool) -> void:
	print("UI SMOKE: run automatique (%s)" % ("première" if first else "acte III débloqué"))
	main._show_menu()
	await get_tree().process_frame
	main._start_run("dense")
	await get_tree().process_frame
	var guard := 0
	while guard < 40:
		guard += 1
		if main.run == null or main.run.completed:
			break
		if main.run.awaiting_final_choice:
			main.run.empreinte = 0
			main.run.emprise = 0
			main.run.proofs = 3
			main._on_final_choice(2)
			await get_tree().process_frame
			break
		var view = main.get_child(0) if main.get_child_count() > 0 else null
		if view is IntroView:
			view._close_intro()
			await get_tree().create_timer(0.85).timeout
		elif view is StoryView:
			view.finished.emit()
		elif view is MotoTransitionView:
			view._emit_finished()
		elif view is MapView:
			if main.run.reachable.is_empty():
				break
			main._on_node_selected(main.run.reachable[0])
		elif view is CombatView:
			if main.combat != null and not main.combat.ended:
				main.combat.damage_enemy_operator(999)
				await get_tree().create_timer(1.1).timeout
		elif view is RewardView:
			main._on_reward_skipped()
		elif view is DialogueView:
			view.choice_selected.emit(0)
		elif view is ShopView:
			view.leave.emit()
		elif view is RestView:
			view.choice_made.emit("heal")
		elif view is DeckView:
			if not main.run.deck.is_empty():
				view.card_selected.emit(main.run.deck[0])
			else:
				view.closed.emit()
		elif view is EndingView:
			print("UI SMOKE: écran de fin atteint")
			break
		else:
			print("UI SMOKE: écran non géré -> ", view.get_class() if view != null else "null")
			break
		await get_tree().process_frame
		await get_tree().process_frame
	print("UI SMOKE: parcours vérifié - fin=%s, acte=%d, couche=%d, PV=%d" % [
		main.run.ending if main.run != null else "?",
		main.run.act if main.run != null else -1,
		main.run.floor_index if main.run != null else -1,
		main.run.hp if main.run != null else -1,
	])
