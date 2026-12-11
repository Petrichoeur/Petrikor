extends Node

## Screenshot tour (real display needed):
##   godot --path . --display-driver x11 --rendering-driver opengl3 res://tests/ScreenshotTour.tscn

const OUT_DIR := "res://docs/captures"

func _ready() -> void:
	DialogueView.instant = true
	var out_dir := ProjectSettings.globalize_path(OUT_DIR)
	DirAccess.make_dir_recursive_absolute(out_dir)
	for file in DirAccess.get_files_at(out_dir):
		if str(file).ends_with(".png"):
			DirAccess.remove_absolute(out_dir.path_join(str(file)))
	CardDB.load_file("res://data/cards.json")
	ContentDB.load_enemies("res://data/enemies.json")
	ContentDB.load_events("res://data/events.json")

	var main = load("res://scenes/Main.tscn").instantiate()
	add_child(main)
	await _frames(2)
	await _shot("01_menu")

	main._show_archetypes()
	await _frames(3)
	await _shot("01b_archetypes")

	main._show_tutorial()
	await _frames(3)
	await _shot("01c_tutoriel")
	main._show_menu()
	await _frames(2)

	main._start_run("dense")
	await get_tree().create_timer(1.3).timeout
	await _shot("02_intro_titre")
	await get_tree().create_timer(2.5).timeout
	await _shot("02_intro")
	var intro = main.get_child(0) if main.get_child_count() > 0 else null
	if is_instance_valid(intro) and intro is IntroView:
		intro._advance_phase()
		await get_tree().create_timer(1.2).timeout
		await _shot("02_intro_scene")
	# The intro owns a closing tween; switching screens directly avoids killing
	# it mid-callback (a Godot 4.7 crash on some drivers).
	main._show_map()
	await _frames(3)

	main._settings.erase("tutorial_v2_done")
	main.run.reachable = [main.run.map_data["rows"][0][0]["id"]]
	main._on_node_selected(str(main.run.reachable[0]))
	await _frames(5)
	await _shot("02b_tutoriel")
	main._settings["tutorial_v2_done"] = true
	main._show_deck()
	await _frames(3)
	await _shot("03c_deck_builder")
	main._show_map()
	await _frames(2)

	for row in range(5):
		for node in main.run.map_data["rows"][row]:
			main.run.visited.append(node["id"])
	main.run.current_node_id = str(main.run.map_data["rows"][4][1]["id"])
	main.run.floor_index = 5
	main.run.reachable = []
	for node in main.run.map_data["rows"][5]:
		main.run.reachable.append(node["id"])
	main._show_map()
	await _frames(3)
	await _shot("03_map")
	var map_view = main.get_child(0)
	if map_view is MapView and map_view._canvas != null and not main.run.reachable.is_empty():
		map_view._canvas.walk_to(str(main.run.reachable[0]), func(): pass)
		await _frames(6)
		await _shot("03b_marche")
		await _frames(40)

	# Rich combat
	var enemy: Dictionary = ContentDB.enemy("ferme_calcul")
	main.combat = CombatState.new()
	main.combat.setup(main.run.deck, enemy, 26, 30, 4242, main.run.combat_profile())
	main._last_enemy_data = enemy
	main.combat.resources = { "gpu": 3 }
	main.combat.board.clear()
	for card_id in ["dense_model_rempart_65b", "gofai_model_symbolique_v1_0_2b", "latent_model_reveur_v2_3_8b"]:
		var model := ModelInstance.create(CardInstance.create(card_id), 2)
		model.can_attack = true
		main.combat.board.append(model)
	main.combat.board[0].upgrades.append(CardInstance.create("gofai_upgrade_fine_tuning_d_archive"))
	main.combat.board[0].recalc()
	main.combat.summon_model("enemy_ferme", "enemy")
	main.combat.summon_model("enemy_ver", "enemy")
	main.combat.hand.clear()
	for card_id in ["dense_tactic_rupture", "dense_upgrade_quantization_4bit", "dense_model_marteau_7b", "gofai_upgrade_guardrail", "dense_tactic_analyse"]:
		main.combat.hand.append(CardInstance.create(card_id))
	main.combat.log_message("Tour 3. La Ferme de Calcul accélère.")
	main.combat.log_message("Rupture jouée sur le Ventilateur.")
	var view := CombatView.new()
	view.setup(main.combat, enemy, main.run.act)
	main._set_screen(view)
	await _frames(3)
	await _shot("04_combat")

	# Hover preview
	var hand_cards = view._hand_fan.card_views if view._hand_fan != null else []
	if hand_cards.size() > 2:
		view._show_card_preview(hand_cards[2].inst, hand_cards[2])
		await _frames(3)
		await _shot("04c_apercu")
		view._hide_card_preview()

	# Mid-animation attack frame
	view._selected_model = main.combat.board[0]
	view._rebuild()
	await _frames(2)
	view._attack_enemy_model(0)
	await _frames(2)
	await _shot("04b_attaque")
	await _frames(30)

	var reward := RewardView.new()
	reward.setup(main.run.reward_cards(3, true), 90, "Vous avez gagné... un peu de chaleur en moins.")
	main._set_screen(reward)
	await _frames(2)
	await _shot("05_reward")

	main._start_shop()
	await _frames(2)
	await _shot("06_shop")

	main._start_rest()
	await _frames(2)
	await _shot("07_rest")

	main._show_deck()
	await _frames(2)
	await _shot("08_deck")

	main._start_forge()
	await _frames(2)
	await _shot("09_forge")

	var event: Dictionary = ContentDB.events[0]
	var dialogue := DialogueView.new()
	dialogue.setup(str(event["title"]), str(event["text"]), event["choices"], str(event.get("portrait", "")))
	main._set_screen(dialogue)
	await _frames(2)
	await _shot("10_event")

	main.run.awaiting_final_choice = true
	main.run.proofs = 3
	main.run.empreinte = 42
	main.run.emprise = 38
	main.run.floor_index = 36
	main._show_final_choice()
	await _frames(2)
	await _shot("11_final_choice")

	main._set_screen(main._ending_view("STABILITY", main.run))
	await _frames(2)
	await _shot("12_ending")

	main.run.proofs = 2
	main.run.floor_index = 24
	main.run.empreinte = 42
	main.run.emprise = 38
	main._show_first_ending()
	await _frames(2)
	await _shot("12b_premiere_fin")

	main._show_rules()
	await _frames(3)
	await _shot("13_regles")

	print("SCREENSHOTS: fin")
	get_tree().quit()

func _frames(count: int) -> void:
	for i in range(count):
		await get_tree().process_frame

func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var out_dir := ProjectSettings.globalize_path(OUT_DIR)
	var path := out_dir.path_join(shot_name + ".png")
	image.save_png(path)
	print("SHOT ", path)
