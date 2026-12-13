extends RefCounted

## Combat rules tests for the board system.

static func _dummy_enemy() -> Dictionary:
	return {
		"id": "test_dummy", "name": "Mannequin", "hp": 40, "act": 1, "tier": "normal",
		"flow": 2, "flow_cap": 2,
		"actions": [
			{ "name": "Attente", "kind": "buff", "cost": 2, "text": "Rien.", "effects": [] },
		],
	}

static func _hitter_enemy(damage: int = 4) -> Dictionary:
	return {
		"id": "test_hitter", "name": "Frappeur", "hp": 30, "act": 1, "tier": "normal",
		"flow": 2, "flow_cap": 2,
		"actions": [
			{ "name": "Frappe", "kind": "attack", "cost": 2, "text": "Dégâts.", "effects": [{ "op": "damage", "amount": damage, "target": "player" }] },
		],
	}

static func _starter_deck() -> Array:
	return ["latent_model_lueur_4b", "latent_model_lueur_4b", "dense_model_vela_7b", "dense_tactic_requete", "dense_tactic_cache", "gofai_model_sentinelle_3b", "gofai_upgrade_fine_tuning_d_archive", "dense_tactic_analyse", "dense_tactic_rafale", "moe_tactic_recrutement", "latent_tactic_purge", "dense_model_aurore_1_24b"]

static func _make_combat(enemy_data: Dictionary, seed_value: int = 1234) -> CombatState:
	var combat := CombatState.new()
	combat.setup(_starter_deck(), enemy_data, 30, 30, seed_value)
	return combat

static func run(r: TestReporter) -> void:
	CardDB.load_file("res://data/cards.json")
	r.suite("Base de cartes")
	r.equal(CardDB.errors(), [], "toutes les cartes sont valides")
	r.check(CardDB.count() >= 170, "au moins 170 cartes (catalogue curaté + ennemies)")
	r.check(CardDB.has_card("dense_model_rempart_65b"), "Le Frontière existe")
	r.check(CardDB.has_card("dense_tactic_requete"), "Requête existe")
	r.check(CardDB.has_card("sonde"), "alias legacy : sonde")
	r.equal(CardDB.base_id("sonde"), "gofai_model_index_2b", "alias legacy résolu")
	r.equal(CardDB.canonical_id("requete"), "dense_tactic_requete", "canonicalisation d'une vieille sauvegarde")
	r.equal(CardDB.canonical_id("requete+"), "dense_tactic_requete+", "canonicalisation conserve le +")

	r.suite("Combat : démarrage")
	var c := _make_combat(_dummy_enemy())
	r.equal(c.turn, 1, "tour 1")
	r.equal(c.hand.size(), 5, "main de départ : 4 + 1 pioche")
	r.equal(int(c.resources["gpu"]), 1, "1 GPU au tour 1")
	r.check(not c.resources.has("npu") and not c.resources.has("cpu"), "aucune ressource NPU/CPU")
	r.check(CardDB.get_card("latent_model_lueur_4b").get("cost", {}).get("resource", "") == "gpu", "la Sonde coûte du GPU")
	r.equal(c.board.size(), 0, "table vide")

	r.suite("Jouer un Modèle")
	var latent_model_lueur_4b = _find_hand(c, "latent_model_lueur_4b")
	r.not_null(latent_model_lueur_4b, "une Sonde est en main")
	if latent_model_lueur_4b != null:
		r.check(c.play_card(latent_model_lueur_4b), "la Sonde est jouable")
		r.equal(c.board.size(), 1, "elle occupe la table")
		r.equal(int(c.resources["gpu"]), 0, "son coût GPU est payé")

	r.suite("Revenu progressif et batterie GPU")
	var income := _make_combat(_dummy_enemy())
	var before := int(income.resources["gpu"])
	income.end_player_turn()
	r.equal(income.turn, 2, "tour 2")
	r.equal(int(income.resources["gpu"]), before + 2, "le GPU non dépensé est reporté, +2 au tour 2")
	r.equal(income.current_income("gpu"), 2, "le revenu du tour 2 est 2 GPU")
	r.equal(income.next_income("gpu"), 3, "le revenu du tour 3 sera 3 GPU")

	var battery := _make_combat(_dummy_enemy())
	battery.resources = { "gpu": 5 }
	battery.start_player_turn()
	r.equal(int(battery.resources["gpu"]), CombatState.GPU_CAP, "la batterie est plafonnée à 6")
	r.equal(battery.current_income("gpu"), 2, "le revenu du tour 2 est 2 GPU")

	battery.resources["gpu"] = CombatState.GPU_CAP
	battery.start_player_turn()
	r.equal(int(battery.resources["gpu"]), CombatState.GPU_CAP, "un GPU plein ne dépasse jamais 6")

	var empty_battery := _make_combat(_dummy_enemy())
	empty_battery.resources = { "gpu": 0 }
	empty_battery.start_player_turn()
	r.equal(int(empty_battery.resources["gpu"]), 2, "une batterie vide repart au revenu du tour 2")

	var dense_battery := _profile_combat("dense")
	dense_battery.resources = { "gpu": 6 }
	dense_battery.start_player_turn()
	r.equal(int(dense_battery.resources["gpu"]), CombatState.DENSE_GPU_CAP, "Dense peut stocker 7 GPU")

	r.suite("Courbe de revenu GPU")
	r.equal(CombatState.base_income_for_turn(1, "gpu"), 1, "GPU tour 1 : 1")
	r.equal(CombatState.base_income_for_turn(2, "gpu"), 2, "GPU tour 2 : 2")
	r.equal(CombatState.base_income_for_turn(3, "gpu"), 3, "GPU tour 3 : 3")
	r.equal(CombatState.base_income_for_turn(4, "gpu"), 4, "GPU tour 4 : 4")
	r.equal(CombatState.base_income_for_turn(5, "gpu"), 5, "GPU tour 5 : 5")
	r.equal(CombatState.base_income_for_turn(6, "gpu"), 6, "GPU tour 6 : 6")
	r.equal(CombatState.base_income_for_turn(9, "gpu"), CombatState.GPU_CAP, "GPU plafonné à 6")
	r.equal(CombatState.base_income_for_turn(3, "npu"), 0, "plus de revenu NPU")
	r.equal(CombatState.base_income_for_turn(3, "cpu"), 0, "plus de revenu CPU")

	var ramp := _profile_combat("")
	var expected := [2, 3, 4, 5, 6, 6]
	for i in range(6):
		ramp.start_player_turn()
		r.equal(ramp.current_income("gpu"), expected[i], "progression GPU tour %d" % (i + 2))
	r.equal(ramp.next_income("gpu"), 6, "le revenu plafonne à 6")

	r.suite("Cartes lourdes payées en GPU")
	var heavy := _profile_combat("")
	heavy.hand.clear()
	var automate_card := CardInstance.create("gofai_model_automate_11b")
	heavy.hand.append(automate_card)
	heavy.resources = { "gpu": 3 }
	r.check(heavy.can_play(automate_card), "gofai_model_automate_11b (3 GPU) est jouable")
	heavy.resources = { "gpu": 2 }
	r.check(not heavy.can_play(automate_card), "gofai_model_automate_11b n'est pas jouable avec 2 GPU")

	var condenseur := _profile_combat("")
	condenseur.hand.clear()
	var condenseur_card := CardInstance.create("latent_model_compresseur_28b")
	condenseur.hand.append(condenseur_card)
	condenseur.resources = { "gpu": 4 }
	r.check(condenseur.can_play(condenseur_card), "latent_model_compresseur_28b (4 GPU) est jouable")

	var titan := _profile_combat("")
	titan.hand.clear()
	var titan_card := CardInstance.create("dense_model_orion_405b")
	titan.hand.append(titan_card)
	titan.resources = { "gpu": 6 }
	r.check(titan.can_play(titan_card), "dense_model_orion_405b (6 GPU) est jouable via la batterie")

	var no_other_cost := []
	for card in CardDB.all_cards():
		if str(card.get("family", "")) == "enemy" or str(card.get("type", "")) == "token":
			continue
		if str(card.get("cost", {}).get("resource", "gpu")) != "gpu":
			no_other_cost.append(str(card.get("id", "?")))
	r.equal(no_other_cost, [], "toutes les cartes jouables coûtent du GPU")

	var bad_resource_effects := []
	for card in CardDB.all_cards():
		_collect_bad_resources(card.get("effects", []), bad_resource_effects, str(card.get("id", "?")))
	r.equal(bad_resource_effects, [], "aucun effet ne donne du NPU/CPU")

	r.suite("GOFAI : reset de progression")
	var gofai := _profile_combat("gofai")
	gofai.hand.clear()
	gofai.hand.append(CardInstance.create("gofai_tactic_plan"))
	gofai.resources = { "gpu": 5 }
	r.equal(gofai.current_income("gpu"), 1, "GOFAI commence aussi à 1 GPU")
	r.check(gofai.play_card(gofai.hand[0]), "la carte GOFAI se joue")
	r.check(gofai.gofai_reset_pending, "le reset GOFAI est armé")
	r.equal(gofai.next_income("gpu"), 4, "le prochain tour est plafonné à 4 GPU")
	gofai.start_player_turn()
	r.equal(gofai.current_income("gpu"), 4, "le plancher GOFAI s'applique au tour suivant")
	r.check(not gofai.gofai_reset_pending, "le reset est consommé")
	r.equal(gofai.next_income("gpu"), 5, "la progression repart à 5")
	gofai.start_player_turn()
	r.equal(gofai.current_income("gpu"), 5, "puis 5 GPU au tour d'après")

	r.suite("Aucune production de Modèle")
	var no_produce := true
	for card in CardDB.all_cards():
		if card.has("produce"):
			no_produce = false
	r.check(no_produce, "aucune carte ne déclare de production")
	var producer := ModelInstance.create(CardInstance.create("dense_model_vela_7b"), 1)
	r.check(not producer.has_method("production"), "un Modèle n'a plus de production")
	var table_income := _make_combat(_dummy_enemy())
	table_income.board.append(producer)
	table_income.resources = { "gpu": 1 }
	table_income.start_player_turn()
	r.equal(int(table_income.resources["gpu"]), 3, "seul le revenu progressif compte, même avec un Modèle en jeu")

	r.suite("Attaque")
	var guard := _make_combat(_dummy_enemy())
	var model = ModelInstance.create(CardInstance.create("dense_model_marteau_7b"), 1)
	guard.board.append(model)
	model.can_attack = true
	var hp_before: int = int(guard.enemy["hp"])
	r.check(guard.attack_with(model, "operator"), "le Modèle attaque l'opérateur")
	r.equal(int(guard.enemy["hp"]), hp_before - model.attack, "dégâts égaux à l'ATQ")
	r.check(not guard.attack_with(model, "operator"), "une seule attaque par tour")

	r.suite("Combat de Modèles")
	var duel := _make_combat(_dummy_enemy())
	var attacker = ModelInstance.create(CardInstance.create("dense_model_marteau_7b"), 1)
	attacker.can_attack = true
	duel.board.append(attacker)
	var defender = ModelInstance.create(CardInstance.create("latent_model_lueur_4b"), 1, "enemy")
	duel.enemy_board.append(defender)
	var defender_hp: int = defender.health
	var attacker_hp: int = attacker.health
	duel.attack_with(attacker, "model", 0)
	r.equal(defender.health, defender_hp - attacker.attack, "le défenseur subit l'ATQ")
	r.equal(attacker.health, attacker_hp - defender.attack, "l'attaquant riposte")

	r.suite("Destruction")
	var wipe := _make_combat(_dummy_enemy())
	var fragile = ModelInstance.create(CardInstance.create("latent_model_lueur_4b"), 1)
	wipe.board.append(fragile)
	wipe.damage_model(fragile, 99)
	r.equal(wipe.board.size(), 0, "un Modèle à 0 VIE est retiré")

	r.suite("Amélioration")
	var buff := _make_combat(_dummy_enemy())
	var host = ModelInstance.create(CardInstance.create("latent_model_lueur_4b"), 1)
	buff.board.append(host)
	var upgrade := CardInstance.create("gofai_upgrade_fine_tuning_d_archive")
	buff.hand.append(upgrade)
	buff.resources = { "gpu": 5 }
	var attack_before: int = host.attack
	var health_before: int = host.health
	r.check(buff.play_card(upgrade, host), "l'Amélioration se joue")
	r.equal(host.attack, attack_before + 2, "+2 ATQ")
	r.equal(host.health, health_before + 0, "+0 VIE")

	r.suite("Tactique et ciblage")
	var tactic := _make_combat(_dummy_enemy())
	var target = ModelInstance.create(CardInstance.create("dense_model_aurore_1_24b"), 1, "enemy")
	tactic.enemy_board.append(target)
	var req := CardInstance.create("dense_tactic_requete")
	tactic.hand.append(req)
	tactic.resources = { "gpu": 3 }
	var target_hp: int = target.health
	tactic.play_card(req, target)
	r.equal(target.health, target_hp - 3, "Requête inflige 3 dégâts au Modèle ciblé")

	var req_operator := CardInstance.create("dense_tactic_requete")
	tactic.hand.append(req_operator)
	var enemy_hp_before := int(tactic.enemy["hp"])
	tactic.play_card(req_operator, &"enemy_operator")
	r.equal(int(tactic.enemy["hp"]), enemy_hp_before - 3, "Requête peut viser l'adversaire")
	r.equal(tactic.target_scope_for(CardInstance.create("dense_tactic_requete")), "enemy_model_or_operator", "Requête demande une cible Modèle ou adversaire")
	r.equal(tactic.target_scope_for(CardInstance.create("dense_tactic_rafale")), "", "Rafale est un dégât direct sans cible")
	r.equal(tactic.target_scope_for(CardInstance.create("moe_tactic_surcharge")), "friendly_model", "Surcharge demande un Modèle allié")
	r.equal(tactic.target_scope_for(CardInstance.create("dense_tactic_impact")), "enemy_model", "Impact demande un Modèle ennemi")
	r.equal(tactic.target_scope_for(CardInstance.create("latent_tactic_purge")), "enemy_model", "Purge demande un Modèle ennemi")

	var buff_combat := _profile_combat("")
	buff_combat.resources = { "gpu": 9 }
	var friendly = ModelInstance.create(CardInstance.create("latent_model_lueur_4b"), 1, "player")
	buff_combat.board.append(friendly)
	var moe_tactic_surcharge := CardInstance.create("moe_tactic_surcharge")
	buff_combat.hand.append(moe_tactic_surcharge)
	var surcharge_before: int = int(friendly.attack)
	buff_combat.play_card(moe_tactic_surcharge, friendly)
	r.equal(int(friendly.attack), surcharge_before + 2, "Surcharge renforce le Modèle allié choisi")

	r.suite("Tour ennemi")
	var enemy_turn := _make_combat(_hitter_enemy(4))
	enemy_turn.player_hp = 30
	enemy_turn.end_player_turn()
	r.equal(enemy_turn.player_hp, 26, "l'intention ennemie blesse l'auditeur")

	var summoner := _make_combat({
		"id": "test_summoner", "name": "Invokeur", "hp": 30,
		"flow": 2, "flow_cap": 2,
		"actions": [{ "name": "Appel", "kind": "summon", "cost": 2, "text": "Invoque.", "effects": [{ "op": "summon", "card": "enemy_drone" }] }],
	})
	var player_models_before := summoner.board.size()
	summoner.end_player_turn()
	r.equal(summoner.enemy_board.size(), 1, "l'invocation ennemie arrive sur la table ennemie")
	r.equal(summoner.board.size(), player_models_before, "l'invocation ennemie ne va pas chez l'auditeur")

	var shielder := _make_combat({
		"id": "test_shielder", "name": "Bouclier", "hp": 30,
		"flow": 2, "flow_cap": 2,
		"actions": [{ "name": "Filtre", "kind": "defend", "cost": 2, "text": "Bouclier.", "effects": [{ "op": "shield", "amount": 3 }] }],
	})
	shielder.player_shield = 0
	shielder.end_player_turn()
	r.equal(shielder.player_shield, 0, "le bouclier ennemi ne protège pas l'auditeur")
	r.equal(int(shielder.enemy["shield"]), 3, "le bouclier ennemi protège l'opérateur")

	var sweeper := _make_combat({
		"id": "test_sweeper", "name": "Balayeur", "hp": 30,
		"flow": 2, "flow_cap": 2,
		"actions": [{ "name": "Onde", "kind": "attack", "cost": 2, "text": "Zone.", "effects": [{ "op": "damage_all", "amount": 2 }] }],
	})
	var ally = ModelInstance.create(CardInstance.create("latent_model_lueur_4b"), 1, "enemy")
	ally.health = 5
	ally.attack = 0
	sweeper.enemy_board.append(ally)
	var victim = ModelInstance.create(CardInstance.create("latent_model_lueur_4b"), 1)
	victim.health = 5
	victim.attack = 0
	sweeper.board.append(victim)
	sweeper.end_player_turn()
	r.equal(victim.health, 3, "les dégâts de zone ennemis touchent l'auditeur")
	r.equal(ally.health, 5, "les dégâts de zone ennemis épargnent la table ennemie")

	r.suite("Riposte et ciblage libre")
	var no_taunt := _make_combat(_dummy_enemy())
	var riposte_guard = ModelInstance.create(CardInstance.create("gofai_model_sentinelle_3b"), 1, "enemy")
	no_taunt.enemy_board.append(riposte_guard)
	var striker = ModelInstance.create(CardInstance.create("dense_model_marteau_7b"), 1)
	striker.can_attack = true
	no_taunt.board.append(striker)
	r.check(no_taunt.attack_with(striker, "operator"), "aucun Modèle ne force plus le ciblage de l'opérateur")

	var riposte_exchange := _make_combat(_dummy_enemy())
	var riposte_defender = ModelInstance.create(CardInstance.create("gofai_model_sentinelle_3b"), 1, "enemy")
	riposte_exchange.enemy_board.append(riposte_defender)
	var heavy_attacker = ModelInstance.create(CardInstance.create("dense_model_rempart_65b"), 1)
	heavy_attacker.can_attack = true
	riposte_exchange.board.append(heavy_attacker)
	var heavy_hp: int = heavy_attacker.health
	var defender_atk: int = riposte_defender.attack
	riposte_exchange.attack_with(heavy_attacker, "model", 0)
	r.equal(heavy_attacker.health, heavy_hp - defender_atk - CombatState.RIPOSTE_DAMAGE, "Riposte 2 ajoute 2 dégâts en retour")

	var enemy_riposte := _make_combat(_dummy_enemy())
	var player_riposte = ModelInstance.create(CardInstance.create("gofai_model_sentinelle_3b"), 1)
	enemy_riposte.board.append(player_riposte)
	var enemy_attacker = ModelInstance.create(CardInstance.create("dense_model_marteau_7b"), 1, "enemy")
	enemy_riposte.enemy_board.append(enemy_attacker)
	var enemy_hp: int = enemy_attacker.health
	enemy_riposte.end_player_turn()
	r.equal(enemy_attacker.health, enemy_hp - player_riposte.attack - CombatState.RIPOSTE_DAMAGE, "un Modèle adverse subit la Riposte du défenseur")
	r.equal(int(enemy_riposte.last_hit.get("riposte", 0)), CombatState.RIPOSTE_DAMAGE, "le dernier échange expose la Riposte au HUD")

	r.suite("Victoire et défaite")
	var win := _make_combat(_dummy_enemy())
	win.enemy["hp"] = 3
	win.damage_enemy_operator(5)
	r.check(win.ended, "le combat se termine")
	r.check(win.player_won, "victoire")
	var lose := _make_combat(_dummy_enemy())
	lose.damage_player(99)
	r.check(lose.ended, "la défaite termine le combat")
	r.check(not lose.player_won, "défaite")

	_archetype_tests(r)

	r.suite("Effets de sacrifice")
	var sacrifice := _make_combat(_dummy_enemy())
	var sacrifice_ally = ModelInstance.create(CardInstance.create("latent_model_lueur_4b"), 1)
	sacrifice.board.append(sacrifice_ally)
	EffectResolver.resolve([{ "op": "destroy", "target": "friendly_model" }], sacrifice_ally, sacrifice_ally, sacrifice)
	r.equal(sacrifice.board.size(), 0, "destroy peut cibler un Modèle allié")
	sacrifice.player_hp = 20
	EffectResolver.resolve([{ "op": "damage", "amount": 4, "target": "player" }], { "side": "player" }, null, sacrifice)
	r.equal(sacrifice.player_hp, 16, "damage peut cibler le joueur")
	sacrifice.resources = { "gpu": 1 }
	EffectResolver.resolve([{ "op": "resource", "resource": "gpu", "amount": 1 }], { "side": "player" }, null, sacrifice)
	r.equal(int(sacrifice.resources["gpu"]), 2, "resource peut donner du GPU")

	r.suite("Sacrifices : discard, max HP et GPU réel")
	var discard_test := _make_combat(_dummy_enemy())
	discard_test.hand = [CardInstance.create("dense_tactic_cache"), CardInstance.create("dense_tactic_cache"), CardInstance.create("dense_tactic_cache")]
	discard_test.discard_pile.clear()
	EffectResolver.resolve([{ "op": "discard", "amount": 2, "cost": true }], { "side": "player" }, null, discard_test)
	r.equal(discard_test.hand.size(), 1, "discard défausse N cartes")
	r.equal(discard_test.discard_pile.size(), 2, "les cartes défaussées vont à la défausse")

	var max_hp_test := _make_combat(_dummy_enemy())
	max_hp_test.player_max_hp = 30
	max_hp_test.player_hp = 30
	EffectResolver.resolve([{ "op": "max_hp", "amount": 6, "cost": true }], { "side": "player" }, null, max_hp_test)
	r.equal(max_hp_test.player_max_hp, 24, "max_hp réduit l'intégrité maximale")
	r.equal(max_hp_test.player_hp, 24, "les PV courants sont bornés au nouveau maximum")

	var gpu_cost := _make_combat(_dummy_enemy())
	gpu_cost.resources = { "gpu": 1 }
	gpu_cost.player_hp = 30
	gpu_cost.player_shield = 5
	EffectResolver.resolve([{ "op": "resource", "resource": "gpu", "amount": -2, "cost": true }], { "side": "player" }, null, gpu_cost)
	r.equal(int(gpu_cost.resources["gpu"]), 0, "le GPU disponible est payé")
	r.equal(gpu_cost.player_hp, 28, "1 GPU manquant = 2 dégâts directs")
	r.equal(gpu_cost.player_shield, 5, "la pénalité de GPU ignore le bouclier")

	var sacrifice_cards := [
		"dense_tactic_recyclage_a_chaud", "dense_tactic_fonte_du_chassis",
		"moe_tactic_quorum_force", "moe_tactic_expert_sacrifie",
		"latent_tactic_songe_amer", "latent_tactic_compression_fatale",
		"gofai_tactic_preuve_par_l_absurde", "gofai_tactic_purge_d_archive",
	]
	for card_id in sacrifice_cards:
		var sac_combat := _make_combat(_dummy_enemy())
		sac_combat.resources = { "gpu": 99 }
		sac_combat.hand = [CardInstance.create(card_id)]
		for _i in range(3):
			sac_combat.hand.append(CardInstance.create("dense_tactic_cache"))
		var sac_ally = ModelInstance.create(CardInstance.create("latent_model_lueur_4b"), 1)
		sac_combat.board.append(sac_ally)
		var sac_enemy = ModelInstance.create(CardInstance.create("latent_model_lueur_4b"), 1, "enemy")
		sac_combat.enemy_board.append(sac_enemy)
		r.check(sac_combat.play_card(sac_combat.hand[0], sac_enemy), "sacrifice jouable : %s" % card_id)


	r.suite("Épuisement du deck")
	var exhaust := _make_combat(_dummy_enemy())
	exhaust.player_hp = 30
	exhaust.player_max_hp = 30
	exhaust.draw_pile.clear()
	exhaust.hand.clear()
	exhaust.discard_pile.clear()
	exhaust.draw_cards(1)
	r.equal(exhaust.player_hp, 27, "deck épuisé : 10 % de 30 PV = 3 dégâts")
	r.equal(exhaust.exhaustions, 1, "une recompilation comptée")
	r.equal(exhaust.draw_pile.size(), 11, "le deck de combat est reconstruit dans la pioche")
	r.equal(exhaust.hand.size(), 1, "la carte piochée arrive en main")
	r.check(exhaust.log_lines.has("Deck épuisé : -3 PV. Recompilation."), "log d'épuisement clair")

	var no_double := _make_combat(_dummy_enemy())
	no_double.player_hp = 30
	no_double.player_max_hp = 30
	no_double.draw_pile.clear()
	no_double.hand.clear()
	no_double.discard_pile.clear()
	no_double.draw_cards(5)
	r.equal(no_double.player_hp, 27, "une seule peine par vidage, même en piochant plusieurs cartes")
	r.equal(no_double.exhaustions, 1, "pas de double épuisement")

	var recycled := _make_combat(_dummy_enemy())
	recycled.player_hp = 30
	recycled.player_max_hp = 30
	recycled.draw_pile.clear()
	recycled.hand.clear()
	recycled.discard_pile = [CardInstance.create("latent_model_lueur_4b")]
	recycled.draw_cards(1)
	r.equal(recycled.player_hp, 27, "recycler la défausse coûte aussi 10 %")
	r.equal(recycled.discard_pile.size(), 0, "la défausse est vidée dans la pioche")
	r.equal(recycled.hand.size(), 1, "la carte recyclée est piochée")

	var preserved := _make_combat(_dummy_enemy())
	preserved.player_hp = 30
	preserved.player_max_hp = 30
	preserved.draw_pile.clear()
	preserved.discard_pile.clear()
	preserved.hand = [CardInstance.create("dense_tactic_cache")]
	var kept_model = ModelInstance.create(CardInstance.create("latent_model_lueur_4b"), 1)
	preserved.board.append(kept_model)
	preserved.draw_cards(1)
	r.equal(preserved.hand.size(), 2, "la main existante est conservée")
	r.equal(preserved.board.size(), 1, "la table est conservée")
	r.equal(preserved.exhaustion_damage(), 3, "les dégâts d'épuisement sont exposés au HUD")

	var odd_hp := _make_combat(_dummy_enemy())
	odd_hp.player_hp = 25
	odd_hp.player_max_hp = 25
	odd_hp.player_shield = 5
	odd_hp.draw_pile.clear()
	odd_hp.hand.clear()
	odd_hp.discard_pile.clear()
	odd_hp.draw_cards(1)
	r.equal(odd_hp.player_hp, 22, "10 % de 25 PV arrondi au supérieur = 3")
	r.equal(odd_hp.player_shield, 5, "l'épuisement ignore le bouclier")

	var safe_draw := _make_combat(_dummy_enemy())
	safe_draw.player_hp = 30
	safe_draw.player_max_hp = 30
	safe_draw.draw_cards(1)
	r.equal(safe_draw.player_hp, 30, "aucun dégât tant que la pioche n'est pas vide")

static func _profile_combat(family: String) -> CombatState:
	var combat := CombatState.new()
	combat.setup(_starter_deck(), _dummy_enemy(), 30, 30, 1234, { "family": family })
	return combat

static func _archetype_tests(r: TestReporter) -> void:
	r.suite("Mécaniques d'archétype")
	var dense := _profile_combat("dense")
	dense.resources = { "gpu": 9 }
	var dense_card := CardInstance.create("latent_model_lueur_4b")
	dense.hand.append(dense_card)
	var base_hp: int = int(CardDB.get_card("latent_model_lueur_4b").get("health", 0))
	dense.play_card(dense_card)
	r.equal(dense.board[dense.board.size() - 1].max_health, base_hp + 1, "Dense : Surparamétrage donne +1 PV")
	r.equal(dense.last_archetype, "Surparamétrage · +1 PV", "Dense : le HUD reçoit le déclenchement")
	r.equal(dense.gpu_cap(), CombatState.DENSE_GPU_CAP, "Dense : batterie à 7")

	var moe := _profile_combat("moe")
	moe.resources = { "gpu": 6 }
	moe.hand.clear()
	moe.hand.append(CardInstance.create("latent_model_lueur_4b"))
	moe.hand.append(CardInstance.create("latent_model_lueur_4b"))
	var moe_gpu: int = int(moe.resources["gpu"])
	moe.play_card(moe.hand[0])
	r.equal(int(moe.resources["gpu"]), moe_gpu, "MoE : le premier Modèle rembourse son GPU")
	r.equal(moe.hand.size(), 2, "MoE : le premier Modèle pioche 1")
	r.equal(moe.last_archetype, "Routage · pioche 1, +1 GPU", "MoE : le HUD reçoit le déclenchement")
	moe.play_card(moe.hand[0])
	r.equal(int(moe.resources["gpu"]), moe_gpu - 1, "MoE : le deuxième Modèle est payé normalement")

	var latent := CombatState.new()
	latent.setup(_starter_deck(), _hitter_enemy(2), 30, 30, 1234, { "family": "latent" })
	latent.resources = { "gpu": 3 }
	latent.player_shield = 0
	latent.apply_end_of_turn_passives()
	r.equal(latent.player_shield, 3, "Latent : le GPU non dépensé devient bouclier")
	r.equal(int(latent.resources["gpu"]), 0, "Latent : le GPU converti ne reste pas en batterie")
	r.equal(latent.last_archetype, "Cache latent · +3 bouclier", "Latent : le HUD reçoit le déclenchement")
	latent.enemy_begin()
	latent.enemy_card_next()
	r.equal(latent.player_hp, 30, "Latent : le bouclier absorbe l'action ennemie")

	var gofai := _profile_combat("gofai")
	gofai.resources = { "gpu": 9 }
	gofai.hand.clear()
	gofai.hand.append(CardInstance.create("gofai_model_arbre_pi_13b"))
	var gofai_before := gofai.draw_pile.size()
	gofai.play_card(gofai.hand[0])
	r.equal(gofai.draw_pile.size(), gofai_before - 1, "GOFAI : la première carte GOFAI pioche 1")
	r.check(gofai.gofai_reset_pending, "GOFAI : le reset de progression est armé")
	r.equal(gofai.last_archetype, "Arbre de décision · pioche 1 · progression ramenée à 4", "GOFAI : le HUD reçoit le déclenchement")

	gofai.hand.append(CardInstance.create("gofai_model_arbre_pi_13b"))
	var after_first := gofai.draw_pile.size()
	gofai.play_card(gofai.hand[0])
	r.equal(gofai.draw_pile.size(), after_first, "GOFAI : une seule pioche par tour")
	r.check(gofai.gofai_reset_pending, "GOFAI : le reset ne se cumule pas")

	r.equal(CombatState.family_short("moe"), "Routage", "libellé court d'archétype")
	var plain := _profile_combat("")
	r.equal(plain.hand.size(), CombatState.START_HAND + 1, "sans archétype, pioche normale")

static func _collect_bad_resources(effects: Variant, out: Array, card_id: String) -> void:
	if effects is Array:
		for effect in effects:
			_collect_bad_resources(effect, out, card_id)
	elif effects is Dictionary:
		if str(effects.get("op", "")) == "resource" and str(effects.get("resource", "gpu")) != "gpu":
			out.append(card_id)
		for key in ["then", "else", "effects"]:
			_collect_bad_resources(effects.get(key, []), out, card_id)

static func _find_hand(combat: CombatState, card_id: String):
	for inst in combat.hand:
		if inst.card_id == card_id:
			return inst
	return null
