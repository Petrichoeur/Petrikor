extends RefCounted

## Focused regression tests for the four signature mechanics and the three
## boss mechanics:
## - Dense Fondation (persistent armour + damage aura + payoffs)
## - MoE Chaîne (same-family sequencing, reset, threshold rewards)
## - Latent Mutation (in-hand upgrade, once per turn, GPU cost)
## - GOFAI Relance (armed reroll, visible dice, once per turn)
## - Sycophante Approbation, Oracle Prédiction, Petrikor Mémoire

static func _enemy(passive: Dictionary = {}, hp: int = 80, tier: String = "normal") -> Dictionary:
	return {
		"id": "mechanics_dummy", "name": "Mannequin", "hp": hp, "act": 1, "tier": tier,
		"flow": 2, "flow_cap": 2,
		"actions": [{ "name": "Attente", "kind": "buff", "cost": 2, "text": "", "effects": [] }],
		"passive": passive,
	}

static func _combat(family: String, enemy_data: Dictionary = {}) -> CombatState:
	var source: Dictionary = enemy_data if not enemy_data.is_empty() else _enemy()
	var combat := CombatState.new()
	combat.setup(RunState.STARTERS["dense"].duplicate(), source, 40, 40, 77, { "family": family })
	return combat

static func _card(combat: CombatState, card_id: String):
	var inst := CardInstance.create(card_id)
	combat.hand.append(inst)
	return inst

static func _place(combat: CombatState, card_id: String) -> ModelInstance:
	var inst := CardInstance.create(card_id)
	combat.resources["gpu"] = 99
	combat.hand.append(inst)
	combat.play_card(inst)
	return combat.board[combat.board.size() - 1]

static func _find_hand(combat: CombatState, card_id: String):
	for inst in combat.hand:
		if inst.card_id == card_id:
			return inst
	return null

static func run(r: TestReporter) -> void:
	CardDB.load_file("res://data/cards.json")
	ContentDB.load_enemies("res://data/enemies.json")

	_dense_tests(r)
	_moe_tests(r)
	_latent_tests(r)
	_gofai_tests(r)
	_boss_tests(r)
	_determinism_tests(r)

# ---------------------------------------------------------------------------
# Dense — Fondation
# ---------------------------------------------------------------------------

static func _dense_tests(r: TestReporter) -> void:
	r.suite("Mécanique : Dense — Fondation")
	var dense := _combat("dense")
	r.equal(dense.foundation, CombatState.FOUNDATION_START, "Dense commence avec 2 Fondation")
	r.equal(dense.foundation_attack_bonus(), 1, "2 Fondation : +1 ATQ")
	var first := _place(dense, "dense_model_vela_7b")
	var second := _place(dense, "dense_model_vela_7b")
	dense.start_player_turn()
	r.equal(dense.foundation, 3, "deux Modèles en jeu : +1 Fondation au tour suivant")
	r.equal(dense.foundation_attack_bonus(), 1, "3 Fondation : +1 ATQ")
	dense.foundation = 4
	r.equal(dense.foundation_attack_bonus(), 2, "4 Fondation : +2 ATQ")
	dense.foundation = 3
	r.equal(dense.model_attack_power(first), first.attack + 1, "l'aura Dense s'applique aux attaques")
	var hp_before := dense.player_hp
	dense.player_shield = 0
	dense.damage_player(2)
	r.equal(dense.foundation, 1, "les dégâts consomment la Fondation avant l'intégrité")
	r.equal(dense.player_hp, hp_before, "la Fondation absorbe les dégâts")
	dense.damage_player(2)
	r.equal(dense.player_hp, hp_before - 1, "une Fondation à 1 absorbe 1 puis l'intégrité paie le reste")

	var payoff := _combat("dense")
	payoff.board.clear()
	var target = _place(payoff, "dense_model_vela_7b")
	payoff.foundation = 3
	var assise = _card(payoff, "dense_tactic_assise")
	payoff.resources["gpu"] = 99
	var atk_before: int = target.attack
	var hp_max_before: int = target.max_health
	payoff.play_card(assise)
	r.equal(target.attack, atk_before + 2, "Fondation 3 : Assise donne +2 ATQ")
	r.equal(target.max_health, hp_max_before + 2, "Fondation 3 : Assise donne +2 VIE")
	payoff.foundation = 1
	var assise_low = _card(payoff, "dense_tactic_assise")
	var atk_low: int = target.attack
	payoff.play_card(assise_low)
	r.equal(target.attack, atk_low, "sous Fondation 3 : Assise ne donne pas d'ATQ")
	r.equal(target.health, target.max_health, "sous Fondation 3 : Assise donne +1 VIE")

	var no_board := _combat("dense")
	no_board.start_player_turn()
	r.equal(no_board.foundation, CombatState.FOUNDATION_START, "sans deux Modèles, la Fondation ne monte pas")
	r.check(not CombatState.family_passive("dense").is_empty(), "le passif Dense est documenté pour le HUD")

# ---------------------------------------------------------------------------
# MoE — Chaîne
# ---------------------------------------------------------------------------

static func _moe_tests(r: TestReporter) -> void:
	r.suite("Mécanique : MoE — Chaîne")
	var moe := _combat("moe")
	moe.hand.clear()
	moe.resources["gpu"] = 5
	var first = _card(moe, "moe_tactic_enchaine")
	var hand_before: int = moe.hand.size()
	moe.play_card(first)
	r.equal(moe.moe_chain, 1, "première carte MoE : Chaîne 1")
	r.equal(moe.hand.size(), hand_before - 1, "Chaîne 1 : pas de pioche conditionnelle")
	var gpu_before: int = int(moe.resources["gpu"])
	var second = _card(moe, "moe_tactic_enchaine")
	moe.play_card(second)
	r.equal(moe.moe_chain, 2, "deuxième carte MoE consécutive : Chaîne 2")
	r.equal(int(moe.resources["gpu"]), gpu_before - 1 + 1, "Chaîne 2 : +1 GPU remboursé")
	r.check(moe.moe_chain_reward_claimed(2), "le palier Chaîne 2 ne se répète pas")
	var third = _card(moe, "moe_tactic_enchaine")
	moe.play_card(third)
	r.equal(moe.moe_chain, 3, "troisième carte MoE : Chaîne 3")
	r.check(moe.player_shield >= 2, "Chaîne 3 : +2 Bouclier")

	var broken = _card(moe, "dense_tactic_cache")
	moe.play_card(broken)
	r.equal(moe.moe_chain, 0, "une carte d'une autre famille rompt la Chaîne")
	var again = _card(moe, "moe_tactic_enchaine")
	moe.play_card(again)
	r.equal(moe.moe_chain, 1, "après rupture, la prochaine carte MoE repart à 1")

	var reset := _combat("moe")
	reset.hand.clear()
	reset.resources["gpu"] = 20
	reset.play_card(_card(reset, "moe_tactic_enchaine"))
	reset.play_card(_card(reset, "moe_tactic_enchaine"))
	r.equal(reset.moe_chain, 2, "Chaîne active avant le nouveau tour")
	reset.start_player_turn()
	r.equal(reset.moe_chain, 0, "la Chaîne se remet à zéro au début du tour")

	var cond := _combat("moe")
	cond.hand.clear()
	cond.resources["gpu"] = 20
	var one = _card(cond, "moe_tactic_enchaine")
	var hand_one: int = cond.hand.size()
	cond.play_card(one)
	r.equal(cond.hand.size(), hand_one - 1, "condition Chaîne 2 inactive à Chaîne 1")
	var two = _card(cond, "moe_tactic_enchaine")
	cond.play_card(two)
	r.check(cond.hand.size() >= 1, "condition Chaîne 2 active à Chaîne 2 : pioche")
	r.equal(CombatState.family_short("moe"), "Routage", "libellé court MoE conservé")

# ---------------------------------------------------------------------------
# Latent — Mutation
# ---------------------------------------------------------------------------

static func _latent_tests(r: TestReporter) -> void:
	r.suite("Mécanique : Latent — Mutation")
	var latent := _combat("latent")
	latent.hand.clear()
	latent.resources["gpu"] = 6
	var lueur = _card(latent, "latent_model_lueur_4b")
	var base_atk: int = lueur.attack()
	r.check(latent.best_mutation_candidate() != null, "un candidat de Mutation est exposé au bot/UI")
	r.check(latent.mutation_available(), "Latent : Mutation disponible avec 1 GPU")
	r.check(latent.mutate_card(lueur), "la Lueur en main est mutée")
	r.check(lueur.upgraded, "la carte porte l'état amélioré")
	r.equal(int(latent.resources["gpu"]), 5, "Mutation coûte 1 GPU")
	r.equal(latent.latent_mutations_this_turn, 1, "une Mutation par tour")
	r.check(not latent.mutation_available(), "la Mutation est consommée pour le tour")
	r.check(lueur.attack() >= base_atk, "la version mutée ne perd pas d'ATQ")
	latent.start_player_turn()
	r.check(latent.mutation_available(), "la Mutation revient au tour suivant")
	r.check(not latent.mutate_card(lueur), "une carte déjà mutée ne se mute pas deux fois")
	var gofai_card = _card(latent, "gofai_tactic_plan")
	r.check(not latent.mutate_card(gofai_card), "seules les cartes Latent sont mutables")

	var poor := _combat("latent")
	poor.hand.clear()
	poor.resources["gpu"] = 0
	_card(poor, "latent_model_lueur_4b")
	r.check(not poor.mutation_available(), "sans GPU, la Mutation est indisponible")

	var other_family := _combat("dense")
	other_family.hand.clear()
	other_family.resources["gpu"] = 6
	var dense_card = _card(other_family, "latent_model_lueur_4b")
	r.check(not other_family.mutate_card(dense_card), "la Mutation est réservée à l'archétype Latent")

# ---------------------------------------------------------------------------
# GOFAI — Relance
# ---------------------------------------------------------------------------

static func _gofai_tests(r: TestReporter) -> void:
	r.suite("Mécanique : GOFAI — Relance")
	var gofai := _combat("gofai")
	gofai.hand.clear()
	gofai.enemy["hp"] = 200
	gofai.resources["gpu"] = 8
	var first = _card(gofai, "gofai_tactic_estimation")
	gofai.play_card(first)
	r.equal(int(gofai.last_roll.get("value", 0)), 4, "premier Jet : borne haute")
	r.equal((gofai.last_roll.get("rolls", []) as Array).size(), 1, "premier Jet : un seul dé")
	r.check(gofai.can_arm_gofai_reroll(), "la Relance est armable après le premier Jet")

	var second = _card(gofai, "gofai_tactic_estimation")
	r.check(gofai.arm_gofai_reroll(), "la Relance s'arme après le premier Jet")
	r.equal(int(gofai.resources["gpu"]), 7 - 1, "Relance coûte 1 GPU (après le coût de la carte)")
	r.check(bool(gofai.gofai_reroll_armed), "l'état de Relance est exposé")
	gofai.play_card(second)
	var rolls: Array = gofai.last_roll.get("rolls", [])
	r.equal(rolls.size(), 2, "Relance : deux dés sont lancés")
	r.equal(int(gofai.last_roll.get("value", 0)), maxi(int(rolls[0]), int(rolls[1])), "Relance garde le meilleur dé")
	r.check(bool(gofai.last_roll.get("advantage", false)), "le HUD peut afficher l'avantage")
	r.check(not gofai.can_arm_gofai_reroll(), "une seule Relance par tour")
	gofai.start_player_turn()
	r.check(not gofai.can_arm_gofai_reroll(), "la Relance revient seulement après le prochain Jet")
	var third = _card(gofai, "gofai_tactic_estimation")
	gofai.play_card(third)
	r.check(gofai.can_arm_gofai_reroll(), "après un nouveau Jet, la Relance est de nouveau armable")

	var dense := _combat("dense")
	dense.hand.clear()
	dense.resources["gpu"] = 8
	dense.enemy["hp"] = 200
	dense.play_card(_card(dense, "gofai_tactic_estimation"))
	r.check(not dense.can_arm_gofai_reroll(), "la Relance est réservée à GOFAI")

# ---------------------------------------------------------------------------
# Boss mechanics
# ---------------------------------------------------------------------------

static func _boss_tests(r: TestReporter) -> void:
	r.suite("Boss : Sycophante — Approbation")
	var syco_data := ContentDB.enemy("sycophante").duplicate(true)
	syco_data["hp"] = 100
	syco_data["deck"] = ["sycophante_promesse"]
	syco_data["passive"] = { "kind": "approval", "amount": 1, "threshold": 3, "heal": 3, "shield": 3 }
	var syco := CombatState.new()
	syco.setup(RunState.STARTERS["dense"].duplicate(), syco_data, 40, 40, 5, { "family": "dense" })
	syco.hand.clear()
	syco.resources["gpu"] = 20
	for card_id in ["dense_tactic_cache", "dense_tactic_cache", "dense_tactic_cache"]:
		syco.play_card(_card(syco, card_id))
	r.equal(syco.enemy_approval, 3, "trois cartes jouées : Approbation 3")
	syco.enemy["hp"] = 50
	syco.enemy["shield"] = 0
	syco.enemy_begin()
	r.equal(syco.enemy_approval, 0, "l'Approbation est consommée au tour ennemi")
	r.equal(int(syco.enemy["hp"]), 53, "Approbation : +3 PV")
	r.equal(int(syco.enemy["shield"]), 3, "Approbation : +3 Bouclier")
	r.check(syco.enemy_passive_label().begins_with("APPROBATION"), "le libellé Approbation est exposé")

	r.suite("Boss : Oracle — Prédiction")
	var oracle_data := ContentDB.enemy("oracle").duplicate(true)
	oracle_data["hp"] = 100
	oracle_data["passive"] = { "kind": "prediction", "first_shield": 3, "break_damage": 2, "break_draw": 1, "unresolved_shield": 2 }
	var oracle := CombatState.new()
	oracle.setup(RunState.STARTERS["dense"].duplicate(), oracle_data, 40, 40, 6, { "family": "dense" })
	oracle.hand.clear()
	oracle.resources["gpu"] = 8
	var cheap = _card(oracle, "dense_tactic_cache")
	var expensive = _card(oracle, "dense_model_orion_405b")
	oracle._refresh_oracle_mark()
	r.check(not oracle.oracle_mark.is_empty(), "l'Oracle marque une carte")
	r.equal(str(oracle.oracle_mark.get("name", "")), expensive.name(), "la carte la plus chère est marquée")
	oracle.enemy["shield"] = 0
	oracle.play_card(cheap)
	r.check(not oracle.oracle_mark.is_empty(), "jouer une autre carte ne confirme pas la prédiction")
	oracle.enemy["hp"] = 50
	oracle.play_card(expensive)
	r.equal(int(oracle.enemy["hp"]), 48, "prédiction contredite : 2 dégâts à l'Oracle")
	r.check(oracle.oracle_mark.is_empty(), "la marque est consommée")

	oracle.hand.clear()
	oracle.resources["gpu"] = 8
	oracle.cards_played_this_turn = 0
	var marked = _card(oracle, "dense_tactic_cache")
	oracle._refresh_oracle_mark()
	oracle.enemy["shield"] = 0
	oracle.play_card(marked)
	r.equal(int(oracle.enemy["shield"]), 3, "prédiction confirmée : 3 Bouclier pour l'Oracle")

	oracle.hand.clear()
	oracle.resources["gpu"] = 8
	_card(oracle, "dense_tactic_cache")
	oracle._refresh_oracle_mark()
	oracle.enemy["shield"] = 0
	oracle.enemy_begin()
	r.equal(int(oracle.enemy["shield"]), 2, "prédiction non contredite : 2 Bouclier")
	r.check(oracle.oracle_mark.is_empty(), "la marque expire au tour ennemi")

	r.suite("Boss : Petrikor — Mémoire")
	var petri_data := ContentDB.enemy("noyau").duplicate(true)
	petri_data["hp"] = 120
	petri_data["deck"] = ["noyau_audit"]
	petri_data["passive"] = { "kind": "memory", "threshold": 2 }
	var petri := CombatState.new()
	petri.setup(RunState.STARTERS["dense"].duplicate(), petri_data, 40, 40, 7, { "family": "dense" })
	petri.hand.clear()
	petri.resources["gpu"] = 20
	petri.enemy_board.clear()
	petri.play_card(_card(petri, "dense_tactic_requete"), &"enemy_operator")
	petri.play_card(_card(petri, "dense_tactic_requete"), &"enemy_operator")
	r.equal(petri.petrikor_memory_charge, 2, "deux Tactiques jouées : Mémoire chargée")
	r.check(not petri.petrikor_memory.is_empty(), "la dernière Tactique est mémorisée")
	petri.enemy["hand"] = []
	petri.enemy["draw_pile"] = []
	petri.enemy["discard"] = []
	petri._plan_enemy_turn()
	var memory_cards: Array = (petri.enemy_intent.get("cards", []) as Array).filter(func(c): return bool(c.get("memory", false)))
	r.equal(memory_cards.size(), 1, "la Mémoire est annoncée dans le plan")
	petri.foundation = 0
	var petri_hp_before: int = petri.player_hp
	petri.enemy_begin()
	var steps := 0
	while petri.enemy_card_next() and steps < 8:
		steps += 1
	r.equal(petri.player_hp, petri_hp_before - 3, "Mémoire rejoue la Requête contre l'Auditeur")
	r.equal(petri.petrikor_memory_charge, 0, "la Mémoire est consommée")
	petri.play_card(_card(petri, "dense_tactic_dette"))
	r.check(petri.petrikor_memory.is_empty(), "une Tactique à sacrifice n'est pas mémorisée")

# ---------------------------------------------------------------------------
# Determinism
# ---------------------------------------------------------------------------

static func _determinism_tests(r: TestReporter) -> void:
	r.suite("Mécaniques : déterminisme")
	var a := _combat("gofai")
	var b := _combat("gofai")
	for combat in [a, b]:
		combat.hand.clear()
		combat.resources["gpu"] = 9
		combat.enemy["hp"] = 200
		combat.play_card(_card(combat, "gofai_tactic_estimation"))
		combat.play_card(_card(combat, "gofai_tactic_estimation"))
	r.equal(a.last_roll, b.last_roll, "même seed : mêmes Jets")

	var ma := _combat("moe")
	var mb := _combat("moe")
	for combat in [ma, mb]:
		combat.hand.clear()
		combat.resources["gpu"] = 9
		for _i in range(3):
			combat.play_card(_card(combat, "moe_tactic_enchaine"))
	r.equal(ma.moe_chain, mb.moe_chain, "même seed : même Chaîne")
	r.equal(ma.player_shield, mb.player_shield, "même seed : mêmes paliers")

	var oa := _combat("dense", ContentDB.enemy("oracle").duplicate(true))
	var ob := _combat("dense", ContentDB.enemy("oracle").duplicate(true))
	oa.hand.clear()
	ob.hand.clear()
	oa.resources["gpu"] = 6
	ob.resources["gpu"] = 6
	_card(oa, "dense_tactic_cache")
	_card(oa, "dense_tactic_rafale")
	_card(ob, "dense_tactic_cache")
	_card(ob, "dense_tactic_rafale")
	oa._refresh_oracle_mark()
	ob._refresh_oracle_mark()
	r.equal(str(oa.oracle_mark.get("card_id", "")), str(ob.oracle_mark.get("card_id", "")), "même seed : même carte marquée")
