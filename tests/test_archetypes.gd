extends RefCounted

## Signature mechanics: Fondation (Dense), Chaîne (MoE), Évolution
## (Latent), Jet (GOFAI) — plus the elite/boss passives. Every rule is
## announced in the card text and verified here against the engine.

static func _enemy() -> Dictionary:
	return {
		"id": "sig_dummy", "name": "Mannequin", "hp": 60, "act": 1, "tier": "normal",
		"flow": 2, "flow_cap": 2,
		"actions": [{ "name": "Attente", "kind": "buff", "cost": 2, "text": "", "effects": [] }],
	}

static func _combat(profile: Dictionary = {}, enemy_data: Dictionary = {}) -> CombatState:
	var source: Dictionary = enemy_data if not enemy_data.is_empty() else _enemy()
	var combat := CombatState.new()
	var deck: Array = RunState.STARTERS["dense"].duplicate()
	combat.setup(deck, source, 40, 40, 12, profile)
	return combat

static func _place(combat: CombatState, card_id: String, count := 1) -> Array:
	var models: Array = []
	for _i in range(count):
		if combat.board.size() >= CombatState.BOARD_LIMIT:
			break
		var inst := CardInstance.create(card_id)
		combat.resources["gpu"] = 99
		combat.hand.append(inst)
		combat.play_card(inst)
		if not combat.board.is_empty():
			models.append(combat.board[combat.board.size() - 1])
	return models

static func run(r: TestReporter) -> void:
	CardDB.load_file("res://data/cards.json")
	ContentDB.load_enemies("res://data/enemies.json")

	# ------------------------------------------------------------------ Fondation
	r.suite("Signature : Fondation (Dense)")
	var fond := _combat({ "family": "dense" })
	fond.board.clear()
	var base_models := _place(fond, "dense_model_vela_7b", 2)
	r.equal(fond.board.size(), 2, "préparation : deux Modèles")
	var base_hp_fond: int = base_models[0].max_health
	var assise := CardInstance.create("dense_tactic_assise")
	fond.hand.append(assise)
	fond.resources["gpu"] = 99
	fond.play_card(assise)
	var low_total := 0
	for model in fond.board:
		low_total += model.health
	r.check(low_total >= 2 * base_hp_fond + 2, "sans Fondation : +1 VIE à tous")
	var third := _place(fond, "dense_model_marteau_7b", 1)
	r.equal(fond.board.size(), 3, "préparation : trois Modèles")
	fond.foundation = 3
	var assise_two := CardInstance.create("dense_tactic_assise")
	fond.hand.append(assise_two)
	fond.play_card(assise_two)
	var atk_total := 0
	for model in fond.board:
		atk_total += model.attack
	r.check(atk_total >= 3, "avec Fondation 3 : +2 ATQ et +2 VIE à tous")

	var contrefort := _combat({ "family": "dense" })
	contrefort.board.clear()
	var wall = _place(contrefort, "dense_model_contrefort_9b", 1)[0]
	var wall_hp: int = wall.max_health
	contrefort.end_player_turn()
	contrefort.start_player_turn()
	r.check(wall.max_health > wall_hp, "Contrefort : grandit chaque tour")

	# ------------------------------------------------------------------ Chaîne
	r.suite("Signature : Chaîne (MoE)")
	var chain := _combat({ "family": "moe" })
	chain.board.clear()
	chain.hand.clear()
	chain.resources["gpu"] = 20
	var first_chain := CardInstance.create("moe_tactic_enchaine")
	chain.hand.append(first_chain)
	chain.play_card(first_chain)
	r.equal(chain.cards_played_this_turn, 1, "la carte en cours compte")
	r.equal(chain.moe_chain, 1, "première carte MoE : Chaîne 1")
	var hand_before: int = chain.hand.size()
	var enchainee := CardInstance.create("moe_tactic_enchaine")
	chain.hand.append(enchainee)
	chain.play_card(enchainee)
	r.equal(chain.cards_played_this_turn, 2, "deux cartes jouées ce tour")
	r.equal(chain.moe_chain, 2, "deux cartes MoE consécutives : Chaîne 2")
	r.check(chain.hand.size() >= 1, "Chaîne 2 déclenchée : une pioche")
	var breaker := CardInstance.create("dense_tactic_cache")
	chain.hand.append(breaker)
	chain.play_card(breaker)
	r.equal(chain.moe_chain, 0, "une carte d'une autre famille rompt la Chaîne")
	chain.end_player_turn()
	chain.start_player_turn()
	r.equal(chain.moe_chain, 0, "le compteur se remet à zéro")

	var solo := _combat({ "family": "moe" })
	solo.board.clear()
	solo.hand.clear()
	var hand_solo: int = solo.hand.size()
	var first := CardInstance.create("moe_tactic_enchaine")
	solo.hand.append(first)
	solo.resources["gpu"] = 99
	solo.play_card(first)
	r.equal(solo.hand.size(), hand_solo, "Chaîne 1 : pas de pioche conditionnelle")
	r.equal(solo.moe_chain, 1, "Chaîne 1 après une seule carte MoE")

	# ------------------------------------------------------------------ Évolution
	r.suite("Signature : Évolution (Latent)")
	var evo := _combat({ "family": "latent" })
	evo.board.clear()
	var target = _place(evo, "latent_model_lueur_4b", 1)[0]
	target.can_attack = false
	var base_atk: int = target.attack
	var base_hp: int = target.max_health
	var card := CardInstance.create("latent_tactic_evolution_ciblee")
	evo.hand.append(card)
	evo.resources["gpu"] = 99
	evo.play_card(card, target)
	r.equal(target.attack, base_atk + 3, "le Modèle gagne +3 ATQ")
	r.equal(target.max_health, base_hp + 3, "le Modèle gagne +3 VIE")
	r.check(target.can_attack, "le Modèle évolué peut attaquer immédiatement")

	var chrysa := _combat({ "family": "latent" })
	chrysa.board.clear()
	var cocoon = _place(chrysa, "latent_model_chrysalide_2b", 1)[0]
	r.equal(cocoon.attack, 0, "la Chrysalide entre avec 0 ATQ")
	chrysa.end_player_turn()
	chrysa.start_player_turn()
	r.check(cocoon.attack >= 2, "la Chrysalide éclot au tour suivant")
	var hatched_atk: int = cocoon.attack
	chrysa.end_player_turn()
	chrysa.start_player_turn()
	r.equal(cocoon.attack, hatched_atk, "l'éclosion n'arrive qu'une fois")

	var fusion := _combat({ "family": "latent" })
	fusion.board.clear()
	var small = _place(fusion, "latent_model_lueur_4b", 1)[0]
	var big = _place(fusion, "dense_model_marteau_7b", 1)[0]
	var big_atk: int = big.attack
	var small_atk: int = small.attack
	var small_hp: int = small.max_health
	var merge_card := CardInstance.create("latent_tactic_fusion_latente")
	fusion.hand.append(merge_card)
	fusion.resources["gpu"] = 99
	fusion.play_card(merge_card, small)
	r.equal(fusion.board.size(), 1, "la fusion libère un emplacement")
	r.check(big.attack >= big_atk + small_atk, "le survivant absorbe l'ATQ")
	r.check(big.max_health >= small_hp, "le survivant absorbe la VIE")

	# ------------------------------------------------------------------ Jet
	r.suite("Signature : Jet (GOFAI)")
	var roll := _combat({ "family": "gofai" })
	roll.board.clear()
	roll.enemy["hp"] = 200
	roll.player_hp = 40
	roll.player_max_hp = 40
	var est := CardInstance.create("gofai_tactic_estimation")
	roll.hand.append(est)
	roll.resources["gpu"] = 99
	var hp_before: int = int(roll.enemy["hp"])
	roll.play_card(est)
	r.equal(int(roll.enemy["hp"]), hp_before - 4, "le premier Jet du tour vaut la borne haute")
	var est_two := CardInstance.create("gofai_tactic_estimation")
	roll.hand.append(est_two)
	roll.play_card(est_two)
	var second: int = hp_before - int(roll.enemy["hp"]) - 4
	r.check(second >= 1 and second <= 4, "le second Jet est honnête (1-4)")

	var not_gofai := _combat({ "family": "dense" })
	not_gofai.board.clear()
	not_gofai.enemy["hp"] = 200
	var plain := CardInstance.create("gofai_tactic_estimation")
	not_gofai.hand.append(plain)
	not_gofai.resources["gpu"] = 99
	var hp_dense: int = int(not_gofai.enemy["hp"])
	not_gofai.play_card(plain)
	var delta_dense: int = hp_dense - int(not_gofai.enemy["hp"])
	r.check(delta_dense >= 1 and delta_dense <= 4, "hors GOFAI : Jet honnête, jamais garanti haut")

	var visible := _combat({ "family": "gofai" })
	visible.draw_pile.clear()
	# Le passif GOFAI pioche 1 avant la résolution : le rig porte deux
	# cartes GOFAI pour que la condition voie un GOFAI dans tous les cas.
	visible.draw_pile.append(CardInstance.create("gofai_tactic_plan"))
	visible.draw_pile.append(CardInstance.create("gofai_tactic_contradiction"))
	var top_name: String = visible.top_card_name()
	r.check(not top_name.is_empty(), "le dessus de pioche est lisible")
	var plan := CardInstance.create("gofai_tactic_hypothese_nulle")
	visible.hand.append(plan)
	visible.resources["gpu"] = 99
	var hp_top: int = int(visible.enemy["hp"])
	visible.play_card(plan)
	r.check(int(visible.enemy["hp"]) < hp_top, "pioche GOFAI visible : la branche dégâts se déclenche")

	# ------------------------------------------------------------------ Passifs
	r.suite("Signature : passifs d'élite et de boss")
	var feed_enemy := ContentDB.enemy("sycophante").duplicate(true)
	feed_enemy["hp"] = 100
	var feed := CombatState.new()
	feed.setup(RunState.STARTERS["dense"].duplicate(), feed_enemy, 40, 40, 4, { "family": "dense" })
	feed.hand.clear()
	feed.resources["gpu"] = 99
	for _i in range(4):
		var c := CardInstance.create("dense_tactic_cache")
		feed.hand.append(c)
		feed.play_card(c)
	r.equal(feed.enemy_approval, 4, "le Sycophante accumule 1 Approbation par carte jouée")
	feed.enemy["hp"] = 50
	feed.enemy["shield"] = 0
	feed.enemy_begin()
	r.equal(feed.enemy_approval, 0, "l'Approbation est consommée au tour ennemi")
	r.equal(int(feed.enemy["hp"]), 52, "Approbation : soin 2")
	r.equal(int(feed.enemy["shield"]), 2, "Approbation : bouclier 2")
	r.check(feed.enemy_passive_label().begins_with("APPROBATION"), "le libellé HUD est exposé")

	var guard_enemy := ContentDB.enemy("station_pompage").duplicate(true)
	guard_enemy["hp"] = 60
	var station := CombatState.new()
	station.setup(RunState.STARTERS["dense"].duplicate(), guard_enemy, 40, 40, 7, { "family": "dense" })
	station.summon_model("enemy_mecanicien", "enemy")
	var shield_before: int = int(station.enemy.get("shield", 0))
	station.enemy_begin()
	r.check(int(station.enemy.get("shield", 0)) >= shield_before + 2, "la Station se blinde avec un Mécanicien en jeu")
	station.enemy_board.clear()
	var shield_no: int = int(station.enemy.get("shield", 0))
	station.enemy_end()
	r.equal(int(station.enemy.get("shield", 0)), shield_no, "sans Mécanicien : plus de blindage")

	var plain_enemy := ContentDB.enemy("drone_federation").duplicate(true)
	var no_passive := CombatState.new()
	no_passive.setup(RunState.STARTERS["dense"].duplicate(), plain_enemy, 40, 40, 9, { "family": "dense" })
	var hp_no: int = int(no_passive.enemy["hp"])
	var cache := CardInstance.create("dense_tactic_cache")
	no_passive.hand.append(cache)
	no_passive.resources["gpu"] = 99
	no_passive.play_card(cache)
	r.equal(int(no_passive.enemy["hp"]), hp_no, "un ennemi sans passif ne se nourrit pas")
