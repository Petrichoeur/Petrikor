extends RefCounted

## Plays every card and every enemy action once, then fuzzes random actions.

static func _fresh() -> CombatState:
	var enemy := {
		"id": "dummy", "name": "Mannequin", "hp": 200, "act": 1, "tier": "normal",
		"actions": [{ "name": "Attente", "kind": "buff", "text": "", "effects": [] }],
	}
	var combat := CombatState.new()
	combat.setup(["gofai_model_index_2b", "dense_tactic_requete", "dense_tactic_cache"], enemy, 30, 30, 1)
	combat.player_hp = 999
	combat.player_max_hp = 999
	var model := ModelInstance.create(CardInstance.create("gofai_model_symbolique_v1_0_2b"), 1)
	combat.board.append(model)
	combat.resources = { "gpu": 99 }
	return combat

static func run(r: TestReporter) -> void:
	CardDB.load_file("res://data/cards.json")
	ContentDB.load_enemies("res://data/enemies.json")
	ContentDB.load_decision_trees("res://data/decision_trees.json")

	r.suite("Toutes les cartes se résolvent")
	var played := 0
	for card in CardDB.all_cards():
		var card_id := str(card["id"])
		var card_type := str(card.get("type", ""))
		if str(card.get("family", "")) == "enemy":
			continue
		var tree_id := str(card.get("tree", ""))
		var modes: Array = card.get("modes", [])
		var paths: Array
		if not tree_id.is_empty():
			paths = [[0, 0], [0, 1], [1, 0], [1, 1]]
		elif not modes.is_empty():
			paths = [[0], [1]]
		else:
			paths = [[]]
		for path in paths:
			var combat := _fresh()
			var inst := CardInstance.create(card_id)
			if card_type == "model":
				combat.board.clear()
			var target = combat.board[0] if not combat.board.is_empty() else null
			var enemy_model = ModelInstance.create(CardInstance.create("gofai_model_index_2b"), 1, "enemy")
			combat.enemy_board.append(enemy_model)
			combat.hand.append(inst)
			r.check(combat.play_card(inst, target, -1, path), "Carte jouable: %s%s" % [card_id, "" if tree_id.is_empty() else " chemin %s" % str(path)])
			played += 1
	r.check(played >= 130, "au moins 130 cartes jouées (chemins des arbres inclus)")

	r.suite("Toutes les actions ennemies se résolvent")
	var resolved := 0
	for enemy_id in ContentDB.enemies.keys():
		var enemy_data: Dictionary = ContentDB.enemies[enemy_id]
		var combat := _fresh()
		combat.enemy_data = enemy_data
		for action in enemy_data.get("actions", []):
			EffectResolver.resolve(action.get("effects", []), { "side": "enemy" }, null, combat)
			resolved += 1
	r.check(resolved >= 30, "au moins 30 actions ennemies résolues")

	r.suite("Fuzz")
	var actions := 0
	var invariants_ok := true
	for seed_value in range(1, 11):
		var fuzz := _fresh()
		fuzz.overtime_enabled = false
		fuzz.rng = GameRng.new(seed_value)
		fuzz.enemy["hp"] = 200
		for i in range(120):
			fuzz.draw_pile.append(CardInstance.create("dense_tactic_cache"))
		var guard := 0
		while not fuzz.ended and guard < 200:
			guard += 1
			var roll := fuzz.rng.range_int(0, 4)
			if roll <= 1 and not fuzz.hand.is_empty():
				var inst = fuzz.rng.pick(fuzz.hand)
				if fuzz.can_play(inst):
					var target = fuzz.rng.pick(fuzz.board) if not fuzz.board.is_empty() else null
					fuzz.play_card(inst, target)
			elif roll == 2 and not fuzz.board.is_empty():
				var model = fuzz.rng.pick(fuzz.board)
				model.can_attack = true
				if not fuzz.enemy_board.is_empty():
					fuzz.attack_with(model, "model", fuzz.rng.range_int(0, fuzz.enemy_board.size() - 1))
				else:
					fuzz.attack_with(model, "operator")
			else:
				fuzz.end_player_turn()
			actions += 1
			if fuzz.hand.size() > CombatState.HAND_LIMIT or fuzz.board.size() > CombatState.BOARD_LIMIT:
				invariants_ok = false
			if fuzz.player_hp < 0:
				invariants_ok = false
	r.check(actions >= 1000, "au moins 1000 actions exécutées")
	r.check(invariants_ok, "invariants respectés")
