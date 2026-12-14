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
	var enemy_models := CardDB.by_type("model").filter(func(card): return str(card.get("family", "")) == "enemy")
	r.check(enemy_models.size() >= 15, "au moins 15 cartes Modèle ennemies existent")
	var all_enemy_cards := CardDB.all_cards().filter(func(card): return str(card.get("family", "")) == "enemy")
	for card in all_enemy_cards:
		r.check(str(card.get("type", "")) in ["model", "tactic", "upgrade"], "carte ennemie %s : type valide" % str(card.get("id", "?")))
		r.check(int(card.get("debit", -1)) >= 0, "carte ennemie %s : coût en Débit" % str(card.get("id", "?")))

	r.suite("Refonte : deck et main ennemis")
	var drone := _combat(ContentDB.enemy("drone_federation"))
	var drone_deck: Array = ContentDB.enemy("drone_federation").get("deck", [])
	r.check(drone_deck.size() >= 12 and drone_deck.size() <= 20, "le drone possède un deck de 12 à 20 cartes")
	var model_cards := drone_deck.filter(func(card_id): return str(CardDB.get_card(str(card_id)).get("type", "")) == "model")
	r.check(model_cards.size() >= 1, "le deck du drone contient des cartes Modèle")
	for enemy_id in ContentDB.enemies.keys():
		var enemy_deck: Array = ContentDB.enemies[enemy_id].get("deck", [])
		r.check(enemy_deck.size() >= 12 and enemy_deck.size() <= 20, "%s : deck de 12 à 20 cartes" % enemy_id)
		var deck_models := 0
		for card_id in enemy_deck:
			var data := CardDB.get_card(str(card_id))
			r.check(not data.is_empty(), "%s : carte %s existe" % [enemy_id, str(card_id)])
			r.equal(str(data.get("family", "")), "enemy", "%s : carte %s famille enemy" % [enemy_id, str(card_id)])
			r.check(str(data.get("type", "")) in ["model", "tactic", "upgrade"], "%s : carte %s type valide" % [enemy_id, str(card_id)])
			r.check(int(data.get("debit", -1)) >= 0, "%s : carte %s coût Débit" % [enemy_id, str(card_id)])
			if str(data.get("type", "")) == "model":
				deck_models += 1
		r.check(deck_models >= 1, "%s : au moins une carte Modèle dans le deck" % enemy_id)
	r.equal(int(drone.enemy.get("hand", []).size()), 4, "le drone ouvre avec une main de 4 cartes")
	r.check(int(drone.enemy_intent.get("cards", []).size()) >= 1, "un plan est annoncé dès le tour 1")
	r.check(int(drone.enemy_intent.get("cards", []).size()) <= CombatState.MAX_ENEMY_CARDS_PER_TURN, "le plan ne dépasse pas 2 cartes")
	r.check(drone.enemy_intent.has("has_model"), "le plan expose has_model")
	r.check(drone.enemy_intent.has("model_count"), "le plan expose model_count")
	for card in drone.enemy_intent.get("cards", []):
		r.check(not str(card.get("name", "")).is_empty(), "carte annoncée : nom")
		r.check(int(card.get("cost", 0)) >= 0, "carte annoncée : coût en Débit")
		r.check(not str(card.get("text", "")).is_empty(), "carte annoncée : texte lisible")
		r.check(card.get("effects", []) is Array, "carte annoncée : effets structurés")
		r.check(str(card.get("type", "")) in ["model", "tactic", "upgrade"], "carte annoncée : type lisible")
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

	r.suite("Refonte : cartes Modèle sur la table")
	var model_combat := _combat(ContentDB.enemy("drone_federation"))
	var model_card: Dictionary = {}
	for card in model_combat.enemy.get("deck", []):
		if str(card.get("type", "")) == "model":
			model_card = (card as Dictionary).duplicate(true)
			break
	r.check(not model_card.is_empty(), "le deck du drone fournit une carte Modèle")
	model_combat.enemy["hand"] = [model_card]
	model_combat.enemy["draw_pile"] = []
	model_combat.enemy["discard"] = []
	model_combat.enemy["turns_taken"] = 0
	model_combat.enemy_data["flow"] = 2
	model_combat.enemy_data["flow_cap"] = 2
	model_combat._plan_enemy_turn()
	r.check(bool(model_combat.enemy_intent.get("has_model", false)), "le plan annonce une carte Modèle")
	r.equal(int(model_combat.enemy_intent.get("model_count", 0)), 1, "le plan compte la carte Modèle")
	var planned_model: Dictionary = model_combat.enemy_intent.get("cards", [])[0]
	r.equal(str(planned_model.get("type", "")), "model", "la carte planifiée est bien de type model")
	r.check(int(planned_model.get("attack", 0)) > 0 and int(planned_model.get("health", 0)) > 0, "la carte Modèle expose ATQ/VIE au plan")
	model_combat.enemy_begin()
	r.check(model_combat.enemy_board.is_empty(), "enemy_begin prépare le plan sans poser de Modèle")
	r.check(model_combat.last_played_card.is_empty(), "aucune carte n'est résolue par enemy_begin")
	r.check(model_combat.enemy_card_next(), "enemy_card_next résout la première carte")
	r.equal(model_combat.enemy_board.size(), 1, "le Modèle ennemi est posé sur la table ennemie")
	r.equal(str(model_combat.last_played_card.get("type", "")), "model", "last_played_card expose le Modèle joué")
	var placed_model = model_combat.enemy_board[0]
	r.check(not placed_model.can_attack, "le Modèle invoqué ne peut pas attaquer le tour de son arrivée")
	r.equal(str(model_combat.enemy.get("last_played", [])[0].get("type", "")), "model", "le Modèle joué est journalisé comme carte")

	var player_attacker = ModelInstance.create(CardInstance.create("moe_model_quorum_32x2b"), 1)
	player_attacker.can_attack = true
	model_combat.board.append(player_attacker)
	var placed_hp: int = placed_model.health
	r.check(model_combat.attack_with(player_attacker, "model", 0), "le joueur peut cibler le Modèle ennemi posé")
	r.check(placed_model.health < placed_hp, "le Modèle ennemi posé subit les dégâts du joueur")

	model_combat.board.clear()
	model_combat.player_hp = 50
	model_combat.player_max_hp = 50
	model_combat.enemy_end()
	model_combat.end_player_turn()
	r.check(model_combat.player_hp < 50, "le Modèle ennemi attaque au tour suivant")

	var upgrade_combat := _combat(ContentDB.enemy("drone_federation"))
	var upgrade_model: Dictionary = {}
	var upgrade_card: Dictionary = {}
	for card in upgrade_combat.enemy.get("deck", []):
		if str(card.get("type", "")) == "model" and upgrade_model.is_empty():
			upgrade_model = (card as Dictionary).duplicate(true)
		if str(card.get("type", "")) == "upgrade" and upgrade_card.is_empty():
			upgrade_card = (card as Dictionary).duplicate(true)
	r.check(not upgrade_model.is_empty() and not upgrade_card.is_empty(), "le deck fournit Modèle et Amélioration ennemies")
	upgrade_combat.enemy["hand"] = [upgrade_model, upgrade_card]
	upgrade_combat.enemy["draw_pile"] = []
	upgrade_combat.enemy["discard"] = []
	upgrade_combat.enemy["turns_taken"] = 0
	upgrade_combat.enemy_data["flow"] = 4
	upgrade_combat.enemy_data["flow_cap"] = 4
	upgrade_combat._plan_enemy_turn()
	r.equal(int(upgrade_combat.enemy_intent.get("cards", []).size()), 2, "le plan peut annoncer Modèle + Amélioration")
	upgrade_combat.enemy_begin()
	r.check(upgrade_combat.enemy_card_next(), "première carte : le Modèle")
	r.check(upgrade_combat.enemy_card_next(), "seconde carte : l'Amélioration")
	r.equal(upgrade_combat.enemy_board.size(), 1, "le Modèle de l'Amélioration est sur la table")
	var upgraded_model = upgrade_combat.enemy_board[0]
	r.equal(upgraded_model.attack, int(upgrade_model.get("attack", 0)) + 2, "l'Amélioration ennemie renforce son Modèle")

	r.suite("Refonte : API séquentielle")
	var seq := _combat(ContentDB.enemy("moderateur"))
	var seq_total := seq.enemy_cards_total()
	r.check(seq_total >= 1, "le plan séquentiel contient au moins une carte")
	seq.enemy_begin()
	r.equal(int(seq.enemy.get("played_total", 0)), 0, "enemy_begin ne résout aucune carte")
	r.check(seq.last_played_card.is_empty(), "last_played_card vide avant la première carte")
	r.equal(seq.enemy_cards_remaining(), seq_total, "toutes les cartes restent à résoudre")
	var seq_first: bool = seq.enemy_card_next()
	r.check(seq_first, "enemy_card_next joue exactement la première carte")
	r.equal(int(seq.enemy.get("played_total", 0)), 1, "une seule carte résolue")
	r.equal(seq.enemy_cards_remaining(), seq_total - 1, "le compteur de cartes diminue")
	for field in ["id", "name", "kind", "cost", "text", "effects", "type", "card_id", "family", "art_id"]:
		r.check(seq.last_played_card.has(field), "last_played_card expose %s" % field)
	if seq_total > 1:
		r.check(seq.enemy_card_next(), "la seconde carte est jouée par un nouvel appel")
		r.equal(int(seq.enemy.get("played_total", 0)), 2, "deux cartes après deux appels")
	r.check(not seq.enemy_card_next(), "enemy_card_next renvoie false quand le plan est épuisé")
	r.equal(seq.enemy_cards_remaining(), 0, "plus aucune carte en attente")
	while seq.enemy_attack_next():
		pass
	seq.enemy_end()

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
	model_hitter.board.append(player_model)
	var player_hp: int = player_model.health
	model_hitter.end_player_turn()
	# Une seule cible possible : le Modèle du joueur, quel que soit le rang de
	# ciblage automatique (le plus dangereux n'a qu'un candidat ici).
	r.check(player_model.health < player_hp, "une action ennemie 'enemy_model' blesse le Modèle du joueur")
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
