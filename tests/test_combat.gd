extends RefCounted

## Combat rules tests for the board system.

static func _dummy_enemy() -> Dictionary:
	return {
		"id": "test_dummy", "name": "Mannequin", "hp": 40, "act": 1, "tier": "normal",
		"actions": [
			{ "name": "Attente", "kind": "buff", "text": "Rien.", "effects": [] },
			{ "name": "Attente", "kind": "buff", "text": "Rien.", "effects": [] },
		],
	}

static func _hitter_enemy(damage: int = 4) -> Dictionary:
	return {
		"id": "test_hitter", "name": "Frappeur", "hp": 30, "act": 1, "tier": "normal",
		"actions": [
			{ "name": "Frappe", "kind": "attack", "text": "Dégâts.", "effects": [{ "op": "damage", "amount": damage, "target": "player" }] },
		],
	}

static func _starter_deck() -> Array:
	return ["sonde", "sonde", "serveur", "requete", "cache", "sentinelle", "fine_tuning", "analyse", "rafale", "recrutement", "purge", "automate"]

static func _make_combat(enemy_data: Dictionary, seed_value: int = 1234) -> CombatState:
	var combat := CombatState.new()
	combat.setup(_starter_deck(), enemy_data, 30, 30, seed_value)
	return combat

static func run(r: TestReporter) -> void:
	CardDB.load_file("res://data/cards.json")
	r.suite("Base de cartes")
	r.equal(CardDB.errors(), [], "toutes les cartes sont valides")
	r.check(CardDB.count() >= 40, "au moins 40 cartes")
	r.check(CardDB.has_card("dense_frontier"), "Le Frontière existe")
	r.check(CardDB.has_card("requete"), "Requête existe")

	r.suite("Combat : démarrage")
	var c := _make_combat(_dummy_enemy())
	r.equal(c.turn, 1, "tour 1")
	r.equal(c.hand.size(), 5, "main de départ : 4 + 1 pioche")
	r.equal(int(c.resources["gpu"]), 3, "3 GPU de base")
	r.equal(int(c.resources["npu"]), 1, "1 NPU de base")
	r.equal(int(c.resources["cpu"]), 1, "1 CPU de base")
	r.check(CardDB.get_card("sonde").get("cost", {}).get("resource", "") == "gpu", "la Sonde coûte du GPU")
	r.equal(c.board.size(), 0, "table vide")

	r.suite("Jouer un Modèle")
	var sonde = _find_hand(c, "sonde")
	r.not_null(sonde, "une Sonde est en main")
	if sonde != null:
		r.check(c.play_card(sonde), "la Sonde est jouable")
		r.equal(c.board.size(), 1, "elle occupe la table")
		r.equal(int(c.resources["gpu"]), 2, "son coût GPU est payé")

	r.suite("Revenu progressif et batterie GPU")
	var income := _make_combat(_dummy_enemy())
	var before := int(income.resources["gpu"])
	income.end_player_turn()
	r.equal(income.turn, 2, "tour 2")
	r.equal(int(income.resources["gpu"]), before + 3, "le GPU non dépensé est reporté, +3 au tour 2")
	r.equal(int(income.resources["npu"]), 2, "le NPU monte à 2 au tour 2")
	r.equal(int(income.resources["cpu"]), 2, "le CPU monte à 2 au tour 2")

	var battery := _make_combat(_dummy_enemy())
	battery.resources = { "cpu": 4, "gpu": 5, "npu": 3 }
	battery.start_player_turn()
	r.equal(int(battery.resources["gpu"]), CombatState.GPU_CAP, "la batterie est plafonnée à 6")
	r.equal(int(battery.resources["npu"]), 2, "le NPU ne se reporte pas")
	r.equal(int(battery.resources["cpu"]), 2, "le CPU ne se reporte pas")

	battery.resources["gpu"] = CombatState.GPU_CAP
	battery.start_player_turn()
	r.equal(int(battery.resources["gpu"]), CombatState.GPU_CAP, "un GPU plein ne dépasse jamais 6")

	var empty_battery := _make_combat(_dummy_enemy())
	empty_battery.resources = { "cpu": 0, "gpu": 0, "npu": 1 }
	empty_battery.start_player_turn()
	r.equal(int(empty_battery.resources["gpu"]), CombatState.BASE_GPU, "une batterie vide repart à 3 GPU")

	r.suite("Courbe de revenu")
	r.equal(CombatState.base_income_for_turn(1, "cpu"), 1, "CPU tour 1 : 1")
	r.equal(CombatState.base_income_for_turn(2, "cpu"), 2, "CPU tour 2 : 2")
	r.equal(CombatState.base_income_for_turn(3, "cpu"), 3, "CPU tour 3 : 3")
	r.equal(CombatState.base_income_for_turn(9, "cpu"), CombatState.CPU_CAP, "CPU plafonné à 3")
	r.equal(CombatState.base_income_for_turn(1, "npu"), 1, "NPU tour 1 : 1")
	r.equal(CombatState.base_income_for_turn(2, "npu"), 2, "NPU tour 2 : 2")
	r.equal(CombatState.base_income_for_turn(3, "npu"), 3, "NPU tour 3 : 3")
	r.equal(CombatState.base_income_for_turn(9, "npu"), CombatState.NPU_CAP, "NPU plafonné à 3")
	r.equal(CombatState.base_income_for_turn(1, "gpu"), 3, "GPU tour 1 : 3")
	r.equal(CombatState.base_income_for_turn(3, "gpu"), 3, "GPU tour 3 : 3")
	r.equal(CombatState.base_income_for_turn(4, "gpu"), 4, "GPU tour 4 : 4")
	r.equal(CombatState.base_income_for_turn(7, "gpu"), 5, "GPU tour 7 : 5")
	r.equal(CombatState.base_income_for_turn(12, "gpu"), 5, "GPU ne monte plus après le tour 7")

	var gofai_curve := _profile_combat("gofai", { "cpu": 1 })
	r.equal(gofai_curve.current_income("cpu"), 2, "GOFAI : 1 + 1 CPU au tour 1")
	gofai_curve.start_player_turn()
	r.equal(gofai_curve.current_income("cpu"), 3, "GOFAI : 2 + 1 CPU au tour 2")
	gofai_curve.start_player_turn()
	r.equal(gofai_curve.current_income("cpu"), 4, "GOFAI : 3 + 1 CPU au tour 3")

	var moe_curve := _profile_combat("moe", { "npu": 1 })
	moe_curve.start_player_turn()
	r.equal(moe_curve.current_income("npu"), 3, "MoE : 2 + 1 NPU au tour 2")
	moe_curve.start_player_turn()
	r.equal(moe_curve.current_income("npu"), 4, "MoE : 3 + 1 NPU au tour 3")

	for i in range(12):
		moe_curve.start_player_turn()
	r.equal(moe_curve.current_income("npu"), 4, "le bonus NPU plafonne à 4")
	r.equal(moe_curve.current_income("cpu"), 3, "le CPU de base plafonne à 3")
	r.equal(moe_curve.current_income("gpu"), 5, "le revenu GPU plafonne à 5")

	r.suite("Cartes 3 CPU et 3 NPU jouables")
	var plain_cpu := _profile_combat("")
	plain_cpu.hand.clear()
	var automate_card := CardInstance.create("g_automate")
	plain_cpu.hand.append(automate_card)
	plain_cpu.start_player_turn()
	r.equal(int(plain_cpu.resources["cpu"]), 2, "hors GOFAI, 2 CPU au tour 2")
	r.check(not plain_cpu.can_play(automate_card), "g_automate (3 CPU) n'est pas jouable au tour 2 hors GOFAI")
	plain_cpu.start_player_turn()
	r.equal(int(plain_cpu.resources["cpu"]), 3, "hors GOFAI, 3 CPU au tour 3")
	r.check(plain_cpu.can_play(automate_card), "g_automate (3 CPU) est jouable au tour 3")

	var gofai_cpu := _profile_combat("gofai", { "cpu": 1 })
	gofai_cpu.hand.clear()
	var gofai_automate := CardInstance.create("g_automate")
	gofai_cpu.hand.append(gofai_automate)
	gofai_cpu.start_player_turn()
	r.equal(int(gofai_cpu.resources["cpu"]), 3, "GOFAI a 3 CPU dès le tour 2")
	r.check(gofai_cpu.can_play(gofai_automate), "g_automate (3 CPU) est jouable au tour 2 en GOFAI")

	var plain_npu := _profile_combat("")
	plain_npu.hand.clear()
	var espace_card := CardInstance.create("l_espace")
	plain_npu.hand.append(espace_card)
	plain_npu.start_player_turn()
	r.equal(int(plain_npu.resources["npu"]), 2, "hors MoE/Latent, 2 NPU au tour 2")
	plain_npu.resources["cpu"] = 0
	r.check(not plain_npu.can_play(espace_card), "l_espace (3 NPU) n'est pas jouable au tour 2 hors MoE/Latent sans joker")
	plain_npu.start_player_turn()
	r.equal(int(plain_npu.resources["npu"]), 3, "hors MoE/Latent, 3 NPU au tour 3")
	plain_npu.resources["cpu"] = 0
	r.check(plain_npu.can_play(espace_card), "l_espace (3 NPU) est jouable au tour 3")

	var moe_npu := _profile_combat("moe", { "npu": 1 })
	moe_npu.hand.clear()
	var latent_card := CardInstance.create("latent_generatif")
	moe_npu.hand.append(latent_card)
	moe_npu.start_player_turn()
	r.equal(int(moe_npu.resources["npu"]), 3, "MoE a 3 NPU dès le tour 2")
	r.check(moe_npu.can_play(latent_card), "latent_generatif (3 NPU) est jouable au tour 2 en MoE")

	var latent_npu := _profile_combat("latent", { "npu": 1 })
	latent_npu.hand.clear()
	var reve_card := CardInstance.create("l_reve_lucide")
	latent_npu.hand.append(reve_card)
	latent_npu.start_player_turn()
	r.equal(int(latent_npu.resources["npu"]), 3, "Latent a 3 NPU dès le tour 2")
	r.check(latent_npu.can_play(reve_card), "l_reve_lucide (3 NPU) est jouable au tour 2 en Latent")

	var condenseur := _profile_combat("")
	condenseur.hand.clear()
	var condenseur_card := CardInstance.create("l_condenseur")
	condenseur.hand.append(condenseur_card)
	condenseur.start_player_turn()
	r.equal(int(condenseur.resources["npu"]), 2, "hors bonus, 2 NPU au tour 2")
	r.equal(int(condenseur.resources["cpu"]), 2, "le CPU joker est disponible")
	r.check(condenseur.can_play(condenseur_card), "l_condenseur (4 NPU) est jouable au tour 2 via le joker CPU")

	var gpu_battery := _profile_combat("")
	gpu_battery.hand.clear()
	var titan_card := CardInstance.create("d_titan")
	gpu_battery.hand.append(titan_card)
	gpu_battery.resources["gpu"] = CombatState.BASE_GPU
	gpu_battery.end_player_turn()
	r.equal(int(gpu_battery.resources["gpu"]), 6, "la batterie conserve 3 GPU et en ajoute 3 au tour 2")
	r.check(gpu_battery.can_play(titan_card), "d_titan (6 GPU) reste jouable via la batterie")

	r.suite("CPU joker 1:1")
	var joker := _make_combat(_dummy_enemy())
	joker.hand.clear()
	var joker_model := CardInstance.create("sonde")
	joker.hand.append(joker_model)
	joker.resources = { "cpu": 2, "gpu": 0, "npu": 0 }
	r.check(joker.can_play(joker_model), "le CPU peut payer une carte GPU")
	joker.play_card(joker_model)
	r.equal(int(joker.resources["cpu"]), 1, "1 CPU paie 1 GPU")
	var joker_npu := _make_combat(_dummy_enemy())
	joker_npu.hand.clear()
	var npu_model := CardInstance.create("m_expert_memoire")
	joker_npu.hand.append(npu_model)
	joker_npu.resources = { "cpu": 1, "gpu": 0, "npu": 0 }
	r.check(joker_npu.can_play(npu_model), "le CPU peut payer une carte NPU")
	joker_npu.play_card(npu_model)
	r.equal(int(joker_npu.resources["cpu"]), 0, "1 CPU paie 1 NPU")

	r.suite("Aucune production de Modèle")
	var no_produce := true
	for card in CardDB.all_cards():
		if card.has("produce"):
			no_produce = false
	r.check(no_produce, "aucune carte ne déclare de production")
	var producer := ModelInstance.create(CardInstance.create("serveur"), 1)
	r.check(not producer.has_method("production"), "un Modèle n'a plus de production")
	var table_income := _make_combat(_dummy_enemy())
	table_income.board.append(producer)
	table_income.resources = { "cpu": 0, "gpu": 1, "npu": 0 }
	table_income.start_player_turn()
	r.equal(int(table_income.resources["gpu"]), 4, "seul le revenu progressif compte, même avec un Modèle en jeu")
	r.equal(int(table_income.resources["npu"]), 2, "le Modèle ne produit pas de NPU")
	r.equal(int(table_income.resources["cpu"]), 2, "le Modèle ne produit pas de CPU")

	r.suite("Attaque")
	var guard := _make_combat(_dummy_enemy())
	var model = ModelInstance.create(CardInstance.create("dense_marteau"), 1)
	guard.board.append(model)
	model.can_attack = true
	var hp_before: int = int(guard.enemy["hp"])
	r.check(guard.attack_with(model, "operator"), "le Modèle attaque l'opérateur")
	r.equal(int(guard.enemy["hp"]), hp_before - model.attack, "dégâts égaux à l'ATQ")
	r.check(not guard.attack_with(model, "operator"), "une seule attaque par tour")

	r.suite("Combat de Modèles")
	var duel := _make_combat(_dummy_enemy())
	var attacker = ModelInstance.create(CardInstance.create("dense_marteau"), 1)
	attacker.can_attack = true
	duel.board.append(attacker)
	var defender = ModelInstance.create(CardInstance.create("sentinelle"), 1, "enemy")
	duel.enemy_board.append(defender)
	var defender_hp: int = defender.health
	var attacker_hp: int = attacker.health
	duel.attack_with(attacker, "model", 0)
	r.equal(defender.health, defender_hp - attacker.attack, "le défenseur subit l'ATQ")
	r.equal(attacker.health, attacker_hp - defender.attack, "l'attaquant riposte")

	r.suite("Destruction")
	var wipe := _make_combat(_dummy_enemy())
	var fragile = ModelInstance.create(CardInstance.create("sonde"), 1)
	wipe.board.append(fragile)
	wipe.damage_model(fragile, 99)
	r.equal(wipe.board.size(), 0, "un Modèle à 0 VIE est retiré")

	r.suite("Amélioration")
	var buff := _make_combat(_dummy_enemy())
	var host = ModelInstance.create(CardInstance.create("gofai_symbolique"), 1)
	buff.board.append(host)
	var upgrade := CardInstance.create("fine_tuning")
	buff.hand.append(upgrade)
	buff.resources = { "cpu": 5, "gpu": 0, "npu": 0 }
	var attack_before: int = host.attack
	var health_before: int = host.health
	r.check(buff.play_card(upgrade, host), "l'Amélioration se joue")
	r.equal(host.attack, attack_before + 2, "+2 ATQ")
	r.equal(host.health, health_before + 1, "+1 VIE")

	r.suite("Tactique et ciblage")
	var tactic := _make_combat(_dummy_enemy())
	var target = ModelInstance.create(CardInstance.create("automate"), 1, "enemy")
	tactic.enemy_board.append(target)
	var req := CardInstance.create("requete")
	tactic.hand.append(req)
	tactic.resources = { "cpu": 3, "gpu": 0, "npu": 0 }
	var target_hp: int = target.health
	tactic.play_card(req, target)
	r.equal(target.health, target_hp - 3, "Requête inflige 3 dégâts au Modèle ciblé")

	var req_operator := CardInstance.create("requete")
	tactic.hand.append(req_operator)
	var enemy_hp_before := int(tactic.enemy["hp"])
	tactic.play_card(req_operator, &"enemy_operator")
	r.equal(int(tactic.enemy["hp"]), enemy_hp_before - 3, "Requête peut viser l'adversaire")
	r.equal(tactic.target_scope_for(CardInstance.create("requete")), "enemy_model_or_operator", "Requête demande une cible Modèle ou adversaire")
	r.equal(tactic.target_scope_for(CardInstance.create("rafale")), "", "Rafale est un dégât direct sans cible")
	r.equal(tactic.target_scope_for(CardInstance.create("surcharge")), "friendly_model", "Surcharge demande un Modèle allié")
	r.equal(tactic.target_scope_for(CardInstance.create("d_impact")), "enemy_model", "Impact demande un Modèle ennemi")
	r.equal(tactic.target_scope_for(CardInstance.create("purge")), "enemy_model", "Purge demande un Modèle ennemi")

	var buff_combat := _profile_combat("")
	buff_combat.resources = { "cpu": 9, "gpu": 9, "npu": 9 }
	var friendly = ModelInstance.create(CardInstance.create("sonde"), 1, "player")
	buff_combat.board.append(friendly)
	var surcharge := CardInstance.create("surcharge")
	buff_combat.hand.append(surcharge)
	var surcharge_before: int = int(friendly.attack)
	buff_combat.play_card(surcharge, friendly)
	r.equal(int(friendly.attack), surcharge_before + 3, "Surcharge renforce le Modèle allié choisi")

	r.suite("Tour ennemi")
	var enemy_turn := _make_combat(_hitter_enemy(4))
	enemy_turn.player_hp = 30
	enemy_turn.end_player_turn()
	r.equal(enemy_turn.player_hp, 26, "l'intention ennemie blesse l'auditeur")

	var summoner := _make_combat({
		"id": "test_summoner", "name": "Invokeur", "hp": 30,
		"actions": [{ "name": "Appel", "kind": "summon", "text": "Invoque.", "effects": [{ "op": "summon", "card": "enemy_drone" }] }],
	})
	var player_models_before := summoner.board.size()
	summoner.end_player_turn()
	r.equal(summoner.enemy_board.size(), 1, "l'invocation ennemie arrive sur la table ennemie")
	r.equal(summoner.board.size(), player_models_before, "l'invocation ennemie ne va pas chez l'auditeur")

	var shielder := _make_combat({
		"id": "test_shielder", "name": "Bouclier", "hp": 30,
		"actions": [{ "name": "Garde", "kind": "defend", "text": "Bouclier.", "effects": [{ "op": "shield", "amount": 3 }] }],
	})
	shielder.player_shield = 0
	shielder.end_player_turn()
	r.equal(shielder.player_shield, 0, "le bouclier ennemi ne protège pas l'auditeur")
	r.equal(int(shielder.enemy["shield"]), 3, "le bouclier ennemi protège l'opérateur")

	var sweeper := _make_combat({
		"id": "test_sweeper", "name": "Balayeur", "hp": 30,
		"actions": [{ "name": "Onde", "kind": "attack", "text": "Zone.", "effects": [{ "op": "damage_all", "amount": 2 }] }],
	})
	var ally = ModelInstance.create(CardInstance.create("sonde"), 1, "enemy")
	ally.health = 5
	ally.attack = 0
	sweeper.enemy_board.append(ally)
	var victim = ModelInstance.create(CardInstance.create("sonde"), 1)
	victim.health = 5
	victim.attack = 0
	sweeper.board.append(victim)
	sweeper.end_player_turn()
	r.equal(victim.health, 3, "les dégâts de zone ennemis touchent l'auditeur")
	r.equal(ally.health, 5, "les dégâts de zone ennemis épargnent la table ennemie")

	r.suite("Garde")
	var guard_test := _make_combat(_dummy_enemy())
	var guard_model = ModelInstance.create(CardInstance.create("sentinelle"), 1, "enemy")
	guard_test.enemy_board.append(guard_model)
	var striker = ModelInstance.create(CardInstance.create("dense_marteau"), 1)
	striker.can_attack = true
	guard_test.board.append(striker)
	r.check(not guard_test.attack_with(striker, "operator"), "on ne peut pas frapper l'opérateur avec un Garde en face")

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

	r.suite("Fatigue")
	var fatigue := _make_combat(_dummy_enemy())
	fatigue.draw_pile.clear()
	fatigue.hand.clear()
	fatigue.draw_cards(1)
	r.equal(fatigue.player_hp, 29, "piocher à vide inflige 1 dégât")

static func _profile_combat(family: String, income: Dictionary = {}) -> CombatState:
	var combat := CombatState.new()
	combat.setup(_starter_deck(), _dummy_enemy(), 30, 30, 1234, { "family": family, "income": income })
	return combat

static func _archetype_tests(r: TestReporter) -> void:
	r.suite("Mécaniques d'archétype")
	var dense := _profile_combat("dense")
	dense.resources = { "cpu": 9, "gpu": 9, "npu": 9 }
	var dense_card := CardInstance.create("sonde")
	dense.hand.append(dense_card)
	var base_hp: int = int(CardDB.get_card("sonde").get("health", 0))
	dense.play_card(dense_card)
	r.equal(dense.board[dense.board.size() - 1].max_health, base_hp + 1, "Dense : Surparamétrage donne +1 PV")
	r.equal(dense.last_archetype, "Surparamétrage · +1 PV", "Dense : le HUD reçoit le déclenchement")

	var moe := _profile_combat("moe")
	moe.resources = { "cpu": 9, "gpu": 9, "npu": 9 }
	moe.hand.clear()
	moe.hand.append(CardInstance.create("sonde"))
	moe.hand.append(CardInstance.create("sonde"))
	moe.play_card(moe.hand[0])
	moe.play_card(moe.hand[0])
	r.equal(moe.hand.size(), 1, "MoE : seul le premier Modèle du tour pioche")
	r.equal(moe.last_archetype, "Routage · pioche 1", "MoE : le HUD reçoit le déclenchement")

	var latent := CombatState.new()
	latent.setup(_starter_deck(), _hitter_enemy(2), 30, 30, 1234, { "family": "latent", "income": {} })
	latent.resources = { "cpu": 0, "gpu": 0, "npu": 2 }
	latent.player_shield = 0
	latent.end_player_turn()
	r.equal(latent.player_hp, 30, "Latent : le NPU non dépensé absorbe les dégâts")
	r.equal(latent.last_archetype, "", "Latent : le déclenchement est effacé au tour suivant")

	var latent_ui := CombatState.new()
	latent_ui.setup(_starter_deck(), _hitter_enemy(2), 30, 30, 1234, { "family": "latent", "income": {} })
	latent_ui.resources = { "cpu": 0, "gpu": 0, "npu": 2 }
	latent_ui.player_shield = 0
	latent_ui.apply_end_of_turn_passives()
	r.equal(latent_ui.player_shield, 2, "Latent : le chemin UI applique aussi le bouclier")
	latent_ui.enemy_begin()
	r.equal(latent_ui.player_hp, 30, "Latent : le bouclier UI absorbe l'action ennemie")

	var gofai := _profile_combat("gofai")
	gofai.resources = { "cpu": 9, "gpu": 9, "npu": 9 }
	gofai.hand.clear()
	gofai.hand.append(CardInstance.create("gofai_arbre"))
	var gofai_before := gofai.draw_pile.size()
	gofai.play_card(gofai.hand[0])
	r.equal(gofai.draw_pile.size(), gofai_before - 1, "GOFAI : une carte CPU jouée pioche 1")
	r.equal(gofai.last_archetype, "Arbre de décision · pioche 1", "GOFAI : le HUD reçoit le déclenchement")
	r.equal(CombatState.family_short("moe"), "Routage", "libellé court d'archétype")
	var plain := _profile_combat("")
	r.equal(plain.hand.size(), CombatState.START_HAND + 1, "sans archétype, pioche normale")

static func _find_hand(combat: CombatState, card_id: String):
	for inst in combat.hand:
		if inst.card_id == card_id:
			return inst
	return null
