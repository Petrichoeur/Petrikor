extends RefCounted

## Regression tests for the combat redesign: enemy decks, visible plans,
## side-relative targeting, Riposte (replacing the old taunt keyword) and pacing safety.

static func _enemy(overrides: Dictionary = {}) -> Dictionary:
	var base := {
		"id": "test_redesign", "name": "Mannequin de test", "hp": 80,
		"act": 1, "tier": "normal", "flow": 2, "flow_cap": 2, "hand_size": 4,
		"actions": [
			{ "id": "test_ping", "name": "Ping", "kind": "attack", "cost": 1, "copies": 2, "text": "1 dégât.", "effects": [{ "op": "damage", "amount": 1, "target": "player" }] },
			{ "id": "test_scan", "name": "Scan", "kind": "defend", "cost": 1, "copies": 2, "text": "1 Bouclier.", "effects": [{ "op": "shield", "amount": 1 }] },
		],
	}
	for key in overrides.keys():
		base[key] = overrides[key]
	return base

static func _combat(enemy_data: Dictionary, family: String = "") -> CombatState:
	var combat := CombatState.new()
	combat.setup(RunState.STARTERS["dense"].duplicate(), enemy_data, 50, 50, 90210, { "family": family })
	return combat

static func run(r: TestReporter) -> void:
	CardDB.load_file("res://data/cards.json")
	ContentDB.load_enemies("res://data/enemies.json")

	r.suite("Refonte : données assainies")
	var text_traces: Array = []
	for card in CardDB.all_cards():
		var blob := "%s %s %s" % [str(card.get("name", "")), str(card.get("text", "")), str(card.get("keywords", []))]
		if blob.to_lower().contains("garde"):
			text_traces.append(str(card.get("id", "?")))
	r.equal(text_traces, [], "aucun nom, texte ou mot-clé de carte ne mentionne l'ancien taunt")
	var action_traces: Array = []
	for enemy_id in ContentDB.enemies.keys():
		for action in ContentDB.enemies[enemy_id].get("actions", []):
			var blob := "%s %s" % [str(action.get("name", "")), str(action.get("text", ""))]
			if blob.to_lower().contains("garde"):
				action_traces.append("%s/%s" % [enemy_id, str(action.get("id", "?"))])
	r.equal(action_traces, [], "aucune action ennemie ne mentionne l'ancien taunt")
	r.check(CardDB.has_card("gofai_upgrade_protocole_statique"), "la carte Protocole statique remplace l'ancienne carte")
	r.equal(CardDB.canonical_id("gofai_upgrade_garde_statique"), "gofai_upgrade_protocole_statique", "les anciennes sauvegardes sont canonisées")
	var sentinelle := CardDB.get_card("gofai_model_sentinelle_3b")
	r.check((sentinelle.get("keywords", []) as Array).has("riposte"), "Sentinelle possède Riposte")
	r.check(not (sentinelle.get("keywords", []) as Array).has("garde"), "Sentinelle ne possède plus l'ancien mot-clé")
	r.equal(CardDB.by_type("model").filter(func(card): return str(card.get("family", "")) == "enemy").size(), 7, "les 7 jetons ennemis restent disponibles")

	r.suite("Refonte : deck et main ennemis")
	var drone := _combat(ContentDB.enemy("drone_federation"))
	r.check(int(drone.enemy.get("deck", []).size()) >= 8, "le drone possède un deck d'au moins 8 cartes")
	r.equal(int(drone.enemy.get("hand", []).size()), 4, "le drone ouvre avec une main de 4 cartes")
	r.check(int(drone.enemy_intent.get("cards", []).size()) >= 1, "un plan est annoncé dès le tour 1")
	r.check(int(drone.enemy_intent.get("cards", []).size()) <= CombatState.MAX_ENEMY_CARDS_PER_TURN, "le plan ne dépasse pas 2 cartes")
	for card in drone.enemy_intent.get("cards", []):
		r.check(not str(card.get("name", "")).is_empty(), "carte annoncée : nom")
		r.check(int(card.get("cost", 0)) >= 0, "carte annoncée : coût en Débit")
		r.check(not str(card.get("text", "")).is_empty(), "carte annoncée : texte lisible")
		r.check(card.get("effects", []) is Array, "carte annoncée : effets structurés")
	r.equal(int(drone.enemy_intent.get("flow", 0)), 2, "Débit du tour 1 annoncé")
	r.check(int(drone.enemy_intent.get("cost", 0)) <= int(drone.enemy_intent.get("flow", 0)), "le plan respecte le Débit")

	r.suite("Refonte : 1 à 2 cartes jouées par tour")
	drone.player_hp = 999
	drone.player_max_hp = 999
	drone.enemy["hp"] = 999
	drone.enemy["max_hp"] = 999
	var max_delta := 0
	for _turn in range(4):
		var before_played := int(drone.enemy.get("played_total", 0))
		var plan_cards := int(drone.enemy_intent.get("cards", []).size())
		drone.end_player_turn()
		var delta := int(drone.enemy.get("played_total", 0)) - before_played
		max_delta = maxi(max_delta, delta)
		r.check(delta >= 1 and delta <= 2, "le drone joue 1 ou 2 cartes par tour (reçu %d)" % delta)
		r.equal(delta, plan_cards, "les cartes jouées sont celles annoncées")
	r.check(max_delta >= 2, "au moins un tour ennemie joue deux cartes")
	r.equal(int(drone.enemy.get("turns_taken", 0)), 4, "quatre tours ennemis simulés")
	r.check(int(drone.enemy.get("hand", []).size()) <= CombatState.ENEMY_HAND_LIMIT, "la main ennemie reste bornée")

	r.suite("Refonte : signatures de boss")
	var noyau := ContentDB.enemy("noyau")
	var signatures := (noyau.get("actions", []) as Array).filter(func(card): return bool(card.get("signature", false)))
	r.check(signatures.size() >= 3, "le Noyau possède au moins trois cartes signatures")
	var boss_combat := _combat(noyau)
	boss_combat.player_hp = 999
	boss_combat.player_max_hp = 999
	boss_combat.enemy["hp"] = 999
	boss_combat.enemy["max_hp"] = 999
	var boss_played: Array = []
	for _turn in range(10):
		boss_combat.end_player_turn()
		for card in boss_combat.enemy.get("last_played", []):
			boss_played.append(str(card.get("name", "")))
	r.check(boss_played.has("Directive 7") or boss_played.has("Bascule") or boss_played.has("Protocole de continuité"), "un boss joue une carte signature en dix tours")

	r.suite("Refonte : ciblage relatif à la source")
	var model_hitter := _combat(_enemy({
		"actions": [{ "id": "test_model_hit", "name": "Bannissement", "kind": "attack", "cost": 2, "copies": 1, "text": "3 dégâts à un Modèle.", "effects": [{ "op": "damage", "amount": 3, "target": "enemy_model" }] }],
	}))
	var player_model = ModelInstance.create(CardInstance.create("dense_model_rempart_65b"), 1)
	player_model.attack = 0
	player_model.can_attack = false
	var player_hp: int = player_model.health
	model_hitter.board.append(player_model)
	model_hitter.end_player_turn()
	r.equal(player_model.health, player_hp - 3, "une action ennemie 'enemy_model' blesse le Modèle du joueur")
	r.equal(model_hitter.enemy_board.size(), 0, "elle ne blesse pas la table ennemie")

	var conditional := _combat(_enemy({
		"actions": [{ "id": "test_condition", "name": "Sanction", "kind": "attack", "cost": 2, "copies": 1, "text": "Conditionnel.", "effects": [
			{ "op": "if", "condition": { "kind": "player_models_at_least", "value": 2 },
			  "then": [{ "op": "damage", "amount": 5, "target": "player" }],
			  "else": [{ "op": "damage", "amount": 1, "target": "player" }] },
		] }],
	}))
	var condition_a = ModelInstance.create(CardInstance.create("latent_model_lueur_4b"), 1)
	var condition_b = ModelInstance.create(CardInstance.create("latent_model_lueur_4b"), 1)
	condition_a.attack = 0
	condition_b.attack = 0
	conditional.board.append(condition_a)
	conditional.board.append(condition_b)
	conditional.end_player_turn()
	r.equal(conditional.player_hp, 45, "une condition 'player_models_at_least' lit la table du joueur")

	var buffer := _combat(_enemy({
		"actions": [{ "id": "test_buff", "name": "Consensus", "kind": "buff", "cost": 2, "copies": 1, "text": "+2 ATQ alliés.", "effects": [{ "op": "buff", "target": "all_friendly_models", "attack": 2 }] }],
	}))
	var enemy_model = ModelInstance.create(CardInstance.create("enemy_drone"), 1, "enemy")
	buffer.enemy_board.append(enemy_model)
	var player_before = ModelInstance.create(CardInstance.create("dense_model_rempart_65b"), 1)
	buffer.board.append(player_before)
	var enemy_atk: int = enemy_model.attack
	var player_atk: int = player_before.attack
	buffer.end_player_turn()
	r.equal(enemy_model.attack, enemy_atk + 2, "un buff allié ennemi renforce la table ennemie")
	r.equal(player_before.attack, player_atk, "il n'affecte pas la table du joueur")

	var discarder := _combat(_enemy({
		"actions": [{ "id": "test_discard", "name": "Saisie", "kind": "debuff", "cost": 2, "copies": 1, "text": "Défausse 1.", "effects": [{ "op": "discard", "amount": 1, "target": "player" }] }],
	}))
	discarder.hand = [CardInstance.create("dense_tactic_cache"), CardInstance.create("dense_tactic_cache"), CardInstance.create("dense_tactic_cache")]
	discarder.discard_pile.clear()
	discarder.end_player_turn()
	r.equal(discarder.discard_pile.size(), 1, "une action ennemie défausse bien une carte du joueur")
	r.equal(discarder.hand.size(), 3, "la pioche de début de tour remplace la carte défaussée")

	r.suite("Refonte : Modèles ennemis et Riposte")
	var exchanger := _combat(_enemy())
	var enemy_attacker = ModelInstance.create(CardInstance.create("dense_model_marteau_7b"), 1, "enemy")
	exchanger.enemy_board.append(enemy_attacker)
	var player_defender = ModelInstance.create(CardInstance.create("gofai_model_sentinelle_3b"), 1)
	exchanger.board.append(player_defender)
	var defender_hp: int = player_defender.health
	var attacker_hp: int = enemy_attacker.health
	exchanger.player_hp = 50
	exchanger.end_player_turn()
	r.check(str(exchanger.last_hit.get("target", "")) == player_defender.name(), "les Modèles ennemis attaquent la table, pas seulement l'opérateur")
	r.equal(player_defender.health, defender_hp - enemy_attacker.attack, "le Modèle du joueur subit l'attaque")
	r.equal(enemy_attacker.health, attacker_hp - player_defender.attack - CombatState.RIPOSTE_DAMAGE, "Riposte punit l'attaquant ennemi")

	var summon_sick := _combat(_enemy({
		"actions": [{ "id": "test_summon", "name": "Ronde", "kind": "summon", "cost": 2, "copies": 1, "text": "Invoque.", "effects": [{ "op": "summon", "card": "enemy_drone" }] }],
	}))
	summon_sick.end_player_turn()
	r.equal(summon_sick.enemy_board.size(), 1, "l'invocation ennemie arrive sur sa table")
	r.equal(summon_sick.player_hp, 50, "un Modèle invoqué ne frappe pas le tour de son invocation")
	summon_sick.end_player_turn()
	r.check(summon_sick.player_hp < 50, "il frappe au tour ennemi suivant")

	r.suite("Refonte : réponses au plan adverse")
	var planner := _combat(_enemy())
	r.equal(int(planner.enemy_intent.get("cards", []).size()), 2, "le plan de test annonce deux cartes")
	planner.hand = [CardInstance.create("gofai_tactic_contradiction")]
	planner.resources = { "gpu": 1 }
	var plan_cost := int(planner.enemy_intent.get("cost", 0))
	r.check(planner.play_card(planner.hand[0]), "Contradiction se joue")
	r.equal(int(planner.enemy_intent.get("cards", []).size()), 1, "Contradiction annule une carte du plan")
	r.check(int(planner.enemy_intent.get("cost", 0)) < plan_cost, "le coût du plan diminue")
	planner.player_hp = 999
	planner.player_max_hp = 999
	planner.enemy["hp"] = 999
	planner.enemy["max_hp"] = 999
	planner.end_player_turn()
	r.equal(int(planner.enemy.get("played_total", 0)), 1, "seule la carte non annulée est jouée")

	r.suite("Refonte : plus d'absorption automatique")
	var direct := _combat(_enemy())
	var guard_legacy = ModelInstance.create(CardInstance.create("gofai_model_sentinelle_3b"), 1)
	direct.board.append(guard_legacy)
	var hp_before := direct.player_hp
	direct.damage_player(6, false, true)
	r.equal(direct.player_hp, hp_before - 6, "aucun Modèle n'absorbe les dégâts directs de l'opérateur")
	r.equal(direct.enemy_guards(), [], "aucun mot-clé ne bloque le ciblage")
	var stunned = ModelInstance.create(CardInstance.create("latent_model_lueur_4b"), 1)
	direct.board.append(stunned)
	direct.stun_model(stunned)
	direct.start_player_turn()
	r.check(not stunned.can_attack, "un Modèle étourdi rate son prochain tour")
	direct.start_player_turn()
	r.check(stunned.can_attack, "l'étourdissement ne dure qu'un tour")

	r.suite("Refonte : déterminisme et rythme")
	var a := _combat(ContentDB.enemy("moderateur"))
	var b := _combat(ContentDB.enemy("moderateur"))
	r.equal(a.enemy_intent.get("name"), b.enemy_intent.get("name"), "le plan annoncé est déterministe")
	r.equal(a.enemy.get("hand", []).map(func(card): return card.get("id")), b.enemy.get("hand", []).map(func(card): return card.get("id")), "la main ennemie est déterministe")
	r.equal(a.hand.map(func(card): return card.card_id), b.hand.map(func(card): return card.card_id), "la main du joueur est déterministe")
	var tutorial := _combat(ContentDB.enemy("drone_premier"))
	r.equal(int(tutorial.enemy.get("flow", 0)), 1, "le tutoriel a un Débit de 1")
	r.equal(tutorial.enemy_intent.get("cards", []).size(), 1, "le tutoriel n'annonce qu'une carte")
	var noyau_flow := _combat(ContentDB.enemy("noyau"))
	r.equal(int(noyau_flow.enemy.get("flow", 0)), 4, "le boss final commence à 4 Débit")
	r.check(int(noyau_flow.enemy.get("flow_cap", 0)) >= 6, "le boss final monte en Débit")

	r.suite("Refonte : horloge anti-interminable")
	var stall := _combat(_enemy({ "hp": 999 }))
	stall.enemy["hp"] = 999
	stall.enemy["max_hp"] = 999
	stall.player_hp = 50
	stall.player_max_hp = 50
	var stall_guard := 0
	while not stall.ended and stall_guard < 30:
		stall_guard += 1
		stall.end_player_turn()
	r.check(stall.ended, "la surchauffe finit un combat bloqué")
	r.check(stall.turn <= 20, "le combat bloqué ne dépasse pas 20 tours (reçu %d)" % stall.turn)
